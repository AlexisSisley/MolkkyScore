// Fichier : lib/models/player.dart

import 'package:hive/hive.dart';
import 'dart:convert'; // Pour jsonEncode/Decode

part 'player.g.dart'; // Fichier qui sera généré

@HiveType(typeId: 0) // Identifiant unique pour le modèle
class Player extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final String? imagePath; // Chemin vers l'image RECROPPÉE

  @HiveField(3) // --- NOUVEAU ---
  final String? originalImagePath; // Chemin vers l'image ORIGINALE

  Player({
    required this.id,
    required this.name,
    this.imagePath,
    this.originalImagePath, // --- NOUVEAU ---
  });

  // copyWith pour les mises à jour
  Player copyWith({
    String? id,
    String? name,
    String? imagePath,
    String? originalImagePath, // --- NOUVEAU ---
  }) {
    return Player(
      id: id ?? this.id,
      name: name ?? this.name,
      imagePath: imagePath ?? this.imagePath,
      originalImagePath: originalImagePath ?? this.originalImagePath, // --- NOUVEAU ---
    );
  }

  // Obtenir la première lettre du nom
  String get initial => name.isNotEmpty ? name[0].toUpperCase() : '?';

  // --- AJOUT POUR L'EXPORT/IMPORT JSON ---
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'imagePath': imagePath,
      'originalImagePath': originalImagePath,
    };
  }

  factory Player.fromJson(Map<String, dynamic> json) {
    return Player(
      id: json['id'] as String,
      name: json['name'] as String,
      imagePath: json['imagePath'] as String?,
      originalImagePath: json['originalImagePath'] as String?,
    );
  }
  // --- FIN AJOUT ---
}