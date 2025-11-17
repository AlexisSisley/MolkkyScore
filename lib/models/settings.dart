// Fichier : lib/models/settings.dart

// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:flutter/material.dart';

// Enum pour la règle des 3 erreurs
enum ThreeErrorsRule {
  endGame, // Fin de partie
  resetScore, // Remise à zéro
}

// Enum pour la condition de fin de partie
enum GameEndCondition {
  stopOnFirstWin, // Arrêter au premier gagnant
  continueForRank, // Continuer pour le classement
}

// --- NOUVEAU ENUM ---
// Enum pour le mode de jeu
enum GameMode {
  solo, // Chacun pour soi
  team, // En équipes
}
// --- FIN NOUVEAU ---


class AppSettings {
  final ThemeMode themeMode;
  final bool exchangeScores;
  final bool quickGame;
  final ThreeErrorsRule threeErrorsRule;
  final GameEndCondition gameEndCondition;
  // --- NOUVEAU CHAMP (non sauvegardé, juste pour la sélection) ---
  final GameMode defaultGameMode;
  // --- FIN NOUVEAU ---

  AppSettings({
    this.themeMode = ThemeMode.dark,
    this.exchangeScores = false,
    this.quickGame = false,
    this.threeErrorsRule = ThreeErrorsRule.endGame,
    this.gameEndCondition = GameEndCondition.stopOnFirstWin,
    // --- NOUVEAU (avec valeur par défaut) ---
    this.defaultGameMode = GameMode.solo,
    // --- FIN NOUVEAU ---
  });

  // Méthode pour copier l'objet avec des valeurs modifiées
  AppSettings copyWith({
    ThemeMode? themeMode,
    bool? exchangeScores,
    bool? quickGame,
    ThreeErrorsRule? threeErrorsRule,
    GameEndCondition? gameEndCondition,
    // --- NOUVEAU ---
    GameMode? defaultGameMode,
    // --- FIN NOUVEAU ---
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      exchangeScores: exchangeScores ?? this.exchangeScores,
      quickGame: quickGame ?? this.quickGame,
      threeErrorsRule: threeErrorsRule ?? this.threeErrorsRule,
      gameEndCondition: gameEndCondition ?? this.gameEndCondition,
      // --- NOUVEAU ---
      defaultGameMode: defaultGameMode ?? this.defaultGameMode,
      // --- FIN NOUVEAU ---
    );
  }

  // Fonctions pour la sérialisation
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'themeMode': themeMode.index,
      'exchangeScores': exchangeScores,
      'quickGame': quickGame,
      'threeErrorsRule': threeErrorsRule.index,
      'gameEndCondition': gameEndCondition.index,
      // On ne sauvegarde pas le defaultGameMode, c'est un choix temporaire
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> map) {
    return AppSettings(
      themeMode: ThemeMode.values[(map['themeMode'] ?? ThemeMode.dark.index).toInt()],
      exchangeScores: map['exchangeScores'] ?? false,
      quickGame: map['quickGame'] ?? false,
      threeErrorsRule: ThreeErrorsRule.values[(map['threeErrorsRule'] ?? ThreeErrorsRule.endGame.index).toInt()],
      gameEndCondition: GameEndCondition.values[(map['gameEndCondition'] ?? GameEndCondition.stopOnFirstWin.index).toInt()],
      // defaultGameMode n'est pas chargé depuis les prefs
    );
  }
}