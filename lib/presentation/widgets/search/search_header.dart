import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';

/// How Buscar's top looks in a world: its body, and its lights.
class SearchHeaderLook {
  const SearchHeaderLook({
    required this.icon,
    required this.light,
    required this.deep,
    required this.side,
    required this.lit,
  });

  /// The body at the top.
  final IconData icon;

  /// The world's own light: the body, the word, the diamond.
  final Color light;

  /// Where its halo fades to.
  final Color deep;

  /// The strokes' ends, before they fade out.
  final Color side;

  /// The diamond lit: its fill and its edge.
  final Color lit;

  /// A sun half risen, in Sunny's dusk.
  static const sunny = SearchHeaderLook(
    icon: Icons.wb_twilight_rounded,
    light: SunnyColors.sol,
    deep: SunnyColors.solDeep,
    side: SunnyColors.alba,
    lit: Color(0xFFFFE2B0),
  );

  /// A crescent moon, in Tsuki's night.
  static const tsuki = SearchHeaderLook(
    icon: Icons.nightlight_round,
    light: AppColors.seron,
    deep: AppColors.seronDeep,
    side: AppColors.astral,
    lit: Color(0xFFD6F0FF),
  );
}

/// Buscar's top, centered: the world's body in its halo, the word in small
/// spaced letters, a line if given, and under it two strokes of light with
/// a diamond between them. While the field is being typed in ([focus]),
/// the diamond lights up and turns half round; it dims back when the
/// keyboard goes.
class SearchHeader extends StatefulWidget {
  const SearchHeader({
    super.key,
    required this.title,
    this.line,
    this.focus,
    this.look = SearchHeaderLook.sunny,
  });

  final SearchHeaderLook look;

  final String title;

  /// A line under the title, if any.
  final String? line;

  /// The field it lights for; none: a header alone (Explorar's), its
  /// diamond at rest.
  final FocusNode? focus;

  @override
  State<SearchHeader> createState() => _SearchHeaderState();
}

class _SearchHeaderState extends State<SearchHeader>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _lit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
    reverseDuration: const Duration(milliseconds: 550),
    value: (widget.focus?.hasFocus ?? false) ? 1 : 0,
  );

  @override
  void initState() {
    super.initState();
    widget.focus?.addListener(_focused);
    WidgetsBinding.instance.addObserver(this);
  }

  /// Whether the keyboard was up at the last change of the screen.
  var _keyboard = false;

  /// The keyboard put away (the back button, the keyboard's own key): the
  /// field lets go too, so the diamond dims with it instead of staying lit
  /// over a field nobody is typing in.
  @override
  void didChangeMetrics() {
    if (!mounted) return;
    final up = View.of(context).viewInsets.bottom > 0;
    final focus = widget.focus;
    if (_keyboard && !up && (focus?.hasFocus ?? false)) focus!.unfocus();
    _keyboard = up;
  }

  @override
  void didUpdateWidget(SearchHeader old) {
    super.didUpdateWidget(old);
    if (old.focus != widget.focus) {
      old.focus?.removeListener(_focused);
      widget.focus?.addListener(_focused);
      _focused();
    }
  }

  void _focused() {
    final on = widget.focus?.hasFocus ?? false;
    if (MediaQuery.disableAnimationsOf(context)) {
      _lit.value = on ? 1 : 0;
    } else if (on) {
      _lit.forward();
    } else {
      _lit.reverse();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.focus?.removeListener(_focused);
    _lit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Column(
      children: [
        _Body(look: widget.look),
        const SizedBox(height: 6),
        Semantics(
          header: true,
          child: Text(
            widget.title.toUpperCase(),
            style: AppFonts.ui(
              size: AppFontSize.micro,
              weight: FontWeight.w700,
              color: widget.look.light,
              letterSpacing: 3,
            ),
          ),
        ),
        if (widget.line case final line?) ...[
          const SizedBox(height: 6),
          Text(
            line,
            textAlign: TextAlign.center,
            style: AppFonts.display(size: 19.5, letterSpacing: 0),
          ),
        ],
        // The strokes are drawn once; only the diamond moves, on its own
        // layer.
        SizedBox(
          height: 26,
          width: double.infinity,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _Strokes(widget.look),
              foregroundPainter: _Diamond(_lit, widget.look),
            ),
          ),
        ),
      ],
    ),
  );
}

