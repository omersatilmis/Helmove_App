import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' show Point;

import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/features/share_card/domain/share_card_data.dart';
import 'package:helmove/features/share_card/domain/share_card_options.dart';
import 'package:helmove/l10n/app_localizations.dart';
import 'route_trace_painter.dart';

/// Instagram'da paylaşılan kartın kendisi: **rota izi + istatistikler +
/// HELMOVE**. Kullanıcı adı, tarih ve rota başlığı bilinçli olarak yok —
/// görsel, kullanıcının kendi story'sinin üstüne binen bir katman.
///
/// Üç stil:
/// - [ShareCardStyle.transparent]: arka plan YOK, içeriğe kırpılmış sticker.
///   Instagram'da kullanıcı kendi fotoğrafının üstüne yerleştirir. Metin ve iz,
///   zemin yerine **gölgeyle** okunur kılınır.
/// - [ShareCardStyle.brand] / [ShareCardStyle.photo]: tek başına paylaşılan
///   zeminli kart (Story 9:16 veya Gönderi 4:5).
///
/// Her zaman gerçek çıktı boyutunda layout edilir; ekranda `FittedBox` ile
/// küçültülür, capture (`pixelRatio: 1`) birebir aynı görseli verir.
/// Ağdan gelen fotoğraf capture'dan önce `precacheImage` ile yüklenmelidir.
class ShareCardCanvas extends StatelessWidget {
  final ShareCardData data;

  /// [prepareTrace] ile hazırlanmış iz — her rebuild'de yeniden hesaplanmamalı.
  final List<Point> trace;

  final ShareCardStyle style;
  final ShareCardFormat format;
  final ImageProvider? photo;

  const ShareCardCanvas({
    super.key,
    required this.data,
    required this.trace,
    required this.style,
    required this.format,
    this.photo,
  });

  bool get _isTransparent => style.isTransparent;
  bool get _isPhoto => style == ShareCardStyle.photo && photo != null;

  /// Şeffaf ve fotoğraflı zeminde iz/metin, bilinmeyen bir görüntünün üstüne
  /// düşer → koyu kontur ve gölge gerekir, marka halosu çizilmez.
  bool get _needsContrast => _isTransparent || _isPhoto;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final m = _CardMetrics.of(style, format);

    final content = Padding(
      padding: EdgeInsets.fromLTRB(m.padH, m.padTop, m.padH, m.padBottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        // Sticker içeriğe göre kırpılır; zeminli kart sabit yüksekliği doldurur.
        mainAxisSize: _isTransparent ? MainAxisSize.min : MainAxisSize.max,
        children: [
          if (_isTransparent)
            SizedBox(height: m.traceHeight, child: _traceArea(m))
          else
            Expanded(child: _traceArea(m)),
          SizedBox(height: m.gapLarge),
          _stats(m, l10n),
          SizedBox(height: m.gapLarge),
          _brandRow(m),
        ],
      ),
    );

    if (_isTransparent) {
      // Arka plan katmanı YOK — PNG'nin alfa kanalı boş kalır.
      return SizedBox(width: format.width, child: content);
    }

