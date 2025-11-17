// Fichier : lib/features/game/screens/player_selection_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:molkky_score/core/providers/player_provider.dart';
import 'package:molkky_score/core/providers/game_provider.dart';
import 'package:molkky_score/core/providers/settings_provider.dart';
import 'package:molkky_score/features/game/screens/game_screen.dart';
import 'package:molkky_score/features/game/widgets/player_selection_item.dart';
import 'package:molkky_score/features/users/widgets/add_player_dialog.dart';
import 'package:molkky_score/models/game_player_state.dart'; 
import 'package:molkky_score/models/player.dart'; 
import 'package:molkky_score/models/settings.dart'; 
import 'package:uuid/uuid.dart'; 

// --- NOUVEAUX PROVIDERS & CLASSES POUR LA GESTION D'ÉQUIPE ---

final _uuid = Uuid();

// Classe d'état pour une équipe en cours de sélection
@immutable
class TeamSelection {
  final String id;
  final String name;
  final Set<String> playerIds;

  const TeamSelection({
    required this.id,
    required this.name,
    this.playerIds = const {},
  });

  TeamSelection copyWith({String? name, Set<String>? playerIds}) {
    return TeamSelection(
      id: id,
      name: name ?? this.name,
      playerIds: playerIds ?? this.playerIds,
    );
  }
}

// Provider pour le mode de jeu (Solo ou Équipe)
final gameModeProvider = StateProvider<GameMode>((ref) {
  return ref.watch(settingsProvider).defaultGameMode;
});


// --- LOGIQUE DE PROVIDER CORRIGÉE (BUG 1) ---

// Provider pour la liste des équipes
final teamsProvider = StateNotifierProvider<TeamsNotifier, List<TeamSelection>>((ref) {
  // Passe 'ref' au Notifier pour qu'il puisse parler à d'autres providers
  return TeamsNotifier(ref); 
});

class TeamsNotifier extends StateNotifier<List<TeamSelection>> {
  final Ref _ref; // Ajout de ref

  TeamsNotifier(this._ref) : super([ // Accepte ref
    // Initialise avec 2 équipes par défaut
    TeamSelection(id: _uuid.v4(), name: 'Équipe 1'),
    TeamSelection(id: _uuid.v4(), name: 'Équipe 2'),
  ]);

  void addTeam() {
    state = [
      ...state,
      TeamSelection(id: _uuid.v4(), name: 'Équipe ${state.length + 1}'),
    ];
  }

  void removeTeam(String teamId) {
    // Garde l'état avant suppression
    final oldState = state;
    state = state.where((team) => team.id != teamId).toList();

    // Vérifie si l'équipe supprimée était celle sélectionnée
    final selectedId = _ref.read(selectedTeamIdProvider);
    if (selectedId == teamId) {
      // Si oui, sélectionne la nouvelle première équipe (ou null)
      _ref.read(selectedTeamIdProvider.notifier).state = state.firstOrNull?.id;
    }
  }
  
  // ... (renameTeam, addPlayerToTeam, removePlayerFromTeam inchangés) ...
  void renameTeam(String teamId, String newName) {
    state = [
      for (final team in state)
        if (team.id == teamId) team.copyWith(name: newName) else team,
    ];
  }

  void addPlayerToTeam(String playerId, String teamId) {
    final newState = _removePlayer(playerId);
    state = [
      for (final team in newState)
        if (team.id == teamId)
          team.copyWith(playerIds: {...team.playerIds, playerId})
        else
          team,
    ];
  }
  
  void removePlayerFromTeam(String playerId, String teamId) {
    state = [
      for (final team in state)
        if (team.id == teamId)
          team.copyWith(playerIds: Set.from(team.playerIds)..remove(playerId))
        else
          team,
    ];
  }
  
  List<TeamSelection> _removePlayer(String playerId) {
    return [
      for (final team in state)
        team.copyWith(playerIds: Set.from(team.playerIds)..remove(playerId))
    ];
  }

  void reset() {
    state = [
      TeamSelection(id: _uuid.v4(), name: 'Équipe 1'),
      TeamSelection(id: _uuid.v4(), name: 'Équipe 2'),
    ];
  }
}

