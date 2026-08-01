import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helmove/core/enums/user_tier.dart';
import 'package:helmove/features/plan/presentation/widgets/plan_detail_card.dart';
import 'package:helmove/features/plan/presentation/widgets/plan_model.dart';
import 'package:helmove/l10n/app_localizations.dart';

/// Fiyat satırı eskiden aynı Row içinde hem `Flexible` (fiyat) hem `Spacer`
/// barındırıyordu; ikisi de flex:1 olduğu için boş alan yarı yarıya bölünüyor
/// ve fiyat "₺49…" diye kesiliyordu. Rozet artık kendi genişliğini alıyor,
/// kalan alanın tamamı fiyata gidiyor.
Widget _wrap(Widget child) => MaterialApp(
  locale: const Locale('tr'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: SizedBox(height: 600, child: child)),
);

PlanModel _plan({required String price, int? savingsPercent, String? badge}) =>
    PlanModel(
      title: 'Plus Yıllık',
      price: price,
      period: '/yıl',
      features: const ['GPX aktarımı', 'Canlı konum'],
      productId: 'plus_yearly_1',
      tier: UserTier.plus,
      savingsPercent: savingsPercent,
      badge: badge,
    );

void main() {
  group('PlanDetailCard fiyat satırı', () {
    testWidgets('dar ekranda tasarruf rozetiyle birlikte taşmaz', (
      tester,
    ) async {
      // iPhone SE genişliği — en sıkışık gerçek senaryo.
      tester.view.physicalSize = const Size(320 * 3, 700 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrap(
          PlanDetailCard(
            plan: _plan(price: '₺1.499,99', savingsPercent: 30),
            isActive: false,
            isPurchasing: false,
            onBuyTap: () {},
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('₺1.499,99'), findsOneWidget);
      expect(find.text('%30 tasarruf'), findsOneWidget);

      // Asıl kontrol: fiyat metni "…" ile kısaltılmamış olmalı. Eski düzende
      // (Flexible + Spacer) bu bayrak true dönüyordu; find.text kesilmeyi
      // göremediği için tek anlamlı regresyon koruması bu.
      final price = tester.renderObject<RenderParagraph>(
        find.text('₺1.499,99'),
      );
      expect(
        price.didExceedMaxLines,
        isFalse,
        reason: 'Fiyat kesiliyor — rozet fiyata ayrılan alanı yiyor.',
      );
    });

    testWidgets('rozet yokken de sorunsuz çizilir', (tester) async {
      await tester.pumpWidget(
        _wrap(
          PlanDetailCard(
            plan: _plan(price: '₺99,99'),
            isActive: false,
            isPurchasing: false,
            onBuyTap: () {},
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('₺99,99'), findsOneWidget);
      expect(find.text('/yıl'), findsOneWidget);
    });

    testWidgets('backend rozeti tasarruf yoksa gösterilir', (tester) async {
      await tester.pumpWidget(
        _wrap(
          PlanDetailCard(
            plan: _plan(price: '₺49,99', badge: 'En Popüler'),
            isActive: false,
            isPurchasing: false,
            onBuyTap: () {},
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('En Popüler'), findsOneWidget);
    });
  });
}
