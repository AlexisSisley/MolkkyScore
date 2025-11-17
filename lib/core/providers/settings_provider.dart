// Fichier : lib/core/providers/settings_provider.dart

import 'dart:convert'; // Pour jsonEncode/Decode
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:molkky_score/models/settings.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Importé

// ... (clé et provider inchangés)
const String _kSettingsKey = 'appSettings';
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences non initialisé');
});

// 2. Le StateNotifier
class SettingsNotifier extends StateNotifier<AppSettings> {
  final SharedPreferences _prefs;

  // On reçoit l'instance de SharedPreferences en paramètre
  SettingsNotifier(this._prefs) : super(AppSettings()) {
    // On charge les paramètres dès l'initialisation
    loadSettings();
  }

  void loadSettings() {
    final String? jsonString = _prefs.getString(_kSettingsKey);
    if (jsonString != null) {
      try {
        final Map<String, dynamic> map = jsonDecode(jsonString);
        state = AppSettings.fromJson(map);
      } catch (e) {
        // En cas d'erreur de désérialisation, on garde les valeurs par défaut
        debugPrint('Erreur chargement settings: $e');
      }
    }
  }

  Future<void> _saveSettings() async {
    try {
      final Map<String, dynamic> map = state.toJson();
      final String jsonString = jsonEncode(map);
      await _prefs.setString(_kSettingsKey, jsonString);
    } catch (e) {
      debugPrint('Erreur sauvegarde settings: $e');
    }
  }

  void setThemeMode(ThemeMode themeMode) {
    state = state.copyWith(themeMode: themeMode);
    _saveSettings();
  }

  void setExchangeScores(bool enabled) {
    state = state.copyWith(exchangeScores: enabled);
    _saveSettings();
  }

  void setQuickGame(bool enabled) {
    state = state.copyWith(quickGame: enabled);
    _saveSettings();
  }

  void setThreeErrorsRule(ThreeErrorsRule rule) {
    state = state.copyWith(threeErrorsRule: rule);
    _saveSettings();
  }
  
  void setGameEndCondition(GameEndCondition rule) {
    state = state.copyWith(gameEndCondition: rule);
    _saveSettings();
  }

  // --- NOUVELLE MÉTHODE ---
  // (Utilisée par l'écran des paramètres)
  void setDefaultGameMode(GameMode mode) {
    state = state.copyWith(defaultGameMode: mode);
    // Pas besoin de _saveSettings() car ce n'est pas persisté
  }
  // --- FIN NOUVELLE MÉTHODE ---
}

// 3. Le Provider (inchangé)
final settingsProvider = StateNotifierProvider<SettingsNotifier, AppSettings>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return SettingsNotifier(prefs);
});