import 'package:blob_flutter/configs/app/extensions/x_safe_cubit_mixin.dart';
import 'package:blob_flutter/configs/remote/api/api_error.dart';
import 'package:blob_flutter/configs/remote/api/auth/zitadel_auth.dart';
import 'package:blob_flutter/configs/remote/api/me/me_repo.dart';
import 'package:blob_flutter/data/models/me/capabilities.dart';
import 'package:blob_flutter/data/models/me/me_model.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MeState extends Equatable {
  const MeState({this.me, this.loading = false, this.error});

  final MeModel? me;
  final bool loading;
  final ApiError? error;

  Capabilities get can => Capabilities(me);

  @override
  List<Object?> get props => [me, loading, error];
}

class MeCubit extends Cubit<MeState> with XSafeEmitMixin {
  MeCubit() : super(const MeState());

  Future<void> load() async {
    xSafeEmit(MeState(me: state.me, loading: true));
    final r = await MeRepo.getMe();
    if (r.error?.kind == ApiErrorKind.signIn) await ZitadelAuth.logRefusal();
    xSafeEmit(MeState(me: r.data ?? state.me, error: r.error));
  }

  void clear() => xSafeEmit(const MeState());
}
