import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../../core/rules/scoring_models.dart';

class PersistedScoreEvent {
  const PersistedScoreEvent({
    required this.id,
    required this.createdAtEpochMs,
    required this.event,
  });

  final int id;
  final int createdAtEpochMs;
  final FeatureScoreEvent event;
}

class ManualScoringDatabase {
  ManualScoringDatabase._(this._db);

  final DatabaseConnectionUser _db;

  static Future<ManualScoringDatabase> open() async {
    final QueryExecutor executor = driftDatabase(name: 'manual_scoring.sqlite');
    final DatabaseConnectionUser db = DatabaseConnectionUser(executor);
    final ManualScoringDatabase instance = ManualScoringDatabase._(db);
    await instance._initialize();
    return instance;
  }

  Future<void> _initialize() async {
    await _db.customStatement('''
      CREATE TABLE IF NOT EXISTS score_events(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        created_at_ms INTEGER NOT NULL,
        payload_json TEXT NOT NULL
      );
    ''');
  }

  Future<List<PersistedScoreEvent>> loadEvents() async {
    final List<QueryRow> rows = await _db.customSelect(
      'SELECT id, created_at_ms, payload_json FROM score_events ORDER BY id ASC;',
    ).get();

    return rows
        .map(
          (QueryRow row) => PersistedScoreEvent(
            id: row.read<int>('id'),
            createdAtEpochMs: row.read<int>('created_at_ms'),
            event: FeatureScoreEvent.fromJson(
              jsonDecode(row.read<String>('payload_json')) as Map<String, Object?>,
            ),
          ),
        )
        .toList(growable: false);
  }

  Future<int> insertEvent(FeatureScoreEvent event) async {
    return _db.customInsert(
      'INSERT INTO score_events(created_at_ms, payload_json) VALUES (?, ?);',
      variables: <Variable<Object>>[
        Variable<int>(DateTime.now().millisecondsSinceEpoch),
        Variable<String>(jsonEncode(event.toJson())),
      ],
      updates: <TableInfo<Table, Object?>>[],
    );
  }

  Future<void> deleteLatestEvent() async {
    await _db.customStatement('''
      DELETE FROM score_events
      WHERE id = (SELECT id FROM score_events ORDER BY id DESC LIMIT 1);
    ''');
  }

  Future<void> clearAll() async {
    await _db.customStatement('DELETE FROM score_events;');
  }

  Future<void> close() async {
    await _db.close();
  }
}