    return SizedBox(
      width: format.width,
      height: format.height,
      child: DecoratedBox(
        // AppBackground'ın dark varyantı: üstten kızıl parlama.
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2A100A), AppColors.darkBackground],
            stops: [0.0, 0.4],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_isPhoto) ...[
              Image(image: photo!, fit: BoxFit.cover),
              // Alt karartma erken başlar: stat bloğunun tamamı koyu zemine
              // oturmalı, yoksa açık gökyüzü fotoğraflarında metin zayıflıyor.
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x8C000000),
                      Color(0x1F000000),
                      Color(0xE0000000),
                    ],
                    stops: [0.0, 0.38, 0.92],
                  ),
                ),
                child: SizedBox.expand(),
              ),
            ] else
              // Marka zemininde kenarları hafif karart — iz ortada toplanır.
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.center,
                    radius: 0.95,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.35),
                    ],
                    stops: const [0.55, 1.0],
                  ),
                ),
                child: const SizedBox.expand(),
              ),
            content,
          ],
        ),
      ),
    );
  }

  // ── Bölümler ───────────────────────────────────────────────────────────────

  Widget _traceArea(_CardMetrics m) {
    if (trace.length < 2) {
      // Rota verisi olmayan sürüş: kart bomboş kalmasın — filigran.
      return Center(
        child: Container(
          width: m.fallbackIcon * 2.6,
          height: m.fallbackIcon * 2.6,
          alignment: Alignment.center,
          decoration: _needsContrast
              ? null
              : BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.primary.withValues(alpha: 0.13),
                      AppColors.primary.withValues(alpha: 0.0),
                    ],
                  ),
                ),
          child: Icon(
            Icons.two_wheeler_rounded,
            size: m.fallbackIcon,
            color: Colors.white.withValues(alpha: 0.55),
            shadows: _needsContrast ? _iconShadows : null,
          ),
        ),
      );
    }
    return CustomPaint(
      painter: RouteTracePainter(
        points: trace,
        strokeWidth: m.traceStroke,
        needsContrast: _needsContrast,
      ),
    );
  }

  Widget _stats(_CardMetrics m, AppLocalizations l10n) {
    final items = <_StatItem>[
      _StatItem(
        label: l10n.distance,
        value: formatCardDistanceValue(data.distanceKm),
        unit: 'km',
      ),
      _StatItem(
        label: l10n.statDuration,
        value: formatCardDuration(data.durationSeconds, l10n),
      ),
      if (data.avgSpeedKmh != null)
        _StatItem(
          label: l10n.statAvgSpeed,
          value: formatCardSpeed(data.avgSpeedKmh!),
          unit: l10n.speedUnitKmh,
        ),
      if (data.maxSpeedKmh != null)
        _StatItem(
          label: l10n.statMaxSpeed,
          value: formatCardSpeed(data.maxSpeedKmh!),
          unit: l10n.speedUnitKmh,
        ),
    ];

    // Gönderi formatı alçak: statlar tek satırda. Story ve sticker'da 2x2.
    if (format == ShareCardFormat.post && !_isTransparent) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [for (final item in items) Expanded(child: _statCell(m, item))],
      );
    }

    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      if (rows.isNotEmpty) rows.add(SizedBox(height: m.gapLarge));
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _statCell(m, items[i])),
            Expanded(
              child: i + 1 < items.length
                  ? _statCell(m, items[i + 1])
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: rows,
    );
  }

  Widget _statCell(_CardMetrics m, _StatItem item) {
    final shadows = _needsContrast ? _textShadows : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            text: item.value,
            style: AppTextStyles.bold.copyWith(
              fontSize: m.statValue,
              color: Colors.white,
              height: 1.0,
              letterSpacing: -1.0,
              shadows: shadows,
            ),
            children: item.unit == null
                ? null
                : [
                    TextSpan(
                      text: ' ${item.unit}',
                      style: AppTextStyles.medium.copyWith(
                        fontSize: m.statUnit,
                        color: Colors.white.withValues(alpha: 0.80),
                        shadows: shadows,
                      ),
                    ),
                  ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        SizedBox(height: m.gapSmall * 0.8),
        Text(
          item.label.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.bold.copyWith(
            fontSize: m.statLabel,
            // Şeffaf zeminde %50 opaklık kaybolur; sticker'da daha belirgin.
            color: Colors.white.withValues(alpha: _needsContrast ? 0.72 : 0.50),
            letterSpacing: 1.2,
            shadows: shadows,
          ),
        ),
      ],
    );
  }

  /// Marka satırı. Şeffaf sticker'da yalnızca beyaz "HELMOVE" — logo tile'ı
  /// (koyu yuvarlak kare) şeffaf zeminde yapıştırılmış kutu gibi durur.
  Widget _brandRow(_CardMetrics m) {
    final wordmark = Text(
      'HELMOVE',
      style: AppTextStyles.bold.copyWith(
        fontSize: m.wordmark,
        color: Colors.white,
        letterSpacing: 3,
        shadows: _needsContrast ? _textShadows : null,
      ),
    );

    if (_isTransparent) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [wordmark],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(height: 1.5, color: Colors.white.withValues(alpha: 0.12)),
        SizedBox(height: m.gapLarge),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: m.logo,
              height: m.logo,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(m.logo * 0.26),
                border: _isPhoto
                    ? Border.all(color: Colors.white.withValues(alpha: 0.16))
                    : null,
                boxShadow: _isPhoto
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.45),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset(
                'assets/images/app_logo.png',
                width: m.logo,
                height: m.logo,
                fit: BoxFit.cover,
              ),
            ),
            SizedBox(width: m.logo * 0.28),
            wordmark,
          ],
        ),
      ],
    );
  }
}

