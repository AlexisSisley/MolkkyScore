// Fichier : lib/features/users/screens/player_stats_screen.dart

import 'dart:io';
import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:molkky_score/core/providers/player_provider.dart';
import 'package:molkky_score/core/providers/stats_provider.dart';
import 'package:molkky_score/features/users/widgets/edit_player_dialog.dart';
import 'package:molkky_score/models/player.dart';
import 'package:molkky_score/models/player_stats.dart';
import 'package:molkky_score/models/badge.dart'; 
import 'package:molkky_score/core/providers/badges_provider.dart';

import 'package:molkky_score/features/users/screens/player_graph_screen.dart';


typedef AllPlayerStats = (
  PlayerStats globalStats,
  PlayerStats recentStats,
  PersonalRecords records,
  Set<BadgeType> badges
);

final _allStatsProvider = FutureProvider.family<AllPlayerStats, String>((ref, playerId) async {
  
  final globalStatsFuture = ref.watch(playerStatsProvider.future);
  final recentStatsFuture = ref.watch(recentPlayerStatsProvider.future);
  final recordsFuture = ref.watch(playerRecordsProvider.future);
  final badgesFuture = ref.watch(badgesProvider.future);

  final globalStatsMap = await globalStatsFuture;
  final recentStatsMap = await recentStatsFuture;
  final recordsMap = await recordsFuture;
  final badgesMap = await badgesFuture;

  final globalStats = globalStatsMap[playerId] ?? PlayerStats.zero(playerId);
  final recentStats = recentStatsMap[playerId] ?? PlayerStats.zero(playerId);
  final records = recordsMap[playerId] ?? PersonalRecords.zero();
  final playerBadges = badgesMap[playerId] ?? <BadgeType>{};

  return (globalStats, recentStats, records, playerBadges);
});


class PlayerStatsScreen extends ConsumerWidget {
  final Player player;
  const PlayerStatsScreen({super.key, required this.player});

  void _showEditPlayerDialog(BuildContext context, Player player) {
    showDialog(
      context: context,
      routeSettings: const RouteSettings(name: "EditPlayerDialog"),
      builder: (ctx) => EditPlayerDialog(player: player),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allPlayers = ref.watch(playerProvider);
    
    final livePlayer = allPlayers.firstWhere(
      (p) => p.id == player.id,
      orElse: () {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
        });
        return player;
      },
    );
    
    final allStatsAsync = ref.watch(_allStatsProvider(livePlayer.id));
    
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(livePlayer.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _showEditPlayerDialog(context, livePlayer),
            tooltip: 'Modifier ce joueur',
          ),
        ],
      ),
      body: allStatsAsync.when(
        data: (data) {
          final (globalStats, recentStats, records, playerBadges) = data;

          final List<Badge> allPossibleBadges = Badge.allBadges.values.toList()
            ..sort((a, b) => a.name.compareTo(b.name));
            
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 60,
                  backgroundImage: livePlayer.imagePath != null
                      ? FileImage(File(livePlayer.imagePath!))
                      : null,
                  child: livePlayer.imagePath == null
                      ? Text(
                          livePlayer.initial,
                          style: theme.textTheme.displaySmall?.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                        )
                      : null,
                ),
                
                if (allPossibleBadges.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  _buildSectionTitle(theme, 'Succès'),
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 8.0,
                    alignment: WrapAlignment.center,
                    children: allPossibleBadges.map((badge) {
                      final bool isEarned = playerBadges.contains(badge.type);
                      
                      final Color iconColor = isEarned ? theme.primaryColor : Colors.grey.shade600;
                      final Color labelColor = isEarned ? (theme.textTheme.bodyMedium?.color ?? Colors.white) : Colors.grey.shade600;
                      final Color chipColor = isEarned ? theme.colorScheme.surface : theme.scaffoldBackgroundColor;
                      final BorderSide border = isEarned 
                          ? BorderSide.none 
                          : BorderSide(color: theme.dividerColor, width: 0.5);

                      return Tooltip(
                        message: badge.description,
                        child: Chip(
                          avatar: Icon(badge.icon, size: 18, color: iconColor),
                          label: Text(badge.name, style: TextStyle(color: labelColor)),
                          backgroundColor: chipColor,
                          shape: StadiumBorder(side: border),
                        ),
                      );
                    }).toList(),
                  ),
                ],

                if (recentStats.totalGamesPlayed > 0) ...[
                  const SizedBox(height: 12),
                  _buildSectionTitle(theme, 'Forme Récente (5 dernières)'),
                  _StatRow(
                    label: 'Précision',
                    value: '${(recentStats.accuracy * 100).toStringAsFixed(1)} %',
                  ),
                  _StatRow(
                    label: 'Victoires',
                    value: recentStats.totalWins.toString(),
                  ),
                  _StatRow(
                    label: 'Éliminations',
                    value: recentStats.totalEliminations.toString(),
                  ),
                ],

                if (globalStats.totalGamesPlayed > 1) ...[ 
                  const SizedBox(height: 12),
                  _buildSectionTitle(theme, 'Progression'),
                  Center(
                    child: TextButton.icon(
                      icon: const Icon(Icons.show_chart),
                      // --- CORRECTION : Suppression du style en dur ---
                      label: const Text('Afficher le graphique de progression'),
                      // --- FIN CORRECTION ---
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (ctx) => PlayerGraphScreen(
                              playerId: livePlayer.id,
                              playerName: livePlayer.name,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],

                if (records.gamesPlayed > 0) ...[
                  const SizedBox(height: 12),
                  _buildSectionTitle(theme, 'Records Personnels'),
                  if (records.bestWinInThrows > 0)
                    _StatRow(
                      label: 'Victoire la plus rapide',
                      value: '${records.bestWinInThrows} lancers',
                    ),
                  _StatRow(
                    label: 'Meilleure précision (partie)',
                    value: '${(records.bestAccuracyInGame * 100).toStringAsFixed(1)} %',
                  ),
                ],
                
                const SizedBox(height: 12),
                _buildSectionTitle(theme, 'Statistiques Globales'),
                _StatRow(
                  label: 'Parties jouées',
                  value: globalStats.totalGamesPlayed.toString(),
                ),
                _StatRow(
                  label: 'Victoires',
                  value: globalStats.totalWins.toString(),
                ),
                _StatRow(
                  label: 'Podiums (Top 3)',
                  value: globalStats.totalPodiums.toString(),
                ),
                _StatRow(
                  label: 'Éliminations (3 fautes)',
                  value: globalStats.totalEliminations.toString(),
                ),
                _StatRow(
                  label: 'Nombre total de lancers',
                  value: globalStats.totalThrows.toString(),
                ),
                _StatRow(
                  label: 'Précision',
                  value: '${(globalStats.accuracy * 100).toStringAsFixed(1)} %',
                ),
                _StatRow(
                  label: 'Pts / Lancer (Moy.)',
                  value: globalStats.pointsPerThrow.toStringAsFixed(2),
                ),
                
                const SizedBox(height: 48),
              ],
            ),
          );
        },
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'Erreur lors du calcul des statistiques :\n$error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(ThemeData theme, String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 8.0, bottom: 8.0),
      child: Column(
        children: [
          const Divider(),
          Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.primaryColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;
  const _StatRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible( 
            child: Text(
              label,
              style: theme.textTheme.bodyLarge,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.primaryColor,
            ),
          ),
        ],
      ),
    );
  }
}