import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;

Duration pollDelayFor(Duration pollInterval, int consecutiveFailures) {
  if (consecutiveFailures <= 0) return pollInterval;
  final multiplier = 1 << (consecutiveFailures - 1).clamp(0, 4);
  return pollInterval * multiplier;
}

Stream<T> pollStream<T>({
  required Duration interval,
  required Future<T> Function() fetch,
  required String Function(T value) fingerprint,
  String? label,
  void Function(Object error)? onPollError,
  bool backoff = true,
  bool failFast = false,
}) {
  late final StreamController<T> controller;
  Timer? timer;
  var cancelled = false;
  String? last;
  var consecutiveFailures = 0;

  Future<void> poll() async {
    try {
      final value = await fetch();
      if (cancelled) return;
      consecutiveFailures = 0;
      final current = fingerprint(value);
      if (current != last) {
        last = current;
        controller.add(value);
      }
    } catch (error, stackTrace) {
      if (cancelled) return;
      if (failFast && last == null) {
        controller.addError(error, stackTrace);
        unawaited(controller.close());
        return;
      }
      consecutiveFailures++;
      try {
        onPollError?.call(error);
      } catch (_) {}
      if (label != null) debugPrint('$label poll failed: $error');
    }

    if (cancelled) return;
    timer = Timer(
      backoff ? pollDelayFor(interval, consecutiveFailures) : interval,
      poll,
    );
  }

  controller = StreamController<T>(
    onListen: poll,
    onCancel: () {
      cancelled = true;
      timer?.cancel();
    },
  );
  return controller.stream;
}
