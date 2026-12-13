/// Every playable mode. Home and the tabs read this list, so adding a mode
/// (capitals, drawn flags) is one entry plus its quiz screen.
enum QuizMode {
  mapFind(
    tab: QuizTab.maps,
    title: 'Find on map',
    subtitle: 'Each country is named; find it on the map',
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
    subtitle: 'DRC or UAE count, and small typos are forgiven',
  ),
  capitalTyped(
    tab: QuizTab.capitals,
    title: 'Type the capital',
    subtitle: 'See a country, name its capital; small typos are forgiven',
  ),
  capitalChoice(
    tab: QuizTab.capitals,
    title: 'Multiple choice',
    subtitle: 'See a capital, pick its country',
    choices: 4,
  ),
  capitalFind(
    tab: QuizTab.capitals,
    title: 'Find on map',
    subtitle: 'Each capital is named; find it on the map',
  ),
  capitalTypeAll(
    tab: QuizTab.capitals,
    title: 'Name them all',
    subtitle: 'Type every capital from memory',
  );

  const QuizMode({required this.tab, required this.title, required this.subtitle, this.choices = 0});

  final QuizTab tab;
  final String title;
  final String subtitle;

  /// Options per question; 0 means typed answer or map tap.
  final int choices;

  bool get capitals => tab == QuizTab.capitals;

  static List<QuizMode> of(QuizTab tab) => values.where((m) => m.tab == tab).toList();
}

enum QuizTab {
  maps('Maps'),
  flags('Flags'),
  capitals('Capitals');

  const QuizTab(this.label);

  final String label;
}
