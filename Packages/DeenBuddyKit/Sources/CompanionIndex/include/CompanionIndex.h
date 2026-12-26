// Packages/DeenBuddyKit/Sources/CompanionIndex/include/CompanionIndex.h
#ifndef DEEN_COMPANION_INDEX_H
#define DEEN_COMPANION_INDEX_H
#include <stdint.h>

typedef struct {
    int32_t surah;
    int32_t verse;
} DBVerseReference;

// Read only the verse identifiers from the packaged index.
int32_t db_companion_lookup(const char *path, const char *query, DBVerseReference *hits, int32_t limit);
#endif
