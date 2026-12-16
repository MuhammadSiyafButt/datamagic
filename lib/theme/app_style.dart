// Shared design tokens for DataMagic Lite: colors, type, spacing, helpers.
//
// Every screen reads from this file so the whole app stays consistent.
import 'package:flutter/material.dart';

const String kFontFamily = 'BeVietnamPro';

// ---------- Colors ----------
// Ink is the deep indigo used for the dashboard hero and the login header.
const Color kInkColor = Color(0xFF1B1745);
const Color kPrimaryColor = Color(0xFF6A4CFF);
const Color kPrimaryDark = Color(0xFF4A32D4);
const Color kPrimaryLight = Color(0xFFEEEAFF);

// Chart / status colors
const Color kAccentColor = Color(0xFF14B8A0); // teal
const Color kAmberColor = Color(0xFFF5A524);
const Color kCoralColor = Color(0xFFFF6B7A);
const Color kSkyColor = Color(0xFF3AA6FF);

const Color kBackgroundColor = Color(0xFFF4F5FA);
const Color kSurfaceColor = Colors.white;
const Color kBorderColor = Color(0xFFE6E7F2);
const Color kTextPrimaryColor = Color(0xFF16143A);
const Color kTextSecondaryColor = Color(0xFF6F6D8F);
const Color kErrorColor = Color(0xFFE5484D);

/// Colors used for categories in charts, in a fixed order.
const List<Color> kChartPalette = [
  kPrimaryColor,
  kAccentColor,
  kAmberColor,
  kCoralColor,
  kSkyColor,
];

const LinearGradient kPrimaryGradient = LinearGradient(
  colors: [Color(0xFF7D62FF), Color(0xFF5436E8)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

const LinearGradient kInkGradient = LinearGradient(
  colors: [Color(0xFF2A2468), Color(0xFF17133F)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

// ---------- Radii ----------
const double kRadiusPanel = 24;
const double kRadiusControl = 14;

// ---------- Text styles (Be Vietnam Pro) ----------
const TextStyle kDisplayStyle = TextStyle(
  fontFamily: kFontFamily,
  fontSize: 30,
  fontWeight: FontWeight.w700,
  height: 1.15,
  letterSpacing: -0.6,
  color: kTextPrimaryColor,
);

const TextStyle kHeadingStyle = TextStyle(
  fontFamily: kFontFamily,
  fontSize: 24,
  fontWeight: FontWeight.w700,
  height: 1.2,
  letterSpacing: -0.3,
  color: kTextPrimaryColor,
);

const TextStyle kTitleStyle = TextStyle(
  fontFamily: kFontFamily,
  fontSize: 17,
  fontWeight: FontWeight.w600,
  height: 1.25,
  color: kTextPrimaryColor,
);

const TextStyle kBodyStyle = TextStyle(
  fontFamily: kFontFamily,
  fontSize: 14.5,
  height: 1.45,
  color: kTextPrimaryColor,
);

const TextStyle kCaptionStyle = TextStyle(
  fontFamily: kFontFamily,
  fontSize: 13,
  height: 1.4,
  color: kTextSecondaryColor,
);

const TextStyle kLabelStyle = TextStyle(
  fontFamily: kFontFamily,
  fontSize: 12,
  fontWeight: FontWeight.w500,
  color: kTextSecondaryColor,
);

const TextStyle kAxisStyle = TextStyle(
  fontFamily: kFontFamily,
  fontSize: 11,
  fontWeight: FontWeight.w500,
  color: kTextSecondaryColor,
);

const TextStyle kButtonStyle = TextStyle(
  fontFamily: kFontFamily,
  fontSize: 15,
  fontWeight: FontWeight.w600,
  color: Colors.white,
);

// ---------- Padding ----------
const EdgeInsets kPaddingScreen = EdgeInsets.all(20.0);
const EdgeInsets kPaddingScreenSmall = EdgeInsets.all(16.0);
const EdgeInsets kPaddingCard = EdgeInsets.all(16.0);
const EdgeInsets kPaddingHorizontal16 = EdgeInsets.symmetric(horizontal: 16.0);
const EdgeInsets kPaddingVertical8 = EdgeInsets.symmetric(vertical: 8.0);

// ---------- Spacing ----------
const double kSpacingSmall = 8.0;
const double kSpacingMedium = 16.0;
const double kSpacingLarge = 24.0;

/// White panel with a hairline border. Used for chart cards and list groups.
final BoxDecoration kPanelDecoration = BoxDecoration(
  color: kSurfaceColor,
  borderRadius: BorderRadius.circular(kRadiusPanel),
  border: Border.all(color: kBorderColor),
);

// ---------- Number formatting ----------
final RegExp _thousands = RegExp(r'\B(?=(\d{3})+(?!\d))');

/// 1250 -> "1,250"
String formatInt(int n) =>
    n.toString().replaceAllMapped(_thousands, (m) => ',');

/// 1280 -> "$1,280", 245.6 with decimals: 2 -> "$245.60"
String formatMoney(double v, {int decimals = 0}) {
  final parts = v.toStringAsFixed(decimals).split('.');
  final whole = parts[0].replaceAllMapped(_thousands, (m) => ',');
  final fraction = parts.length > 1 ? '.${parts[1]}' : '';
  return '\$$whole$fraction';
}

String _trimZero(String s) =>
    s.endsWith('.0') ? s.substring(0, s.length - 2) : s;

/// 2800 -> "$2.8K", 1000 -> "$1K", 950 -> "$950"
String formatCompactMoney(double v) {
  if (v >= 1000000) return '\$${_trimZero((v / 1000000).toStringAsFixed(1))}M';
  if (v >= 1000) return '\$${_trimZero((v / 1000).toStringAsFixed(1))}K';
  return '\$${v.toStringAsFixed(0)}';
}
