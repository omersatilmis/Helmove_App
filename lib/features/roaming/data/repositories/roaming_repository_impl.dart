import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/services/models/roam_payloads.dart';
import '../../domain/entities/roam_settings.dart';
import '../../domain/repositories/roaming_repository.dart';
import '../api/roaming_api.dart';
import '../models/roam_settings_model.dart';
import 'package:helmove/core/error/error_handler.dart';

class RoamingRepositoryImpl implements RoamingRepository {
  final RoamingApi _api;

  RoamingRepositoryImpl(this._api);

  @override
  Future<Either<Failure, List<RoamRiderPayload>>> fetchNearby({
    required double lat,
    required double lng,
    double radiusKm = 10,
  }) async {
    try {
      final riders = await _api.fetchNearby(
        lat: lat,
        lng: lng,
        radiusKm: radiusKm,
      );
      return Right(riders);
    } catch (e) {
      return Left(ServerFailure.from(ErrorHandler.asAppException(e)));
    }
  }

  @override
  Future<Either<Failure, RoamSettings>> getSettings() async {
    try {
      return Right(await _api.getSettings());
    } catch (e) {
      return Left(ServerFailure.from(ErrorHandler.asAppException(e)));
    }
  }

  @override
  Future<Either<Failure, RoamSettings>> updateSettings(
    RoamSettings settings,
  ) async {
    try {
      return Right(
        await _api.updateSettings(RoamSettingsModel.fromEntity(settings)),
      );
    } catch (e) {
      return Left(ServerFailure.from(ErrorHandler.asAppException(e)));
    }
  }
}
