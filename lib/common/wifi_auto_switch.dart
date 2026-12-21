/// Configuration and policy primitives for the optional home-network switch.
///
/// Kept independent from platform and provider APIs so matching and transition
/// decisions can be tested without starting Android services.
/// Configuration values are serialized independently of subscription profiles.
const String defaultHomeNetworkSsid = 'CJ-Home';
const String defaultHomeLanProxyGroup = 'Home-LAN';
const String defaultHomeLanDirectOutbound = 'DIRECT';
const String defaultHomeLanWireGuardOutbound = 'Home-WG';
const String defaultHomeLanCidr = '192.168.88.0/24';

class HomeNetworkConfig {
  const HomeNetworkConfig({
    this.enabled = false,
    this.homeSsids = const [defaultHomeNetworkSsid],
    this.lanCidrs = const [defaultHomeLanCidr],
    this.proxyGroup = defaultHomeLanProxyGroup,
    this.homeProxy = defaultHomeLanDirectOutbound,
    this.awayProxy = defaultHomeLanWireGuardOutbound,
  });

  final bool enabled;
  final List<String> homeSsids;
  final List<String> lanCidrs;
  final String proxyGroup;
  final String homeProxy;
  final String awayProxy;

  HomeNetworkConfig copyWith({
    bool? enabled,
    List<String>? homeSsids,
    List<String>? lanCidrs,
    String? proxyGroup,
    String? homeProxy,
    String? awayProxy,
  }) => HomeNetworkConfig(
    enabled: enabled ?? this.enabled,
    homeSsids: homeSsids ?? this.homeSsids,
    lanCidrs: lanCidrs ?? this.lanCidrs,
    proxyGroup: proxyGroup ?? this.proxyGroup,
    homeProxy: homeProxy ?? this.homeProxy,
    awayProxy: awayProxy ?? this.awayProxy,
  );

  Map<String, Object?> toJson() => {
    'enabled': enabled,
    'home-ssids': homeSsids,
    'lan-cidrs': lanCidrs,
    'proxy-group': proxyGroup,
    'home-proxy': homeProxy,
    'away-proxy': awayProxy,
  };

  factory HomeNetworkConfig.fromJson(Map<String, Object?> json) {
    List<String> strings(Object? value, List<String> fallback) {
      if (value is! List) return fallback;
      final result = value
          .whereType<String>()
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList();
      return result.isEmpty ? fallback : result;
    }

    String name(String key, String fallback) =>
        json[key] is String && (json[key] as String).trim().isNotEmpty
        ? (json[key] as String).trim()
        : fallback;

    return HomeNetworkConfig(
      enabled: json['enabled'] is bool ? json['enabled'] as bool : false,
      homeSsids: strings(json['home-ssids'], const [defaultHomeNetworkSsid]),
      lanCidrs: strings(json['lan-cidrs'], const [defaultHomeLanCidr]),
      proxyGroup: name('proxy-group', defaultHomeLanProxyGroup),
      homeProxy: name('home-proxy', defaultHomeLanDirectOutbound),
      awayProxy: name('away-proxy', defaultHomeLanWireGuardOutbound),
    );
  }
}

enum HomeNetworkMode {
  /// SSID could not be read. Keep the last applied selection.
  unknown,
  home,
  away,
}

enum HomeNetworkOutbound { direct, wireGuard }

/// Null/blank/placeholder SSIDs are unknown, not away: Android may hide SSID.
HomeNetworkMode homeNetworkModeOf({
  required String? ssid,
  required List<String> homeSsids,
}) {
  final normalized = ssid?.trim();
  if (normalized == null ||
      normalized.isEmpty ||
      normalized == '<unknown ssid>' ||
      normalized == '0x') {
    return HomeNetworkMode.unknown;
  }
  return homeSsids.any((item) => item.trim() == normalized)
      ? HomeNetworkMode.home
      : HomeNetworkMode.away;
}

/// Compatibility helper for callers that have a single configured SSID.
HomeNetworkMode homeNetworkModeForSsid({
  required String? ssid,
  required String homeSsid,
}) => homeNetworkModeOf(ssid: ssid, homeSsids: [homeSsid]);

/// Returns null when no switch should be made (unknown SSID).
HomeNetworkOutbound? homeNetworkOutboundOf(HomeNetworkMode mode) {
  return switch (mode) {
    HomeNetworkMode.home => HomeNetworkOutbound.direct,
    HomeNetworkMode.away => HomeNetworkOutbound.wireGuard,
    HomeNetworkMode.unknown => null,
  };
}

String? homeNetworkProxyOf(HomeNetworkMode mode, HomeNetworkConfig config) =>
    switch (mode) {
      HomeNetworkMode.home => config.homeProxy,
      HomeNetworkMode.away => config.awayProxy,
      HomeNetworkMode.unknown => null,
    };

/// Avoids repeating Core API calls for the same selected outbound.
class HomeNetworkTransitionGuard {
  String? _lastApplied;

  String? get lastApplied => _lastApplied;

  bool shouldApply(String? next) {
    if (next == null || next == _lastApplied) return false;
    _lastApplied = next;
    return true;
  }

  void reset() {
    _lastApplied = null;
  }
}
