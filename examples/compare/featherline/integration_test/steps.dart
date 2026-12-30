// Which step of the journey each frame belongs to, so that a slow frame
// can be traced to what the app was doing. The same file on both sides.
import 'dart:developer' show Timeline;
import 'dart:ui' show FramePhase, FrameTiming;

/// A frame has this long, in milliseconds, on a screen that draws 120
/// times a second.
const double fastBudget = 1000 / 120;

class Steps {
  final List<(String, int)> _marks = <(String, int)>[];

  /// Says that [step] starts now. Frame timings are on the same clock.
  void mark(String step) => _marks.add((step, Timeline.now));

  String _stepAt(int micros) {
    String step = 'before';
    for (final (String name, int at) in _marks) {
      if (at > micros) break;
      step = name;
    }
    return step;
  }

  int _startOf(String step) => _marks.firstWhere(((String, int) mark) => mark.$1 == step).$2;

  /// What the report keeps: for each kind of step (the first word of its
  /// name) how many frames it had and what they cost, and every frame that
  /// took longer than [fastBudget] to build or to draw.
  Map<String, dynamic> report(List<FrameTiming> frames) {
    final Map<String, Map<String, num>> kinds = <String, Map<String, num>>{};
    final List<Map<String, dynamic>> slow = <Map<String, dynamic>>[];
    for (final FrameTiming frame in frames) {
      final int start = frame.timestampInMicroseconds(FramePhase.buildStart);
      final String step = _stepAt(start);
      final double build = frame.buildDuration.inMicroseconds / 1000;
      final double draw = frame.rasterDuration.inMicroseconds / 1000;
      final Map<String, num> kind = kinds.putIfAbsent(
        step.split(' ').first,
        () => <String, num>{
          'frames': 0,
          'build_total_ms': 0,
          'build_worst_ms': 0,
          'build_over_8ms': 0,
          'draw_over_8ms': 0,
        },
      );
      kind['frames'] = kind['frames']! + 1;
      kind['build_total_ms'] = kind['build_total_ms']! + build;
      if (build > kind['build_worst_ms']!) kind['build_worst_ms'] = build;
      if (build > fastBudget) kind['build_over_8ms'] = kind['build_over_8ms']! + 1;
      if (draw > fastBudget) kind['draw_over_8ms'] = kind['draw_over_8ms']! + 1;
      if (build > fastBudget || draw > fastBudget) {
        slow.add(<String, dynamic>{
          'step': step,
          // How far into the step the frame began.
          'after_ms': step == 'before' ? 0 : (start - _startOf(step)) ~/ 1000,
          'build_ms': build,
          'draw_ms': draw,
        });
      }
    }
    return <String, dynamic>{'kinds': kinds, 'slow': slow};
  }
}
