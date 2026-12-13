/// Every playable mode. Home and the tabs read this list, so adding a mode
/// (capitals, drawn flags) is one entry plus its quiz screen.
enum QuizMode {
  mapFind(
    tab: QuizTab.maps,
    title: 'Find on map',
    subtitle: 'Tap each country as it is named',
  ),
  mapTypeAll(
    tab: QuizTab.maps,
    title: 'Name them all',
    subtitle: 'Type every country from memory',
  ),
  flagChoice(
    tab: QuizTab.flags,
    title: 'Multiple choice',
    subtitle: 'Pick the country from four options',
    choices: 4,
  ),
  flagTyped(
    tab: QuizTab.flags,
    title: 'Type the name',
    subtitle: 'Common abbreviations like DRC or UAE count',
  );

  const QuizMode({required this.tab, required this.title, required this.subtitle, this.choices = 0});

  final QuizTab tab;
  final String title;
  final String subtitle;

  /// Options per question; 0 means typed answer or map tap.
  final int choices;

  static List<QuizMode> of(QuizTab tab) => values.where((m) => m.tab == tab).toList();
}

enum QuizTab {
  maps('Maps'),
  flags('Flags');

  const QuizTab(this.label);

  final String label;
}
