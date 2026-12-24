import 'package:drift/native.dart';
import 'package:engrew_mob_app/core/storage/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('isolates dashboard cache and outbox per family user scope', () async {
    await db.upsertDashboardCache(
      ownerUserId: 'child-a',
      cacheKey: 'home',
      payloadJson: '{"coins":120}',
    );
    await db.upsertDashboardCache(
      ownerUserId: 'child-b',
      cacheKey: 'home',
      payloadJson: '{"coins":40}',
    );
    await db.enqueueOutbox(
      ownerUserId: 'child-a',
      method: 'POST',
      endpoint: '/games/g1/play',
      payloadJson: '{"score":100}',
    );

    final rowA = await db.readDashboardCache(
      ownerUserId: 'child-a',
      cacheKey: 'home',
    );
    final rowB = await db.readDashboardCache(
      ownerUserId: 'child-b',
      cacheKey: 'home',
    );
    expect(rowA?.payloadJson, '{"coins":120}');
    expect(rowB?.payloadJson, '{"coins":40}');
    expect((await db.pendingOutboxItems('child-a')).length, 1);

    await db.clearUserScope('child-a');
    expect(
      await db.readDashboardCache(ownerUserId: 'child-a', cacheKey: 'home'),
      isNull,
    );
    expect(await db.pendingOutboxItems('child-a'), isEmpty);
    expect(
      (await db.readDashboardCache(
        ownerUserId: 'child-b',
        cacheKey: 'home',
      ))?.payloadJson,
      '{"coins":40}',
    );
  });
}
