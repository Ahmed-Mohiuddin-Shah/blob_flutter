import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/data/models/stickers/sticker_model.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/name_text.dart';
import 'package:flutter/material.dart';

/// Short review state for the user's own stickers. Null when it is live.
String? stickerStatus(BuildContext context, StickerModel s) {
  final l10n = context.l10n;
  if (s.processingStatus == Processing.failed) return l10n.statusFailed;
  return switch (s.moderationStatus) {
    Moderation.draft => l10n.statusDraft,
    Moderation.pending => l10n.statusPending,
    Moderation.needsEdit => l10n.statusNeedsEdit,
    Moderation.rejected => l10n.statusRejected,
    null || Moderation.approved =>
      s.processingStatus == Processing.processing
          ? l10n.statusProcessing
          : null,
    _ => l10n.statusHidden,
  };
}

/// The review state in full, with the reviewer's note.
class StatusBanner extends StatelessWidget {
  const StatusBanner({super.key, required this.sticker});

  final StickerModel sticker;

  @override
  Widget build(BuildContext context) {
    final status = stickerStatus(context, sticker);
    if (status == null) return const SizedBox.shrink();
    final note = sticker.moderationNote;
    final urgent =
        sticker.moderationStatus == Moderation.needsEdit ||
        sticker.moderationStatus == Moderation.rejected ||
        sticker.processingStatus == Processing.failed;
    return NoticeBox(
      icon: urgent ? Assets.svgs.lucide.circleAlert : Assets.svgs.lucide.clock,
      title: status,
      body: note?.isNotEmpty == true
          ? note
          : sticker.moderationStatus == Moderation.pending
          ? context.l10n.pendingBody
          : null,
      color: urgent ? context.blob.danger : null,
    );
  }
}

class NoticeBox extends StatelessWidget {
  const NoticeBox({
    super.key,
    required this.title,
    this.body,
    this.icon,
    this.color,
  });

  final String title;
  final String? body;
  final SvgGenImage? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: context.blob.surface,
      borderRadius: BorderRadius.circular(Corner.field),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppIcon(icon ?? Assets.svgs.lucide.info, color: color),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: context.text.titleMedium!.copyWith(color: color),
              ),
              if (body != null) ...[
                const SizedBox(height: 4),
                NameText(body!, style: context.text.bodyMedium!),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}
