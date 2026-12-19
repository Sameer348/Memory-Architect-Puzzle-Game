import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../game/levels/level_generator.dart';
import '../../game/levels/level_loader.dart';
import '../../models/player_progress.dart';
import '../../services/local_storage_service.dart';
import '../../widgets/common.dart';
import '../credits/credits_screen.dart';
import '../free_build/free_build_screen.dart';
import '../gameplay/gameplay_screen.dart';
import '../settings/settings_screen.dart';
import '../trophies/trophies_screen.dart';
import '../worlds/worlds_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _play(BuildContext context) async {
    final p = LocalStorageService.instance.progress;
    final level = await LevelLoader.instance.level(p.nextLevel);
    if (context.mounted) await Navigator.of(context).push(appRoute(GameplayScreen(level: level)));
  }

  void _daily(BuildContext context) {
    final now = DateTime.now();
    Navigator.of(context).push(appRoute(GameplayScreen(level: dailyLevel(now), dailyKey: PlayerProgress.dayKey(now))));
  }

  @override
  Widget build(BuildContext context) {
    final store = LocalStorageService.instance;
    return Scaffold(
      body: SkyBackdrop(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: store,
            builder: (context, _) {
              final p = store.progress;
              final todayDone = (p.daily[PlayerProgress.dayKey(DateTime.now())] ?? -1) >= 0;
              return LayoutBuilder(
                builder: (context, box) {
                  final compact = box.maxHeight < 700;
                  return Constrained(
                    maxWidth: 480,
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                          child: Row(
                            children: [
                              StatChip(icon: Icons.star_rounded, value: '${p.totalStars}', color: AppColors.gold, label: 'stars'),
                              const SizedBox(width: 8),
                              StatChip(icon: Icons.toll_rounded, value: '${p.coins}', color: AppColors.coral, label: 'coins'),
                              const SizedBox(width: 8),
                              StatChip(icon: Icons.lightbulb_rounded, value: '${p.hints}', color: AppColors.mint, label: 'hints'),
                              const Spacer(),
                              RoundButton(
                                icon: Icons.settings_rounded,
                                tooltip: 'Settings',
                                onPressed: () => Navigator.of(context).push(appRoute(const SettingsScreen())),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          flex: compact ? 4 : 5,
                          child: const Padding(
                            padding: EdgeInsets.fromLTRB(40, 8, 40, 0),
                            child: MiniScene(pieces: logoScene, cols: 3, rows: 3),
                          ),
                        ),
                        const Text(
                          'Memory Architect',
                          style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, letterSpacing: -0.8, color: AppColors.ink),
                        ),
                        const Text(
                          'BUILD FROM MEMORIES',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.inkSoft, letterSpacing: 3),
                        ),
                        SizedBox(height: compact ? 14 : 26),
                        PillButton(
                          label: p.completed == 0 ? 'PLAY' : 'PLAY  ·  LEVEL ${p.nextLevel}',
                          icon: Icons.play_arrow_rounded,
                          width: 290,
                          height: 64,
                          onPressed: () => _play(context),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            PillButton(
                              label: 'Worlds',
                              icon: Icons.public_rounded,
                              color: AppColors.blue,
                              width: 139,
                              height: 52,
                              onPressed: () => Navigator.of(context).push(appRoute(const WorldsScreen())),
                            ),
                            const SizedBox(width: 12),
                            PillButton(
                              label: 'Free Build',
                              icon: Icons.brush_rounded,
                              color: AppColors.lavender,
                              width: 139,
                              height: 52,
                              onPressed: () => Navigator.of(context).push(appRoute(const FreeBuildScreen())),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        PillButton(
                          label: todayDone ? 'Daily Challenge  ✓' : 'Daily Challenge',
                          icon: Icons.today_rounded,
                          color: AppColors.mint,
                          textColor: AppColors.ink,
                          width: 290,
                          height: 52,
                          onPressed: () => _daily(context),
                        ),
                        const Spacer(),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              TextButton.icon(
                                onPressed: () => Navigator.of(context).push(appRoute(const TrophiesScreen())),
                                icon: const Icon(Icons.emoji_events_rounded),
                                label: const Text('Trophies'),
                              ),
                              const SizedBox(width: 12),
                              TextButton.icon(
                                onPressed: () => Navigator.of(context).push(appRoute(const CreditsScreen())),
                                icon: const Icon(Icons.favorite_rounded),
                                label: const Text('Credits'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
