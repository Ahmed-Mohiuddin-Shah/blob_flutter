import 'package:blob_flutter/configs/remote/api/api_error.dart';
import 'package:blob_flutter/configs/remote/api/collections/collections_repo.dart';
import 'package:blob_flutter/data/models/collections/collection_model.dart';
import 'package:blob_flutter/data/models/library/library_item.dart';
import 'package:blob_flutter/logic/common/item_cubit.dart';

class CollectionDetailCubit extends ItemCubit<CollectionModel> {
  CollectionDetailCubit(this.slug) : super(() => CollectionsRepo.get(slug));

  final String slug;

  Future<ApiError?> remove(LibraryItem item) async {
    final before = state.data;
    if (before == null) return null;
    update(
      before.copyWith(
        items: [
          for (final i in before.items)
            if (i != item) i,
        ],
        itemCount: before.itemCount - 1,
      ),
    );
    final r = await CollectionsRepo.removeItem(slug, item.type, item.id);
    if (r.error != null) update(before);
    return r.error;
  }

  Future<ApiError?> putBack(LibraryItem item) async {
    final r = await CollectionsRepo.addItem(slug, item.type, item.id);
    if (r.error == null) await load();
    return r.error;
  }
}
