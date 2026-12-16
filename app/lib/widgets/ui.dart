import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Hazard stripes. Shown only when a line is halted.
class HazardStripe extends StatelessWidget {
  final double height;
  const HazardStripe({super.key, this.height = 8});
  @override
  Widget build(BuildContext context) =>
      ClipRRect(borderRadius: BorderRadius.circular(height / 2), child: SizedBox(height: height, width: double.infinity, child: CustomPaint(painter: _Hazard())));
}

class _Hazard extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = C.yellow);
    final p = Paint()..color = C.graphite;
    const w = 14.0;
    for (double x = -size.height; x < size.width + size.height; x += w * 2) {
      final path = Path()
        ..moveTo(x, size.height)
        ..lineTo(x + w, size.height)
        ..lineTo(x + w + size.height, 0)
        ..lineTo(x + size.height, 0)
        ..close();
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final Color? border;
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color, this.border});
  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color ?? C.surface,
          borderRadius: BorderRadius.circular(rBig),
          border: Border.all(color: border ?? C.line, width: 1),
          boxShadow: kShadow,
        ),
        child: child,
      );
}

/// Pill tag. Soft tinted by default, solid when filled.
class Tag extends StatelessWidget {
  final String text;
  final Color color;
  final bool filled;
  const Tag(this.text, {super.key, this.color = C.steel, this.filled = false});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: filled ? color : color.withOpacity(0.10),
          borderRadius: BorderRadius.circular(99),
          border: filled ? null : Border.all(color: color.withOpacity(0.28)),
        ),
        child: Text(text.toUpperCase(),
            style: T.label.copyWith(color: filled ? Colors.white : color, fontSize: 10, letterSpacing: 0.7)),
      );
}

class DemoBadge extends StatelessWidget {
  const DemoBadge({super.key});
  @override
  Widget build(BuildContext context) => const Tag('Demo data', color: C.steel);
}

/// Primary action: ink pill with an amber icon. Every screen has one.
class ActionRail extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color color;
  final Color textColor;
  const ActionRail({super.key, required this.label, this.icon, this.onTap,
      this.color = C.graphite, this.textColor = Colors.white});
  @override
  State<ActionRail> createState() => _ActionRailState();
}

class _ActionRailState extends State<ActionRail> {
  bool down = false, hover = false;
  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    // Legacy callers passed amber with dark text; keep that readable.
    final amber = widget.color == C.yellow;
    final secondary = widget.color == C.surface;
    final bg = enabled ? widget.color : C.chip;
    final fg = enabled ? ((amber || secondary) ? C.graphite : widget.textColor) : C.steel;
    return MouseRegion(
      onEnter: (_) => setState(() => hover = true),
      onExit: (_) => setState(() => hover = false),
      cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      child: GestureDetector(
        onTapDown: (_) => setState(() => down = true),
        onTapCancel: () => setState(() => down = false),
        onTapUp: (_) => setState(() => down = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: down ? 0.98 : 1,
          duration: dFast,
          child: AnimatedContainer(
            duration: dMid,
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(16),
              border: secondary && enabled ? Border.all(color: C.line) : null,
              gradient: enabled && !amber && !secondary
                  ? LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color.lerp(bg, Colors.white, hover ? 0.18 : 0.10)!, bg])
                  : null,
              boxShadow: enabled && secondary
                  ? kShadow
                  : enabled
                  ? [
                      BoxShadow(color: bg.withOpacity(0.30), blurRadius: hover ? 26 : 18, spreadRadius: -6, offset: const Offset(0, 10)),
                    ]
                  : null,
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: 20, color: amber || secondary || !enabled ? fg : C.yellow),
                const SizedBox(width: 8),
              ],
              Text(widget.label, style: T.btn.copyWith(color: fg)),
            ]),
          ),
        ),
      ),
    );
  }
}

class SmallButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool active;
  const SmallButton(this.label, {super.key, this.icon, this.onTap, this.active = false});
  @override
  Widget build(BuildContext context) => MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: dMid,
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: active ? C.graphite : C.surface,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: active ? C.graphite : C.line, width: 1),
              boxShadow: active
                  ? [BoxShadow(color: C.graphite.withOpacity(0.22), blurRadius: 14, spreadRadius: -4, offset: const Offset(0, 6))]
                  : const [BoxShadow(color: Color(0x08101828), blurRadius: 2, offset: Offset(0, 1))],
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[Icon(icon, size: 16, color: active ? C.yellow : C.graphite), const SizedBox(width: 6)],
              Text(label, style: T.body.copyWith(fontSize: 13, fontWeight: FontWeight.w700, color: active ? Colors.white : C.graphite)),
            ]),
          ),
        ),
      );
}

/// A glowing status dot.
class StatusDot extends StatelessWidget {
  final Color color;
  final double size;
  const StatusDot(this.color, {super.key, this.size = 10});
  @override
  Widget build(BuildContext context) => Container(
        width: size, height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle, boxShadow: [
          BoxShadow(color: color.withOpacity(0.45), blurRadius: 8, spreadRadius: 1),
        ]),
      );
}

/// Soft header with a status colour.
class StatusBar extends StatelessWidget {
  final bool halted;
  final String title;
  final String subtitle;
  const StatusBar({super.key, required this.halted, required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) {
    final col = halted ? C.red : C.green;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [halted ? C.redSoft : C.surface, C.surface],
        ),
        border: const Border(bottom: BorderSide(color: C.line)),
      ),
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      child: Row(children: [
        StatusDot(col, size: 11),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: T.h2),
            const SizedBox(height: 2),
            Text(subtitle, style: T.small),
          ]),
        ),
        Tag(halted ? 'Halted' : 'Running', color: col),
      ]),
    );
  }
}
