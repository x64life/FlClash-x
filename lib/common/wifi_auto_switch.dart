/// Policy primitives for the optional home-network proxy auto switch.
///
/// This file deliberately contains no platform or provider dependencies so the
/// matching and transition decisions can be unit-tested independently.
const String homeLanProxyGroup = 'Home-LAN';
const String homeLanDirectOutbound = 'DIRECT';
const String homeLanWireGuardOutbound = 'Home-WG';
const String homeLanCidr = '192.168.88.0/24';

enum HomeNetworkMode {
  /// SSID could not be read. Keep the last applied selection.
  unknown,

  /// The configured home SSID is connected.
  home,

  /// A different Wi-Fi network is connected.
  away,
}

enum HomeNetworkOutbound { direct, wireGuard }

/// Maps an SSID to a safe network state. Null/blank/placeholder SSIDs are
/// unknown, not away: Android may hide SSID when location permission is absent.
HomeNetworkMode homeNetworkModeOf({
  required String? ssid,
  required String homeSsid,
}) {
  final normalized = ssid?.trim();
  if (normalized == null ||
      normalized.isEmpty ||
      normalized == '<unknown ssid>' ||
      normalized == '0x') {
    return HomeNetworkMode.unknown;
  }
  return normalized == homeSsid.trim()
      ? HomeNetworkMode.home
      : HomeNetworkMode.away;
}

/// Returns null when no switch should be made (unknown SSID).
HomeNetworkOutbound? homeNetworkOutboundOf(HomeNetworkMode mode) {
  return switch (mode) {
    HomeNetworkMode.home => HomeNetworkOutbound.direct,
    HomeNetworkMode.away => HomeNetworkOutbound.wireGuard,
    HomeNetworkMode.unknown => null,
  };
}

/// A small transition guard used to avoid repeating Core API calls when the
/// network callback reports the same SSID more than once.
class HomeNetworkTransitionGuard {
  HomeNetworkOutbound? _lastApplied;

  HomeNetworkOutbound? get lastApplied => _lastApplied;

  bool shouldApply(HomeNetworkOutbound? next) {
    if (next == null || next == _lastApplied) return false;
    _lastApplied = next;
    return true;
  }

  void reset() {
    _lastApplied = null;
  }
}
