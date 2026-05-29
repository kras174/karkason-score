import 'dart:async';

class PerformanceSample {
  const PerformanceSample({
    required this.name,
    required this.elapsedMs,
    required this.metadata,
  });

  final String name;
  final int elapsedMs;
  final Map<String, Object?> metadata;
}

class PerformanceTracker {
  final List<PerformanceSample> _samples = <PerformanceSample>[];

  List<PerformanceSample> get samples => List<PerformanceSample>.unmodifiable(
        _samples,
      );

  Future<T> measure<T>(
    String name,
    FutureOr<T> Function() action, {
    Map<String, Object?> metadata = const <String, Object?>{},
  }) async {
    final Stopwatch stopwatch = Stopwatch()..start();
    final T result = await action();
    stopwatch.stop();
    _samples.add(
      PerformanceSample(
        name: name,
        elapsedMs: stopwatch.elapsedMilliseconds,
        metadata: metadata,
      ),
    );
    return result;
  }

  PerformanceSummary summarizeByPrefix(String prefix) {
    final List<PerformanceSample> matching = _samples
        .where((PerformanceSample sample) => sample.name.startsWith(prefix))
        .toList(growable: false);
    if (matching.isEmpty) {
      return const PerformanceSummary(
        count: 0,
        minMs: 0,
        maxMs: 0,
        avgMs: 0,
      );
    }
    final Iterable<int> values = matching.map((PerformanceSample s) => s.elapsedMs);
    final int minMs = values.reduce((int a, int b) => a < b ? a : b);
    final int maxMs = values.reduce((int a, int b) => a > b ? a : b);
    final int total = values.fold<int>(0, (int sum, int next) => sum + next);
    final double avgMs = total / matching.length;
    return PerformanceSummary(
      count: matching.length,
      minMs: minMs,
      maxMs: maxMs,
      avgMs: avgMs,
    );
  }
}

class PerformanceSummary {
  const PerformanceSummary({
    required this.count,
    required this.minMs,
    required this.maxMs,
    required this.avgMs,
  });

  final int count;
  final int minMs;
  final int maxMs;
  final double avgMs;
}
