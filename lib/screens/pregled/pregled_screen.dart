// ABOUTME: Pregled (overview) screen showing national RPG totals for the latest snapshot.
// ABOUTME: Displays summary cards, bar chart, municipality rankings, farm size distribution, and age structure.

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../data/models/age_bracket.dart';
import '../../data/models/org_form.dart';
import '../../data/models/snapshot.dart';
import '../../data/name_resolver.dart';
import '../../data/serbian_normalise.dart';
import '../../layout/breakpoints.dart';
import '../../layout/screen_scaffold.dart';
import '../../widgets/guidance.dart';
import '../../utils/chart_helpers.dart';
import '../../providers/age_provider.dart';
import '../../providers/data_provider.dart';
import '../../providers/farm_size_provider.dart';
import '../../theme.dart';
import '../../widgets/data_error_message.dart';

class PregledScreen extends ConsumerWidget {
  const PregledScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(dataRepositoryProvider);
    final resolver = ref.watch(nameResolverProvider).valueOrNull;

    return dataAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Greška: $e')),
      data: (snapshots) {
        if (snapshots.isEmpty) {
          return const Center(child: Text('Nema podataka'));
        }
        return ScreenScaffold(
          guidanceKey: GuidanceScreen.overview,
          title: 'Pregled',
          child: RefreshIndicator(
            onRefresh: () async {
              final farmSizeState = ref.read(farmSizeRepositoryProvider);
              final ageState = ref.read(ageRepositoryProvider);
              if (farmSizeState.hasError) {
                ref.invalidate(farmSizeRepositoryProvider);
              }
              if (ageState.hasError) {
                ref.invalidate(ageRepositoryProvider);
              }
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: _PregledBody(snapshots: snapshots, resolver: resolver),
            ),
          ),
        );
      },
    );
  }
}

class _PregledBody extends StatelessWidget {
  const _PregledBody({required this.snapshots, this.resolver});

  final List<Snapshot> snapshots;
  final NameResolver? resolver;

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,###', 'sr');
    final latest = snapshots.last;
    final hasPrevious = snapshots.length > 1;
    final previous = hasPrevious ? snapshots[snapshots.length - 2] : null;

    final totalRegistered = latest.records.fold(
      0,
      (sum, r) => sum + r.totalRegistered,
    );
    final totalActive = latest.records.fold(
      0,
      (sum, r) => sum + r.activeHoldings,
    );

    final prevRegistered = previous?.records.fold(
      0,
      (sum, r) => sum + r.totalRegistered,
    );
    final prevActive = previous?.records.fold(
      0,
      (sum, r) => sum + r.activeHoldings,
    );

    final municipalityCount = latest.records
        .map(
          (record) =>
              resolver?.canonicalKey(record.municipalityName) ??
              normaliseSerbianName(record.municipalityName),
        )
        .toSet()
        .length;

    final activityRate = totalRegistered > 0
        ? totalActive / totalRegistered * 100
        : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Podaci na dan: ${DateFormat('dd.MM.yyyy').format(latest.date)}'),
        Text(
          'Period: ${DateFormat('dd.MM.yyyy').format(snapshots.first.date)} – '
          '${DateFormat('dd.MM.yyyy').format(latest.date)}',
        ),
        Text(
          'Učitani snimci: ${fmt.format(snapshots.length)} • '
          'Opštine: ${fmt.format(municipalityCount)}',
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final cards = [
              _SummaryCard(
                label: 'Ukupno registrovanih',
                value: fmt.format(totalRegistered),
                delta: _delta(totalRegistered, prevRegistered),
              ),
              _SummaryCard(
                label: 'Aktivnih gazdinstava',
                value: fmt.format(totalActive),
                delta: _delta(totalActive, prevActive),
              ),
              _SummaryCard(
                label: 'Stopa aktivnosti',
                value:
                    '${activityRate.toStringAsFixed(1).replaceAll('.', ',')}%',
              ),
            ];
            const gap = 12.0;
            final cardWidth = (constraints.maxWidth - gap * 2) / cards.length;
            // Allow six ems for label words inside each card's 16 dp padding.
            final labelSize = Theme.of(context).textTheme.bodySmall!.fontSize!;
            final minLabelWidth =
                MediaQuery.textScalerOf(context).scale(labelSize) * 6;
            if (cardWidth - 32 < minLabelWidth) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: gap,
                children: cards,
              );
            }
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: gap,
                children: [for (final card in cards) Expanded(child: card)],
              ),
            );
          },
        ),
        const SizedBox(height: 24),
        _BarChartSection(latest: latest),
        const SizedBox(height: 24),
        _MunicipalityRankings(snapshots: snapshots, resolver: resolver),
        const SizedBox(height: 24),
        const _FarmSizeSummary(),
        const SizedBox(height: 24),
        const _AgeSummary(),
      ],
    );
  }

  String? _delta(int current, int? prev) {
    if (prev == null || prev == 0) return null;
    final pct = (current - prev) / prev * 100;
    final sign = pct >= 0 ? '+' : '';
    return '$sign${pct.toStringAsFixed(1).replaceAll('.', ',')}%';
  }
}

