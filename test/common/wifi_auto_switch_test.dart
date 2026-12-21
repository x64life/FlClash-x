import 'package:fl_clash/common/wifi_auto_switch.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('homeNetworkModeOf', () {
    test('matches the configured home SSID', () {
      expect(
        homeNetworkModeOf(ssid: 'CJ-Home', homeSsid: 'CJ-Home'),
        HomeNetworkMode.home,
      );
    });

    test('trims SSID whitespace', () {
      expect(
        homeNetworkModeOf(ssid: ' CJ-Home ', homeSsid: 'CJ-Home'),
        HomeNetworkMode.home,
      );
    });

    test('treats another Wi-Fi as away', () {
      expect(
        homeNetworkModeOf(ssid: 'Office-WiFi', homeSsid: 'CJ-Home'),
        HomeNetworkMode.away,
      );
    });

    test('does not treat an unreadable SSID as away', () {
      for (final ssid in <String?>[null, '', '   ', '<unknown ssid>', '0x']) {
        expect(
          homeNetworkModeOf(ssid: ssid, homeSsid: 'CJ-Home'),
          HomeNetworkMode.unknown,
        );
      }
    });
  });

  group('homeNetworkOutboundOf', () {
    test('selects DIRECT at home', () {
      expect(
        homeNetworkOutboundOf(HomeNetworkMode.home),
        HomeNetworkOutbound.direct,
      );
    });

    test('selects WireGuard away from home', () {
      expect(
        homeNetworkOutboundOf(HomeNetworkMode.away),
        HomeNetworkOutbound.wireGuard,
      );
    });

    test('keeps the last selection when SSID is unknown', () {
      expect(homeNetworkOutboundOf(HomeNetworkMode.unknown), isNull);
    });
  });

  group('HomeNetworkTransitionGuard', () {
    test('applies only changed, known selections', () {
      final guard = HomeNetworkTransitionGuard();

      expect(guard.shouldApply(null), isFalse);
      expect(guard.shouldApply(HomeNetworkOutbound.direct), isTrue);
      expect(guard.shouldApply(HomeNetworkOutbound.direct), isFalse);
      expect(guard.shouldApply(HomeNetworkOutbound.wireGuard), isTrue);
      expect(guard.lastApplied, HomeNetworkOutbound.wireGuard);
    });

    test('reset allows the current selection to be applied again', () {
      final guard = HomeNetworkTransitionGuard()
        ..shouldApply(HomeNetworkOutbound.direct);

      guard.reset();

      expect(guard.lastApplied, isNull);
      expect(guard.shouldApply(HomeNetworkOutbound.direct), isTrue);
    });
  });
}
