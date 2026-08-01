import 'package:dio/dio.dart';
import 'package:helmove/core/error/error_handler.dart';
import 'package:helmove/features/map/presentation/models/route_plan_result.dart';

/// Var olan bir grup turuna rota atar (yalnızca organizatör).
///
/// Ayrı bir uç kullanılmasının sebebi: tam güncelleme ucu
/// (`PUT /api/GroupRide/{id}`) başlık, açıklama ve tarih gibi alanları
/// koşulsuz ezer — eksik bir payload turun bilgilerini siler.
/// `PUT /api/GroupRide/{id}/route` yalnızca rota alanlarına dokunur.
class GroupRideRouteApi {
  final Dio _dio;

  GroupRideRouteApi(this._dio);

  Future<void> setRoute(int rideId, RoutePlanResult plan) async {
    try {
      await _dio.put(
        '/api/GroupRide/$rideId/route',
        data: {
          'routeGeometry': plan.routeGeometry,
          'routeProfile': plan.profile,
          'routeDistanceMeters': plan.distanceMeters,
          'routeDurationSeconds': plan.durationSeconds,
          'startLatitude': plan.startLat,
          'startLongitude': plan.startLng,
          'startLocation': plan.startLabel,
          'endLatitude': plan.endLat,
          'endLongitude': plan.endLng,
          'endLocation': plan.endLabel,
          'routeWaypoints': plan.stops
              .map((s) => {'lat': s.lat, 'lng': s.lng, 'name': s.label})
              .toList(),
        },
      );
    } on DioException catch (e) {
      ErrorHandler.handleApiError(e);
    }
  }
}
