import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

/// Apple-style spring presets, described by response (seconds) and damping ratio.
abstract final class AppSprings {
  static final snappy = _spring(response: 0.30, damping: 0.9);
  static final smooth = _spring(response: 0.45, damping: 1.0);
  static final bouncy = _spring(response: 0.50, damping: 0.72);

  static SpringDescription _spring({required double response, required double damping}) {
    // stiffness = (2π / response)², mass 1, as SwiftUI defines response.
    final stiffness = (2 * 3.141592653589793 / response) * (2 * 3.141592653589793 / response);
    return SpringDescription.withDampingRatio(mass: 1, stiffness: stiffness, ratio: damping);
  }
}

/// Runs a spring from 0 to 1 as a [Curve], so route transitions (which are
/// duration-based) can still move on spring physics.
class SpringCurve extends Curve {
  SpringCurve(SpringDescription spring, this.duration) : _sim = SpringSimulation(spring, 0, 1, 0);

  final SpringSimulation _sim;
  final Duration duration;

  @override
  double transformInternal(double t) => t >= 1 ? 1 : _sim.x(t * duration.inMicroseconds / 1e6);
}

abstract final class Timing {
  /// A map answer filling its country, centre to coast.
  static const inkSpread = Duration(milliseconds: 520);
  static const route = Duration(milliseconds: 480);
  static const fade = Duration(milliseconds: 180);
  static const revealCorrect = Duration(milliseconds: 650);
  static const revealWrong = Duration(milliseconds: 1500);
}

bool reduceMotion(BuildContext context) => MediaQuery.disableAnimationsOf(context);
