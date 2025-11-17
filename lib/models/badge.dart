// Fichier : lib/models/badge.dart

// --- CORRECTION APPLIQUÉE ICI ---
import 'package:flutter/material.dart' hide Badge;
// --- FIN CORRECTION ---

// Énumération de tous les badges possibles
enum BadgeType {
  // Niveaux de Parties
  TenGames,
  FiftyGames,
  HundredGames,
  
  // Niveaux de Victoires
  FirstWin,
  TenWins,
  FiftyWins,
  HundredWins,

  // Séries
  ThreeWinsInARow,
  NotEliminated10Games,

  // Performance
  NoMissesGame,
  WinUnder10Throws,
}

// Classe représentant un badge
class Badge {
  final BadgeType type;
  final String name;
  final String description;
  final IconData icon;

  const Badge({
    required this.type,
    required this.name,
    required this.description,
    required this.icon,
  });

  // Map statique pour récupérer les infos d'un badge par son type
  static const Map<BadgeType, Badge> allBadges = {
    // --- PARTIES ---
    BadgeType.TenGames: Badge(
      type: BadgeType.TenGames,
      name: 'Débutant',
      description: 'Avoir joué 10 parties',
      icon: Icons.sports_esports_outlined,
    ),
    BadgeType.FiftyGames: Badge(
      type: BadgeType.FiftyGames,
      name: 'Habitué',
      description: 'Avoir joué 50 parties',
      icon: Icons.sports_esports,
    ),
    BadgeType.HundredGames: Badge(
      type: BadgeType.HundredGames,
      name: 'Vétéran',
      description: 'Avoir joué 100 parties',
      icon: Icons.star_outline,
    ),
    
    // --- VICTOIRES ---
    BadgeType.FirstWin: Badge(
      type: BadgeType.FirstWin,
      name: 'Première Victoire',
      description: 'Gagner votre première partie',
      icon: Icons.emoji_events_outlined,
    ),
    BadgeType.TenWins: Badge(
      type: BadgeType.TenWins,
      name: 'Gagnant',
      description: 'Gagner 10 parties',
      icon: Icons.emoji_events,
    ),
    BadgeType.FiftyWins: Badge(
      type: BadgeType.FiftyWins,
      name: 'Champion',
      description: 'Gagner 50 parties',
      icon: Icons.military_tech_outlined,
    ),
    BadgeType.HundredWins: Badge(
      type: BadgeType.HundredWins,
      name: 'Légende',
      description: 'Gagner 100 parties',
      icon: Icons.military_tech,
    ),
    
    // --- SÉRIES ---
    BadgeType.ThreeWinsInARow: Badge(
      type: BadgeType.ThreeWinsInARow,
      name: 'Intouchable',
      description: 'Gagner 3 parties d\'affilée',
      icon: Icons.local_fire_department,
    ),
    BadgeType.NotEliminated10Games: Badge(
      type: BadgeType.NotEliminated10Games,
      name: 'L\'increvable',
      description: 'Terminer 10 parties d\'affilée sans être éliminé',
      icon: Icons.shield_outlined,
    ),
    
    // --- PERFORMANCE ---
    BadgeType.NoMissesGame: Badge(
      type: BadgeType.NoMissesGame,
      name: 'Précision Suisse',
      description: 'Terminer une partie sans aucune faute (min. 5 lancers)',
      icon: Icons.gps_fixed,
    ),
    BadgeType.WinUnder10Throws: Badge(
      type: BadgeType.WinUnder10Throws,
      name: 'Efficace',
      description: 'Gagner une partie en moins de 10 lancers',
      icon: Icons.rocket_launch_outlined,
    ),
  };
}