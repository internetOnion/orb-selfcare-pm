// dart format width=80
// ignore_for_file: unused_local_variable, unused_import
import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:orb_pm/data/db/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';

import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('simple database migrations', () {
    // These simple tests verify all possible schema updates with a simple (no
    // data) migration. This is a quick way to ensure that written database
    // migrations properly alter the schema.
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group('from $fromVersion', () {
        for (final toVersion in versions.skip(i + 1)) {
          test('to $toVersion', () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = AppDatabase(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  // A v1 install's check-ins, tags and links must survive the upgrade to v2
  // unchanged (PMG6-138).
  test('migration from v1 to v2 does not corrupt data', () async {
    const created = 1795000000; // Unix seconds, as drift stores dates.
    final oldCheckInsData = <v1.CheckInsData>[
      const v1.CheckInsData(
        id: 1,
        day: '2026-11-18',
        level: 4,
        emotion: 'happy',
        note: 'Good walk',
        createdAt: created,
        updatedAt: created,
      ),
      const v1.CheckInsData(
        id: 2,
        day: '2026-11-19',
        level: 1,
        createdAt: created + 86400,
        updatedAt: created + 90000,
      ),
    ];
    final expectedNewCheckInsData = <v2.CheckInsData>[
      const v2.CheckInsData(
        id: 1,
        day: '2026-11-18',
        level: 4,
        emotion: 'happy',
        note: 'Good walk',
        createdAt: created,
        updatedAt: created,
      ),
      const v2.CheckInsData(
        id: 2,
        day: '2026-11-19',
        level: 1,
        createdAt: created + 86400,
        updatedAt: created + 90000,
      ),
    ];

    final oldTagsData = <v1.TagsData>[
      const v1.TagsData(id: 'work', label: 'Work', sortOrder: 0, isPrimary: 1),
      const v1.TagsData(
        id: 'travel',
        label: 'Travel',
        sortOrder: 16,
        isPrimary: 0,
      ),
    ];
    final expectedNewTagsData = <v2.TagsData>[
      const v2.TagsData(id: 'work', label: 'Work', sortOrder: 0, isPrimary: 1),
      const v2.TagsData(
        id: 'travel',
        label: 'Travel',
        sortOrder: 16,
        isPrimary: 0,
      ),
    ];

    final oldCheckInTagsData = <v1.CheckInTagsData>[
      const v1.CheckInTagsData(checkInId: 1, tagId: 'work'),
      const v1.CheckInTagsData(checkInId: 1, tagId: 'travel'),
    ];
    final expectedNewCheckInTagsData = <v2.CheckInTagsData>[
      const v2.CheckInTagsData(checkInId: 1, tagId: 'work'),
      const v2.CheckInTagsData(checkInId: 1, tagId: 'travel'),
    ];

    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 2,
      createOld: v1.DatabaseAtV1.new,
      createNew: v2.DatabaseAtV2.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.checkIns, oldCheckInsData);
        batch.insertAll(oldDb.tags, oldTagsData);
        batch.insertAll(oldDb.checkInTags, oldCheckInTagsData);
      },
      validateItems: (newDb) async {
        expect(
          expectedNewCheckInsData,
          await newDb.select(newDb.checkIns).get(),
        );
        expect(expectedNewTagsData, await newDb.select(newDb.tags).get());
        expect(
          expectedNewCheckInTagsData,
          await newDb.select(newDb.checkInTags).get(),
        );
      },
    );
  });
}
