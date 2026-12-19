// Renders the 1024px app icon with the game's own art engine.
// Run: flutter test tool/render_icon.dart   → store/icon_1024.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memory_architect/widgets/common.dart';

void main() {
  testWidgets('icon', (t) async {
    final key = GlobalKey();
    await t.binding.setSurfaceSize(const Size(1024, 1024));
    t.view.devicePixelRatio = 1;
    await t.pumpWidget(
      MediaQuery(data: const MediaQueryData(), child: Directionality(textDirection: TextDirection.ltr, child: RepaintBoundary(
        key: key,
        child: Container(
          width: 1024,
          height: 1024,
          decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFE3D3), Color(0xFFFFC6C0), Color(0xFFCDB8F5)]),
          ),
          child: Stack(
            children: [
              Positioned(left: 560, top: 70, child: Container(width: 380, height: 380, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Colors.white.withValues(alpha: 0.75), Colors.white.withValues(alpha: 0)])))),
              const Positioned.fill(child: Padding(padding: EdgeInsets.fromLTRB(20, 40, 20, 0), child: MiniScene(pieces: logoScene, cols: 3, rows: 3, bob: false))),
            ],
          ),
        ),
      ))),
    );
    await t.pump();
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await boundary.toImage();
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory('store').createSync();
      File('store/icon_1024.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  });
}
