import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/platform/system_fonts.dart';
import '../../shared/presentation/widgets/ui/inputs/app_input_option.dart';

// TODO: add favorites (cache with shared_preferences)
// TODO: add filter for serif/sanserif
// TODO: add recent picked (cache with shared_preferences)
class FontPickerV2 extends StatelessWidget {
  const FontPickerV2({
    super.key,
    this.selectedFontFamily,
    required this.onChanged,
  });

  final String? selectedFontFamily;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return AppInputOption<String>(
      maxMenuHeight: 350,
      searchable: true,
      leading: const Icon(LucideIcons.type),
      value: selectedFontFamily,
      knownItems: [
        if (selectedFontFamily != null)
          AppDropdownItem(
            value: selectedFontFamily,
            label: selectedFontFamily!,
          ),
      ],
      itemsLoader: () async {
        final fonts = await loadAppFonts();
        return fonts
            .map((f) => AppDropdownItem(
                value: f.family,
                label: f.family,
                customTextStyle: TextStyle(fontFamily: f.family)))
            .toList();
      },
      onChanged: onChanged,
    );
  }
}
