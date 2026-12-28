import 'dart:async';

import 'package:quishcheck/platform/share_channel.dart';

class FakeShareChannel implements ShareChannel {
  FakeShareChannel({this._initialShare, this._initialCompleter});

  final SharePayload? _initialShare;
  final Completer<SharePayload?>? _initialCompleter;
  final _controller = StreamController<SharePayload>.broadcast();
  final List<String> discardedPaths = [];

  @override
  Future<SharePayload?> getInitialShare() async {
    if (_initialCompleter != null) {
      return _initialCompleter.future;
    }
    return _initialShare;
  }

  @override
  Stream<SharePayload> get shares => _controller.stream;

  @override
  Future<bool> discardFile(String path) async {
    discardedPaths.add(path);
    return true;
  }

  void emit(SharePayload payload) {
    _controller.add(payload);
  }

  Future<void> dispose() => _controller.close();
}
