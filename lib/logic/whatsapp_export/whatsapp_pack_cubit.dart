import 'dart:math' as math;

import 'package:blob_flutter/configs/app/extensions/x_safe_cubit_mixin.dart';
import 'package:blob_flutter/configs/remote/api/api_error.dart';
import 'package:blob_flutter/configs/remote/api/collections/collections_repo.dart';
import 'package:blob_flutter/configs/utils/app_logger.dart';
import 'package:blob_flutter/data/local/app_database.dart';
import 'package:blob_flutter/data/models/collections/collection_model.dart';
import 'package:blob_flutter/data/models/common/subject_type.dart';
import 'package:blob_flutter/data/models/library/library_item.dart';
import 'package:blob_flutter/data/models/stickers/sticker_model.dart';
import 'package:blob_flutter/logic/whatsapp_export/whatsapp_sender.dart';
import 'package:blob_flutter/services/whatsapp_pack_builder.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// One sticker of the collection, and how it goes into the pack.
class PackItem extends Equatable {
  const PackItem(
    this.sticker, {
    this.picked = true,
    this.start = 0,
    this.length,
    this.withSound = true,
    this.failed = false,
  });

  final LibraryItem sticker;
  final bool picked;

  /// Seconds.
  final double start;

  /// Null means as much as fits.
  final double? length;
  final bool withSound;
  final bool failed;

  bool get isClip => sticker.stickerType != StickerType.image;

  /// Null when the server doesn't know.
  double? get duration =>
      sticker.durationMs == null ? null : sticker.durationMs! / 1000;

  bool get hasSound => sticker.hasAudio && withSound;

  /// What is sent.
  Clip get clip => (
    start: start,
    length:
        length ??
        math.max(
          WhatsappPackBuilder.minSeconds,
          math.min(duration ?? double.infinity, WhatsappPackBuilder.maxSeconds),
        ),
  );

  PackItem copyWith({
    bool? picked,
    double? start,
    double? length,
    bool? withSound,
    bool? failed,
  }) => PackItem(
    sticker,
    picked: picked ?? this.picked,
    start: start ?? this.start,
    length: length ?? this.length,
    withSound: withSound ?? this.withSound,
    failed: failed ?? this.failed,
  );

  @override
  List<Object?> get props => [
    sticker,
    picked,
    start,
    length,
    withSound,
    failed,
  ];
}

enum PackPhase { loading, ready, building, waiting, added }

enum PackProblem { load, stickers, notInstalled, refused }

class WhatsappPackState extends Equatable {
  const WhatsappPackState({
    this.phase = PackPhase.loading,
    this.collection,
    this.name = '',
    this.items = const [],
    this.done = 0,
    this.sent,
    this.problem,
    this.error,
  });

  final PackPhase phase;
  final CollectionModel? collection;
  final String name;
  final List<PackItem> items;

  /// Stickers prepared so far.
  final int done;

  /// What WhatsApp has, as [contents]. Null if it never got this pack.
  final List<Object?>? sent;
  final PackProblem? problem;
  final ApiError? error;

  bool get busy => phase == PackPhase.building || phase == PackPhase.waiting;

  List<PackItem> get picked => [
    for (final i in items)
      if (i.picked) i,
  ];

  /// WhatsApp doesn't mix still and moving stickers in one pack.
  bool get animated => picked.any((i) => i.isClip);

  /// Sheets and print packs in the collection.
  int get leftOut => (collection?.items.length ?? 0) - items.length;

  int get failed => picked.where((i) => i.failed).length;

  List<Object?> get contents => [
    name.trim(),
    for (final i in picked)
      (i.sticker.id, i.isClip ? i.clip : null, i.hasSound),
  ];

  bool get isUpdate => sent != null && !listEquals(sent, contents);

  WhatsappPackState copyWith({
    PackPhase? phase,
    CollectionModel? collection,
    String? name,
    List<PackItem>? items,
    int? done,
    List<Object?>? sent,
    PackProblem? problem,
    ApiError? error,
  }) => WhatsappPackState(
    phase: phase ?? this.phase,
    collection: collection ?? this.collection,
    name: name ?? this.name,
    items: items ?? this.items,
    done: done ?? this.done,
    sent: sent ?? this.sent,
    problem: problem,
    error: error,
  );

