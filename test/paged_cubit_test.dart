import 'package:blob_flutter/data/models/common/cursor_page.dart';
import 'package:blob_flutter/logic/common/paged_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('pages with nothing left are skipped until something matches', () async {
    final asked = <String?>[];
    const pages = {
      null: CursorPage<int>(items: [], nextCursor: 'b'),
      'b': CursorPage<int>(items: [], nextCursor: 'c'),
      'c': CursorPage<int>(items: [1], nextCursor: 'd'),
      'd': CursorPage<int>(items: []),
    };
    final cubit = PagedCubit<int>((cursor) async {
      asked.add(cursor);
      return (data: pages[cursor], error: null);
    });
    await cubit.load();
    expect(asked, [null, 'b', 'c']);
    expect(cubit.state.items, [1]);
    await cubit.loadMore();
    expect(cubit.state.items, [1]);
    expect(cubit.state.hasMore, isFalse);
  });
}
