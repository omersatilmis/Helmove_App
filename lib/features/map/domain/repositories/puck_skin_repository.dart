import 'dart:typed_data';

import '../entities/puck_skin.dart';

abstract class PuckSkinRepository {
  /// Aktif katalog + kullanıcının seçimi. Ağ hatasında istisna fırlatır.
  Future<PuckSkinCatalog> getCatalog();

  /// Seçimi backend'e yazar ve yerel olarak da saklar.
  Future<void> selectSkin(PuckSkin skin);

  /// Haritanın kuracağı seçili varyant.
  ///
  /// Katalog alınamazsa son bilinen seçimden minimal bir kayıt üretir (offline
  /// senaryo); o da yoksa null döner ve harita gömülü asset'e düşer.
  Future<PuckSkin?> getSelectedSkin();

  /// 2D puck görselinin PNG byte'ları. Dosya cache'lenmişse ağa çıkılmaz.
  ///
  /// 3D puck için gerekmez — Mapbox modeli `modelUri` üzerinden kendisi indirir.
  Future<Uint8List?> loadPuckBytes(String imageUrl);
}
