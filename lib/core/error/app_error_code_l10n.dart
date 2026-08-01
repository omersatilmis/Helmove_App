import 'package:helmove/core/error/app_error_code.dart';
import 'package:helmove/l10n/app_localizations.dart';

extension AppErrorCodeL10n on AppErrorCode {
  /// Aktif dildeki kullanıcı metni.
  String text(AppLocalizations l10n) => switch (this) {
    AppErrorCode.noConnection => l10n.errNoConnection,
    AppErrorCode.serverUnreachable => l10n.errServerUnreachable,
    AppErrorCode.timeout => l10n.errTimeout,
    AppErrorCode.cancelled => l10n.errCancelled,
    AppErrorCode.invalidInput => l10n.errInvalidInput,
    AppErrorCode.unauthorized => l10n.errUnauthorized,
    AppErrorCode.notFound => l10n.errNotFound,
    AppErrorCode.serverError => l10n.errServerError,
    AppErrorCode.alreadyExists => l10n.errAlreadyExists,
    AppErrorCode.unknown => l10n.errUnknown,
  };

  /// HTTP durum kodunu da gösteren hali — tanılama için.
  String textWithStatus(AppLocalizations l10n, int? statusCode) =>
      statusCode == null
      ? text(l10n)
      : l10n.errWithCode(text(l10n), '$statusCode');
}
