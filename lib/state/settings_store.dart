import 'package:flutter/material.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/models.dart';

/// Persisted preferences: the word form, light or dark, how many times the
/// app has been opened (for the hint on Home), and how many times it has
/// shown how to zoom. Nothing else is stored, and nothing leaves the phone.
abstract class SettingsStore {
  WordForm? get wordForm;
  ThemeMode? get themeMode;

  /// Openings so far, 0 before the very first one.
  int get launchCount;

  /// Openings that showed how to zoom with two fingers.
  int get pinchHints;
  Future<void> setWordForm(WordForm form);
  Future<void> setThemeMode(ThemeMode mode);
  Future<void> setLaunchCount(int count);
  Future<void> setPinchHints(int count);
}

class PrefsSettingsStore implements SettingsStore {
  PrefsSettingsStore._(this._prefs);

  final SharedPreferences _prefs;

  static const _formKey = 'word_form';
  static const _themeKey = 'theme';
  static const _launchKey = 'launch_count';
  static const _pinchKey = 'pinch_hints';

  /// What older versions kept, dropped once: the chosen wheel (v1.0.0, then
  /// while the app had four), and light or dark from test builds before
  /// 2026-11-26, so every phone starts again on "Kaip telefone".
  static const oldKeys = ['selectedImage', 'wheel_id', 'theme_mode'];

  static Future<PrefsSettingsStore> load() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in oldKeys) {
      if (prefs.containsKey(key)) await prefs.remove(key);
    }
    return PrefsSettingsStore._(prefs);
  }

  @override
  WordForm? get wordForm => switch (_prefs.getString(_formKey)) {
    'feminine' => WordForm.feminine,
    'masculine' => WordForm.masculine,
    'both' => WordForm.both,
    _ => null,
  };

  @override
  ThemeMode? get themeMode => switch (_prefs.getString(_themeKey)) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    'system' => ThemeMode.system,
    _ => null,
  };

  @override
  int get launchCount => _prefs.getInt(_launchKey) ?? 0;

  @override
  int get pinchHints => _prefs.getInt(_pinchKey) ?? 0;

  @override
  Future<void> setPinchHints(int count) => _prefs.setInt(_pinchKey, count);

  @override
  Future<void> setLaunchCount(int count) => _prefs.setInt(_launchKey, count);

  @override
  Future<void> setThemeMode(ThemeMode mode) =>
      _prefs.setString(_themeKey, mode.name);

  @override
  Future<void> setWordForm(WordForm form) =>
      _prefs.setString(_formKey, form.name);
}

/// For tests and previews.
class MemorySettingsStore implements SettingsStore {
  MemorySettingsStore({
    this.wordForm,
    this.themeMode,
    this.launchCount = 0,
    this.pinchHints = 0,
  });

  @override
  WordForm? wordForm;

  @override
  ThemeMode? themeMode;

  @override
  int launchCount;

  @override
  int pinchHints;

  @override
  Future<void> setPinchHints(int count) async => pinchHints = count;

  @override
  Future<void> setLaunchCount(int count) async => launchCount = count;

  @override
  Future<void> setThemeMode(ThemeMode mode) async => themeMode = mode;

  @override
  Future<void> setWordForm(WordForm form) async => wordForm = form;
}
