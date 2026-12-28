import 'dart:async';

import 'package:quishcheck/platform/share_channel.dart';

class FakeShareChannel implements ShareChannel {
  FakeShareChannel({this._initialShare});

  final SharePayload? _initialShare;
  final _controller = StreamController<SharePayload>.broadcast();

  @override
  Future<SharePayload?> getInitialShare() async => _initialShare;

  @override
  Stream<SharePayload> get shares => _controller.stream;

  void emit(SharePayload payload) {
    _controller.add(payload);
  }

  Future<void> dispose() => _controller.close();
}
