import 'package:blob_flutter/configs/app/extensions/x_safe_cubit_mixin.dart';
import 'package:blob_flutter/configs/remote/api/api_error.dart';
import 'package:blob_flutter/configs/remote/api/search/search_repo.dart';
import 'package:blob_flutter/data/models/me/capabilities.dart';
import 'package:blob_flutter/data/models/search/search_models.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SearchState extends Equatable {
  const SearchState({
    this.query = '',
    this.mode = SearchMode.keywords,
    this.scope = SearchScope.all,
    this.media,
    this.suggestions = const [],
    this.results,
    this.loading = false,
    this.error,
  });

  final String query;
  final SearchMode mode;
  final SearchScope scope;
  final SearchMedia? media;
  final List<String> suggestions;

  /// Null until something has been searched.
  final SearchResults? results;
  final bool loading;
  final ApiError? error;

  bool get canSearch => query.trim().isNotEmpty || media != null;

  SearchState copyWith({
    String? query,
    SearchMode? mode,
    SearchScope? scope,
    SearchMedia? Function()? media,
    List<String>? suggestions,
    SearchResults? Function()? results,
    bool? loading,
    ApiError? error,
  }) => SearchState(
    query: query ?? this.query,
    mode: mode ?? this.mode,
    scope: scope ?? this.scope,
    media: media == null ? this.media : media(),
    suggestions: suggestions ?? this.suggestions,
    results: results == null ? this.results : results(),
    loading: loading ?? this.loading,
    error: error,
  );

  @override
  List<Object?> get props => [
    query,
    mode,
    scope,
    media,
    suggestions,
    results,
    loading,
    error,
  ];
}

class SearchCubit extends Cubit<SearchState> with XSafeEmitMixin {
  SearchCubit({String initialQuery = '', required SearchMode mode})
    : super(SearchState(query: initialQuery, mode: mode));

  int _generation = 0;
  int _typing = 0;

  Future<void> type(String q) async {
    xSafeEmit(state.copyWith(query: q));
    final turn = ++_typing;
    if (q.trim().length < 2) {
      xSafeEmit(state.copyWith(suggestions: const []));
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (turn != _typing) return;
    final r = await SearchRepo.suggest(q.trim());
    if (turn != _typing) return;
    xSafeEmit(state.copyWith(suggestions: r.data ?? const []));
  }

  Future<void> run([String? q]) async {
    _typing++;
    xSafeEmit(state.copyWith(query: q, suggestions: const []));
    if (!state.canSearch) return clear();
    final generation = ++_generation;
    xSafeEmit(state.copyWith(loading: true));
    final query = state.query.trim();
    final media = state.media;
    final r = media != null || state.mode == SearchMode.agent
        ? await SearchRepo.agent(q: query, media: media)
        : await SearchRepo.search(
            q: query,
            mode: state.mode,
            scope: state.scope,
          );
    if (generation != _generation) return;
    xSafeEmit(
      state.copyWith(
        loading: false,
        results: () => r.data ?? state.results,
        error: r.error,
      ),
    );
  }

  Future<void> setMode(SearchMode mode) async {
    xSafeEmit(state.copyWith(mode: mode));
    if (state.canSearch) await run();
  }

  Future<void> setScope(SearchScope scope) async {
    xSafeEmit(state.copyWith(scope: scope));
    if (state.canSearch) await run();
  }

  Future<void> setMedia(SearchMedia? media) async {
    xSafeEmit(state.copyWith(media: () => media));
    await run();
  }

  void clear() {
    _generation++;
    xSafeEmit(SearchState(mode: state.mode, scope: state.scope));
  }
}
