import 'package:flutter/material.dart';

import '../screens/splash/splash_screen.dart';
import '../services/audio_service.dart';
import 'theme.dart';

class MemoryArchitectApp extends StatefulWidget {
  const MemoryArchitectApp({super.key, this.initAudio = true, this.splashTime = const Duration(milliseconds: 1800)});

  /// Tests pass false so the audio plugin is never touched.
  final bool initAudio;
  final Duration splashTime;

  @override
  State<MemoryArchitectApp> createState() => _MemoryArchitectAppState();
}

class _MemoryArchitectAppState extends State<MemoryArchitectApp> {
  late final _life = AppLifecycleListener(onShow: () => AudioService.instance.setForeground(true), onHide: () => AudioService.instance.setForeground(false));

  @override
  void initState() {
    super.initState();
    _life;
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Memory Architect',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    builder: (context, child) {
      // Tablets: draw the phone layout 30% larger instead of leaving it tiny.
      final mq = MediaQuery.of(context);
      if (mq.size.shortestSide < 700) return child!;
      const s = 1.3;
      return FittedBox(
        fit: BoxFit.fill,
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: mq.size.width / s,
          height: mq.size.height / s,
          child: MediaQuery(
            data: mq.copyWith(size: mq.size / s, padding: mq.padding / s, viewPadding: mq.viewPadding / s, viewInsets: mq.viewInsets / s),
            child: child!,
          ),
        ),
      );
    },
    home: SplashScreen(initAudio: widget.initAudio, minDuration: widget.splashTime),
  );
}
