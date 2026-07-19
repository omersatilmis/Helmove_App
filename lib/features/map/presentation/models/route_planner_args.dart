import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'package:helmove/features/map/domain/entities/location_entity.dart';

/// [Rota Planlayıcı] giriş argümanları.
///
/// MapPage'i "planlama modunda" açar. Verilen [start]/[end]/[stops] varsa
/// harita açılır açılmaz o rota yüklenir (mevcut plan düzenleniyorsa). Hepsi
/// opsiyonel: boşsa organizatör başlangıç/hedefi haritada kendisi seçer.
///
/// Aynı sınıf `mapRoutePreloadNotifier` köprüsüyle planlama moduna GİRMEDEN
/// harita sekmesine rota yüklemek için de kullanılır (Rotalarım → "Haritada
/// Aç", grup sürüşü → "Haritada Göster").
class RoutePlannerArgs {
  final LocationEntity? start;
  final LocationEntity? end;
  final List<LocationEntity> stops;

  /// Kullanıcıya görünmeyen güzergâh kısıtı — önceden çizilmiş bir rotanın
  /// (örn. grup sürüşünün) geometrisinden örneklenen ara noktalar.
  /// Bkz. `MapState.routeCorridor`.
  final List<Point> corridor;

  const RoutePlannerArgs({
    this.start,
    this.end,
    this.stops = const [],
    this.corridor = const [],
  });
}
