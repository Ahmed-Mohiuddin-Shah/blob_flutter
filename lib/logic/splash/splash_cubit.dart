import 'package:blob_flutter/configs/app/extensions/x_safe_cubit_mixin.dart';
import 'package:blob_flutter/configs/app/global/app_globals.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum SplashPhase { booting, forceUpdate, ready }

class SplashState extends Equatable {
  const SplashState({this.phase = SplashPhase.booting});

  final SplashPhase phase;

  @override
  List<Object?> get props => [phase];
}

class SplashCubit extends Cubit<SplashState> with XSafeEmitMixin {
  SplashCubit() : super(const SplashState());

  Future<void> boot() async {
    // Neither may hold up a cold start for longer than people will wait.
    await Future.wait([
      AppGlobals.authCubit.restoreSession(),
      AppGlobals.appVersionCubit.check(),
    ]).timeout(const Duration(seconds: 8), onTimeout: () => const []);
    final version = AppGlobals.appVersionCubit.state;
    xSafeEmit(
      SplashState(
        phase: version.isForceUpdate
            ? SplashPhase.forceUpdate
            : SplashPhase.ready,
      ),
    );
  }
}
