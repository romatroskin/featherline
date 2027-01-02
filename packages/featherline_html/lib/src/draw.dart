// A drawing of the app's own, as Featherline's `Draw`: the same painting
// code, with a canvas that writes what it is told to draw as SVG. A
// drawing is then in the page as shapes: sharp at any size, there without
// a script, and in the theme's colours by the stylesheet alone.
part of 'twins.dart';

String _n(double value) {
  if (value == value.roundToDouble()) {
    return '${value.round()}';
  }
  final String fixed = value.toStringAsFixed(3);
  return fixed.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}

/// A point, or a distance: the twin of Flutter's `Offset`.
class Offset {
  const Offset(this.dx, this.dy);

  static const Offset zero = Offset(0, 0);

  final double dx;
  final double dy;

  double get distance => math.sqrt(dx * dx + dy * dy);

  Offset operator +(Offset other) => Offset(dx + other.dx, dy + other.dy);
  Offset operator -(Offset other) => Offset(dx - other.dx, dy - other.dy);
  Offset operator -() => Offset(-dx, -dy);
  Offset operator *(double by) => Offset(dx * by, dy * by);
  Offset operator /(double by) => Offset(dx / by, dy / by);

  /// The box that starts here and is [size] large.
  Rect operator &(Size size) => Rect.fromLTWH(dx, dy, size.width, size.height);

  Offset translate(double x, double y) => Offset(dx + x, dy + y);

  @override
  bool operator ==(Object other) => other is Offset && other.dx == dx && other.dy == dy;

  @override
  int get hashCode => Object.hash(dx, dy);
}

/// How wide and how tall: the twin of Flutter's `Size`.
class Size {
  const Size(this.width, this.height);
  const Size.square(double side) : width = side, height = side;

  static const Size zero = Size(0, 0);

  final double width;
  final double height;

  double get shortestSide => math.min(width, height);
  double get longestSide => math.max(width, height);
  bool get isEmpty => width <= 0 || height <= 0;

  Offset center(Offset origin) => Offset(origin.dx + width / 2, origin.dy + height / 2);
  Offset bottomRight(Offset origin) => Offset(origin.dx + width, origin.dy + height);

  @override
  bool operator ==(Object other) => other is Size && other.width == width && other.height == height;

  @override
  int get hashCode => Object.hash(width, height);
}

/// A box: the twin of Flutter's `Rect`.
class Rect {
  const Rect.fromLTRB(this.left, this.top, this.right, this.bottom);
  const Rect.fromLTWH(double left, double top, double width, double height)
    : this.fromLTRB(left, top, left + width, top + height);
  Rect.fromCircle({required Offset center, required double radius})
    : this.fromLTRB(center.dx - radius, center.dy - radius, center.dx + radius, center.dy + radius);
  Rect.fromCenter({required Offset center, required double width, required double height})
    : this.fromLTRB(center.dx - width / 2, center.dy - height / 2, center.dx + width / 2, center.dy + height / 2);
  Rect.fromPoints(Offset a, Offset b)
    : this.fromLTRB(math.min(a.dx, b.dx), math.min(a.dy, b.dy), math.max(a.dx, b.dx), math.max(a.dy, b.dy));

  static const Rect zero = Rect.fromLTRB(0, 0, 0, 0);

  final double left;
  final double top;
  final double right;
  final double bottom;

  double get width => right - left;
  double get height => bottom - top;
  Size get size => Size(width, height);
  double get shortestSide => math.min(width.abs(), height.abs());
  double get longestSide => math.max(width.abs(), height.abs());
  Offset get center => Offset(left + width / 2, top + height / 2);
  Offset get topLeft => Offset(left, top);
  Offset get topCenter => Offset(left + width / 2, top);
  Offset get topRight => Offset(right, top);
  Offset get centerLeft => Offset(left, top + height / 2);
  Offset get centerRight => Offset(right, top + height / 2);
  Offset get bottomLeft => Offset(left, bottom);
  Offset get bottomCenter => Offset(left + width / 2, bottom);
  Offset get bottomRight => Offset(right, bottom);

