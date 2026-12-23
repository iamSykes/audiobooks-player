import 'dart:async';

import 'package:flutter/services.dart';

/// The other side is in MainActivity.kt.
const androidBackground = MethodChannel('audiobooks/background');

/// Tells Android about work in the background. That work itself matters more,
/// so nothing is reported when this fails.
void tellAndroid(String method, [Object? arguments]) => unawaited(
  androidBackground
      .invokeMethod<void>(method, arguments)
      .catchError(
        (_) {},
        test: (e) => e is PlatformException || e is MissingPluginException,
      ),
);
