// Fichier : lib/features/game/widgets/player_selection_item.dart

import 'dart:io';
import 'package:flutter/material.dart';
// import 'package:flutter/widgets.dart'; // <--- SUPPRIMÉ (inutile)
import 'package:molkky_score/models/player.dart';

class PlayerSelectionItem extends StatelessWidget {
  const PlayerSelectionItem({
    super.key,
    required this.player,
    required this.isSelected,
    required this.onTap,
    this.teamName, // --- NOUVEAU ---
  });

  final Player player;
  final bool isSelected;
  final VoidCallback onTap;
  final String? teamName; // --- NOUVEAU : Nom de l'équipe (si mode équipe)

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    final Color backgroundColor = isSelected
        ? theme.primaryColor.withOpacity(0.3)
        : theme.colorScheme.surface;
        
    final Color borderColor = isSelected
        ? theme.primaryColor
        : Colors.transparent;

    return GestureDetector(
      onTap: onTap,
      child: Card(
        color: backgroundColor,
        elevation: isSelected ? 4 : 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: borderColor,
            width: 2,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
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
              
              Text(
                player.name,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              
              // --- NOUVEAU : AFFICHE L'ÉQUIPE ---
              if (teamName != null) ...[
                const SizedBox(height: 4),
                FittedBox(
                  child: Text(
                    teamName!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                  ),
                ),
              ]
              // --- FIN NOUVEAU ---
            ],
          ),
        ),
      ),
    );
  }
}