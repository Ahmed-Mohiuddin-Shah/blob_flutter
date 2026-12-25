import 'package:blob_flutter/configs/app/extensions/x_safe_cubit_mixin.dart';
import 'package:blob_flutter/configs/remote/api/api_call.dart';
import 'package:blob_flutter/configs/remote/api/api_error.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SubmitState extends Equatable {
  const SubmitState({this.busy = false, this.error});

  final bool busy;
  final ApiError? error;

  @override
  List<Object?> get props => [busy, error];
}

/// Busy and error state for a single action. Ignores taps while running.
class SubmitCubit extends Cubit<SubmitState> with XSafeEmitMixin {
  SubmitCubit() : super(const SubmitState());

  Future<ApiResult<T>?> submit<T>(Future<ApiResult<T>> Function() call) async {
    if (state.busy) return null;
    xSafeEmit(const SubmitState(busy: true));
    final r = await call();
    xSafeEmit(SubmitState(error: r.error));
    return r;
  }
}
