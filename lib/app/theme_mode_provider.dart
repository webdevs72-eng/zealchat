import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const _boxName = 'app_settings';
  static const _key = 'theme_mode';

  @override
  ThemeMode build() {
    _initBox();
    return _readFromBox();
  }

  Future<void> _initBox() async {
    if (!Hive.isBoxOpen(_boxName)) {
      try {
        await Hive.openBox<String>(_boxName);
      } catch (_) {}
    }
  }

  ThemeMode _readFromBox() {
    try {
      final box = Hive.box<String>(_boxName);
      final raw = box.get(_key);
      switch (raw) {
        case 'light':
          return ThemeMode.light;
        case 'dark':
          return ThemeMode.dark;
        case 'system':
        default:
          return ThemeMode.system;
      }
    } catch (_) {
      return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    try {
      await _initBox();
      final box = Hive.box<String>(_boxName);
      
      // Write to storage first
      switch (mode) {
        case ThemeMode.light:
          await box.put(_key, 'light');
          break;
        case ThemeMode.dark:
          await box.put(_key, 'dark');
          break;
        case ThemeMode.system:
          await box.put(_key, 'system');
          break;
      }
      
      // Update state after storage write completes to avoid rebuild issues
      state = mode;
    } catch (_) {}
  }
}

final themeModeProvider =
    NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);
