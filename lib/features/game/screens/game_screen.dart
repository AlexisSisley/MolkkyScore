// Fichier : lib/features/game/screens/game_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:molkky_score/core/providers/game_provider.dart';
import 'package:molkky_score/core/providers/history_provider.dart';
import 'package:molkky_score/features/game/screens/podium_screen.dart';
import 'package:molkky_score/features/home/screens/home_screen.dart';
import 'package:molkky_score/models/active_game_state.dart';
import 'package:molkky_score/models/game_player_state.dart';
import 'package:molkky_score/features/rules/screens/rules_screen.dart';
import 'package:molkky_score/features/rules/screens/placement_screen.dart';
import 'package:molkky_score/features/settings/screens/settings_screen.dart';
import 'package:collection/collection.dart';
import 'package:molkky_score/models/settings.dart';

class GameScreen extends ConsumerWidget {
  const GameScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(activeGameProvider, (previous, next) async { 
      if (previous?.status == GameStatus.playing &&
          next?.status == GameStatus.finished) {
            
        final gameResult = await ref.read(historyProvider.notifier).saveGameResult(next!);
        
        if (gameResult != null && context.mounted) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (ctx) => PodiumScreen(gameResult: gameResult),
            ),
          );
        }
      }
    });

    final gameState = ref.watch(activeGameProvider);
    final gameNotifier = ref.read(activeGameProvider.notifier);

    if (gameState == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (ModalRoute.of(context)?.isCurrent ?? false) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (ctx) => const HomeScreen()),
          );
        }
      });
      return const Scaffold(
        body: Center(child: Text('Fin de la partie...')),
      );
    }

    return PopScope(
      canPop: false, 
      onPopInvokedWithResult: (bool didPop, dynamic result) {
        if (didPop) return;
        final currentState = ref.read(activeGameProvider);
        if (currentState != null && currentState.status == GameStatus.finished) {
          ref.read(activeGameProvider.notifier).endGame();
          ref.read(isGameInProgressProvider.notifier).state = false;
        } else {
          if(Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          } else {
             Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (ctx) => const HomeScreen()),
             );
          }
        }
      }, 
      child: Scaffold(
        appBar: AppBar(
          title: const Text(''), 
          automaticallyImplyLeading: false, 
          actions: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.menu), 
              onSelected: (String value) {
                switch (value) {
                  case 'rules':
                    Navigator.push(context, MaterialPageRoute(builder: (ctx) => const RulesScreen()));
                    break;
                  case 'placement':
                    Navigator.push(context, MaterialPageRoute(builder: (ctx) => const PlacementScreen()));
                    break;
                  case 'settings':
                    Navigator.push(context, MaterialPageRoute(builder: (ctx) => const SettingsScreen()));
                    break;
                }
              },
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                const PopupMenuItem<String>(
                  value: 'rules',
                  child: ListTile(leading: Icon(Icons.rule_folder), title: Text('Règles du jeu')),
                ),
                const PopupMenuItem<String>(
                  value: 'placement',
                  child: ListTile(leading: Icon(Icons.grid_on_outlined), title: Text('Placement des quilles')),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem<String>(
                  value: 'settings',
                  child: ListTile(leading: Icon(Icons.settings), title: Text('Paramètres')),
                ),
              ],
            )
          ],
        ),
        body: Column(
          children: [
            _buildScoreButtons(context, gameNotifier, gameState.canUndo, gameState.status),
            
            Expanded(
              child: _buildPlayerList(context, gameState), 
            ),
            
            _buildTurnLog(context, gameState.currentTurnLogs),
            _buildBottomBar(context, ref, gameNotifier, gameState),
          ],
        ),
      ),
    );
  }


  Widget _buildScoreButtons(BuildContext context, GameNotifier notifier, bool canUndo, GameStatus status) {
    final bool isPlaying = (status == GameStatus.playing);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        children: [
          FractionallySizedBox(
            widthFactor: 0.85, 
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(6, (index) {
                final score = index + 1;
                return _ScoreButton(
                  label: '$score',
                  onPressed: () => notifier.registerScore(score),
                  isEnabled: isPlaying, 
                );
              }),
            ),
          ),
          const SizedBox(height: 16), 
          FractionallySizedBox(
            widthFactor: 0.85, 
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(6, (index) {
                final score = index + 7;
                return _ScoreButton(
                  label: '$score',
                  onPressed: () => notifier.registerScore(score),
                  isEnabled: isPlaying, 
                );
              }),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _ScoreButton(
                label: 'X',
                onPressed: () => notifier.registerMiss(),
                isEnabled: isPlaying, 
              ),
              const SizedBox(width: 24),
              _ScoreButton(
                icon: Icons.arrow_back,
                onPressed: () => notifier.undo(),
                isEnabled: canUndo && isPlaying, 
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerList(BuildContext context, ActiveGameState gameState) {
    final currentPlayerId = gameState.currentPlayer.player.id;

    if (gameState.gameMode == GameMode.solo) {
      final sortedPlayers = gameState.sortedPlayersForDisplay;
      return ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        itemCount: sortedPlayers.length,
        itemBuilder: (context, index) {
          final playerState = sortedPlayers[index];
          final isCurrent = (playerState.player.id == currentPlayerId) &&
                             (playerState.status == PlayerStatus.playing);

          return _PlayerListItem(
            playerState: playerState,
            isCurrent: isCurrent,
            rank: index + 1,
            displayScore: playerState.score.toString(), 
          );
        },
      );
    }

    // --- MODE ÉQUIPE ---
    final teams = groupBy(gameState.players, (p) => p.teamId);

    final sortedTeams = teams.entries.toList();
    sortedTeams.sort((a, b) {
      final scoreA = gameState.teamScores[a.key] ?? 0;
      final scoreB = gameState.teamScores[b.key] ?? 0;
      // TODO: Gérer la victoire/élimination
      return scoreB.compareTo(scoreA);
    });

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      itemCount: sortedTeams.length,
      itemBuilder: (context, index) {
        final teamEntry = sortedTeams[index];
        final teamId = teamEntry.key;
        final teamPlayers = teamEntry.value;
        final teamScore = gameState.teamScores[teamId] ?? 0;
        
        final isCurrentTeam = teamPlayers.any((p) => p.player.id == currentPlayerId);

        return _TeamListItem(
          teamPlayers: teamPlayers,
          teamScore: teamScore,
          isCurrent: isCurrentTeam,
          rank: index + 1,
          currentPlayerId: currentPlayerId,
        );
      },
    );
  }
  
  Widget _buildTurnLog(BuildContext context, List<String> logs) {
    if (logs.isEmpty) return const SizedBox(height: 24);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        logs.last,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontStyle: FontStyle.italic,
          color: Theme.of(context).textTheme.bodySmall?.color,
        ),
      ),
    );
  }


  Widget _buildBottomBar(
    BuildContext context,
    WidgetRef ref,
    GameNotifier notifier,
    ActiveGameState gameState,
  ) {
    if (gameState.status == GameStatus.finished) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: SafeArea(
          top: false,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Expanded( 
                child: ElevatedButton(
                  onPressed: () {
                    notifier.endGame(); 
                    ref.read(isGameInProgressProvider.notifier).state = false;
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (ctx) => const HomeScreen()),
                      (route) => false, 
                    );
                  },
                  child: const Text('Fermer le podium'),
                ),
              ),
            ],
          ),
        ),
      );
    }
    
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Expanded(
              flex: 3, 
              child: ElevatedButton(
                // --- CORRECTION COULEUR BOUTON ---
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.surfaceVariant,
                  foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                // --- FIN CORRECTION ---
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Finir la partie ?'),
                      content: const Text(
                        "Voulez-vous vraiment mettre fin à cette partie ? Elle ne sera pas sauvegardée dans l'historique."
                      ),
                      actions: [
                        TextButton(
                          child: const Text('Annuler'),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: Theme.of(context).colorScheme.error,
                          ),
                          child: const Text('Finir la partie'),
                          onPressed: () {
                            Navigator.of(ctx).pop(); 
                            notifier.endGame(); 
                            ref.read(isGameInProgressProvider.notifier).state = false;
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(builder: (ctx) => const HomeScreen()),
                            );
                          },
                        ),
                      ],
                    ),
                  );
                },
                child: const Text('Finir la partie'),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 4, 
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.black,
                ),
                onPressed: () {
                  ref.read(activeGameProvider.notifier).suspendGame();
                  ref.read(isGameInProgressProvider.notifier).state = true;
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (ctx) => const HomeScreen()),
                  );
                },
                child: const Text('Suspendre la partie'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerListItem extends StatelessWidget {
  const _PlayerListItem({
    required this.playerState,
    required this.isCurrent,
    required this.rank,
    required this.displayScore, 
  });

  final GamePlayerState playerState;
  final bool isCurrent;
  final int rank;
  final String displayScore; 

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Color highlightColor = Colors.transparent;
    Color borderColor = Colors.transparent;
    Color textColor = theme.textTheme.bodyLarge?.color ?? Colors.white;
    TextDecoration textDecoration = TextDecoration.none;
    
    String missStr = '';

    if (playerState.status == PlayerStatus.eliminated) {
      missStr = 'XXX';
    } else if (playerState.errors > 0) {
      missStr = 'X' * playerState.errors;
    }

    if (playerState.status == PlayerStatus.won) {
      highlightColor = const Color(0xFF00E676);
      textColor = Colors.black;
      borderColor = const Color(0xFF00E676);
    } else if (playerState.status == PlayerStatus.eliminated) {
      highlightColor = Colors.transparent;
      textColor = Colors.grey[600]!;
      textDecoration = TextDecoration.lineThrough;
      borderColor = Colors.red[700]!;
    } else if (isCurrent) {
      highlightColor = Colors.blue.withAlpha(51); // 0.2 * 255
      borderColor = Colors.blue[700]!;
    }
    
    final textStyle = TextStyle(
      color: textColor,
      decoration: textDecoration,
      fontSize: 16,
      fontWeight: FontWeight.bold,
    );

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: highlightColor,
        border: Border.all(color: borderColor, width: 2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          _Box(
            flex: 2,
            isWinner: playerState.status == PlayerStatus.won,
            child: Text(
              playerState.status == PlayerStatus.won
                  ? '🏆 ${playerState.rank}'
                  : '$rank',
              style: textStyle.copyWith(fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(width: 6),
          _Box(
            flex: 6,
            isWinner: playerState.status == PlayerStatus.won,
            alignment: Alignment.centerLeft,
            child: Text(
              playerState.player.name,
              style: textStyle,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 6),
          _Box(
            flex: 3,
            isWinner: playerState.status == PlayerStatus.won,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    (playerState.status == PlayerStatus.eliminated) ? '' : displayScore,
                    style: textStyle.copyWith(fontSize: 20),
                  ),
                  Text(
                    missStr,
                    style: textStyle.copyWith(
                      fontSize: 16,
                      color: textColor, 
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TeamListItem extends StatelessWidget {
  const _TeamListItem({
    required this.teamPlayers,
    required this.teamScore,
    required this.isCurrent,
    required this.rank,
    required this.currentPlayerId,
  });

  final List<GamePlayerState> teamPlayers;
  final int teamScore;
  final bool isCurrent;
  final int rank;
  final String currentPlayerId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final teamName = teamPlayers.first.teamName;
    final teamStatus = teamPlayers.first.status;
    final teamRank = teamPlayers.first.rank;

    Color highlightColor = Colors.transparent;
    Color borderColor = Colors.transparent;
    Color textColor = theme.textTheme.bodyLarge?.color ?? Colors.white;

    if (teamStatus == PlayerStatus.won) {
      highlightColor = const Color(0xFF00E676);
      textColor = Colors.black;
      borderColor = const Color(0xFF00E676);
    } else if (teamStatus == PlayerStatus.eliminated) {
      // TODO: Gérer l'élimination d'équipe
      highlightColor = Colors.transparent;
      textColor = Colors.grey[600]!;
      borderColor = Colors.red[700]!;
    } else if (isCurrent) {
      highlightColor = Colors.blue.withAlpha(51); // 0.2 * 255
      borderColor = Colors.blue[700]!;
    }
    
    final textStyle = TextStyle(
      color: textColor,
      fontSize: 16,
      fontWeight: FontWeight.bold,
    );

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: highlightColor,
        border: Border.all(color: borderColor, width: 2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          // Ligne 1: Nom de l'équipe et Score
          Row(
            children: [
              _Box(
                flex: 2,
                isWinner: teamStatus == PlayerStatus.won,
                child: Text(
                  teamStatus == PlayerStatus.won ? '🏆 $teamRank' : '$rank',
                  style: textStyle.copyWith(fontSize: 14),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(width: 6),
              _Box(
                flex: 6,
                isWinner: teamStatus == PlayerStatus.won,
                alignment: Alignment.centerLeft,
                child: Text(
                  teamName,
                  style: textStyle,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              _Box(
                flex: 3,
                isWinner: teamStatus == PlayerStatus.won,
                child: Text(
                  '$teamScore',
                  style: textStyle.copyWith(fontSize: 20),
                ),
              ),
            ],
          ),
          
          // Ligne 2: Membres de l'équipe
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Wrap(
              spacing: 8.0,
              runSpacing: 4.0,
              children: teamPlayers.map((player) {
                final isCurrentPlayer = player.player.id == currentPlayerId;
                final playerErrors = (player.status == PlayerStatus.eliminated) 
                  ? '(E)' 
                  : (player.errors > 0 ? ' (${'X' * player.errors})' : '');
                
                // --- CORRECTION STYLE JOUEUR ACTIF ---
                TextStyle playerStyle;
                if (isCurrentPlayer) {
                  playerStyle = TextStyle(
                    fontSize: 12,
                    color: theme.primaryColor, // Couleur principale
                    fontWeight: FontWeight.bold,
                  );
                } else {
                  playerStyle = TextStyle(
                    fontSize: 12,
                    color: textColor.withAlpha(179), // Opacité 0.7
                    fontWeight: FontWeight.normal,
                    decoration: player.status == PlayerStatus.eliminated 
                        ? TextDecoration.lineThrough 
                        : TextDecoration.none,
                  );
                }

                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isCurrentPlayer)
                      Icon(Icons.arrow_right, size: 14, color: theme.primaryColor),
                    Text(
                      '${player.player.name}$playerErrors',
                      style: playerStyle, 
                    ),
                    // Ajoute un espace pour le prochain joueur
                    const SizedBox(width: 8), 
                  ],
                );
                // --- FIN CORRECTION STYLE ---
              }).toList(),
            ),
          )
        ],
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({
    required this.flex,
    required this.child,
    this.alignment = Alignment.center,
    this.isWinner = false,
  });
  final int flex;
  final Widget child;
  final Alignment alignment;
  final bool isWinner;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Container(
        height: 60,
        alignment: alignment,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: isWinner ? Colors.transparent : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(6),
        ),
        child: child,
      ),
    );
  }
}

class _ScoreButton extends StatelessWidget {
  const _ScoreButton({
    required this.onPressed,
    this.label,
    this.icon,
    this.isEnabled = true,
  }) : assert(label != null || icon != null, 'Doit avoir un label ou une icône');
  final String? label;
  final IconData? icon;
  final VoidCallback onPressed;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    final style = ElevatedButton.styleFrom(
      // --- CORRECTION APPLIQUÉE ICI ---
      shape: const CircleBorder(), // Remplacé RoundedRectangleBorder
      // --- FIN CORRECTION ---
      padding: EdgeInsets.zero, 
      backgroundColor: Theme.of(context).primaryColor,
      foregroundColor: Colors.black,
      minimumSize: const Size(56, 56), 
    );

    return ElevatedButton(
      style: style,
      onPressed: isEnabled ? onPressed : null,
      child: icon != null
          ? Icon(
              icon,
              color: Colors.black,
              size: 28, 
            )
          : Text(
              label!,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
    );
  }
}