// Writes store/legal/privacy_policy.html from the in-app text, so the PDF and the
// app never disagree; the PDF is printed from it with headless Chrome (RELEASE.md).
// Run from the project root: dart run tool/make_legal.dart
import 'dart:convert';
import 'dart:io';

import 'package:memory_architect/legal/legal_content.dart';

void main() {
  const esc = HtmlEscape();
  final lines = privacyPolicy.trim().split('\n').where((l) => l.trim().isNotEmpty).toList();
  final b = StringBuffer()
    ..writeln('<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><title>Memory Architect – Privacy Policy</title><style>')
    ..writeln('body{font:15px/1.6 -apple-system,Helvetica,Arial,sans-serif;color:#24285c;max-width:720px;margin:40px auto;padding:0 24px}')
    ..writeln('h1{color:#ff7a66;margin-bottom:4px}h2{color:#24285c;font-size:17px;margin-top:26px;margin-bottom:4px}.meta{color:#6b6f9e;font-size:13px}@page{margin:18mm}</style></head><body>')
    ..writeln('<h1>${esc.convert(lines[0])}</h1><p class="meta">${esc.convert(lines[1])}</p>');
  for (final l in lines.skip(2)) {
    b.writeln(RegExp(r'^\d+\. ').hasMatch(l) ? '<h2>${esc.convert(l)}</h2>' : '<p>${esc.convert(l)}</p>');
  }
  b.writeln('</body></html>');
  final dir = Directory('store/legal')..createSync(recursive: true);
  File('${dir.path}/privacy_policy.html').writeAsStringSync(b.toString());
  stdout.writeln('Wrote ${dir.path}/privacy_policy.html');
}
