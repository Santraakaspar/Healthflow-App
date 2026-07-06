import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'screens/role_selection_screen.dart';
import 'services/language_service.dart';
import 'services/auth_service.dart';
import 'services/appointment_service.dart';
import 'services/theme_service.dart';
import 'services/biometric_service.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize date formatting for all supported languages
  await initializeDateFormatting('ta', null);
  await initializeDateFormatting('hi', null);
  await initializeDateFormatting('ml', null);
  await initializeDateFormatting('te', null);
  await initializeDateFormatting('kn', null);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LanguageService()),
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => AppointmentService()),
        ChangeNotifierProvider(create: (_) => ThemeService()),
        Provider(create: (_) => BiometricService()),
      ],
      child: const HealthFlowApp(),
    ),
  );
}

class HealthFlowApp extends StatelessWidget {
  const HealthFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<LanguageService, ThemeService>(
      builder: (context, languageService, themeService, child) {
        return MaterialApp(
          title: 'HealthFlow',
          debugShowCheckedModeBanner: false,
          
          // Theme
          themeMode: themeService.themeMode,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.blue,
              brightness: Brightness.light,
            ),
            fontFamily: 'Roboto',
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.blue,
              brightness: Brightness.dark,
            ),
            fontFamily: 'Roboto',
          ),
          
          // Localization - THIS IS WHERE TAMIL MAGIC HAPPENS!
          locale: languageService.currentLocale,
          supportedLocales: const [
            Locale('en', ''), // English
            Locale('ta', ''), // Tamil
            Locale('hi', ''), // Hindi
            Locale('ml', ''), // Malayalam
            Locale('te', ''), // Telugu
            Locale('kn', ''), // Kannada
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          
          // Start screen
          home: const RoleSelectionScreen(),
        );
      },
    );
  }
}
