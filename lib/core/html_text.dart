const _named = {
  'amp': '&',
  'lt': '<',
  'gt': '>',
  'quot': '"',
  'apos': "'",
  'nbsp': ' ',
  'ndash': '–',
  'mdash': '—',
  'hellip': '…',
  'lsquo': '‘',
  'rsquo': '’',
  'ldquo': '“',
  'rdquo': '”',
};

/// Turns a book description, which may be HTML, into readable plain text.
///
/// The server has a plain version too, but it runs separate lines together.
String htmlToText(String html) {
  final hasTags = RegExp(
    r'</?(p|br|div|li|ul|ol|b|i|em|strong|span|a|h\d)\b[^>]*>',
    caseSensitive: false,
  ).hasMatch(html);
  var text = html;
  if (hasTags) {
    text = text
        // In HTML, line breaks in the source mean nothing.
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'<br\b[^>]*>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<li\b[^>]*>', caseSensitive: false), '\n• ')
        .replaceAll(
          RegExp(r'</(p|div|ul|ol|h\d)\s*>', caseSensitive: false),
          '\n\n',
        )
        .replaceAll(RegExp(r'</?[a-z][^>]*>', caseSensitive: false), '');
  }
  return text
      .replaceAllMapped(RegExp(r'&(#x?[0-9a-fA-F]+|[a-zA-Z]+);'), (m) {
        final name = m[1]!;
        if (!name.startsWith('#')) return _named[name] ?? m[0]!;
        final code = name.startsWith('#x') || name.startsWith('#X')
            ? int.tryParse(name.substring(2), radix: 16)
            : int.tryParse(name.substring(1));
        final valid =
            code != null &&
            code > 0 &&
            code <= 0x10FFFF &&
            (code < 0xD800 || code > 0xDFFF);
        return valid ? String.fromCharCode(code) : m[0]!;
      })
      .replaceAll(RegExp(r'[ \t\u00A0]+'), ' ')
      .replaceAll(RegExp(r' ?\r?\n ?'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}
