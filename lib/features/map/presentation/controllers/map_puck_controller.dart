import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Uint8List, rootBundle;
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import '../../../../core/di/injection_container.dart';
import '../../domain/entities/puck_skin.dart';
import '../../domain/repositories/puck_skin_repository.dart';

/// Harita üzerindeki 2D / 3D motosiklet konum puck'ını yöneten controller.
class MapPuckController {
  /// Öncelik sırası: kullanıcının backend kataloğundan seçtiği varyant →
  /// gömülü asset → Material `two_wheeler` glyph'i.
  /// Görsel yukarı (kuzey) bakmalı — Mapbox heading'e göre döndürür.
  static const String _motorPuckAsset = 'assets/icons/ic_motor_puck.png';

  /// 3D modelin haritadaki büyüklüğü (ModelScaleMode.VIEWPORT).
  static const double _defaultPuckModelScale = 50;

  /// Puck görselinin en uzun kenarı bu piksele küçültülür.
  static const int _puckTargetPx = 120;

  /// Ayarlar sheet'inde seçili varyantın adını göstermek için tutulur.
  PuckSkin? selectedSkin;

  Future<void> setupMotorcyclePuck(
    MapboxMap? mapboxMap, {
    ValueChanged<PuckSkin>? onSkinResolved,
  }) async {
    if (mapboxMap == null) return;
    try {
      // Seçili varyantı katalogdan (offline'da son seçimden) al.
      final skin =
          selectedSkin ?? await sl<PuckSkinRepository>().getSelectedSkin();
      if (skin != null && selectedSkin?.key != skin.key) {
        selectedSkin = skin;
        onSkinResolved?.call(skin);
      }

      final modelUrl = skin?.modelUrl;
      final locationPuck = (modelUrl != null && modelUrl.isNotEmpty)
          ? await _buildModelPuck(modelUrl, skin!.modelScale)
          : await _build2DPuck(skin);

      if (locationPuck == null) return;

      await mapboxMap.location.updateSettings(
        LocationComponentSettings(
          enabled: true,
          pulsingEnabled: false,
          showAccuracyRing: false,
          // Cihaz pusulası ile motor ikonu telefonun baktığı yöne döner.
          puckBearingEnabled: true,
          puckBearing: PuckBearing.HEADING,
          locationPuck: locationPuck,
        ),
      );
    } catch (e) {
      debugPrint('Motorcycle puck error: $e');
    }
  }

  /// glTF model puck'ı. Mapbox modeli `modelUri`'den kendisi indirir, byte
  /// yüklemesine gerek yoktur.
  Future<LocationPuck> _buildModelPuck(
    String modelUrl,
    double? modelScale,
  ) async {
    final scale = modelScale ?? _defaultPuckModelScale;

    return LocationPuck(
      locationPuck3D: LocationPuck3D(
        modelUri: modelUrl,
        modelScale: [scale, scale, scale],
        // Modeller uzun kenarı 1 birim olacak şekilde normalize edildiğinden
        // ekranda sabit boyutta kalması için VIEWPORT kullanılıyor; MAP modunda
        // uzaklaşınca puck kaybolurdu.
        modelScaleMode: ModelScaleMode.VIEWPORT,
        modelRotation: [0, 0, 0],
        // Gölge düşük seviye cihazlarda kare düşürüyor.
        modelCastShadows: false,
        modelReceiveShadows: false,
      ),
    );
  }

  /// Klasik 2D puck — modeli olmayan varyantlar ve tüm fallback yolları için.
  Future<LocationPuck?> _build2DPuck(PuckSkin? skin) async {
    final puckBytes = await _loadPuckBytes(skin);
    if (puckBytes == null) return null;

    // Şeffaf topImage → Mapbox'ın varsayılan mavi noktasını gizler.
    final transparent = await _transparentPng();

    return LocationPuck(
      locationPuck2D: LocationPuck2D(
        // bearingImage → heading'e göre döner; topImage şeffaf → mavi nokta yok.
        bearingImage: puckBytes,
        topImage: transparent,
      ),
    );
  }

  Future<Uint8List?> _loadPuckBytes(PuckSkin? skin) async {
    // 1) Kullanıcının seçtiği varyantın görseli — indirilen dosya cache'lenir.
    try {
      if (skin != null && skin.imageUrl.isNotEmpty) {
        final remoteBytes = await sl<PuckSkinRepository>().loadPuckBytes(
          skin.imageUrl,
        );
        if (remoteBytes != null) {
          return await _resizePng(remoteBytes, _puckTargetPx);
        }
      }
    } catch (e) {
      debugPrint('Puck skin yüklenemedi, asset kullanılıyor: $e');
    }

    // 2) Gömülü asset — tasarım motor görseli (PNG, şeffaf, yukarı bakan).
    try {
      final data = await rootBundle.load(_motorPuckAsset);
      final raw = data.buffer.asUint8List();
      return await _resizePng(raw, _puckTargetPx);
    } catch (_) {
      // Asset henüz eklenmemiş — glyph fallback'e düş.
    }
    // 3) Son çare: Material two_wheeler glyph'ini PNG bitmap'e çiz.
    try {
      const size = 72.0;
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder, const Rect.fromLTWH(0, 0, size, size));
      final textPainter = TextPainter(textDirection: ui.TextDirection.ltr)
        ..text = TextSpan(
          text: String.fromCharCode(Icons.two_wheeler.codePoint),
          style: TextStyle(
            inherit: false,
            color: const Color(0xFF1565C0),
            fontSize: size * 0.85,
            fontFamily: Icons.two_wheeler.fontFamily,
          ),
        )
        ..layout();
      textPainter.paint(
        canvas,
        Offset((size - textPainter.width) / 2, (size - textPainter.height) / 2),
      );
      final picture = recorder.endRecording();
      final image = await picture.toImage(size.toInt(), size.toInt());
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return byteData?.buffer.asUint8List();
    } catch (e) {
      debugPrint('Puck glyph fallback error: $e');
      return null;
    }
  }

  /// Tamamen şeffaf küçük PNG — varsayılan puck noktasını gizlemek için.
  Future<Uint8List> _transparentPng() async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder, const Rect.fromLTWH(0, 0, 4, 4));
    final picture = recorder.endRecording();
    final image = await picture.toImage(4, 4);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return byteData!.buffer.asUint8List();
  }

  /// PNG byte'larını en uzun kenar [maxSide] olacak şekilde orantılı küçültür.
  Future<Uint8List> _resizePng(Uint8List src, int maxSide) async {
    final codec = await ui.instantiateImageCodec(src);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final w = image.width;
    final h = image.height;
    final longest = w > h ? w : h;
    if (longest <= maxSide) {
      image.dispose();
      return src; // zaten yeterince küçük
    }
    final scale = maxSide / longest;
    final targetW = (w * scale).round();
    final targetH = (h * scale).round();
    image.dispose();

    final scaledCodec = await ui.instantiateImageCodec(
      src,
      targetWidth: targetW,
      targetHeight: targetH,
    );
    final scaledFrame = await scaledCodec.getNextFrame();
    final scaledImage = scaledFrame.image;
    final byteData = await scaledImage.toByteData(
      format: ui.ImageByteFormat.png,
    );
    scaledImage.dispose();
    return byteData?.buffer.asUint8List() ?? src;
  }
}
