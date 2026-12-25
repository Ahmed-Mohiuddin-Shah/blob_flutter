import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/remote/api/blobbers/blobbers_repo.dart';
import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:blob_flutter/data/models/blobbers/blobber_model.dart';
import 'package:blob_flutter/logic/blobbers/blobber_form_cubit.dart';
import 'package:blob_flutter/logic/common/item_cubit.dart';
import 'package:blob_flutter/presentation/stickers/sticker_status.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/app_image.dart';
import 'package:blob_flutter/presentation/widgets/auth_gate.dart';
import 'package:blob_flutter/presentation/widgets/blob_button.dart';
import 'package:blob_flutter/presentation/widgets/blob_motion.dart';
import 'package:blob_flutter/presentation/widgets/blob_sheet.dart';
import 'package:blob_flutter/presentation/widgets/blobatar.dart';
import 'package:blob_flutter/presentation/widgets/choices.dart';
import 'package:blob_flutter/presentation/widgets/discard_guard.dart';
import 'package:blob_flutter/presentation/widgets/fields.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:blob_flutter/presentation/widgets/submit_bar.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';

/// Edit the public page of the user's own blobber.
class BlobberFormView extends StatelessWidget {
  const BlobberFormView({super.key});

  @override
  Widget build(BuildContext context) => AuthGate(
    title: context.l10n.myBlobber,
    child: BlocProvider(
      create: (_) => ItemCubit<MyBlobber>(BlobbersRepo.me)..load(),
      child: BlocBuilder<ItemCubit<MyBlobber>, ItemState<MyBlobber>>(
        builder: (context, state) {
          final mine = state.data;
          final load = context.read<ItemCubit<MyBlobber>>().load;
          if (mine == null) {
            return ZuneScaffold(
              title: context.l10n.myBlobber.toLowerCase(),
              slivers: [
                SliverToBoxAdapter(
                  child: state.loading
                      ? const Padding(
                          padding: EdgeInsets.all(Gap.xl),
                          child: Center(child: BlobSpinner()),
                        )
                      : MessageView.error(context, state.error, onRetry: load),
                ),
              ],
            );
          }
          return BlocProvider(
            key: ValueKey(mine),
            create: (_) => BlobberFormCubit(mine.editable),
            child: _Form(mine: mine, onSent: load),
          );
        },
      ),
    ),
  );
}

class _Form extends StatelessWidget {
  const _Form({required this.mine, required this.onSent});

