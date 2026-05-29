import 'dart:convert';

class MultiplayerBootstrapToken {
  const MultiplayerBootstrapToken({
    required this.sessionId,
    required this.hostPeerId,
    required this.issuedAtEpochMs,
  });

  final String sessionId;
  final String hostPeerId;
  final int issuedAtEpochMs;

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'sessionId': sessionId,
      'hostPeerId': hostPeerId,
      'issuedAtEpochMs': issuedAtEpochMs,
    };
  }

  factory MultiplayerBootstrapToken.fromJson(Map<String, Object?> json) {
    return MultiplayerBootstrapToken(
      sessionId: json['sessionId']! as String,
      hostPeerId: json['hostPeerId']! as String,
      issuedAtEpochMs: json['issuedAtEpochMs']! as int,
    );
  }
}

abstract class QrBootstrapCodec {
  String encode(MultiplayerBootstrapToken token);

  MultiplayerBootstrapToken decode(String payload);
}

class JsonQrBootstrapCodec implements QrBootstrapCodec {
  const JsonQrBootstrapCodec();

  @override
  String encode(MultiplayerBootstrapToken token) {
    return jsonEncode(
      <String, Object?>{
        'kind': 'carcassonne.multiplayer.bootstrap',
        'payload': token.toJson(),
      },
    );
  }

  @override
  MultiplayerBootstrapToken decode(String payload) {
    final Map<String, Object?> parsed =
        jsonDecode(payload) as Map<String, Object?>;
    if (parsed['kind'] != 'carcassonne.multiplayer.bootstrap') {
      throw const FormatException('Unsupported bootstrap payload.');
    }
    return MultiplayerBootstrapToken.fromJson(
      Map<String, Object?>.from(parsed['payload']! as Map<String, Object?>),
    );
  }
}