/// The world's body, in its halo.
class _Body extends StatelessWidget {
  const _Body({required this.look});
  final SearchHeaderLook look;

  @override
  Widget build(BuildContext context) => Container(
    width: 52,
    height: 52,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(
        colors: [
          look.light.withValues(alpha: 0.32),
          look.deep.withValues(alpha: 0.08),
          look.deep.withValues(alpha: 0),
        ],
        stops: const [0, 0.6, 1],
      ),
    ),
    child: Icon(look.icon, size: 28, color: look.light),
  );
}

/// Where the line runs, and the room left for the diamond.
const _lineAt = 0.62;
const _gap = 14.0;
const _reach = 0.26;

class _Strokes extends CustomPainter {
  _Strokes(this.look)
    : _fade = LinearGradient(
        colors: [
          look.side.withValues(alpha: 0),
          look.side,
          look.light,
          look.side,
          look.side.withValues(alpha: 0),
        ],
        stops: const [0, 0.3, 0.5, 0.7, 1],
      );

  final SearchHeaderLook look;
  final LinearGradient _fade;

  void _stroke(Canvas canvas, Rect r, double y) {
    final shader = _fade.createShader(r);
    canvas
      ..drawLine(
        Offset(r.left, y),
        Offset(r.right, y),
        Paint()
          ..shader = shader
          ..strokeWidth = 5
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      )
      ..drawLine(
        Offset(r.left, y),
        Offset(r.right, y),
        Paint()
          ..shader = shader
          ..strokeWidth = 1.3,
      );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, mid = w / 2, y = size.height * _lineAt;
    _stroke(
      canvas,
      Rect.fromLTRB(mid - w * _reach, 0, mid - _gap, size.height),
      y,
    );
    _stroke(
      canvas,
      Rect.fromLTRB(mid + _gap, 0, mid + w * _reach, size.height),
      y,
    );
  }

  @override
  bool shouldRepaint(_Strokes old) => old.look != look;
}

/// The diamond: an outline at rest; lit, it fills with light, glows wider
/// and turns half round (the same shape again, as a diamond does).
class _Diamond extends CustomPainter {
  _Diamond(this.lit, this.look) : super(repaint: lit);
  final Animation<double> lit;
  final SearchHeaderLook look;

  static final _spin = CurveTween(curve: Curves.easeInOutCubic);
  static final _glow = CurveTween(curve: Curves.easeOut);

  final _halo = Paint();
  final _fill = Paint();
  final _edge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.3;

  @override
  void paint(Canvas canvas, Size size) {
    final t = lit.value;
    final turn = _spin.transform(t);
    final g = _glow.transform(t);
    final d = 4.2 + 1.2 * g;
    final r = Rect.fromLTRB(-d, -d, d, d);
    _halo
      ..color = look.light.withValues(alpha: 0.4 + 0.35 * g)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 5 + 6 * g);
    _fill.color = Color.lerp(look.light.withValues(alpha: 0), look.lit, g)!;
    _edge.color = Color.lerp(
      look.light,
      Color.lerp(look.lit, const Color(0xFFFFFFFF), 0.3),
      g,
    )!;
    canvas
      ..save()
      ..translate(size.width / 2, size.height * _lineAt)
      ..rotate(math.pi / 4 + math.pi * turn)
      ..drawRect(r.inflate(1.5 * g), _halo)
      ..drawRect(r, _fill)
      ..drawRect(r, _edge)
      ..restore();
  }

  @override
  bool shouldRepaint(_Diamond old) => old.lit != lit || old.look != look;
}