  @override
  List<Object?> get props => [
    phase,
    collection,
    name,
    items,
    done,
    sent,
    problem,
    error,
  ];
}

/// Makes a WhatsApp pack of a collection. Each collection has one, which is
/// updated when it is sent again.
class WhatsappPackCubit extends Cubit<WhatsappPackState> with XSafeEmitMixin {
  WhatsappPackCubit(this.slug, this._db) : super(const WhatsappPackState());

  final String slug;
  final AppDatabase _db;

  /// New on every visit, so an edited sticker isn't taken from an old file.
  final _revision = DateTime.now().millisecondsSinceEpoch.toRadixString(36);

  Future<void> load() async {
    xSafeEmit(state.copyWith(phase: PackPhase.loading));
    final r = await CollectionsRepo.get(slug);
    final c = r.data;
    if (c == null) {
      return xSafeEmit(
        state.copyWith(
          phase: PackPhase.ready,
          problem: PackProblem.load,
          error: r.error,
        ),
      );
    }
    final draft = await _draft(c.id);
    final saved = {
      if (draft != null)
        for (final row in await _rows(draft.id)) row.stickerId: row,
    };
    var room = WhatsappPackBuilder.maxStickers;
    final items = [
      for (final i in c.items)
        if (i.type == SubjectType.sticker)
          PackItem(
            i,
            picked: (saved[i.id]?.included ?? true) && room-- > 0,
            start: saved[i.id]?.trimStart ?? 0,
            length: saved[i.id]?.trimLength,
            withSound: saved[i.id]?.withSound ?? true,
          ),
    ];
    final name = draft?.name ?? c.displayTitle;
    final next = WhatsappPackState(
      phase: PackPhase.ready,
      collection: c,
      name: name.length > WhatsappPackBuilder.maxNameLength
          ? name.substring(0, WhatsappPackBuilder.maxNameLength)
          : name,
      items: items,
    );
    xSafeEmit(
      next.copyWith(
        sent: draft == null
            ? null
            : [
                draft.name,
                for (final row in saved.values)
                  if (row.included)
                    (
                      row.stickerId,
                      row.trimLength == null
                          ? null
                          : (start: row.trimStart, length: row.trimLength!),
                      row.withSound &&
                          items.any(
                            (i) =>
                                i.sticker.id == row.stickerId &&
                                i.sticker.hasAudio,
                          ),
                    ),
              ],
      ),
    );
  }

  Future<WhatsappPackDraft?> _draft(String collectionId) =>
      (_db.select(_db.whatsappPackDrafts)
            ..where((t) => t.collectionId.equals(collectionId))
            ..limit(1))
          .getSingleOrNull();

