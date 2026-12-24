import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Offline cache for dashboard snapshots keyed by `(ownerUserId, cacheKey)`.
class CachedDashboards extends Table {
  TextColumn get ownerUserId => text()();
  TextColumn get cacheKey => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get cachedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {ownerUserId, cacheKey};
}

/// Offline cache for lessons and `StructuredNotesData` JSON.
class CachedLessonsAndNotes extends Table {
  TextColumn get lessonId => text()();
  TextColumn get ownerUserId => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get serverUpdatedAt => dateTime().nullable()();
  DateTimeColumn get cachedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {ownerUserId, lessonId};
}

/// Offline cache for CEFR interactive game decks.
class CachedGames extends Table {
  TextColumn get gameId => text()();
  TextColumn get ownerUserId => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get cachedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {ownerUserId, gameId};
}

/// Offline cache for homework reading passages and metadata.
class CachedHomework extends Table {
  TextColumn get homeworkId => text()();
  TextColumn get ownerUserId => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get cachedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {ownerUserId, homeworkId};
}

/// Local draft auto-save (homework answers, teacher notes, game drafts).
class LocalDrafts extends Table {
  TextColumn get ownerUserId => text()();
  TextColumn get draftType => text()();
  TextColumn get entityId => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {ownerUserId, draftType, entityId};
}

/// Idempotent background sync queue for safe offline actions
/// (completed game play scores, Short likes/bookmarks, notification reads).
class SyncOutbox extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get ownerUserId => text()();
  TextColumn get method => text()();
  TextColumn get endpoint => text()();
  TextColumn get payloadJson => text()();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get lastAttemptAt => dateTime().nullable()();
}

@DriftDatabase(
  tables: [
    CachedDashboards,
    CachedLessonsAndNotes,
    CachedGames,
    CachedHomework,
    LocalDrafts,
    SyncOutbox,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'engrew_cache'));

  @override
  int get schemaVersion => 1;

  /// Persists or refreshes a JSON snapshot inside [CachedDashboards].
  Future<void> upsertDashboardCache({
    required String ownerUserId,
    required String cacheKey,
    required String payloadJson,
    DateTime? now,
  }) {
    return into(cachedDashboards).insertOnConflictUpdate(
      CachedDashboardsCompanion.insert(
        ownerUserId: ownerUserId,
        cacheKey: cacheKey,
        payloadJson: payloadJson,
        cachedAt: now ?? DateTime.now().toUtc(),
      ),
    );
  }

  /// Reads a cached dashboard snapshot for [ownerUserId] and [cacheKey].
  Future<CachedDashboard?> readDashboardCache({
    required String ownerUserId,
    required String cacheKey,
  }) {
    return (select(cachedDashboards)..where(
          (t) =>
              t.ownerUserId.equals(ownerUserId) & t.cacheKey.equals(cacheKey),
        ))
        .getSingleOrNull();
  }

  /// Auto-saves an offline draft keyed by `(ownerUserId, draftType, entityId)`.
  Future<void> upsertDraft({
    required String ownerUserId,
    required String draftType,
    required String entityId,
    required String payloadJson,
    DateTime? now,
  }) {
    return into(localDrafts).insertOnConflictUpdate(
      LocalDraftsCompanion.insert(
        ownerUserId: ownerUserId,
        draftType: draftType,
        entityId: entityId,
        payloadJson: payloadJson,
        updatedAt: now ?? DateTime.now().toUtc(),
      ),
    );
  }

  /// Enqueues an idempotent mutation into [SyncOutbox].
  Future<int> enqueueOutbox({
    required String ownerUserId,
    required String method,
    required String endpoint,
    required String payloadJson,
    DateTime? now,
  }) {
    return into(syncOutbox).insert(
      SyncOutboxCompanion.insert(
        ownerUserId: ownerUserId,
        method: method,
        endpoint: endpoint,
        payloadJson: payloadJson,
        createdAt: now ?? DateTime.now().toUtc(),
      ),
    );
  }

  /// Returns queued outbox items in FIFO order for [ownerUserId].
  Future<List<SyncOutboxData>> pendingOutboxItems(String ownerUserId) {
    return (select(syncOutbox)
          ..where((t) => t.ownerUserId.equals(ownerUserId))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
  }

  /// Wipes all cached records belonging to [ownerUserId] (used on logout/delete).
  Future<void> clearUserScope(String ownerUserId) async {
    await transaction(() async {
      await (delete(
        cachedDashboards,
      )..where((t) => t.ownerUserId.equals(ownerUserId))).go();
      await (delete(
        cachedLessonsAndNotes,
      )..where((t) => t.ownerUserId.equals(ownerUserId))).go();
      await (delete(
        cachedGames,
      )..where((t) => t.ownerUserId.equals(ownerUserId))).go();
      await (delete(
        cachedHomework,
      )..where((t) => t.ownerUserId.equals(ownerUserId))).go();
      await (delete(
        localDrafts,
      )..where((t) => t.ownerUserId.equals(ownerUserId))).go();
      await (delete(
        syncOutbox,
      )..where((t) => t.ownerUserId.equals(ownerUserId))).go();
    });
  }
}
