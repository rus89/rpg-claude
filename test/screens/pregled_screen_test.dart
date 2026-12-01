// ABOUTME: Widget tests for the Pregled (overview) screen.
// ABOUTME: Verifies summary cards, delta indicators, activity rate, bar chart, municipality rankings, farm size, and age sections.

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rpg_claude/data/models/age_bracket.dart';
import 'package:rpg_claude/data/models/age_record.dart';
import 'package:rpg_claude/data/models/age_snapshot.dart';
import 'package:rpg_claude/data/models/farm_size_record.dart';
import 'package:rpg_claude/data/models/farm_size_snapshot.dart';
import 'package:rpg_claude/data/models/org_form.dart';
import 'package:rpg_claude/data/models/record.dart';
import 'package:rpg_claude/data/models/snapshot.dart';
import 'package:rpg_claude/data/name_resolver.dart';
import 'package:rpg_claude/providers/age_provider.dart';
import 'package:rpg_claude/providers/data_provider.dart';
import 'package:rpg_claude/providers/farm_size_provider.dart';
import 'package:rpg_claude/screens/pregled/pregled_screen.dart';
import 'package:rpg_claude/theme.dart';

Record _rec(
  String name, {
  OrgForm orgForm = OrgForm.familyFarm,
  required int registered,
  required int active,
}) => Record(
  regionCode: '1',
  regionName: 'R1',
  municipalityCode: '10',
  municipalityName: name,
  orgForm: orgForm,
  totalRegistered: registered,
  activeHoldings: active,
);

final _snapshot1 = Snapshot(
  date: DateTime(2025, 6, 30),
  records: [
    _rec('Barajevo', registered: 1000, active: 900),
    _rec('Nis', registered: 800, active: 700),
    _rec('Sabac', registered: 700, active: 600),
    _rec('Kragujevac', registered: 600, active: 500),
    _rec('Valjevo', registered: 500, active: 400),
    _rec('Cacak', registered: 400, active: 300),
  ],
);

final _snapshot2 = Snapshot(
  date: DateTime(2025, 12, 31),
  records: [
    _rec('Barajevo', registered: 1100, active: 1000),
    _rec('Nis', registered: 900, active: 800),
    _rec('Sabac', registered: 650, active: 550),
    _rec('Kragujevac', registered: 750, active: 600),
    _rec('Valjevo', registered: 450, active: 350),
    _rec('Cacak', registered: 380, active: 280),
  ],
);

final _fixtureSnapshots = [_snapshot1, _snapshot2];

final _farmSizeSnapshot = FarmSizeSnapshot(
  date: DateTime(2024, 12, 31),
  records: [
    const FarmSizeRecord(
      regionCode: '1',
      regionName: 'R1',
      municipalityCode: '10',
      municipalityName: 'Barajevo',
      countUpTo5: 800,
      areaUpTo5: 1200.0,
      count5to20: 150,
      area5to20: 1500.0,
      count20to100: 30,
      area20to100: 1200.0,
      countOver100: 5,
      areaOver100: 800.0,
    ),
  ],
);

final _ageSnapshot = AgeSnapshot(
  date: DateTime(2025, 7, 7),
  records: [
    const AgeRecord(
      regionCode: '1',
      municipalityCode: '10',
      municipalityName: 'Barajevo',
      ageBracket: AgeBracket.age20to29,
      farmCount: 50,
    ),
    const AgeRecord(
      regionCode: '1',
      municipalityCode: '10',
      municipalityName: 'Barajevo',
      ageBracket: AgeBracket.age30to39,
      farmCount: 100,
    ),
    const AgeRecord(
      regionCode: '1',
      municipalityCode: '10',
      municipalityName: 'Barajevo',
      ageBracket: AgeBracket.age40to49,
      farmCount: 200,
    ),
    const AgeRecord(
      regionCode: '1',
      municipalityCode: '10',
      municipalityName: 'Barajevo',
      ageBracket: AgeBracket.age50to59,
      farmCount: 300,
    ),
    const AgeRecord(
      regionCode: '1',
      municipalityCode: '10',
      municipalityName: 'Barajevo',
      ageBracket: AgeBracket.age60to69,
      farmCount: 250,
    ),
    const AgeRecord(
      regionCode: '1',
      municipalityCode: '10',
      municipalityName: 'Barajevo',
      ageBracket: AgeBracket.age70to79,
      farmCount: 80,
    ),
  ],
);

