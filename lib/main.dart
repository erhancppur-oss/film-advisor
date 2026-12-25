import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';
import 'l10n/strings.dart';
import 'music/music_service.dart';
import 'screens/home_shell.dart';
import 'screens/onboarding_screen.dart';
import 'services/review.dart';
import 'services/tmdb_api.dart';
import 'state/advisor_prefs.dart';
import 'state/library_state.dart';
import 'state/settings_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(
    MultiProvider(
      providers: [
        Provider<TmdbApi>(create: (_) => TmdbApi()),
        ChangeNotifierProvider<SettingsState>(create: (_) => SettingsState(prefs)),
        Provider<ReviewPrompter>(create: (_) => ReviewPrompter(prefs)),
        ChangeNotifierProvider<LibraryState>(
            create: (c) => LibraryState(prefs, onGood: c.read<ReviewPrompter>().good)),
        ChangeNotifierProvider<AdvisorPrefs>(create: (_) => AdvisorPrefs(prefs)),
        ChangeNotifierProvider<MusicService>(create: (_) => MusicService(prefs), lazy: false),
      ],
      child: const FilmAdvisorApp(),
    ),
  );
}

/// Cinema look: warm projector gold and velvet red on near-black.
const _gold = Color(0xFFF2BE5C);
const _velvet = Color(0xFFC8313A);

ThemeData _theme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = dark
      ? ColorScheme.fromSeed(
          seedColor: _gold,
          brightness: b,
          primary: _gold,
          onPrimary: const Color(0xFF2A1A00),
          primaryContainer: const Color(0xFF4A3410),
          onPrimaryContainer: const Color(0xFFFFE2AE),
          secondary: const Color(0xFFFF8A80),
          secondaryContainer: const Color(0xFF5A1A20),
          onSecondaryContainer: const Color(0xFFFFDAD6),
          surface: const Color(0xFF100D0F),
          surfaceContainerLowest: const Color(0xFF0B090A),
          surfaceContainerLow: const Color(0xFF181417),
          surfaceContainer: const Color(0xFF1C171B),
          surfaceContainerHigh: const Color(0xFF241E22),
          surfaceContainerHighest: const Color(0xFF2F272C),
        )
      : ColorScheme.fromSeed(
          seedColor: _gold,
          primary: const Color(0xFF7A5200),
          secondary: _velvet,
          surface: const Color(0xFFFFF9F0),
        );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

class FilmAdvisorApp extends StatelessWidget {
  const FilmAdvisorApp({super.key});

  @override
  Widget build(BuildContext context) {
    final st = context.watch<SettingsState>();
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      themeMode: st.themeMode,
      locale: st.locale,
      supportedLocales: [for (final l in kAppLanguages) Locale(l.code)],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const _Root(),
    );
  }
}

/// Configures the API for the active language/region and rebuilds the whole
/// UI (fresh data) whenever one of them changes.
class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final st = context.watch<SettingsState>();
    final lang = S.of(context).lang;
    final deviceLocale = WidgetsBinding.instance.platformDispatcher.locale;
    final region = st.regionFor(deviceLocale);
    context.read<TmdbApi>().configure(languageCode: lang, region: region);

    if (!st.onboarded) return const OnboardingScreen();
    final music = context.read<MusicService>();
    WidgetsBinding.instance.addPostFrameCallback((_) => music.start());
    return HomeShell(key: ValueKey('home_${lang}_$region'));
  }
}
