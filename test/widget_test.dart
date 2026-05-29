import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:carcassonne_score_app/core/rules/scoring_models.dart';
import 'package:carcassonne_score_app/features/home/presentation/app_home_page.dart';
import 'package:carcassonne_score_app/features/manual_scoring/application/manual_scoring_controller.dart';
import 'package:carcassonne_score_app/features/manual_scoring/data/manual_scoring_repository.dart';

void main() {
  testWidgets('app boots and shows bottom navigation', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          manualScoringRepositoryProvider.overrideWith(
            (ref) async => _FakeManualScoringRepository(),
          ),
        ],
        child: const MaterialApp(
          home: AppHomePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Очки'), findsAtLeastNWidgets(1));
    expect(find.text('Мульти'), findsOneWidget);
    expect(find.text('Фото'), findsOneWidget);
  });
}

class _FakeManualScoringRepository implements ManualScoringRepository {
  final List<FeatureScoreEvent> _events = <FeatureScoreEvent>[];

  @override
  Future<void> appendFeatureEvent(FeatureScoreEvent event) async {
    _events.add(event);
  }

  @override
  Future<void> clearAll() async {
    _events.clear();
  }

  @override
  Future<List<FeatureScoreEvent>> loadFeatureEvents() async {
    return List<FeatureScoreEvent>.unmodifiable(_events);
  }

  @override
  Future<void> undoLatestEvent() async {
    if (_events.isNotEmpty) {
      _events.removeLast();
    }
  }
}