  final MyBlobber mine;
  final VoidCallback onSent;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locked = mine.pendingStatus == 'pending';
    final asked = mine.pendingStatus == 'needs_edit';
    const gap = SizedBox(height: Gap.l);
    return BlocBuilder<BlobberFormCubit, BlobberFormState>(
      builder: (context, state) {
        final cubit = context.read<BlobberFormCubit>();
        final p = state.profile;
        return DiscardGuard(
          changed: p != mine.editable,
          child: ZuneScaffold(
            title: l10n.myBlobber.toLowerCase(),
            bottom: locked
                ? null
                : SubmitBar(
                    label: asked ? l10n.sendAgain : l10n.sendForReview,
                    busy: state.busy,
                    missing: [if (p.displayName.trim().isEmpty) l10n.name],
                    onPressed: state.uploading.isNotEmpty
                        ? null
                        : () async {
                            if (!await cubit.submit()) return;
                            if (context.mounted) {
                              context.toast(l10n.savedForReview);
                            }
                            onSent();
                          },
                  ),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.page),
                sliver: SliverList.list(
                  children: [
                    if (locked || asked)
                      NoticeBox(
                        icon: locked
                            ? Assets.svgs.lucide.clock
                            : Assets.svgs.lucide.circleAlert,
                        color: asked ? context.blob.danger : null,
                        title: locked
                            ? l10n.statusPending
                            : l10n.statusNeedsEdit,
                        body: mine.pendingNote?.isNotEmpty == true
                            ? mine.pendingNote
                            : locked
                            ? l10n.blobberLocked
                            : null,
                      )
                    else
                      Text(
                        l10n.blobberIntro,
                        style: context.text.bodyLarge!.copyWith(
                          color: context.blob.secondary,
                        ),
                      ),
                    const SizedBox(height: Gap.m),
                    Wrap(
                      children: [
                        TextButton(
                          onPressed: () =>
                              context.push(RouteNames.blobberId(mine.id)),
                          child: Text(l10n.seePublicPage),
                        ),
                        TextButton(
                          onPressed: () =>
                              context.push(RouteNames.profileBlobberAssociate),
                          child: Text(l10n.linkBlobber),
                        ),
                      ],
                    ),
                    gap,
                    // While locked, the waiting edit is shown but not editable.
                    IgnorePointer(
                      ignoring: locked,
                      child: ExcludeFocus(
                        excluding: locked,
                        child: Opacity(
                          opacity: locked ? .55 : 1,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AppField(
                                label: l10n.name,
                                initialValue: p.displayName,
                                maxLength: 200,
                                onChanged: (v) =>
                                    cubit.edit(p.copyWith(displayName: v)),
                              ),
                              gap,
                              AppField(
                                label: l10n.description,
                                initialValue: p.description,
                                maxLines: 4,
                                onChanged: (v) =>
                                    cubit.edit(p.copyWith(description: v)),
                              ),
                              gap,
                              _PictureField(
                                kind: 'avatar',
                                label: l10n.picture,
                                url: p.avatarUrl,
                                name: p.displayName,
                                busy: state.uploading.contains('avatar'),
                              ),
                              gap,
                              _PictureField(
                                kind: 'banner',
                                label: l10n.banner,
                                url: p.bannerUrl,
                                name: p.displayName,
                                busy: state.uploading.contains('banner'),
                              ),
                              gap,
                              FieldGroup(
                                label: l10n.showOnPage,
                                child: Column(
                                  children: [
                                    _Toggle(
                                      label: l10n.stickers,
                                      value: p.showStickers,
                                      onChanged: (v) => cubit.edit(
                                        p.copyWith(showStickers: v),
                                      ),
                                    ),
                                    _Toggle(
                                      label: l10n.collections,
                                      value: p.showCollections,
                                      onChanged: (v) => cubit.edit(
                                        p.copyWith(showCollections: v),
                                      ),
                                    ),
                                    _Toggle(
                                      label: l10n.sheets,
                                      value: p.showStickerSheets,
                                      onChanged: (v) => cubit.edit(
                                        p.copyWith(showStickerSheets: v),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              gap,
                              FieldGroup(
                                label: l10n.links,
                                child: _Links(
                                  links: p.socialLinks,
                                  onChanged: (v) =>
                                      cubit.edit(p.copyWith(socialLinks: v)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (state.error != null)
                SliverToBoxAdapter(child: InlineError(error: state.error!)),
            ],
          ),
        );
      },
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label, style: context.text.titleMedium),
    value: value,
    onChanged: onChanged,
  );
}

class _PictureField extends StatelessWidget {
  const _PictureField({
    required this.kind,
    required this.label,
    required this.url,
    required this.name,
    required this.busy,
  });

  static const _maxBytes = 20 * 1024 * 1024;

  final String kind;
  final String label;
  final String? url;
  final String name;
  final bool busy;

  Future<void> _pick(BuildContext context) async {
    final cubit = context.read<BlobberFormCubit>();
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null) return;
    if (await file.length() > _maxBytes) {
      if (context.mounted) context.toastProblem(context.l10n.fileTooBig(20));
      return;
    }
    final bytes = await file.readAsBytes();
    final mime =
        lookupMimeType(file.name, headerBytes: bytes.take(16).toList()) ??
        'image/jpeg';
    await cubit.upload(kind, bytes, mime);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isBanner = kind == 'banner';
    final picture = isBanner
        ? ClipRRect(
            borderRadius: BorderRadius.circular(Corner.media),
            child: AspectRatio(
              aspectRatio: 3.2,
              child: url == null
                  ? DecoratedBox(
                      decoration: BoxDecoration(color: context.blob.surface),
                    )
                  : AppImage(url, fit: BoxFit.cover),
            ),
          )
        : Blobatar(username: name, imageUrl: url, size: 96);
    final buttons = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        BlobButton(
          label: url == null ? l10n.choosePicture : l10n.replacePicture,
          kind: BlobButtonKind.quiet,
          busy: busy,
          onPressed: () => _pick(context),
        ),
        if (url != null && !busy)
          BlobIconButton(
            icon: Assets.svgs.lucide.trash2,
            label: l10n.removeNamed(label),
            onPressed: () =>
                context.read<BlobberFormCubit>().setMedia(kind, null),
          ),
      ],
    );
    return FieldGroup(
      label: label,
      child: isBanner
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [picture, const SizedBox(height: 12), buttons],
            )
          : Row(
              children: [
                picture,
                const SizedBox(width: Gap.m),
                Expanded(child: buttons),
              ],
            ),
    );
  }
}

class _Links extends StatelessWidget {
  const _Links({required this.links, required this.onChanged});

  final List<SocialLink> links;
  final ValueChanged<List<SocialLink>> onChanged;

  Future<void> _edit(BuildContext context, [int? at]) async {
    final link = await showBlobSheet<SocialLink>(
      context,
      title: at == null ? context.l10n.addLink : context.l10n.editLink,
      builder: (_) => _LinkEditor(link: at == null ? null : links[at]),
    );
    if (link == null) return;
    onChanged([
      for (var i = 0; i < links.length; i++) i == at ? link : links[i],
      if (at == null) link,
    ]);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (var i = 0; i < links.length; i++)
        ActionRow(
          label: links[i].handle.isEmpty ? links[i].url : links[i].handle,
          detail: links[i].url,
          onTap: () => _edit(context, i),
          trailing: BlobIconButton(
            icon: Assets.svgs.lucide.x,
            label: context.l10n.removeNamed(links[i].url),
            onPressed: () => onChanged([...links]..removeAt(i)),
          ),
        ),
      BlobButton(
        label: context.l10n.addLink,
        icon: Assets.svgs.lucide.plus,
        kind: BlobButtonKind.quiet,
        onPressed: () => _edit(context),
      ),
    ],
  );
}

class _LinkEditor extends StatefulWidget {
  const _LinkEditor({this.link});

  final SocialLink? link;

  @override
  State<_LinkEditor> createState() => _LinkEditorState();
}

class _LinkEditorState extends State<_LinkEditor> {
  late final _type = ValueNotifier(
    widget.link?.linkType ?? SocialLinkType.internet,
  );
  late final _handle = TextEditingController(text: widget.link?.handle);
  late final _url = TextEditingController(text: widget.link?.url);

  @override
  void dispose() {
    _type.dispose();
    _handle.dispose();
    _url.dispose();
    super.dispose();
  }

  void _done() {
    final raw = _url.text.trim();
    Navigator.pop(
      context,
      SocialLink(
        linkType: _type.value,
        handle: _handle.text.trim(),
        url: raw.contains('://') ? raw : 'https://$raw',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ValueListenableBuilder(
          valueListenable: _type,
          builder: (context, value, _) => PillRow<SocialLinkType>(
            wrap: true,
            value: value,
            onChanged: (v) => _type.value = v,
            choices: [
              (value: SocialLinkType.internet, label: l10n.linkWebsite),
              (value: SocialLinkType.youtube, label: 'YouTube'),
              (value: SocialLinkType.instagram, label: 'Instagram'),
              (value: SocialLinkType.merch, label: l10n.linkShop),
              (value: SocialLinkType.other, label: l10n.linkOther),
            ],
          ),
        ),
        const SizedBox(height: Gap.l),
        AppField(
          label: l10n.address,
          controller: _url,
          hint: 'https://',
          keyboardType: TextInputType.url,
          autocorrect: false,
        ),
        const SizedBox(height: Gap.m),
        AppField(
          label: l10n.linkText,
          controller: _handle,
          help: l10n.linkTextHelp,
          autocorrect: false,
        ),
        const SizedBox(height: Gap.l),
        ListenableBuilder(
          listenable: _url,
          builder: (context, _) => BlobButton(
            label: l10n.done,
            onPressed: _url.text.trim().isEmpty ? null : _done,
          ),
        ),
      ],
    );
  }
}