/// Zemin olmadan okunurluk: yazının arkasına yumuşak koyu gölge. Bu bir arka
/// plan değil — alfa kanalı korunur, yalnızca kontrast sağlar.
/// Açık bir fotoğrafın (gökyüzü, kar) üstünde beyaz metnin kaybolmaması için
/// sıkı + geniş iki katman: sıkı olan kenarı keser, geniş olan zemini karartır.
const List<Shadow> _textShadows = [
  Shadow(color: Color(0xD9000000), blurRadius: 6, offset: Offset(0, 2)),
  Shadow(color: Color(0x8C000000), blurRadius: 22),
];

const List<Shadow> _iconShadows = [
  Shadow(color: Color(0x99000000), blurRadius: 24),
];

class _StatItem {
  final String label;
  final String value;
  final String? unit;
  const _StatItem({required this.label, required this.value, this.unit});
}

/// Formata göre tipografi/boşluk ölçüleri — tümü 1080px genişliğe göre.
class _CardMetrics {
  final double padH;
  final double padTop;
  final double padBottom;
  final double gapLarge;
  final double gapSmall;
  final double statValue;
  final double statUnit;
  final double statLabel;
  final double traceStroke;

  /// Yalnızca şeffaf sticker'da kullanılır (içerik yüksekliği sabit).
  final double traceHeight;

  final double fallbackIcon;
  final double logo;
  final double wordmark;

  const _CardMetrics({
    required this.padH,
    required this.padTop,
    required this.padBottom,
    required this.gapLarge,
    required this.gapSmall,
    required this.statValue,
    required this.statUnit,
    required this.statLabel,
    required this.traceStroke,
    this.traceHeight = 0,
    required this.fallbackIcon,
    required this.logo,
    required this.wordmark,
  });

  static _CardMetrics of(ShareCardStyle style, ShareCardFormat format) {
    if (style.isTransparent) return _sticker;
    return format == ShareCardFormat.story ? _story : _post;
  }

  /// Şeffaf sticker: dış boşluk minimum (görsel içeriğine kırpılır), gölgelerin
  /// taşmaması için küçük bir pay bırakılır.
  static const _sticker = _CardMetrics(
    padH: 48,
    padTop: 32,
    padBottom: 32,
    gapLarge: 36,
    gapSmall: 12,
    statValue: 84,
    statUnit: 32,
    statLabel: 26,
    traceStroke: 16,
    traceHeight: 860,
    fallbackIcon: 240,
    logo: 0,
    wordmark: 38,
  );

  /// Story: Instagram üstte ~150px, altta ~230px'i kendi UI'ıyla kapatır →
  /// kritik içerik (statlar, marka) bu şeritlerin dışında kalmalı.
  static const _story = _CardMetrics(
    padH: 80,
    padTop: 150,
    padBottom: 230,
    gapLarge: 40,
    gapSmall: 12,
    statValue: 84,
    statUnit: 32,
    statLabel: 26,
    traceStroke: 14,
    fallbackIcon: 260,
    logo: 56,
    wordmark: 34,
  );

  static const _post = _CardMetrics(
    padH: 72,
    padTop: 64,
    padBottom: 72,
    gapLarge: 32,
    gapSmall: 10,
    statValue: 60,
    statUnit: 24,
    statLabel: 22,
    traceStroke: 12,
    fallbackIcon: 200,
    logo: 48,
    wordmark: 30,
  );
}
