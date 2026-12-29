import 'package:material_ui/material_ui.dart';

/// Palette of docs/arte.md.
abstract final class GardenColors {
  static const outline = Color(0xFF4A2F27);
  static const drySoil = Color(0xFFB07A4F);
  static const grass = Color(0xFF8DB255);
  static const snow = Color(0xFFDFE9EE);
  static const darkLeaf = Color(0xFF4F7F3F);
  static const cream = Color(0xFFFFF3D9);
  static const nightTint = Color(0x80202C5E);
}

const pixelFont = 'Jersey15';

ThemeData gardenTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: GardenColors.darkLeaf,
    primary: GardenColors.darkLeaf,
    onPrimary: Colors.white,
    surface: GardenColors.cream,
    onSurface: GardenColors.outline,
  );
  const shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(6)),
  );
  const buttonText = TextStyle(fontFamily: pixelFont, fontSize: 20);
  const title = TextStyle(fontFamily: pixelFont, color: GardenColors.outline);
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: GardenColors.cream,
    textTheme: TextTheme(
      headlineSmall: title.copyWith(fontSize: 32),
      titleLarge: title.copyWith(fontSize: 26),
      titleMedium: title.copyWith(fontSize: 21),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: GardenColors.cream,
      foregroundColor: GardenColors.outline,
      titleTextStyle: title.copyWith(fontSize: 28),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: shape,
        textStyle: buttonText,
        minimumSize: const Size(48, 48),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: shape,
        textStyle: buttonText,
        foregroundColor: GardenColors.outline,
        side: const BorderSide(color: GardenColors.outline, width: 2),
        minimumSize: const Size(48, 48),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: GardenColors.cream,
    ),
    dialogTheme: const DialogThemeData(backgroundColor: GardenColors.cream),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: GardenColors.outline,
      contentTextStyle: TextStyle(color: GardenColors.cream, fontSize: 16),
    ),
  );
}

/// Cream box with the brown outline of the sprites.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = 12});

  final Widget child;
  final double padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: GardenColors.cream,
      border: Border.all(color: GardenColors.outline, width: 2),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Padding(padding: EdgeInsets.all(padding), child: child),
  );
}
