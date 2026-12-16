import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/seed.dart';
import '../../domain/ladder.dart';
import '../../domain/ranking.dart';
import '../../state/rescue.dart';
import '../../widgets/ui.dart';
import '../dealer/dealer_app.dart';
import '../track/map_view.dart';
import '../twin/twin_screen.dart';
import '../twin/twin_view.dart';
import 'plant_app.dart';

/// Responsive entry: control room on laptops, a tabbed shell on phones.
class AdaptiveHome extends StatelessWidget {
  const AdaptiveHome({super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => box.maxWidth >= 900 ? const StagePage() : const MobileShell(),
      );
}

// ---------- shared pieces ----------

class Rolling extends StatelessWidget {
  final double value;
  final String Function(double) fmt;
  final TextStyle style;
  const Rolling(this.value, this.fmt, this.style, {super.key});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(end: value),
        duration: const Duration(milliseconds: 600),
        curve: kCurve,
        builder: (_, v, __) => Text(fmt(v), style: style),
      );
}

class DarkPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? border;
  const DarkPanel({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.border});
  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: dMid,
        padding: padding,
        decoration: BoxDecoration(
          color: C.surface,
          borderRadius: BorderRadius.circular(rBig),
          border: Border.all(color: border ?? C.line, width: 1),
          boxShadow: kShadow,
        ),
        child: child,
      );
}

TextStyle _lab() => T.label.copyWith(color: C.steel);

class KpiStrip extends ConsumerWidget {
  const KpiStrip({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(rescueProvider);
    final saved = s.history.fold<double>(0, (a, h) => a + h.saved);
    final times = s.history.map((h) => h.downtime.inMinutes).toList()..sort();
    final median = times.isEmpty ? 0 : times[times.length ~/ 2];
    Widget kpi(String label, Widget value) => Padding(
          padding: const EdgeInsets.only(right: 26),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(label, style: _lab().copyWith(fontSize: 10)),
            value,
          ]),
        );
    return Row(mainAxisSize: MainAxisSize.min, children: [
      kpi('LINES RUNNING', Text('${s.halted ? 2 : 3} / 3', style: T.mono(20, color: s.halted ? C.orange : C.graphite))),
      kpi('RESCUES', Rolling(s.history.length.toDouble(), (v) => v.round().toString(), T.mono(20, color: C.graphite))),
      kpi('RUPEES SAVED', Rolling(saved, (v) => rupees(v), T.mono(20, color: C.green))),
      kpi('MEDIAN RESCUE', Text('$median min', style: T.mono(20, color: C.graphite))),
    ]);
  }
}

/// The Rescue Ladder as a strip. The active rung glows.
class LadderStrip extends ConsumerWidget {
  const LadderStrip({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(rescueProvider);
    final active = switch (s.phase) {
      Phase.running => -1,
      Phase.halted => 0,
      Phase.ladder => 1 + min(s.ladderStep, 3) - 1,
      Phase.auction || Phase.tracking || Phase.handover => 3,
      Phase.delivered => 99,
    };
    final done = s.phase == Phase.delivered;
    return Row(children: [
      for (var i = 0; i < Rung.values.length; i++) ...[
        Expanded(
          child: AnimatedContainer(
            duration: dMid,
            padding: const EdgeInsets.symmetric(vertical: 7),
            decoration: BoxDecoration(
              color: done ? C.greenSoft : (i == active ? C.yellow : C.surface),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: done ? C.green.withOpacity(0.4) : (i == active ? C.yellow : C.line)),
              boxShadow: i == active ? [BoxShadow(color: C.yellow.withOpacity(0.45), blurRadius: 16, spreadRadius: -2, offset: const Offset(0, 4))] : null,
            ),
            child: Center(
              child: Text(Rung.values[i].title.toUpperCase(),
                  style: T.label.copyWith(fontSize: 9, color: done ? C.green : (i == active ? C.graphite : C.steel))),
            ),
          ),
        ),
        if (i < Rung.values.length - 1) const SizedBox(width: 4),
      ],
    ]);
  }
}

