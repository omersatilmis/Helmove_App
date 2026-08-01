import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kullanıcının seçtiği harita görünümü. Değeri SharedPreferences'ta
/// (`map.styleType`) saklanır — bkz. [MapPage]'deki `_mapStyleType`.
enum MapStyleType {
  /// Mapbox Standard — fotogerçekçi 3D bina, dinamik ışıklandırma.
  /// Varsayılan: eski `navigation-day/night-v1` stillerinin yerini alır.
  modern,

  /// Mapbox Standard Satellite — uydu görüntüsü + etiketler.
  satellite,

  /// Klasik `navigation-day/night-v1` — turn-by-turn için yüksek kontrast,
  /// az POI, 3D bina kapalı.
  navigation;

  static MapStyleType fromName(String? name) => MapStyleType.values
      .firstWhere((t) => t.name == name, orElse: () => MapStyleType.modern);

  /// SharedPreferences anahtarı — seçim tüm harita yüzeyleri için ortaktır.
  static const String prefsKey = 'map.styleType';

  /// Kullanıcının kayıtlı seçimi; hiç seçim yapılmadıysa [modern].
  static Future<MapStyleType> loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    return MapStyleType.fromName(prefs.getString(prefsKey));
  }

  /// Seçime karşılık gelen Mapbox stil URI'si.
  ///
  /// Yalnızca `navigation` gündüz/gece için ayrı URI kullanır; Standard
  /// stilleri tek URI'dir ve ışık presetiyle değişir.
  String styleUri({required bool isDark}) => switch (this) {
    MapStyleType.modern => 'mapbox://styles/mapbox/standard',
    MapStyleType.satellite => 'mapbox://styles/mapbox/standard-satellite',
    MapStyleType.navigation => isDark
        ? 'mapbox://styles/mapbox/navigation-night-v1'
        : 'mapbox://styles/mapbox/navigation-day-v1',
  };

  /// Standard/Standard-Satellite tek URI kullanır; gündüz/gece görünümü stil
  /// yüklendikten sonra `lightPreset` ile ayarlanır. Bu çağrı yapılmazsa harita
  /// koyu temada bile aydınlık görünür. `navigation` için gereksizdir (ayrı URI).
  Future<void> applyLightPreset(
    MapboxMap map, {
    required bool isDark,
  }) async {
    if (this == MapStyleType.navigation) return;
    try {
      await map.style.setStyleImportConfigProperty(
        'basemap',
        'lightPreset',
        isDark ? 'night' : 'day',
      );
    } catch (_) {
      // Stil henüz "basemap" import'unu yüklememiş olabilir — sessizce geç.
    }
  }
}
