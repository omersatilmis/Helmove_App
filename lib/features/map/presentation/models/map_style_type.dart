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
}
