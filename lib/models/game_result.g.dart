// Fichier : lib/models/game_result.g.dart

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'game_result.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class PlayerResultAdapter extends TypeAdapter<PlayerResult> {
  @override
  final int typeId = 2;

  @override
  PlayerResult read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return PlayerResult(
      playerId: fields[0] as String,
      playerName: fields[1] as String,
      score: (fields[2] as num).toInt(),
      rank: fields[3] as int?,
      wasEliminated: fields[4] as bool,
      totalThrows: (fields[5] as num?)?.toInt() ?? 0,
      totalMisses: (fields[6] as num?)?.toInt() ?? 0,
    );
  }

  @override
  void write(BinaryWriter writer, PlayerResult obj) {
    writer
      ..writeByte(7) // 7 champs au total
      ..writeByte(0)
      ..write(obj.playerId)
      ..writeByte(1)
      ..write(obj.playerName)
      ..writeByte(2)
      ..write(obj.score)
      ..writeByte(3)
      ..write(obj.rank)
      ..writeByte(4)
      ..write(obj.wasEliminated)
      ..writeByte(5)
      ..write(obj.totalThrows)
      ..writeByte(6)
      ..write(obj.totalMisses);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlayerResultAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class TeamResultAdapter extends TypeAdapter<TeamResult> {
  @override
  final int typeId = 3;

  @override
  TeamResult read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return TeamResult(
      teamId: fields[0] as String,
      teamName: fields[1] as String,
      teamScore: (fields[2] as num).toInt(),
      teamRank: fields[3] as int?,
      playerResults: (fields[4] as List).cast<PlayerResult>(),
    );
  }

  @override
  void write(BinaryWriter writer, TeamResult obj) {
    writer
      ..writeByte(5) // 5 champs au total
      ..writeByte(0)
      ..write(obj.teamId)
      ..writeByte(1)
      ..write(obj.teamName)
      ..writeByte(2)
      ..write(obj.teamScore)
      ..writeByte(3)
      ..write(obj.teamRank)
      ..writeByte(4)
      ..write(obj.playerResults);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TeamResultAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class GameResultAdapter extends TypeAdapter<GameResult> {
  @override
  final int typeId = 1;

  @override
  GameResult read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };

    // --- LOGIQUE DE MIGRATION ---
    List<TeamResult> teamResults = [];
    final dynamic listField = fields[2]; // Champ 2: teamResults
    
    if (listField is List) {
      if (listField.isNotEmpty) {
        // Cas 1: C'est déjà le nouveau format (List<TeamResult>)
        if (listField.first is TeamResult) {
          teamResults = listField.cast<TeamResult>();
        } 
        // Cas 2: C'est l'ancien format (List<PlayerResult>)
        else if (listField.first is PlayerResult) {
          final oldPlayerResults = listField.cast<PlayerResult>();
          // On convertit l'ancien format en nouveau
          teamResults = oldPlayerResults.map((playerResult) {
            return TeamResult(
              teamId: playerResult.playerId,
              teamName: playerResult.playerName,
              teamScore: playerResult.score,
              teamRank: playerResult.rank,
              playerResults: [playerResult], // On enveloppe le joueur
            );
          }).toList();
        }
      }
      // Si la liste est vide, teamResults reste []
    }
    // --- FIN LOGIQUE DE MIGRATION ---

    return GameResult(
      id: fields[0] as String,
      date: fields[1] as DateTime,
      teamResults: teamResults, // On utilise la liste migrée
      durationInSeconds: (fields[3] as num?)?.toInt() ?? 0,
      gameMode:
          GameMode.values[(fields[4] as int?) ?? GameMode.solo.index],
    );
  }

  @override
  void write(BinaryWriter writer, GameResult obj) {
    writer
      ..writeByte(5) // 5 champs au total
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.date)
      ..writeByte(2)
      ..write(obj.teamResults)
      ..writeByte(3)
      ..write(obj.durationInSeconds)
      ..writeByte(4)
      ..write(obj.gameMode.index);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GameResultAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}