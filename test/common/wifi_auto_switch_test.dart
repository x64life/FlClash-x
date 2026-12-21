import 'package:fl_clash/common/wifi_auto_switch.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HomeNetworkConfig', () {
    test('uses backward-compatible defaults', () {
      const config = HomeNetworkConfig();
      expect(config.homeSsids, ['CJ-Home']);
      expect(config.lanCidrs, ['192.168.88.0/24']);
      expect(config.proxyGroup, 'Home-LAN');
      expect(config.homeProxy, 'DIRECT');
      expect(config.awayProxy, 'Home-WG');
    });

    test('reads customized names, SSIDs and CIDRs', () {
      final config = HomeNetworkConfig.fromJson({
        'enabled': true,
        'home-ssids': ['MyHome', 'MyHome-5G'],
        'lan-cidrs': ['10.10.0.0/16'],
        'proxy-group': '家庭网络',
        'home-proxy': 'DIRECT',
        'away-proxy': 'WireGuard',
      });
      expect(config.homeSsids, ['MyHome', 'MyHome-5G']);
      expect(config.lanCidrs, ['10.10.0.0/16']);
      expect(config.proxyGroup, '家庭网络');
      expect(config.awayProxy, 'WireGuard');
    });

    test('falls back for invalid or empty values', () {
      final config = HomeNetworkConfig.fromJson({
        'home-ssids': [' ', 1],
        'lan-cidrs': [],
        'proxy-group': '',
      });
      expect(config.homeSsids, ['CJ-Home']);
      expect(config.lanCidrs, ['192.168.88.0/24']);
      expect(config.proxyGroup, 'Home-LAN');
    });
  });

  group('homeNetworkModeOf', () {
    test('matches any configured home SSID', () {
      expect(
        homeNetworkModeOf(
          ssid: 'MyHome-5G',
          homeSsids: const ['MyHome', 'MyHome-5G'],
        ),
        HomeNetworkMode.home,
      );
    });

    test('trims SSID whitespace', () {
      expect(
        homeNetworkModeOf(ssid: ' MyHome ', homeSsids: const ['MyHome']),
        HomeNetworkMode.home,
      );
    });

    test('treats another Wi-Fi as away', () {
      expect(
        homeNetworkModeOf(ssid: 'Office-WiFi', homeSsids: const ['MyHome']),
        HomeNetworkMode.away,
      );
    });

    test('does not treat an unreadable SSID as away', () {
      for (final ssid in <String?>[null, '', '   ', '<unknown ssid>', '0x']) {
        expect(
          homeNetworkModeOf(ssid: ssid, homeSsids: const ['MyHome']),
          HomeNetworkMode.unknown,
        );
      }
    });
  });

  group('homeNetworkProxyOf', () {
    const config = HomeNetworkConfig(
      homeProxy: 'LOCAL',
      awayProxy: 'VPN-OUT',
    );

    test('uses configured home and away outbound names', () {
      expect(
        homeNetworkProxyOf(HomeNetworkMode.home, config),
        'LOCAL',
      );
      expect(
        homeNetworkProxyOf(HomeNetworkMode.away, config),
        'VPN-OUT',
      );
    });

    test('keeps the last selection when SSID is unknown', () {
      expect(homeNetworkProxyOf(HomeNetworkMode.unknown, config), isNull);
    });
  });

  group('HomeNetworkTransitionGuard', () {
    test('applies only changed, known selections', () {
      final guard = HomeNetworkTransitionGuard();

      expect(guard.shouldApply(null), isFalse);
      expect(guard.shouldApply('DIRECT'), isTrue);
      expect(guard.shouldApply('DIRECT'), isFalse);
      expect(guard.shouldApply('Home-WG'), isTrue);
      expect(guard.lastApplied, 'Home-WG');
    });

    test('reset allows the current selection to be applied again', () {
      final guard = HomeNetworkTransitionGuard()
        ..shouldApply('DIRECT');

      guard.reset();

      expect(guard.lastApplied, isNull);
      expect(guard.shouldApply('DIRECT'), isTrue);
    });
  });
}
