import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:rein_player/common/widgets/rp_snackbar.dart';
import 'package:rein_player/features/developer/controller/developer_log_controller.dart';
import 'package:rein_player/utils/constants/rp_keys.dart';
import 'package:rein_player/utils/local_storage/rp_local_storage.dart';
import 'package:rein_player/utils/localization/locale_keys.dart';

import '../models/dsf_skin.dart';
import '../models/playlist_theme.dart';
import '../models/skin_dialog_colors.dart';
import '../parser/dsf_parser.dart';

/// A skin whose images are decoded and ready to paint.
class LoadedSkin {
  LoadedSkin({
    required this.skin,
    required this.sprite,
    required this.logo,
    this.playlist,
    this.dialog,
  });

  final DsfSkin skin;
  final ui.Image sprite;
  final ui.Image? logo;

  /// `null` when the skin doesn't theme the playlist panel.
  final LoadedPlaylistSkin? playlist;

  /// Colors applied to dialogs; `null` keeps the stock dialog look.
  final SkinDialogColors? dialog;
}

/// The playlist part of a skin: its sprite sheet plus the colors sampled from it.
class LoadedPlaylistSkin {
  LoadedPlaylistSkin(
      {required this.spec, required this.sprite, required this.theme});

  final PlaylistSkinSpec spec;
  final ui.Image sprite;
  final PlaylistTheme theme;
}

/// A skin that has been imported into the app's skin folder.
class InstalledSkin {
  const InstalledSkin({required this.name, required this.path});

  final String name;
  final String path;
}

class SkinController extends GetxController {
  static SkinController get to => Get.find();

  final _storage = RpLocalStorage();

  /// `null` means the built-in ReinPlayer look.
  final Rxn<LoadedSkin> activeSkin = Rxn<LoadedSkin>();
  final RxList<InstalledSkin> installedSkins = <InstalledSkin>[].obs;

  @override
  void onInit() {
    super.onInit();
    _restore();
  }

  String? get activeSkinPath =>
      _storage.readData<String>(RpKeysConstants.activeSkinPathKey);

  Future<Directory> _skinsDir() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, 'skins'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<void> _restore() async {
    try {
      await _refreshInstalled();
      final path = activeSkinPath;
      if (path != null && await File(path).exists()) {
        activeSkin.value = await _load(await File(path).readAsBytes(),
            fallbackName: p.basenameWithoutExtension(path));
      }
    } catch (e) {
      DeveloperLogController.to.log('Failed to restore skin: $e');
      await _storage.removeData(RpKeysConstants.activeSkinPathKey);
      activeSkin.value = null;
    }
  }

  Future<void> _refreshInstalled() async {
    final dir = await _skinsDir();
    final found = <InstalledSkin>[];
    await for (final entity in dir.list()) {
      if (entity is File && p.extension(entity.path).toLowerCase() == '.dsf') {
        found.add(InstalledSkin(
            name: p.basenameWithoutExtension(entity.path), path: entity.path));
      }
    }
    found.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    installedSkins.assignAll(found);
  }

