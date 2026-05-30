import 'dart:convert';

import 'package:flutter/material.dart';

import '../players/player_profile.dart';
import '../rules/scoring_models.dart';

/// QR codes degrade noticeably above ~2900 bytes; stay under this limit.
const int kQrMaxBytes = 2800;

/// Compact, self-contained snapshot of an ongoing game.
///
/// Serialises to a short JSON string that fits inside a QR code for most
/// normal-length Carcassonne games (≤ ~70 scoring events).
///
/// Format (v1):
/// ```json
/// {
///   "v": 1,
///   "pl": [{"i":1,"n":"Крас","c":"ffc62828"}],
///   "ev": [{"p":1,"f":0,"h":0,"t":3}]
/// }
/// ```
/// Feature index: 0=road 1=city 2=monastery
/// Phase index:   0=duringGame 1=endGame
/// Optional keys omitted when zero/false: s, m, i (inn), c (cathedral)
class GameSnapshot {
  const GameSnapshot({
    required this.profiles,
    required this.events,
  });

  final List<PlayerProfile> profiles;
  final List<FeatureScoreEvent> events;

  // ── Serialisation ─────────────────────────────────────────────────────────

  String toCompactJson() {
    return jsonEncode(<String, Object?>{
      'v': 1,
      'pl': profiles.map(_encodeProfile).toList(growable: false),
      'ev': events.map(_encodeEvent).toList(growable: false),
    });
  }

  static GameSnapshot fromCompactJson(String raw) {
    final Object? decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Неверный формат данных');
    }
    if (decoded['v'] != 1) {
      throw const FormatException('Неподдерживаемая версия формата');
    }
    final List<Object?> pl = decoded['pl'] as List<Object?>;
    final List<Object?> ev = decoded['ev'] as List<Object?>;
    return GameSnapshot(
      profiles: pl
          .cast<Map<String, Object?>>()
          .map(_decodeProfile)
          .toList(growable: false),
      events: ev
          .cast<Map<String, Object?>>()
          .map(_decodeEvent)
          .toList(growable: false),
    );
  }

  // ── Size helpers ──────────────────────────────────────────────────────────

  int get payloadBytes => utf8.encode(toCompactJson()).length;
  bool get fitsInQr => payloadBytes <= kQrMaxBytes;

  // ── Encode / decode helpers ───────────────────────────────────────────────

  static Map<String, Object?> _encodeProfile(PlayerProfile p) {
    return <String, Object?>{
      'i': p.id,
      'n': p.name,
      'c': p.color.toARGB32().toRadixString(16).padLeft(8, '0'),
    };
  }

  static PlayerProfile _decodeProfile(Map<String, Object?> m) {
    return PlayerProfile(
      id: m['i']! as int,
      name: m['n']! as String,
      color: Color(int.parse(m['c']! as String, radix: 16)),
    );
  }

  static Map<String, Object?> _encodeEvent(FeatureScoreEvent e) {
    final Map<String, Object?> m = <String, Object?>{
      'p': e.playerId,
      'f': e.feature.index,
      'h': e.phase.index,
      't': e.tileCount,
    };
    if (e.shieldCount != 0) m['s'] = e.shieldCount;
    if (e.monasteryTilesCovered != 0) m['m'] = e.monasteryTilesCovered;
    if (e.hasInn) m['i'] = true;
    if (e.hasCathedral) m['c'] = true;
    return m;
  }

  static FeatureScoreEvent _decodeEvent(Map<String, Object?> m) {
    return FeatureScoreEvent(
      playerId: m['p']! as int,
      feature: FeatureKind.values[m['f']! as int],
      phase: ScorePhase.values[m['h']! as int],
      tileCount: m['t']! as int,
      shieldCount: (m['s'] as int?) ?? 0,
      monasteryTilesCovered: (m['m'] as int?) ?? 0,
      hasInn: (m['i'] as bool?) ?? false,
      hasCathedral: (m['c'] as bool?) ?? false,
    );
  }
}
