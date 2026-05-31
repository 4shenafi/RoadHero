import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';

/// Handles incoming deep links (roadhero:// scheme).
/// Used primarily for Chapa payment callbacks.
class DeepLinkService {
  DeepLinkService._();
  static final instance = DeepLinkService._();

  final _appLinks = AppLinks();
  final _controller = StreamController<Uri>.broadcast();

  /// Stream of incoming deep link URIs.
  Stream<Uri> get onLink => _controller.stream;

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    // Handle link that launched the app (cold start)
    try {
      final initialLink = await _appLinks.getInitialLink();
      if (initialLink != null) {
        _controller.add(initialLink);
      }
    } catch (e) {
      debugPrint('DeepLinkService: failed to get initial link: $e');
    }

    // Handle links while app is running (warm start)
    _appLinks.uriLinkStream.listen(
      (uri) => _controller.add(uri),
      onError: (e) => debugPrint('DeepLinkService: link error: $e'),
    );
  }

  void dispose() {
    _controller.close();
  }
}
