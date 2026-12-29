import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart' show Color, Colors;
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import '../../../group_ride/presentation/live_ride/rider_marker_factory.dart';
import '../controller/roaming_controller.dart';

/// Gezinti modundaki yakındaki sürücüleri haritaya çizen katman.
///
/// map_page'i şişirmemek için render mantığı burada yaşar; map_page yalnızca
/// [attach], [detach] ve [scheduleRender] çağırır. Live ride'daki
/// güncelle-önce-oluştur deseni uygulanır: var olan annotation'ın sadece
/// geometry/rotation'ı güncellenir, bitmap'ler cache'lidir.
class RoamingMapLayer {
  final RoamingController _controller;

  RoamingMapLayer(this._controller);

  PointAnnotationManager? _avatarManager;
  PointAnnotationManager? _arrowManager;
  final Map<int, PointAnnotation> _avatarAnn = {};
  final Map<int, PointAnnotation> _arrowAnn = {};
  Uint8List? _arrowBitmap;
  bool _renderInFlight = false;
  bool _renderQueued = false;

  /// Gezinti sürücüsü halka rengi — grup sürüşündeki mavi/amber'den ayrışır.
  static const Color _ringColor = Color(0xFF00C853);

  // Avatar/ok bitmap'leri dpr 3'te üretilir; harita üzerinde logical boyut.
  static const double _iconSize = 1 / 3.0;
  static const double _arrowOrbitPx = 30.0;

  bool get isAttached => _avatarManager != null;

  /// Stil yüklendiğinde/annotation manager'lar kurulurken çağrılır.
  /// Stil reload'unda eski referanslar geçersiz olduğundan state sıfırlanır.
  Future<void> attach(MapboxMap mapboxMap) async {
    // Önce oklar (alt katman), sonra avatarlar (üst katman).
    _arrowManager = await mapboxMap.annotations.createPointAnnotationManager();
    await _arrowManager?.setIconRotationAlignment(IconRotationAlignment.MAP);
    _avatarManager = await mapboxMap.annotations.createPointAnnotationManager();
    _avatarAnn.clear();
    _arrowAnn.clear();
    if (_controller.isBroadcasting) scheduleRender();
  }

  void detach() {
    _avatarManager = null;
    _arrowManager = null;
    _avatarAnn.clear();
    _arrowAnn.clear();
  }

  /// Eşzamanlı render'ları serileştirir (annotation manager'da yarış olmasın).
  void scheduleRender() {
    if (_renderInFlight) {
      _renderQueued = true;
      return;
    }
    _renderInFlight = true;
    unawaited(() async {
      try {
        await _render();
      } finally {
        _renderInFlight = false;
        if (_renderQueued) {
          _renderQueued = false;
          scheduleRender();
        }
      }
    }());
  }

  Future<void> _render() async {
    final avatarManager = _avatarManager;
    final arrowManager = _arrowManager;
    if (avatarManager == null || arrowManager == null) return;

    if (!_controller.isBroadcasting) {
      if (_avatarAnn.isNotEmpty || _arrowAnn.isNotEmpty) {
        await avatarManager.deleteAll();
        await arrowManager.deleteAll();
        _avatarAnn.clear();
        _arrowAnn.clear();
      }
      return;
    }

    final riders = _controller.riders;
    final activeIds = riders.map((r) => r.userId).toSet();

    // Ayrılan sürücülerin marker'larını sil.
    final removed = _avatarAnn.keys
        .where((id) => !activeIds.contains(id))
        .toList();
    for (final id in removed) {
      final avatar = _avatarAnn.remove(id);
      if (avatar != null) await avatarManager.delete(avatar);
      final arrow = _arrowAnn.remove(id);
      if (arrow != null) await arrowManager.delete(arrow);
    }

    for (final rider in riders) {
      final point = Point(coordinates: Position(rider.lng, rider.lat));
      final headingDeg = rider.heading ?? 0.0;
      final offset = _arrowOffsetFor(headingDeg);

      final existingAvatar = _avatarAnn[rider.userId];
      if (existingAvatar != null) {
        existingAvatar.geometry = point;
        await avatarManager.update(existingAvatar);
        final existingArrow = _arrowAnn[rider.userId];
        if (existingArrow != null) {
          existingArrow.geometry = point;
          existingArrow.iconRotate = headingDeg;
          existingArrow.iconOffset = offset;
          await arrowManager.update(existingArrow);
        }
        continue;
      }

      // Yeni sürücü — avatar + ok oluştur.
      final avatarBytes = await RiderMarkerFactory.buildAvatar(
        userId: rider.userId,
        photoUrl: rider.profilePictureUrl,
        displayName: rider.displayName,
        ringColor: _ringColor,
      );
      if (!_controller.isBroadcasting || _avatarManager == null) return;

      _arrowBitmap ??= await RiderMarkerFactory.buildArrow(color: _ringColor);
      if (!_controller.isBroadcasting || _avatarManager == null) return;

      final arrow = await arrowManager.create(
        PointAnnotationOptions(
          geometry: point,
          image: _arrowBitmap!,
          iconSize: _iconSize,
          iconRotate: headingDeg,
          iconOffset: offset,
        ),
      );
      _arrowAnn[rider.userId] = arrow;

      final avatar = await avatarManager.create(
        PointAnnotationOptions(
          geometry: point,
          image: avatarBytes,
          iconSize: _iconSize,
          textField: rider.displayName,
          textOffset: [0.0, 1.6],
          textSize: 12.0,
          textColor: Colors.white.toARGB32(),
          textHaloColor: Colors.black.toARGB32(),
          textHaloWidth: 1.4,
          textAnchor: TextAnchor.TOP,
        ),
      );
      _avatarAnn[rider.userId] = avatar;
    }
  }

  /// Heading yönünde avatar çevresine ok yerleştirmek için piksel offset.
  /// Heading 0 = kuzey (yukarı). iconOffset y ekseni aşağı pozitif.
  List<double> _arrowOffsetFor(double headingDeg) {
    final rad = headingDeg * math.pi / 180.0;
    final x = _arrowOrbitPx * math.sin(rad);
    final y = -_arrowOrbitPx * math.cos(rad);
    return [x, y];
  }
}
