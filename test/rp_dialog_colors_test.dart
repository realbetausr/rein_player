import 'package:flutter_test/flutter_test.dart';
import 'package:rein_player/common/widgets/rp_dialog_colors.dart';
import 'package:rein_player/utils/constants/rp_colors.dart';

void main() {
  // With no skin controller registered, dialogs must keep their stock colors.
  test('RpDialogColors falls back to the stock palette without a skin', () {
    expect(RpDialogColors.accent, RpColors.accent);
    expect(RpDialogColors.surface, RpColors.gray_900);
    expect(RpDialogColors.card, RpColors.gray_800);
    expect(RpDialogColors.control, RpColors.black_600);
    expect(RpDialogColors.dim, RpColors.black_500);
    expect(RpDialogColors.hintText, RpColors.black_600);
    expect(RpDialogColors.text, RpColors.white);
    expect(RpDialogColors.mutedText, RpColors.white_300);
    expect(RpDialogColors.onAccentOr(RpColors.black), RpColors.black);
  });
}
