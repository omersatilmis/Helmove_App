// Motor kartı — Apple / Swiss minimal hairline tasarım

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/widgets/app_input_field.dart';
import 'package:helmove/features/profile/domain/entities/motorcycle_entity.dart';
import 'package:helmove/features/profile/presentation/providers/profile_provider.dart';
import 'package:helmove/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

class BikeCardWidget extends StatefulWidget {
  final MotorcycleEntity bike;
  final VoidCallback? onDelete;
  final VoidCallback? onSave;
  final bool initialEdit;
  final bool readOnly;

  const BikeCardWidget({
    super.key,
    required this.bike,
    this.onDelete,
    this.onSave,
    this.initialEdit = false,
    this.readOnly = false,
  });

  @override
  State<BikeCardWidget> createState() => _BikeCardWidgetState();
}

class _BikeCardWidgetState extends State<BikeCardWidget> {
  late bool _isEditing;

  late TextEditingController _makeModelCtrl;
  late TextEditingController _ccCtrl;
  late TextEditingController _yearCtrl;
  late TextEditingController _colorCtrl;
  late TextEditingController _plateCtrl;
  late TextEditingController _descCtrl;

  @override
  void initState() {
    super.initState();
    _isEditing = !widget.readOnly && widget.initialEdit;

    _makeModelCtrl = TextEditingController(
      text: "${widget.bike.brand} ${widget.bike.model}".trim(),
    );
    _ccCtrl = TextEditingController(
      text: widget.bike.engineSize?.toString() ?? "",
    );
    _yearCtrl = TextEditingController(text: widget.bike.year?.toString() ?? "");
    _colorCtrl = TextEditingController(text: widget.bike.color ?? "");
    _plateCtrl = TextEditingController(text: widget.bike.licensePlate ?? "");
    _descCtrl = TextEditingController(text: widget.bike.description ?? "");
  }

