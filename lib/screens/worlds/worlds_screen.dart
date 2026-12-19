import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../game/levels/level_loader.dart';
import '../../models/level_model.dart';
import '../../services/local_storage_service.dart';
import '../../widgets/common.dart';
import '../levels/levels_screen.dart';

class WorldsScreen extends StatelessWidget {
  const WorldsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = LocalStorageService.instance;
    return AppPage(
      title: 'Worlds',
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) => Constrained(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
            children: [for (final w in WorldInfo.all) _WorldCard(info: w)],
          ),
        ),
      ),
    );
  }
}

class _WorldCard extends StatelessWidget {
  const _WorldCard({required this.info});
  final WorldInfo info;

  @override
  Widget build(BuildContext context) {
    final p = LocalStorageService.instance.progress;
    const per = LevelLoader.perWorld;
    final unlocked = p.isUnlocked((info.number - 1) * per + 1);
    final stars = p.worldStars(info.number, per);
    final theme = WorldTheme.of(info.number);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Semantics(
        button: true,
        label: '${info.name}, ${unlocked ? '$stars of 60 stars' : 'locked'}',
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () {
            tapFeedback();
            if (!unlocked) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Finish ${WorldInfo.all[info.number - 2].name} to unlock')));
              return;
            }
            Navigator.of(context).push(appRoute(LevelsScreen(world: info.number)));
          },
          child: Container(
            height: 160,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: LinearGradient(colors: [theme.sky[0], theme.sky[2]], begin: Alignment.topLeft, end: Alignment.bottomRight),
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [BoxShadow(color: theme.accent.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8))],
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 150,
                  child: FutureBuilder<List<Level>>(
                    future: LevelLoader.instance.world(info.number),
                    builder: (context, snap) {
                      final l = snap.data?.elementAt(info.number == 1 ? 6 : 0);
                      if (l == null) return const SizedBox();
                      return Opacity(
                        opacity: unlocked ? 1 : 0.45,
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: MiniScene(pieces: l.pieces, cols: l.cols, rows: l.rows, world: info.number, bob: false),
                        ),
                      );
                    },
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(0, 14, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'WORLD ${info.number}',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 2, color: AppColors.ink.withValues(alpha: 0.55)),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            info.name,
                            maxLines: 1,
                            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: AppColors.ink),
                          ),
                        ),
                        Text(
                          info.tagline,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, color: AppColors.inkSoft),
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Icon(unlocked ? Icons.star_rounded : Icons.lock_rounded, color: unlocked ? AppColors.gold : AppColors.inkSoft, size: 20),
                            const SizedBox(width: 4),
                            Text(unlocked ? '$stars / 60' : 'Locked', style: const TextStyle(fontWeight: FontWeight.w800)),
                            const SizedBox(width: 10),
                            if (unlocked)
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: stars / 60,
                                    minHeight: 8,
                                    color: theme.accent,
                                    backgroundColor: Colors.white.withValues(alpha: 0.7),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
