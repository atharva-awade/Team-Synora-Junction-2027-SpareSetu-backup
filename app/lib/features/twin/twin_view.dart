import 'dart:math';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../core/theme.dart';
import '../../data/seed.dart';
import 'engine.dart';

class TwinController extends ChangeNotifier {
  MachineKind kind = MachineKind.conveyor;
  MachineState state = MachineState.healthy;
  String? failed; // which part is worn or broken
  bool exploded = false;
  bool xray = false;
  String? selected;
  String? hovered;
  double swapT = 1;
  DateTime? _swapStart;
  Camera cam = Camera(-0.55, 0.42);

  void setMachine(MachineState s, {String? part}) {
    state = s;
    if (part != null) failed = part;
    if (s == MachineState.healthy) failed = null;
    notifyListeners();
  }

  void setKind(MachineKind k) {
    kind = k;
    selected = null;
    failed = null;
    state = MachineState.healthy;
    notifyListeners();
  }

  /// Break any part yourself: right-click or long-press it.
  void failPart(String id) {
    failed = id;
    state = MachineState.broken;
    selected = id;
    notifyListeners();
  }

  void startSwap() {
    swapT = 0;
    _swapStart = DateTime.now();
    notifyListeners();
  }

  void tick() {
    if (_swapStart != null) {
      final k = DateTime.now().difference(_swapStart!).inMilliseconds / 1600.0;
      swapT = k.clamp(0.0, 1.0);
      if (swapT >= 1) _swapStart = null;
    }
  }

  void toggleExploded() {
    exploded = !exploded;
    notifyListeners();
  }

  void toggleXray() {
    xray = !xray;
    notifyListeners();
  }

  void select(String? id) {
    selected = id;
    notifyListeners();
  }

  void hover(String? id) {
    if (hovered != id) {
      hovered = id;
      notifyListeners();
    }
  }

  void preset(String name) {
    switch (name) {
      case 'Front':
        cam = Camera(0, 0.12, cam.zoom);
      case 'Top':
        cam = Camera(0, 1.35, cam.zoom);
      case 'Side':
        cam = Camera(1.35, 0.15, cam.zoom);
      default:
        cam = Camera(-0.55, 0.42, cam.zoom);
    }
    notifyListeners();
  }

  void zoomBy(double k) {
    cam.zoom = (cam.zoom * k).clamp(0.6, 3.2);
    notifyListeners();
  }
}

String partLabel(String id) {
  try {
    return partById(id).name;
  } catch (_) {
    return id;
  }
}

/// Live telemetry for the HUD. Numbers follow the machine state.
class Gauges {
  final double rpm, amps, vib, temp;
  const Gauges(this.rpm, this.amps, this.vib, this.temp);
  static Gauges of(MachineState s, double t) {
    final n = sin(t * 3.1) * 0.5 + sin(t * 7.7) * 0.25;
    return switch (s) {
      MachineState.healthy => Gauges(1450 + n * 8, 4.2 + n * 0.1, 1.8 + n * 0.15, 48 + n),
      MachineState.worn => Gauges(1380 + n * 25, 4.9 + n * 0.3, 4.6 + n * 0.5, 71 + n * 2),
      MachineState.broken => const Gauges(0, 0, 0, 94),
    };
  }
}

/// Drag to orbit, scroll or pinch to zoom, hover to label, tap to inspect,
/// right-click or long-press to break a part.
class TwinView extends StatefulWidget {
  final TwinController controller;
  final double height;
  final bool hud;
  const TwinView({super.key, required this.controller, this.height = 280, this.hud = true});
  @override
  State<TwinView> createState() => _TwinViewState();
}

