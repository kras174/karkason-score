import '../../../core/rules/scoring_models.dart';
import 'local_database.dart';

abstract class ManualScoringRepository {
  Future<List<FeatureScoreEvent>> loadFeatureEvents();

  Future<void> appendFeatureEvent(FeatureScoreEvent event);

  Future<void> undoLatestEvent();

  Future<void> clearAll();
}

class DriftManualScoringRepository implements ManualScoringRepository {
  const DriftManualScoringRepository(this._database);

  final ManualScoringDatabase _database;

  @override
  Future<List<FeatureScoreEvent>> loadFeatureEvents() async {
    final List<PersistedScoreEvent> rows = await _database.loadEvents();
    return rows.map((row) => row.event).toList(growable: false);
  }

  @override
  Future<void> appendFeatureEvent(FeatureScoreEvent event) async {
    await _database.insertEvent(event);
  }

  @override
  Future<void> undoLatestEvent() async {
    await _database.deleteLatestEvent();
  }

  @override
  Future<void> clearAll() async {
    await _database.clearAll();
  }
}
