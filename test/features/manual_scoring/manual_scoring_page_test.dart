import 'package:carcassonne_score_app/features/manual_scoring/application/manual_scoring_controller.dart';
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

    expect(find.text('Каркассон'), findsOneWidget);
    // Кнопки теперь инлайн на каждой карточке игрока (2 игрока по умолчанию)
    expect(find.text('Дорога'), findsNWidgets(2));
    expect(find.text('Город'), findsNWidgets(2));
    expect(find.text('Монастырь'), findsNWidgets(2));
    expect(find.text('Итоги игры'), findsOneWidget);
  });
}
