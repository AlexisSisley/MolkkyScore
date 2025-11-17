// Fichier : lib/features/home/screens/home_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:molkky_score/core/providers/game_provider.dart';
import 'package:molkky_score/features/game/screens/game_screen.dart';
import 'package:molkky_score/features/game/screens/player_selection_screen.dart';
import 'package:molkky_score/features/history/screens/history_screen.dart';
import 'package:molkky_score/features/rules/screens/rules_screen.dart';
import 'package:molkky_score/features/settings/screens/settings_screen.dart';
import 'package:molkky_score/features/users/screens/user_list_screen.dart';
import 'package:molkky_score/models/active_game_state.dart'; // Importé pour GameStatus
import 'package:package_info_plus/package_info_plus.dart';

// --- NOUVEL IMPORT ---
import 'package:molkky_score/features/rules/screens/placement_screen.dart'; 
// --- FIN NOUVEL IMPORT ---

// Provider pour vérifier si une partie est en cours
final isGameInProgressProvider = StateProvider<bool>((ref) {
  final gameState = ref.watch(activeGameProvider);
  return gameState != null && gameState.status == GameStatus.playing;
});

// Provider pour charger les infos du package (pour la version)
final packageInfoProvider = FutureProvider<PackageInfo>((ref) async {
  return await PackageInfo.fromPlatform();
});

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  void _navigateTo(BuildContext context, Widget screen) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => screen),
    );
  }

  // Widget pour le menu latéral (EndDrawer)
  Widget _buildEndDrawer(BuildContext context, WidgetRef ref, String version) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
            ),
            child: Text(
              'v. $version',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text('Paramètres'),
            onTap: () {
              Navigator.pop(context); 
              _navigateTo(context, const SettingsScreen());
            },
          ),
          ListTile(
            leading: const Icon(Icons.people),
            // --- MODIFIÉ ICI ---
            title: const Text('Liste des joueurs'),
            // --- FIN MODIFICATION ---
            onTap: () {
              Navigator.pop(context);
              _navigateTo(context, const UserListScreen());
            },
          ),
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text('Historique des parties'),
            onTap: () {
              Navigator.pop(context);
              _navigateTo(context, const HistoryScreen());
            },
          ),
          ListTile(
            leading: const Icon(Icons.rule_folder),
            title: const Text('Les règles du jeu'),
            onTap: () {
              Navigator.pop(context);
              _navigateTo(context, const RulesScreen());
            },
          ),
          // --- AJOUTÉ ICI ---
          ListTile(
            leading: const Icon(Icons.grid_on_outlined), // Icône pour le placement
            title: const Text('Placement des quilles'),
            onTap: () {
              Navigator.pop(context);
              _navigateTo(context, const PlacementScreen()); // Navigation
            },
          ),
          // --- FIN AJOUT ---
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isGameInProgress = ref.watch(isGameInProgressProvider);
    final packageInfoAsync = ref.watch(packageInfoProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      endDrawer: packageInfoAsync.when(
        data: (info) => _buildEndDrawer(context, ref, info.version),
        loading: () => const Drawer(
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (err, stack) => const Drawer(
          child: Center(child: Text('Erreur version')),
        ),
      ),
      body: Stack(
        children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    // --- CORRECTION APPLIQUÉE ICI ---
                    'Mölkky Score',
                    // --- FIN CORRECTION ---
                    textAlign: TextAlign.center,
                    style: GoogleFonts.robotoCondensed(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Image.asset(
                    'assets/images/molkky_pins.png',
                    height: 230,
                    // --- MODIFIÉ ICI : Opacité réduite de 0.8 à 0.5 ---
                    color: Colors.orange.withOpacity(0.5),
                    colorBlendMode: BlendMode.srcATop,
                    // --- FIN MODIFICATION ---
                  ),
                  const SizedBox(height: 70),
                  ElevatedButton(
                    onPressed: () {
                      if (isGameInProgress) {
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Partie en cours'),
                            content: const Text(
                                'Une partie est déjà en cours. Voulez-vous la terminer pour en commencer une nouvelle ?'),
                            actions: [
                              TextButton(
                                child: const Text('Annuler'),
                                onPressed: () => Navigator.of(ctx).pop(),
                              ),
                              TextButton(
                                child: const Text('Terminer et Nv. Partie'),
                                onPressed: () {
                                  ref.read(activeGameProvider.notifier).endGame();
                                  Navigator.of(ctx).pop();
                                  _navigateTo(
                                      context, const PlayerSelectionScreen());
                                },
                              ),
                            ],
                          ),
                        );
                      } else {
                        _navigateTo(context, const PlayerSelectionScreen());
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 0), 
                      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 36),
                      textStyle: GoogleFonts.roboto(
                        fontSize: 20, 
                        fontWeight: FontWeight.bold
                      ),
                    ),
                    child: const Text('Nouvelle partie'),
                  ),
                  const SizedBox(height: 20),
                  if (isGameInProgress)
                    ElevatedButton(
                      onPressed: () {
                        _navigateTo(context, const GameScreen());
                      },
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 0), 
                        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 36),
                        textStyle: GoogleFonts.roboto(
                          fontSize: 20, 
                          fontWeight: FontWeight.bold
                        ),
                      ),
                      child: const Text('Reprendre la partie'),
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