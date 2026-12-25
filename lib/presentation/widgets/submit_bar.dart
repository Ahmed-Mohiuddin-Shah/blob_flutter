import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/presentation/widgets/blob_button.dart';
import 'package:flutter/material.dart';

/// Main button of a form. While something is missing it is off and says what.
class SubmitBar extends StatelessWidget {
  const SubmitBar({
    super.key,
    required this.label,
    required this.onPressed,
    this.missing = const [],
    this.busy = false,
  });

  final String label;

  /// Labels of required fields that are still empty.
  final List<String> missing;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (missing.isNotEmpty && !busy)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            context.l10n.stillNeeded(missing.join(context.l10n.listComma)),
            style: context.text.bodySmall,
          ),
        ),
      BlobButton(
        label: label,
        kind: BlobButtonKind.primary,
        expand: true,
        busy: busy,
        onPressed: missing.isEmpty ? onPressed : null,
      ),
    ],
  );
}
