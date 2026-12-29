import 'package:flutter/material.dart';

class AppColors {
  // Bu sınıfın örneklenmesini engelliyoruz
  AppColors._();

  // --- ANA RENKLER (BRAND COLORS) ---
  // 2026 Trendi: "Electric Orange" yerine biraz daha derin, "Burnt Orange" veya "Amber"
  static const Color primary = Color(0xFFFF6F00);      // Ana Turuncu
  static const Color primaryDark = Color(0xFFE65100);  // Koyu Turuncu (Buton basılı hali)
  static const Color primaryLight = Color(0xFFFFD180); // Açık Turuncu (Vurgular)

  // --- LIGHT THEME PALETİ ---
  static const Color lightBackground = Color(0xFFFFFFFF);       // Saf Beyaz
  static const Color lightSurface = Color(0xFFF9F9F9);          // Hafif Kırık Beyaz (Kartlar için)
  static const Color lightSurfaceContainer = Color(0xFFF0F0F0); // Input alanları vb.
  static const Color lightTextPrimary = Color(0xFF1A0604);      // Simsiyah değil, çok koyu gri
  static const Color lightTextSecondary = Color(0xFF757575);    // Yardımcı metinler

  // --- DARK THEME PALETİ (Sıcak Antrasit) ---
  // İçinde çok hafif turuncu/kızıl barındıran koyu gri.
  // Saf siyah (#000000) yerine bu renk gözü daha az yorar ve turuncuyla bütünleşir.
  static const Color darkBackground = Color(0xFF12100E);        // Hafif Turuncu/Kahve tonlu siyah
  static const Color darkSurface = Color(0xFF1C1917);           // Bir tık açığı (Kartlar için)
  static const Color darkSurfaceContainer = Color(0xFF25221F);  // Input alanları
  static const Color darkTextPrimary = Color(0xFFF5F5F5);       // Kırık Beyaz metin
  static const Color darkTextSecondary = Color(0xFFA8A29E);     // Sıcak gri metin

  // --- YARDIMCI RENKLER (SEMANTIC) ---
  static const Color error = Color(0xFFBA1A1A);
  static const Color success = Color(0xFF15803D); // Doğal Yeşil
  static const Color warning = Color(0xFFB45309);
  
  // --- SOCIAL / BRAND ---
  static const Color googleRed = Color(0xFFDB4437);

  // --- SOFT TINTED BUTON TOKEN'LARI (Apple / SwiftUI tarzı, göz yormayan) ---
  // Koyu Tema (#12100E zemin)
  static const Color darkPrimarySoftFill = Color(0x2BFF761A);   // ~%17 turuncu
  static const Color darkPrimarySoftBorder = Color(0x6BFF9242); // ~%42 turuncu
  static const Color darkPrimarySoftText = Color(0xFFFFAE66);   // yumuşak okunaklı turuncu

  static const Color darkNeutralSoftFill = Color(0x0DFFFFFF);   // ~%5 beyaz
  static const Color darkNeutralSoftBorder = Color(0x24FFFFFF); // ~%14 beyaz
  static const Color darkNeutralSoftText = Color(0xFFE7E5E4);

  static const Color darkDangerSoftFill = Color(0x24EF4444);    // ~%14 kırmızı
  static const Color darkDangerSoftBorder = Color(0x57EF4444);  // ~%34 kırmızı
  static const Color darkDangerSoftText = Color(0xFFF87171);

  // Açık Tema (#FFFFFF zemin)
  static const Color lightPrimarySoftFill = Color(0x1FFF6F00);   // ~%12 turuncu
  static const Color lightPrimarySoftBorder = Color(0x57E66610); // ~%34 turuncu
  static const Color lightPrimarySoftText = Color(0xFFC85500);   // yüksek kontrast yanık turuncu

  static const Color lightNeutralSoftFill = Color(0x08000000);   // ~%3 siyah
  static const Color lightNeutralSoftBorder = Color(0x1F000000); // ~%12 siyah
  static const Color lightNeutralSoftText = Color(0xFF292524);

  static const Color lightDangerSoftFill = Color(0x1AEF4444);    // ~%10 kırmızı
  static const Color lightDangerSoftBorder = Color(0x52DC2626);  // ~%32 kırmızı
  static const Color lightDangerSoftText = Color(0xFFB91C1C);
}
