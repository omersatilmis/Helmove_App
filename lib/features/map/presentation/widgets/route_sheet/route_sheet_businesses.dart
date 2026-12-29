import 'package:flutter/material.dart';

import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/l10n/app_localizations.dart';
import '../mock/poi_business_mock.dart';
import '../poi_business_card.dart';

/// Rota üzeri işletmeler bölümü (`AppFeatureFlags.showMapBusinesses` açıkken).
class RouteSheetBusinesses extends StatelessWidget {
  final bool expanded;
  final int selectedPoiIndex;
  final VoidCallback onToggleExpanded;
  final ValueChanged<int> onTabSelected;

  const RouteSheetBusinesses({
    super.key,
    required this.expanded,
    required this.selectedPoiIndex,
    required this.onToggleExpanded,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final poiTabs = _buildPoiTabs(l10n);

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          children: [
            InkWell(
              onTap: onToggleExpanded,
              borderRadius: BorderRadius.circular(12),
              child: Row(
                children: [
                  Text(
                    l10n.map_businesses,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    expanded ? Icons.expand_less : Icons.expand_more,
                    size: 22,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 32,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: poiTabs.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final item = poiTabs[index];
                  final isSelected = index == selectedPoiIndex;
                  return ChoiceChip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          item.icon,
                          size: 14,
                          color: isSelected
                              ? colorScheme.primary
                              : colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Text(item.label),
                      ],
                    ),
                    selected: isSelected,
                    showCheckmark: false,
                    onSelected: (_) => onTabSelected(index),
                    labelStyle: AppTextStyles.bodySmall.copyWith(
                      fontSize: 12,
                      color: isSelected
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                    selectedColor: colorScheme.primary.withValues(alpha: 0.1),
                    backgroundColor: colorScheme.surface,
                    side: BorderSide(
                      color: isSelected
                          ? colorScheme.primary
                          : colorScheme.outlineVariant.withValues(alpha: 0.3),
                      width: isSelected ? 2 : 1,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 0,
                    ),
                    visualDensity: VisualDensity.compact,
                  );
                },
              ),
            ),
            AnimatedCrossFade(
              firstChild: const SizedBox.shrink(),
              secondChild: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: _buildBusinessList(l10n),
              ),
              crossFadeState: expanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 220),
              sizeCurve: Curves.easeOutCubic,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBusinessList(AppLocalizations l10n) {
    final items = mockPoiBusinessesForTab(selectedPoiIndex);

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = items[index];
        return PoiBusinessCard(
          title: item.title,
          distance: item.distance,
          imageUrl: item.imageUrl,
          duration: item.duration,
          type: _normalizeBusinessType(item.type, l10n),
          rating: item.rating,
          reviewCount: item.reviewCount,
          isOpen: _normalizeOpenLabel(item.isOpen ? 'Open' : 'Closed', l10n),
          address: _normalizeAddress(item.address, l10n),
        );
      },
    );
  }

  String _normalizeOpenLabel(String value, AppLocalizations l10n) {
    final lower = value.toLowerCase();
    if (lower.contains('open') || lower.contains('açık')) {
      return l10n.map_business_open;
    }
    if (lower.contains('closed') || lower.contains('kapalı')) {
      return l10n.map_business_closed;
    }
    return value;
  }

  String _normalizeBusinessType(String value, AppLocalizations l10n) {
    final lower = value.toLowerCase();
    if (lower.contains('işletme') || lower.contains('isletme')) {
      return l10n.map_business_label;
    }
    return value;
  }

  String _normalizeAddress(String value, AppLocalizations l10n) {
    final lower = value.trim().toLowerCase();
    if (lower == 'bilinmiyor' || lower == 'unknown') {
      return l10n.notAvailable;
    }
    return value;
  }

  List<_PoiTabItem> _buildPoiTabs(AppLocalizations l10n) {
    return [
      _PoiTabItem(
        label: l10n.map_poi_gas,
        icon: Icons.local_gas_station_rounded,
      ),
      _PoiTabItem(label: l10n.map_poi_rest, icon: Icons.local_cafe_rounded),
      _PoiTabItem(label: l10n.map_poi_service, icon: Icons.build_rounded),
      _PoiTabItem(
        label: l10n.map_poi_equipment,
        icon: Icons.sports_motorsports_rounded,
      ),
    ];
  }
}

class _PoiTabItem {
  final String label;
  final IconData icon;

  const _PoiTabItem({required this.label, required this.icon});
}