class CaptionBar extends ConsumerWidget {
  const CaptionBar({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(rescueProvider);
    final on = s.autopilot && s.caption.isNotEmpty;
    return AnimatedSwitcher(
      duration: dMid,
      child: on
          ? Container(
              key: ValueKey(s.caption),
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              decoration: BoxDecoration(
                color: C.graphite,
                borderRadius: BorderRadius.circular(99),
                boxShadow: kShadowLift,
              ),
              child: Text(s.caption, style: T.h2.copyWith(color: C.surface), textAlign: TextAlign.center),
            ).animate().fadeIn(duration: 200.ms).slideY(begin: 0.3, end: 0, duration: 260.ms)
          : const SizedBox(key: ValueKey('none'), height: 0),
    );
  }
}

/// A guarded stop switch. Press it to start the story by hand.
class StopSwitch extends ConsumerWidget {
  const StopSwitch({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(rescueProvider);
    final live = s.phase == Phase.running || s.phase == Phase.delivered;
    return InkWell(
      borderRadius: BorderRadius.circular(rSmall),
      onTap: live
          ? () {
              final c = ref.read(rescueProvider.notifier);
              c.reset();
              c.haltLine();
            }
          : null,
      child: AnimatedContainer(
        duration: dMid,
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: live ? C.red : C.chip,
          borderRadius: BorderRadius.circular(99),
          boxShadow: live ? [BoxShadow(color: C.red.withOpacity(0.35), blurRadius: 16, spreadRadius: -4, offset: const Offset(0, 8))] : null,
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.power_settings_new, color: live ? Colors.white : C.steel, size: 18),
          const SizedBox(width: 6),
          Text(live ? 'STOP LINE C2' : 'LINE STOPPED',
              style: T.label.copyWith(color: live ? Colors.white : C.steel, fontSize: 11)),
        ]),
      ),
    );
  }
}

class AutopilotButton extends ConsumerWidget {
  const AutopilotButton({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(rescueProvider);
    final c = ref.read(rescueProvider.notifier);
    return InkWell(
      borderRadius: BorderRadius.circular(rSmall),
      onTap: s.autopilot && s.phase != Phase.delivered ? c.reset : c.runAutopilot,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: C.graphite,
          borderRadius: BorderRadius.circular(99),
          boxShadow: [BoxShadow(color: C.graphite.withOpacity(0.28), blurRadius: 18, spreadRadius: -4, offset: const Offset(0, 8))],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(s.autopilot && s.phase != Phase.delivered ? Icons.stop : Icons.play_arrow, color: C.yellow, size: 20),
          const SizedBox(width: 6),
          Text(s.autopilot && s.phase != Phase.delivered ? 'STOP DEMO' : 'AUTOPILOT DEMO',
              style: T.label.copyWith(color: Colors.white, fontSize: 11)),
        ]),
      ),
    );
  }
}

// ---------- the board ----------