  Rect shift(Offset by) => Rect.fromLTRB(left + by.dx, top + by.dy, right + by.dx, bottom + by.dy);
  Rect inflate(double by) => Rect.fromLTRB(left - by, top - by, right + by, bottom + by);
  Rect deflate(double by) => inflate(-by);
}

/// How round a corner is: the twin of Flutter's `Radius`.
class Radius {
  const Radius.circular(double radius) : x = radius, y = radius;
  const Radius.elliptical(this.x, this.y);

  static const Radius zero = Radius.circular(0);

  final double x;
  final double y;
}

/// A box with round corners: the twin of Flutter's `RRect`.
class RRect {
  const RRect.fromRectAndCorners(
    this.rect, {
    this.topLeft = Radius.zero,
    this.topRight = Radius.zero,
    this.bottomRight = Radius.zero,
    this.bottomLeft = Radius.zero,
  });
  const RRect.fromRectAndRadius(Rect rect, Radius radius)
    : this.fromRectAndCorners(rect, topLeft: radius, topRight: radius, bottomRight: radius, bottomLeft: radius);
  RRect.fromRectXY(Rect rect, double x, double y) : this.fromRectAndRadius(rect, Radius.elliptical(x, y));
  RRect.fromLTRBR(double left, double top, double right, double bottom, Radius radius)
    : this.fromRectAndRadius(Rect.fromLTRB(left, top, right, bottom), radius);

  final Rect rect;
  final Radius topLeft;
  final Radius topRight;
  final Radius bottomRight;
  final Radius bottomLeft;

  bool get _even =>
      topLeft.x == topRight.x &&
      topLeft.x == bottomRight.x &&
      topLeft.x == bottomLeft.x &&
      topLeft.y == topRight.y &&
      topLeft.y == bottomRight.y &&
      topLeft.y == bottomLeft.y;

  String get _d {
    final Rect r = rect;
    String corner(Radius c, double x, double y) =>
        c.x == 0 && c.y == 0 ? '' : 'A${_n(c.x)} ${_n(c.y)} 0 0 1 ${_n(x)} ${_n(y)}';
    return 'M${_n(r.left + topLeft.x)} ${_n(r.top)}'
        'H${_n(r.right - topRight.x)}${corner(topRight, r.right, r.top + topRight.y)}'
        'V${_n(r.bottom - bottomRight.y)}${corner(bottomRight, r.right - bottomRight.x, r.bottom)}'
        'H${_n(r.left + bottomLeft.x)}${corner(bottomLeft, r.left, r.bottom - bottomLeft.y)}'
        'V${_n(r.top + topLeft.y)}${corner(topLeft, r.left + topLeft.x, r.top)}Z';
  }
}

/// A colour that is a role of the theme: written as the stylesheet's
/// variable, so the drawing follows light and dark with nothing redrawn.
class _RoleColor extends Color {
  const _RoleColor(this._css) : super(0);

  final String _css;

  @override
  String get css => _css;
}

/// What a shape is drawn with: the twin of Flutter's `Paint`, as far as
/// `Paints` makes them.
class Paint {
  Paint();

  /// The colour.
  Color color = const Color(0xFF000000);

  /// How thick a line is.
  double strokeWidth = 0;

  bool _stroke = false;
  bool _round = false;

  String get _attributes => _stroke
      ? ' fill="none" stroke="${color.css}" stroke-width="${_n(strokeWidth)}"'
            '${_round ? ' stroke-linecap="round" stroke-linejoin="round"' : ''}'
      : ' fill="${color.css}"';
}

/// Paints in the theme's colours, as Featherline's `Paints`.
class Paints {
  const Paints();

  /// The colour [tint] stands for.
  Color color(Tint tint) => _RoleColor(tint.css);

  /// A paint that fills a shape with [tint].
  Paint fill(Tint tint) => Paint()..color = color(tint);

  /// A paint that draws a line or an outline in [tint].
  Paint stroke(Tint tint, {double width = 2, bool round = true}) => Paint()
    ..color = color(tint)
    ..strokeWidth = width
    .._stroke = true
    .._round = round;
}