  Future<List<WhatsappPackSticker>> _rows(int packId) =>
      (_db.select(_db.whatsappPackStickers)
            ..where((t) => t.packId.equals(packId))
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .get();

  void rename(String name) => xSafeEmit(state.copyWith(name: name));

  /// False when the pack is full.
  bool toggle(PackItem item) {
    if (!item.picked &&
        state.picked.length >= WhatsappPackBuilder.maxStickers) {
      return false;
    }
    _replace(item, item.copyWith(picked: !item.picked, failed: false));
    return true;
  }

  void trim(PackItem item, Clip clip, {required bool withSound}) => _replace(
    item,
    item.copyWith(
      start: clip.start,
      length: clip.length,
      withSound: withSound,
      failed: false,
    ),
  );

  void _replace(PackItem old, PackItem now) => xSafeEmit(
    state.copyWith(
      items: [
        for (final i in state.items) i.sticker.id == old.sticker.id ? now : i,
      ],
    ),
  );

  Future<void> send() async {
    final collection = state.collection;
    if (state.busy || collection == null) return;
    final picked = state.picked;
    final animated = state.animated;
    final name = state.name.trim();
    // WhatsApp keeps the kind of a pack, so the other kind is another pack.
    final identifier = 'blob_c${collection.id}${animated ? '_a' : ''}';
    xSafeEmit(
      state.copyWith(
        phase: PackPhase.building,
        done: 0,
        items: [for (final i in state.items) i.copyWith(failed: false)],
      ),
    );

    final files = <String, PackFile>{};
    Object? failure;
    final queue = [...picked];
    Future<void> work() async {
      while (queue.isNotEmpty && !isClosed) {
        final item = queue.removeAt(0);
        try {
          files[item.sticker.id] = await WhatsappPackBuilder.prepare(
            identifier: identifier,
            revision: _revision,
            stickerId: item.sticker.id,
            animated: animated,
            clip: item.clip,
            withSound: item.hasSound,
          );
          xSafeEmit(state.copyWith(done: files.length));
        } catch (e) {
          appLog.warning('Sticker ${item.sticker.id} not prepared: $e');
          failure = e;
          _replace(item, item.copyWith(failed: true));
        }
      }
    }

    // The server converts two at a time.
    await Future.wait([work(), work()]);
    String? tray;
    if (failure == null && !isClosed) {
      try {
        tray = await WhatsappPackBuilder.prepareTray(
          identifier: identifier,
          revision: _revision,
          stickerId: picked.first.sticker.id,
          pictureUrl: picked.first.sticker.thumbUrl,
        );
      } catch (e) {
        appLog.warning('Pack icon not prepared: $e');
        failure = e;
      }
    }
    if (isClosed) return;
    if (tray == null) {
      return xSafeEmit(
        state.copyWith(
          phase: PackPhase.ready,
          problem: PackProblem.stickers,
          error: failure is DioException
              ? ApiError.fromDio(failure! as DioException)
              : const ApiError(),
        ),
      );
    }

    xSafeEmit(state.copyWith(phase: PackPhase.waiting));
    final answer = await WhatsappSender.send(
      identifier: identifier,
      name: name,
      tray: tray,
      animated: animated,
      files: [for (final i in picked) files[i.sticker.id]!],
    );
    if (answer != SendAnswer.added) {
      return xSafeEmit(
        state.copyWith(
          phase: PackPhase.ready,
          problem: switch (answer) {
            SendAnswer.notInstalled => PackProblem.notInstalled,
            SendAnswer.refused => PackProblem.refused,
            _ => null,
          },
        ),
      );
    }
    await _save(collection, identifier, name, tray, animated, files);
    xSafeEmit(state.copyWith(phase: PackPhase.added, sent: state.contents));
    await WhatsappPackBuilder.cleanUp(identifier, {
      tray,
      for (final f in files.values) ...[f.image, ?f.sound],
    });
  }

  Future<void> _save(
    CollectionModel collection,
    String identifier,
    String name,
    String tray,
    bool animated,
    Map<String, PackFile> files,
  ) => _db.transaction(() async {
    final old = await _draft(collection.id);
    if (old != null) {
      await (_db.delete(
        _db.whatsappPackStickers,
      )..where((t) => t.packId.equals(old.id))).go();
      await (_db.delete(
        _db.whatsappPackDrafts,
      )..where((t) => t.id.equals(old.id))).go();
    }
    final id = await _db
        .into(_db.whatsappPackDrafts)
        .insert(
          WhatsappPackDraftsCompanion.insert(
            identifier: identifier,
            collectionId: Value(collection.id),
            collectionSlug: Value(collection.slug),
            name: name,
            publisher: 'BLOB',
            trayPath: Value(tray),
            animated: Value(animated),
          ),
        );
    for (final (at, i) in state.items.indexed) {
      final file = files[i.sticker.id];
      await _db
          .into(_db.whatsappPackStickers)
          .insert(
            WhatsappPackStickersCompanion.insert(
              packId: id,
              stickerId: i.sticker.id,
              localPath: file?.image ?? '',
              soundPath: Value(file?.sound),
              sortOrder: Value(at),
              trimStart: Value(i.start),
              trimLength: Value(i.isClip ? i.clip.length : null),
              withSound: Value(i.withSound),
              included: Value(i.picked),
            ),
          );
    }
  });
}
