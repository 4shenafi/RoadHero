import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // ─── Primary — Deep Teal (trust, reliability, calm) ───
  static const Color primary = Color(0xFF006D6B);
  static const Color primaryLight = Color(0xFF009997);
  static const Color primaryDark = Color(0xFF004F4E);

  // Legacy aliases → point to new primary so existing screens don't break
  static const Color primaryBlue = primary;
  static const Color actionOrange = primary; // was orange, now teal for CTAs

  // ─── Surface ──────────────────────────────────────────
  static const Color background = Color(0xFFF5F7FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF0F4F8);
  static const Color greyHighlight = surfaceVariant;

  // ─── Status ───────────────────────────────────────────
  static const Color emergency = Color(0xFFD32F2F);
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFCF8600);  // muted amber, not orange
  static const Color info = Color(0xFF1565C0);
  static const Color error = Color(0xFFD32F2F);
  static const Color disabled = Color(0xFFB0BAC8);

  // ─── Text ─────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF1A2332);
  static const Color textSecondary = Color(0xFF5A6980);
  static const Color textDisabled = Color(0xFFB0BAC8);
  static const Color textHint = Color(0xFF9CA3AF);

  // ─── Accent (teal-derived) ────────────────────────────
  static const Color accentAmber = primaryLight; // legacy compat
  static const Color accentGold = primaryLight;  // legacy compat
  static const Color accent = primaryLight;

  // ─── UI Elements ──────────────────────────────────────
  static const Color border = Color(0xFFE5E7EB);
  static const Color divider = Color(0xFFF0F4F8);
  static const Color cardShadow = Color(0x0F1A2332);
  static const Color inputFill = Color(0xFFF0F4F8);
  static const Color shimmerBase = Color(0xFFE5E7EB);
  static const Color shimmerHighlight = Color(0xFFF3F4F6);
  static const Color secondary = Color(0xFF5A6980);

  // ─── Semantic backgrounds ─────────────────────────────
  static const Color successBg = Color(0x1A2E7D32);
  static const Color warningBg = Color(0x1AE65100);
  static const Color errorBg = Color(0x1AD32F2F);

  // ─── Map pins ─────────────────────────────────────
  static const Color pinDefault = Color(0xFF006D6B);
  static const Color pinSelected = Color(0xFF004F4E);
  static const Color pinEmergency = Color(0xFFD32F2F);

  // ─── Gradients ────────────────────────────────────
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF004F4E), Color(0xFF006D6B), Color(0xFF008B89)],
  );

  static const LinearGradient cardGlow = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF006D6B), Color(0xFF009997)],
  );

  static const LinearGradient darkCard = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1A2332), Color(0xFF2D3748)],
  );

  // ─── Glassmorphism ────────────────────────────────
  static Color get glassFill => Colors.white.withValues(alpha: 0.12);
  static Color get glassBorder => Colors.white.withValues(alpha: 0.2);
  static Color get glassOverlay => Colors.white.withValues(alpha: 0.06);

  // ─── Shadows ──────────────────────────────────────
  static List<BoxShadow> get cardShadows => [
    BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2)),
    BoxShadow(color: Color(0x05000000), blurRadius: 24, offset: Offset(0, 8)),
  ];

  static List<BoxShadow> get elevatedShadows => [
    BoxShadow(color: Color(0x12000000), blurRadius: 12, offset: Offset(0, 4)),
    BoxShadow(color: Color(0x08000000), blurRadius: 32, offset: Offset(0, 12)),
  ];

  static List<BoxShadow> get glowShadow => [
    BoxShadow(color: primary.withValues(alpha: 0.25), blurRadius: 16, offset: Offset(0, 6)),
  ];
}
