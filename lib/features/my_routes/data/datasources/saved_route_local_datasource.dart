import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/utils/app_logger.dart';

/// ESKİ lokal depo — artık yalnızca tek seferlik lokal→remote taşıma için
/// okunur. Kaynak backend'e (`/api/saved-routes`) geçti; yeni kayıt buraya
/// yazılmaz. Tüm kayıtlar taşınınca key silinir.
class SavedRouteLocalDatasource {
  static const _key = 'helmove.saved_routes';
  final SharedPreferences _prefs;

  SavedRouteLocalDatasource(this._prefs);

  /// Taşınmayı bekleyen eski kayıtlar (ham JSON — legacy şema, String uuid id).
  Future<List<Map<String, dynamic>>> getAllRaw() async {
    final raw = _prefs.getString(_key);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (e) {
      // Bozuk veri — taşınacak bir şey yok say, key'i temizle.
      AppLogger.warning(
        'SavedRouteLocalDatasource: bozuk legacy veri temizlendi: $e',
      );
      await _prefs.remove(_key);
      return [];
    }
  }

  /// Başarıyla taşınan kaydı listeden düşürür (kalanlar sonraki denemede
  /// taşınır — yarıda kesilirse çift kayıt oluşmaz).
  Future<void> removeRaw(String legacyId) async {
    final all = await getAllRaw();
    final remaining = all.where((e) => e['id'] != legacyId).toList();
    if (remaining.isEmpty) {
      await _prefs.remove(_key);
    } else {
      await _prefs.setString(_key, jsonEncode(remaining));
    }
  }
}
