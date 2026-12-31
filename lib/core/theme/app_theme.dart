import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Brand colours that Material's colour scheme has no role for.
@immutable
class BrandColors extends ThemeExtension<BrandColors> {
  const BrandColors({
    required this.panel,
    required this.onPanel,
    required this.accent,
    required this.onAccent,
    required this.sale,
    required this.success,
  });

  static const light = BrandColors(
    panel: Color(0xFF12402F),
    onPanel: Color(0xFFF1F7F0),
    accent: Color(0xFFDDF05A),
    onAccent: Color(0xFF16261C),
    sale: Color(0xFFB9321F),
    success: Color(0xFF1C7A4F),
  );

  static const dark = BrandColors(
    panel: Color(0xFF1B4A38),
    onPanel: Color(0xFFF1F7F0),
    accent: Color(0xFFDDF05A),
    onAccent: Color(0xFF16261C),
    sale: Color(0xFFFF9A85),
    success: Color(0xFF7FD6A8),
  );

  final Color panel;
  final Color onPanel;
  final Color accent;
  final Color onAccent;
  final Color sale;
  final Color success;

  @override
  BrandColors copyWith() => this;

  @override
  BrandColors lerp(BrandColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return BrandColors(
      panel: mix(panel, other.panel),
      onPanel: mix(onPanel, other.onPanel),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      sale: mix(sale, other.sale),
      success: mix(success, other.success),
    );
  }
}

extension ThemeShortcuts on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
  BrandColors get brand => Theme.of(this).extension<BrandColors>()!;

  /// The background behind a product, tinted by the product's own colour.
  Color tileColor(int argb) {
    final dark = Theme.of(this).brightness == Brightness.dark;
    return Color.alphaBlend(
      Color(argb).withValues(alpha: dark ? 0.30 : 0.22),
      dark ? const Color(0xFF1A2420) : Colors.white,
    );
  }
}

abstract final class AppTheme {
  static const controlRadius = 14.0;
  static const tileRadius = 20.0;

  static ThemeData light() => _build(
    ColorScheme.fromSeed(seedColor: const Color(0xFF12402F)).copyWith(
      primary: const Color(0xFF12402F),
      onPrimary: Colors.white,
      surface: const Color(0xFFF7F9F7),
      onSurface: const Color(0xFF14211B),
      onSurfaceVariant: const Color(0xFF51605A),
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: Colors.white,
      surfaceContainer: const Color(0xFFEEF2EE),
      surfaceContainerHigh: const Color(0xFFE7ECE8),
      surfaceContainerHighest: const Color(0xFFDFE6E1),
      outlineVariant: const Color(0xFFD5DDD8),
      secondaryContainer: const Color(0xFFDDF05A),
      onSecondaryContainer: const Color(0xFF16261C),
    ),
    BrandColors.light,
  );

  static ThemeData dark() => _build(
    ColorScheme.fromSeed(
      seedColor: const Color(0xFF12402F),
      brightness: Brightness.dark,
    ).copyWith(
      primary: const Color(0xFFDDF05A),
      onPrimary: const Color(0xFF16261C),
      surface: const Color(0xFF0E1512),
      onSurface: const Color(0xFFE9F0EB),
      onSurfaceVariant: const Color(0xFFA5B3AC),
      surfaceContainerLowest: const Color(0xFF0A100D),
      surfaceContainerLow: const Color(0xFF151E1A),
      surfaceContainer: const Color(0xFF19231E),
      surfaceContainerHigh: const Color(0xFF202B26),
      surfaceContainerHighest: const Color(0xFF2A3731),
      outlineVariant: const Color(0xFF33413A),
      secondaryContainer: const Color(0xFFDDF05A),
      onSecondaryContainer: const Color(0xFF16261C),
    ),
    BrandColors.dark,
  );

  static ThemeData _build(ColorScheme scheme, BrandColors brand) {
    final base = ThemeData(colorScheme: scheme);
    // ThemeData's own text theme has no sizes until a widget localises it, and
    // component themes below need them.
    final sized = Typography.englishLike2021.merge(base.textTheme);
    final text = sized.copyWith(
      headlineMedium: sized.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
        height: 1.1,
      ),
      headlineSmall: sized.headlineSmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        height: 1.15,
      ),
      titleLarge: sized.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      titleMedium: sized.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
      ),
      titleSmall: sized.titleSmall?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
      ),
    );
    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(controlRadius),
    );
    final dark = scheme.brightness == Brightness.dark;
    const buttonSize = Size(64, 52);

    return base.copyWith(
      extensions: [brand],
      scaffoldBackgroundColor: scheme.surface,
      textTheme: text,
      appBarTheme: AppBarThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 20,
        titleTextStyle: text.titleLarge?.copyWith(color: scheme.onSurface),
        systemOverlayStyle:
            (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
                .copyWith(statusBarColor: Colors.transparent),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          shape: controlShape,
          textStyle: text.titleMedium,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          shape: controlShape,
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.outline),
          textStyle: text.titleMedium,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: text.titleSmall,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outlineVariant),
        backgroundColor: scheme.surfaceContainerLow,
        selectedColor: scheme.secondaryContainer,
        labelStyle: text.labelLarge?.copyWith(color: scheme.onSurface),
        secondaryLabelStyle: text.labelLarge?.copyWith(
          color: scheme.onSecondaryContainer,
        ),
        showCheckmark: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        elevation: 0,
        height: 68,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surfaceContainerLow,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: controlShape,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        showDragHandle: true,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        space: 1,
        thickness: 1,
      ),
    );
  }
}