final _resolver = NameResolver([
  'Barajevo',
  'Nis',
  'Sabac',
  'Kragujevac',
  'Valjevo',
  'Cacak',
]);

Widget _buildApp({
  List<Snapshot>? snapshots,
  TextScaler textScaler = TextScaler.noScaling,
  bool includeSecondaryData = true,
}) => ProviderScope(
  overrides: [
    dataRepositoryProvider.overrideWith(
      () => _FixtureRepository(snapshots: snapshots),
    ),
    nameResolverProvider.overrideWith((ref) async => _resolver),
    farmSizeRepositoryProvider.overrideWith(
      () => _FixtureFarmSizeRepository(empty: !includeSecondaryData),
    ),
    ageRepositoryProvider.overrideWith(
      () => _FixtureAgeRepository(empty: !includeSecondaryData),
    ),
  ],
  child: MaterialApp(
    theme: appTheme,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: textScaler),
      child: child!,
    ),
    home: const Scaffold(body: PregledScreen()),
  ),
);

void main() {
  testWidgets('phone summary cards reflow when the user enlarges text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(411, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final scale in [1.0, 1.5]) {
      await tester.pumpWidget(_buildApp(textScaler: TextScaler.linear(scale)));
      await tester.pumpAndSettle();
      final first = tester.getRect(find.text('Ukupno registrovanih'));
      final second = tester.getRect(find.text('Aktivnih gazdinstava'));
      if (scale == 1) {
        expect(second.top, first.top);
      } else {
        expect(second.top, greaterThan(first.bottom));
        expect(second.left, first.left);
      }
      expect(tester.takeException(), isNull);
    }
  });

  for (final (width, scale) in [(320.0, 1.0), (411.0, 1.0), (411.0, 2.0)]) {
    testWidgets(
      'phone categories show full labels and values at $width dp and $scale scale',
      (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final semantics = tester.ensureSemantics();
        try {
          final snapshot = Snapshot(
            date: DateTime(2026, 6, 8),
            records: [
              for (final (index, form) in OrgForm.values.indexed)
                _rec(
                  'Barajevo',
                  orgForm: form,
                  registered: 1250 + index,
                  active: 1250 + index,
                ),
            ],
          );
          await tester.pumpWidget(
            _buildApp(
              snapshots: [snapshot],
              textScaler: TextScaler.linear(scale),
              includeSecondaryData: false,
            ),
          );
          await tester.pumpAndSettle();

          for (final (index, form) in OrgForm.values.indexed) {
            final label = find.text(form.displayName);
            expect(label, findsOneWidget);
            await tester.ensureVisible(label);
            await tester.pumpAndSettle();
            final row = find
                .ancestor(of: label, matching: find.byType(Row))
                .first;
            final value = find.descendant(
              of: row,
              matching: find.text('1.${250 + index}'),
            );
            expect(value, findsOneWidget);
            final labelRect = tester.getRect(label);
            final valueRect = tester.getRect(value);
            expect(labelRect.left, greaterThanOrEqualTo(16));
            expect(labelRect.right, lessThanOrEqualTo(valueRect.left - 12));
            expect(valueRect.right, lessThanOrEqualTo(width - 16));
            expect(
              find.bySemanticsLabel(
                '${form.displayName}, 1.${250 + index} gazdinstava',
              ),
              findsOneWidget,
            );
          }
          expect(tester.takeException(), isNull);
        } finally {
          semantics.dispose();
        }
      },
    );
  }

  for (final width in [800.0, 1200.0]) {
    testWidgets('wide category chart wraps full labels at $width dp', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_buildApp());
      await tester.pumpAndSettle();

      Rect? previous;
      for (final form in OrgForm.values) {
        final label = find.text(form.displayName);
        expect(label, findsOneWidget);
        final rect = tester.getRect(label);
        if (previous != null) {
          expect(rect.left, greaterThan(previous.right));
        }
        previous = rect;
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('shows loaded coverage and Serbian dates and numbers', (
    tester,
  ) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();
    expect(find.text('Podaci na dan: 31.12.2025'), findsOneWidget);
    expect(find.text('Period: 30.06.2025 – 31.12.2025'), findsOneWidget);
    expect(find.text('Učitani snimci: 2 • Opštine: 6'), findsOneWidget);
    expect(find.text('4.230'), findsOneWidget);
    expect(find.text('84,6%'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('Veličina gazdinstava'),
      200,
    );
    expect(find.text('Veličina — podaci na dan: 31.12.2024'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('Starosna struktura nosioca'),
      200,
    );
    expect(find.text('Starost — podaci na dan: 07.07.2025'), findsOneWidget);
  });

  testWidgets('shows total registered and active holdings', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();
    // Snapshot2 totals: registered=4230, active=3580
    expect(find.text('4.230'), findsOneWidget);
    expect(find.text('3.580'), findsOneWidget);
  });

  testWidgets('shows delta indicators on summary cards', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();
    // Registered delta: (4230-4000)/4000 = +5.8%
    // Active delta: (3580-3400)/3400 = +5.3%
    expect(find.text('+5,8%'), findsOneWidget);
    expect(find.text('+5,3%'), findsOneWidget);
  });

  testWidgets('shows activity rate card', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();
    // Activity rate: 3580/4230 = 84.6%
    expect(find.text('84,6%'), findsOneWidget);
    expect(find.text('Stopa aktivnosti'), findsOneWidget);
  });

  testWidgets('hides delta when only one snapshot', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dataRepositoryProvider.overrideWith(
            () => _SingleSnapshotRepository(),
          ),
          nameResolverProvider.overrideWith((ref) async => _resolver),
          farmSizeRepositoryProvider.overrideWith(
            () => _FixtureFarmSizeRepository(),
          ),
          ageRepositoryProvider.overrideWith(() => _FixtureAgeRepository()),
        ],
        child: const MaterialApp(home: PregledScreen()),
      ),
    );
    await tester.pumpAndSettle();
    // Should not show any +/- delta percentages
    expect(find.textContaining('+'), findsNothing);
    expect(find.text('Stopa aktivnosti'), findsOneWidget);
  });

  testWidgets('renders a bar chart', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();
    expect(find.byType(BarChart), findsWidgets);
  });

  testWidgets('shows top 5 municipalities by active count', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();
    // Top 5 by active: Barajevo(1000), Nis(800), Kragujevac(600),
    //                   Sabac(550), Valjevo(350)
    expect(find.text('Barajevo'), findsWidgets);
    expect(find.text('Nis'), findsWidgets);
    expect(find.text('Kragujevac'), findsWidgets);
  });

  testWidgets('shows top 5 by growth rate', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();
    // Growth: Kragujevac +20.0%, Nis +14.3%, Barajevo +11.1%
    expect(find.text('+20,0%'), findsOneWidget);
    expect(find.text('+14,3%'), findsOneWidget);
    expect(find.text('+11,1%'), findsOneWidget);
  });

  testWidgets('shows bottom 5 declining municipalities', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();
    // Declining: Valjevo -12.5%, Sabac -8.3%, Cacak -6.7%
    expect(find.text('-12,5%'), findsOneWidget);
    expect(find.text('-8,3%'), findsOneWidget);
    expect(find.text('-6,7%'), findsOneWidget);
  });

  group('desktop (>= 1024px)', () {
    testWidgets('renders rankings in a 3-column row', (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Barajevo'), findsWidgets);
      expect(find.text('+20,0%'), findsOneWidget);
      expect(find.text('-12,5%'), findsOneWidget);
    });
  });

  group('farm size section', () {
    testWidgets('populated legend wraps at 200% phone text', (tester) async {
      tester.view.physicalSize = const Size(411, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        _buildApp(textScaler: const TextScaler.linear(2)),
      );
      await tester.pumpAndSettle();

      for (final label in [
        '≤5 ha: 81,2%',
        '5–20 ha: 15,2%',
        '20–100 ha: 3,0%',
        '>100 ha: 0,5%',
      ]) {
        final text = find.text(label);
        expect(text, findsOneWidget);
        await tester.ensureVisible(text);
        await tester.pumpAndSettle();
        final rect = tester.getRect(text);
        expect(rect.left, greaterThanOrEqualTo(32));
        expect(rect.right, lessThanOrEqualTo(411 - 32));
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows farm size average headline', (tester) async {
      await tester.pumpWidget(_buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Veličina gazdinstava'), findsOneWidget);
      // totalFarms=985, totalArea=4700, avg=4.77... -> "4,8 ha"
      expect(find.textContaining('4,8 ha'), findsOneWidget);
    });

    testWidgets('shows farm size bracket distribution', (tester) async {
      await tester.pumpWidget(_buildApp());
      await tester.pumpAndSettle();

      // Legend items: label + percentage
      // 800/985=81.2%, 150/985=15.2%, 30/985=3.0%, 5/985=0.5%
      expect(find.textContaining('≤5 ha'), findsOneWidget);
      expect(find.textContaining('5–20 ha'), findsOneWidget);
      expect(find.textContaining('20–100 ha'), findsOneWidget);
      expect(find.textContaining('>100 ha'), findsOneWidget);
    });

    testWidgets('hides farm size section on error', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dataRepositoryProvider.overrideWith(() => _FixtureRepository()),
            nameResolverProvider.overrideWith((ref) async => _resolver),
            farmSizeRepositoryProvider.overrideWith(
              () => _ErrorFarmSizeRepository(),
            ),
            ageRepositoryProvider.overrideWith(() => _FixtureAgeRepository()),
          ],
          child: const MaterialApp(home: Scaffold(body: PregledScreen())),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Podaci o veličini gazdinstava nisu dostupni'),
        findsOneWidget,
      );
    });

    testWidgets('shows retry button when farm size fails', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dataRepositoryProvider.overrideWith(() => _FixtureRepository()),
            nameResolverProvider.overrideWith((ref) async => _resolver),
            farmSizeRepositoryProvider.overrideWith(
              () => _ErrorFarmSizeRepository(),
            ),
            ageRepositoryProvider.overrideWith(() => _FixtureAgeRepository()),
          ],
          child: const MaterialApp(home: Scaffold(body: PregledScreen())),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pokušaj ponovo'), findsOneWidget);
    });
  });

  group('age section', () {
    testWidgets('shows age average headline', (tester) async {
      await tester.pumpWidget(_buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Starosna struktura nosioca'), findsOneWidget);
      // weighted: 50*24.5+100*34.5+200*44.5+300*54.5+250*64.5+80*74.5=52010
      // total=980, avg=53.07... -> "53 godina"
      expect(find.textContaining('53 godina'), findsOneWidget);
    });

    testWidgets('shows age bracket distribution', (tester) async {
      await tester.pumpWidget(_buildApp());
      await tester.pumpAndSettle();

      // Age brackets rendered as bar chart with labels
      expect(find.byType(BarChart), findsWidgets);
    });

    testWidgets('hides age section on error', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dataRepositoryProvider.overrideWith(() => _FixtureRepository()),
            nameResolverProvider.overrideWith((ref) async => _resolver),
            farmSizeRepositoryProvider.overrideWith(
              () => _FixtureFarmSizeRepository(),
            ),
            ageRepositoryProvider.overrideWith(() => _ErrorAgeRepository()),
          ],
          child: const MaterialApp(home: Scaffold(body: PregledScreen())),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Podaci o starosnoj strukturi nisu dostupni'),
        findsOneWidget,
      );
    });
  });

  testWidgets('has RefreshIndicator for pull-to-refresh', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();
    expect(find.byType(RefreshIndicator), findsOneWidget);
  });

  group('accessibility', () {
    testWidgets('org form bar chart announces a summary with totals', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(_buildApp());
        await tester.pumpAndSettle();

        // Snapshot2 active total across all org forms
        // = 1000+800+550+600+350+280 = 3580, which seeds the chart summary.
        expect(
          find.bySemanticsLabel(
            RegExp(r'Grafikon aktivnih gazdinstava.*3\.580'),
          ),
          findsOneWidget,
        );
      } finally {
        handle.dispose();
      }
    });
  });
}

class _FixtureRepository extends DataRepository {
  _FixtureRepository({this.snapshots});

  final List<Snapshot>? snapshots;

  @override
  Future<List<Snapshot>> build() async => snapshots ?? _fixtureSnapshots;
}

class _SingleSnapshotRepository extends DataRepository {
  @override
  Future<List<Snapshot>> build() async => [_snapshot2];
}

class _FixtureFarmSizeRepository extends FarmSizeRepository {
  _FixtureFarmSizeRepository({this.empty = false});

  final bool empty;

  @override
  Future<List<FarmSizeSnapshot>> build() async =>
      empty ? [] : [_farmSizeSnapshot];
}

class _FixtureAgeRepository extends AgeRepository {
  _FixtureAgeRepository({this.empty = false});

  final bool empty;

  @override
  Future<List<AgeSnapshot>> build() async => empty ? [] : [_ageSnapshot];
}

class _ErrorFarmSizeRepository extends FarmSizeRepository {
  @override
  Future<List<FarmSizeSnapshot>> build() async =>
      throw Exception('farm size error');
}

class _ErrorAgeRepository extends AgeRepository {
  @override
  Future<List<AgeSnapshot>> build() async => throw Exception('age error');
}
