import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/data/models/library/library_item.dart';
import 'package:blob_flutter/data/models/me/capabilities.dart';
import 'package:blob_flutter/data/models/search/search_models.dart';
import 'package:blob_flutter/logic/me/me_cubit.dart';
import 'package:blob_flutter/logic/library/library_cubit.dart';
import 'package:blob_flutter/logic/search/search_cubit.dart';
import 'package:blob_flutter/presentation/blobbers/blobber_row.dart';
import 'package:blob_flutter/presentation/stickers/sticker_detail_view.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/blob_button.dart';
import 'package:blob_flutter/presentation/widgets/blob_motion.dart';
import 'package:blob_flutter/presentation/widgets/blob_sheet.dart';
import 'package:blob_flutter/presentation/widgets/choices.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:blob_flutter/presentation/widgets/tiles.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';

class SearchView extends StatelessWidget {
  const SearchView({super.key, this.initialQuery, this.isTab = true});

  final String? initialQuery;

  /// False when opened from a tag, so Back returns to where it was tapped.
  final bool isTab;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) {
      final cubit = SearchCubit(
        initialQuery: initialQuery ?? '',
        mode: context.read<MeCubit>().state.can.defaultSearchMode,
      );
      if (cubit.state.canSearch) cubit.run();
      return cubit;
    },
    child: _SearchBody(isTab: isTab),
  );
}

class _SearchBody extends StatefulWidget {
  const _SearchBody({required this.isTab});

  final bool isTab;

  @override
  State<_SearchBody> createState() => _SearchBodyState();
}

class _SearchBodyState extends State<_SearchBody> {
  late final _input = TextEditingController(
    text: context.read<SearchCubit>().state.query,
  );
  final _focus = FocusNode();

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _run([String? q]) {
    if (q != null) _input.text = q;
    _focus.unfocus();
    context.read<SearchCubit>().run(_input.text);
  }

