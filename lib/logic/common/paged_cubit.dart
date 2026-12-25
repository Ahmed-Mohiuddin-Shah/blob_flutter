import 'package:blob_flutter/configs/app/extensions/x_safe_cubit_mixin.dart';
import 'package:blob_flutter/configs/remote/api/api_call.dart';
import 'package:blob_flutter/configs/remote/api/api_error.dart';
import 'package:blob_flutter/data/models/common/cursor_page.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PagedState<T> extends Equatable {
  const PagedState({
    this.items = const [],
    this.nextCursor,
    this.loading = true,
    this.loadingMore = false,
    this.error,
  });

  final List<T> items;
  final String? nextCursor;

  /// First page is on its way. [items] may still show the previous result.
  final bool loading;
  final bool loadingMore;
  final ApiError? error;

  bool get hasMore => nextCursor != null && nextCursor!.isNotEmpty;
  bool get isEmpty => !loading && error == null && items.isEmpty;

  @override
  List<Object?> get props => [items, nextCursor, loading, loadingMore, error];
}

typedef PageFetcher<T> = Future<ApiResult<CursorPage<T>>> Function(
  String? cursor,
);

/// Load, refresh and page through any cursor list.
class PagedCubit<T> extends Cubit<PagedState<T>> with XSafeEmitMixin {
  PagedCubit(this._fetch) : super(PagedState<T>());

  PageFetcher<T> _fetch;

  /// Bumped on every reload, so answers to an older request are dropped.
  int _generation = 0;

  /// Some lists drop items after loading. Skips pages with nothing left, so
  /// "empty" always means there is nothing.
  Future<ApiResult<CursorPage<T>>> _next(String? cursor) async {
    final generation = _generation;
    var r = await _fetch(cursor);
    for (var skipped = 0; skipped < 20; skipped++) {
      final page = r.data;
      final next = page?.nextCursor ?? '';
      if (page == null || page.items.isNotEmpty || next.isEmpty) break;
      if (generation != _generation) break;
      r = await _fetch(next);
    }
    return r;
  }

  Future<void> load() async {
    final generation = ++_generation;
    xSafeEmit(PagedState(items: state.items));
    final r = await _next(null);
    if (generation != _generation) return;
    xSafeEmit(
      PagedState(
        loading: false,
        items: r.data?.items ?? state.items,
        nextCursor: r.data?.nextCursor,
        error: r.error,
      ),
    );
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.loading || state.loadingMore) return;
    final generation = _generation;
    final cursor = state.nextCursor;
    xSafeEmit(
      PagedState(
        loading: false,
        loadingMore: true,
        items: state.items,
        nextCursor: cursor,
      ),
    );
    final r = await _next(cursor);
    if (generation != _generation) return;
    xSafeEmit(
      PagedState(
        loading: false,
        items: [...state.items, ...?r.data?.items],
        // Keep the cursor after a failure so "try again" picks up from here.
        nextCursor: r.error == null ? r.data?.nextCursor : cursor,
        error: r.error,
      ),
    );
  }

  /// Different query: old results no longer apply.
  Future<void> replace(PageFetcher<T> fetch) {
    _fetch = fetch;
    xSafeEmit(PagedState<T>());
    return load();
  }

  void removeWhere(bool Function(T item) test) => xSafeEmit(
    PagedState(
      loading: state.loading,
      items: [
        for (final i in state.items)
          if (!test(i)) i,
      ],
      nextCursor: state.nextCursor,
      error: state.error,
    ),
  );
}
