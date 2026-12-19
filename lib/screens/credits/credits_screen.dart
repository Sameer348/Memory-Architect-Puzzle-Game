import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../widgets/common.dart';

class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key});

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Credits',
    world: 4,
    child: Constrained(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          SizedBox(height: 160, child: MiniScene(pieces: logoScene, cols: 3, rows: 3, world: 4)),
          SizedBox(height: 12),
          SoftCard(
            child: Column(
              children: [
                Text('Memory Architect', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                Text('Build From Memories · version 1.0.0', style: TextStyle(color: AppColors.inkSoft)),
                SizedBox(height: 16),
                _Line('Game design & code', 'The Memory Architect team'),
                _Line('Art', 'Every object drawn in code — original isometric art'),
                _Line('Music & sound', 'Synthesised from scratch — original audio'),
                _Line('Built with', 'Flutter and the Flame engine (open source)'),
                SizedBox(height: 12),
                Text(
                  'No ads · No tracking · No accounts · Works offline',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy),
                ),
                SizedBox(height: 8),
                Text('Thank you for playing!', style: TextStyle(color: AppColors.inkSoft)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line(this.title, this.value);
  final String title, value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Column(
      children: [
        Text(
          title.toUpperCase(),
          style: const TextStyle(fontSize: 11, letterSpacing: 2, fontWeight: FontWeight.w900, color: AppColors.inkSoft),
        ),
        Text(
          value,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}
