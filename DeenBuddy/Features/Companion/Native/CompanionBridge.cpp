// DeenBuddy/Features/Companion/Native/CompanionBridge.cpp
#include "CompanionBridge.h"
#if __has_include(<llama/llama.h>)
#include <llama/llama.h>
#else
#include <llama.h>
#endif
#include <algorithm>
#include <atomic>
#include <cstring>
#include <memory>
#include <mutex>
#include <vector>

namespace {
constexpr int32_t context_size = 1536;
constexpr int32_t batch_size = 64;
constexpr int32_t answer_limit = 144;

void quiet(ggml_log_level, const char *, void *) {}
}

struct DBInferenceCancellation {
    std::atomic<bool> cancelled{false};
};

struct DBLocalModel {
    llama_model *model = nullptr;
    llama_context *context = nullptr;
    llama_sampler *sampler = nullptr;
    DBInferenceCancellation *cancellation = nullptr;
    int32_t remaining = 0;
    int32_t position = 0;

    ~DBLocalModel() {
        if (sampler) llama_sampler_free(sampler);
        if (context) llama_free(context);
        if (model) llama_model_free(model);
    }
};

DBInferenceCancellation *db_cancellation_create(void) {
    return new (std::nothrow) DBInferenceCancellation;
}
void db_cancellation_signal(DBInferenceCancellation *cancellation) {
    if (cancellation) cancellation->cancelled.store(true, std::memory_order_relaxed);
}
void db_cancellation_destroy(DBInferenceCancellation *cancellation) {
    delete cancellation;
}

DBLocalModel *db_model_open(const char *path) {
    try {
        static std::once_flag ready;
        std::call_once(ready, [] {
            llama_log_set(quiet, nullptr);
#if defined(__linux__)
            ggml_backend_load_all();
#endif
            llama_backend_init();
        });
        auto runtime = std::make_unique<DBLocalModel>();
        auto params = llama_model_default_params();
        params.n_gpu_layers = 0;
        params.use_mmap = true;
        runtime->model = llama_model_load_from_file(path, params);
        if (!runtime->model) return nullptr;

        auto context = llama_context_default_params();
        context.n_ctx = context_size;
        context.n_batch = batch_size;
        context.n_ubatch = batch_size;
        context.n_threads = 2;
        context.n_threads_batch = 2;
        context.offload_kqv = false;
        runtime->context = llama_init_from_model(runtime->model, context);
        if (!runtime->context) return nullptr;
        return runtime.release();
    } catch (...) {
        return nullptr;
    }
}

void db_model_close(DBLocalModel *model) {
    delete model;
}

void db_model_reset(DBLocalModel *model) {
    if (!model) return;
    llama_set_abort_callback(model->context, nullptr, nullptr);
    llama_memory_clear(llama_get_memory(model->context), true);
    if (model->sampler) llama_sampler_free(model->sampler);
    model->sampler = nullptr;
    model->cancellation = nullptr;
    model->remaining = 0;
    model->position = 0;
}

int32_t db_model_begin(DBLocalModel *model, const char *prompt, DBInferenceCancellation *cancellation) {
    if (!model || !prompt || !cancellation || cancellation->cancelled.load()) return -1;
    db_model_reset(model);
    try {
        model->cancellation = cancellation;
        llama_set_abort_callback(model->context, [](void *flag) {
            return static_cast<DBInferenceCancellation *>(flag)->cancelled.load(std::memory_order_relaxed);
        }, cancellation);
        const auto *vocab = llama_model_get_vocab(model->model);
        const auto length = std::strlen(prompt);
        if (length > 16000) return -1;
        std::vector<llama_token> tokens(context_size - answer_limit);
        const auto count = llama_tokenize(vocab, prompt, static_cast<int32_t>(length),
                                          tokens.data(), static_cast<int32_t>(tokens.size()), false, true);
        if (count <= 0) return -1;
        for (int32_t offset = 0; offset < count; offset += batch_size) {
            if (cancellation->cancelled.load()) return -1;
            const auto batch = llama_batch_get_one(tokens.data() + offset, std::min(batch_size, count - offset));
            if (llama_decode(model->context, batch) != 0) return -1;
        }
        model->sampler = llama_sampler_chain_init(llama_sampler_chain_default_params());
        if (!model->sampler) return -1;
        uint32_t seed = 2166136261u;
        for (const unsigned char *byte = reinterpret_cast<const unsigned char *>(prompt); *byte; ++byte) {
            seed = (seed ^ *byte) * 16777619u;
        }
        llama_sampler_chain_add(model->sampler, llama_sampler_init_penalties(96, 1.12f, 0.0f, 0.10f));
        llama_sampler_chain_add(model->sampler, llama_sampler_init_top_k(32));
        llama_sampler_chain_add(model->sampler, llama_sampler_init_top_p(0.88f, 1));
        llama_sampler_chain_add(model->sampler, llama_sampler_init_temp(0.65f));
        llama_sampler_chain_add(model->sampler, llama_sampler_init_dist(seed));
        model->remaining = answer_limit;
        model->position = count;
        return 0;
    } catch (...) {
        return -1;
    }
}

int32_t db_model_next(DBLocalModel *model, char *piece, int32_t capacity) {
    if (!model || !model->sampler || !piece || capacity < 1) return -2;
    if (model->remaining == 0 || model->cancellation->cancelled.load()) return -1;
    const auto *vocab = llama_model_get_vocab(model->model);
    auto token = llama_sampler_sample(model->sampler, model->context, -1);
    if (llama_vocab_is_eog(vocab, token)) return -1;
    const auto size = llama_token_to_piece(vocab, token, piece, capacity, 0, true);
    if (size < 0) return -2;
    if (--model->remaining > 0 && ++model->position < context_size) {
        if (llama_decode(model->context, llama_batch_get_one(&token, 1)) != 0)
            return model->cancellation->cancelled.load() ? -1 : -2;
    }
    return size;
}
