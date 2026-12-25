import 'package:blob_flutter/configs/app/extensions/x_safe_cubit_mixin.dart';
import 'package:blob_flutter/configs/remote/api/api_error.dart';
import 'package:blob_flutter/configs/remote/api/collections/collections_repo.dart';
import 'package:blob_flutter/data/models/collections/collection_model.dart';
import 'package:blob_flutter/logic/library/library_cubit.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CollectionPickerState extends Equatable {
  const CollectionPickerState({
    this.collections = const [],
    this.holding = const {},
    this.saving = const {},
    this.loading = true,
    this.error,
  });

  final List<CollectionModel> collections;

  /// Collections that already contain the item.
  final Set<String> holding;
  final Set<String> saving;
  final bool loading;
  final ApiError? error;

  CollectionPickerState copyWith({
    List<CollectionModel>? collections,
    Set<String>? holding,
    Set<String>? saving,
    bool? loading,
    ApiError? error,
  }) => CollectionPickerState(
    collections: collections ?? this.collections,
    holding: holding ?? this.holding,
    saving: saving ?? this.saving,
    loading: loading ?? this.loading,
    error: error,
  );

  @override
  List<Object?> get props => [collections, holding, saving, loading, error];
}

/// "Add to collection" for one sticker, sheet or pack.
class CollectionPickerCubit extends Cubit<CollectionPickerState>
    with XSafeEmitMixin {
  CollectionPickerCubit(this.item) : super(const CollectionPickerState());

  final SubjectKey item;

  Future<void> load() async {
    xSafeEmit(state.copyWith(loading: true));
    final r = await CollectionsRepo.mine(
      containsType: item.type,
      containsId: item.id,
    );
    xSafeEmit(
      state.copyWith(
        loading: false,
        collections: r.data?.collections,
        holding: r.data?.holding,
        error: r.error,
      ),
    );
  }

  Future<void> toggle(CollectionModel c) async {
    final slug = c.slug;
    if (slug == null || state.saving.contains(c.id)) return;
    final held = state.holding.contains(c.id);
    xSafeEmit(state.copyWith(saving: {...state.saving, c.id}));
    final r = held
        ? await CollectionsRepo.removeItem(slug, item.type, item.id)
        : await CollectionsRepo.addItem(slug, item.type, item.id);
    final ok = r.error == null;
    xSafeEmit(
      state.copyWith(
        saving: {...state.saving}..remove(c.id),
        holding: !ok
            ? null
            : held
            ? ({...state.holding}..remove(c.id))
            : {...state.holding, c.id},
        collections: !ok
            ? null
            : [
                for (final x in state.collections)
                  x.id == c.id
                      ? x.copyWith(itemCount: x.itemCount + (held ? -1 : 1))
                      : x,
              ],
        error: r.error,
      ),
    );
  }

  Future<CollectionModel?> createWithItem(String name) async {
    final r = await CollectionsRepo.create(name: name);
    final created = r.data;
    if (created == null) {
      xSafeEmit(state.copyWith(error: r.error));
      return null;
    }
    xSafeEmit(state.copyWith(collections: [created, ...state.collections]));
    await toggle(created);
    return created;
  }
}
