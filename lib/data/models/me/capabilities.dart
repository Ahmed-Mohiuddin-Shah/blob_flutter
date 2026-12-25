import 'package:blob_flutter/data/models/me/me_model.dart';

enum SearchMode { keywords, semantic, hybrid, visual, agent }

/// Member rules, mirrored from the web's `lib/capabilities.ts`. They only
/// decide what to offer; the server decides what is allowed.
extension type const Capabilities(MeModel? _me) {
  static const _ranks = {'user': 1, 'member': 2, 'admin': 3, 'superadmin': 4};

  bool get isActive => _me?.accountStatus == 'active';

  int get _rank => isActive ? _ranks[_me?.role] ?? 0 : 0;

  /// Upload, remix, and make sheets, packs and collections.
  bool get canUpload => _rank >= 2;
  bool get isAdmin => _rank >= 3;

  List<SearchMode> get searchModes => switch (_rank) {
    0 => const [SearchMode.keywords],
    1 => const [SearchMode.keywords, SearchMode.semantic],
    _ => SearchMode.values,
  };

  SearchMode get defaultSearchMode => switch (_rank) {
    0 => SearchMode.keywords,
    1 => SearchMode.semantic,
    _ => SearchMode.hybrid,
  };
}
