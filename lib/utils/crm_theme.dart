import 'package:flutter/material.dart';

/// Official Amar Foods B2B CRM color tokens derived directly from
/// `assets/images/amar_foods_logo.png`:
/// - Primary ("Amar" Onion Plum / Deep Magenta): #7D245E, #540B30, #A64787
/// - Secondary ("FOODS" Leaf Green): #009846
/// - Clean White / Soft Plum Canvas + International Blue for Export distinction.
class CrmColors {
  // Primary Brand Colors (Logo "Amar" Plum — aliased to navy tokens for consistency)
  static const Color brandPlum = Color(0xFF7D245E);
  static const Color brandPlumDark = Color(0xFF540B30);
  static const Color brandPlumLight = Color(0xFFA64787);
  static const Color brandPlumTint = Color(0xFFE5CADD);
  static const Color brandGreen = Color(0xFF009846);

  static const Color navy = brandPlum;
  static const Color navyDark = brandPlumDark;
  static const Color navyLight = brandPlumLight;

  static const Color canvas = Color(0xFFFAF7FA);
  static const Color surface = Colors.white;
  static const Color border = Color(0xFFEBDCE6);
  static const Color textPrimary = Color(0xFF1F1220);
  static const Color textSecondary = Color(0xFF4B3D4E);
  static const Color textMuted = Color(0xFF746477);

  // Market accents
  static const Color internationalBlue = Color(0xFF2563EB);
  static const Color internationalBg = Color(0xFFEFF6FF);
  static const Color internationalBorder = Color(0xFFBFDBFE);

  static const Color domesticGreen = brandGreen;
  static const Color domesticBg = Color(0xFFECFDF3);
  static const Color domesticBorder = Color(0xFFA7F3D0);

  // Semantic accents
  static const Color warningAmber = Color(0xFFD97706);
  static const Color warningBg = Color(0xFFFFFBEB);
  static const Color dangerRed = Color(0xFFDC2626);
  static const Color dangerBg = Color(0xFFFEF2F2);
  static const Color lunchSlate = Color(0xFF540B30);
}
