import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:rein_player/features/skin/controller/skin_controller.dart';
import 'package:rein_player/utils/constants/rp_colors.dart';

class RpNoMediaPlaceholder extends StatelessWidget {
  const RpNoMediaPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    // Show the active skin's splash logo, if it ships one.
    return Obx(() {
      final logo = SkinController.to.activeSkin.value?.logo;
      if (logo != null) {
        return SizedBox.expand(
          child: RawImage(image: logo, fit: BoxFit.cover),
        );
      }
      return _defaultPlaceholder();
    });
  }

  Widget _defaultPlaceholder() {
    return Center(
      child: RichText(
        text: const TextSpan(
          children: [
            TextSpan(text: "R", style: TextStyle(color: RpColors.accent, fontSize: 50)),
            TextSpan(text: "einPlayer", style: TextStyle(fontSize: 25, color: RpColors.gray_800))
          ],
        ),
      ),
    );
  }
}
