import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme/tokens.dart';
import '../ui/pixel.dart';
import '../ui/tab_page.dart';

/// Shown for an address the app does not know: an old or mistyped link.
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Scaffold(
      body: TabPage(
        atlas: const Offset(7, 7),
        title: 'Lost at sea',
        subtitle: 'Page not found',
        maxWidth: 760,
        slivers: [
          SliverToBoxAdapter(
            child: Text(
              "That link isn't on the map. It may be old or mistyped.",
              style: TextStyles.body.copyWith(color: p.label),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: Space.xl)),
          SliverToBoxAdapter(
            child: Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: 280,
                child: PixelButton(
                  label: 'Back to Geotopia',
                  icon: PixelGlyph.home,
                  onTap: () => context.go('/'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
