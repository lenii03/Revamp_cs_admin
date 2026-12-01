/// Very small Markdown -> HTML for release notes:
/// `#`..`######` headings, `-` / `*` list items, `**bold**`, `` `code` ``,
/// blank line = new paragraph.
String markdownToHtml(String markdown) {
  final out = StringBuffer();
  final paragraph = <String>[];
  var inList = false;

  void flushParagraph() {
    if (paragraph.isEmpty) return;
    out.writeln('<p>${paragraph.map(_inline).join('<br/>')}</p>');
    paragraph.clear();
  }

  void closeList() {
    if (!inList) return;
    out.writeln('</ul>');
    inList = false;
  }

  for (final rawLine in markdown.replaceAll('\r\n', '\n').split('\n')) {
    final line = rawLine.trimRight();
    final trimmed = line.trim();
    if (trimmed.isEmpty) {
      flushParagraph();
      closeList();
      continue;
    }
    final heading = RegExp(r'^(#{1,6})\s+(.*)$').firstMatch(trimmed);
    if (heading != null) {
      flushParagraph();
      closeList();
      final level = heading.group(1)!.length;
      out.writeln('<h$level>${_inline(heading.group(2)!.trim())}</h$level>');
      continue;
    }
    final item = RegExp(r'^[-*]\s+(.*)$').firstMatch(trimmed);
    if (item != null) {
      flushParagraph();
      if (!inList) {
        out.writeln('<ul>');
        inList = true;
      }
      out.writeln('<li>${_inline(item.group(1)!.trim())}</li>');
      continue;
    }
    closeList();
    paragraph.add(trimmed);
  }
  flushParagraph();
  closeList();
  return out.toString().trim();
}

String _escape(String text) => text
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

String _inline(String text) {
  final parts = <String>[];
  final code = RegExp(r'`([^`]+)`');
  var last = 0;
  for (final m in code.allMatches(text)) {
    parts.add(_bold(_escape(text.substring(last, m.start))));
    parts.add('<code>${_escape(m.group(1)!)}</code>');
    last = m.end;
  }
  parts.add(_bold(_escape(text.substring(last))));
  return parts.join();
}

String _bold(String escaped) => escaped.replaceAllMapped(
  RegExp(r'\*\*(.+?)\*\*'),
  (m) => '<strong>${m.group(1)}</strong>',
);
