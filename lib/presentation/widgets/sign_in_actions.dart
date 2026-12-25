import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/logic/auth/auth_cubit.dart';
import 'package:blob_flutter/presentation/widgets/blob_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Sign in, or create an account. Both end signed in.
class SignInActions extends StatelessWidget {
  const SignInActions({super.key, this.onDone});

  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthCubit>().state;
    Widget button(String label, BlobButtonKind kind, {required bool create}) =>
        BlobButton(
          label: label,
          kind: kind,
          busy: auth.busy && auth.creating == create,
          onPressed: auth.busy
              ? null
              : () async {
                  final ok = await context.read<AuthCubit>().signIn(
                    create: create,
                  );
                  if (ok && context.mounted) onDone?.call();
                },
        );
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        button(context.l10n.signIn, BlobButtonKind.primary, create: false),
        button(context.l10n.createAccount, BlobButtonKind.quiet, create: true),
      ],
    );
  }
}
