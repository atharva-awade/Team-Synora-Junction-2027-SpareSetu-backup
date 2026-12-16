import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/seed.dart';
import '../../domain/ranking.dart';

const _kmLat = 111.0, _kmLng = 103.7; // km per degree near Nagpur

/// Where the map looks: a centre and how many km fit on the short side.
class MapCam {
  final double lat, lng, spanKm;
  const MapCam(this.lat, this.lng, this.spanKm);
}

const overviewCam = MapCam(21.05, 79.03, 30);

/// Camera that frames a whole route with some margin.
MapCam fitRoute(List<LatLng> r) {
  var minLa = 90.0, maxLa = -90.0, minLn = 180.0, maxLn = -180.0;
  for (final p in r) {
    minLa = min(minLa, p.lat); maxLa = max(maxLa, p.lat);
    minLn = min(minLn, p.lng); maxLn = max(maxLn, p.lng);
  }
  final h = (maxLa - minLa) * _kmLat, w = (maxLn - minLn) * _kmLng;
  return MapCam((minLa + maxLa) / 2, (minLn + maxLn) / 2, max(max(h, w) * 1.5, 9));
}

/// Uniform scale so rings are true circles.
double kmToPx(Size s, MapCam c) => min(s.width, s.height) / c.spanKm;

Offset toXY(LatLng p, Size s, [MapCam c = overviewCam]) {
  final k = kmToPx(s, c);
  return Offset(s.width / 2 + (p.lng - c.lng) * _kmLng * k,
      s.height / 2 - (p.lat - c.lat) * _kmLat * k);
}

/// Route with one right-angle elbow, like a road. Dealer to plant.
List<LatLng> routeFor(LatLng from, LatLng to) =>
    [from, LatLng(from.lat, to.lng), to];

LatLng pointAlong(List<LatLng> r, double p) {
  double len(LatLng a, LatLng b) => haversineKm(a, b);
  final total = len(r[0], r[1]) + len(r[1], r[2]);
  var d = p.clamp(0.0, 1.0) * total;
  for (var i = 0; i < r.length - 1; i++) {
    final l = len(r[i], r[i + 1]);
    if (d <= l || i == r.length - 2) {
      final k = l == 0 ? 0.0 : (d / l).clamp(0.0, 1.0);
      return LatLng(r[i].lat + (r[i + 1].lat - r[i].lat) * k,
          r[i].lng + (r[i + 1].lng - r[i].lng) * k);
    }
    d -= l;
  }
  return r.last;
}

class MapView extends StatelessWidget {
  final List<RankedDealer> ranked;
  final String? highlightId;
  final bool rings;
  final List<LatLng>? route;
  final double progress;
  final bool pitched;
  final double height;
  final MapCam? cam;
  const MapView({
    super.key,
    this.ranked = const [],
    this.highlightId,
    this.rings = true,
    this.route,
    this.progress = 0,
    this.pitched = false,
    this.height = 300,
    this.cam,
  });