class _FarmSizeSummary extends ConsumerWidget {
  const _FarmSizeSummary();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncValue = ref.watch(farmSizeRepositoryProvider);
    return asyncValue.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) => DataErrorMessage(
        message: 'Podaci o veličini gazdinstava nisu dostupni',
        onRetry: () => ref.invalidate(farmSizeRepositoryProvider),
      ),
      data: (snapshots) {
        if (snapshots.isEmpty) return const SizedBox.shrink();
        final latest = snapshots.last;

        final totalFarms = latest.records.fold(
          0,
          (sum, r) => sum + r.totalFarms,
        );
        final totalArea = latest.records.fold(
          0.0,
          (sum, r) => sum + r.totalArea,
        );
        final avgSize = totalFarms > 0 ? totalArea / totalFarms : 0.0;

        final countUpTo5 = latest.records.fold(
          0,
          (sum, r) => sum + r.countUpTo5,
        );
        final count5to20 = latest.records.fold(
          0,
          (sum, r) => sum + r.count5to20,
        );
        final count20to100 = latest.records.fold(
          0,
          (sum, r) => sum + r.count20to100,
        );
        final countOver100 = latest.records.fold(
          0,
          (sum, r) => sum + r.countOver100,
        );

        final brackets = [
          ('≤5 ha', countUpTo5, 0.3),
          ('5–20 ha', count5to20, 0.5),
          ('20–100 ha', count20to100, 0.7),
          ('>100 ha', countOver100, 1.0),
        ];

        final primary = Theme.of(context).colorScheme.primary;
        final avgFormatted = avgSize.toStringAsFixed(1).replaceAll('.', ',');

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Veličina gazdinstava',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              'Veličina — podaci na dan: ${DateFormat('dd.MM.yyyy').format(latest.date)}',
            ),
            const SizedBox(height: 8),
            DecoratedBox(
              decoration: cardDecoration,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Prosečna veličina: $avgFormatted ha',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Row(
                        children: brackets
                            .where((b) => b.$2 > 0)
                            .map(
                              (b) => Expanded(
                                flex: b.$2,
                                child: Container(
                                  height: 28,
                                  color: primary.withValues(alpha: b.$3),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 16,
                      runSpacing: 8,
                      children: brackets
                          .map(
                            (b) => Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: primary.withValues(alpha: b.$3),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    '${b.$1}: ${(b.$2 / totalFarms * 100).toStringAsFixed(1).replaceAll('.', ',')}%',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AgeSummary extends ConsumerWidget {
  const _AgeSummary();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncValue = ref.watch(ageRepositoryProvider);
    return asyncValue.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) => DataErrorMessage(
        message: 'Podaci o starosnoj strukturi nisu dostupni',
        onRetry: () => ref.invalidate(ageRepositoryProvider),
      ),
      data: (snapshots) {
        if (snapshots.isEmpty) return const SizedBox.shrink();
        final latest = snapshots.last;

        var totalCount = 0;
        var weightedSum = 0.0;
        for (final r in latest.records) {
          totalCount += r.farmCount;
          weightedSum += r.farmCount * r.ageBracket.midpoint;
        }
        final avgAge = totalCount > 0 ? weightedSum / totalCount : 0.0;

        final byBracket = <AgeBracket, int>{};
        for (final r in latest.records) {
          byBracket[r.ageBracket] =
              (byBracket[r.ageBracket] ?? 0) + r.farmCount;
        }

        final sortedBrackets = byBracket.entries.toList()
          ..sort((a, b) => a.key.index.compareTo(b.key.index));

        final maxCount = sortedBrackets.fold(
          0,
          (max, e) => e.value > max ? e.value : max,
        );

        final primary = Theme.of(context).colorScheme.primary;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Starosna struktura nosioca',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              'Starost — podaci na dan: ${DateFormat('dd.MM.yyyy').format(latest.date)}',
            ),
            const SizedBox(height: 8),
            DecoratedBox(
              decoration: cardDecoration,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Prosečna starost: ${avgAge.round()} godina',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 16),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final chartWidth = constraints.maxWidth;
                        final barCount = sortedBrackets.length;
                        final permanent = showPermanentTooltips(
                          chartWidth: chartWidth,
                          barCount: barCount,
                        );
                        final fontSize = tooltipFontSize(
                          chartWidth: chartWidth,
                          barCount: barCount,
                        );

                        return SizedBox(
                          height: isDesktop(context) ? 280 : 200,
                          child: BarChart(
                            BarChartData(
                              maxY: maxCount * 1.15,
                              barGroups: sortedBrackets
                                  .asMap()
                                  .entries
                                  .map(
                                    (entry) => BarChartGroupData(
                                      x: entry.key,
                                      barRods: [
                                        BarChartRodData(
                                          toY: entry.value.value.toDouble(),
                                          width: 16,
                                          color: primary,
                                        ),
                                      ],
                                      showingTooltipIndicators:
                                          permanent && entry.value.value > 0
                                          ? [0]
                                          : [],
                                    ),
                                  )
                                  .toList(),
                              barTouchData: BarTouchData(
                                enabled: !permanent,
                                touchTooltipData: BarTouchTooltipData(
                                  getTooltipColor: (_) =>
                                      const Color.fromARGB(255, 237, 191, 136),
                                  fitInsideVertically: true,
                                  fitInsideHorizontally: true,
                                  getTooltipItem:
                                      (group, groupIndex, rod, rodIndex) {
                                        final fmt = NumberFormat('#,###', 'sr');
                                        return BarTooltipItem(
                                          fmt.format(rod.toY.toInt()),
                                          TextStyle(
                                            color: Colors.black87,
                                            fontWeight: FontWeight.w600,
                                            fontSize: fontSize,
                                          ),
                                        );
                                      },
                                ),
                              ),
                              titlesData: FlTitlesData(
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget: (value, _) {
                                      final idx = value.toInt();
                                      if (idx < 0 ||
                                          idx >= sortedBrackets.length) {
                                        return const SizedBox.shrink();
                                      }
                                      return Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          sortedBrackets[idx].key.displayName,
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                leftTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                topTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                rightTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BarChartSection extends StatelessWidget {
  const _BarChartSection({required this.latest});

  final Snapshot latest;

  @override
  Widget build(BuildContext context) {
    final byOrgForm = <OrgForm, int>{};
    for (final r in latest.records) {
      byOrgForm[r.orgForm] = (byOrgForm[r.orgForm] ?? 0) + r.activeHoldings;
    }

    final maxValue = byOrgForm.values.fold(0, (a, b) => a > b ? a : b);
    final total = byOrgForm.values.fold(0, (a, b) => a + b);
    final fmt = NumberFormat('#,###', 'sr');
    final semanticLabel =
        'Grafikon aktivnih gazdinstava po obliku organizacije. '
        'Ukupno ${fmt.format(total)} gazdinstava.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aktivna gazdinstva po obliku organizacije',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final chartWidth = constraints.maxWidth;
            final barCount = OrgForm.values.length;
            final textScaler = MediaQuery.textScalerOf(context);
            if (chartWidth < 600 * textScaler.scale(12) / 12) {
              return Semantics(
                container: true,
                label: semanticLabel,
                child: Column(
                  children: [
                    for (final form in OrgForm.values)
                      _OrganizationBar(
                        form: form,
                        count: byOrgForm[form] ?? 0,
                        maxCount: maxValue,
                      ),
                  ],
                ),
              );
            }
            final labelStyle = Theme.of(context).textTheme.bodySmall!.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            );
            final labelWidth = chartWidth / barCount - 8;
            var labelHeight = 0.0;
            for (final form in OrgForm.values) {
              final painter = TextPainter(
                text: TextSpan(text: form.displayName, style: labelStyle),
                textDirection: Directionality.of(context),
                textScaler: textScaler,
              )..layout(maxWidth: labelWidth);
              if (painter.height > labelHeight) labelHeight = painter.height;
              painter.dispose();
            }
            final permanent = showPermanentTooltips(
              chartWidth: chartWidth,
              barCount: barCount,
            );
            final fontSize = tooltipFontSize(
              chartWidth: chartWidth,
              barCount: barCount,
            );

            final barGroups = OrgForm.values.asMap().entries.map((entry) {
              final value = byOrgForm[entry.value] ?? 0;
              return BarChartGroupData(
                x: entry.key,
                barRods: [
                  BarChartRodData(
                    toY: value.toDouble(),
                    width: 16,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ],
                showingTooltipIndicators: permanent && value > 0 ? [0] : [],
              );
            }).toList();

            return Semantics(
              container: true,
              label: semanticLabel,
              child: SizedBox(
                height: isDesktop(context) ? 360 : 240,
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    maxY: maxValue * 1.15,
                    barGroups: barGroups,
                    barTouchData: BarTouchData(
                      enabled: !permanent,
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (_) =>
                            const Color.fromARGB(255, 237, 191, 136),
                        fitInsideVertically: true,
                        fitInsideHorizontally: true,
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          final fmt = NumberFormat('#,###', 'sr');
                          return BarTooltipItem(
                            fmt.format(rod.toY.toInt()),
                            TextStyle(
                              color: Colors.black87,
                              fontWeight: FontWeight.w600,
                              fontSize: fontSize,
                            ),
                          );
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: labelHeight + 8,
                          getTitlesWidget: (value, _) {
                            final form = OrgForm.values[value.toInt()];
                            return Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: SizedBox(
                                width: labelWidth,
                                child: Text(
                                  form.displayName,
                                  textAlign: TextAlign.center,
                                  style: labelStyle,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      leftTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _OrganizationBar extends StatelessWidget {
  const _OrganizationBar({
    required this.form,
    required this.count,
    required this.maxCount,
  });

  final OrgForm form;
  final int count;
  final int maxCount;

  @override
  Widget build(BuildContext context) {
    final formattedCount = NumberFormat('#,###', 'sr').format(count);
    return Semantics(
      container: true,
      label: '${form.displayName}, $formattedCount gazdinstava',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text(form.displayName)),
                  const SizedBox(width: 12),
                  Text(
                    formattedCount,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: maxCount > 0 ? count / maxCount : 0,
                  minHeight: 8,
                  color: Theme.of(context).colorScheme.primary,
                  backgroundColor: Theme.of(
                    context,
                  ).colorScheme.surfaceContainerHighest,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MunicipalityRankings extends StatelessWidget {
  const _MunicipalityRankings({required this.snapshots, this.resolver});

  final List<Snapshot> snapshots;
  final NameResolver? resolver;

  @override
  Widget build(BuildContext context) {
    final latest = snapshots.last;
    final first = snapshots.first;
    final fmt = NumberFormat('#,###', 'sr');

    // Aggregate active holdings by municipality (normalised key)
    final latestByMunicipality = _aggregateActive(latest);
    final firstByMunicipality = _aggregateActive(first);

    // Top 5 by active count
    final topActive = latestByMunicipality.entries.toList()
      ..sort((a, b) => b.value.count.compareTo(a.value.count));
    final top5Active = topActive.take(5).toList();

    // Growth rates
    final growthRates = <_MunicipalityGrowth>[];
    for (final entry in latestByMunicipality.entries) {
      final firstEntry = firstByMunicipality[entry.key];
      if (firstEntry == null || firstEntry.count == 0) continue;
      final growth =
          (entry.value.count - firstEntry.count) / firstEntry.count * 100;
      growthRates.add(
        _MunicipalityGrowth(
          displayName: entry.value.displayName,
          growth: growth,
        ),
      );
    }

    growthRates.sort((a, b) => b.growth.compareTo(a.growth));
    final top5Growth = growthRates.where((g) => g.growth > 0).take(5).toList();
    final bottom5Decline = growthRates
        .where((g) => g.growth < 0)
        .toList()
        .reversed
        .take(5)
        .toList();

    final topActiveSection = _RankingSection(
      title: 'Top 5 opština po broju aktivnih',
      items: top5Active
          .map(
            (e) => _RankingItem(
              name: e.value.displayName,
              trailing: fmt.format(e.value.count),
              onTap: () => context.push('/opstine/${e.value.displayName}'),
            ),
          )
          .toList(),
    );

    final growthSection = _RankingSection(
      title: 'Top 5 opština po rastu',
      items: top5Growth
          .map(
            (g) => _RankingItem(
              name: g.displayName,
              trailing: '+${g.growth.toStringAsFixed(1).replaceAll('.', ',')}%',
              trailingColor: Colors.green.shade700,
            ),
          )
          .toList(),
    );

    final declineSection = _RankingSection(
      title: 'Opštine u opadanju',
      items: bottom5Decline
          .map(
            (g) => _RankingItem(
              name: g.displayName,
              trailing: '${g.growth.toStringAsFixed(1).replaceAll('.', ',')}%',
              trailingColor: Colors.red.shade700,
            ),
          )
          .toList(),
    );

    final hasMultiple = snapshots.length > 1;

    if (isDesktop(context) && hasMultiple) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: topActiveSection),
            const SizedBox(width: 16),
            Expanded(child: growthSection),
            const SizedBox(width: 16),
            Expanded(child: declineSection),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        topActiveSection,
        if (hasMultiple) ...[
          const SizedBox(height: 24),
          growthSection,
          const SizedBox(height: 24),
          declineSection,
        ],
      ],
    );
  }

  Map<String, _MunicipalityCount> _aggregateActive(Snapshot snapshot) {
    final map = <String, _MunicipalityCount>{};
    for (final r in snapshot.records) {
      final key =
          resolver?.canonicalKey(r.municipalityName) ??
          normaliseSerbianName(r.municipalityName);
      final existing = map[key];
      final display =
          resolver?.displayName(r.municipalityName) ?? r.municipalityName;
      map[key] = _MunicipalityCount(
        displayName: existing?.displayName ?? display,
        count: (existing?.count ?? 0) + r.activeHoldings,
      );
    }
    return map;
  }
}

class _MunicipalityCount {
  const _MunicipalityCount({required this.displayName, required this.count});
  final String displayName;
  final int count;
}

class _MunicipalityGrowth {
  const _MunicipalityGrowth({required this.displayName, required this.growth});
  final String displayName;
  final double growth;
}

class _RankingSection extends StatelessWidget {
  const _RankingSection({required this.title, required this.items});
  final String title;
  final List<_RankingItem> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        DecoratedBox(
          decoration: cardDecoration,
          child: Column(children: items),
        ),
      ],
    );
  }
}

class _RankingItem extends StatelessWidget {
  const _RankingItem({
    required this.name,
    required this.trailing,
    this.trailingColor,
    this.onTap,
  });
  final String name;
  final String trailing;
  final Color? trailingColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(name),
      trailing: Text(
        trailing,
        style: TextStyle(fontWeight: FontWeight.w600, color: trailingColor),
      ),
      onTap: onTap,
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.label, required this.value, this.delta});
  final String label;
  final String value;
  final String? delta;

  @override
  Widget build(BuildContext context) {
    final isPositive = delta != null && delta!.startsWith('+');
    return DecoratedBox(
      decoration: cardDecoration,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            if (delta != null) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isPositive ? Icons.arrow_upward : Icons.arrow_downward,
                    size: 14,
                    color: isPositive
                        ? Colors.green.shade700
                        : Colors.red.shade700,
                  ),
                  const SizedBox(width: 2),
                  Flexible(
                    child: Text(
                      delta!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isPositive
                            ? Colors.green.shade700
                            : Colors.red.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