String _arc(Rect rect, double start, double sweep, {bool move = true, bool line = false}) {
  final double rx = rect.width / 2;
  final double ry = rect.height / 2;
  final Offset c = rect.center;
  Offset at(double angle) => Offset(c.dx + rx * math.cos(angle), c.dy + ry * math.sin(angle));
  final Offset from = at(start);
  final String first = '${line ? 'L' : (move ? 'M' : 'L')}${_n(from.dx)} ${_n(from.dy)}';
  if (sweep.abs() >= 2 * math.pi - 1e-9) {
    // All the way round: two halves, since one arc cannot end where it starts.
    final Offset half = at(start + math.pi);
    final int way = sweep > 0 ? 1 : 0;
    return '$first'
        'A${_n(rx)} ${_n(ry)} 0 1 $way ${_n(half.dx)} ${_n(half.dy)}'
        'A${_n(rx)} ${_n(ry)} 0 1 $way ${_n(from.dx)} ${_n(from.dy)}';
  }
  final Offset to = at(start + sweep);
  return '$first'
      'A${_n(rx)} ${_n(ry)} 0 ${sweep.abs() > math.pi ? 1 : 0} ${sweep > 0 ? 1 : 0} ${_n(to.dx)} ${_n(to.dy)}';
}

/// A shape made of lines and curves: the twin of Flutter's `Path`.
class Path {
  final StringBuffer _d = StringBuffer();
  Offset _at = Offset.zero;

  void moveTo(double x, double y) {
    _d.write('M${_n(x)} ${_n(y)}');
    _at = Offset(x, y);
  }

  void relativeMoveTo(double dx, double dy) => moveTo(_at.dx + dx, _at.dy + dy);

  void lineTo(double x, double y) {
    _d.write('L${_n(x)} ${_n(y)}');
    _at = Offset(x, y);
  }

  void relativeLineTo(double dx, double dy) => lineTo(_at.dx + dx, _at.dy + dy);

  void quadraticBezierTo(double x1, double y1, double x2, double y2) {
    _d.write('Q${_n(x1)} ${_n(y1)} ${_n(x2)} ${_n(y2)}');
    _at = Offset(x2, y2);
  }

  void cubicTo(double x1, double y1, double x2, double y2, double x3, double y3) {
    _d.write('C${_n(x1)} ${_n(y1)} ${_n(x2)} ${_n(y2)} ${_n(x3)} ${_n(y3)}');
    _at = Offset(x3, y3);
  }

  void arcToPoint(Offset end, {Radius radius = Radius.zero, bool largeArc = false, bool clockwise = true}) {
    _d.write('A${_n(radius.x)} ${_n(radius.y)} 0 ${largeArc ? 1 : 0} ${clockwise ? 1 : 0} ${_n(end.dx)} ${_n(end.dy)}');
    _at = end;
  }

  void addArc(Rect oval, double startAngle, double sweepAngle) => _d.write(_arc(oval, startAngle, sweepAngle));

  void arcTo(Rect rect, double startAngle, double sweepAngle, bool forceMoveTo) =>
      _d.write(_arc(rect, startAngle, sweepAngle, move: forceMoveTo || _d.isEmpty));

  void addRect(Rect rect) =>
      _d.write('M${_n(rect.left)} ${_n(rect.top)}H${_n(rect.right)}V${_n(rect.bottom)}H${_n(rect.left)}Z');

  void addRRect(RRect rrect) => _d.write(rrect._d);

  void addOval(Rect oval) => _d.write('${_arc(oval, 0, 2 * math.pi)}Z');

  void addPolygon(List<Offset> points, bool close) {
    for (int i = 0; i < points.length; i++) {
      _d.write('${i == 0 ? 'M' : 'L'}${_n(points[i].dx)} ${_n(points[i].dy)}');
    }
    if (close) {
      _d.write('Z');
    }
  }

  void close() => _d.write('Z');

  void reset() {
    _d.clear();
    _at = Offset.zero;
  }
}

/// What a drawing is made on: the twin of Flutter's `Canvas`, as far as
/// drawing shapes goes. Each call is written as one SVG element.
class Canvas {
  final StringBuffer _out = StringBuffer();
  final List<String> _saved = <String>[];
  String _transform = '';

  String get _moved => _transform.isEmpty ? '' : ' transform="${_transform.trim()}"';

  void save() => _saved.add(_transform);

  void restore() {
    if (_saved.isNotEmpty) {
      _transform = _saved.removeLast();
    }
  }

