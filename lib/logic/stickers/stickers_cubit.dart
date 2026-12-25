import 'package:blob_flutter/configs/remote/api/stickers/stickers_repo.dart';
import 'package:blob_flutter/data/models/stickers/sticker_model.dart';
import 'package:blob_flutter/logic/common/paged_cubit.dart';

/// Public stickers, by category.
class StickersCubit extends PagedCubit<StickerModel> {
  StickersCubit() : super((cursor) => StickersRepo.list(cursor: cursor));

  Future<void> showCategory(String? slug) =>
      replace((cursor) => StickersRepo.list(category: slug, cursor: cursor));
}