  @override
  Widget build(BuildContext context) {
    final map = CustomPaint(
      painter: _MapPainter(ranked, highlightId, rings, route, progress, cam ?? overviewCam),
      size: Size.infinite,
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(rBig),
      child: Container(
        height: height,
        color: const Color(0xFFE8EDEE),
        child: pitched
            ? Transform(
                alignment: Alignment.bottomCenter,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0009)
                  ..rotateX(0.85),
                child: Transform.scale(scale: 1.3, alignment: Alignment.bottomCenter, child: map),
              )
            : map,
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  final List<RankedDealer> ranked;
  final String? highlightId;
  final bool rings;
  final List<LatLng>? route;
  final double progress;
  final MapCam cam;
  _MapPainter(this.ranked, this.highlightId, this.rings, this.route, this.progress, this.cam);

  @override
  void paint(Canvas canvas, Size size) {
    // Stylised road network (demo): ring road, two highways, a few lanes.
    final road = Paint()
      ..color = Colors.white
      ..strokeWidth = 7
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final minor = Paint()
      ..color = const Color(0xFFF7F8F8)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    Offset o(double lat, double lng) => toXY(LatLng(lat, lng), size, cam);
    void poly(List<Offset> pts, Paint p) {
      final path = Path()..moveTo(pts[0].dx, pts[0].dy);
      for (final q in pts.skip(1)) {
        path.lineTo(q.dx, q.dy);
      }
      canvas.drawPath(path, p);
    }

    // Soft parks and lakes for a real-city feel (stylised).
    void blob(Offset c, double r, Color col) =>
        canvas.drawOval(Rect.fromCenter(center: c, width: r * 2, height: r * 1.3), Paint()..color = col);
    blob(o(21.126, 79.045), 34, const Color(0xFFD7E9D6));
    blob(o(21.12, 79.02), 46, const Color(0xFFCFE3F1));
    blob(o(21.04, 79.10), 40, const Color(0xFFD7E9D6));
    blob(o(21.19, 79.13), 30, const Color(0xFFCFE3F1));
    poly([o(20.80, 79.03), o(21.00, 79.01), o(21.10, 79.05), o(21.30, 79.09)], road); // NH44
    poly([o(21.30, 78.90), o(21.14, 79.02), o(21.08, 79.07), o(20.90, 79.16)], road); // Wardha Rd
    poly([o(21.10, 78.80), o(21.105, 78.99), o(21.15, 79.03), o(21.17, 79.30)], road);
    poly([o(21.00, 78.80), o(21.04, 79.00), o(21.05, 79.30)], minor);
    poly([o(21.20, 78.80), o(21.145, 79.05), o(21.12, 79.30)], minor);
    poly([o(20.90, 79.30), o(20.95, 79.02), o(21.05, 78.80)], minor);

    final plant = toXY(plantPos, size, cam);
    if (rings) {
      for (final m in [15, 30, 60]) {
        final km = m * cityKmh / 60 / roadFactor;
        final rPx = km * kmToPx(size, cam);
        canvas.drawCircle(
            plant, rPx,
            Paint()
              ..color = C.graphite.withOpacity(0.35)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2);
        final tp = TextPainter(
          text: TextSpan(text: '$m min', style: T.label.copyWith(fontSize: 10)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, plant + Offset(-tp.width / 2, -rPx - 13));
      }
    }

    if (route != null) {
      final pts = route!.map((p) => toXY(p, size, cam)).toList();
      final path = Path()..moveTo(pts[0].dx, pts[0].dy);
      for (final q in pts.skip(1)) {
        path.lineTo(q.dx, q.dy);
      }
      canvas.drawPath(path, Paint()
        ..color = C.graphite
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round);
      canvas.drawPath(path, Paint()
        ..color = C.yellow
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round);
    }

    // Dealer pins
    for (var i = 0; i < ranked.length; i++) {
      final r = ranked[i];
      final p = toXY(r.dealer.pos, size, cam);
      final hi = r.dealer.id == highlightId;
      canvas.drawCircle(p, hi ? 15 : 12, Paint()..color = hi ? C.yellow : C.surface);
      canvas.drawCircle(p, hi ? 15 : 12,
          Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = C.graphite);
      final tp = TextPainter(
        text: TextSpan(text: '${i + 1}', style: T.label.copyWith(color: C.graphite, fontSize: 12)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
    }

    // Plant pin
    final sq = Rect.fromCenter(center: plant, width: 22, height: 22);
    canvas.drawRRect(RRect.fromRectAndRadius(sq, const Radius.circular(4)), Paint()..color = C.graphite);
    final ptp = TextPainter(
      text: TextSpan(text: 'PLANT', style: T.label.copyWith(color: C.surface, fontSize: 7)),
      textDirection: TextDirection.ltr,
    )..layout();
    ptp.paint(canvas, plant - Offset(ptp.width / 2, ptp.height / 2));

    // Tempo
    if (route != null) {
      final here = pointAlong(route!, progress);
      final nxt = pointAlong(route!, min(1, progress + 0.02));
      final a = toXY(here, size, cam), b = toXY(nxt, size, cam);
      final ang = (b - a).distance < 0.01 ? 0.0 : atan2(b.dy - a.dy, b.dx - a.dx);
      canvas.save();
      canvas.translate(a.dx, a.dy);
      canvas.rotate(ang);
      canvas.scale(1.5);
      // shadow
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(2, 3), width: 30, height: 16),
              const Radius.circular(3)),
          Paint()..color = Colors.black26);
      // cargo box
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(-4, 0), width: 20, height: 14),
              const Radius.circular(2)),
          Paint()..color = C.yellow);
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(-4, 0), width: 20, height: 14),
              const Radius.circular(2)),
          Paint()..style = PaintingStyle.stroke..strokeWidth = 1.6..color = C.graphite);
      // cab
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(10, 0), width: 9, height: 12),
              const Radius.circular(2)),
          Paint()..color = C.graphite);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _MapPainter old) => true;
}
