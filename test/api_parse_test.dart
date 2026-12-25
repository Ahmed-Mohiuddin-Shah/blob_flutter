import 'package:blob_flutter/data/models/blobbers/blobber_model.dart';
import 'package:blob_flutter/configs/remote/api/api_parse.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ApiParse.cursorPage maps items + nextCursor', () {
    final page = ApiParse.cursorPage({
      'items': [
        {'id': '1', 'name': 'a'},
        {'id': '2', 'name': 'b'},
      ],
      'nextCursor': 'abc',
    }, (m) => m['id'] as String);
    expect(page.items, ['1', '2']);
    expect(page.nextCursor, 'abc');
  });

  test('ApiParse.absoluteUrl leaves absolute URLs alone', () {
    expect(
      ApiParse.absoluteUrl('https://example.com/x'),
      'https://example.com/x',
    );
  });

  test('ApiParse.absoluteUrl nulls empty', () {
    expect(ApiParse.absoluteUrl(null), isNull);
    expect(ApiParse.absoluteUrl(''), isNull);
  });

  test('blobbers show the picture they uploaded', () {
    // The directory sends an id, search sends an address.
    final listed = BlobberModel.fromJson({
      'id': '10',
      'displayName': 'Reddit',
      'avatarGlassObjectId': 'abc',
    });
    final found = BlobberModel.fromJson({
      'id': '10',
      'displayName': 'Reddit',
      'previewUrl': '/api/glass/objects/abc',
    });
    expect(listed.avatarUrl, endsWith('/api/glass/objects/abc'));
    expect(found.avatarUrl, listed.avatarUrl);
    expect(
      BlobberModel.fromJson({'id': '1', 'previewUrl': ''}).avatarUrl,
      isNull,
    );
  });
}
