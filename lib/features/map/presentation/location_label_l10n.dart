import 'package:helmove/features/map/domain/entities/location_entity.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// Haritada bir noktanın ekranda gösterilecek adı.
///
/// [LocationEntity.selectedLocationLabel] hem sentinel hem de ekran metni
/// olarak kullanılıyor: kaydedilmiş rotalarda (`SavedRoute.startLabel`)
/// diskte duruyor ve `MapBloc._isGenericLabel` ona göre karar veriyor.
/// Bu yüzden sabitin kendisi çevrilmez — depolama tokeni olarak sabit kalır,
/// çeviri yalnızca gösterim anında yapılır.
extension LocationLabelL10n on String {
  String displayLabel(AppLocalizations l10n) => switch (this) {
    LocationEntity.selectedLocationLabel => l10n.selectedLocation,
    LocationEntity.currentLocationLabel => l10n.yourLocation,
    _ => this,
  };
}
