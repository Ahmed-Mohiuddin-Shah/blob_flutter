import 'package:blob_flutter/configs/app/extensions/x_safe_cubit_mixin.dart';
import 'package:blob_flutter/configs/remote/api/api_error.dart';
import 'package:blob_flutter/configs/remote/api/collections/collections_repo.dart';
import 'package:blob_flutter/data/local/app_database.dart';
import 'package:blob_flutter/data/models/collections/collection_model.dart';
import 'package:blob_flutter/logic/whatsapp_export/whatsapp_sender.dart';
import 'package:drift/drift.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class WhatsappPacksState extends Equatable {
  const WhatsappPacksState({
    this.loading = true,
    this.collections = const [],
    this.sent = const [],
    this.error,
  });

  final bool loading;
  final List<CollectionModel> collections;

  /// Packs WhatsApp has, newest first.
  final List<WhatsappPackDraft> sent;
  final ApiError? error;

  bool isSent(CollectionModel c) => sent.any((p) => p.collectionId == c.id);

  /// Made of other people's collections, or before packs had a collection.
  List<WhatsappPackDraft> get others => [
    for (final p in sent)
      if (!collections.any((c) => c.id == p.collectionId)) p,
  ];

  @override
  List<Object?> get props => [loading, collections, sent, error];
}

/// The member's collections and the packs already in WhatsApp.
class WhatsappPacksCubit extends Cubit<WhatsappPacksState> with XSafeEmitMixin {
  WhatsappPacksCubit(this._db) : super(const WhatsappPacksState());

  final AppDatabase _db;

  Future<void> load() async {
    final sent = await (_db.select(
      _db.whatsappPackDrafts,
    )..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])).get();
    xSafeEmit(WhatsappPacksState(collections: state.collections, sent: sent));
    final r = await CollectionsRepo.mine();
    xSafeEmit(
      WhatsappPacksState(
        loading: false,
        collections: r.data?.collections ?? state.collections,
        sent: sent,
        error: r.error,
      ),
    );
  }

  /// For packs without a collection: the files are still on the phone.
  Future<SendAnswer> sendAgain(WhatsappPackDraft pack) async {
    final rows =
        await (_db.select(_db.whatsappPackStickers)
              ..where((t) => t.packId.equals(pack.id) & t.included)
              ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
            .get();
    return WhatsappSender.send(
      identifier: pack.identifier,
      name: pack.name,
      tray: pack.trayPath ?? '',
      animated: pack.animated,
      files: [for (final r in rows) (image: r.localPath, sound: r.soundPath)],
    );
  }
}
