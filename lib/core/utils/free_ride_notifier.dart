import 'package:flutter/foundation.dart';

/// Rotalar sayfasındaki "Sürüşe Başla" FAB'ı ile harita sekmesi arasındaki
/// köprü. FAB true yapar + haritaya geçilir; MapPage bunu görüp serbest sürüş
/// kaydını (MapStartFreeRide) başlatır ve değeri sıfırlar.
final ValueNotifier<bool> freeRideRequestNotifier = ValueNotifier(false);
