import 'package:equatable/equatable.dart';

enum FontCategory { serif, sansSerif }

enum FontSource { bundled, system }

class AppFont extends Equatable {
  const AppFont({
    required this.family,
    required this.source,
    this.category,
  });

  final String family;
  final FontSource source;
  final FontCategory? category;

  @override
  List<Object?> get props => [family, source, category];
}

const kBundledFonts = <AppFont>[
  AppFont(
    family: 'Gelasio',
    source: FontSource.bundled,
    category: FontCategory.serif,
  ),
  AppFont(
    family: 'Merriweather',
    source: FontSource.bundled,
    category: FontCategory.serif,
  ),
  AppFont(
    family: 'General Sans',
    source: FontSource.bundled,
    category: FontCategory.sansSerif,
  ),
];