class Board extends ConsumerWidget {
  final double twinHeight, mapHeight;
  const Board({super.key, this.twinHeight = 230, this.mapHeight = 260});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(rescueProvider);
    final tc = ref.watch(twinProvider);
    final w = s.winner;
    final tracking = s.phase == Phase.tracking || s.phase == Phase.handover || s.phase == Phase.delivered;
    final route = tracking && w != null ? routeFor(w.ranked.dealer.pos, plantPos) : null;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      DarkPanel(
        border: s.halted ? C.red.withOpacity(0.5) : C.line,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('DOWNTIME METER', style: _lab()),
              const SizedBox(height: 2),
              Text(rupees(s.cost), style: T.mono(38, color: s.halted ? C.red : C.graphite))
                  .animate(target: s.halted ? 1 : 0, onPlay: (c) => c.repeat(reverse: true))
                  .tint(color: C.red.withOpacity(0.0), end: 0),
              Text(
                s.halted
                    ? 'Stopped ${clock(s.downtime)} · demo clock 1 s = 1 min'
                    : s.phase == Phase.delivered
                        ? 'Line back up after ${clock(s.downtime)}'
                        : 'All lines running',
                style: T.small,
              ),
            ]),
          ),
          if (s.phase == Phase.delivered)
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('SAVED VS PHONE CALLS', style: _lab().copyWith(fontSize: 9)),
              Text(rupees(s.history.first.saved), style: T.mono(24, color: C.green)),
            ]).animate().fadeIn(duration: 300.ms).scale(begin: const Offset(0.9, 0.9)),
        ]),
      ),
      const SizedBox(height: 10),
      const LadderStrip(),
      const SizedBox(height: 10),
      DarkPanel(
        padding: EdgeInsets.zero,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(rBig),
          child: Container(
            color: C.concrete,
            child: Stack(children: [
              TwinView(controller: tc, height: twinHeight),
              Positioned(
                left: 10, top: 8,
                child: Tag(s.halted ? 'Digital twin · halted' : 'Digital twin · live',
                    color: s.halted ? C.red : C.green, filled: true),
              ),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 10),
      DarkPanel(
        padding: EdgeInsets.zero,
        child: MapView(
          ranked: s.ladder?.dealers ?? rankDealers(dealers: dealers, partId: 'p-bearing', from: plantPos),
          highlightId: w?.ranked.dealer.id,
          route: route,
          progress: s.progress,
          pitched: false,
          rings: !tracking,
          height: mapHeight,
          cam: route != null ? fitRoute(route) : null,
        ),
      ),
    ]);
  }
}

// ---------- the control room ----------

class Phone extends StatelessWidget {
  final String label;
  final double width, height;
  final Widget child;
  const Phone({super.key, required this.label, required this.width, required this.height, required this.child});
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        Text(label, style: _lab()),
        const SizedBox(height: 8),
        Container(
          width: width, height: height,
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFF1B1E23), width: 8),
            borderRadius: BorderRadius.circular(38),
            boxShadow: kShadowLift,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(size: Size(width, height)),
              child: Navigator(onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => Scaffold(body: child))),
            ),
          ),
        ),
      ]);
}

/// Soft paper canvas with a warm amber glow and a cool tint.
class PaperBg extends StatelessWidget {
  const PaperBg({super.key});
  @override
  Widget build(BuildContext context) => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(-0.9, -1.0),
            radius: 1.3,
            colors: [Color(0xFFFFF1CC), Color(0x00F5F4F0)],
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(1.0, 1.0),
              radius: 1.1,
              colors: [Color(0xFFE3ECFF), Color(0x00F5F4F0)],
            ),
          ),
        ),
      );
}

/// App mark: amber tile with a bridge (setu) glyph.
class Logo extends StatelessWidget {
  final double size;
  const Logo({super.key, this.size = 42});
  @override
  Widget build(BuildContext context) => Container(
        width: size, height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.3),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFCB45), C.yellow]),
          boxShadow: [BoxShadow(color: C.yellow.withOpacity(0.5), blurRadius: 16, spreadRadius: -4, offset: const Offset(0, 8))],
        ),
        child: Icon(Icons.hub_rounded, color: C.graphite, size: size * 0.56),
      );
}

