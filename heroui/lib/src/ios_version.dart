import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;

final heroIosMajorVersion = !kIsWeb && Platform.isIOS
    ? int.tryParse(
            RegExp(r'\d+').stringMatch(Platform.operatingSystemVersion) ?? '',
          ) ??
          0
    : 0;
