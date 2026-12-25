import 'package:blob_flutter/configs/app/extensions/x_safe_cubit_mixin.dart';
import 'package:blob_flutter/configs/remote/api/api_error.dart';
import 'package:blob_flutter/configs/remote/api/favourites/favourites_repo.dart';
import 'package:blob_flutter/configs/remote/api/stickers/stickers_repo.dart';
import 'package:blob_flutter/data/models/categories/category_model.dart';
import 'package:blob_flutter/data/models/common/subject_type.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

typedef SubjectKey = ({SubjectType type, String id});

class LibraryState extends Equatable {
  const LibraryState({
    this.favourites = const {},
    this.likes = const {},
    this.categories = const [],
  });

  /// Favourites changed in this session. They win over what a list loaded.
  final Map<SubjectKey, bool> favourites;
  final Map<SubjectKey, int> likes;
  final List<CategoryModel> categories;

  bool isFavourite(SubjectKey key, {required bool loaded}) =>
      favourites[key] ?? loaded;

  LibraryState copyWith({
    Map<SubjectKey, bool>? favourites,
    Map<SubjectKey, int>? likes,
    List<CategoryModel>? categories,
  }) => LibraryState(
    favourites: favourites ?? this.favourites,
    likes: likes ?? this.likes,
    categories: categories ?? this.categories,
  );

  @override
  List<Object?> get props => [favourites, likes, categories];
}

/// App-wide: a heart tapped on a card is also filled on the detail page.
class LibraryCubit extends Cubit<LibraryState> with XSafeEmitMixin {
  LibraryCubit() : super(const LibraryState());

  final Set<SubjectKey> _saving = {};

  /// Shows the change at once and puts it back if the server refuses.
  Future<ApiError?> setFavourite(SubjectKey key, bool value) async {
    if (!_saving.add(key)) return null;
    final before = state.favourites[key] ?? !value;
    _put(key, value);
    final r = await FavouritesRepo.set(key.type, key.id, favourited: value);
    _saving.remove(key);
    if (r.error != null) {
      _put(key, before);
      return r.error;
    }
    final likes = r.data?.likes;
    if (likes != null) {
      xSafeEmit(state.copyWith(likes: {...state.likes, key: likes}));
    }
    return null;
  }

  void _put(SubjectKey key, bool value) =>
      xSafeEmit(state.copyWith(favourites: {...state.favourites, key: value}));

  Future<void> loadCategories() async {
    if (state.categories.isNotEmpty) return;
    final r = await StickersRepo.categories();
    if (r.data != null) xSafeEmit(state.copyWith(categories: r.data));
  }

  /// Another account may sign in next.
  void clear() => xSafeEmit(LibraryState(categories: state.categories));
}