  @override
  void dispose() {
    _makeModelCtrl.dispose();
    _ccCtrl.dispose();
    _yearCtrl.dispose();
    _colorCtrl.dispose();
    _plateCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    HapticFeedback.selectionClick();
    final provider = context.read<ProfileProvider>();
    final parts = _makeModelCtrl.text.trim().split(' ');
    final brand = parts.isNotEmpty ? parts[0] : "";
    final model = parts.length > 1 ? parts.sublist(1).join(' ') : "";

    final engineSize = int.tryParse(_ccCtrl.text.trim());
    final year = int.tryParse(_yearCtrl.text.trim());

    bool success = false;

    if (widget.bike.id != null) {
      success = await provider.updateMotorcycle(
        motorcycleId: widget.bike.id!,
        brand: brand,
        model: model,
        year: year,
        licensePlate: _plateCtrl.text.trim(),
        color: _colorCtrl.text.trim(),
        engineSize: engineSize,
        description: _descCtrl.text.trim(),
        isPrimary: widget.bike.isPrimary,
      );
    } else {
      success = await provider.addMotorcycle(
        brand: brand,
        model: model,
        year: year,
        licensePlate: _plateCtrl.text.trim(),
        color: _colorCtrl.text.trim(),
        engineSize: engineSize,
        description: _descCtrl.text.trim(),
        isPrimary: widget.bike.isPrimary,
      );
    }

    if (success && mounted) {
      setState(() {
        _isEditing = false;
      });
      widget.onSave?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.bikeSaved),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      );
    }
  }

  void _cancel() {
    HapticFeedback.selectionClick();
    if (widget.bike.id == null) {
      widget.onDelete?.call();
      return;
    }

    setState(() {
      _makeModelCtrl.text = widget.bike.fullName;
      _ccCtrl.text = widget.bike.engineSize?.toString() ?? "";
      _yearCtrl.text = widget.bike.year?.toString() ?? "";
      _colorCtrl.text = widget.bike.color ?? "";
      _plateCtrl.text = widget.bike.licensePlate ?? "";
      _descCtrl.text = widget.bike.description ?? "";
      _isEditing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: hairline, width: 1),
      ),
      child: Column(
        children: [
          if (!widget.readOnly) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 10, 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () async {
                          HapticFeedback.selectionClick();
                          if (widget.bike.id != null) {
                            await context
                                .read<ProfileProvider>()
                                .setPrimaryMotorcycle(widget.bike.id!);
                          }
                        },
                        icon: Icon(
                          widget.bike.isPrimary
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          size: 22,
                          color: widget.bike.isPrimary
                              ? const Color(0xFFFFB020)
                              : (isDark
                                    ? AppColors.darkTextSecondary.withValues(
                                        alpha: 0.55,
                                      )
                                    : AppColors.lightTextSecondary.withValues(
                                        alpha: 0.55,
                                      )),
                        ),
                      ),
                      if (widget.bike.isPrimary)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0x26FFB020),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: const Color(0x66FFB020),
                              width: 1,
                            ),
                          ),
                          child: const Text(
                            'Ana Motor',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFFFC145),
                            ),
                          ),
                        ),
                    ],
                  ),
                  _isEditing
                      ? _buildEditActions(isDark)
                      : _buildViewActions(isDark),
                ],
              ),
            ),
            Divider(height: 1, thickness: 1, color: hairline),
          ],
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: _isEditing && !widget.readOnly
                  ? _buildEditForm()
                  : _buildViewInfo(isDark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildViewActions(bool isDark) {
    final accent = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;

    return IconButton(
      onPressed: () {
        HapticFeedback.selectionClick();
        setState(() => _isEditing = true);
      },
      icon: Icon(Icons.edit_rounded, color: accent, size: 19),
    );
  }

  Widget _buildEditActions(bool isDark) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: () async {
            HapticFeedback.selectionClick();
            if (widget.bike.id != null) {
              await context.read<ProfileProvider>().deleteMotorcycle(
                widget.bike.id!,
              );
            } else {
              widget.onDelete?.call();
            }
          },
          icon: Icon(
            Icons.delete_outline_rounded,
            size: 20,
            color: isDark
                ? AppColors.darkDangerSoftText
                : AppColors.lightDangerSoftText,
          ),
        ),
        IconButton(
          onPressed: _cancel,
          icon: Icon(
            Icons.close_rounded,
            size: 20,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
          ),
        ),
        IconButton(
          onPressed: _save,
          icon: const Icon(
            Icons.check_rounded,
            size: 22,
            color: Color(0xFF34C759),
          ),
        ),
      ],
    );
  }

  Widget _buildViewInfo(bool isDark) {
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final labelStyle = AppTextStyles.bodySmall.copyWith(
      color: secondaryText,
      fontSize: 10.5,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.5,
    );
    final valueStyle = AppTextStyles.medium.copyWith(
      color: primaryText,
      fontSize: 15,
      fontWeight: FontWeight.w600,
    );
    final l10n = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _infoRow(
          l10n.brandAndModel.toUpperCase(),
          widget.bike.fullName,
          labelStyle,
          valueStyle.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _infoRow(
                "CC",
                widget.bike.engineSizeFormatted,
                labelStyle,
                valueStyle,
              ),
            ),
            Expanded(
              child: _infoRow(
                l10n.yearLabel.toUpperCase(),
                widget.bike.year?.toString() ?? "-",
                labelStyle,
                valueStyle,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _infoRow(
                "RENK",
                (widget.bike.color?.isNotEmpty ?? false)
                    ? widget.bike.color!
                    : "-",
                labelStyle,
                valueStyle,
              ),
            ),
            Expanded(
              child: _infoRow(
                "PLAKA",
                (widget.bike.licensePlate?.isNotEmpty ?? false)
                    ? widget.bike.licensePlate!
                    : "-",
                labelStyle,
                valueStyle,
              ),
            ),
          ],
        ),
        if (widget.bike.description != null &&
            widget.bike.description!.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(l10n.description.toUpperCase(), style: labelStyle),
          const SizedBox(height: 4),
          Text(
            widget.bike.description!,
            style: AppTextStyles.bodyMedium.copyWith(
              fontSize: 14,
              height: 1.45,
              color: primaryText.withValues(alpha: 0.85),
            ),
          ),
        ],
      ],
    );
  }

  Widget _infoRow(
    String label,
    String value,
    TextStyle lStyle,
    TextStyle vStyle,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: lStyle),
        const SizedBox(height: 2),
        Text(value.isEmpty ? "-" : value, style: vStyle),
      ],
    );
  }

  Widget _buildEditForm() {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      children: [
        _editField(l10n.brandAndModel, _makeModelCtrl),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _editField(
                "CC",
                _ccCtrl,
                isNumber: true,
                hint: "xxxx",
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _editField(
                l10n.yearLabel,
                _yearCtrl,
                isNumber: true,
                hint: "xxxx",
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _editField("Renk", _colorCtrl)),
            const SizedBox(width: 10),
            Expanded(child: _editField("Plaka", _plateCtrl)),
          ],
        ),
        const SizedBox(height: 10),
        _editField(l10n.description, _descCtrl, maxLines: 3),
      ],
    );
  }

  Widget _editField(
    String label,
    TextEditingController ctrl, {
    bool isNumber = false,
    int maxLines = 1,
    String? hint,
  }) {
    return AppInputField(
      controller: ctrl,
      label: label,
      hint: hint,
      maxLines: maxLines,
      type: isNumber ? AppInputType.phone : AppInputType.standard,
    );
  }
}
