import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quish_engine/quish_engine.dart';

import '../../net/resolver.dart';
import '../../net/safe_http_transport.dart';
import 'expansion_service.dart';

/// Overridable in tests with a fake [HttpTransport].
final httpTransportProvider = Provider<HttpTransport>((ref) {
  return SafeHttpTransport();
});

/// Overridable in tests with a fake [AddressResolver].
final addressResolverProvider = Provider<AddressResolver>((ref) {
  return SystemAddressResolver();
});

/// Factory for [ExpansionService] bound to the current [httpTransportProvider]
/// and [addressResolverProvider].
final expansionServiceFactoryProvider =
    Provider<ExpansionService Function(bool Function() isEnabled)>((ref) {
      final transport = ref.watch(httpTransportProvider);
      final resolver = ref.watch(addressResolverProvider);
      final engine = QuishEngine();
      return (isEnabled) => ExpansionService(
        netClient: SafeNetClient(transport: transport, resolver: resolver),
        engine: engine,
        isEnabled: isEnabled,
      );
    });
