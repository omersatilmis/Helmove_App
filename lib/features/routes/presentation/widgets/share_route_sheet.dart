import 'package:flutter/material.dart';

import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/features/ride_history/domain/entities/ride_entity.dart';
import 'package:helmove/features/routes/domain/entities/shared_route_entity.dart';
import 'package:helmove/features/routes/domain/repositories/routes_repository.dart';
import 'package:helmove/features/routes/presentation/widgets/route_photos_field.dart';

/// Kayıtlı bir sürüşü rota olarak paylaşma sheet'i.
/// Başarıda oluşan [SharedRouteEntity] ile kapanır; iptal/başarısızlıkta null.
class ShareRouteSheet {
  static Future<SharedRouteEntity?> show(
    BuildContext context, {
    required RideEntity ride,
  }) {
    final rideId = ride.id;
    if (rideId == null) return Future.value(null);

    return showModalBottomSheet<SharedRouteEntity>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      // Shell'in kalıcı bottom bar'ının ÜZERİNDE açılması için root navigator
      // şart — yoksa sheet barın altında kalır ve alt butona erişilemez.
      useRootNavigator: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: _ShareRouteForm(ride: ride, rideId: rideId),
      ),
    );
  }
}

class _ShareRouteForm extends StatefulWidget {
  final RideEntity ride;
  final int rideId;

  const _ShareRouteForm({required this.ride, required this.rideId});

  @override
  State<_ShareRouteForm> createState() => _ShareRouteFormState();
}

class _ShareRouteFormState extends State<_ShareRouteForm> {
  late final TextEditingController _titleController;
  final TextEditingController _descriptionController = TextEditingController();
  final Set<RouteType> _selectedTypes = {};
  List<String> _photos = const [];

  /// Rota sahibinin kendi değerlendirmesi (zorunlu, 1-5). Yalnızca paylaşım
  /// anında verilir, sonradan değiştirilemez; diğer sürücüler sadece beğenir.
  int _stars = 0;
  bool _isPublic = true;
  bool _showStats = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Rota etiketi varsa ("İstanbul → Şile") başlığa onu öner, yoksa ride adı.
    final label = widget.ride.routeLabel;
    _titleController = TextEditingController(
      text: label.isNotEmpty ? label : widget.ride.title,
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Rotana bir isim ver.');
      return;
    }
    if (_stars == 0) {
      setState(() => _error = 'Rotanı değerlendirmen gerekiyor.');
      return;
    }
    // Kapanış/route değişimi sırasında odaklı EditableText'in dirty kalmasını
    // önle (keyboard + pop aynı frame'de "wrong build scope" hatası üretebilir).
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });

    final repository = sl<RoutesRepository>();
    final result = await repository.shareRide(
      rideId: widget.rideId,
      title: title,
      stars: _stars,
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      photos: _photos,
      routeTypes: _selectedTypes.toList(),
      isPublic: _isPublic,
      showStats: _showStats,
    );

    if (!mounted) return;

    final failure = result.fold((f) => f, (_) => null);
    if (failure != null) {
      setState(() {
        _submitting = false;
        _error = failure.message;
      });
      return;
    }

    final route = result.getOrElse(() => throw StateError('unreachable'));
    Navigator.of(context).pop(route);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colorScheme.onSurface.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Icon(Icons.route_rounded, color: colorScheme.primary),
              const SizedBox(width: 10),
              Text(
                'Rotayı Paylaş',
                style: AppTextStyles.h3.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${widget.ride.distanceFormatted} · ${widget.ride.durationFormatted}'
            '${widget.ride.routeLabel.isNotEmpty ? ' · ${widget.ride.routeLabel}' : ''}',
            style: AppTextStyles.bodySmall.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _titleController,
            maxLength: 60,
            decoration: const InputDecoration(
              labelText: 'Rota adı',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _descriptionController,
            maxLines: 3,
            maxLength: 280,
            decoration: const InputDecoration(
              labelText: 'Açıklama (opsiyonel)',
              hintText: 'Yol durumu, manzara, mola noktaları...',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Rotanı değerlendir (zorunlu)',
            style: AppTextStyles.bodySmall.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: List.generate(5, (i) {
              final star = i + 1;
              return InkWell(
                // Puan zorunlu ve paylaşım sonrası değiştirilemez — geri alma yok.
                onTap: () => setState(() => _stars = star),
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Icon(
                    star <= _stars
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    size: 30,
                    color: star <= _stars
                        ? Colors.amber
                        : colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          Text(
            'Rota tipi',
            style: AppTextStyles.bodySmall.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: RouteType.values.map((t) {
              final selected = _selectedTypes.contains(t);
              return FilterChip(
                label: Text(t.label),
                selected: selected,
                onSelected: (_) => setState(() {
                  selected ? _selectedTypes.remove(t) : _selectedTypes.add(t);
                }),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          RoutePhotosField(
            onChanged: (photos) => _photos = photos,
          ),
          const SizedBox(height: 6),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: const Text('Herkese açık'),
            subtitle: Text(
              'Kapalıysa yalnızca sen görürsün',
              style: AppTextStyles.bodySmall.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            value: _isPublic,
            onChanged: (v) => setState(() => _isPublic = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: const Text('Hız istatistiklerini göster'),
            subtitle: Text(
              'Kapalıysa ort./maks. hız başkalarına görünmez',
              style: AppTextStyles.bodySmall.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            value: _showStats,
            onChanged: (v) => setState(() => _showStats = v),
          ),
          if (_error != null) ...[
            const SizedBox(height: 4),
            Text(
              _error!,
              style: AppTextStyles.bodySmall.copyWith(color: colorScheme.error),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.public_rounded),
              label: Text(_submitting ? 'Paylaşılıyor...' : 'Paylaş'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
