import '../features/expand/models.dart';

/// Fixed user-facing error message IDs and English texts (API_CONTRACTS §5).
abstract final class AppMessages {
  static const String eCameraDenied = 'E_CAMERA_DENIED';
  static const String eNoQr = 'E_NO_QR';
  static const String eShareTooLarge = 'E_SHARE_TOO_LARGE';
  static const String eShareUnreadable = 'E_SHARE_UNREADABLE';
  static const String eShareUnsupportedMime = 'E_SHARE_UNSUPPORTED_MIME';
  static const String eShareCheckFailed = 'E_SHARE_CHECK_FAILED';
  static const String eDb = 'E_DB';
  static const String eExpandDisabled = 'E_EXPAND_DISABLED';
  static const String eExpandCompleted = 'E_EXPAND_COMPLETED';
  static const String eExpandMaxHops = 'E_EXPAND_MAX_HOPS';
  static const String eExpandBlockedAddress = 'E_EXPAND_BLOCKED_ADDRESS';
  static const String eExpandBlockedPort = 'E_EXPAND_BLOCKED_PORT';
  static const String eExpandBlockedScheme = 'E_EXPAND_BLOCKED_SCHEME';
  static const String eExpandDnsError = 'E_EXPAND_DNS_ERROR';
  static const String eExpandTlsError = 'E_EXPAND_TLS_ERROR';
  static const String eExpandTimeout = 'E_EXPAND_TIMEOUT';
  static const String eExpandHttpError = 'E_EXPAND_HTTP_ERROR';
  static const String eExpandCancelled = 'E_EXPAND_CANCELLED';
  static const String eExpandNonHttpLocation = 'E_EXPAND_NON_HTTP_LOCATION';

  static const Map<String, String> _texts = {
    eCameraDenied: 'Camera permission is required to scan QR codes.',
    eNoQr: 'No QR code found in the image.',
    eShareTooLarge: 'Shared image is larger than 10 MB.',
    eShareUnreadable: 'Shared file could not be read.',
    eShareUnsupportedMime: 'Shared content type is not supported.',
    eShareCheckFailed: 'Shared content could not be checked.',
    eDb: 'Could not save or read local data.',
    eExpandDisabled: 'Link expansion is turned off in settings.',
    eExpandCompleted: 'Reached the final destination.',
    eExpandMaxHops: 'Stopped after the maximum number of redirects (5).',
    eExpandBlockedAddress: 'Blocked a private or reserved network address.',
    eExpandBlockedPort:
        'Blocked a non-standard port (only 80 and 443 allowed).',
    eExpandBlockedScheme: 'Blocked a non-web URL scheme.',
    eExpandDnsError: 'Could not resolve the host name.',
    eExpandTlsError: 'TLS certificate or connection check failed.',
    eExpandTimeout: 'The request timed out.',
    eExpandHttpError: 'The server returned a connection or HTTP error.',
    eExpandCancelled: 'Expansion was cancelled.',
    eExpandNonHttpLocation:
        'Redirected to a non-web link, which was not followed.',
  };

  /// Returns the message ID for [reason].
  static String expandStopReasonId(StopReason reason) => switch (reason) {
    StopReason.completed => eExpandCompleted,
    StopReason.maxHops => eExpandMaxHops,
    StopReason.blockedAddress => eExpandBlockedAddress,
    StopReason.blockedPort => eExpandBlockedPort,
    StopReason.blockedScheme => eExpandBlockedScheme,
    StopReason.dnsError => eExpandDnsError,
    StopReason.tlsError => eExpandTlsError,
    StopReason.timeout => eExpandTimeout,
    StopReason.httpError => eExpandHttpError,
    StopReason.cancelled => eExpandCancelled,
    StopReason.nonHttpLocation => eExpandNonHttpLocation,
  };

  /// Returns the fixed English message for [id], or a generic fallback.
  static String textFor(String id) => _texts[id] ?? 'Something went wrong.';
}
