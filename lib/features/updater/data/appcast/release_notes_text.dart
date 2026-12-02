// Pure Dart (no Flutter imports): also used by the release tools in tool/.

/// Converts release notes HTML to plain text for the app UI.
///
/// `<li>` becomes "• ", the end of a block becomes a new line, entities are
/// decoded, and whitespace is only tidied when the text contained tags.
class ReleaseNotesText {
  const ReleaseNotesText._();

  static final _tag = RegExp(r'<[^>]+>');
  static final _hasTag = RegExp(r'<\s*/?\s*[a-zA-Z][^>]*>');

  static String fromHtml(String? input) {
    final source = input ?? '';
    if (!_hasTag.hasMatch(source)) return decodeEntities(source).trim();

    var text = source.replaceAll(RegExp(r'\r\n?'), '\n');
    text = text.replaceAll(RegExp(r'\s+'), ' ');
    text = text.replaceAll(
      RegExp(
        r'<\s*(script|style)[^>]*>.*?<\s*/\s*\1\s*>',
        caseSensitive: false,
      ),
      '',
    );
    text = text.replaceAll(
      RegExp(r'<\s*li[^>]*>', caseSensitive: false),
      '\n• ',
    );
    text = text.replaceAll(
      RegExp(r'<\s*br\s*/?\s*>', caseSensitive: false),
      '\n',
    );
    text = text.replaceAll(
      RegExp(
        r'<\s*/\s*(p|div|ul|ol|h[1-6]|tr|table|blockquote|pre|section)\s*>',
        caseSensitive: false,
      ),
      '\n',
    );
    text = text.replaceAll(
      RegExp(
        r'<\s*(p|div|ul|ol|h[1-6]|table|blockquote|pre|section)\b[^>]*>',
        caseSensitive: false,
      ),
      '\n',
    );
    text = text.replaceAll(_tag, '');
    text = decodeEntities(text);

    final lines = text
        .split('\n')
        .map((line) => line.replaceAll(RegExp(r'[ \t ]+'), ' ').trim())
        .toList();
    final out = <String>[];
    for (final line in lines) {
      if (line.isEmpty) {
        if (out.isNotEmpty && out.last.isNotEmpty) out.add('');
        continue;
      }
      out.add(line);
    }
    while (out.isNotEmpty && out.last.isEmpty) {
      out.removeLast();
    }
    return out.join('\n');
  }

  static String decodeEntities(String input) {
    return input.replaceAllMapped(
      RegExp(r'&(#x[0-9a-fA-F]+|#\d+|[a-zA-Z]+);'),
      (m) {
        final code = m.group(1)!;
        if (code.startsWith('#x') || code.startsWith('#X')) {
          final value = int.tryParse(code.substring(2), radix: 16);
          return value == null ? m.group(0)! : String.fromCharCode(value);
        }
        if (code.startsWith('#')) {
          final value = int.tryParse(code.substring(1));
          return value == null ? m.group(0)! : String.fromCharCode(value);
        }
        return _named[code.toLowerCase()] ?? m.group(0)!;
      },
    );
  }

  static const _named = {
    'amp': '&',
    'lt': '<',
    'gt': '>',
    'quot': '"',
    'apos': "'",
    'nbsp': ' ',
    'bull': '•',
    'middot': '·',
    'ndash': '–',
    'mdash': '—',
    'hellip': '…',
    'copy': '©',
    'reg': '®',
  };
}
