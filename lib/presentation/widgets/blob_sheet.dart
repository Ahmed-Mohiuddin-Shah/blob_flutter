import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:flutter/material.dart';

/// Bottom sheet with a light headline. Scrolls when it is taller than fits and
/// moves above the keyboard.
Future<T?> showBlobSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  constraints: const BoxConstraints(maxWidth: 640),
  builder: (context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        Gap.page,
        0,
        Gap.page,
        Gap.l + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: context.text.headlineMedium,
            ),
          ),
          const SizedBox(height: Gap.m),
          builder(context),
        ],
      ),
    ),
  ),
);

/// Asks before something that can't be taken back.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: context.blob.danger),
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

/// Row in a sheet, in settings or on the profile.
class ActionRow extends StatelessWidget {
  const ActionRow({
    super.key,
    required this.label,
    this.icon,
    this.detail,
    this.onTap,
    this.trailing,
    this.color,
    this.chevron = false,
  });

  final String label;
  final SvgGenImage? icon;
  final String? detail;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color? color;
  final bool chevron;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: onTap != null,
      child: InkWell(
        borderRadius: BorderRadius.circular(Corner.media),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                if (icon != null) ...[
                  AppIcon(icon!, color: color ?? context.blob.ink),
                  const SizedBox(width: Gap.m),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: context.text.titleMedium!.copyWith(color: color),
                      ),
                      if (detail != null)
                        Text(detail!, style: context.text.bodySmall),
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 12),
                  trailing!,
                ] else if (chevron)
                  AppIcon(
                    Assets.svgs.lucide.chevronRight,
                    size: 20,
                    color: context.blob.secondary,
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
