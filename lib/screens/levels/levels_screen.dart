import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../game/levels/level_loader.dart';
import '../../models/level_model.dart';
import '../../services/local_storage_service.dart';
import '../../widgets/common.dart';
import '../gameplay/gameplay_screen.dart';

IconData modeIcon(GameMode m) => switch (m) {
  GameMode.classic => Icons.visibility_rounded,
  GameMode.speed => Icons.timer_rounded,
  GameMode.perfect => Icons.diamond_rounded,
  GameMode.color => Icons.palette_rounded,
  GameMode.room => Icons.chair_rounded,
  GameMode.free => Icons.brush_rounded,
};

class LevelsScreen extends StatelessWidget {
  const LevelsScreen({super.key, required this.world});
  final int world;

  @override
  Widget build(BuildContext context) {
    final store = LocalStorageService.instance;
    final theme = WorldTheme.of(world);
    return AppPage(
      title: WorldInfo.all[world - 1].name,
      world: world,
      child: FutureBuilder<List<Level>>(
        future: LevelLoader.instance.world(world),
        builder: (context, snap) {
          final levels = snap.data;
          if (levels == null) return const Center(child: CircularProgressIndicator());
          return ListenableBuilder(
            listenable: store,
            builder: (context, _) => Constrained(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.82,
                ),
                itemCount: levels.length,
                itemBuilder: (context, i) {
                  final l = levels[i];
                  final p = store.progress;
                  final unlocked = p.isUnlocked(l.id);
                  final rec = p.records[l.id];
                  final number = (l.id - 1) % LevelLoader.perWorld + 1;
                  return Semantics(
                    button: true,
                    label: 'Level $number, ${l.mode.title}${unlocked ? '' : ', locked'}${rec == null ? '' : ', ${rec.stars} stars'}',
                    excludeSemantics: true,
                    child: GestureDetector(
                      onTap: () {
                        tapFeedback();
                        if (unlocked) Navigator.of(context).push(appRoute(GameplayScreen(level: l)));
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: unlocked ? Colors.white : Colors.white.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: rec != null ? theme.accent : Colors.white, width: 2.5),
                          boxShadow: unlocked ? [BoxShadow(color: AppColors.ink.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, 5))] : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(unlocked ? modeIcon(l.mode) : Icons.lock_rounded, size: 18, color: unlocked ? theme.accent : AppColors.inkSoft),
                            Text(
                              '$number',
                              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: unlocked ? AppColors.ink : AppColors.inkSoft),
                            ),
                            StarRow(stars: rec?.stars ?? 0, size: 14),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
