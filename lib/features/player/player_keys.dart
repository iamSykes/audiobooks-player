import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../playback/book_player.dart';

/// Keyboard control of the player from anywhere in the app.
class PlayerKeys {
  PlayerKeys(this._player) {
    FocusManager.instance.addEarlyKeyEventHandler(_handle);
  }

  final BookPlayer _player;

  void dispose() => FocusManager.instance.removeEarlyKeyEventHandler(_handle);

  KeyEventResult _handle(KeyEvent event) {
    if (event is KeyUpEvent || _player.book == null) {
      return KeyEventResult.ignored;
    }
    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused != null && focused.mounted) {
      // Typing, and choosing in a menu or dialog, come first.
      if (focused.widget is EditableText ||
          focused.findAncestorWidgetOfExactType<EditableText>() != null ||
          ModalRoute.of(focused) is PopupRoute) {
        return KeyEventResult.ignored;
      }
    }
    final keys = HardwareKeyboard.instance;
    if (keys.isAltPressed || keys.isMetaPressed || keys.isShiftPressed) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final Future<void> Function()? action;
    if (keys.isControlPressed) {
      action = switch (key) {
        LogicalKeyboardKey.arrowLeft => _player.previousChapter,
        LogicalKeyboardKey.arrowRight => _player.nextChapter,
        LogicalKeyboardKey.keyD => _player.addBookmark,
        _ => null,
      };
    } else {
      action = switch (key) {
        // On a focused button, Space presses that button.
        LogicalKeyboardKey.space when !_onControl(focused) => _player.toggle,
        LogicalKeyboardKey.arrowLeft => () => _player.skip(-15),
        LogicalKeyboardKey.arrowRight => () => _player.skip(30),
        LogicalKeyboardKey.bracketLeft => () => _player.setSpeed(
          _player.speed - 0.05,
        ),
        LogicalKeyboardKey.bracketRight => () => _player.setSpeed(
          _player.speed + 0.05,
        ),
        _ => null,
      };
    }
    if (action == null) return KeyEventResult.ignored;
    final repeats =
        key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.bracketLeft ||
        key == LogicalKeyboardKey.bracketRight;
    if (event is KeyDownEvent || (repeats && !keys.isControlPressed)) {
      unawaited(action());
    }
    return KeyEventResult.handled;
  }

  static bool _onControl(BuildContext? context) =>
      context != null &&
      context.mounted &&
      Actions.maybeFind<ActivateIntent>(context) != null;
}
