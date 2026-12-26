// DeenBuddy/Features/Companion/Native/CompanionBridge.h
#ifndef DEEN_COMPANION_BRIDGE_H
#define DEEN_COMPANION_BRIDGE_H
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct DBLocalModel DBLocalModel;
typedef struct DBInferenceCancellation DBInferenceCancellation;

DBInferenceCancellation *db_cancellation_create(void);
void db_cancellation_signal(DBInferenceCancellation *cancellation);
void db_cancellation_destroy(DBInferenceCancellation *cancellation);
DBLocalModel *db_model_open(const char *path);
void db_model_close(DBLocalModel *model);
int32_t db_model_begin(DBLocalModel *model, const char *prompt, DBInferenceCancellation *cancellation);
// A nonnegative return is the byte count. -1 means end of turn, -2 means error.
int32_t db_model_next(DBLocalModel *model, char *piece, int32_t capacity);
void db_model_reset(DBLocalModel *model);

#ifdef __cplusplus
}
#endif
#endif
