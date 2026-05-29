import 'package:carcassonne_score_app/features/manual_scoring/application/manual_scoring_controller.dart';
import 'package:carcassonne_score_app/features/manual_scoring/data/manual_scoring_repository.dart';
import 'package:carcassonne_score_app/features/manual_scoring/presentation/manual_scoring_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'manual_scoring_controller_test.dart';

void main() {
  testWidgets('manual page shows core controls', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          manualScoringRepositoryProvider.overrideWith(
            (ref) async => FakeManualScoringRepository(),
          ),
        ],
        child: const MaterialApp(
          home: ManualScoringPage(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Carcassonne MVP Scorer'), findsOneWidget);
    expect(find.text('+ Road'), findsOneWidget);
    expect(find.text('+ City'), findsOneWidget);
    expect(find.text('+ Monastery'), findsOneWidget);
    expect(find.text('Endgame wizard'), findsOneWidget);
  });
}
