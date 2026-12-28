import 'dart:io';

/// Resolves a hostname to a list of IP addresses.
abstract interface class AddressResolver {
  Future<List<InternetAddress>> lookup(String host);
}

/// Default [AddressResolver] backed by `dart:io` [InternetAddress.lookup].
final class SystemAddressResolver implements AddressResolver {
  const SystemAddressResolver();

  @override
  Future<List<InternetAddress>> lookup(String host) {
    return InternetAddress.lookup(host, type: InternetAddressType.any);
  }
}
