import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import '../../../map/config/mapbox_config.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/services/models/live_share_payloads.dart';
import '../../../../core/services/signalr_service.dart';
import '../../../group_ride/presentation/live_ride/rider_marker_factory.dart';

/// `helmove://track/{token}` deep link'inden açılır — takipçi tarafı.
/// Yayıncının `share:{token}` grubuna katılır, konum güncellemelerini
/// dinleyip haritada tek marker olarak render eder. Backend hazır olmadan
/// hiç veri gelmeyebilir; bu durumda "Bağlanılıyor…" gösterilir — bkz.
/// `docs/backend_live_share_spec.md`.
class LiveTrackPage extends StatefulWidget {
  final String token;

  const LiveTrackPage({super.key, required this.token});

  @override
  State<LiveTrackPage> createState() => _LiveTrackPageState();
}

class _LiveTrackPageState extends State<LiveTrackPage> {
  static const String _styleUri = 'mapbox://styles/mapbox/standard';

  late final SignalRService _signalR = sl<SignalRService>();
  MapboxMap? _mapboxMap;
  PointAnnotationManager? _annotationManager;
  PointAnnotation? _publisherAnnotation;

  StreamSubscription<LiveShareLocationPayload>? _snapshotSub;
  StreamSubscription<LiveShareLocationPayload>? _updateSub;
  StreamSubscription<LiveShareEndedPayload>? _endedSub;

  LiveShareLocationPayload? _publisher;
  bool _ended = false;
  bool _joined = false;

  @override
  void initState() {
    super.initState();
    MapboxOptions.setAccessToken(MapboxConfig.accessToken);
    _snapshotSub = _signalR.shareSnapshotStream
        .where((p) => p.token == widget.token)
        .listen(_onLocation);
    _updateSub = _signalR.shareLocationUpdateStream
        .where((p) => p.token == widget.token)
        .listen(_onLocation);
    _endedSub = _signalR.shareEndedStream
        .where((p) => p.token == widget.token)
        .listen((_) {
          if (!mounted) return;
          setState(() => _ended = true);
        });
    unawaited(_join());
  }

  Future<void> _join() async {
    await ensureCommunicationRuntimeStarted();
    final ok = await _signalR.joinShareGroup(widget.token);
    if (!mounted) return;
    setState(() => _joined = ok);
  }

  void _onLocation(LiveShareLocationPayload payload) {
    if (!mounted) return;
    setState(() {
      _publisher = payload;
      _ended = false;
    });
    unawaited(_renderMarker(payload));
    unawaited(
      _mapboxMap?.easeTo(
        CameraOptions(
          center: Point(coordinates: Position(payload.lng, payload.lat)),
          zoom: 15,
        ),
        MapAnimationOptions(duration: 600),
      ),
    );
  }

  Future<void> _renderMarker(LiveShareLocationPayload payload) async {
    final manager = _annotationManager;
    if (manager == null) return;
    final point = Point(coordinates: Position(payload.lng, payload.lat));
    final existing = _publisherAnnotation;
    if (existing != null) {
      existing.geometry = point;
      await manager.update(existing);
      return;
    }
    final avatarBytes = await RiderMarkerFactory.buildAvatar(
      userId: payload.publisherUserId,
      photoUrl: payload.publisherAvatarUrl,
      displayName: payload.publisherName ?? '?',
      ringColor: const Color(0xFF2193b0),
    );
    if (!mounted) return;
    _publisherAnnotation = await manager.create(
      PointAnnotationOptions(
        geometry: point,
        image: avatarBytes,
        iconSize: 1 / 3.0,
      ),
    );
  }

  void _onMapCreated(MapboxMap mapboxMap) {
    _mapboxMap = mapboxMap;
    unawaited(_initAnnotations());
  }

  Future<void> _initAnnotations() async {
    _annotationManager = await _mapboxMap?.annotations
        .createPointAnnotationManager();
    final payload = _publisher;
    if (payload != null) unawaited(_renderMarker(payload));
  }

  @override
  void dispose() {
    _snapshotSub?.cancel();
    _updateSub?.cancel();
    _endedSub?.cancel();
    if (_joined) unawaited(_signalR.leaveShareGroup(widget.token));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final publisher = _publisher;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          publisher?.publisherName != null
              ? '${publisher!.publisherName} — Canlı Konum'
              : 'Canlı Konum',
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: MapWidget(
              key: const ValueKey('liveTrackMapWidget'),
              styleUri: _styleUri,
              cameraOptions: CameraOptions(
                center: Point(coordinates: Position(28.9784, 41.0082)),
                zoom: 5,
              ),
              onMapCreated: _onMapCreated,
            ),
          ),
          if (publisher == null && !_ended)
            Positioned.fill(
              child: Container(
                color: theme.colorScheme.surface.withValues(alpha: 0.85),
                child: const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Bağlanılıyor…'),
                    ],
                  ),
                ),
              ),
            ),
          if (_ended)
            Positioned(
              left: 16,
              right: 16,
              bottom: 24,
              child: Material(
                color: theme.colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(
                        Icons.stop_circle_rounded,
                        color: theme.colorScheme.onErrorContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Yayın sona erdi.',
                          style: TextStyle(
                            color: theme.colorScheme.onErrorContainer,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (publisher != null && !_ended)
            Positioned(
              left: 16,
              right: 16,
              bottom: 24,
              child: Material(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Color(0xFF2193b0),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          publisher.publisherName ?? 'Sürücü',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (publisher.speedKmh != null)
                        Text(
                          '${publisher.speedKmh!.toStringAsFixed(0)} km/h',
                          style: theme.textTheme.bodyMedium,
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
