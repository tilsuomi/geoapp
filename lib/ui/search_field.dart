import 'package:material_ui/material_ui.dart';

import '../app/theme/tokens.dart';
import '../core/text/normalize.dart';
import 'pixel.dart';

/// Filter field for study lists. Matching ignores case, accents and
/// punctuation, the same way quiz answers do.
class SearchField extends StatelessWidget {
  const SearchField({super.key, required this.hint, required this.onChanged});

  final String hint;
  final ValueChanged<String> onChanged;

  /// True when [query] appears in one of [texts].
  static bool matches(String query, Iterable<String> texts) {
    final q = normalizeAnswer(query);
    return q.isEmpty || texts.any((t) => normalizeAnswer(t).contains(q));
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return DecoratedBox(
      decoration: pixelPanel(p, raised: false),
      child: TextField(
        onChanged: onChanged,
        autocorrect: false,
        style: TextStyles.body.copyWith(color: p.label),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyles.body.copyWith(color: p.tertiaryLabel),
          prefixIcon: Center(widthFactor: 1, child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.m),
            child: PixelIcon(PixelGlyph.search, size: 18, color: p.secondaryLabel),
          )),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: Space.m),
        ),
      ),
    );
  }
}
