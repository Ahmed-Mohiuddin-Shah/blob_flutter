import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/remote/api/legal/legal_repo.dart';
import 'package:blob_flutter/data/models/legal/legal_model.dart';
import 'package:blob_flutter/logic/common/item_cubit.dart';
import 'package:blob_flutter/presentation/widgets/states.dart';
import 'package:blob_flutter/presentation/widgets/zune_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class LegalView extends StatelessWidget {
  const LegalView({super.key, required this.slug, required this.title});

  final String slug;
  final String title;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ItemCubit<LegalDocument>(() => LegalRepo.get(slug))..load(),
    child: BlocBuilder<ItemCubit<LegalDocument>, ItemState<LegalDocument>>(
      builder: (context, state) {
        final doc = state.data;
        return ZuneScaffold(
          title: title.toLowerCase(),
          slivers: [
            if (doc == null && !state.loading)
              SliverToBoxAdapter(
                child: MessageView.error(
                  context,
                  state.error,
                  onRetry: context.read<ItemCubit<LegalDocument>>().load,
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.page),
                sliver: SliverList.list(
                  children: doc == null
                      ? [
                          for (var i = 0; i < 6; i++)
                            const Padding(
                              padding: EdgeInsets.only(bottom: Gap.m),
                              child: Skeleton(height: 18),
                            ),
                        ]
                      : [
                          SelectionArea(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 680),
                              child: _Document(doc),
                            ),
                          ),
                        ],
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _Document extends StatelessWidget {
  const _Document(this.doc);

  final LegalDocument doc;

  @override
  Widget build(BuildContext context) {
    final lead = doc.lead ?? doc.description;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (lead?.isNotEmpty == true)
          _Emphasised(lead!, style: context.text.headlineSmall!),
        for (final s in doc.sections) ...[
          if (s.heading != null)
            Padding(
              padding: const EdgeInsets.only(top: Gap.xl, bottom: Gap.s),
              child: Semantics(
                header: true,
                child: Text(s.heading!, style: context.text.titleLarge),
              ),
            ),
          for (final p in s.paragraphs)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: _Emphasised(p, style: context.text.bodyLarge!),
            ),
        ],
      ],
    );
  }
}

/// The site writes `**strong**` and `*emphasis*` in these texts.
class _Emphasised extends StatelessWidget {
  const _Emphasised(this.data, {required this.style});

  final String data;
  final TextStyle style;

  static final _marks = RegExp(r'\*\*(.+?)\*\*|\*(\S(?:.*?\S)?)\*');

  @override
  Widget build(BuildContext context) {
    final spans = <TextSpan>[];
    var at = 0;
    for (final m in _marks.allMatches(data)) {
      spans
        ..add(TextSpan(text: data.substring(at, m.start)))
        ..add(
          TextSpan(
            text: m[1] ?? m[2],
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        );
      at = m.end;
    }
    spans.add(TextSpan(text: data.substring(at)));
    return Text.rich(TextSpan(children: spans), style: style);
  }
}
