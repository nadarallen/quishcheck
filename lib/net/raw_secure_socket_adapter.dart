import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

final class _WriteChunk {
  _WriteChunk(this.bytes);

  final Uint8List bytes;
  int offset = 0;

  int get remaining => bytes.length - offset;
}

/// Adapts a [RawSecureSocket] to the [Socket] interface for `HttpClient`.
final class RawSecureSocketAdapter extends Stream<Uint8List> implements Socket {
  RawSecureSocketAdapter(this._raw) {
    _controller = StreamController<Uint8List>(
      onListen: _ensureListening,
      onPause: () {
        if (!_destroyed) _raw.readEventsEnabled = false;
      },
      onResume: () {
        if (!_destroyed) _raw.readEventsEnabled = true;
      },
      onCancel: () {
        if (!_destroyed) _raw.readEventsEnabled = false;
      },
    );
    // Keep done from ever surfacing as an unhandled error.
    _doneCompleter.future.ignore();
  }

  final RawSecureSocket _raw;
  late final StreamController<Uint8List> _controller;
  final Completer<void> _doneCompleter = Completer<void>();
  final Queue<_WriteChunk> _writeQueue = Queue<_WriteChunk>();
  final List<Completer<void>> _flushWaiters = <Completer<void>>[];

  StreamSubscription<RawSocketEvent>? _rawSub;
  bool _destroyed = false;
  bool _closing = false;
  bool _sendShutdown = false;

  @override
  Encoding encoding = utf8;

  void _ensureListening() {
    if (_rawSub != null || _destroyed) return;
    _rawSub = _raw.listen(
      _onRawEvent,
      onError: (Object error, StackTrace stackTrace) {
        if (!_controller.isClosed) {
          _controller.addError(error, stackTrace);
        }
        _completeDone();
      },
      onDone: () {
        if (!_controller.isClosed) {
          _controller.close();
        }
        _completeDone();
      },
    );
  }

  void _onRawEvent(RawSocketEvent event) {
    switch (event) {
      case RawSocketEvent.read:
        final data = _raw.read();
        if (data != null && !_controller.isClosed) {
          _controller.add(data);
        }
      case RawSocketEvent.write:
        _drainWriteQueue();
      case RawSocketEvent.readClosed:
        if (!_controller.isClosed) {
          _controller.close();
        }
      case RawSocketEvent.closed:
        if (!_controller.isClosed) {
          _controller.close();
        }
        _completeDone();
    }
  }

  void _completeDone() {
    if (!_doneCompleter.isCompleted) {
      _doneCompleter.complete();
    }
    _completeFlushWaiters();
  }

  void _completeFlushWaiters() {
    if (_flushWaiters.isEmpty) return;
    final waiters = List<Completer<void>>.of(_flushWaiters);
    _flushWaiters.clear();
    for (final waiter in waiters) {
      if (!waiter.isCompleted) {
        waiter.complete();
      }
    }
  }

  void _enqueueBytes(Uint8List bytes) {
    if (_destroyed || bytes.isEmpty) return;
    _ensureListening();
    _writeQueue.add(_WriteChunk(bytes));
    _drainWriteQueue();
  }

  void _drainWriteQueue() {
    if (_destroyed) return;
    while (_writeQueue.isNotEmpty) {
      final chunk = _writeQueue.first;
      final written = _raw.write(chunk.bytes, chunk.offset, chunk.remaining);
      if (written <= 0) {
        _raw.writeEventsEnabled = true;
        return;
      }
      chunk.offset += written;
      if (chunk.remaining == 0) {
        _writeQueue.removeFirst();
      } else {
        _raw.writeEventsEnabled = true;
        return;
      }
    }
    _completeFlushWaiters();
    if (_closing && !_sendShutdown) {
      _sendShutdown = true;
      _raw.shutdown(SocketDirection.send);
    }
  }

  @override
  StreamSubscription<Uint8List> listen(
    void Function(Uint8List event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    _ensureListening();
    return _controller.stream.listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  void add(List<int> data) {
    if (_destroyed || _closing) return;
    final bytes = data is Uint8List ? data : Uint8List.fromList(data);
    _enqueueBytes(bytes);
  }

  @override
  void addError(Object error, [StackTrace? stackTrace]) {
    if (!_controller.isClosed) {
      _controller.addError(error, stackTrace);
    }
  }

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await for (final chunk in stream) {
      if (_destroyed || _closing) break;
      add(chunk);
    }
  }

  @override
  void write(Object? object) {
    final text = object.toString();
    if (text.isEmpty) return;
    add(encoding.encode(text));
  }

  @override
  void writeAll(Iterable<dynamic> objects, [String separator = '']) {
    final buffer = StringBuffer()..writeAll(objects, separator);
    write(buffer.toString());
  }

  @override
  void writeln([Object? object = '']) {
    write('$object\n');
  }

  @override
  void writeCharCode(int charCode) {
    write(String.fromCharCode(charCode));
  }

  @override
  Future<void> flush() {
    if (_destroyed || _writeQueue.isEmpty) {
      return Future<void>.value();
    }
    final completer = Completer<void>();
    _flushWaiters.add(completer);
    _raw.writeEventsEnabled = true;
    return completer.future;
  }

  @override
  Future<void> close() async {
    if (_destroyed) return _doneCompleter.future;
    _closing = true;
    await flush();
    if (!_destroyed && !_sendShutdown) {
      _sendShutdown = true;
      _raw.shutdown(SocketDirection.send);
    }
    return _doneCompleter.future;
  }

  @override
  Future<void> get done => _doneCompleter.future;

  @override
  void destroy() {
    if (_destroyed) return;
    _destroyed = true;
    _writeQueue.clear();
    _completeFlushWaiters();
    _rawSub?.cancel();
    _raw.close();
    if (!_controller.isClosed) {
      _controller.close();
    }
    _completeDone();
  }

  @override
  InternetAddress get address => _raw.address;

  @override
  InternetAddress get remoteAddress => _raw.remoteAddress;

  @override
  int get port => _raw.port;

  @override
  int get remotePort => _raw.remotePort;

  @override
  bool setOption(SocketOption option, bool enabled) =>
      _raw.setOption(option, enabled);

  @override
  Uint8List getRawOption(RawSocketOption option) => _raw.getRawOption(option);

  @override
  void setRawOption(RawSocketOption option) => _raw.setRawOption(option);
}
