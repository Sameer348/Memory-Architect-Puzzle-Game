import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../services/audio_service.dart';
import '../../services/local_storage_service.dart';
import '../../widgets/common.dart';
import '../home/home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.initAudio = true, this.minDuration = const Duration(milliseconds: 1800)});
  final bool initAudio;
  final Duration minDuration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..forward();

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final wait = Future<void>.delayed(widget.minDuration);
    await LocalStorageService.instance.load();
    if (widget.initAudio) await AudioService.instance.init();
    await wait;
    if (mounted) Navigator.of(context).pushReplacement(appRoute(const HomeScreen()));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SkyBackdrop(
      child: Center(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, child) {
            final t = Curves.easeOutBack.transform(_c.value.clamp(0, 1));
            return Opacity(
              opacity: _c.value.clamp(0, 1),
              child: Transform.scale(scale: 0.8 + 0.2 * t, child: child),
            );
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(width: 220, height: 200, child: MiniScene(pieces: logoScene, cols: 3, rows: 3)),
              const SizedBox(height: 18),
              const Text(
                'Memory Architect',
                style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: AppColors.ink, letterSpacing: -0.5),
              ),
              const SizedBox(height: 4),
              Text(
                'BUILD FROM MEMORIES',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.inkSoft, letterSpacing: 3),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