class _TwinViewState extends State<TwinView> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double t = 0;
  double _lastTouch = -10;
  double _scaleStart = 1;
  List<Projected> last = [];
  Offset? mouse;

  TwinController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((d) {
      if (!mounted) return;
      c.tick();
      t = d.inMicroseconds / 1e6;
      // gentle idle rotation until someone touches it
      if (t - _lastTouch > 4) c.cam.yaw += 0.0025;
      setState(() {});
    })..start();
    c.addListener(_rebuild);
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    c.removeListener(_rebuild);
    _ticker.dispose();
    super.dispose();
  }

  String? _hit(Offset p) {
    for (final f in last.reversed) {
      if (f.partId != null && f.path.contains(p)) return f.partId;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final size = Size(box.maxWidth, widget.height);
      final scene = buildScene(SceneOpts(c.kind, c.state, c.failed, t, c.exploded, c.swapT));
      last = project(scene.faces, c.cam, size, base: c.exploded ? 0.8 : (c.kind == MachineKind.conveyor ? 1.05 : 1.0));
      final g = Gauges.of(c.state, t);
      return MouseRegion(
        onHover: (e) {
          mouse = e.localPosition;
          c.hover(_hit(e.localPosition));
        },
        onExit: (_) => c.hover(null),
        cursor: c.hovered != null ? SystemMouseCursors.click : SystemMouseCursors.grab,
        child: Listener(
          onPointerSignal: (e) {
            if (e is PointerScrollEvent) {
              _lastTouch = t;
              c.zoomBy(e.scrollDelta.dy > 0 ? 0.92 : 1.08);
            }
          },
          onPointerDown: (e) {
            if (e.buttons == kSecondaryMouseButton) {
              final id = _hit(e.localPosition);
              if (id != null) c.failPart(id);
            }
          },
          child: GestureDetector(
            onScaleStart: (d) => _scaleStart = c.cam.zoom,
            onScaleUpdate: (d) {
              _lastTouch = t;
              c.cam.yaw += d.focalPointDelta.dx * 0.01;
              c.cam.pitch = (c.cam.pitch + d.focalPointDelta.dy * 0.008).clamp(0.05, 1.4);
              if (d.scale != 1) c.cam.zoom = (_scaleStart * d.scale).clamp(0.6, 3.2);
            },
            onTapUp: (d) => c.select(_hit(d.localPosition)),
            onLongPressStart: (d) {
              final id = _hit(d.localPosition);
              if (id != null) c.failPart(id);
            },
            child: SizedBox(
              height: widget.height,
              width: double.infinity,
              child: Stack(children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _TwinPainter(last, c.selected, c.hovered, c.xray, c.state == MachineState.broken, mouse),
                  ),
                ),
                if (widget.hud)
                  Positioned(
                    left: 10, bottom: 10,
                    child: _Hud(g: g, state: c.state),
                  ),
              ]),
            ),
          ),
        ),
      );
    });
  }
}

class _Hud extends StatelessWidget {
  final Gauges g;
  final MachineState state;
  const _Hud({required this.g, required this.state});
  @override
  Widget build(BuildContext context) {
    final col = switch (state) { MachineState.healthy => C.green, MachineState.worn => C.orange, MachineState.broken => C.red };
    Widget cell(String k, String v, {bool warn = false}) => Padding(
          padding: const EdgeInsets.only(right: 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(k, style: T.label.copyWith(fontSize: 9)),
            Text(v, style: T.mono(13, color: warn ? col : C.graphite)),
          ]),
        );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(rSmall),
        border: Border.all(color: C.line),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        cell('RPM', g.rpm.toStringAsFixed(0)),
        cell('AMPS', g.amps.toStringAsFixed(1), warn: state != MachineState.healthy),
        cell('VIB mm/s', g.vib.toStringAsFixed(1), warn: state != MachineState.healthy),
        cell('TEMP °C', g.temp.toStringAsFixed(0), warn: state != MachineState.healthy),
      ]),
    );
  }
}

class _TwinPainter extends CustomPainter {
  final List<Projected> faces;
  final String? selected, hovered;
  final bool xray, broken;
  final Offset? mouse;
  _TwinPainter(this.faces, this.selected, this.hovered, this.xray, this.broken, this.mouse);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFFFF), Color(0xFFEFEDE7)],
          ).createShader(Offset.zero & size));
    // Soft floor pool under the machine.
    canvas.drawOval(
        Rect.fromCenter(center: Offset(size.width / 2, size.height * 0.80), width: size.width * 0.95, height: size.height * 0.30),
        Paint()
          ..shader = const RadialGradient(colors: [Color(0x22101828), Color(0x00101828)])
              .createShader(Rect.fromCenter(center: Offset(size.width / 2, size.height * 0.80), width: size.width * 0.95, height: size.height * 0.30)));
    for (final p in faces) {
      final isSel = selected != null && p.partId == selected;
      final isHov = hovered != null && p.partId == hovered;
      final dim = selected != null && !isSel && p.partId != null;
      final fill = Paint()
        ..style = PaintingStyle.fill
        ..color = xray && p.partId == null
            ? p.color.withOpacity(0.12)
            : (dim ? p.color.withOpacity(0.35) : p.color);
      canvas.drawPath(p.path, fill);
      final edge = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSel ? 2.4 : (isHov ? 2 : 0.6)
        ..color = isSel ? C.yellow : (isHov ? C.graphite : (xray ? C.steel : Colors.black26));
      canvas.drawPath(p.path, edge);
    }
    if (hovered != null && mouse != null) {
      final tp = TextPainter(
        text: TextSpan(text: partLabel(hovered!), style: T.label.copyWith(color: Colors.white, fontSize: 12)),
        textDirection: TextDirection.ltr,
      )..layout();
      final r = Rect.fromLTWH(mouse!.dx + 12, mouse!.dy - 26, tp.width + 16, tp.height + 10);
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(6)), Paint()..color = C.graphite);
      tp.paint(canvas, r.topLeft + const Offset(8, 5));
    }
    if (broken) {
      final tp = TextPainter(
        text: TextSpan(text: 'LINE HALTED', style: T.label.copyWith(color: C.red)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(size.width - tp.width - 12, 10));
    }
  }

  @override
  bool shouldRepaint(covariant _TwinPainter old) => true;
}
