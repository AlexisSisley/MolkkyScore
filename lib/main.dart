// Fichier : lib/main.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:molkky_score/core/providers/settings_provider.dart';
import 'package:molkky_score/core/theme/app_theme.dart';
import 'package:molkky_score/features/home/screens/home_screen.dart';
import 'package:molkky_score/models/player.dart';
import 'package:molkky_score/models/game_result.dart'; // Importé
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';

// --- IMPORTS IMPORTANTS ---
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

void main() async {
  // Assure que les bindings sont prêts
  WidgetsFlutterBinding.ensureInitialized();
  
  // --- LIGNE CRUCIALE ---
  // Initialise les données de localisation AVANT runApp()
  await initializeDateFormatting();

  // Le reste de ton initialisation
  final prefs = await SharedPreferences.getInstance();

  final appDocumentDir = await getApplicationDocumentsDirectory();
  await Hive.initFlutter(appDocumentDir.path);

  // --- MODIFICATION ICI ---
  Hive.registerAdapter(PlayerAdapter());
  Hive.registerAdapter(GameResultAdapter());
  Hive.registerAdapter(PlayerResultAdapter());
  Hive.registerAdapter(TeamResultAdapter()); // <-- AJOUTÉ
  // --- FIN MODIFICATION ---

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(settingsProvider.select((s) => s.themeMode));

    return MaterialApp(
      title: 'MOLKKY Score',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,

      // --- CONFIGURATION CRUCIALE ---
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('fr', ''), // Français
        Locale('en', ''), // Anglais
      ],
      // --- FIN CONFIGURATION ---

      home: const HomeScreen(),
    );
  }
}