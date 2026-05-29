import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/home/presentation/app_home_page.dart';

class CarcassonneScoreApp extends StatelessWidget {
  const CarcassonneScoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: Colors.teal,
      brightness: Brightness.light,
    );
    final ThemeData baseTheme = ThemeData(
      colorScheme: colorScheme,
      useMaterial3: true,
    );
    return ProviderScope(
      child: MaterialApp(
        title: 'Carcassonne Points',
        theme: baseTheme.copyWith(
          scaffoldBackgroundColor: colorScheme.surfaceContainerLowest,
          appBarTheme: AppBarTheme(
            backgroundColor: colorScheme.surface.withValues(alpha: 0.96),
            foregroundColor: colorScheme.onSurface,
            centerTitle: false,
            elevation: 0,
            titleTextStyle: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
          ),
          cardTheme: CardThemeData(
            elevation: 2,
            color: colorScheme.surface,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: colorScheme.outlineVariant),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: colorScheme.surfaceContainerLowest,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 52),
              textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 1.5,
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 52),
              textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
          textTheme: baseTheme.textTheme.apply(
            bodyColor: colorScheme.onSurface,
            displayColor: colorScheme.onSurface,
          ),
          chipTheme: ChipThemeData(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
            side: BorderSide(color: colorScheme.outlineVariant),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            labelStyle: const TextStyle(fontWeight: FontWeight.w600),
            selectedColor: colorScheme.primaryContainer,
            backgroundColor: colorScheme.surfaceContainerLow,
          ),
        ),
        builder: (BuildContext context, Widget? child) {
          final MediaQueryData mediaQuery = MediaQuery.of(context);
          return MediaQuery(
            data: mediaQuery.copyWith(
              textScaler: mediaQuery.textScaler.clamp(
                minScaleFactor: 1.08,
                maxScaleFactor: 1.35,
              ),
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: const AppHomePage(),
      ),
    );
  }
}
