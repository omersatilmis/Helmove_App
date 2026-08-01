import 'package:helmove/features/routes/domain/entities/shared_route_entity.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// [RouteType] için aktif dile göre ekran etiketi.
///
/// Etiket entity'de tutulmaz; domain katmanı çeviriden habersiz kalır.
extension RouteTypeL10n on RouteType {
  String label(AppLocalizations l10n) => switch (this) {
    RouteType.forest => l10n.routeTypeForest,
    RouteType.slope => l10n.routeTypeSlope,
    RouteType.mountain => l10n.routeTypeMountain,
    RouteType.city => l10n.routeTypeCity,
    RouteType.speed => l10n.routeTypeSpeed,
  };
}
