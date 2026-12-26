/// Fixed user-facing error message IDs and English texts (API_CONTRACTS §5).
abstract final class AppMessages {
  static const String eCameraDenied = 'E_CAMERA_DENIED';
  static const String eNoQr = 'E_NO_QR';
  static const String eShareTooLarge = 'E_SHARE_TOO_LARGE';
  static const String eShareUnreadable = 'E_SHARE_UNREADABLE';
  static const String eDb = 'E_DB';
  static const String eExpandDisabled = 'E_EXPAND_DISABLED';
  // E_EXPAND_<STOPREASON> IDs are added in M5 when expansion stop reasons are wired.

  static const Map<String, String> _texts = {
    eCameraDenied: 'Camera permission is required to scan QR codes.',
    eNoQr: 'No QR code found in the image.',
    eShareTooLarge: 'Shared image is larger than 10 MB.',
    eShareUnreadable: 'Shared file could not be read.',
    eDb: 'Could not save or read local data.',
    eExpandDisabled: 'Link expansion is turned off in settings.',
  };

  /// Returns the fixed English message for [id], or a generic fallback.
  static String textFor(String id) => _texts[id] ?? 'Something went wrong.';
}
