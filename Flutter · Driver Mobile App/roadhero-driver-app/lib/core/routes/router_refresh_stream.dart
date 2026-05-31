import 'dart:async';
import 'package:flutter/foundation.dart';

/// A wrapper to convert a Stream (like from a BLoC) into a ChangeNotifier
/// so that go_router can use it for `refreshListenable`.
class GoRouterRefreshStream extends ChangeNotifier {
  late final StreamSubscription<dynamic> _subscription;

  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen(
      (dynamic _) => notifyListeners(),
    );
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
