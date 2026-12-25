import 'package:blob_flutter/configs/routes/route_names.dart';
import 'package:blob_flutter/configs/utils/deeplinks/deep_link_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('deep link map: home, detail, admin→home, auth→settings', () {
    expect(
      DeepLinkMapper.toAppLocation(Uri.parse('https://blob.mamajees.com/')),
      RouteNames.home,
    );
    expect(
      DeepLinkMapper.toAppLocation(
        Uri.parse('https://blob.mamajees.com/stickers/cool-blob'),
      ),
      '/stickers/cool-blob',
    );
    expect(
      DeepLinkMapper.toAppLocation(
        Uri.parse('https://blob.mamajees.com/admin/users'),
      ),
      RouteNames.home,
    );
    expect(
      DeepLinkMapper.toAppLocation(
        Uri.parse('https://blob.mamajees.com/search?q=hi'),
      ),
      '/search?q=hi',
    );
    expect(
      DeepLinkMapper.toAppLocation(
        Uri.parse('https://blob.mamajees.com/profile/settings'),
      ),
      RouteNames.settings,
    );
  });

  test('web pages that have another place here', () {
    const links = {
      '/profile/pending': '/profile/uploads?status=pending_review',
      '/profile/edits': '/profile/uploads?status=needs_edit',
      '/stickers/a-b/claim': '/stickers/a-b/claim',
      '/collections/mine/edit': '/collections/mine/edit',
      '/collections/mine/whatsapp': '/collections/mine/whatsapp',
      '/stickers?category=memes': '/stickers?category=memes',
      '/prints/sheets/7': '/prints/sheets/7',
      '/blobbers/id/10': '/blobbers/id/10',
      // Signed out: the sticker instead of its editor.
      '/stickers/a-b/remix': '/stickers/a-b',
      '/stickers/a-b/compose': '/stickers/a-b',
      '/auth/login': '/profile',
      '/nothing/like/this': RouteNames.home,
    };
    links.forEach(
      (web, app) => expect(
        DeepLinkMapper.toAppLocation(
          Uri.parse('https://blob.mamajees.com$web'),
        ),
        app,
        reason: web,
      ),
    );
  });
}
