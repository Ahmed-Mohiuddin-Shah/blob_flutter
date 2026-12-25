import 'package:blob_flutter/configs/utils/app_logger.dart';
import 'package:blob_flutter/services/whatsapp_pack_builder.dart';
import 'package:flutter/services.dart';
import 'package:whatsapp_stickers_exporter/exceptions.dart';

enum SendAnswer { added, cancelled, notInstalled, refused }

/// Opens WhatsApp with a finished pack and waits for the person's answer.
abstract final class WhatsappSender {
  static Future<SendAnswer> send({
    required String identifier,
    required String name,
    required String tray,
    required bool animated,
    required List<PackFile> files,
  }) async {
    try {
      await WhatsappPackBuilder.send(
        identifier: identifier,
        name: name,
        tray: tray,
        animated: animated,
        files: files,
      );
      return SendAnswer.added;
    } on WhatsappStickersException catch (e) {
      final cause = e.cause ?? '';
      // An update: WhatsApp has the pack and fetches what changed.
      if (cause == 'already_added') return SendAnswer.added;
      if (cause == 'cancelled') return SendAnswer.cancelled;
      appLog.warning('WhatsApp refused: $cause');
      return cause.contains('not installed')
          ? SendAnswer.notInstalled
          : SendAnswer.refused;
    } on MissingPluginException {
      return SendAnswer.notInstalled;
    }
  }
}