class StagePage extends ConsumerWidget {
  const StagePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(rescueProvider);
    final c = ref.read(rescueProvider.notifier);
    return Scaffold(
      backgroundColor: C.concrete,
      body: Stack(children: [
        const Positioned.fill(child: PaperBg()),
        if (s.halted)
          const Positioned(left: 0, right: 0, top: 0, child: HazardStripe(height: 6)),
        SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
              child: LayoutBuilder(builder: (context, b) {
                final wide = b.maxWidth > 1180;
                return Row(children: [
                  const Logo(),
                  const SizedBox(width: 12),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('SpareSetu', style: T.h1),
                    Text('No line stops for want of a part', style: T.small),
                  ]),
                  const Spacer(),
                  if (wide) const KpiStrip(),
                  if (wide) const SizedBox(width: 10),
                  const AutopilotButton(),
                  const SizedBox(width: 10),
                  const StopSwitch(),
                  const SizedBox(width: 10),
                  InkWell(
                    onTap: c.reset,
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          color: C.surface, borderRadius: BorderRadius.circular(99), border: Border.all(color: C.line)),
                      child: Text('RESET', style: T.label.copyWith(color: C.steel, fontSize: 11)),
                    ),
                  ),
                ]);
              }),
            ),
            Container(height: 1, color: C.line),
            Expanded(
              child: LayoutBuilder(builder: (context, box) {
                final h = max(520.0, box.maxHeight - 90);
                final pw = (h * 0.5).clamp(330.0, 430.0).toDouble();
                final three = box.maxWidth >= 1300;
                final phones = Row(mainAxisSize: MainAxisSize.min, children: [
                  Phone(label: 'PLANT · ENGINEER', width: pw, height: h, child: const PlantApp())
                      .animate().fadeIn(duration: 400.ms).slideY(begin: 0.04, end: 0),
                  const SizedBox(width: 26),
                  Phone(label: 'DEALER · GUPTA BEARING HOUSE', width: pw, height: h, child: const DealerApp())
                      .animate().fadeIn(delay: 120.ms, duration: 400.ms).slideY(begin: 0.04, end: 0),
                ]);
                if (three) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Spacer(),
                      Padding(padding: const EdgeInsets.only(top: 14), child: phones),
                      const SizedBox(width: 26),
                      SizedBox(
                        width: 470,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: SingleChildScrollView(child: Board(twinHeight: 220, mapHeight: (h - 380).clamp(220.0, 420.0).toDouble())),
                        ),
                      ),
                      const Spacer(),
                    ]),
                  );
                }
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(children: [
                    phones,
                    const SizedBox(height: 22),
                    ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760), child: const Board()),
                  ]),
                );
              }),
            ),
            const CaptionBar(),
          ]),
        ),
      ]),
    );
  }
}

// ---------- phones and small screens ----------

class MobileShell extends ConsumerStatefulWidget {
  const MobileShell({super.key});
  @override
  ConsumerState<MobileShell> createState() => _MobileShellState();
}

class _MobileShellState extends ConsumerState<MobileShell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    final s = ref.watch(rescueProvider);
    return Scaffold(
      backgroundColor: C.concrete,
      body: SafeArea(
        child: Column(children: [
          if (s.halted) const HazardStripe(height: 6),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Row(children: [
              const Logo(size: 30),
              const SizedBox(width: 10),
              Text('SpareSetu', style: T.h2),
              const Spacer(),
              for (final e in [(0, 'Plant'), (1, 'Dealer'), (2, 'Live')])
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: InkWell(
                    onTap: () => setState(() => tab = e.$1),
                    child: AnimatedContainer(
                      duration: dFast,
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: tab == e.$1 ? C.graphite : C.surface,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: tab == e.$1 ? C.graphite : C.line),
                      ),
                      child: Text(e.$2.toUpperCase(),
                          style: T.label.copyWith(color: tab == e.$1 ? Colors.white : C.steel, fontSize: 10)),
                    ),
                  ),
                ),
            ]),
          ),
          Expanded(
            child: IndexedStack(index: tab, children: [
              Scaffold(body: const PlantApp()),
              Scaffold(body: const DealerApp()),
              SingleChildScrollView(padding: const EdgeInsets.all(12), child: const Board(twinHeight: 240, mapHeight: 300)),
            ]),
          ),
          const CaptionBar(),
          if (tab == 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: const AutopilotButton(),
            ),
        ]),
      ),
    );
  }
}
