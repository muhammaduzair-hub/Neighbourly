/// Everything that shows nothing: spaces, marks and letters without a shape.
/// The database has the same list in `private.has_text`.
final _seen = RegExp(
  r'[^\s\u0001-\u0020\u007F-\u00A0\u00AD\u034F\u061C\u115F\u1160\u1680\u17B4'
  r'\u17B5\u180B-\u180F\u2000-\u200F\u2028-\u202F\u205F-\u206F\u2800\u3000'
  r'\u3164\uFE00-\uFE0F\uFEFF\uFFA0\u{E0000}-\u{E0FFF}]',
  unicode: true,
);

extension CleanText on String {
  /// Without spaces around it, and empty when nothing in it can be seen.
  String get clean => contains(_seen) ? trim() : '';
}
