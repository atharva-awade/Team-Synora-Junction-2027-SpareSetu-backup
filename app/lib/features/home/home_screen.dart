import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../data/seed.dart';
import '../../domain/downtime.dart';
import '../../state/rescue.dart';
import '../../widgets/ui.dart';

class HomeScreen extends ConsumerWidget {
  final VoidCallback goRescue;
  const HomeScreen({super.key, required this.goRescue});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(rescueProvider);
    final lx = ref.watch(lxProvider);
    final c = ref.read(rescueProvider.notifier);
    final halted = s.halted;
    return Column(children: [
      StatusBar(halted: halted, title: s.line.name, subtitle: '$plantName · $plantArea'),
      Expanded(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Panel(
            border: halted ? C.red : C.line,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(lx.t('downtime').toUpperCase(), style: T.label),
              const SizedBox(height: 6),
              AnimatedDefaultTextStyle(
                duration: dMid,
                style: T.big.copyWith(color: halted ? C.red : C.graphite),
                child: Text(rupees(s.cost)),
              ),
              const SizedBox(height: 4),
              Text(
                halted
                    ? 'Stopped for ${clock(s.downtime)}  ·  ${rupees(s.line.costPerHour)} per hour'
                    : s.phase == Phase.delivered
                        ? 'Line back up after ${clock(s.downtime)}'
                        : 'All lines running. Each stopped hour costs ${rupees(s.line.costPerHour)}.',
                style: T.small,
              ),
              if (s.phase == Phase.delivered) ...[
                const Divider(height: 24),
                Text(lx.t('saved').toUpperCase(), style: T.label),
                Text(rupees(rupeesSaved(s.downtime, s.line.costPerHour)),
                    style: T.h1.copyWith(color: C.green)),
                Text('Against a ${baselineHours.round()}-hour stop when buying by phone calls (assumption)',
                    style: T.small),
              ],
              const SizedBox(height: 6),
              Text('Demo clock: 1 second = 1 minute', style: T.small),
            ]),
          ),
          const SizedBox(height: 12),
          Text('LINES', style: T.label),
          const SizedBox(height: 6),
          for (final l in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Panel(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(children: [
                  Container(
                    width: 10, height: 10,
                    decoration: BoxDecoration(
                      color: (l.id == s.line.id && halted) ? C.red : C.green,
                      shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(l.name, style: T.body)),
                  Text('${rupees(l.costPerHour)}/h', style: T.small),
                ]),
              ),
            ),
          const SizedBox(height: 8),
          Row(children: [
            Text('LAST RESCUES', style: T.label),
            const Spacer(),
            const DemoBadge(),
          ]),
          const SizedBox(height: 6),
          if (s.history.isEmpty)
            Panel(child: Text('No rescues yet. Stop the line to see one run end to end.', style: T.small))
          else
            for (final h in s.history.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Panel(
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${h.part} from ${h.dealer}', style: T.body),
                        Text('Down ${clock(h.downtime)} · cost ${rupees(h.cost)}', style: T.small),
                      ]),
                    ),
                    Text('+${rupees(h.saved)}', style: T.h2.copyWith(color: C.green)),
                  ]),
                ),
              ),
        ]),
      ),
      Container(
        decoration: const BoxDecoration(
          color: C.concrete,
          border: Border(top: BorderSide(color: C.line)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        child: halted
            ? ActionRail(label: lx.t('start_rescue'), onTap: goRescue)
            : ActionRail(
                label: lx.t('halt'),
                color: C.surface,
                onTap: () {
                  c.reset();
                  c.haltLine();
                  goRescue();
                }),
      ),
    ]);
  }
}
