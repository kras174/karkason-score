import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/game_snapshot/game_snapshot.dart';

/// Scans a QR code and returns a [GameSnapshot].
///
/// On mobile — opens a live camera view.
/// On web   — shows a text field for pasting the JSON (camera unreliable in browsers).
class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  bool _handled = false;

  void _handleRaw(String raw) {
    if (_handled) return;
    setState(() => _handled = true);
    try {
      final GameSnapshot snapshot = GameSnapshot.fromCompactJson(raw);
      Navigator.of(context).pop(snapshot);
    } on FormatException catch (e) {
      setState(() => _handled = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка формата: ${e.message}')),
      );
    } catch (e) {
      setState(() => _handled = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Сканировать QR')),
      body: kIsWeb
          ? _WebPasteBody(onResult: _handleRaw)
          : _CameraBody(onResult: _handleRaw, handled: _handled),
    );
  }
}

// ── Camera scanner (mobile) ───────────────────────────────────────────────────

class _CameraBody extends StatelessWidget {
  const _CameraBody({required this.onResult, required this.handled});

  final void Function(String raw) onResult;
  final bool handled;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        MobileScanner(
          onDetect: (BarcodeCapture capture) {
            if (handled) return;
            final String? raw = capture.barcodes.isNotEmpty
                ? capture.barcodes.first.rawValue
                : null;
            if (raw != null) onResult(raw);
          },
        ),
        // Scanning hint overlay
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            margin: const EdgeInsets.only(bottom: 48),
            padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Наведи камеру на QR-код',
              style: TextStyle(color: Colors.white, fontSize: 15),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Text paste fallback (web) ─────────────────────────────────────────────────

class _WebPasteBody extends StatefulWidget {
  const _WebPasteBody({required this.onResult});

  final void Function(String raw) onResult;

  @override
  State<_WebPasteBody> createState() => _WebPasteBodyState();
}

class _WebPasteBodyState extends State<_WebPasteBody> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'На веб-версии камера недоступна.',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'На телефоне-источнике нажми «Скопировать текст», '
            'затем вставь сюда:',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            maxLines: 6,
            minLines: 3,
            decoration: const InputDecoration(
              hintText: '{"v":1,"pl":[...],"ev":[...]}',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () {
              final String text = _controller.text.trim();
              if (text.isNotEmpty) widget.onResult(text);
            },
            icon: const Icon(Icons.download),
            label: const Text('Импортировать'),
          ),
        ],
      ),
    );
  }
}
