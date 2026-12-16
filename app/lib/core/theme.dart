import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Premium light palette: warm paper canvas, white cards, ink text, one amber accent.
class C {
  static const concrete = Color(0xFFF5F4F0); // canvas
  static const surface = Color(0xFFFFFFFF);
  static const chip = Color(0xFFF0EEE8); // quiet fill
  static const graphite = Color(0xFF16191D); // ink
  static const steel = Color(0xFF6B717A); // muted text
  static const line = Color(0xFFE8E6DF); // hairline
  static const yellow = Color(0xFFFFB81C); // amber accent
  static const amberSoft = Color(0xFFFFF3D1);
  static const green = Color(0xFF1F9D63);
  static const greenSoft = Color(0xFFE3F5EC);
  static const red = Color(0xFFE5483B);
  static const redSoft = Color(0xFFFDE9E6);
  static const orange = Color(0xFFE8770F);
  static const blue = Color(0xFF3B6EF5);
}

const double rSmall = 12;
const double rBig = 20;

/// Layered soft shadows: a hairline contact shadow plus a wide ambient one.
const kShadow = [
  BoxShadow(color: Color(0x0A101828), blurRadius: 2, offset: Offset(0, 1)),
  BoxShadow(color: Color(0x14101828), blurRadius: 28, spreadRadius: -8, offset: Offset(0, 14)),
];
const kShadowLift = [
  BoxShadow(color: Color(0x14101828), blurRadius: 4, offset: Offset(0, 2)),
  BoxShadow(color: Color(0x26101828), blurRadius: 40, spreadRadius: -10, offset: Offset(0, 22)),
];

/// Motion: three durations, one curve.
const dFast = Duration(milliseconds: 120);
const dMid = Duration(milliseconds: 200);
const dSlow = Duration(milliseconds: 320);
const kCurve = Curves.easeOutCubic;

TextStyle _t(double size, FontWeight w, {Color? color, double? height, double? ls}) =>
    GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: w,
      color: color ?? C.graphite,
      height: height,
      letterSpacing: ls,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

class T {
  static TextStyle h1 = _t(26, FontWeight.w800, height: 1.1, ls: -0.6);
  static TextStyle h2 = _t(18, FontWeight.w700, height: 1.2, ls: -0.3);
  static TextStyle body = _t(14.5, FontWeight.w500, height: 1.35);
  static TextStyle small = _t(12.5, FontWeight.w500, color: C.steel, height: 1.3);
  static TextStyle label = _t(11, FontWeight.w700, color: C.steel, ls: 0.6);
  static TextStyle big = _t(40, FontWeight.w800, height: 1.0, ls: -1);
  static TextStyle mono(double size, {Color? color, FontWeight w = FontWeight.w700}) =>
      GoogleFonts.jetBrainsMono(fontSize: size, fontWeight: w, color: color ?? C.graphite, letterSpacing: -0.5);
  static TextStyle btn = _t(16, FontWeight.w700, ls: -0.2);
}

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: C.concrete,
    colorScheme: ColorScheme.fromSeed(
      seedColor: C.yellow,
      brightness: Brightness.light,
      primary: C.graphite,
      secondary: C.yellow,
      surface: C.surface,
    ),
    dividerColor: C.line,
    splashFactory: NoSplash.splashFactory,
  );
}
