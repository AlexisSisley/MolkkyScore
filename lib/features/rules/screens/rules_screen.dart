import 'package:flutter/material.dart';
// import 'placement_screen.dart'; // <-- Import supprimé

class RulesScreen extends StatelessWidget {
  const RulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Règles du jeu'),
      ),
      // Utilise un SingleChildScrollView pour que le texte soit scrollable
      // sur les petits écrans.
      body: SingleChildScrollView(
        // MODIFIÉ: Ajout d'un padding en bas pour la barre de navigation
        padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 48.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildRuleSection(
              context,
              'But du jeu 🎯',
              'Le but du Mölkky est d\'être le premier joueur (ou la première équipe) à atteindre exactement 50 points (ou 30 en partie rapide) en renversant des quilles numérotées.',
            ),
            
            // --- MODIFICATION ICI (RESTAURÉ) ---
            _buildRuleSection(
              context,
              'Mise en place 🎳',
              'Les 12 quilles sont placées en formation serrée (voir image sur l\'écran d\'accueil). La ligne de lancer est tracée à 3 ou 4 mètres des quilles.',
            ),
            // --- FIN MODIFICATION ---
            
            _buildRuleSection(
              context,
              'Déroulement d\'un tour 🔄',
              '1. Le joueur lance le bâton (le "Mölkky") en direction des quilles.\n'
              '2. Après le lancer, les quilles tombées sont relevées à l\'endroit exact où elles se trouvent.',
            ),
            _buildRuleSection(
              context,
              'Comptage des points 📈',
              'Il y a deux façons de marquer des points :\n\n'
              '• **Une seule quille tombe :** Le joueur marque le nombre de points indiqué sur la quille (de 1 à 12).\n\n'
              '• **Plusieurs quilles tombent :** Le joueur marque un nombre de points égal au nombre de quilles tombées (ex: 5 quilles tombées = 5 points).\n\n'
              'Une quille n\'est comptée comme tombée que si elle repose entièrement sur le sol, sans s\'appuyer sur une autre quille ou sur le Mölkky.',
            ),
            _buildRuleSection(
              context,
              'Élimination (3 erreurs) ❌',
              'Si un joueur manque sa cible (ne fait tomber aucune quille) trois tours de suite, il est éliminé de la partie. L\'application gère cela selon vos paramètres (Fin de partie ou Remise à zéro).',
            ),
            
            // --- MODIFICATION ICI (Texte plus clair) ---
            _buildRuleSection(
              context,
              'Fin de la partie 🏁',
              '• Le premier joueur à atteindre **exactement** 50 points (ou 30 points en partie rapide) gagne la partie.\n\n'
              '• Si un joueur **dépasse** ce score (50 ou 30), son score redescend à 25 points (ou 15 en partie rapide) et il continue à jouer.\n\n'
              '• La partie se termine dès qu\'un joueur atteint les 50 points (ou 30 en partie rapide), même si tous les joueurs du tour n\'ont pas encore joué.',
            ),
            // --- FIN MODIFICATION ---
          ],
        ),
      ),
    );
  }

  // --- MODIFICATION ICI (RESTAURÉ) ---
  // Le 'content' est maintenant de nouveau un 'String'
  Widget _buildRuleSection(BuildContext context, String title, String content) {
  // --- FIN MODIFICATION ---
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.primaryColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          // --- MODIFICATION ICI (RESTAURÉ) ---
          Text(
            content,
            style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
          ),
          // --- FIN MODIFICATION ---
        ],
      ),
    );
  }
}