  void translate(double dx, double dy) => _transform += ' translate(${_n(dx)} ${_n(dy)})';

  /// A turn, in radians, as Flutter counts.
  void rotate(double radians) => _transform += ' rotate(${_n(radians * 180 / math.pi)})';

  void scale(double sx, [double? sy]) => _transform += ' scale(${_n(sx)} ${_n(sy ?? sx)})';

  void drawLine(Offset p1, Offset p2, Paint paint) {
    // A line has no inside: it is drawn in the paint's colour whatever its kind.
    final Paint line = Paint()
      ..color = paint.color
      ..strokeWidth = paint.strokeWidth
      .._stroke = true
      .._round = paint._round;
    _out.write(
      '<line x1="${_n(p1.dx)}" y1="${_n(p1.dy)}" x2="${_n(p2.dx)}" y2="${_n(p2.dy)}"${line._attributes}$_moved/>',
    );
  }

  void drawRect(Rect rect, Paint paint) => _out.write(
    '<rect x="${_n(rect.left)}" y="${_n(rect.top)}" width="${_n(rect.width)}" height="${_n(rect.height)}"'
    '${paint._attributes}$_moved/>',
  );

  void drawRRect(RRect rrect, Paint paint) {
    if (rrect._even) {
      final Rect rect = rrect.rect;
      _out.write(
        '<rect x="${_n(rect.left)}" y="${_n(rect.top)}" width="${_n(rect.width)}" height="${_n(rect.height)}"'
        ' rx="${_n(rrect.topLeft.x)}" ry="${_n(rrect.topLeft.y)}"${paint._attributes}$_moved/>',
      );
    } else {
      _out.write('<path d="${rrect._d}"${paint._attributes}$_moved/>');
    }
  }

  void drawOval(Rect rect, Paint paint) => _out.write(
    '<ellipse cx="${_n(rect.center.dx)}" cy="${_n(rect.center.dy)}" rx="${_n(rect.width / 2)}" ry="${_n(rect.height / 2)}"'
    '${paint._attributes}$_moved/>',
  );

  void drawCircle(Offset center, double radius, Paint paint) =>
      _out.write('<circle cx="${_n(center.dx)}" cy="${_n(center.dy)}" r="${_n(radius)}"${paint._attributes}$_moved/>');

  /// Part of an oval, from [startAngle] for [sweepAngle], in radians; with
  /// [useCenter], closed through the middle, as a slice of a pie.
  void drawArc(Rect rect, double startAngle, double sweepAngle, bool useCenter, Paint paint) {
    final Offset c = rect.center;
    final String d = useCenter
        ? 'M${_n(c.dx)} ${_n(c.dy)}${_arc(rect, startAngle, sweepAngle, line: true)}Z'
        : _arc(rect, startAngle, sweepAngle);
    _out.write('<path d="$d"${paint._attributes}$_moved/>');
  }

  void drawPath(Path path, Paint paint) => _out.write('<path d="${path._d}"${paint._attributes}$_moved/>');
}

/// A drawing of your own, in the theme's colours, as Featherline's `Draw`.
///
/// A page is written before the room for it is known, so a drawing with no
/// [width] or [height] is made for 320 by 160 (or square, with one of the
/// two given) and scaled to the width there is.
class Draw extends View {
  const Draw(this.paint, {required this.label, this.width, this.height});

  final void Function(Canvas canvas, Size size, Paints paints) paint;
  final String? label;
  final double? width;
  final double? height;

  @override
  void _write(_Page page) {
    final double w = width ?? (height == null ? 320 : height!);
    final double h = height ?? (width == null ? 160 : width!);
    final Canvas canvas = Canvas();
    paint(canvas, Size(w, h), const Paints());
    page.out.write(
      '<svg class="fl-draw" viewBox="0 0 ${_n(w)} ${_n(h)}"'
      '${width == null ? ' style="width:100%;height:auto"' : ' width="${_n(w)}" height="${_n(h)}"'}'
      '${label == null ? ' aria-hidden="true"' : ' role="img" aria-label="${_a(label!)}"'}>'
      '${canvas._out}</svg>',
    );
  }
}

