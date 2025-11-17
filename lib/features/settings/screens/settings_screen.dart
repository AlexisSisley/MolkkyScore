// Fichier : lib/features/settings/screens/settings_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:molkky_score/core/providers/settings_provider.dart';
import 'package:molkky_score/models/settings.dart';
// --- NOUVEAUX IMPORTS ---
import 'package:molkky_score/core/providers/backup_provider.dart';
// --- FIN NOUVEAUX IMPORTS ---

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  // --- NOUVELLE MÉTHODE DE CONFIRMATION ---
  void _showImportConfirmDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Confirmer l'importation ?"),
        content: const Text(
          "ATTENTION : L'importation d'un fichier effacera et remplacera tous les joueurs et l'historique des parties actuellement sur cet appareil.\n\n"
          "Cette action est irréversible. Voulez-vous continuer ?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              ref.read(backupProvider.notifier).importData();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: const Text('Confirmer et Importer'),
          ),
        ],
      ),
    );
  }
  // --- FIN NOUVELLE MÉTHODE ---

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 1. Lire l'état actuel des paramètres
    final settings = ref.watch(settingsProvider);
    // 2. Obtenir le Notifier pour appeler les méthodes de mise à jour
    final settingsNotifier = ref.read(settingsProvider.notifier);

    // --- ÉCOUTEUR MIS À JOUR ---
    final backupState = ref.watch(backupProvider);
    ref.listen<BackupState>(backupProvider, (previous, next) {
      if (next.status == BackupStatus.success) {
        if (next.isImportSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Importation réussie ! Données rechargées.'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Exportation réussie !'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else if (next.status == BackupStatus.error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: ${next.message}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    });
    // --- FIN MISE À JOUR ÉCOUTEUR ---

    return Scaffold(
      appBar: AppBar(
        title: const Text('PARAMETRES'),
        elevation: 0,
        // ... (le reste de l'appbar est inchangé)
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                // --- MODIFIÉ ICI ---
                // Augmentation de l'espace
                const SizedBox(height: 24.0), // <-- Changé à 24.0
                // --- FIN MODIFICATION ---

                // --- Thème d'affichage ---
                _buildDropdownSetting<ThemeMode>(
                  context: context,
                  title: "Thème d'affichage",
                  currentValue: settings.themeMode,
                  items: const [
                    DropdownMenuItem(
                      value: ThemeMode.dark,
                      child: Text('Noir'),
                    ),
                    DropdownMenuItem(
                      value: ThemeMode.light,
                      child: Text('Blanc'),
                    ),
                    DropdownMenuItem(
                      value: ThemeMode.system,
                      child: Text('Système'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      settingsNotifier.setThemeMode(value);
                    }
                  },
                ),
                const Divider(height: 32),

                // --- Echange ---
                SwitchListTile(
                  title: const Text('Echange'),
                  subtitle: const Text(
                    'Si un joueur atteint le score d\'un autre joueur, ils échangent leur score',
                  ),
                  value: settings.exchangeScores,
                  onChanged: (bool value) {
                    settingsNotifier.setExchangeScores(value);
                  },
                  secondary: const Icon(Icons.swap_horiz),
                  contentPadding: EdgeInsets.zero,
                ),
                const Divider(height: 32),

                // --- Partie rapide ---
                SwitchListTile(
                  title: const Text('Partie rapide'),
                  subtitle: const Text(
                    'Le nombre de points a atteindre est 30 avec redescente à 15 si dépassement',
                  ),
                  value: settings.quickGame,
                  onChanged: (bool value) {
                    settingsNotifier.setQuickGame(value);
                  },
                  secondary: const Icon(Icons.timer_outlined),
                  contentPadding: EdgeInsets.zero,
                ),
                const Divider(height: 32),

                // --- 3 Erreurs ---
                _buildDropdownSetting<ThreeErrorsRule>(
                  context: context,
                  title: '3 Erreurs',
                  currentValue: settings.threeErrorsRule,
                  items: const [
                    DropdownMenuItem(
                      value: ThreeErrorsRule.endGame,
                      child: Text('Fin de partie pour le joueur'),
                    ),
                    DropdownMenuItem(
                      value: ThreeErrorsRule.resetScore,
                      child: Text('Remise à zéro du score'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      settingsNotifier.setThreeErrorsRule(value);
                    }
                  },
                ),

                // --- Bloc Fin de partie ---
                const Divider(height: 32),
                _buildDropdownSetting<GameEndCondition>(
                  context: context,
                  title: 'Fin de la partie',
                  currentValue: settings.gameEndCondition,
                  items: const [
                    DropdownMenuItem(
                      value: GameEndCondition.stopOnFirstWin,
                      child: Text('Arrêter au premier gagnant'),
                    ),
                    DropdownMenuItem(
                      value: GameEndCondition.continueForRank,
                      child: Text('Continuer pour le classement'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      settingsNotifier.setGameEndCondition(value);
                    }
                  },
                ),

                // --- NOUVEAU BLOC : MODE DE JEU PAR DÉFAUT ---
                const Divider(height: 32),
                _buildDropdownSetting<GameMode>(
                  context: context,
                  title: 'Mode de jeu par défaut',
                  currentValue: settings.defaultGameMode,
                  items: const [
                    DropdownMenuItem(
                      value: GameMode.solo,
                      child: Text('Solo (Chacun pour soi)'),
                    ),
                    DropdownMenuItem(
                      value: GameMode.team,
                      child: Text('Équipes'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      settingsNotifier.setDefaultGameMode(value);
                    }
                  },
                ),
                // --- FIN NOUVEAU BLOC ---

                // --- BLOC GESTION DES DONNÉES (MIS À JOUR) ---
                const Divider(height: 32),
                Text(
                  "Gestion des données",
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Theme.of(context).textTheme.bodySmall?.color,
                      ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(Icons.upload_file_outlined),
                  title: const Text("Exporter les données"),
                  subtitle: const Text(
                      "Sauvegarder vos joueurs et l'historique dans un fichier JSON."),
                  trailing: (backupState.status == BackupStatus.loading)
                      ? const CircularProgressIndicator()
                      : null,
                  onTap: (backupState.status == BackupStatus.loading)
                      ? null
                      : () {
                          ref.read(backupProvider.notifier).exportData();
                        },
                ),
                const SizedBox(height: 8),
                ListTile(
                  leading: const Icon(Icons.download_outlined),
                  title: const Text("Importer les données"),
                  subtitle: const Text(
                      "Restaurer les joueurs et l'historique depuis un fichier."),
                  trailing: (backupState.status == BackupStatus.loading)
                      ? const CircularProgressIndicator()
                      : null,
                  onTap: (backupState.status == BackupStatus.loading)
                      ? null
                      : () => _showImportConfirmDialog(context, ref), // <-- ACTION MODIFIÉE
                ),
                // --- FIN MISE À JOUR BLOC ---
              ],
            ),
          ),
        ],
      ),
      // Widget helper pour les dropdowns (inchangé)
      // ...
    );
  }

  // Widget helper pour les dropdowns
  Widget _buildDropdownSetting<T>({
    required BuildContext context,
    required String title,
    required T currentValue,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    // ... (code inchangé)
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Theme.of(context).textTheme.bodySmall?.color,
              ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<T>(
          value: currentValue,
          items: items,
          onChanged: onChanged,
          decoration: InputDecoration(
            filled: true,
            fillColor: Theme.of(context).colorScheme.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide: BorderSide.none,
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      ],
    );
  }
}