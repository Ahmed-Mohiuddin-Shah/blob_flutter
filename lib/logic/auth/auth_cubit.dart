import 'package:blob_flutter/configs/app/extensions/x_safe_cubit_mixin.dart';
import 'package:blob_flutter/configs/app/global/app_globals.dart';
import 'package:blob_flutter/configs/remote/api/auth/zitadel_auth.dart';
import 'package:blob_flutter/configs/remote/api/token_refresher.dart';
import 'package:blob_flutter/configs/utils/app_logger.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

enum AuthStatus { unknown, signedOut, signedIn }

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.busy = false,
    this.creating = false,
    this.failed = false,
    this.expired = false,
  });

  final AuthStatus status;
  final bool busy;

  /// Busy with a new account rather than a sign-in.
  final bool creating;

  /// The last sign-in went wrong. Closing the browser doesn't count.
  final bool failed;

  /// Signed out by the server, not by the user.
  final bool expired;

  bool get isSignedIn => status == AuthStatus.signedIn;

  @override
  List<Object?> get props => [status, busy, creating, failed, expired];
}

class AuthCubit extends Cubit<AuthState> with XSafeEmitMixin {
  AuthCubit() : super(const AuthState()) {
    TokenRefresher.onSessionExpired = () => _signedOut(expired: true);
  }

  Future<void> restoreSession() async {
    final has = await ZitadelAuth.hasSession();
    if (!has) return xSafeEmit(const AuthState(status: AuthStatus.signedOut));
    xSafeEmit(const AuthState(status: AuthStatus.signedIn));
    await AppGlobals.meCubit.load();
  }

  Future<bool> signIn({bool create = false}) async {
    xSafeEmit(AuthState(status: state.status, busy: true, creating: create));
    final result = await ZitadelAuth.signIn(create: create);
    final ok = result == SignInResult.signedIn;
    if (ok) await AppGlobals.meCubit.load();
    xSafeEmit(
      AuthState(
        status: ok ? AuthStatus.signedIn : AuthStatus.signedOut,
        failed: result == SignInResult.failed,
      ),
    );
    return ok;
  }

  Future<void> signOut() async {
    await ZitadelAuth.signOut();
    await _signedOut();
  }

  Future<void> _signedOut({bool expired = false}) async {
    xSafeEmit(AuthState(status: AuthStatus.signedOut, expired: expired));
    AppGlobals.meCubit.clear();
    AppGlobals.libraryCubit.clear();
    try {
      // Private and pending pictures must not outlive the session.
      await DefaultCacheManager().emptyCache();
    } catch (e) {
      appLog.warning('Could not empty the image cache: $e');
    }
  }
}
