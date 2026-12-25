import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/routes/navigator_key.dart';
import 'package:blob_flutter/configs/routes/pending_deep_link.dart';
import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:blob_flutter/configs/utils/deeplinks/deep_link_mapper.dart';
import 'package:blob_flutter/data/models/collections/collection_model.dart';
import 'package:blob_flutter/data/models/prints/print_models.dart';
import 'package:blob_flutter/data/models/stickers/sticker_model.dart';
import 'package:blob_flutter/logic/editor/editor_cubit.dart';
import 'package:blob_flutter/presentation/blobbers/blobber_detail_view.dart';
import 'package:blob_flutter/presentation/blobbers/blobber_form_view.dart';
import 'package:blob_flutter/presentation/blobbers/blobber_link_view.dart';
import 'package:blob_flutter/presentation/blobbers/blobbers_view.dart';
import 'package:blob_flutter/presentation/claims/claim_view.dart';
import 'package:blob_flutter/presentation/collections/collection_detail_view.dart';
import 'package:blob_flutter/presentation/collections/collection_form_view.dart';
import 'package:blob_flutter/presentation/collections/collections_view.dart';
import 'package:blob_flutter/presentation/editor/editor_view.dart';
import 'package:blob_flutter/presentation/legal/legal_view.dart';
import 'package:blob_flutter/presentation/library/library_actions.dart';
import 'package:blob_flutter/presentation/prints/pack_create_view.dart';
import 'package:blob_flutter/presentation/prints/print_detail_view.dart';
import 'package:blob_flutter/presentation/prints/prints_view.dart';
import 'package:blob_flutter/presentation/prints/sheet_create_view.dart';
import 'package:blob_flutter/presentation/profile/favourites_view.dart';
import 'package:blob_flutter/presentation/profile/profile_view.dart';
import 'package:blob_flutter/presentation/profile/uploads_view.dart';
import 'package:blob_flutter/presentation/search/search_view.dart';
import 'package:blob_flutter/presentation/settings/settings_view.dart';
import 'package:blob_flutter/presentation/shell/adaptive_nav_shell.dart';
import 'package:blob_flutter/presentation/splash/splash_view.dart';
import 'package:blob_flutter/presentation/stickers/sticker_detail_view.dart';
import 'package:blob_flutter/presentation/stickers/sticker_edit_view.dart';
import 'package:blob_flutter/presentation/stickers/stickers_view.dart';
import 'package:blob_flutter/presentation/whatsapp/whatsapp_pack_view.dart';
import 'package:blob_flutter/presentation/collections/my_collections_view.dart';
import 'package:blob_flutter/presentation/widgets/blob_motion.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

NoTransitionPage<void> _tabPage(GoRouterState state, Widget child) =>
    NoTransitionPage<void>(key: state.pageKey, child: child);

bool _isOAuthCallback(GoRouterState state) {
  final raw = state.uri.toString();
  final path = state.uri.path;
  final scheme = state.uri.scheme;
  return path == '/oauthredirect' ||
      raw.contains('oauthredirect') ||
      scheme.startsWith('com.mamajees.blob.app');
}

