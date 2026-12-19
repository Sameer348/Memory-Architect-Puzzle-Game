import 'package:flutter/material.dart';

abstract final class AppColors {
  static const cream = Color(0xFFFFF6E8);
  static const blue = Color(0xFF8EC5FF);
  static const lavender = Color(0xFFB9A3F0);
  static const coral = Color(0xFFFF8F7A);
  static const mint = Color(0xFF8FE0B8);
  static const gold = Color(0xFFFFC94A);
  static const navy = Color(0xFF283368);
  static const ink = Color(0xFF2B2E5E);
  static const inkSoft = Color(0xFF6B6F9E);
  static const card = Color(0xF2FFFFFF);
}

/// Look of one world: sky, island and accent.
class WorldTheme {
  const WorldTheme(this.sky, this.top, this.top2, this.side, this.accent);
  final List<Color> sky;
  final Color top, top2, side, accent;

  static const all = [
    WorldTheme([Color(0xFFFFE9D6), Color(0xFFFFD3C4), Color(0xFFE7D4F7)], Color(0xFFD7F0CF), Color(0xFFCBE9C2), Color(0xFFC79B78), AppColors.coral),
    WorldTheme([Color(0xFFDDF0FF), Color(0xFFC7DEFF), Color(0xFFE9E1FF)], Color(0xFFE9ECF3), Color(0xFFDCE1EC), Color(0xFF9BA3BF), AppColors.blue),
    WorldTheme([Color(0xFFE3FFF4), Color(0xFFC9F0FF), Color(0xFFD9CCFF)], Color(0xFFC9F0D6), Color(0xFFB9E8C9), Color(0xFFA98DCB), AppColors.mint),
    WorldTheme([Color(0xFFFFF6DE), Color(0xFFFFE6B8), Color(0xFFFFD6CC)], Color(0xFFF4EADB), Color(0xFFEBDDC8), Color(0xFFC6A27C), AppColors.gold),
    WorldTheme([Color(0xFFEDE4FF), Color(0xFFD6C9FF), Color(0xFFB8C2F5)], Color(0xFFE8E0F6), Color(0xFFDCD2EF), Color(0xFF7C76B5), AppColors.lavender),
  ];

  static WorldTheme of(int world) => all[(world - 1).clamp(0, 4)];
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.lavender, surface: AppColors.cream, primary: AppColors.navy),
    scaffoldBackgroundColor: AppColors.cream,
    fontFamily: null,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: AppColors.ink, displayColor: AppColors.ink),
    sliderTheme: const SliderThemeData(activeTrackColor: AppColors.coral, thumbColor: AppColors.coral, inactiveTrackColor: Color(0xFFE9E1F5)),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : const Color(0xFFB7B3CF)),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.mint : const Color(0xFFE9E1F5)),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: AppColors.navy,
      contentTextStyle: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
      behavior: SnackBarBehavior.floating,
      shape: StadiumBorder(),
    ),
    dialogTheme: const DialogThemeData(backgroundColor: AppColors.cream),
  );
}
