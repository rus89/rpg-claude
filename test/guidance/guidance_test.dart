// ABOUTME: Verifies the farm-data introduction and persistent contextual guidance.
// ABOUTME: Checks intro layout, completion, skip, replay, dismissal, and resetting hints.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rpg_claude/data/preferences.dart';
import 'package:rpg_claude/providers/preferences_provider.dart';
import 'package:rpg_claude/widgets/guidance.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Preferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = Preferences(await SharedPreferences.getInstance());
  });

  Future<void> launch(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [preferencesProvider.overrideWith((ref) async => prefs)],
        child: MaterialApp(home: child),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('introduction uses centered cards and a bottom dot footer', (
    tester,
  ) async {
    await launch(tester, const GuidanceGate(child: Text('App content')));
    expect(find.byType(AppBar), findsNothing);
    expect(find.text('Dobrodošli'), findsOneWidget);
    expect(
      find.text('Istraži poljoprivredna gazdinstva u Srbiji'),
      findsOneWidget,
    );
    expect(find.text('Nazad'), findsNothing);
    expect(find.text('1 od 5'), findsNothing);
    expect(find.bySemanticsLabel('Korak 1 od 5'), findsOneWidget);
    final title = tester.widget<Text>(find.text('Dobrodošli'));
    expect(title.style?.fontWeight, FontWeight.bold);
    expect(title.style?.fontSize, 28);
    expect(tester.widget<Icon>(find.byIcon(Icons.agriculture)).size, 80);
    final skip = tester.getRect(find.widgetWithText(TextButton, 'Preskoči'));
    final next = tester.getRect(find.widgetWithText(FilledButton, 'Dalje'));
    final dots = tester.getRect(find.bySemanticsLabel('Korak 1 od 5'));
    expect(skip.left, 24);
    expect(next.right, 776);
    expect(skip.center.dy, next.center.dy);
    expect(dots.center.dx, closeTo(400, 1));
    expect(skip.right, lessThan(dots.left));
    expect(dots.right, lessThan(next.left));
    final indicators = tester.widgetList<AnimatedContainer>(
      find.descendant(
        of: find.bySemanticsLabel('Korak 1 od 5'),
        matching: find.byType(AnimatedContainer),
      ),
    );
    expect(indicators.length, 5);
    expect(indicators.first.constraints?.maxWidth, 16);
    expect(
      indicators.skip(1).map((dot) => dot.constraints?.maxWidth),
      everyElement(8),
    );
  });

  testWidgets('skip persists and a later launch opens the app', (tester) async {
    await launch(tester, const GuidanceGate(child: Text('App content')));
    expect(find.text('Dobrodošli'), findsOneWidget);
    await tester.tap(find.text('Preskoči'));
    await tester.pumpAndSettle();
    expect(prefs.onboardingSeen, isTrue);
    expect(find.text('App content'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await launch(tester, const GuidanceGate(child: Text('App content')));
    expect(find.text('App content'), findsOneWidget);
    expect(find.text('Dobrodošli'), findsNothing);
  });

  testWidgets('finish after all pages persists completion', (tester) async {
    await launch(tester, const GuidanceGate(child: Text('App content')));
    for (final title in ['Pregled', 'Opštine', 'Trendovi', 'Mapa']) {
      await tester.tap(find.text('Dalje'));
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
    }
    expect(find.bySemanticsLabel('Korak 5 od 5'), findsOneWidget);
    await tester.tap(find.text('Počni'));
    await tester.pumpAndSettle();
    expect(prefs.onboardingSeen, isTrue);
    expect(find.text('App content'), findsOneWidget);
  });

  testWidgets('a failed completion can be retried', (tester) async {
    var attempts = 0;
    await launch(
      tester,
      Introduction(
        onComplete: () async {
          attempts++;
          if (attempts == 1) throw StateError('Preferences unavailable');
        },
      ),
    );
    await tester.tap(find.text('Preskoči'));
    await tester.pumpAndSettle();
    expect(
      find.text('Nije moguće sačuvati uvod. Pokušaj ponovo.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Preskoči'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(
      find.text('Nije moguće sačuvati uvod. Pokušaj ponovo.'),
      findsNothing,
    );
  });

  testWidgets(
    'swiping both directions works on a small display with large text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [preferencesProvider.overrideWith((ref) async => prefs)],
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: const GuidanceGate(child: Text('App content')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Korak 2 od 5'), findsOneWidget);
      await tester.drag(find.byType(PageView), const Offset(300, 0));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Korak 1 od 5'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final screen in GuidanceScreen.values) {
    testWidgets('${screen.id} hint keeps a short screen usable at large text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 286);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [preferencesProvider.overrideWith((ref) async => prefs)],
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: Scaffold(
              appBar: AppBar(actions: [GuidanceHelpButton(screen: screen)]),
              body: ScreenGuidance(
                screen: screen,
                child: const SizedBox.expand(key: ValueKey('screen-content')),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byKey(const ValueKey('screen-content'))).height,
        greaterThanOrEqualTo(115),
      );
      await tester.tap(find.byTooltip('Pomoć za ekran'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Zatvori'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Sakrij savet'));
      await tester.pumpAndSettle();
      expect(prefs.isHintDismissed(screen.id), isTrue);
      expect(
        tester.getSize(find.byKey(const ValueKey('screen-content'))).height,
        230,
      );
      await tester.tap(find.byTooltip('Pomoć za ekran'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('dismissing a tip keeps entered screen values', (tester) async {
    await launch(
      tester,
      const Scaffold(
        body: ScreenGuidance(
          screen: GuidanceScreen.municipalities,
          child: Center(child: TextField()),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Novi Sad');
    await tester.tap(find.byTooltip('Sakrij savet'));
    await tester.pumpAndSettle();
    expect(find.text('Novi Sad'), findsOneWidget);
  });

  testWidgets('hint dismissal survives remount and reset restores hints', (
    tester,
  ) async {
    await launch(
      tester,
      const Scaffold(
        body: ScreenGuidance(screen: GuidanceScreen.map, child: Text('Map')),
      ),
    );
    expect(find.textContaining('Dodirni opštinu'), findsOneWidget);
    await tester.tap(find.byTooltip('Sakrij savet'));
    await tester.pumpAndSettle();
    expect(prefs.isHintDismissed('map'), isTrue);
    await tester.pumpWidget(const SizedBox());
    await launch(
      tester,
      Scaffold(
        appBar: AppBar(
          actions: const [GuidanceHelpButton(screen: GuidanceScreen.map)],
        ),
        body: const Column(
          children: [
            GuidanceActions(),
            Expanded(
              child: ScreenGuidance(
                screen: GuidanceScreen.map,
                child: Text('Map'),
              ),
            ),
          ],
        ),
      ),
    );
    expect(find.textContaining('Dodirni opštinu'), findsNothing);
    await tester.tap(find.byTooltip('Pomoć za ekran'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Dodirni opštinu'), findsOneWidget);
    await tester.tap(find.text('Zatvori'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ponovi uvod'));
    await tester.pumpAndSettle();
    expect(find.text('Dobrodošli'), findsOneWidget);
    await tester.tap(find.text('Preskoči'));
    await tester.pumpAndSettle();
    expect(find.text('Map'), findsOneWidget);
    expect(find.textContaining('Dodirni opštinu'), findsOneWidget);
  });
}
