// Packages/DeenBuddyKit/Sources/CompanionIndex/CompanionIndex.c
#include "CompanionIndex.h"
#include "sqlite3.h"

int32_t db_companion_lookup(const char *path, const char *query, DBVerseReference *hits, int32_t limit) {
    sqlite3 *db = 0;
    sqlite3_stmt *statement = 0;
    int32_t count = -1;
    if (limit < 1 || limit > 12 || !hits) return -1;
    if (sqlite3_open_v2(path, &db, SQLITE_OPEN_READONLY | SQLITE_OPEN_NOMUTEX, 0) != SQLITE_OK) goto done;
    sqlite3_db_config(db, SQLITE_DBCONFIG_DEFENSIVE, 1, 0);
    const char *sql = "SELECT surah, verse FROM passages WHERE passages MATCH ? "
                      "ORDER BY bm25(passages,0,0,1,0.2), rowid LIMIT ?";
    if (sqlite3_prepare_v2(db, sql, -1, &statement, 0) != SQLITE_OK) goto done;
    if (sqlite3_bind_text(statement, 1, query, -1, SQLITE_TRANSIENT) != SQLITE_OK ||
        sqlite3_bind_int(statement, 2, limit) != SQLITE_OK) goto done;
    count = 0;
    int status;
    while ((status = sqlite3_step(statement)) == SQLITE_ROW) {
        hits[count++] = (DBVerseReference){sqlite3_column_int(statement, 0), sqlite3_column_int(statement, 1)};
    }
    if (status != SQLITE_DONE) count = -1;
done:
    sqlite3_finalize(statement);
    sqlite3_close(db);
    return count;
}
