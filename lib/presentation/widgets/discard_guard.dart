import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/utils/xutils.dart';
import 'package:blob_flutter/presentation/widgets/blob_sheet.dart';
import 'package:flutter/material.dart';

/// Asks before Back throws away what was typed or picked.
class DiscardGuard extends StatelessWidget {
  const DiscardGuard({super.key, required this.changed, required this.child});

  final bool changed;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !changed,
    onPopInvokedWithResult: (popped, _) async {
      if (popped) return;
      final sure = await confirmAction(
        context,
        title: context.l10n.discardTitle,
        body: context.l10n.discardEditBody,
        action: context.l10n.discard,
      );
      if (sure && context.mounted) XUtils.safePop(context);
    },
    child: child,
  );
}
