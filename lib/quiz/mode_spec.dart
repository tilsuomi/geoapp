import '../core/data/atlas.dart';
import '../core/text/format.dart';

/// Every playable mode. Home and the tabs read this list, so adding a mode
/// (capitals, drawn flags) is one entry plus its quiz screen.
enum QuizMode {
  mapFind(
    tab: QuizTab.maps,
    title: 'Find on map',
    subtitle: 'Each country is named; find it on the map',
  ),
  mapTypeAll(tab: QuizTab.maps, title: 'Name them all', subtitle: 'Type every country from memory'),
  mapFlagFind(
    tab: QuizTab.maps,
    title: 'Find the flag',
    subtitle: 'Each flag is shown; find its country on the map',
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
  ),
  outlineChoice(
    tab: QuizTab.outlines,
    title: 'Name the shape',
    subtitle: 'See an outline, pick the country from four',
    choices: 4,
  ),
  outlineTyped(
    tab: QuizTab.outlines,
    title: 'Type the shape',
    subtitle: 'See an outline, type the country',
  ),
  outlineFlag(
    tab: QuizTab.outlines,
    title: 'Flag of the shape',
    subtitle: 'See an outline, pick its flag from four',
    choices: 4,
  ),
  outlinePick(
    tab: QuizTab.outlines,
    title: 'Pick the shape',
    subtitle: 'See a name, pick its outline from four',
    choices: 4,
  ),
  daily(
    tab: QuizTab.games,
    title: 'Daily Geotopia',
    subtitle: '15 questions, easy to hard, the same for everyone. One try a day',
    choices: 4,
  ),
  higherPopulation(
    tab: QuizTab.games,
    title: 'Higher or lower: people',
    subtitle: 'Which country has more people? Keep the streak going',
  ),
  higherArea(
    tab: QuizTab.games,
    title: 'Higher or lower: size',
    subtitle: 'Which country is bigger? Keep the streak going',
  );

  const QuizMode({
    required this.tab,
    required this.title,
    required this.subtitle,
    this.choices = 0,
  });

  final QuizTab tab;
  final String title;
  final String subtitle;

  /// Options per question; 0 means typed answer or map tap.
  final int choices;

  bool get capitals => tab == QuizTab.capitals;

  /// Played on the map, so it can hide borders.
  bool get onMap =>
      const {mapFind, mapTypeAll, mapFlagFind, capitalFind, capitalTypeAll}.contains(this);

  /// Flag quizzes come in easy, medium and hard.
  bool get hasDifficulty => this == flagChoice || this == flagTyped;

  /// Endless until the first mistake; the score is the streak.
  bool get streak => this == higherPopulation || this == higherArea;

  /// Modes the US section offers: the games need data only countries have.
  bool get forStates => tab != QuizTab.games;

  /// "Flags · Multiple choice", or "State flags · Multiple choice".
  String heading(AtlasId atlas) => '${atlas == AtlasId.us ? tab.usLabel : tab.label} · $title';

  /// The subtitle, about states rather than countries in the US section.
  String subtitleFor(AtlasId atlas) => atlas == AtlasId.world
      ? subtitle
      : this == flagTyped
      ? 'Small typos are forgiven'
      : subtitle.replaceAll('country', 'state');

  static List<QuizMode> of(QuizTab tab) => values.where((m) => m.tab == tab).toList();
}

enum QuizTab {
  maps('Maps', 'US states'),
  flags('Flags', 'State flags'),
  capitals('Capitals', 'State capitals'),
  outlines('Shapes', 'State shapes'),
  games('Games', 'Games');

  const QuizTab(this.label, this.usLabel);

  final String label;
  final String usLabel;
}

enum Difficulty {
  easy('Easy', 'The best-known flags; options that look nothing alike'),
  medium('Medium', 'Every flag; options from the same part of the world'),
  hard('Hard', 'The least-known flags; options that look alike');

  const Difficulty(this.label, this.detail);

  final String label;
  final String detail;
}

/// One quiz variant: what high scores and leaderboards are kept for, and
/// what Continue restarts.
typedef QuizKey = ({
  QuizMode mode,
  String? continent,
  AtlasId atlas,
  Difficulty difficulty,
  bool borders,
});

/// A [QuizKey] with only the settings that apply to [mode] kept, so a
/// stray setting never splits one board in two.
QuizKey quizKey(
  QuizMode mode,
  String? continent, {
  AtlasId atlas = AtlasId.world,
  Difficulty difficulty = Difficulty.medium,
  bool borders = true,
}) => (
  mode: mode,
  continent: mode.streak ? null : continent,
  atlas: mode.forStates ? atlas : AtlasId.world,
  difficulty: mode.hasDifficulty ? difficulty : Difficulty.medium,
  borders: mode.onMap ? borders : true,
);

extension QuizKeyText on QuizKey {
  /// "Flags · Multiple choice".
  String get heading => mode.heading(atlas);

  /// "Europe · Hard · No borders", or "All continents".
  String get detail => [
    if (mode == QuizMode.daily)
      formatDay(continent ?? '')
    else if (!mode.streak)
      continent ?? (atlas == AtlasId.us ? 'All states' : 'All continents'),
    if (difficulty != Difficulty.medium) difficulty.label,
    if (!borders) 'No borders',
  ].join(' · ');

  /// Stable id for an online leaderboard: "world/flagChoice/Europe/hard".
  String get boardId => [
    atlas.name,
    mode.name,
    continent ?? 'all',
    if (difficulty != Difficulty.medium) difficulty.name,
    if (!borders) 'noborders',
  ].join('/');
}
