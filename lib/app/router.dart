import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/data/atlas.dart';
import '../features/capitals/capitals_screen.dart';
import '../features/flags/flag_quiz_screen.dart';
import '../features/flags/flags_screen.dart';
import '../features/home/home_screen.dart';
import '../features/maps/map_quiz_screen.dart';
import '../features/maps/maps_screen.dart';
import '../features/maps/name_all_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/about/about_screen.dart';
import '../features/not_found_screen.dart';
import '../features/daily/daily_screen.dart';
import '../features/games/games_screen.dart';
import '../features/games/higher_lower_screen.dart';
import '../quiz/daily.dart';
import 'app.dart';

import '../features/us/us_screen.dart';
import '../features/stats/stats_screen.dart';
import '../quiz/mode_spec.dart';
import 'shell.dart';
import 'theme/motion.dart';

GoRouter buildRouter() => GoRouter(
  errorBuilder: (context, state) => const NotFoundScreen(),
  routes: [
    StatefulShellRoute(
      builder: (context, state, shell) => AppShell(shell: shell),
      navigatorContainerBuilder: (context, shell, children) =>
          TabFade(index: shell.currentIndex, children: children),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: '/', builder: (_, _) => const HomeScreen())],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/maps', builder: (_, _) => const MapsScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/flags', builder: (_, _) => const FlagsScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/capitals',
              builder: (_, _) => const CapitalsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/stats', builder: (_, _) => const StatsScreen()),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/about',
      pageBuilder: (context, state) => _springPage(state, const AboutScreen()),
    ),
    GoRoute(
      path: '/daily',
      pageBuilder: (context, state) => _springPage(state, const DailyScreen()),
    ),
    GoRoute(
      path: '/games',
      pageBuilder: (context, state) => _springPage(state, const GamesScreen()),
    ),
    GoRoute(
      path: '/us',
      pageBuilder: (context, state) => _springPage(state, const UsScreen()),
    ),
    GoRoute(
      path: '/settings',
      pageBuilder: (context, state) =>
          _springPage(state, const SettingsScreen()),
    ),
    // Quizzes sit above the shell, so the tab bar or sidebar is hidden.
    GoRoute(
      path: '/quiz/:mode',
      pageBuilder: (context, state) {
        final q = state.uri.queryParameters;
        final mode = QuizMode.values.asNameMap()[state.pathParameters['mode']];
        // A mistyped or outdated quiz link.
        if (mode == null) return _springPage(state, const NotFoundScreen());
        final quiz = quizKey(
          mode,
          q['continent'],
          atlas: AtlasId.values.asNameMap()[q['atlas']] ?? AtlasId.world,
          difficulty:
              Difficulty.values.asNameMap()[q['level']] ?? Difficulty.medium,
          borders: q['borders'] != 'off',
        );
        // Keyed by the whole address, so going from one quiz straight to
        // another (a web link, Continue) starts fresh instead of reusing
        // the first quiz's state.
        final key = ValueKey(state.uri.toString());
        return _springPage(state, switch (quiz.mode) {
          QuizMode.mapFind ||
          QuizMode.capitalFind ||
          QuizMode.mapFlagFind => MapQuizScreen(key: key, quiz: quiz),
          QuizMode.mapTypeAll ||
          QuizMode.capitalTypeAll => NameAllScreen(key: key, quiz: quiz),
          QuizMode.higherPopulation ||
          QuizMode.higherArea => HigherLowerScreen(key: key, mode: quiz.mode),
          QuizMode.daily => _DailyGate(key: key, quiz: quiz),
          _ => FlagQuizScreen(key: key, quiz: quiz),
        });
      },
    ),
  ],
);

/// Rises a short distance on a spring while fading in. Transform and opacity only.
Page<void> _springPage(GoRouterState state, Widget child) =>
    CustomTransitionPage(
      key: state.pageKey,
      transitionDuration: Timing.route,
      reverseTransitionDuration: const Duration(milliseconds: 260),
      child: child,
      transitionsBuilder: (context, animation, _, child) {
        final fade = CurvedAnimation(
          parent: animation,
          curve: const Interval(0, 0.45),
          reverseCurve: Curves.easeIn,
        );
        if (reduceMotion(context)) {
          return FadeTransition(opacity: fade, child: child);
        }
        final rise = CurvedAnimation(
          parent: animation,
          curve: SpringCurve(AppSprings.smooth, Timing.route),
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: fade,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.05),
              end: Offset.zero,
            ).animate(rise),
            child: child,
          ),
        );
      },
    );

/// Only today's Daily, and only once: a link or Continue to another day, or
/// to one already started, shows the Daily page instead. Decided once, when
/// the page opens, so a rebuild mid-quiz (the quiz marks the day started)
/// never swaps the running quiz out.
class _DailyGate extends StatefulWidget {
  const _DailyGate({super.key, required this.quiz});

  final QuizKey quiz;

  @override
  State<_DailyGate> createState() => _DailyGateState();
}

class _DailyGateState extends State<_DailyGate> {
  late final bool _play = () {
    final stats = context.getInheritedWidgetOfExactType<AppScope>()!.stats;
    final today = Daily.today;
    return widget.quiz.continent == today && stats.dailyStarted != today && stats.daily(today) == null;
  }();

  @override
  Widget build(BuildContext context) => _play ? FlagQuizScreen(quiz: widget.quiz) : const DailyScreen();
}
