import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../gasmon/gas_theme.dart';
import 'ice_output.dart';

class IceOutputCard extends StatelessWidget {
  const IceOutputCard(
      {super.key,
      required this.harvests,
      required this.factor,
      this.period = 'today'});
  final int? harvests;
  final double? factor;
  final String period;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: Theme.of(context).dividerColor.withValues(alpha: .3))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Iconsax.box, size: 22),
            const SizedBox(width: 10),
            Expanded(
                child: Text('Estimated ice output', style: gasTitle(context)))
          ]),
          const SizedBox(height: 12),
          Text(iceKg(estimatedIceKg(harvests, factor)),
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(
              harvests == null
                  ? 'Waiting for harvest readings.'
                  : '$harvests harvests $period${factor == null ? '' : ' × ${iceKg(factor)} per harvest'}',
              style: gasBody(context)),
          const SizedBox(height: 8),
          Text(
              factor == null
                  ? 'Set kilograms per harvest in Equipment → Edit → How it runs.'
                  : 'Estimated using the current kg per harvest setting. Actual batch weight may vary.',
              style: gasBody(context)),
        ]),
      );
}
