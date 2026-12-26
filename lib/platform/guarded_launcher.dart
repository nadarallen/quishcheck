import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Confirmation token produced by `ConfirmOpenDialog` before opening a URL.
final class OpenConfirmation {
  const OpenConfirmation.confirmed(this.uri);

  final Uri uri;
}

/// Launches external URLs only after explicit user confirmation.
abstract interface class GuardedLauncher {
  Future<bool> open(OpenConfirmation confirmation);
}

typedef LaunchUrlFn = Future<bool> Function(
  Uri uri, {
  required LaunchMode mode,
});

/// [GuardedLauncher] backed by `url_launcher`.
class UrlLauncherGuardedLauncher implements GuardedLauncher {
  UrlLauncherGuardedLauncher({LaunchUrlFn? launchFn})
    : _launchFn = launchFn ?? _defaultLaunch;

  final LaunchUrlFn _launchFn;

  static Future<bool> _defaultLaunch(Uri uri, {required LaunchMode mode}) {
    return launchUrl(uri, mode: mode);
  }

  @override
  Future<bool> open(OpenConfirmation confirmation) async {
    final uri = confirmation.uri;
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') {
      return false;
    }
    if (!uri.hasAuthority || uri.host.isEmpty || uri.userInfo.isNotEmpty) {
      return false;
    }
    try {
      return await _launchFn(uri, mode: LaunchMode.externalApplication);
    } on Object {
      return false;
    }
  }
}

final guardedLauncherProvider = Provider<GuardedLauncher>(
  (ref) => UrlLauncherGuardedLauncher(),
);
