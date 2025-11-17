// Fichier : lib/features/users/screens/player_graph_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:molkky_score/core/providers/stats_provider.dart';

class PlayerGraphScreen extends ConsumerWidget {
  final String playerId;
  final String playerName;

  const PlayerGraphScreen({
    super.key,
    required this.playerId,
    required this.playerName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chartDataAsync = ref.watch(playerChartDataProvider(playerId));
    final theme = Theme.of(context);

    // Couleurs pour les lignes
    final Color precisionColor = theme.primaryColor;
    final Color winRateColor = Colors.green.shade400;
    final Color elimRateColor = Colors.red.shade400;

    return Scaffold(
      appBar: AppBar(
        title: Text('Évolution de $playerName'),
      ),
      body: chartDataAsync.when(
        data: (data) {
          if (data.isEmpty) {
            return const Center(child: Text('Pas assez de données pour afficher un graphique.'));
          }
          if (data.length < 2) {
             return const Center(child: Text('Il faut au moins 2 parties pour afficher une progression.'));
          }

          // Listes de points pour les graphiques
          final List<FlSpot> precisionSpots = [];
          final List<FlSpot> winRateSpots = [];
          final List<FlSpot> elimRateSpots = [];

          for (var point in data) {
            final x = point.gameIndex.toDouble();
            
            precisionSpots.add(FlSpot(x, point.cumulativePrecision * 100));
            winRateSpots.add(FlSpot(x, point.cumulativeWinRate * 100));
            elimRateSpots.add(FlSpot(x, point.cumulativeElimRate * 100));
          }
          
          // --- CORRECTION 3 : Ajout du SingleChildScrollView ---
          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  // --- MODIFIÉ : Hauteur de 60% ---
                  SizedBox(
                    height: MediaQuery.of(context).size.height * 0.6,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 16, top: 24),
                      child: LineChart(
                        LineChartData(
                          
                          // --- CORRECTION : API 'titlesData' ---
                          titlesData: FlTitlesData(
                            // Axe Y Gauche (Précision)
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 40,
                                interval: 25, // 0, 25, 50, 75, 100
                                getTitlesWidget: (value, meta) {
                                  return Text(
                                    '${value.toInt()}%',
                                    style: TextStyle(
                                      color: theme.textTheme.bodySmall?.color, 
                                      fontSize: 10
                                    ),
                                    textAlign: TextAlign.right,
                                  );
                                },
                              ),
                            ),
                            // Axe X (Parties)
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 30,
                                interval: data.length > 10 ? (data.length / 5).floorToDouble() : 1,
                                getTitlesWidget: (value, meta) {
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 8.0),
                                    child: Text(
                                      '${value.toInt() + 1}', // Partie 1, 2, 3...
                                      style: TextStyle(
                                        color: theme.textTheme.bodySmall?.color,
                                        fontSize: 10,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            // Cache les axes haut et droit
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          ),
                          // --- FIN CORRECTION ---

                          // --- Données (3 lignes) ---
                          lineBarsData: [
                            // Ligne de Précision
                            _buildLineData(spots: precisionSpots, color: precisionColor),
                            // Ligne de Taux de Victoire
                            _buildLineData(spots: winRateSpots, color: winRateColor),
                            // Ligne de Taux d'Élimination
                            _buildLineData(spots: elimRateSpots, color: elimRateColor),
                          ],
                          
                          // --- Limites ---
                          minY: 0,
                          maxY: 100, // Axe unique de 0 à 100
                          minX: 0,
                          maxX: (data.length - 1).toDouble(),
                          
                          // --- Tooltips ---
                          lineTouchData: LineTouchData(
                            touchTooltipData: LineTouchTooltipData(
                              getTooltipItems: (touchedSpots) {
                                // Titre du tooltip (Partie N)
                                final String title = 'Partie ${touchedSpots.first.x.toInt() + 1}';
                                
                                // Contenu du tooltip
                                final List<TextSpan> children = touchedSpots.map((spot) {
                                  String label;
                                  if (spot.bar.color == precisionColor) {
                                    label = 'Précision';
                                  } else if (spot.bar.color == winRateColor) {
                                    label = 'Taux Victoire';
                                  } else {
                                    label = 'Taux Élimin.';
                                  }
                                  return TextSpan(
                                    text: '\n$label: ${spot.y.toStringAsFixed(1)}%',
                                    style: TextStyle(
                                      color: spot.bar.color,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  );
                                }).toList();
                                
                                return [
                                  LineTooltipItem(
                                    title,
                                    theme.textTheme.bodySmall!.copyWith(color: Colors.white),
                                    children: children,
                                    textAlign: TextAlign.left,
                                  ),
                                ];
                              },
                            ),
                          ),
                          // Grille et bordures
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: true,
                            horizontalInterval: 25,
                            verticalInterval: data.length > 10 ? (data.length / 5).floorToDouble() : 1,
                            getDrawingHorizontalLine: (value) {
                              return FlLine(
                                color: theme.dividerColor.withOpacity(0.1),
                                strokeWidth: 1,
                              );
                            },
                            getDrawingVerticalLine: (value) {
                              return FlLine(
                                color: theme.dividerColor.withOpacity(0.1),
                                strokeWidth: 1,
                              );
                            },
                          ),
                          borderData: FlBorderData(
                            show: true,
                            border: Border.all(color: theme.dividerColor.withOpacity(0.2)),
                          ),

                          // --- CORRECTION 4 : Ajout du clipData ---
                          clipData: const FlClipData.all(),
                          // --- FIN CORRECTION 4 ---

                        ),
                      ),
                    ),
                  ),
                  
                  // --- CORRECTION 3 : Remplacement du Spacer par un SizedBox ---
                  // Le Spacer ne fonctionne pas bien dans un SingleChildScrollView
                  const SizedBox(height: 32), 
                  
                  // --- Légende ---
                  _buildLegend(context, precisionColor, 'Précision (cumul.)'),
                  _buildLegend(context, winRateColor, 'Taux de Victoire (cumul.)'),
                  _buildLegend(context, elimRateColor, 'Taux d\'Élimination (cumul.)'),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          );
          // --- FIN CORRECTION 3 ---
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Erreur: $err')),
      ),
    );
  }

  /// Helper pour construire une ligne de données (simplifié)
  LineChartBarData _buildLineData({
    required List<FlSpot> spots,
    required Color color,
  }) {
    return LineChartBarData(
      spots: spots,
      isCurved: true,
      color: color,
      barWidth: 3,
      isStrokeCapRound: true,
      dotData: const FlDotData(show: false), // On cache les points par défaut
      belowBarData: BarAreaData(
        show: true,
        color: color.withOpacity(0.1),
      ),
    );
  }
  
  /// Helper pour la légende
  Widget _buildLegend(BuildContext context, Color color, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 12,
            height: 12,
            color: color,
          ),
          const SizedBox(width: 8),
          Text(text),
        ],
      ),
    );
  }
}