/// Every playable mode. Home and the tabs read this list, so adding a mode
/// (map, capitals, drawn flags) is one entry plus its quiz screen.
enum QuizMode {
  flagChoice(
    title: 'Multiple choice',
    subtitle: 'Pick the country from four options',
    choices: 4,
  ),
  flagTyped(
    title: 'Type the name',
    subtitle: 'Common abbreviations like DRC or UAE count',
  );

  const QuizMode({required this.title, required this.subtitle, this.choices = 0});

  final String title;
  final String subtitle;

  /// Options per question; 0 means typed answer.
  final int choices;
}
