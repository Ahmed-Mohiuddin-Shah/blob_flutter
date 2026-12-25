import 'package:blob_flutter/configs/app/extensions/x_safe_cubit_mixin.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Ordered multi-select with a limit. Order becomes order on the page.
class SelectionCubit<T> extends Cubit<List<T>> with XSafeEmitMixin {
  SelectionCubit({
    required this.idOf,
    required this.max,
    List<T> initial = const [],
  }) : _initial = initial.take(max).toList(),
       super(initial.take(max).toList());

  final String Function(T item) idOf;
  final int max;
  List<T> _initial;

  bool get isChanged => !listEquals(state, _initial);

  bool get isFull => state.length >= max;

  int indexOf(T item) => state.indexWhere((e) => idOf(e) == idOf(item));

  /// The selection was used. Leaving no longer loses it.
  void done() {
    _initial = const [];
    xSafeEmit(const []);
  }

  /// False when the limit stopped it.
  bool toggle(T item) {
    final at = indexOf(item);
    if (at >= 0) {
      xSafeEmit([...state]..removeAt(at));
      return true;
    }
    if (isFull) return false;
    xSafeEmit([...state, item]);
    return true;
  }
}
