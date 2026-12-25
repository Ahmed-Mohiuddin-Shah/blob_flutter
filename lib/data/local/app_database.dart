import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

part 'app_database.g.dart';

class WhatsappPackDrafts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get identifier => text()();

  /// Null for packs from before they were made of collections.
  TextColumn get collectionId => text().nullable()();
  TextColumn get collectionSlug => text().nullable()();
  TextColumn get name => text()();
  TextColumn get publisher => text()();
  TextColumn get trayPath => text().nullable()();
  BoolColumn get animated => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class WhatsappPackStickers extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get packId => integer().references(WhatsappPackDrafts, #id)();
  TextColumn get stickerId => text()();
  TextColumn get localPath => text()();
  TextColumn get emoji => text().withDefault(const Constant('🙂'))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  TextColumn get soundPath => text().nullable()();

  /// Seconds. No length means as much as fits.
  RealColumn get trimStart => real().withDefault(const Constant(0))();
  RealColumn get trimLength => real().nullable()();
  BoolColumn get withSound => boolean().withDefault(const Constant(true))();

  /// False for a sticker of the collection that was left out.
  BoolColumn get included => boolean().withDefault(const Constant(true))();
}

@DriftDatabase(tables: [WhatsappPackDrafts, WhatsappPackStickers])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'blob_local'));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        final d = whatsappPackDrafts;
        final s = whatsappPackStickers;
        await m.addColumn(d, d.collectionId);
        await m.addColumn(d, d.collectionSlug);
        await m.addColumn(s, s.soundPath);
        await m.addColumn(s, s.trimStart);
        await m.addColumn(s, s.trimLength);
        await m.addColumn(s, s.withSound);
        await m.addColumn(s, s.included);
      }
    },
  );
}

AppDatabase? _db;
AppDatabase get appDatabase => _db ??= AppDatabase();

@visibleForTesting
set appDatabase(AppDatabase db) => _db = db;
