import 'package:blob_flutter/configs/app/theme/blob_tokens.dart';
import 'package:blob_flutter/configs/remote/api/api_error.dart';
import 'package:blob_flutter/l10n/app_localizations.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:flutter/material.dart';

export 'package:blob_flutter/configs/app/theme/blob_tokens.dart';

extension AppContextX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  /// Phone, tablet, wide tablet.
  int get gridColumns => switch (MediaQuery.sizeOf(this).width) {
    < 560 => 2,
    < 840 => 4,
    < 1200 => 5,
    _ => 6,
  };

  void toast(String message, {String? action, VoidCallback? onAction}) =>
      _show(message, isError: false, action: action, onAction: onAction);

  void toastError(ApiError? error) =>
      _show((error ?? const ApiError()).text(l10n), isError: true);

  void toastProblem(String message) => _show(message, isError: true);

  void _show(
    String message, {
    required bool isError,
    String? action,
    VoidCallback? onAction,
  }) {
    final t = blob;
    final ink = isError ? t.onDanger : t.paper;
    ScaffoldMessenger.of(this)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          backgroundColor: isError ? t.danger : t.ink,
          // Long messages need longer to read.
          duration: Duration(milliseconds: 2500 + message.length * 35),
          content: Row(
            children: [
              if (isError) ...[
                AppIcon(Assets.svgs.lucide.circleAlert, size: 20, color: ink),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Text(
                  message,
                  style: text.bodyMedium!.copyWith(color: ink),
                ),
              ),
            ],
          ),
          action: action == null
              ? null
              : SnackBarAction(
                  label: action,
                  textColor: ink,
                  onPressed: onAction ?? () {},
                ),
        ),
      );
  }
}
