// Fichier : lib/features/users/screens/user_list_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:molkky_score/core/providers/player_provider.dart';
import 'package:molkky_score/features/users/widgets/add_player_dialog.dart';
// import 'package:molkky_score/features/users/widgets/edit_player_dialog.dart'; // <-- SUPPRIMÉ

// --- MODIFIÉ ICI (:// -> :) ---
import 'package:molkky_score/models/player.dart';
import 'package:molkky_score/features/users/screens/player_stats_screen.dart'; 
// --- FIN MODIFICATION ---

class UserListScreen extends ConsumerWidget {
  const UserListScreen({super.key});

  void _showAddPlayerDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => const AddPlayerDialog(),
    );
  }

  // ... (le reste des méthodes est inchangé)

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final players = ref.watch(playerProvider);
    final boxAsync = ref.watch(playerBoxProvider);

    // --- (code inchangé) ---
    final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final Color iconColor = isDarkMode ? Colors.black : Colors.white;
    // --- (code inchangé) ---

    return Scaffold(
      appBar: AppBar(
        title: const Text('Liste des joueurs'),
        // --- (code inchangé) ---
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12.0), // Marge à droite
            child: Center( // Centre verticalement dans l'AppBar
              child: Material(
                color: Theme.of(context).primaryColor, // Couleur orange
                borderRadius: BorderRadius.circular(16.0), // "un peu carré"
                elevation: 4.0, // Ombre
                child: InkWell(
                  onTap: () => _showAddPlayerDialog(context),
                  borderRadius: BorderRadius.circular(16.0),
                  child: Container(
                    width: 48, // Taille du bouton
                    height: 48,
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.add,
                      color: iconColor, // Couleur de l'icône adaptée au thème
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
        // --- (code inchangé) ---
      ),
      body: boxAsync.when(
        data: (_) => players.isEmpty
            ? Center(
                child: Text(
                  'Aucun joueur.\nAppuyez sur + pour commencer.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              )
            : GridView.builder(
                padding: const EdgeInsets.all(12).copyWith(
                  bottom: 100, // Espace
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3, // 3 joueurs par ligne
                  childAspectRatio: 0.8, // Ratio hauteur/largeur
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemCount: players.length,
                itemBuilder: (context, index) {
                  final player = players[index];
                  return _PlayerGridItem(
                    player: player,
                    onTap: () {
                      // --- (code inchangé) ---
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (ctx) => PlayerStatsScreen(player: player),
                        ),
                      );
                      // --- FIN ---
                    },
                  );
                },
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Erreur: $err')),
      ),
      // --- (code inchangé) ---
      floatingActionButton: null,
      // --- (code inchangé) ---
    );
  }
}

/// --- WIDGET INTERNE (Corrigé) ---
class _PlayerGridItem extends StatelessWidget {
  // L'ERREUR A ÉTÉ SUPPRIMÉE D'ICI

  final Player player;
  final VoidCallback onTap;

  const _PlayerGridItem({
    required this.player,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Card(
        color: theme.colorScheme.surface,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // --- Avatar (Photo ou Initiale) ---
              CircleAvatar(
                radius: 35,
                backgroundImage: player.imagePath != null
                    ? FileImage(File(player.imagePath!))
                    : null,
                child: player.imagePath == null
                    ? Text(
                        player.initial,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: theme.colorScheme.onSurface,
                        ),
                      )
                    : null,
              ),
              const SizedBox(height: 12),
              
              // --- Nom du joueur ---
              Text(
                player.name,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}