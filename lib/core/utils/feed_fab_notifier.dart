import 'package:flutter/foundation.dart';

/// Ana feed sayfasındaki scroll durumuna göre FAB'ın gösterilip gizleneceğini
/// dış Scaffold'a (BottomBarWrapper) bildiren global notifier.
final ValueNotifier<bool> feedFabVisibleNotifier = ValueNotifier(true);
