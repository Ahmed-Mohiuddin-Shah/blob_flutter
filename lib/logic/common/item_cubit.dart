import 'package:blob_flutter/configs/app/extensions/x_safe_cubit_mixin.dart';
import 'package:blob_flutter/configs/remote/api/api_call.dart';
import 'package:blob_flutter/configs/remote/api/api_error.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ItemState<T> extends Equatable {
  const ItemState({this.data, this.loading = true, this.error});

  final T? data;
  final bool loading;
  final ApiError? error;

  @override
  List<Object?> get props => [data, loading, error];
}

/// Loads one thing. Reloading keeps the current data on screen.
class ItemCubit<T> extends Cubit<ItemState<T>> with XSafeEmitMixin {
  ItemCubit(this._fetch) : super(ItemState<T>());

  final Future<ApiResult<T>> Function() _fetch;

  Future<void> load() async {
    xSafeEmit(ItemState(data: state.data));
    final r = await _fetch();
    xSafeEmit(
      ItemState(data: r.data ?? state.data, loading: false, error: r.error),
    );
  }

  void update(T data) => xSafeEmit(ItemState(data: data, loading: false));
}
