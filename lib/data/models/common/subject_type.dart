/// Things that can be favourited or collected. [api] is the wire value.
enum SubjectType {
  sticker('sticker'),
  collection('collection'),
  sheet('sticker_sheet'),
  pack('sticker_pack');

  const SubjectType(this.api);

  final String api;

  static SubjectType parse(dynamic value) => values.firstWhere(
    (t) => t.api == value,
    orElse: () => SubjectType.sticker,
  );
}