final GoRouter router = GoRouter(
  navigatorKey: navigatorKey,
  initialLocation: RouteNames.splash,
  redirect: (context, state) {
    if (_isOAuthCallback(state)) {
      return PendingDeepLink.homeReady ? RouteNames.home : RouteNames.splash;
    }

    final uri = state.uri;
    final mapped = DeepLinkMapper.toAppLocation(uri);

    if (uri.path.isEmpty || uri.path == '/') {
      return PendingDeepLink.homeReady ? RouteNames.home : RouteNames.splash;
    }

    if (!PendingDeepLink.homeReady &&
        state.matchedLocation != RouteNames.splash &&
        mapped != RouteNames.splash) {
      PendingDeepLink.set(mapped);
      return RouteNames.splash;
    }

    final current = uri.hasQuery ? '${uri.path}?${uri.query}' : uri.path;
    if (mapped != current &&
        mapped != state.matchedLocation &&
        state.matchedLocation != RouteNames.splash) {
      return mapped;
    }
    return null;
  },
  // go_router allows only one of onException / errorBuilder / errorPageBuilder.
  onException: (context, state, router) {
    // Defer so we don't navigate while the navigator is locked.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      router.go(
        PendingDeepLink.homeReady ? RouteNames.home : RouteNames.splash,
      );
    });
  },
  routes: [
    GoRoute(
      path: '/',
      redirect: (context, state) =>
          PendingDeepLink.homeReady ? RouteNames.home : RouteNames.splash,
    ),
    GoRoute(
      path: '/oauthredirect',
      redirect: (context, state) =>
          PendingDeepLink.homeReady ? RouteNames.home : RouteNames.splash,
    ),
    GoRoute(
      path: RouteNames.splash,
      builder: (context, state) => const SplashView(),
    ),

    // Each tab keeps its page, scroll position and filters.
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => AdaptiveNavShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: RouteNames.stickers,
              pageBuilder: (_, state) {
                final category = state.uri.queryParameters['category'];
                return _tabPage(
                  state,
                  StickersView(key: ValueKey(category), category: category),
                );
              },
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: RouteNames.blobbers,
              pageBuilder: (_, state) => _tabPage(state, const BlobbersView()),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: RouteNames.prints,
              pageBuilder: (_, state) => _tabPage(state, const PrintsView()),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: RouteNames.collections,
              pageBuilder: (_, state) =>
                  _tabPage(state, const CollectionsView()),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: RouteNames.search,
              pageBuilder: (_, state) {
                final q = state.uri.queryParameters['q'];
                return _tabPage(
                  state,
                  SearchView(key: ValueKey(q), initialQuery: q),
                );
              },
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: RouteNames.browse,
      builder: (_, state) => StickersView(
        category: state.uri.queryParameters['category'],
        isTab: false,
      ),
    ),
    GoRoute(
      path: RouteNames.browseSearch,
      builder: (_, state) => SearchView(
        initialQuery: state.uri.queryParameters['q'],
        isTab: false,
      ),
    ),

    GoRoute(
      path: RouteNames.stickerEdit,
      builder: (_, state) => StickerEditView(idOrSlug: _slug(state)),
    ),
    GoRoute(
      path: RouteNames.stickerCompose,
      builder: (_, state) =>
          EditorView(mode: EditorMode.compose, idOrSlug: _slug(state)),
    ),
    GoRoute(
      path: RouteNames.stickerRemix,
      builder: (_, state) =>
          EditorView(mode: EditorMode.remix, idOrSlug: _slug(state)),
    ),
    GoRoute(
      path: RouteNames.stickerClaim,
      builder: (_, state) => ClaimView(
        stickerId: _slug(state),
        sticker: _extra<StickerModel>(state),
      ),
    ),
    GoRoute(
      path: RouteNames.stickerDetail,
      builder: (_, state) => StickerDetailView(
        idOrSlug: _slug(state),
        preview: _extra<StickerPreview>(state),
      ),
    ),

    GoRoute(
      path: RouteNames.collectionsNew,
      pageBuilder: (_, state) => _reveal(state, const CollectionFormView()),
    ),
    GoRoute(
      path: RouteNames.collectionEdit,
      // A link has no collection in hand, and the detail page has the button.
      redirect: (_, state) => state.extra is CollectionModel
          ? null
          : RouteNames.collection(_slug(state)),
      builder: (_, state) =>
          CollectionFormView(existing: _extra<CollectionModel>(state)),
    ),
    GoRoute(
      path: RouteNames.collectionDetail,
      builder: (_, state) => CollectionDetailView(slug: _slug(state)),
    ),

    GoRoute(
      path: RouteNames.printsSheetsNew,
      pageBuilder: (_, state) => _reveal(state, const SheetCreateView()),
    ),
    GoRoute(
      path: RouteNames.printsPacksNew,
      pageBuilder: (_, state) => _reveal(state, const PackCreateView()),
    ),
    GoRoute(
      path: RouteNames.printSheetDetail,
      builder: (_, state) =>
          PrintDetailView(kind: PrintKind.sheet, idOrSlug: _slug(state)),
    ),
    GoRoute(
      path: RouteNames.printPackDetail,
      builder: (_, state) =>
          PrintDetailView(kind: PrintKind.pack, idOrSlug: _slug(state)),
    ),

    GoRoute(
      path: RouteNames.blobberById,
      builder: (_, state) =>
          BlobberDetailView(idOrSlug: state.pathParameters['id']!),
    ),
    GoRoute(
      path: RouteNames.blobberDetail,
      builder: (_, state) => BlobberDetailView(idOrSlug: _slug(state)),
    ),

    GoRoute(
      path: RouteNames.about,
      builder: (context, _) =>
          LegalView(slug: 'about', title: context.l10n.about),
    ),
    GoRoute(
      path: RouteNames.terms,
      builder: (context, _) =>
          LegalView(slug: 'terms', title: context.l10n.terms),
    ),
    GoRoute(
      path: RouteNames.privacy,
      builder: (context, _) =>
          LegalView(slug: 'privacy', title: context.l10n.privacy),
    ),

    GoRoute(
      path: RouteNames.upload,
      pageBuilder: (_, state) =>
          _reveal(state, const EditorView(mode: EditorMode.create)),
    ),
    GoRoute(path: RouteNames.profile, builder: (_, _) => const ProfileView()),
    GoRoute(
      path: RouteNames.favourites,
      builder: (_, _) => const FavouritesView(),
    ),
    GoRoute(
      path: RouteNames.uploads,
      builder: (_, state) =>
          UploadsView(status: state.uri.queryParameters['status']),
    ),
    GoRoute(
      path: RouteNames.profilePrints,
      builder: (_, _) => const PrintsView(mine: true),
    ),
    GoRoute(path: RouteNames.settings, builder: (_, _) => const SettingsView()),
    GoRoute(
      path: RouteNames.profileBlobber,
      builder: (_, _) => const BlobberFormView(),
    ),
    GoRoute(
      path: RouteNames.profileBlobberAssociate,
      builder: (_, _) => const BlobberLinkView(),
    ),
    GoRoute(
      path: RouteNames.myCollections,
      builder: (_, _) => const MyCollectionsView(),
    ),
    GoRoute(
      path: RouteNames.collectionWhatsapp,
      builder: (_, state) => WhatsappPackView(slug: _slug(state)),
    ),
    GoRoute(path: '/settings', redirect: (_, _) => RouteNames.settings),
  ],
);

String _slug(GoRouterState state) => state.pathParameters['slug']!;

/// Null after a deep link or restart, when only the path is left.
T? _extra<T>(GoRouterState state) => state.extra is T ? state.extra as T : null;

/// Create pages open out of the button that was tapped.
Page<void> _reveal(GoRouterState state, Widget child) =>
    BlobRevealPage(key: state.pageKey, name: state.name, child: child);
