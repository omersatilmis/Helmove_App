import 'package:flutter/material.dart';

import 'package:helmove/core/di/injection_container.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/features/routes/domain/entities/shared_route_entity.dart';
import 'package:helmove/features/routes/domain/repositories/routes_repository.dart';
import 'package:helmove/features/routes/presentation/route_type_l10n.dart';
import 'package:helmove/features/routes/presentation/widgets/route_photos_field.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// Paylaşılan rotayı düzenleme sheet'i (yalnız sahibi) — PATCH /api/routes/{id}.
/// Başlık, açıklama, rota tipleri, fotoğraflar, görünürlük ve istatistik
/// gizliliği değiştirilebilir; geometri değişmez. Yıldız burada yok — puan
/// yalnızca paylaşım anında verilir ve sonradan değiştirilemez.
/// Başarıda güncel [SharedRouteEntity] ile kapanır; iptalde null.
class EditRouteSheet {
  static Future<SharedRouteEntity?> show(
    BuildContext context, {
    required SharedRouteEntity route,
  }) {
    return showModalBottomSheet<SharedRouteEntity>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      // Shell'in kalıcı bottom bar'ının ÜZERİNDE açılması için root navigator
      // şart — yoksa sheet barın altında kalır ve Kaydet'e erişilemez.
      useRootNavigator: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: _EditRouteForm(route: route),
      ),
    );
  }
}

class _EditRouteForm extends StatefulWidget {
  final SharedRouteEntity route;

  const _EditRouteForm({required this.route});

  @override
  State<_EditRouteForm> createState() => _EditRouteFormState();
}

class _EditRouteFormState extends State<_EditRouteForm> {
  late final TextEditingController _titleController =
      TextEditingController(text: widget.route.title);
  late final TextEditingController _descriptionController =
      TextEditingController(text: widget.route.description ?? '');
  late final Set<RouteType> _selectedTypes = {...widget.route.routeTypes};
  late List<String> _photos = List.of(widget.route.photos);
  late bool _isPublic = widget.route.isPublic;
  late bool _showStats = widget.route.showStats;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(
        () => _error = AppLocalizations.of(context)!.routeNameRequired,
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });

    final result = await sl<RoutesRepository>().updateRoute(
      widget.route.id,
      title: title,
      description: _descriptionController.text.trim(),
      photos: _photos,
      routeTypes: _selectedTypes.toList(),
      isPublic: _isPublic,
      showStats: _showStats,
    );

    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _submitting = false;
        _error = failure.message;
      }),
      (updated) => Navigator.of(context).pop(updated),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;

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
              Icon(Icons.edit_rounded, color: colorScheme.primary),
              const SizedBox(width: 10),
              Text(
                l10n.editRouteTitle,
                style: AppTextStyles.h3.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _titleController,
            maxLength: 60,
            decoration: InputDecoration(
              labelText: l10n.routeNameLabel,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _descriptionController,
            maxLines: 3,
            maxLength: 280,
            decoration: InputDecoration(
              labelText: l10n.descriptionOptional,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.routeTypeLabel,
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
                label: Text(t.label(l10n)),
                selected: selected,
                onSelected: (_) => setState(() {
                  selected ? _selectedTypes.remove(t) : _selectedTypes.add(t);
                }),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          RoutePhotosField(
            initialPhotos: _photos,
            onChanged: (photos) => _photos = photos,
          ),
          const SizedBox(height: 6),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(l10n.publicToggle),
            subtitle: Text(
              l10n.publicToggleSubtitle,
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
            title: Text(l10n.showSpeedStats),
            subtitle: Text(
              l10n.showSpeedStatsSubtitle,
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
                  : const Icon(Icons.check_rounded),
              label: Text(_submitting ? l10n.saving : l10n.save),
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
