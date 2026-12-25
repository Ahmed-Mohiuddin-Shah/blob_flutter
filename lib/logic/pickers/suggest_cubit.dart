import 'package:blob_flutter/configs/app/extensions/x_safe_cubit_mixin.dart';
import 'package:blob_flutter/configs/remote/api/api_call.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Suggestions while typing. Only the answer to the latest text is shown.
class SuggestCubit<T> extends Cubit<List<T>> with XSafeEmitMixin {
  SuggestCubit(this._fetch) : super(const []);

  final Future<ApiResult<List<T>>> Function(String q) _fetch;
  int _turn = 0;

  Future<void> type(String q) async {
    final turn = ++_turn;
    if (q.trim().isEmpty) return clear();
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (turn != _turn) return;
    final r = await _fetch(q.trim());
    if (turn == _turn) xSafeEmit(r.data ?? const []);
  }

  void clear() {
    _turn++;
    xSafeEmit(const []);
  }
}
