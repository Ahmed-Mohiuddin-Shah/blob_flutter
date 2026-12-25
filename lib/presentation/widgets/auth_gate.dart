import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/logic/auth/auth_cubit.dart';
import 'package:blob_flutter/logic/me/me_cubit.dart';
import 'package:blob_flutter/presentation/widgets/blob_motion.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Shows [child] to signed-in users, and with [needsUpload] only to members
/// who may create. Everyone else is told what is missing.
class AuthGate extends StatelessWidget {
  const AuthGate({
    super.key,
    required this.child,
    required this.title,
    this.needsUpload = false,
    this.actions = const [],
  });

  final Widget child;
  final String title;
  final bool needsUpload;

  /// Still offered on the sign-in page.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthCubit>().state;
    final me = context.watch<MeCubit>().state;
    final l10n = context.l10n;
    if (auth.isSignedIn && (!needsUpload || me.can.canUpload)) return child;

    final Widget body;
    if (!auth.isSignedIn) {
      body = MessageView(
        title: l10n.signInTitle,
        body: auth.failed
            ? l10n.signInFailed
            : auth.expired
            ? l10n.sessionExpired
            : l10n.signInBody,
        action: l10n.signIn,
        busy: auth.busy,
        primary: true,
        onAction: context.read<AuthCubit>().signIn,
      );
    } else if (me.me == null && me.loading) {
      body = const Padding(
        padding: EdgeInsets.all(Gap.xl),
        child: Center(child: BlobSpinner()),
      );
    } else if (me.me == null) {
      body = MessageView.error(
        context,
        me.error,
        onRetry: context.read<MeCubit>().load,
      );
    } else {
      body = MessageView(
        title: me.can.isActive ? l10n.membersOnlyTitle : l10n.inactiveTitle,
        body: me.can.isActive ? l10n.membersOnlyBody : l10n.inactiveBody,
      );
    }
    return ZuneScaffold(
      title: title.toLowerCase(),
      actions: actions,
      slivers: [SliverToBoxAdapter(child: body)],
    );
  }
}