/// A number for something that animates, as Featherline's `Animated`.
///
/// A page shows what [builder] makes at [value]: when the value changes,
/// the page is written again and shows the new one at once, without the
/// easing the app has. [Animated.loop] shows its first moment, still.
class Animated extends View {
  const Animated({required double this.value, required this.builder, this.duration, this.ease}) : period = null;

  const Animated.loop({required this.builder, Duration this.period = const Duration(milliseconds: 1200)})
    : value = null,
      duration = null,
      ease = null;

  final double? value;
  final Duration? period;
  final Duration? duration;
  final Ease? ease;
  final View Function(double value) builder;

  @override
  void _write(_Page page) {
    final double? value = this.value;
    if (value == null) {
      // A loop goes round with the browser's frames on a live page, which
      // is written again for each. On a page with no script, and for a
      // reader who asked for less motion, it stands at its start.
      final _Round mine = keep('loop:${page.animateds++}', _Round.new);
      builder(mine.read(period!))._write(page);
      return;
    }
    // Where it is, kept from one writing of the page to the next. It is
    // first shown where it is asked to be; a change eases there.
    final _Glide mine = keep('animated:${page.animateds++}', () => _Glide(value));
    if (mine.to != value) {
      mine.go(value, duration ?? _siteTokens.motion, tell: false, ease: ease ?? Ease.enter);
    }
    builder(mine.read())._write(page);
  }
}

/// Asks the browser for its next frame, on a live page. Where a page is
/// only being written there are no frames, and nothing eases.
void Function(void Function(double milliseconds) frame)? nextFrame;

/// Whether the reader asked for reduced motion, on a live page: a number
/// then goes where it is sent at once.
bool reducedMotion = false;

/// A number that goes round from 0 up to 1, again and again, with the
/// browser's frames. Each frame it is read in, it asks for the next: once
/// nothing on the page reads it, it stops by itself.
class _Round {
  double? _began;
  double _now = 0;
  bool _asked = false;
  final core.Cell<int> _beat = core.Cell<int>(0);

  double read(Duration period) {
    final void Function(void Function(double) frame)? ask = nextFrame;
    if (ask == null || reducedMotion || period.inMicroseconds <= 0) {
      return 0;
    }
    _beat();
    if (!_asked) {
      _asked = true;
      ask((double milliseconds) {
        _asked = false;
        _began ??= milliseconds;
        _now = milliseconds;
        _beat.set(_beat.peek() + 1);
      });
    }
    final double began = _began ?? _now;
    return ((_now - began) / period.inMilliseconds) % 1;
  }
}

/// A number that eases to where it is sent, frame by frame, as the app's
/// own does. What reads it is written again as it moves.
class _Glide {
  _Glide(this.at) : to = at;

  /// Where it is.
  double at;

  /// Where it is going, or has come to rest.
  double to;

  int _run = 0;
  final core.Cell<int> _beat = core.Cell<int>(0);

  /// Where it is; the page that reads this follows it.
  double read() {
    _beat();
    return at;
  }

  /// Stops where it is, for a drag to take over.
  void hold() => _run++;

  /// Puts it at [value] at once.
  void put(double value) {
    _run++;
    at = to = value;
    _beat.set(_beat.peek() + 1);
  }

  /// Eases to [value] [over] that long. [tell] is whether the page is told
  /// when it gets there at once: not while the page is being written,
  /// which reads it next.
  void go(double value, Duration over, {bool tell = true, Ease ease = Ease.enter}) {
    to = value;
    final int run = ++_run;
    final void Function(void Function(double) frame)? ask = nextFrame;
    if (ask == null || reducedMotion || over.inMicroseconds <= 0 || at == value) {
      at = value;
      if (tell) {
        _beat.set(_beat.peek() + 1);
      }
      return;
    }
    final double from = at;
    double? began;
    void frame(double milliseconds) {
      if (run != _run) {
        return;
      }
      final double start = began ??= milliseconds;
      final double t = ((milliseconds - start) / over.inMilliseconds).clamp(0, 1).toDouble();
      at = t >= 1 ? value : from + (value - from) * ease._at(t);
      _beat.set(_beat.peek() + 1);
      if (t < 1) {
        ask(frame);
      }
    }

    ask(frame);
  }
}
