// DeenBuddy/Features/Companion/LocalCompanionRuntime.swift
import Foundation

final class LocalCompanionRuntime: @unchecked Sendable {
    enum Failure: Error { case missingModel, initialization, inference }

    static let shared = LocalCompanionRuntime()

    private final class Cancellation: @unchecked Sendable {
        let native: OpaquePointer
        init?() {
            guard let native = db_cancellation_create() else { return nil }
            self.native = native
        }
        func cancel() { db_cancellation_signal(native) }
        deinit { db_cancellation_destroy(native) }
    }

    private let worker = DispatchQueue(label: "DeenBuddy.LocalCompanion", qos: .userInitiated)
    // Access only on worker. The cancellation flag is independently atomic.
    private var model: OpaquePointer?

    private init() {}

    func unload() {
        worker.async {
            db_model_close(self.model)
            self.model = nil
        }
    }

    func tokens(for prompt: String) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            guard let cancellation = Cancellation() else {
                continuation.finish(throwing: Failure.initialization)
                return
            }
            continuation.onTermination = { _ in cancellation.cancel() }
            worker.async {
                do {
                    try self.generate(prompt, cancellation: cancellation, continuation: continuation)
                    continuation.finish()
                } catch {
                    db_model_close(self.model)
                    self.model = nil
                    continuation.finish(throwing: error)
                }
            }
        }
    }

    private func generate(
        _ prompt: String,
        cancellation: Cancellation,
        continuation: AsyncThrowingStream<String, Error>.Continuation
    ) throws {
        if model == nil {
            guard let url = Bundle.main.url(forResource: "Qwen3-0.6B-Q4_K_M", withExtension: "gguf") else {
                throw Failure.missingModel
            }
            model = url.path.withCString(db_model_open)
        }
        guard let model else { throw Failure.initialization }
        defer { db_model_reset(model) }
        let status = prompt.withCString { db_model_begin(model, $0, cancellation.native) }
        guard status == 0 else { throw Failure.inference }

        var pending = Data()
        var buffer = [CChar](repeating: 0, count: 512)
        while true {
            let count = db_model_next(model, &buffer, 512)
            if count == -1 { break }
            guard count >= 0 else { throw Failure.inference }
            pending.append(contentsOf: buffer.prefix(Int(count)).map { UInt8(bitPattern: $0) })
            if let text = String(data: pending, encoding: .utf8) {
                if case .terminated = continuation.yield(text) { return }
                pending.removeAll(keepingCapacity: true)
            } else if pending.count > 8 {
                throw Failure.inference
            }
        }
    }
}