  /// Lets the user pick a `.dsf` file, installs it and activates it.
  Future<void> importSkinFromPicker() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['dsf'],
      dialogTitle: LocaleKeys.menuImportSkin.tr,
    );
    final path = result?.files.single.path;
    if (path == null) return;
    await importSkin(path);
  }

  Future<void> importSkin(String sourcePath) async {
    try {
      final bytes = await File(sourcePath).readAsBytes();
      // Parse + decode first, so a broken file is never installed.
      final loaded = await _load(bytes,
          fallbackName: p.basenameWithoutExtension(sourcePath));

      final dir = await _skinsDir();
      final target = File(p.join(dir.path, _safeFileName(loaded.skin.name)));
      await target.writeAsBytes(bytes, flush: true);

      await _storage.saveData(RpKeysConstants.activeSkinPathKey, target.path);
      activeSkin.value = loaded;
      await _refreshInstalled();

      RpSnackbar.success(
        title: LocaleKeys.snackSkinApplied.tr,
        message: loaded.skin.name,
      );
    } on SkinFormatException catch (e) {
      RpSnackbar.error(message: '${LocaleKeys.snackSkinImportFailed.tr}: $e');
    } catch (e) {
      DeveloperLogController.to.log('Skin import failed: $e');
      RpSnackbar.error(message: LocaleKeys.snackSkinImportFailed.tr);
    }
  }

  Future<void> activateInstalled(InstalledSkin installed) async {
    try {
      final bytes = await File(installed.path).readAsBytes();
      activeSkin.value = await _load(bytes, fallbackName: installed.name);
      await _storage.saveData(RpKeysConstants.activeSkinPathKey, installed.path);
    } catch (e) {
      DeveloperLogController.to.log('Skin load failed: $e');
      RpSnackbar.error(message: LocaleKeys.snackSkinImportFailed.tr);
    }
  }

  Future<void> resetToDefault() async {
    activeSkin.value = null;
    await _storage.removeData(RpKeysConstants.activeSkinPathKey);
  }

  Future<void> deleteInstalled(InstalledSkin installed) async {
    final file = File(installed.path);
    if (await file.exists()) await file.delete();
    if (activeSkinPath == installed.path) await resetToDefault();
    await _refreshInstalled();
  }

  // ---------------------------------------------------------------- helpers

  Future<LoadedSkin> _load(Uint8List bytes, {String? fallbackName}) async {
    final skin = DsfParser.parse(bytes, fallbackName: fallbackName);
    final sprite = await _decode(skin.spriteBytes);
    ui.Image? logo;
    if (skin.logoBytes != null) {
      try {
        logo = await _decode(skin.logoBytes!);
      } catch (_) {
        logo = null; // the logo is optional
      }
    }

    LoadedPlaylistSkin? playlist;
    final spec = skin.playlist;
    if (spec != null && skin.playlistSpriteBytes != null) {
      try {
        final plSprite = await _decode(skin.playlistSpriteBytes!);
        final theme = await _sampleTheme(spec, plSprite);
        playlist = LoadedPlaylistSkin(spec: spec, sprite: plSprite, theme: theme);
      } catch (e) {
        // A broken playlist sprite shouldn't reject the whole skin.
        DeveloperLogController.to.log('Skin playlist theme skipped: $e');
      }
    }

    SkinDialogColors? dialog;
    try {
      dialog = await _sampleDialogColors(skin, sprite, playlist?.theme);
    } catch (e) {
      DeveloperLogController.to.log('Skin dialog colors skipped: $e');
    }

    return LoadedSkin(
      skin: skin,
      sprite: sprite,
      logo: logo,
      playlist: playlist,
      dialog: dialog,
    );
  }

  /// Dialog colors come from the main sprite: the control bar gives the
  /// surface, the (darker) time bar the inset color, and the seek slider's
  /// filled track the accent.
  Future<SkinDialogColors?> _sampleDialogColors(
      DsfSkin skin, ui.Image img, PlaylistTheme? playlist) async {
    final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) return null;

    ui.Color? at(double x, double y) {
      final px = x.round(), py = y.round();
      if (px < 0 || py < 0 || px >= img.width || py >= img.height) return null;
      final i = (py * img.width + px) * 4;
      if (data.getUint8(i + 3) < 200) return null; // skip transparent pixels
      return ui.Color.fromARGB(
          0xFF, data.getUint8(i), data.getUint8(i + 1), data.getUint8(i + 2));
    }

    ui.Color? centerOf(SkinRect r) =>
        r.isEmpty ? null : at(r.left + r.width / 2, r.top + r.height / 2);

    final surface = centerOf(skin.controlsBar.background);
    if (surface == null) return null; // can't build a coherent palette

    final card = centerOf(skin.timelineBar.background) ?? surface;
    final text = skin.timeTextColor;

    ui.Color? accent;
    for (final s in skin.timelineBar.sliders) {
      accent ??= centerOf(s.image);
    }
    for (final s in skin.controlsBar.sliders) {
      accent ??= centerOf(s.image);
    }
    accent ??= playlist?.currentText ?? text;

    return SkinDialogColors(
      surface: surface,
      card: card,
      control: ui.Color.lerp(surface, text, 0.15)!,
      dim: ui.Color.lerp(surface, text, 0.45)!,
      accent: accent,
      onAccent: accent.computeLuminance() > 0.5
          ? const ui.Color(0xFF000000)
          : const ui.Color(0xFFFFFFFF),
      text: text,
      mutedText: ui.Color.lerp(text, surface, 0.35)!,
    );
  }

  /// PotPlayer stores playlist colors as coordinates of pixels in the sprite.
  Future<PlaylistTheme> _sampleTheme(PlaylistSkinSpec spec, ui.Image img) async {
    final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) throw SkinFormatException('Could not read playlist sprite.');

    ui.Color? at(SkinPoint? p) {
      if (p == null || p.x < 0 || p.y < 0 || p.x >= img.width || p.y >= img.height) {
        return null;
      }
      final i = (p.y * img.width + p.x) * 4;
      return ui.Color.fromARGB(
          0xFF, data.getUint8(i), data.getUint8(i + 1), data.getUint8(i + 2));
    }

    ui.Color pick(String key, ui.Color fallback) => at(spec.colorPoints[key]) ?? fallback;

    final background = pick('bkgnd1', const ui.Color(0xFF2A2B33));
    final text = pick('text', const ui.Color(0xFFC4C6D2));
    final tabText = pick('albumTabText', text);

    return PlaylistTheme(
      background: background,
      selectedBackground: pick('selBkgnd', const ui.Color(0xFF2B4966)),
      line: pick('line', background),
      text: text,
      selectedText: pick('selText', text),
      currentText: pick('curText', const ui.Color(0xFF2EA4FF)),
      playedText: pick('playedText', text),
      tabText: tabText,
      tabSelectedText: pick('albumTabSelText', tabText),
      tabBackground: at(spec.tabNormal) ?? background,
      tabSelectedBackground: at(spec.tabSelected) ?? background,
      headerTitle: at(spec.titleColorPoint) ?? text,
    );
  }

  Future<ui.Image> _decode(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      return (await codec.getNextFrame()).image;
    } catch (_) {
      throw SkinFormatException('Could not decode a skin image.');
    }
  }

  String _safeFileName(String name) {
    final cleaned = name.replaceAll(RegExp(r'[^A-Za-z0-9 ._-]'), '').trim();
    return '${cleaned.isEmpty ? 'skin' : cleaned}.dsf';
  }
}
