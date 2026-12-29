import 'dart:io';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:helmove/core/theme/app_colors.dart';
import 'package:helmove/core/theme/text_styles.dart';
import 'package:helmove/core/utils/image_url_extensions.dart';
import 'package:helmove/core/widgets/app_frosted_button.dart';
import 'package:helmove/features/auth/presentation/providers/auth_provider.dart';
import 'package:helmove/features/content/jots/domain/entities/jot_entity.dart';
import 'package:helmove/features/content/jots/presentation/bloc/jots_bloc.dart';
import 'package:helmove/features/content/jots/presentation/bloc/jots_event.dart';
import 'package:helmove/features/content/jots/presentation/bloc/jots_state.dart';
import 'package:helmove/l10n/app_localizations.dart';
import 'package:image_picker/image_picker.dart';

class CreateJotsPage extends StatefulWidget {
  const CreateJotsPage({super.key});

  @override
  State<CreateJotsPage> createState() => _CreateJotsPageState();
}

class _CreateJotsPageState extends State<CreateJotsPage> {
  static const int _maxLength = 280;

  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final ImagePicker _picker = ImagePicker();
  File? _selectedImage;

  final ValueNotifier<bool> _canPostNotifier = ValueNotifier(false);
  final ValueNotifier<int> _charCountNotifier = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  void _onTextChanged() {
    final length = _controller.text.length;
    final canPost =
        (_controller.text.trim().isNotEmpty || _selectedImage != null) &&
        length <= _maxLength;

    if (_charCountNotifier.value != length) {
      _charCountNotifier.value = length;
    }
    if (_canPostNotifier.value != canPost) {
      _canPostNotifier.value = canPost;
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    HapticFeedback.selectionClick();
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);

    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 90,
        maxWidth: 2048,
      );
      if (image != null && mounted) {
        setState(() {
          _selectedImage = File(image.path);
          _onTextChanged();
        });
      }
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            source == ImageSource.camera
                ? l10n.cameraError
                : l10n.image_upload_error,
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _submit(BuildContext context) {
    HapticFeedback.selectionClick();
    FocusScope.of(context).unfocus();
    context.read<JotsBloc>().add(
      CreateJotEvent(
        type: _selectedImage != null ? JotType.image : JotType.text,
        text: _controller.text.trim(),
        mediaUrl: _selectedImage?.path,
        visibility: JotVisibility.public,
      ),
    );
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    _focusNode.dispose();
    _canPostNotifier.dispose();
    _charCountNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.currentUser;

    final bgColor = isDark ? AppColors.darkBackground : const Color(0xFFF6F6F8);
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final primarySoftFill = isDark
        ? AppColors.darkPrimarySoftFill
        : AppColors.lightPrimarySoftFill;
    final primarySoftBorder = isDark
        ? AppColors.darkPrimarySoftBorder
        : AppColors.lightPrimarySoftBorder;
    final primarySoftText = isDark
        ? AppColors.darkPrimarySoftText
        : AppColors.lightPrimarySoftText;
    final neutralSoftFill = isDark
        ? AppColors.darkNeutralSoftFill
        : AppColors.lightNeutralSoftFill;
    final neutralSoftBorder = isDark
        ? AppColors.darkNeutralSoftBorder
        : AppColors.lightNeutralSoftBorder;
    final neutralSoftText = isDark
        ? AppColors.darkNeutralSoftText
        : AppColors.lightNeutralSoftText;

    final isTr = Localizations.localeOf(context).languageCode == 'tr';
    final galleryLabel = isTr ? 'Galeri' : 'Gallery';
    final cameraLabel = isTr ? 'Kamera' : 'Camera';

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leadingWidth: 64,
        leading: Center(
          child: Padding(
            padding: const EdgeInsets.only(left: 12),
            child: AppFrostedButton(
              icon: Icons.close_rounded,
              size: 40,
              iconSize: 20,
              onTap: () => context.pop(),
            ),
          ),
        ),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: BlocConsumer<JotsBloc, JotsState>(
                listenWhen: (previous, current) =>
                    previous.createStatus != current.createStatus,
                listener: (context, state) {
                  final messenger = ScaffoldMessenger.of(context);
                  if (state.createStatus == JotsStatus.success) {
                    if (!context.mounted) return;
                    context.pop(true);
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(l10n.jotShared),
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    );
                  } else if (state.createStatus == JotsStatus.failure) {
                    if (!context.mounted) return;
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          state.createError.isNotEmpty
                              ? state.createError
                              : l10n.unknownError,
                        ),
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        backgroundColor: AppColors.error,
                      ),
                    );
                  }
                },
                builder: (context, state) {
                  final isLoading = state.createStatus == JotsStatus.loading;
                  return ValueListenableBuilder<bool>(
                    valueListenable: _canPostNotifier,
                    builder: (context, canPost, _) {
                      final enabled = canPost && !isLoading;
                      final btnBg = (canPost || isLoading)
                          ? primarySoftFill
                          : Colors.transparent;
                      final btnBorder = (canPost || isLoading)
                          ? primarySoftBorder
                          : Colors.transparent;
                      final btnFg = (canPost || isLoading)
                          ? primarySoftText
                          : secondaryText.withValues(alpha: 0.45);

                      return TextButton(
                        onPressed: enabled ? () => _submit(context) : null,
                        style: TextButton.styleFrom(
                          backgroundColor: btnBg,
                          disabledBackgroundColor: btnBg,
                          foregroundColor: btnFg,
                          disabledForegroundColor: btnFg,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: StadiumBorder(
                            side: BorderSide(color: btnBorder, width: 1),
                          ),
                        ),
                        child: isLoading
                            ? SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator.adaptive(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    btnFg,
                                  ),
                                ),
                              )
                            : Text(
                                l10n.jotIt,
                                style: TextStyle(
                                  color: btnFg,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: hairline, width: 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Üst Kısım: Profil Fotoğrafı & Kullanıcı Bilgisi
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: primarySoftBorder,
                              width: 1.2,
                            ),
                          ),
                          child: ClipOval(
                            child: SizedBox(
                              width: 40,
                              height: 40,
                              child: (user?.profileImageUrl != null &&
                                      user!.profileImageUrl!.isNotEmpty)
                                  ? CachedNetworkImage(
                                      imageUrl: user.profileImageUrl!
                                          .toAbsoluteImageUrl(),
                                      fit: BoxFit.cover,
                                      memCacheWidth: 128,
                                      memCacheHeight: 128,
                                      placeholder: (_, _) => _AvatarFallback(
                                        isDark: isDark,
                                      ),
                                      errorWidget: (_, _, _) => _AvatarFallback(
                                        isDark: isDark,
                                      ),
                                    )
                                  : _AvatarFallback(isDark: isDark),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.fullName ?? l10n.user,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                  color: primaryText,
                                ),
                              ),
                              Text(
                                "@${user?.username ?? 'username'}",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodySmall.copyWith(
                                  fontSize: 13,
                                  color: secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Divider(height: 1, thickness: 1, color: hairline),
                    const SizedBox(height: 12),

                    // Temiz çerçevesiz metin alanı (Apple / Swiss composer)
                    TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      minLines: 5,
                      maxLines: 14,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      textCapitalization: TextCapitalization.sentences,
                      cursorColor: primarySoftText,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontSize: 16,
                        height: 1.5,
                        color: primaryText,
                      ),
                      decoration: InputDecoration(
                        hintText: l10n.whatToShareToday,
                        hintStyle: AppTextStyles.bodyMedium.copyWith(
                          fontSize: 16,
                          color: secondaryText.withValues(alpha: 0.7),
                        ),
                        filled: false,
                        isCollapsed: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 4),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                      ),
                    ),

                    // Seçilen Fotoğraf Önizlemesi
                    if (_selectedImage != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: hairline, width: 1),
                        ),
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(17),
                              child: Image.file(
                                _selectedImage!,
                                width: double.infinity,
                                height: 240,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 10,
                              right: 10,
                              child: AppFrostedButton(
                                icon: Icons.close_rounded,
                                size: 32,
                                iconSize: 18,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    _selectedImage = null;
                                    _onTextChanged();
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          // Alt Araç Çubuğu
          Container(
            padding: EdgeInsets.fromLTRB(
              16,
              10,
              16,
              MediaQuery.viewInsetsOf(context).bottom > 0
                  ? 10
                  : math.max(MediaQuery.paddingOf(context).bottom, 12),
            ),
            decoration: BoxDecoration(
              color: bgColor,
              border: Border(top: BorderSide(color: hairline, width: 1)),
            ),
            child: Row(
              children: [
                _ToolbarPill(
                  icon: Icons.photo_library_rounded,
                  label: galleryLabel,
                  fill: primarySoftFill,
                  border: primarySoftBorder,
                  fg: primarySoftText,
                  onTap: () => _pickImage(ImageSource.gallery),
                ),
                const SizedBox(width: 8),
                _ToolbarPill(
                  icon: Icons.camera_alt_rounded,
                  label: cameraLabel,
                  fill: neutralSoftFill,
                  border: neutralSoftBorder,
                  fg: neutralSoftText,
                  onTap: () => _pickImage(ImageSource.camera),
                ),
                const Spacer(),
                ValueListenableBuilder<int>(
                  valueListenable: _charCountNotifier,
                  builder: (context, count, _) {
                    final progress = (count / _maxLength).clamp(0.0, 1.0);
                    final isOver = count > _maxLength;
                    final isNear = count >= 250;
                    final ringColor = isOver
                        ? AppColors.error
                        : isNear
                        ? const Color(0xFFFF9F0A)
                        : primarySoftText;

                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isNear) ...[
                          Text(
                            '${_maxLength - count}',
                            style: AppTextStyles.bodySmall.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: ringColor,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            value: progress,
                            strokeWidth: 2.2,
                            backgroundColor: hairline,
                            color: ringColor,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarFallback extends StatelessWidget {
  final bool isDark;

  const _AvatarFallback({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: isDark ? AppColors.darkSurfaceContainer : const Color(0xFFEAEAEF),
      child: Icon(
        Icons.person_rounded,
        size: 22,
        color: isDark
            ? AppColors.darkTextSecondary
            : AppColors.lightTextSecondary,
      ),
    );
  }
}

class _ToolbarPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color fill;
  final Color border;
  final Color fg;
  final VoidCallback onTap;

  const _ToolbarPill({
    required this.icon,
    required this.label,
    required this.fill,
    required this.border,
    required this.fg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 17, color: fg),
      label: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
      style: TextButton.styleFrom(
        backgroundColor: fill,
        foregroundColor: fg,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: StadiumBorder(
          side: BorderSide(color: border, width: 1),
        ),
      ),
    );
  }
}
