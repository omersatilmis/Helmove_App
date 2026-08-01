import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:helmove/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/text_styles.dart';
import '../../../../../core/utils/image_url_extensions.dart';
import '../../../../../core/constants/report_enums.dart';
import '../../../../help/presentation/widgets/report_bottom_sheet.dart';
import '../../../../../core/config/app_feature_flags.dart';
import '../../domain/entities/post_entity.dart';

class PostCardModern extends StatefulWidget {
  final PostEntity post;
  final int? currentUserId;
  final VoidCallback? onDelete;
  final VoidCallback? onLike;
  final VoidCallback? onComment;
  final VoidCallback? onShare;
  final VoidCallback? onSave;
  final VoidCallback? onReport;

  const PostCardModern({
    super.key,
    required this.post,
    this.currentUserId,
    this.onDelete,
    this.onLike,
    this.onComment,
    this.onShare,
    this.onSave,
    this.onReport,
  });

  @override
  State<PostCardModern> createState() => _PostCardModernState();
}

class _PostCardModernState extends State<PostCardModern>
    with SingleTickerProviderStateMixin {
  bool _hideUI = false;
  late AnimationController _likeController;
  late Animation<double> _likeAnimation;

  @override
  void initState() {
    super.initState();
    _likeController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _likeAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _likeController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _likeController.dispose();
    super.dispose();
  }

  void _animateLike() {
    _likeController.forward().then((_) => _likeController.reverse());
    widget.onLike?.call();
  }

  @override
  Widget build(BuildContext context) {
    final bool isOwner =
        widget.currentUserId != null &&
        widget.currentUserId! > 0 &&
        widget.currentUserId == widget.post.userId;
    final displayName = widget.post.displayName.trim().isEmpty
        ? widget.post.username
        : widget.post.displayName;

    final groupRide = widget.post.groupRide;
    // Grup sürüşü postunda medya yoksa sürüşün rota/kapak görseli arka plan olur.
    final rawRideImage = groupRide?.routeImageUrl ?? groupRide?.coverImageUrl;
    // Backend rota görselini geniş çerçevede (600x240) üretir; dikey feed
    // kartına cover ile basılınca kenarları kırpılıp aşırı zoomlanmış görünür.
    // Mapbox `auto` viewport kullandığından dikey çerçeve istendiğinde rotayı
    // yeniden ölçekleyip ortalar. Mapbox dışı kapak fotoğrafları thumbnail olur.
    final rideImageUrl = (rawRideImage ?? '').contains('mapbox')
        ? rawRideImage!.toMapboxStaticSize(width: 640, height: 780)
        : rawRideImage.toFeedThumbnail();
    final bool hasOwnMedia =
        widget.post.mediaUrl != null && widget.post.mediaUrl!.isNotEmpty;
    final bool hasMedia = hasOwnMedia || rideImageUrl.isNotEmpty;
    final mediaUrl = hasOwnMedia
        ? widget.post.mediaUrl.toFeedThumbnail()
        : rideImageUrl;
    final avatarUrl = widget.post.userProfileImage.toAvatarThumbnail();

    return GestureDetector(
      // Basılı tutunca UI gizleme
      onLongPressStart: (_) => setState(() => _hideUI = true),
      onLongPressEnd: (_) => setState(() => _hideUI = false),
      child: Container(
        margin: const EdgeInsets.fromLTRB(10, 0, 10, 24),
        height: hasMedia ? 450 : 250,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: AppColors.darkSurface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              // KATMAN 1: ARKA PLAN (MEDYA)
              Positioned.fill(
                child: hasMedia
                    ? CachedNetworkImage(
                        imageUrl: mediaUrl,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          color: AppColors.darkSurfaceContainer,
                          child: const Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                        // Sürüş bitince/silince mapbox görseli düşebilir; çıplak
                        // ikon `darkSurface` üstünde "siyah ekran" gibi görünüyordu.
                        // Dolgu placeholder ile zarifçe düş — üstteki bilgi katmanları
                        // (profil + sürüş kartı) yine görünür kalır.
                        errorWidget: (context, url, error) => Container(
                          color: AppColors.darkSurfaceContainer,
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.map_outlined,
                                color: Colors.white24,
                                size: 44,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                AppLocalizations.of(context)!.mapImageLoadFailed,
                                style: const TextStyle(
                                  color: Colors.white38,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.darkSurface,
                              AppColors.darkSurfaceContainer,
                            ],
                          ),
                        ),
                        // Medyasız post (ör. sürüş silinip özet düşünce) salt
                        // koyu dikdörtgen = "siyah ekran" gibiydi; hafif watermark
                        // ile kart hep "kart" gibi okunur.
                        child: Icon(
                          Icons.two_wheeler_rounded,
                          color: Colors.white.withValues(alpha: 0.06),
                          size: 96,
                        ),
                      ),
              ),

              // KATMAN 2: SİYAH KARARTMA (ÜST GRADIENT - PROFİL BİLGİSİ İÇİN)
              if (!_hideUI)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 120, // Üst kısmı hafifçe karartmak için
                  child: IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0.0, 1.0],
                          colors: [
                            Colors.black.withValues(alpha: 0.6),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

              // KATMAN 2: SİYAH KARARTMA (ALT GRADIENT - İÇERİK İÇİN)
              if (!_hideUI)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: 180, // Okunurluk için yükseklik 180px'e düşürüldü
                  child: IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.5),
                            Colors.black.withValues(alpha: 1.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

              // KATMAN 2.5: ÜST BİLGİ (PROFİL) - YENİ KONUM
              if (!_hideUI)
                Positioned(
                  top: 16,
                  left: 16,
                  right: 60,
                  child: GestureDetector(
                    onTap: () => context.push('/profile/${widget.post.userId}'),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(1.5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                              width: 1,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 18,
                            backgroundImage: avatarUrl.isNotEmpty
                                ? CachedNetworkImageProvider(avatarUrl)
                                : null,
                            child: avatarUrl.isEmpty
                                ? const Icon(
                                    Icons.person,
                                    size: 18,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                style: AppTextStyles.h3.copyWith(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  shadows: [
                                    const Shadow(
                                      color: Colors.black54,
                                      blurRadius: 4,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                              ),
                              if (widget.post.username != displayName)
                                Text(
                                  "@${widget.post.username}",
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    fontSize: 11,
                                    shadows: [
                                      const Shadow(
                                        color: Colors.black54,
                                        blurRadius: 4,
                                        offset: Offset(0, 1),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // KATMAN 3: SAĞ AKSİYON PANELİ (Dikey Hizalama)
              if (!_hideUI)
                Positioned(
                  right: 12,
                  top: 12,
                  bottom: 20,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Seçenekler (Üst)
                      PopupMenuButton<String>(
                        padding: EdgeInsets.zero,
                        icon: const Icon(
                          Icons.more_vert,
                          color: Colors.white,
                          size: 28,
                        ),
                        color: const Color(0xFF252525),
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        offset: const Offset(0, 45),
                        onSelected: (value) {
                          if (value == 'delete') {
                            _showDeleteConfirmDialog(context);
                          }
                          if (value == 'share') widget.onShare?.call();
                          if (value == 'report') {
                            ReportBottomSheet.show(
                              context,
                              targetId: widget.post.id.toString(),
                              targetType: ReportTargetType.content,
                            );
                            widget.onReport?.call();
                          }
                        },
                        itemBuilder: (context) => [
                          if (AppFeatureFlags.showPostSend)
                            _buildPopupItem(
                              'share',
                              Icons.share_outlined,
                              AppLocalizations.of(context)!.share,
                            ),
                          if (!isOwner)
                            _buildPopupItem(
                              'report',
                              Icons.report_gmailerrorred_rounded,
                              AppLocalizations.of(context)!.report,
                            ),
                          if (isOwner)
                            _buildPopupItem(
                              'delete',
                              Icons.delete_outline,
                              AppLocalizations.of(context)!.delete,
                              color: Colors.redAccent,
                            ),
                        ],
                      ),

                      // Aksiyon Butonları (Alt)
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Like
                          ScaleTransition(
                            scale: _likeAnimation,
                            child: _SideActionButton(
                              icon: widget.post.isLiked
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              label: _formatCount(widget.post.likeCount),
                              color: widget.post.isLiked
                                  ? const Color(0xFFFF3040)
                                  : Colors.white,
                              onTap: _animateLike,
                            ),
                          ),
                          const SizedBox(height: 20),
                          // Yorum
                          _SideActionButton(
                            icon: Icons.chat_bubble_outline_rounded,
                            label: _formatCount(widget.post.commentCount),
                            onTap: widget.onComment,
                          ),
                          const SizedBox(height: 20),
                          // Gönder
                          if (AppFeatureFlags.showPostSend) ...[
                            _SideActionButton(
                              icon: Icons.send_rounded,
                              label: AppLocalizations.of(context)!.send,
                              onTap: widget.onShare,
                            ),
                            const SizedBox(height: 20),
                          ],
                          // Kaydet
                          if (AppFeatureFlags.showPostKaydetButton)
                            _SideActionButton(
                              icon: Icons.bookmark_border_rounded,
                              label: AppLocalizations.of(context)!.save,
                              onTap: widget.onSave,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

              // KATMAN 4: ALT BİLGİ (PROFİL & TEXT)
              if (!_hideUI)
                Positioned(
                  bottom: 20,
                  left: 16,
                  right: 80,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (groupRide != null) ...[
                        _GroupRideAttachment(ride: groupRide),
                        const SizedBox(height: 10),
                      ],
                      if (widget.post.text.isNotEmpty)
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final textStyle = const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              height: 1.3,
                              shadows: [
                                Shadow(
                                  color: Colors.black54,
                                  blurRadius: 4,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            );

                            final span = TextSpan(
                              text: widget.post.text,
                              style: textStyle,
                            );

                            final tp = TextPainter(
                              text: span,
                              maxLines: 2,
                              textDirection: TextDirection.ltr,
                            );
                            tp.layout(maxWidth: constraints.maxWidth);

                            if (tp.didExceedMaxLines) {
                              return RichText(
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                text: TextSpan(
                                  children: [
                                    TextSpan(
                                      text: widget.post.text,
                                      style: textStyle,
                                    ),
                                    TextSpan(
                                      text: AppLocalizations.of(context)!.continueTextShort,
                                      style: textStyle.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white.withValues(
                                          alpha: 0.8,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }

                            return Text(
                              widget.post.text,
                              style: textStyle,
                            );
                          },
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // Samsung Style Delete Dialog
  void _showDeleteConfirmDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          AppLocalizations.of(context)!.deleteConfirmTitle,
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          AppLocalizations.of(context)!.deleteConfirmContent,
          style: TextStyle(color: Colors.white70, fontSize: 14),
        ),
        actionsPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.cancel, style: const TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              Navigator.pop(context);
              widget.onDelete?.call();
            },
            child: Text(
              AppLocalizations.of(context)!.delete,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  String _formatCount(int count) {
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}K';
    return count.toString();
  }

  PopupMenuItem<String> _buildPopupItem(
    String value,
    IconData icon,
    String text, {
    Color? color,
  }) {
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(icon, color: color ?? Colors.white70, size: 20),
          const SizedBox(width: 12),
          Text(
            text,
            style: TextStyle(color: color ?? Colors.white, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

// Yan Buton Bileşeni
/// Post'a iliştirilmiş grup sürüşü kartı — tıklayınca sürüş detayına gider
/// (katılma akışı orada). Kart medya üstünde durduğu için translucent.
class _GroupRideAttachment extends StatelessWidget {
  final PostGroupRideSummary ride;

  const _GroupRideAttachment({required this.ride});

  /// Sürüşün durumuna göre küçük renkli rozet (başlığın yanında). Planlama/
  /// aktif "yaklaşan" sürüşlerde rozet yok — tarih zaten bilgiyi veriyor.
  /// Bitmiş/iptal/devam eden sürüşlerde durum net görünsün ki paylaşılan post
  /// sürüş sona erdikten sonra da anlamını korusun.
  List<Widget> _statusBadge(AppLocalizations l10n) {
    String? label;
    Color? color;
    switch (ride.status) {
      case 'InProgress':
        label = l10n.rideInProgress;
        color = Colors.greenAccent;
      case 'Completed':
        label = l10n.rideStatusCompleted;
        color = Colors.lightBlueAccent;
      case 'Cancelled':
        label = l10n.rideStatusCancelled;
        color = Colors.redAccent;
      case 'Postponed':
        label = l10n.rideStatusPostponed;
        color = Colors.amberAccent;
      default:
        return const [];
    }

    return [
      const SizedBox(width: 6),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel = DateFormat(
      'd MMM · HH:mm',
      'tr_TR',
    ).format(ride.startDateTime.toLocal());
    final infoParts = [
      dateLabel,
      if (ride.startLocation.isNotEmpty) ride.startLocation,
      if (ride.maxParticipants > 0) ride.occupancyLabel,
    ];

    return GestureDetector(
      onTap: () => context.push('/communication/ride-detail/${ride.id}'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.two_wheeler_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          ride.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      ..._statusBadge(AppLocalizations.of(context)!),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    infoParts.join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.chevron_right_rounded,
              color: Colors.white70,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _SideActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color color;

  const _SideActionButton({
    required this.icon,
    required this.label,
    this.onTap,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
