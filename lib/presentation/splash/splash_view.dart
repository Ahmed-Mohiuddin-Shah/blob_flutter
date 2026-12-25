import 'dart:math' as math;

import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/routes/pending_deep_link.dart';
import 'package:blob_flutter/configs/utils/xutils.dart';
import 'package:blob_flutter/data/models/app_version/app_version_check_model.dart';
import 'package:blob_flutter/logic/app_version/app_version_cubit.dart';
import 'package:blob_flutter/logic/splash/splash_cubit.dart';
import 'package:blob_flutter/presentation/widgets/blob_button.dart';
import 'package:blob_flutter/presentation/widgets/liquid.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SplashCubit()..boot(),
    child: BlocConsumer<SplashCubit, SplashState>(
      listenWhen: (_, s) => s.phase == SplashPhase.ready,
      listener: (context, _) {
        final version = context.read<AppVersionCubit>().state;
        final store = version.check?.storeUrl;
        if (version.isSuggestUpdate && store != null) {
          context.toast(
            version.check?.message ?? context.l10n.updateSuggested,
            action: context.l10n.update,
            onAction: () => XUtils.launchURL(store),
          );
        }
        PendingDeepLink.consumeAfterSplash(context);
      },
      builder: (context, state) => Scaffold(
        body: state.phase == SplashPhase.forceUpdate
            ? _ForceUpdate(context.read<AppVersionCubit>().state.check)
            : LavaBackdrop(
                child: SizedBox.expand(
                  child: Center(
                    child: BlobMark(
                      width: math.min(
                        MediaQuery.sizeOf(context).shortestSide * .72,
                        420,
                      ),
                    ),
                  ),
                ),
              ),
      ),
    ),
  );
}

class _ForceUpdate extends StatelessWidget {
  const _ForceUpdate(this.check);

  final AppVersionCheckModel? check;

  @override
  Widget build(BuildContext context) {
    final store = check?.storeUrl;
    final ink = context.blob.ink;
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Gap.page),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const BlobMark(width: 180),
              const SizedBox(height: Gap.l),
              Text(
                check?.heading ?? context.l10n.updateNeeded,
                style: context.text.displayMedium!.copyWith(color: ink),
              ),
              const SizedBox(height: Gap.m),
              Text(
                check?.message ?? context.l10n.updateNeededBody,
                style: context.text.bodyLarge!.copyWith(color: ink),
              ),
              if (store != null) ...[
                const SizedBox(height: Gap.l),
                BlobButton(
                  label: context.l10n.update,
                  onPressed: () => XUtils.launchURL(store),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
