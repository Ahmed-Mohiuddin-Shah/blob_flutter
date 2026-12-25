import 'package:blob_flutter/configs/app/extensions/x_safe_cubit_mixin.dart';
import 'package:blob_flutter/configs/remote/api/api_error.dart';
import 'package:blob_flutter/configs/remote/api/stickers/stickers_repo.dart';
import 'package:blob_flutter/data/models/stickers/sticker_model.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class StickerDetailState extends Equatable {
  const StickerDetailState({
    this.sticker,
    this.related = const [],
    this.loading = true,
    this.error,
  });

  final StickerModel? sticker;
  final List<StickerModel> related;
  final bool loading;
  final ApiError? error;

  @override
  List<Object?> get props => [sticker, related, loading, error];
}

class StickerDetailCubit extends Cubit<StickerDetailState> with XSafeEmitMixin {
  /// [preview] is the card that was tapped; it shows while the rest loads.
  StickerDetailCubit(this.idOrSlug, {StickerModel? preview})
    : super(StickerDetailState(sticker: preview));

  final String idOrSlug;

  Future<void> load() async {
    xSafeEmit(
      StickerDetailState(sticker: state.sticker, related: state.related),
    );
    // The card's id saves a slug lookup.
    final r = await StickersRepo.get(state.sticker?.id ?? idOrSlug);
    final sticker = r.data;
    xSafeEmit(
      StickerDetailState(
        sticker: sticker ?? state.sticker,
        related: state.related,
        loading: false,
        error: r.error,
      ),
    );
    if (sticker?.processingStatus == Processing.processing) {
      // Encoding takes seconds to minutes. Closing the page ends this.
      Future<void>.delayed(const Duration(seconds: 5), () {
        if (!isClosed) load();
      });
    }
    if (sticker?.categorySlug == null || state.related.isNotEmpty) return;
    // `/similar` is for admins; the same category is the closest public list.
    final related = await StickersRepo.list(category: sticker!.categorySlug);
    xSafeEmit(
      StickerDetailState(
        sticker: sticker,
        loading: false,
        related: [
          for (final s in related.data?.items ?? const <StickerModel>[])
            if (s.id != sticker.id) s,
        ].take(9).toList(),
      ),
    );
  }
}
