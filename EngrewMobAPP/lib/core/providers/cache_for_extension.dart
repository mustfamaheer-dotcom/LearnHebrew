import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Keeps an `autoDispose` Riverpod provider alive in memory for [duration]
/// after its last listener detaches, so navigating back and forth between
/// screens renders cached data instantaneously without re-showing spinners.
///
/// Providers that `ref.watch(authControllerProvider)` still invalidate
/// immediately on user logout or family profile switch.
extension CacheForExtension on Ref {
  void cacheFor(Duration duration) {
    final link = keepAlive();
    final timer = Timer(duration, link.close);
    onDispose(timer.cancel);
  }
}
