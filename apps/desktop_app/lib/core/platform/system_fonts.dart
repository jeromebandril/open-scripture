import 'dart:io' show Platform;

import 'package:flutter/services.dart';

import '../../shared/domain/entities/app_font.dart';

const _channel = MethodChannel('app/system_fonts');

Future<List<String>> _listSystemFonts() async {
  if (!Platform.isWindows) return const [];
  final families = await _channel.invokeListMethod<String>('listFamilies') ??
      const <String>[];
  return families.toSet().toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
}

/// Load all available fonts, merge bundled with system fonts
Future<List<AppFont>> loadAppFonts({
  Future<List<String>> Function() loadSystem = _listSystemFonts,
}) async {
  final bundled = kBundledFonts.map((f) => f.family.toLowerCase()).toSet();
  final system = await loadSystem();
  return [
    ...kBundledFonts,
    for (final family in system)
      if (!bundled.contains(family.toLowerCase()))
        AppFont(family: family, source: FontSource.system),
  ];
}
