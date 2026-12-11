import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:rein_player/features/skin/controller/skin_controller.dart';
import 'package:rein_player/features/skin/models/skin_dialog_colors.dart';
import 'package:rein_player/utils/constants/rp_colors.dart';
import 'package:rein_player/utils/theme/theme.dart';

/// Colors for dialogs and modals.
///
/// Without a skin every getter returns the constant the dialogs used before,
/// so the stock look is unchanged. With a PotPlayer skin they return colors
/// sampled from it. These are getters, not constants: dialogs are built when
/// they open, so they always see the skin that is active at that moment.
class RpDialogColors {
  RpDialogColors._();

  static SkinDialogColors? get _skin {
    if (!Get.isRegistered<SkinController>()) return null;
    return SkinController.to.activeSkin.value?.dialog;
  }

  /// Dialog background (the `RpColors.gray_900` family).
  static Color get surface => _skin?.surface ?? RpColors.gray_900;

  /// Dialog background where the stock look used `Colors.grey[900]`.
  static Color get surfaceGrey => _skin?.surface ?? Colors.grey[900]!;

  /// Inset areas: text fields, chips, tiles (`RpColors.gray_800`).
  static Color get card => _skin?.card ?? RpColors.gray_800;

  /// Neutral button fill (`RpColors.black_600`).
  static Color get control => _skin?.control ?? RpColors.black_600;

  /// Borders and hint text (`RpColors.black_500`).
  static Color get dim => _skin?.dim ?? RpColors.black_500;

  /// Floating field labels (`RpColors.black_600` as a text color).
  static Color get hintText => _skin?.dim ?? RpColors.black_600;

  static Color get accent => _skin?.accent ?? RpColors.accent;

  /// Foreground for filled accent buttons: the skin's readable color, or
  /// [stock] (what that button used before) when no skin is active.
  static Color onAccentOr(Color stock) => _skin?.onAccent ?? stock;

  /// Primary text (`RpColors.white`).
  static Color get text => _skin?.text ?? RpColors.white;

  /// Secondary text (`RpColors.white_300` / `RpColors.black_300`).
  static Color get mutedText => _skin?.mutedText ?? RpColors.white_300;
}

/// Gives a dialog the app theme.
///
/// The app theme is only installed on `MaterialApp.home`, but dialogs open as
/// separate routes outside it, so inside them `Theme.of(context)` doesn't find
/// the app's white text theme and falls back to default (dark) text. This
/// wrapper restores it. With a skin active it also recolors text, buttons,
/// sliders, switches and inputs from the skin's dialog palette.
class RpDialogTheme extends StatelessWidget {
  const RpDialogTheme({super.key, required this.builder});

  /// Receives a context *below* the theme, so `Theme.of(context)` calls made
  /// while building the dialog see the dialog theme. (A plain `child:` would
  /// be built with the caller's context, which is above the theme.)
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    return Theme(data: _themeData(), child: Builder(builder: builder));
  }

  static ThemeData _themeData() {
    final base = RpAppTheme.darkTheme;
    final skin = Get.isRegistered<SkinController>()
        ? SkinController.to.activeSkin.value?.dialog
        : null;
    if (skin == null) return base;

    final text = base.textTheme.apply(
      bodyColor: skin.text,
      displayColor: skin.text,
    );
    return base.copyWith(
      textTheme: text.copyWith(
        bodySmall: text.bodySmall?.copyWith(color: skin.mutedText),
        labelMedium: text.labelMedium?.copyWith(color: skin.mutedText),
      ),
      colorScheme: base.colorScheme.copyWith(
        primary: skin.accent,
        onPrimary: skin.onAccent,
        secondary: skin.accent,
        surface: skin.surface,
        onSurface: skin.text,
        outline: skin.dim,
      ),
      iconTheme: IconThemeData(color: skin.text),
      dividerColor: skin.dim,
      dialogTheme: DialogThemeData(backgroundColor: skin.surface),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: skin.accent),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: skin.control,
          foregroundColor: skin.text,
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(cursorColor: skin.accent),
    );
  }
}
