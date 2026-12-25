import 'dart:io';

import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/remote/api/api_call.dart';
import 'package:blob_flutter/configs/remote/api/api_parse.dart';
import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:blob_flutter/configs/utils/xutils.dart';
import 'package:blob_flutter/data/models/common/subject_type.dart';
import 'package:blob_flutter/data/models/stickers/sticker_model.dart';
import 'package:blob_flutter/logic/auth/auth_cubit.dart';
import 'package:blob_flutter/logic/library/library_cubit.dart';
import 'package:blob_flutter/logic/me/me_cubit.dart';
import 'package:blob_flutter/presentation/library/add_to_collection_sheet.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/blob_button.dart';
import 'package:blob_flutter/presentation/widgets/blob_sheet.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// The tapped card, so the detail page can open with its picture in place.
typedef StickerPreview = ({StickerModel sticker, Object heroTag});

/// What can be done with a sticker, collection or print from anywhere.
abstract final class LibraryActions {
  static void openSticker(BuildContext context, StickerModel s, Object tag) =>
      context.pushOrPopTo(
        RouteNames.sticker(s.slug ?? s.id),
        extra: (sticker: s, heroTag: tag),
      );

  static String path(SubjectType type, String slug) => switch (type) {
    SubjectType.sticker => RouteNames.sticker(slug),
    SubjectType.collection => RouteNames.collection(slug),
    SubjectType.sheet => RouteNames.sheet(slug),
    SubjectType.pack => RouteNames.pack(slug),
  };

  static void open(BuildContext context, SubjectType type, String slug) =>
      context.pushOrPopTo(path(type, slug));

  /// True when signed in, asking first if needed.
  static Future<bool> requireSignIn(BuildContext context) async {
    if (context.read<AuthCubit>().state.isSignedIn) return true;
    return await showBlobSheet<bool>(
          context,
          title: context.l10n.signInTitle,
          builder: (_) => const _SignInPrompt(),
        ) ??
        false;
  }

  static Future<void> favourite(
    BuildContext context,
    SubjectKey subject,
    bool value,
  ) async {
    final library = context.read<LibraryCubit>();
    if (!await requireSignIn(context)) return;
    HapticFeedback.lightImpact();
    final error = await library.setFavourite(subject, value);
    if (error != null && context.mounted) context.toastError(error);
  }

  static Future<void> addToCollection(
    BuildContext context,
    SubjectKey subject,
  ) async {
    if (!await requireSignIn(context) || !context.mounted) return;
    await showBlobSheet<void>(
      context,
      title: context.l10n.addToCollection,
      builder: (_) => AddToCollectionSheet(item: subject),
    );
  }

  static Future<void> shareLink(BuildContext context, String path) =>
      SharePlus.instance.share(
        ShareParams(
          uri: Uri.parse(ApiParse.absoluteUrl(path)!),
          sharePositionOrigin: _origin(context),
        ),
      );

  static Rect? _origin(BuildContext context) {
    // iPad anchors the share sheet to this.
    final box = context.findRenderObject();
    return box is RenderBox && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
  }

  /// Downloads a file and hands it to the system sheet, which can save it.
  static Future<void> sendFile(
    BuildContext context, {
    required String url,
    required String name,
    required String extension,
  }) async {
    final origin = _origin(context);
    final r = await ApiCall.run((dio) async {
      final res = await dio.get<List<int>>(
        url,
        options: Options(responseType: ResponseType.bytes),
      );
      final dir = await getTemporaryDirectory();
      final safe = name.replaceAll(RegExp(r'[^\w\- ]+'), '').trim();
      final file = File(
        p.join(dir.path, '${safe.isEmpty ? 'blob' : safe}.$extension'),
      );
      await file.writeAsBytes(res.data!);
      return file;
    });
    if (r.error != null) {
      if (context.mounted) context.toastError(r.error);
      return;
    }
    await SharePlus.instance.share(
      ShareParams(files: [XFile(r.data!.path)], sharePositionOrigin: origin),
    );
  }

