import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';


/// The NEFORUM mark, yellow on the purple tile: a diamond whose top half is
/// the broadcast sign (a point, an arc over it, the roof as the outer arc)
/// and whose bottom half breaks into bars, one for every platform.
/// "One message, every platform." Geometry: [MarkGeometry].
///
/// With [animate] the arc and then each bar light up in turn, the message
/// travelling out (used while publishing).
///
/// The tile keeps its rounded corners with the square corner style: it is the
/// logo, the same one the app icon and text cards carry.
class NeforumMark extends StatefulWidget {
  const NeforumMark({super.key, this.size = 40, this.animate = false, this.gradient});

  final double size;
  final bool animate;

  /// Defaults to the fixed brand tile ([Brand.markGradient]).
  final Gradient? gradient;

  @override
  State<NeforumMark> createState() => _NeforumMarkState();
}

class _NeforumMarkState extends State<NeforumMark> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  /// Animated unless the system asks for less motion: then the whole mark
  /// shows, still.
  bool get _animated => widget.animate && !context.reduceMotion;

  void _follow() {
    if (_animated && !_c.isAnimating) _c.repeat();
    if (!_animated && _c.isAnimating) _c.stop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow();
  }

  @override
  void didUpdateWidget(NeforumMark old) {
    super.didUpdateWidget(old);
    _follow();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return Container(
      width: s,
      height: s,
      decoration: BoxDecoration(
        gradient: widget.gradient ?? Brand.markGradient,
        borderRadius: BorderRadius.circular(s * 0.3),
      ),
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(
          painter: _MarkPainter(progress: _animated ? _c.value : null),
        ),
      ),
    );
  }
}

/// Paints the full mark (tile and diamond) into [rect], for canvases that are
/// not widgets (generated text cards).
void paintNeforumMark(Canvas canvas, Rect rect) {
  final tile = RRect.fromRectAndRadius(rect, Radius.circular(rect.width * 0.3));
  canvas.drawRRect(tile, Paint()..shader = Brand.markGradient.createShader(rect));
  canvas.save();
  canvas.translate(rect.left, rect.top);
  _MarkPainter().paint(canvas, rect.size);
  canvas.restore();
}

class _MarkPainter extends CustomPainter {
  _MarkPainter({this.progress});

  /// 0..1 animation phase, or null for the static mark.
  final double? progress;

  /// Opacity of the [i]th moving part (0 = the arc, then each bar).
  double _alpha(int i) {
    if (progress == null) return 1;
    // Each part lights up a little after the one before it.
    final phase = (progress! - i * 0.12) % 1.0;
    return 0.3 + 0.7 * (phase < 0.5 ? math.sin(phase * math.pi * 2).clamp(0.0, 1.0) : 0.0);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    final orbit = Path()..moveTo(38,39)..cubicTo(69,13,91,21,89,43)..cubicTo(86,66,57,83,26,80)..cubicTo(58,77,79,57,80,42)..cubicTo(82,25,60,28,38,39)..close();
    canvas.drawPath(orbit, Paint()..shader = LinearGradient(colors: [const Color(0xFF00E5E7).withValues(alpha: _alpha(0)), const Color(0xFFE64CDB)]).createShader(const Rect.fromLTWH(20,20,70,65)));
    final trail = Paint()..strokeWidth = 4..strokeCap = StrokeCap.round;
    for (final (i, x, y, ex, ey) in [(1,22.0,57.0,31.0,54.0),(2,17.0,65.0,32.0,60.0),(3,26.0,72.0,33.0,69.0)]) {
      canvas.drawLine(Offset(x,y), Offset(ex,ey), trail..color = const Color(0xFFA78BFA).withValues(alpha: _alpha(i)));
    }
    final plane = Path()..moveTo(28,47)..lineTo(76,31)..quadraticBezierTo(80,30,78,35)..lineTo(60,67)..quadraticBezierTo(58,70,55,67)..lineTo(48,61)..lineTo(40,72)..quadraticBezierTo(37,74,38,69)..lineTo(40,56)..close();
    canvas.drawPath(plane, Paint()..color = Colors.white);
    final fold = Path()..moveTo(40,56)..lineTo(70,37)..lineTo(48,61)..lineTo(40,72)..close();
    canvas.drawPath(fold, Paint()..color = const Color(0xFFA78BFA));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.progress != progress;
}

/// Mark + "NEFORUM" wordmark.
///
/// The type follows the text size setting; where it no longer fits the width
/// it is given (the sidebar, a phone's About card), the tagline ends in an
/// ellipsis instead of running past the edge.
class NeforumWordmark extends StatelessWidget {
  const NeforumWordmark({super.key, this.size = 30, this.showTagline = false, this.onChrome = false});

  final double size;
  final bool showTagline;

  /// Type in the navigation chrome's colors ([NfColors.onChrome]).
  final bool onChrome;

  @override
  Widget build(BuildContext context) {
    final nf = context.nf;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        NeforumMark(size: size),
        SizedBox(width: size * 0.36),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'نشرینو',
                softWrap: false,
                overflow: TextOverflow.fade,
                style: TextStyle(
                  fontFamily: Fonts.display,
                  fontWeight: FontWeight.w700,
                  fontSize: size * 0.62,
                  letterSpacing: 0,
                  height: 1.35,
                  color: onChrome ? nf.onChrome : nf.text,
                ),
              ),
              if (showTagline) ...[
                SizedBox(height: size * 0.12),
                Text(
                  'یک محتوا، بی‌نهایت مقصد',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: size * 0.34, color: onChrome ? nf.onChromeMuted : nf.textFaint, height: 1.35, fontWeight: FontWeight.w500),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
