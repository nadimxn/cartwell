import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

/// A product illustration. The artwork uses `currentColor` for its main
/// surfaces, so one file covers every colour option.
class ProductArt extends StatelessWidget {
  const ProductArt({required this.art, required this.argb, super.key});

  final String art;
  final int argb;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/products/$art.svg',
    theme: SvgTheme(currentColor: Color(argb)),
    excludeFromSemantics: true,
  );
}

/// The illustration on its tinted background, as used in lists.
class ProductThumb extends StatelessWidget {
  const ProductThumb({
    required this.art,
    required this.argb,
    this.size = 76,
    super.key,
  });

  final String art;
  final int argb;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: EdgeInsets.all(size * 0.12),
    decoration: BoxDecoration(
      color: context.tileColor(argb),
      borderRadius: BorderRadius.circular(AppTheme.controlRadius),
    ),
    child: ProductArt(art: art, argb: argb),
  );
}
