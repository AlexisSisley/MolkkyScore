import 'package:flutter/material.dart';

class PlacementScreen extends StatelessWidget {
  const PlacementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    // Le schéma ASCII a été supprimé

    return Scaffold(
      appBar: AppBar(
        title: const Text('Placement des quilles'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Introduction
            Text(
              'La configuration des quilles doit être respectée pour un jeu équitable. Elles sont placées en formation serrée à environ 3 à 4 mètres de la ligne de lancer.',
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
            ),
            const SizedBox(height: 24),

            // 2. Image du schéma
            Center(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.primaryColor, width: 2),
                ),
                child: Column(
                  children: [
                    Text(
                      'Schéma de placement (vue de dessus)',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.primaryColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // --- REMPLACÉ ICI PAR L'IMAGE ---
                    Image.asset(
                      'assets/images/molkky_placement.png', // Assurez-vous d'utiliser ce chemin
                      fit: BoxFit.contain, 
                      height: 200, // Vous pouvez ajuster cette hauteur
                    ),
                    // --- FIN DU REMPLACEMENT ---
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // 3. Détail du placement par rangée
            Text(
              'Détail des rangées (en partant du lanceur) :',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            _buildPlacementDetail(context, 'Rangée 1', 'Quilles 1 et 3 (côte à côte)'),
            _buildPlacementDetail(context, 'Quille 2', 'Placée devant 1 et 3, formant le sommet du triangle de base.'),
            _buildPlacementDetail(context, 'Rangée 2', 'Quilles 5, 7, 6 (au centre)'),
            _buildPlacementDetail(context, 'Rangée 3', 'Quilles 4, 8, 9 (en arrière)'),
            _buildPlacementDetail(context, 'Rangée 4 (fond)', 'Quilles 10, 11, 12 (sommet de la pyramide)'),
            
            const SizedBox(height: 24),
            Text(
              '**Note** : Au fil de la partie, les quilles sont relevées à l\'endroit exact où elles s\'immobilisent, modifiant ainsi la configuration.',
              style: theme.textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlacementDetail(BuildContext context, String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(fontWeight: FontWeight.bold)),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$title : ',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(
                    text: content,
                  ),
                ],
              ),
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }
}