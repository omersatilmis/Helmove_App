import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/services/models/roam_payloads.dart';
import '../entities/roam_settings.dart';

abstract class RoamingRepository {
  /// Yakındaki gezinti modundaki sürücüler (reconnect/ilk açılış snapshot'ı;
  /// SignalR'dan bağımsız REST yolu). Konumlar sunucu tarafında snap'lidir.
  Future<Either<Failure, List<RoamRiderPayload>>> fetchNearby({
    required double lat,
    required double lng,
    double radiusKm,
  });

  /// Kalıcı gezinti ayarlarını okur.
  Future<Either<Failure, RoamSettings>> getSettings();

  /// Kalıcı gezinti ayarlarını günceller.
  Future<Either<Failure, RoamSettings>> updateSettings(RoamSettings settings);
}
