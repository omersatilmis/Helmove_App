import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/puck_skin.dart';
import '../../domain/repositories/puck_skin_repository.dart';
import '../api/puck_skins_api.dart';

class PuckSkinRepositoryImpl implements PuckSkinRepository {
  /// Son seçilen puck — katalog çekilemediğinde (offline) haritanın doğru
  /// varyantı kurabilmesi için saklanır.
  static const _prefsKeyKey = 'puck_skin_key';
  static const _prefsNameKey = 'puck_skin_name';
  static const _prefsImageUrlKey = 'puck_skin_image_url';
  static const _prefsModelUrlKey = 'puck_skin_model_url';
  static const _prefsModelScaleKey = 'puck_skin_model_scale';

  final PuckSkinsApi _api;
  final BaseCacheManager _cacheManager;

  PuckSkinRepositoryImpl(this._api, {BaseCacheManager? cacheManager})
    : _cacheManager = cacheManager ?? DefaultCacheManager();

  @override
  Future<PuckSkinCatalog> getCatalog() async {
    final result = await _api.getCatalog();

    return PuckSkinCatalog(
      skins: result.skins.map((m) => m.toEntity()).toList(),
      selectedKey: result.selectedKey,
    );
  }

  @override
  Future<void> selectSkin(PuckSkin skin) async {
    await _api.updateSelection(skin.key);
    await _rememberSelection(skin);

    // Seçim anında haritada görünsün diye dosyayı şimdiden indir.
    // 3D modeli Mapbox kendisi indirdiği için yalnızca 2D görsel ön yüklenir.
    try {
      if (skin.imageUrl.isNotEmpty) {
        await _cacheManager.getSingleFile(skin.imageUrl);
      }
    } catch (e) {
      debugPrint('[PuckSkin] Seçilen puck önden indirilemedi: $e');
    }
  }

  @override
  Future<PuckSkin?> getSelectedSkin() async {
    // 1) Taze katalog — admin panelde görsel/model değişmişse burada yakalanır.
    try {
      final catalog = await getCatalog();
      final selected = catalog.selected;

      if (selected != null) {
        await _rememberSelection(selected);
        return selected;
      }
    } catch (e) {
      debugPrint('[PuckSkin] Katalog alınamadı, son seçime düşülüyor: $e');
    }

    // 2) Offline: son seçimden minimal bir kayıt kur.
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = prefs.getString(_prefsKeyKey);
      final imageUrl = prefs.getString(_prefsImageUrlKey);

      if (key != null && imageUrl != null && imageUrl.isNotEmpty) {
        return PuckSkin(
          key: key,
          name: prefs.getString(_prefsNameKey) ?? '',
          imageUrl: imageUrl,
          previewImageUrl: imageUrl,
          modelUrl: prefs.getString(_prefsModelUrlKey),
          modelScale: prefs.getDouble(_prefsModelScaleKey),
          isSelected: true,
        );
      }
    } catch (e) {
      debugPrint('[PuckSkin] Son seçim okunamadı: $e');
    }

    return null;
  }

  @override
  Future<Uint8List?> loadPuckBytes(String imageUrl) async {
    if (imageUrl.isEmpty) return null;

    try {
      final file = await _cacheManager.getSingleFile(imageUrl);
      return await file.readAsBytes();
    } catch (e) {
      debugPrint('[PuckSkin] Puck görseli okunamadı ($imageUrl): $e');
      return null;
    }
  }

  Future<void> _rememberSelection(PuckSkin skin) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKeyKey, skin.key);
      await prefs.setString(_prefsNameKey, skin.name);
      await prefs.setString(_prefsImageUrlKey, skin.imageUrl);

      if (skin.modelUrl != null && skin.modelUrl!.isNotEmpty) {
        await prefs.setString(_prefsModelUrlKey, skin.modelUrl!);
      } else {
        await prefs.remove(_prefsModelUrlKey);
      }

      if (skin.modelScale != null) {
        await prefs.setDouble(_prefsModelScaleKey, skin.modelScale!);
      } else {
        await prefs.remove(_prefsModelScaleKey);
      }
    } catch (e) {
      debugPrint('[PuckSkin] Seçim yerel olarak saklanamadı: $e');
    }
  }
}
