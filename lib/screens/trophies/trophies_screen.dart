import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../models/player_progress.dart';
import '../../services/local_storage_service.dart';
import '../../widgets/common.dart';

/// Achievement milestones and local daily challenge records.
class TrophiesScreen extends StatelessWidget {
  const TrophiesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = LocalStorageService.instance;
    final p = store.progress;
    final now = DateTime.now();
    final list = Achievement.all(p, store.creations.length, now);
    return AppPage(
      title: 'Trophies',
      world: 4,
      child: Constrained(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
          children: [
            SoftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.local_fire_department_rounded, color: AppColors.coral),
                      const SizedBox(width: 6),
                      Text('Daily streak: ${p.dailyStreak(now)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (var i = 6; i >= 0; i--)
                        () {
                          final d = now.subtract(Duration(days: i));
                          final score = p.daily[PlayerProgress.dayKey(d)];
                          final done = (score ?? -1) >= 0;
                          return Semantics(
                            label: '${d.day}/${d.month}: ${done ? '$score percent' : 'not played'}',
                            excludeSemantics: true,
                            child: Column(
                              children: [
                                CircleAvatar(
                                  radius: 17,
                                  backgroundColor: done ? AppColors.mint : const Color(0xFFEDE8F6),
                                  child: done
                                      ? const Icon(Icons.check_rounded, size: 18, color: AppColors.ink)
                                      : Text('${d.day}', style: const TextStyle(fontSize: 12)),
                                ),
                                const SizedBox(height: 2),
                                Text(done ? '$score%' : '–', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                              ],
                            ),
                          );
                        }(),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            for (final a in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SoftCard(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: a.done ? AppColors.gold : const Color(0xFFEDE8F6),
                        child: Icon(a.done ? Icons.emoji_events_rounded : Icons.lock_outline_rounded, color: a.done ? Colors.white : AppColors.inkSoft),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a.title, style: const TextStyle(fontWeight: FontWeight.w900)),
                            Text(a.detail, style: const TextStyle(fontSize: 13, color: AppColors.inkSoft)),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(5),
                              child: LinearProgressIndicator(
                                value: a.progress,
                                minHeight: 7,
                                color: a.done ? AppColors.gold : AppColors.lavender,
                                backgroundColor: const Color(0xFFEDE8F6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