  /// The sticker itself, for a chat or to save. Lists don't load the media, so
  /// this goes by type.
  static Future<void> sendSticker(BuildContext context, StickerModel s) {
    final (kind, extension) = switch (s.type) {
      StickerType.video => ('video', 'mp4'),
      StickerType.gif => ('gif', 'gif'),
      StickerType.image => ('image', 'png'),
    };
    return sendFile(
      context,
      url: s.mediaUrl(kind) ?? '/api/stickers/${s.id}/media/$kind',
      name: s.displayTitle,
      extension: extension,
    );
  }

  /// Packs are made of collections, so this asks for one and opens its pack.
  static Future<void> addToWhatsappPack(
    BuildContext context,
    StickerModel s,
  ) async {
    if (!await requireSignIn(context) || !context.mounted) return;
    final slug = await showBlobSheet<String>(
      context,
      title: context.l10n.addToWhatsappPack,
      builder: (_) => AddToCollectionSheet(
        item: (type: SubjectType.sticker, id: s.id),
        intro: context.l10n.addToWhatsappPackBody,
        closeWhenAdded: true,
      ),
    );
    if (slug == null || !context.mounted) return;
    context.push(RouteNames.whatsappPack(slug));
  }

  static Future<void> stickerMenu(BuildContext context, StickerModel s) {
    HapticFeedback.mediumImpact();
    final subject = (type: SubjectType.sticker, id: s.id);
    final canRemix = context.read<MeCubit>().state.can.canUpload;
    // Rows run on the page below, which outlives the sheet.
    void run(BuildContext sheet, VoidCallback action) {
      Navigator.pop(sheet);
      action();
    }

    return showBlobSheet<void>(
      context,
      title: s.displayTitle,
      builder: (sheet) {
        final icons = Assets.svgs.lucide;
        final l10n = sheet.l10n;
        final on = context.read<LibraryCubit>().state.isFavourite(
          subject,
          loaded: s.favourited,
        );
        return Column(
          children: [
            ActionRow(
              icon: icons.send,
              label: l10n.send,
              onTap: () => run(sheet, () => sendSticker(context, s)),
            ),
            ActionRow(
              icon: icons.messageCircle,
              label: l10n.addToWhatsappPack,
              onTap: () => run(sheet, () => addToWhatsappPack(context, s)),
            ),
            ActionRow(
              icon: icons.heart,
              label: on ? l10n.unfavourite : l10n.favourite,
              onTap: () => run(sheet, () => favourite(context, subject, !on)),
            ),
            ActionRow(
              icon: icons.folderPlus,
              label: l10n.addToCollection,
              onTap: () => run(sheet, () => addToCollection(context, subject)),
            ),
            if (canRemix)
              ActionRow(
                icon: icons.shuffle,
                label: l10n.remix,
                onTap: () => run(
                  sheet,
                  () => context.pushOrPopTo(RouteNames.remix(s.slug ?? s.id)),
                ),
              ),
            ActionRow(
              icon: icons.share2,
              label: l10n.shareLink,
              onTap: () => run(
                sheet,
                () => shareLink(context, RouteNames.sticker(s.slug ?? s.id)),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SignInPrompt extends StatelessWidget {
  const _SignInPrompt();

  @override
  Widget build(BuildContext context) => BlocBuilder<AuthCubit, AuthState>(
    builder: (context, auth) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(context.l10n.signInBody, style: context.text.bodyLarge),
        if (auth.failed) ...[
          const SizedBox(height: 12),
          Text(
            context.l10n.signInFailed,
            style: context.text.bodyMedium!.copyWith(
              color: context.blob.danger,
            ),
          ),
        ],
        const SizedBox(height: Gap.l),
        BlobButton(
          label: context.l10n.signIn,
          kind: BlobButtonKind.primary,
          busy: auth.busy,
          onPressed: () async {
            final ok = await context.read<AuthCubit>().signIn();
            if (ok && context.mounted) Navigator.pop(context, true);
          },
        ),
      ],
    ),
  );
}