// Provider pour savoir quelle équipe est sélectionnée pour l'assignation
final selectedTeamIdProvider = StateProvider<String?>((ref) {
  // Utilise ref.read() pour n'exécuter qu'UNE SEULE FOIS
  // Cela empêche la réinitialisation quand 'teamsProvider' change.
  return ref.read(teamsProvider).firstOrNull?.id;
});
// --- FIN CORRECTION BUG 1 ---


// Provider qui donne l'équipe d'un joueur (pour l'UI)
final playerTeamProvider = Provider.family<TeamSelection?, String>((ref, playerId) {
  final teams = ref.watch(teamsProvider);
  for (final team in teams) {
    if (team.playerIds.contains(playerId)) {
      return team;
    }
  }
  return null;
});

// --- FIN DES NOUVEAUX PROVIDERS ---


class PlayerSelectionScreen extends ConsumerWidget {
  const PlayerSelectionScreen({super.key});

  void _showAddPlayerDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => const AddPlayerDialog(),
    );
  }

  void _startGame(BuildContext context, WidgetRef ref) {
    final settings = ref.read(settingsProvider);
    final gameMode = ref.read(gameModeProvider);

    List<GamePlayerState> gamePlayers = [];
    
    if (gameMode == GameMode.solo) {
      // --- Logique SOLO (modifiée pour clean) ---
      final selectedIds = ref.read(selectedPlayersProvider);
      final allPlayers = ref.read(playerProvider);
      
      final selectedPlayers = allPlayers
          .where((player) => selectedIds.contains(player.id))
          .toList();
      
      if (selectedPlayers.isEmpty) return;

      selectedPlayers.shuffle();
      
      gamePlayers = selectedPlayers.asMap().entries.map((entry) {
        return GamePlayerState(
          player: entry.value,
          playOrder: entry.key,
          // teamId et teamName sont gérés par le constructeur par défaut
        );
      }).toList();
      
      // Nettoyage
      ref.read(selectedPlayersProvider.notifier).state = {};

    } else {
      // --- Logique ÉQUIPE ---
      final teams = ref.read(teamsProvider);
      final allPlayersMap = { for (var p in ref.read(playerProvider)) p.id : p };
      
      // 1. Filtrer les équipes vides
      final List<TeamSelection> validTeams = teams
          .where((team) => team.playerIds.isNotEmpty)
          .toList();

      if (validTeams.length < 2) {
        // Il faut au moins 2 équipes
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Il faut au moins 2 équipes avec des joueurs.')),
        );
        return;
      }
      
      // 2. Construire la liste de joueurs ordonnée (A1, B1, A2, B2...)
      List<GamePlayerState> orderedPlayers = [];
      int maxPlayersPerTeam = validTeams.map((t) => t.playerIds.length).reduce((a, b) => a > b ? a : b);
      
      for (int i = 0; i < maxPlayersPerTeam; i++) {
        for (final team in validTeams) {
          if (i < team.playerIds.length) {
            final playerId = team.playerIds.elementAt(i);
            final player = allPlayersMap[playerId];
            if (player != null) {
              orderedPlayers.add(
                GamePlayerState(
                  player: player,
                  playOrder: orderedPlayers.length, // Ordre final
                  teamId: team.id,
                  teamName: team.name,
                )
              );
            }
          }
        }
      }
      gamePlayers = orderedPlayers;
      
      // Nettoyage
      ref.read(teamsProvider.notifier).reset();
      // On réinitialise selectedTeamIdProvider à la première équipe
      final firstTeamId = ref.read(teamsProvider).firstOrNull?.id;
      ref.read(selectedTeamIdProvider.notifier).state = firstTeamId;
    }

    // --- Démarrage commun ---
    ref.read(activeGameProvider.notifier).startNewGame(
      gamePlayers, // La liste de GamePlayerState
      settings,
      gameMode, // Le mode de jeu
    );

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (ctx) => const GameScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allPlayers = ref.watch(playerProvider);
    final gameMode = ref.watch(gameModeProvider);
    
    // Fournisseurs pour le mode SOLO
    final selectedPlayerIdsSolo = ref.watch(selectedPlayersProvider);
    
    // Fournisseurs pour le mode ÉQUIPE
    final teams = ref.watch(teamsProvider);
    final selectedTeamId = ref.watch(selectedTeamIdProvider);

    final bool hasSelection = (gameMode == GameMode.solo && selectedPlayerIdsSolo.isNotEmpty) ||
                              (gameMode == GameMode.team && teams.any((t) => t.playerIds.isNotEmpty));

    final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final Color iconColor = isDarkMode ? Colors.black : Colors.white;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Choix des joueurs'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: Center(
              child: Material(
                color: Theme.of(context).primaryColor,
                borderRadius: BorderRadius.circular(16.0),
                elevation: 4.0,
                child: InkWell(
                  onTap: () => _showAddPlayerDialog(context),
                  borderRadius: BorderRadius.circular(16.0),
                  child: Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    child: Icon(Icons.add, color: iconColor),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // --- SÉLECTEUR DE MODE ---
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
            child: SegmentedButton<GameMode>(
              segments: const [
                ButtonSegment(value: GameMode.solo, label: Text('Solo'), icon: Icon(Icons.person)),
                ButtonSegment(value: GameMode.team, label: Text('Équipes'), icon: Icon(Icons.group)),
              ],
              selected: {gameMode},
              onSelectionChanged: (Set<GameMode> newSelection) {
                ref.read(gameModeProvider.notifier).state = newSelection.first;
              },
              style: SegmentedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16)
              ),
            ),
          ),
          
          // --- AFFICHAGE CONDITIONNEL (SOLO ou ÉQUIPE) ---
          if (gameMode == GameMode.team)
            _buildTeamSelectionUI(context, ref, teams, selectedTeamId),
            
          if (allPlayers.isEmpty)
            const Expanded(
              child: Center(
                child: Text(
                  "Veuillez d'abord ajouter des joueurs\navec le bouton +.", // Apostrophe corrigée
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            Expanded(
              child: _buildPlayerGrid(context, ref, allPlayers, gameMode),
            ),
          
          // --- Bouton GO (dans le body) ---
          Visibility(
            visible: hasSelection,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _startGame(context, ref),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                        ),
                        child: const Text(
                          'GO !',
                          style: TextStyle(fontSize: 20),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        ],
      ),
      
      bottomNavigationBar: null,
    );
  }

  // --- WIDGET POUR LA SÉLECTION D'ÉQUIPE (MODIFIÉ) ---
  Widget _buildTeamSelectionUI(
    BuildContext context, 
    WidgetRef ref, 
    List<TeamSelection> teams, 
    String? selectedTeamId
  ) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Column(
            children: [
              // Boucle sur les équipes pour créer les widgets
              ...teams.map((team) {
                final isSelected = team.id == selectedTeamId;
                
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: Material(
                    color: isSelected ? Theme.of(context).primaryColor.withOpacity(0.2) : Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(28), // Arrondi
                    elevation: 1,
                    clipBehavior: Clip.antiAlias, // Pour l'effet au clic
                    child: InkWell(
                      onTap: () {
                        ref.read(selectedTeamIdProvider.notifier).state = team.id;
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
                        child: Row(
                          children: [
                            // Avatar
                            CircleAvatar(
                              backgroundColor: isSelected ? Theme.of(context).primaryColor : Theme.of(context).colorScheme.background,
                              child: Text(
                                '${team.playerIds.length}',
                                style: TextStyle(
                                  color: isSelected 
                                    ? (Theme.of(context).brightness == Brightness.dark ? Colors.black : Colors.white) 
                                    : Theme.of(context).textTheme.bodySmall?.color,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Nom de l'équipe (prend l'espace)
                            Expanded(
                              child: Text(
                                team.name,
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                              ),
                            ),
                            
                            // --- CORRECTION APPLIQUÉE ICI ---
                            // Bouton Menu
                            PopupMenuButton(
                              // Taille de l'icône augmentée
                              icon: const Icon(Icons.more_vert, size: 26), 
                              itemBuilder: (ctx) => [
                                const PopupMenuItem(
                                  value: 'rename', 
                                  // Taille du texte augmentée
                                  child: Text('Renommer', style: TextStyle(fontSize: 16))
                                ),
                                if (teams.length > 2)
                                  const PopupMenuItem(
                                    value: 'delete', 
                                    // Taille du texte augmentée
                                    child: Text('Supprimer', style: TextStyle(fontSize: 16))
                                  ),
                              ],
                              onSelected: (value) {
                                if (value == 'rename') {
                                  _showRenameDialog(context, ref, team);
                                } else if (value == 'delete') {
                                  ref.read(teamsProvider.notifier).removeTeam(team.id);
                                }
                              },
                            ),
                            // --- FIN CORRECTION ---
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(), // Fin de la boucle
              
              const SizedBox(height: 8),

              // Bouton "Ajouter une équipe"
              Center(
                child: ActionChip(
                  avatar: const Icon(Icons.add),
                  label: const Text('Ajouter une équipe'),
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                  labelStyle: const TextStyle(fontSize: 16),
                  onPressed: () {
                    ref.read(teamsProvider.notifier).addTeam();
                  },
                ),
              ),
            ],
          ),
        ),
        const Divider(),
      ],
    );
  }
  // --- FIN MODIFICATION ---
  
  // --- AFFICHE LA DIALOGUE POUR RENOMMER ---
  void _showRenameDialog(BuildContext context, WidgetRef ref, TeamSelection team) {
    final controller = TextEditingController(text: team.name);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        // --- CORRECTION : Apostrophe (guillemets doubles) ---
        title: const Text("Renommer l'équipe"),
        content: TextField(
          controller: controller,
          autofocus: true,
          // --- CORRECTION : Apostrophe (guillemets doubles) ---
          decoration: const InputDecoration(labelText: "Nom de l'équipe"),
          textCapitalization: TextCapitalization.words,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                ref.read(teamsProvider.notifier).renameTeam(team.id, controller.text.trim());
                Navigator.of(ctx).pop();
              }
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }
  
  // --- WIDGET POUR LA GRILLE DES JOUEURS ---
  Widget _buildPlayerGrid(
    BuildContext context, 
    WidgetRef ref, 
    List<Player> allPlayers, 
    GameMode gameMode
  ) {
    return GridView.builder(
      padding: const EdgeInsets.all(12).copyWith(bottom: 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 0.8,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: allPlayers.length,
      itemBuilder: (context, index) {
        final player = allPlayers[index];
        bool isSelected = false;
        TeamSelection? team;

        if (gameMode == GameMode.solo) {
          // Mode Solo : utilise le provider de sélection simple
          isSelected = ref.watch(selectedPlayersProvider).contains(player.id);
        } else {
          // Mode Équipe : vérifie si le joueur est dans une équipe
          team = ref.watch(playerTeamProvider(player.id));
          isSelected = team != null;
        }

        return PlayerSelectionItem(
          player: player,
          isSelected: isSelected,
          teamName: team?.name,
          onTap: () {
            if (gameMode == GameMode.solo) {
              // --- Logique SOLO ---
              final notifier = ref.read(selectedPlayersProvider.notifier);
              if (isSelected) {
                notifier.state = Set.from(notifier.state)..remove(player.id);
              } else {
                notifier.state = Set.from(notifier.state)..add(player.id);
              }
            } else {
              // --- Logique ÉQUIPE ---
              final teamsNotifier = ref.read(teamsProvider.notifier);
              final selectedTeamId = ref.read(selectedTeamIdProvider);
              
              if (team != null) {
                // Le joueur est déjà dans une équipe -> on le retire
                teamsNotifier.removePlayerFromTeam(player.id, team.id);
              } else if (selectedTeamId != null) {
                // Le joueur est libre et une équipe est sélectionnée -> on l'ajoute
                teamsNotifier.addPlayerToTeam(player.id, selectedTeamId);
              } else {
                // Le joueur est libre mais aucune équipe n'est sélectionnée
                // --- CORRECTION : Apostrophe (guillemets doubles) ---
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Veuillez d'abord sélectionner une équipe.")),
                );
              }
            }
          },
        );
      },
    );
  }
}