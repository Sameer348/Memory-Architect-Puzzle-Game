import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../legal/legal_content.dart';
import '../../services/audio_service.dart';
import '../../services/local_storage_service.dart';
import '../../widgets/common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final s = LocalStorageService.instance;

  Future<void> _apply() async {
    setState(() {});
    await s.saveSettings();
    await AudioService.instance.refresh();
  }

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Reset all progress?'),
        content: const Text(
          'Stars, coins, hints, unlocked objects and daily records will be erased from this device. Free Build designs are kept. This cannot be undone.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(d, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await s.resetProgress();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Progress reset')));
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Settings',
    world: 2,
    child: Constrained(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
        children: [
          SoftCard(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Mute all sound', style: TextStyle(fontWeight: FontWeight.w800)),
                  value: s.muted,
                  onChanged: (v) {
                    s.muted = v;
                    _apply();
                  },
                ),
                _slider('Music', Icons.music_note_rounded, s.musicVolume, (v) => s.musicVolume = v),
                _slider('Sound effects', Icons.volume_up_rounded, s.sfxVolume, (v) => s.sfxVolume = v),
                SwitchListTile(
                  title: const Text('Vibration', style: TextStyle(fontWeight: FontWeight.w800)),
                  value: s.haptics,
                  onChanged: (v) {
                    s.haptics = v;
                    _apply();
                  },
                ),
                SwitchListTile(
                  title: const Text('Reduce motion', style: TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: const Text('Fewer animations and no confetti'),
                  value: s.reducedMotion,
                  onChanged: (v) {
                    s.reducedMotion = v;
                    _apply();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SoftCard(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.privacy_tip_rounded),
                  title: const Text('Privacy policy', style: TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: const Text('No data collected. Everything stays on your device.'),
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (d) => AlertDialog(
                      title: const Text('Privacy policy'),
                      content: const SingleChildScrollView(child: Text(privacyPolicy)),
                      actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('Close'))],
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.restart_alt_rounded, color: Colors.red),
                  title: const Text('Reset progress', style: TextStyle(fontWeight: FontWeight.w800)),
                  onTap: _reset,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _slider(String label, IconData icon, double value, void Function(double) set) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Row(
      children: [
        Icon(icon, color: AppColors.inkSoft),
        const SizedBox(width: 8),
        SizedBox(
          width: 104,
          child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
        Expanded(
          child: Slider(
            value: value,
            label: '${(value * 100).round()}%',
            semanticFormatterCallback: (v) => '$label ${(v * 100).round()} percent',
            onChanged: s.muted ? null : (v) => setState(() => set(v)),
            onChangeEnd: (_) => _apply(),
          ),
        ),
      ],
    ),
  );
}
