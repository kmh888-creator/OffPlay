import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'engine/base.dart';

/// 应用外观风格。
/// Android：classic（默认）/ m3 / miuix；iOS：classic（默认）/ ios18。
enum AppStyle { classic, m3, miuix, ios18 }

const List<AppStyle> kAndroidStyles = [AppStyle.classic, AppStyle.m3, AppStyle.miuix];
const List<AppStyle> kIosStyles = [AppStyle.classic, AppStyle.ios18];

String styleLabel(AppStyle s) {
  switch (s) {
    case AppStyle.classic:
      return '默认风格';
    case AppStyle.m3:
      return 'Material 3';
    case AppStyle.miuix:
      return 'MIUI X';
    case AppStyle.ios18:
      return 'iOS 18';
  }
}

String styleDesc(AppStyle s) {
  switch (s) {
    case AppStyle.classic:
      return '深色夜间风格，离线小游戏原始界面';
    case AppStyle.m3:
      return 'Material You，动态配色，可自定义主题色';
    case AppStyle.miuix:
      return '小米澎湃 HyperOS 风格，大圆角卡片';
    case AppStyle.ios18:
      return 'iOS 18 系统 App 同款分组列表风格';
  }
}

/// M3 可选的预设主题色。
const List<Color> kSeedColors = [
  Color(0xFF6750A4),
  Color(0xFF4F8DF7),
  Color(0xFF00897B),
  Color(0xFF2E7D32),
  Color(0xFFF4511E),
  Color(0xFFE53935),
  Color(0xFFD81B60),
  Color(0xFF8E24AA),
  Color(0xFF546E7A),
  Color(0xFF6D4C41),
  Color(0xFF00ACC1),
  Color(0xFFFFB300),
];

/// 全局外观/模式状态（持久化到 SharedPreferences）。
class AppTheme {
  static final ValueNotifier<AppStyle> style = ValueNotifier(AppStyle.classic);
  static final ValueNotifier<Color> seed = ValueNotifier(const Color(0xFF4F8DF7));
  /// true = 双人模式
  static final ValueNotifier<bool> dualMode = ValueNotifier(false);
  static bool isIOS = false;

  static List<AppStyle> get styles => isIOS ? kIosStyles : kAndroidStyles;

  static Future<void> load() async {
    isIOS = defaultTargetPlatform == TargetPlatform.iOS;
    final p = AppState.prefs;
    final saved = p?.getString('style');
    final allowed = styles;
    AppStyle s = AppStyle.classic;
    for (final a in allowed) {
      if (a.name == saved) s = a;
    }
    style.value = s;
    final sc = p?.getInt('seed');
    if (sc != null) seed.value = Color(sc);
    dualMode.value = p?.getString('mode') == 'dual';
  }

  static Future<void> setStyle(AppStyle s) async {
    style.value = s;
    await AppState.prefs?.setString('style', s.name);
  }

  static Future<void> setSeed(Color c) async {
    seed.value = c;
    await AppState.prefs?.setInt('seed', c.toARGB32());
  }

  static Future<void> setDualMode(bool v) async {
    dualMode.value = v;
    await AppState.prefs?.setString('mode', v ? 'dual' : 'single');
  }

  static ThemeData theme() => buildTheme(style.value, seed.value);
}

ThemeData buildTheme(AppStyle s, Color seed) {
  switch (s) {
    case AppStyle.classic:
      return _classicTheme();
    case AppStyle.m3:
      return _m3Theme(seed);
    case AppStyle.miuix:
      return _miuixTheme();
    case AppStyle.ios18:
      return _iosTheme();
  }
}

ThemeData _classicTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF4F8DF7), brightness: Brightness.dark);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFF0F1218),
    cardColor: const Color(0xFF1E232E),
    appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF0F1218), surfaceTintColor: Colors.transparent, foregroundColor: Colors.white, elevation: 0),
  );
}

ThemeData _m3Theme(Color seed) {
  final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.light);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    cardColor: scheme.surfaceContainerLow,
    appBarTheme: AppBarTheme(backgroundColor: scheme.surface, surfaceTintColor: Colors.transparent, foregroundColor: scheme.onSurface, elevation: 0, scrolledUnderElevation: 0),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: BorderSide.none,
      backgroundColor: scheme.surfaceContainerHigh,
      selectedColor: scheme.primary,
      labelStyle: TextStyle(color: scheme.onSurfaceVariant),
      secondaryLabelStyle: TextStyle(color: scheme.onPrimary),
    ),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(shape: const StadiumBorder())),
  );
}

ThemeData _miuixTheme() {
  const accent = Color(0xFF3482FF);
  final base = ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.light);
  final scheme = base.copyWith(primary: accent, onPrimary: Colors.white, surface: const Color(0xFFF3F4F6), onSurface: const Color(0xFF1A1A1A), surfaceContainerLow: Colors.white, surfaceContainerHigh: const Color(0xFFECEFF3));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFFF3F4F6),
    cardColor: Colors.white,
    splashFactory: NoSplash.splashFactory,
    appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFF3F4F6), surfaceTintColor: Colors.transparent, foregroundColor: Color(0xFF1A1A1A), elevation: 0, scrolledUnderElevation: 0, centerTitle: true, titleTextStyle: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A))),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: BorderSide.none,
      backgroundColor: Colors.white,
      selectedColor: accent,
      labelStyle: const TextStyle(color: Color(0xFF4B4B4B), fontSize: 13, fontWeight: FontWeight.w500),
      secondaryLabelStyle: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
    ),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(backgroundColor: accent, shape: const StadiumBorder())),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith((st) => st.contains(WidgetState.selected) ? accent : const Color(0xFFD5D8DE)),
      thumbColor: WidgetStateProperty.all(Colors.white),
    ),
  );
}

ThemeData _iosTheme() {
  const accent = Color(0xFF007AFF);
  final base = ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.light);
  final scheme = base.copyWith(primary: accent, onPrimary: Colors.white, surface: const Color(0xFFF2F2F7), onSurface: const Color(0xFF1C1C1E), surfaceContainerLow: Colors.white, surfaceContainerHigh: const Color(0xFFE9E9EE));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFFF2F2F7),
    cardColor: Colors.white,
    splashFactory: NoSplash.splashFactory,
    appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFF2F2F7), surfaceTintColor: Colors.transparent, foregroundColor: Color(0xFF1C1C1E), elevation: 0, scrolledUnderElevation: 0, titleTextStyle: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: Color(0xFF1C1C1E))),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(backgroundColor: accent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
  );
}
