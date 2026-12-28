import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Error codes returned by the Android share channel (API_CONTRACTS §2).
enum ShareErrorCode { tooLarge, unreadable, unsupportedMime }

/// Typed payload received from the Android share channel.
sealed class SharePayload {
  const SharePayload();
}

/// Shared plain text payload.
final class ShareText extends SharePayload {
  const ShareText({required this.text, required this.truncated});

  final String text;
  final bool truncated;
}

/// Shared image payload (copied to app share cache by Android).
final class ShareImage extends SharePayload {
  const ShareImage({required this.path, required this.mime});

  final String path;
  final String mime;
}

/// Error payload from the share channel or untrusted-map parsing.
final class ShareError extends SharePayload {
  const ShareError(this.code);

  final ShareErrorCode code;
}

/// Parses an untrusted platform map into a typed [SharePayload].
SharePayload parseSharePayload(Object? raw) {
  if (raw is! Map) {
    return const ShareError(ShareErrorCode.unreadable);
  }
  final kind = raw['kind'];
  if (kind == 'text') {
    final text = raw['text'];
    final truncated = raw['truncated'];
    if (text is String && truncated is bool) {
      return ShareText(text: text, truncated: truncated);
    }
    return const ShareError(ShareErrorCode.unreadable);
  }
  if (kind == 'image') {
    final path = raw['path'];
    final mime = raw['mime'];
    if (path is String && path.isNotEmpty && mime is String) {
      return ShareImage(path: path, mime: mime);
    }
    return const ShareError(ShareErrorCode.unreadable);
  }
  if (kind == 'error') {
    return ShareError(switch (raw['error']) {
      'too_large' => ShareErrorCode.tooLarge,
      'unsupported_mime' => ShareErrorCode.unsupportedMime,
      _ => ShareErrorCode.unreadable,
    });
  }
  return const ShareError(ShareErrorCode.unreadable);
}

/// Platform channel wrapper for Android share intake (API_CONTRACTS §2).
class ShareChannel {
  ShareChannel({MethodChannel? methodChannel, EventChannel? eventChannel})
    : _methodChannel = methodChannel ?? const MethodChannel(_methodName),
      _eventChannel = eventChannel ?? const EventChannel(_eventName);

  static const String _methodName = 'quishcheck/share/v1';
  static const String _eventName = 'quishcheck/share/events/v1';

  final MethodChannel _methodChannel;
  final EventChannel _eventChannel;

  /// Returns and consumes the initial share, or `null` if none / unsupported.
  Future<SharePayload?> getInitialShare() async {
    try {
      final raw = await _methodChannel.invokeMethod<Object?>('getInitialShare');
      if (raw == null) {
        return null;
      }
      return parseSharePayload(raw);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return const ShareError(ShareErrorCode.unreadable);
    }
  }

  /// Streams subsequent shares delivered via `onNewIntent`.
  Stream<SharePayload> get shares async* {
    try {
      await for (final raw in _eventChannel.receiveBroadcastStream()) {
        yield parseSharePayload(raw);
      }
    } on PlatformException {
      yield const ShareError(ShareErrorCode.unreadable);
    }
  }

  /// Deletes a cached shared image file under `cacheDir/share/`.
  Future<bool> discardFile(String path) async {
    try {
      final result = await _methodChannel.invokeMethod<bool>('discardFile', {
        'path': path,
      });
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}

/// Provides the app-wide [ShareChannel], overridable in tests.
final shareChannelProvider = Provider<ShareChannel>((ref) => ShareChannel());
