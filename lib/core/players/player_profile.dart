import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Официальные цвета фишек Каркассона:
/// красный, жёлтый, зелёный, синий, чёрный + серый (6-й игрок, расширение)
const List<Color> kPlayerPalette = <Color>[
  Color(0xFFC62828), // красный
  Color(0xFFFFB300), // жёлтый
  Color(0xFF2E7D32), // зелёный
  Color(0xFF1565C0), // синий
  Color(0xFF37474F), // чёрный
  Color(0xFF757575), // серый (6-й игрок)
];

class PlayerProfile {
  const PlayerProfile({
    required this.id,
    required this.name,
    required this.color,
  });

  final int id;
  final String name;
  final Color color;

  PlayerProfile copyWith({String? name, Color? color}) {
    return PlayerProfile(
      id: id,
      name: name ?? this.name,
      color: color ?? this.color,
    );
  }

  static PlayerProfile defaultFor(int id) {
    return PlayerProfile(
      id: id,
      name: 'Player $id',
      color: kPlayerPalette[(id - 1) % kPlayerPalette.length],
    );
  }
}

class PlayerProfilesNotifier extends Notifier<Map<int, PlayerProfile>> {
  @override
  Map<int, PlayerProfile> build() {
    return <int, PlayerProfile>{
      for (int i = 1; i <= 6; i++) i: PlayerProfile.defaultFor(i),
    };
  }

  void updateName(int id, String name) {
    final String trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final PlayerProfile current = state[id] ?? PlayerProfile.defaultFor(id);
    state = <int, PlayerProfile>{...state, id: current.copyWith(name: trimmed)};
  }

  void updateColor(int id, Color color) {
    final PlayerProfile current = state[id] ?? PlayerProfile.defaultFor(id);
    state = <int, PlayerProfile>{...state, id: current.copyWith(color: color)};
  }

  PlayerProfile profileFor(int id) {
    return state[id] ?? PlayerProfile.defaultFor(id);
  }
}

final playerProfilesProvider =
    NotifierProvider<PlayerProfilesNotifier, Map<int, PlayerProfile>>(
  PlayerProfilesNotifier.new,
);
