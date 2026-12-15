import 'package:flutter/foundation.dart' show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../ui/list_row.dart';
import '../../ui/tab_page.dart';

/// Shown in About, and kept in step with pubspec.yaml by a test.
const appVersion = '1.0.1';

/// Where everything in the app comes from, and on what terms. The country
/// data is ODbL, which requires this attribution.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const _credits = [
    (
      'Countries',
      'Names, capitals, regions, areas and neighbours from mledoze/countries, '
          'made available under the Open Database License (ODbL) 1.0. '
          'Geotopia’s country data is derived from it and shared under the same licence.',
      'github.com/mledoze/countries · opendatacommons.org/licenses/odbl/1-0',
    ),
    (
      'Maps and shapes',
      'Country borders and coastlines from Natural Earth 1:10m, public domain, via the world-atlas package.',
      'naturalearthdata.com',
    ),
    (
      'United States',
      'State outlines from US Census Bureau cartographic boundary files (public domain). '
          'State names and capitals from Wikidata (CC0).',
      'census.gov · wikidata.org',
    ),
    (
      'Flags',
      'Country flags from hampusborgos/country-flags, and state flags from Wikimedia Commons. '
          'National flags are in the public domain; some countries restrict how their flag may be used.',
      'github.com/hampusborgos/country-flags · commons.wikimedia.org',
    ),
    (
      'Population',
      'World Bank, population total 2024 (CC BY 4.0); Wikidata (CC0) for Taiwan and Vatican City.',
      'data.worldbank.org',
    ),
    (
      'Flag difficulty',
      'How often each flag’s Wikipedia article was read in 2025, from the Wikimedia pageviews API.',
      'wikimedia.org',
    ),
    (
      'Facts of the day',
      'Written for Geotopia and checked against Wikipedia (CC BY-SA 4.0); each fact’s source is kept with it.',
      'wikipedia.org',
    ),
    (
      'Typefaces',
      'Bungee by David Jonathan Ross, Chakra Petch by Cadson Demak, and Rubik by Hubert and Fischer, '
          'all under the SIL Open Font License 1.1.',
      'github.com/djrrb/Bungee · github.com/m4rc1e/Chakra-Petch · github.com/googlefonts/rubik',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Scaffold(
      body: TabPage(
        atlas: const Offset(40, -10),
        title: 'About',
          maxWidth: 760,
        subtitle: 'Geotopia $appVersion',
        onBack: () => context.pop(),
        slivers: [
          SliverToBoxAdapter(
            child: Text(
              'Learn every country: its place on the map, its flag, its capital and its shape. '
              'Everything stays on this device.',
              style: TextStyles.body.copyWith(color: p.label),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
          const SliverToBoxAdapter(child: SectionLabel('Privacy')),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Geotopia has no accounts, ads, tracking, analytics or cookies, and sends nothing about you anywhere. '
                  'Your results and settings are saved only on this device (in the browser, for the web app). '
                  'Erase them any time in Settings, Your data. '
                  'The Mac and Windows apps ask GitHub at launch whether a newer version is out, and send nothing else.',
                  style: TextStyles.callout.copyWith(color: p.secondaryLabel),
                ),
                const SizedBox(height: Space.xs),
                SelectableText(
                  'tilsuomi.github.io/geoapp/privacy.html',
                  style: TextStyles.footnote.copyWith(color: p.accent),
                ),
              ],
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
          const SliverToBoxAdapter(child: SectionLabel('Sources')),
          SliverList.builder(
            itemCount: _credits.length,
            itemBuilder: (context, i) {
              final (title, body, where) = _credits[i];
              return Container(
                padding: const EdgeInsets.symmetric(vertical: Space.m),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: p.separator, width: 2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyles.body.copyWith(color: p.label, fontWeight: FontWeight.w600)),
                    const SizedBox(height: Space.xs),
                    Text(body, style: TextStyles.callout.copyWith(color: p.secondaryLabel)),
                    const SizedBox(height: Space.xs),
                    SelectableText(where, style: TextStyles.footnote.copyWith(color: p.accent)),
                  ],
                ),
              );
            },
          ),
          const SliverToBoxAdapter(child: SizedBox(height: Space.xl)),
          SliverToBoxAdapter(
            child: ListRow(
              title: 'Open-source licences',
              subtitle: 'The software Geotopia is built with',
              onTap: () => showLicensePage(context: context, applicationName: 'Geotopia', applicationVersion: appVersion),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: Space.xl)),
        ],
      ),
    );
  }
}

/// Adds the bundled fonts' licences to the open-source licences page.
void registerFontLicence() {
  LicenseRegistry.addLicense(() async* {
    for (final (name, file) in [
      ('Bungee', 'Bungee'),
      ('Chakra Petch', 'ChakraPetch'),
      ('Rubik', 'Rubik'),
    ]) {
      yield LicenseEntryWithLineBreaks([name], await rootBundle.loadString('assets/fonts/$file-OFL.txt'));
    }
  });
}
