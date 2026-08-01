import '../../../../core/navigation/base_navigation_args.dart';

class InviteArgs extends BaseNavigationArgs {
  final int sessionId;
  final bool isFromCreateGroup;
  final Map<String, dynamic>? groupData;

  /// Davetin ait olduğu grup sürüşü — feed'de paylaşım için gerekir.
  /// Grup henüz oluşturulmadıysa (create akışı) null'dır.
  final int? rideId;
  final String? rideTitle;

  const InviteArgs({
    required this.sessionId,
    this.isFromCreateGroup = false,
    this.groupData,
    this.rideId,
    this.rideTitle,
  });

  factory InviteArgs.empty() {
    return const InviteArgs(sessionId: 0);
  }

  @override
  bool get isValid => sessionId > 0 || (isFromCreateGroup && groupData != null);

  @override
  NavigationArgsError? get error =>
      isValid ? null : NavigationArgsError.invalidInviteInfo;

  static InviteArgs? fromExtra(Object? extra) {
    if (extra is InviteArgs) return extra;
    if (extra is Map<String, dynamic>) {
      return InviteArgs(
        sessionId: extra['sessionId'] ?? 0,
        isFromCreateGroup: extra['isFromCreateGroup'] ?? false,
        groupData: extra['groupData'] ?? extra,
        rideId: extra['rideId'],
        rideTitle: extra['rideTitle'],
      );
    }
    if (extra is int) {
      return InviteArgs(sessionId: extra);
    }
    return null;
  }
}
