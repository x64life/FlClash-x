part of '../action.dart';

class _HomeNetworkServiceListener extends ServiceListener {
  _HomeNetworkServiceListener(this.ref);

  final Ref ref;
  final HomeNetworkTransitionGuard _guard = HomeNetworkTransitionGuard();
  String _transport = 'unknown';
  String? _ssid;

  @override
  void onNetworkChanged(String transport, String? ssid) {
    _transport = transport;
    _ssid = ssid;
    ref.read(currentSSIDProvider.notifier).value = ssid;
    applyCurrent();
  }

  void applyCurrent() {
    final config = ref.read(homeNetworkConfigProvider);
    if (!config.enabled) return;
    final mode = switch (_transport) {
      'wifi' => homeNetworkModeOf(ssid: _ssid, homeSsids: config.homeSsids),
      'cellular' || 'other' => HomeNetworkMode.away,
      _ => HomeNetworkMode.unknown,
    };
    final outbound = homeNetworkProxyOf(mode, config);
    final groupExists = ref
        .read(groupsProvider)
        .any((group) => group.name == config.proxyGroup);
    if (outbound == null ||
        !groupExists ||
        !_guard.shouldApply('${config.proxyGroup}:$outbound')) {
      return;
    }
    unawaited(
      ref
          .read(proxiesActionProvider.notifier)
          .changeProxy(groupName: config.proxyGroup, proxyName: outbound),
    );
  }
}
