import 'dart:convert';

import 'package:flutter/foundation.dart';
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
  ManualScoringDatabase._(this._db)
      : _webEvents = null,
        _nextWebId = 1;

  ManualScoringDatabase._web()
      : _db = null,
        _webEvents = <PersistedScoreEvent>[],
        _nextWebId = 1;

  final _ManualScoringDriftDatabase? _db;
  final List<PersistedScoreEvent>? _webEvents;
  int _nextWebId;

  static Future<ManualScoringDatabase> open() async {
    if (kIsWeb) {
      return ManualScoringDatabase._web();
    }

    final QueryExecutor executor = driftDatabase(name: 'manual_scoring.sqlite');
    final _ManualScoringDriftDatabase db = _ManualScoringDriftDatabase(executor);
    final ManualScoringDatabase instance = ManualScoringDatabase._(db);
    await instance._initialize();
    return instance;
  }

  Future<void> _initialize() async {
    if (kIsWeb) {
      return;
    }
    await _db!.customStatement('''
      CREATE TABLE IF NOT EXISTS score_events(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        created_at_ms INTEGER NOT NULL,
        payload_json TEXT NOT NULL
      );
    ''');
  }

  Future<List<PersistedScoreEvent>> loadEvents() async {
    if (kIsWeb) {
      return List<PersistedScoreEvent>.from(_webEvents!);
    }

    final List<QueryRow> rows = await _db!.customSelect(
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
    if (kIsWeb) {
      final int id = _nextWebId++;
      _webEvents!.add(
        PersistedScoreEvent(
          id: id,
          createdAtEpochMs: DateTime.now().millisecondsSinceEpoch,
          event: event,
        ),
      );
      return id;
    }

    return _db!.customInsert(
      'INSERT INTO score_events(created_at_ms, payload_json) VALUES (?, ?);',
      variables: <Variable<Object>>[
        Variable<int>(DateTime.now().millisecondsSinceEpoch),
        Variable<String>(jsonEncode(event.toJson())),
      ],
    );
  }

  Future<void> deleteLatestEvent() async {
    if (kIsWeb) {
      if (_webEvents!.isNotEmpty) {
        _webEvents.removeLast();
      }
      return;
    }

    await _db!.customStatement('''
      DELETE FROM score_events
      WHERE id = (SELECT id FROM score_events ORDER BY id DESC LIMIT 1);
    ''');
  }

  Future<void> clearAll() async {
    if (kIsWeb) {
      _webEvents!.clear();
      return;
    }
    await _db!.customStatement('DELETE FROM score_events;');
  }

  Future<void> close() async {
    if (kIsWeb) {
      return;
    }
    await _db!.close();
  }
}

class _ManualScoringDriftDatabase extends GeneratedDatabase {
  _ManualScoringDriftDatabase(QueryExecutor executor) : super(executor);

  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const <TableInfo<Table, Object?>>[];

  @override
  int get schemaVersion => 1;
}