  Future<void> _pickMedia() async {
    final cubit = context.read<SearchCubit>();
    final file = await ImagePicker().pickMedia(maxWidth: 1024, maxHeight: 1024);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    if (bytes.length > SearchMedia.maxBytes) {
      return context.toastProblem(context.l10n.fileTooBig(8));
    }
    await cubit.setMedia(
      SearchMedia(
        bytes: bytes,
        mime:
            file.mimeType ??
            lookupMimeType(file.name, headerBytes: bytes) ??
            'image/jpeg',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<SearchCubit>();
    final modes = context.select((MeCubit c) => c.state.can.searchModes);
    return BlocListener<MeCubit, MeState>(
      // Signing in or out changes which modes are allowed.
      listener: (context, me) {
        if (!me.can.searchModes.contains(cubit.state.mode) ||
            cubit.state.mode == SearchMode.keywords) {
          cubit.setMode(me.can.defaultSearchMode);
        }
      },
      child: BlocBuilder<SearchCubit, SearchState>(
        builder: (context, state) => ZuneScaffold(
          title: l10n.search.toLowerCase(),
          isTab: widget.isTab,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.page),
              sliver: SliverList.list(
                children: [
                  TextField(
                    controller: _input,
                    focusNode: _focus,
                    textInputAction: TextInputAction.search,
                    onChanged: cubit.type,
                    onSubmitted: (_) => _run(),
                    style: context.text.titleLarge!.copyWith(
                      fontWeight: FontWeight.w400,
                    ),
                    decoration: InputDecoration(
                      hintText: state.mode == SearchMode.agent
                          ? l10n.searchHintAgent
                          : l10n.searchHint,
                      prefixIcon: Padding(
                        padding: const EdgeInsetsDirectional.only(
                          start: 18,
                          end: 10,
                        ),
                        child: AppIcon(Assets.svgs.lucide.search),
                      ),
                      prefixIconConstraints: const BoxConstraints(),
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (state.query.isNotEmpty)
                            BlobIconButton(
                              icon: Assets.svgs.lucide.x,
                              label: l10n.clear,
                              onPressed: () {
                                _input.clear();
                                cubit.clear();
                                _focus.requestFocus();
                              },
                            ),
                          if (modes.contains(SearchMode.visual))
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 6),
                              child: BlobIconButton(
                                icon: Assets.svgs.lucide.imagePlus,
                                label: l10n.searchByImage,
                                onPressed: _pickMedia,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (state.media != null) _MediaChip(media: state.media!),
                  for (final s in state.suggestions)
                    ActionRow(
                      icon: Assets.svgs.lucide.search,
                      label: s,
                      onTap: () => _run(s),
                    ),
                  const SizedBox(height: Gap.m),
                ],
              ),
            ),
            if (state.mode != SearchMode.agent && state.media == null)
              SliverToBoxAdapter(
                child: PillRow<SearchScope>(
                  value: state.scope,
                  onChanged: cubit.setScope,
                  choices: [
                    (value: SearchScope.all, label: l10n.all),
                    (value: SearchScope.stickers, label: l10n.stickers),
                    (value: SearchScope.blobbers, label: l10n.blobbers),
                    (value: SearchScope.prints, label: l10n.prints),
                    (value: SearchScope.collections, label: l10n.collections),
                  ],
                ),
              ),
            if (modes.length > 1)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Gap.page),
                  child: ActionRow(
                    icon: Assets.svgs.lucide.sparkles,
                    label: _modeName(context, state.mode),
                    detail: _modeHelp(context, state.mode),
                    chevron: true,
                    onTap: () => _chooseMode(context, modes, state.mode),
                  ),
                ),
              ),
            ..._results(context, state),
          ],
        ),
      ),
    );
  }

  static String _modeName(BuildContext context, SearchMode m) => switch (m) {
    SearchMode.keywords => context.l10n.modeKeywords,
    SearchMode.semantic => context.l10n.modeMeaning,
    SearchMode.hybrid => context.l10n.modeBest,
    SearchMode.visual => context.l10n.modeLooks,
    SearchMode.agent => context.l10n.modeAsk,
  };

  static String _modeHelp(BuildContext context, SearchMode m) => switch (m) {
    SearchMode.keywords => context.l10n.modeKeywordsHelp,
    SearchMode.semantic => context.l10n.modeMeaningHelp,
    SearchMode.hybrid => context.l10n.modeBestHelp,
    SearchMode.visual => context.l10n.modeLooksHelp,
    SearchMode.agent => context.l10n.modeAskHelp,
  };

  void _chooseMode(
    BuildContext context,
    List<SearchMode> modes,
    SearchMode current,
  ) {
    final cubit = context.read<SearchCubit>();
    showBlobSheet<void>(
      context,
      title: context.l10n.howToSearch,
      builder: (sheet) => Column(
        children: [
          for (final m in modes)
            Semantics(
              selected: m == current,
              child: ActionRow(
                label: _modeName(sheet, m),
                detail: _modeHelp(sheet, m),
                trailing: m == current
                    ? AppIcon(
                        Assets.svgs.lucide.check,
                        color: sheet.blob.pinkText,
                      )
                    : null,
                onTap: () {
                  Navigator.pop(sheet);
                  cubit.setMode(m);
                },
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _results(BuildContext context, SearchState state) {
    final l10n = context.l10n;
    final results = state.results;
    if (state.loading) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(Gap.xl),
            child: Column(
              children: [
                const BlobSpinner(size: 56),
                if (state.mode == SearchMode.agent || state.media != null) ...[
                  const SizedBox(height: Gap.m),
                  Text(l10n.searchTakesTime, style: context.text.bodyMedium),
                ],
              ],
            ),
          ),
        ),
      ];
    }
    if (state.error != null) {
      return [
        SliverToBoxAdapter(
          child: MessageView.error(context, state.error, onRetry: _run),
        ),
      ];
    }
    if (results == null) {
      return [
        SliverToBoxAdapter(
          child: MessageView(
            title: l10n.searchStartTitle,
            body: l10n.searchStartBody,
          ),
        ),
        const SliverToBoxAdapter(child: _Categories()),
      ];
    }
    if (results.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: MessageView(
            title: l10n.noResultsTitle,
            body: l10n.noResultsBody,
          ),
        ),
      ];
    }
    return [
      if (results.steps.isNotEmpty)
        SliverToBoxAdapter(child: _AgentSteps(steps: results.steps)),
      ..._group(context, l10n.stickers, results.stickers),
      if (results.blobbers.isNotEmpty) ...[
        SliverToBoxAdapter(child: SectionTitle(l10n.blobbers.toLowerCase())),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.page),
          sliver: SliverList.separated(
            itemCount: results.blobbers.length,
            separatorBuilder: (_, _) => const SizedBox(height: Gap.m),
            itemBuilder: (_, i) => BlobberRow(blobber: results.blobbers[i]),
          ),
        ),
      ],
      ..._group(context, l10n.collections, results.collections),
      ..._group(context, l10n.prints, results.prints),
    ];
  }

  List<Widget> _group(
    BuildContext context,
    String title,
    List<LibraryItem> items,
  ) => [
    if (items.isNotEmpty) ...[
      SliverToBoxAdapter(child: SectionTitle(title.toLowerCase())),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.page),
        sliver: SliverGrid.builder(
          gridDelegate: blobGrid(context),
          itemCount: items.length,
          // No hearts: search results don't say what is a favourite.
          itemBuilder: (_, i) => LibraryTile(item: items[i]),
        ),
      ),
    ],
  ];
}

class _MediaChip extends StatelessWidget {
  const _MediaChip({required this.media});

  final SearchMedia media;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Gap.m),
    child: Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(Corner.media),
          child: media.mime.startsWith('video/')
              ? const SizedBox.square(dimension: 72)
              : Image.memory(
                  media.bytes,
                  width: 72,
                  height: 72,
                  fit: BoxFit.cover,
                ),
        ),
        const SizedBox(width: Gap.m),
        Expanded(
          child: Text(
            context.l10n.searchingByImage,
            style: context.text.bodyLarge,
          ),
        ),
        BlobIconButton(
          icon: Assets.svgs.lucide.x,
          label: context.l10n.removeImage,
          onPressed: () => context.read<SearchCubit>().setMedia(null),
        ),
      ],
    ),
  );
}

class _AgentSteps extends StatelessWidget {
  const _AgentSteps({required this.steps});

  final List<String> steps;

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
    child: ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: Gap.page),
      childrenPadding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, 12),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      title: Text(context.l10n.howISearched, style: context.text.titleSmall),
      children: [
        for (final (i, s) in steps.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text('${i + 1}. $s', style: context.text.bodyMedium),
          ),
      ],
    ),
  );
}

/// Another way in, for people without a word in mind.
class _Categories extends StatelessWidget {
  const _Categories();

  @override
  Widget build(BuildContext context) {
    final categories = context.select((LibraryCubit c) => c.state.categories);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Gap.page),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final c in categories)
            InkWell(
              borderRadius: BorderRadius.circular(Corner.media),
              onTap: () => context.push(RouteNames.browseCategory(c.slug)),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  c.label(context.l10n).toLowerCase(),
                  style: context.text.displayMedium,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
