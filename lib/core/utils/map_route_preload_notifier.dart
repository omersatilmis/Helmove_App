import 'package:flutter/foundation.dart';

import 'package:helmove/features/map/presentation/models/route_planner_args.dart';

/// Rotalarım ("Haritada Aç") gibi yerlerden harita sekmesine start/end/stops
/// önceden dolu geçmek için köprü — [freeRideRequestNotifier] ile aynı desen.
/// Üretici değeri set edip `context.go('/map')` çağırır; MapPage normal
/// modda (planlama değil) bunu görüp [MapSharedRouteLoaded] dispatch eder ve
/// değeri null'a çeker. Planlama moduna hiç girilmez — bu yüzden alttaki
/// gerçek "Başlat" butonu görünür kalır.
final ValueNotifier<RoutePlannerArgs?> mapRoutePreloadNotifier =
    ValueNotifier(null);
