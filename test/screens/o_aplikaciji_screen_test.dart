// ABOUTME: Widget tests for the O aplikaciji (about) screen.
// ABOUTME: Verifies disclaimer text and data source credit are present.

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:rpg_claude/screens/o_aplikaciji/o_aplikaciji_screen.dart';
import 'package:rpg_claude/theme.dart';
import 'package:rpg_claude/providers/package_info_provider.dart';
import 'package:rpg_claude/widgets/guidance.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => rootBundle.evict('assets/government_sources.json'));
  for (final width in [390.0, 1200.0]) {
    testWidgets('centers app identity above information at width $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      PackageInfo.setMockInitialValues(
        appName: 'GeoAgro Srbija',
        packageName: 'com.serbiaOpenData.rpg_claude',
        version: '1.0.1',
        buildNumber: '4',
        buildSignature: '',
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: appTheme,
            home: const Scaffold(body: OAplikacijiScreen()),
          ),
        ),
      );
      await _settleAbout(tester);

      final logo = find.byType(Image);
      expect(logo, findsOneWidget);
      final image = tester.widget<Image>(logo);
      expect((image.image as AssetImage).assetName, 'assets/icon/app_icon.png');
      expect(tester.getSize(logo), const Size(80, 80));
      final header = find.ancestor(
        of: logo,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.decoration is BoxDecoration &&
              (widget.decoration! as BoxDecoration).gradient != null,
        ),
      );
      expect(header, findsOneWidget);
      final headerWidget = tester.widget<Container>(header);
      final decoration = headerWidget.decoration! as BoxDecoration;
      final gradient = decoration.gradient! as LinearGradient;
      expect(gradient.begin, Alignment.topLeft);
      expect(gradient.end, Alignment.bottomRight);
      expect(gradient.colors, [
        Color.alphaBlend(
          appTheme.colorScheme.primary.withValues(alpha: 0.12),
          appTheme.colorScheme.surface,
        ),
        appTheme.colorScheme.surface,
      ]);
      expect(decoration.borderRadius, BorderRadius.circular(12));
      expect(headerWidget.padding, const EdgeInsets.all(16));
      final scrollView = find.byType(SingleChildScrollView);
      expect(tester.getRect(header).left, tester.getRect(scrollView).left + 16);
      expect(
        tester.getRect(header).right,
        tester.getRect(scrollView).right - 16,
      );
      final identity = [
        logo,
        find.text('GeoAgro Srbija'),
        find.text('Serbia Open Data'),
        find.text('Poljoprivredna gazdinstva u Srbiji'),
        find.text('Verzija 1.0.1+4'),
      ];
      for (var i = 0; i < identity.length; i++) {
        expect(tester.getCenter(identity[i]).dx, closeTo(width / 2, 0.1));
        if (i > 0) {
          expect(
            tester.getTopLeft(identity[i]).dy,
            greaterThan(tester.getBottomRight(identity[i - 1]).dy),
          );
        }
      }
      expect(
        tester.widget<Text>(identity[1]).style?.fontWeight,
        FontWeight.bold,
      );
      expect(
        tester.getBottomRight(identity.last).dy,
        lessThan(tester.getTopLeft(find.byIcon(Icons.info_outline)).dy),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('shows disclaimer text', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: OAplikacijiScreen())),
    );
    expect(find.textContaining('nezavisan'), findsWidgets);
  });

  testWidgets('shows data source credit', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: OAplikacijiScreen())),
    );
    expect(find.textContaining('data.gov.rs'), findsWidgets);
  });

  testWidgets('info sections show leading icons', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: OAplikacijiScreen())),
    );
    expect(find.byIcon(Icons.info_outline), findsOneWidget);
    expect(find.byIcon(Icons.gavel), findsOneWidget);
    expect(find.byIcon(Icons.open_in_new), findsOneWidget);
  });

  testWidgets('shows tappable data source link', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: OAplikacijiScreen())),
    );
    // The link text should be present and tappable
    expect(find.textContaining('data.gov.rs'), findsWidgets);
    expect(find.byType(InkWell), findsWidgets);
  });

  for (final width in [390.0, 1200.0]) {
    testWidgets('ends with a full-width replay card at width $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({'onboardingSeen': true});
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: appTheme,
            home: const Scaffold(body: OAplikacijiScreen()),
          ),
        ),
      );
      await _settleAbout(tester);

      final replay = find.ancestor(
        of: find.text('Ponovi uvod'),
        matching: find.byType(InkWell),
      );
      expect(replay, findsOneWidget);
      expect(find.byType(OutlinedButton), findsNothing);
      expect(find.text('Kratak vodič kroz aplikaciju'), findsOneWidget);
      expect(
        find.descendant(of: replay, matching: find.byIcon(Icons.replay)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: replay, matching: find.byIcon(Icons.chevron_right)),
        findsOneWidget,
      );
      final privacy = find.ancestor(
        of: find.text('Politika privatnosti'),
        matching: find.byType(InkWell),
      );
      final replayRect = tester.getRect(replay);
      final privacyRect = tester.getRect(privacy);
      expect(replayRect.left, privacyRect.left);
      expect(replayRect.right, privacyRect.right);
      expect(replayRect.top - privacyRect.bottom, 12);
      final precedingCards = [
        find.text('Izvor podataka'),
        find.text('Sve aplikacije'),
        find.text('Oceni aplikaciju'),
        find.text('Pošalji povratnu informaciju'),
        find.text('Politika privatnosti'),
        find.text('Ponovi uvod'),
      ];
      for (var i = 1; i < precedingCards.length; i++) {
        expect(
          tester.getTopLeft(precedingCards[i]).dy,
          greaterThan(tester.getTopLeft(precedingCards[i - 1]).dy),
        );
      }
      final content =
          tester
                  .widget<SingleChildScrollView>(
                    find.byType(SingleChildScrollView),
                  )
                  .child!
              as Column;
      expect(content.children.last, isA<GuidanceActions>());
      for (final label in [
        'Vodič kroz aplikaciju',
        'Pregled',
        'Opštine',
        'Trendovi',
        'Mapa',
      ]) {
        expect(find.text(label), findsNothing);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('replay card edge opens the introduction and resets hints', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'onboardingSeen': true,
      'dismissedHints': ['map'],
    });
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(theme: appTheme, home: const OAplikacijiScreen()),
      ),
    );
    await _settleAbout(tester);
    await tester.scrollUntilVisible(find.text('Ponovi uvod'), 150);
    final replay = find.ancestor(
      of: find.text('Ponovi uvod'),
      matching: find.byType(InkWell),
    );
    expect(replay, findsOneWidget);
    await tester.tapAt(tester.getTopRight(replay) + const Offset(-4, 4));
    await _settleAbout(tester);
    expect(find.byType(Introduction), findsOneWidget);
    expect(find.text('Dobrodošli'), findsOneWidget);
    expect(find.bySemanticsLabel('Korak 1 od 5'), findsOneWidget);
    await tester.tap(find.text('Preskoči'));
    await _settleAbout(tester);
    expect(find.byType(Introduction), findsNothing);
    expect(find.byType(OAplikacijiScreen), findsOneWidget);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('onboardingSeen'), isTrue);
    expect(preferences.getStringList('dismissedHints'), isNull);
    expect(tester.takeException(), isNull);
  });

  group('desktop (>= 1024px)', () {
    testWidgets('renders info cards at desktop width', (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: Scaffold(body: OAplikacijiScreen())),
        ),
      );
      expect(find.textContaining('nezavisan'), findsWidgets);
      expect(find.byIcon(Icons.info_outline), findsOneWidget);
    });
  });

  testWidgets('publisher, version, and dataset scope are visible', (
    tester,
  ) async {
    PackageInfo.setMockInitialValues(
      appName: 'GeoAgro Srbija',
      packageName: 'com.serbiaOpenData.rpg_claude',
      version: '1.0.1',
      buildNumber: '4',
      buildSignature: '',
    );
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: OAplikacijiScreen())),
    );
    await _settleAbout(tester);
    expect(find.text('Serbia Open Data'), findsOneWidget);
    expect(find.text('Verzija 1.0.1+4'), findsOneWidget);
    expect(find.textContaining('starosnoj strukturi'), findsWidgets);
    expect(find.textContaining('veličini gazdinstava'), findsWidgets);
  });

  group('action tiles', () {
    setUp(() {
      PackageInfo.setMockInitialValues(
        appName: 'GeoAgro Srbija',
        packageName: 'com.serbiaOpenData.rpg_claude',
        version: '1.0.1',
        buildNumber: '4',
        buildSignature: '',
      );
    });

    testWidgets('renders both action tiles on non-web', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(theme: appTheme, home: const OAplikacijiScreen()),
        ),
      );
      await _settleAbout(tester);
      expect(find.text('Oceni aplikaciju'), findsOneWidget);
      expect(find.text('Pošalji povratnu informaciju'), findsOneWidget);
    });

    testWidgets('renders Privacy Policy tile with button semantics', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(theme: appTheme, home: const OAplikacijiScreen()),
        ),
      );
      await _settleAbout(tester);

      expect(find.text('Politika privatnosti'), findsOneWidget);
      expect(find.byIcon(Icons.privacy_tip_outlined), findsOneWidget);

      final data = tester
          .getSemantics(find.byIcon(Icons.privacy_tip_outlined))
          .getSemanticsData();
      expect(data.label, contains('Otvori politiku privatnosti u pregledaču'));
      // ignore: deprecated_member_use
      expect(data.hasFlag(SemanticsFlag.isButton), isTrue);
      handle.dispose();
    });

    testWidgets('rate tile exposes button semantics with accessibility label', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(theme: appTheme, home: const OAplikacijiScreen()),
        ),
      );
      await _settleAbout(tester);

      final data = tester
          .getSemantics(find.byIcon(Icons.star_rate))
          .getSemanticsData();
      expect(data.label, contains('Oceni aplikaciju u Google Play prodavnici'));
      // ignore: deprecated_member_use — flagsCollection is newer but SemanticsData.hasFlag still works across supported Flutter versions.
      expect(data.hasFlag(SemanticsFlag.isButton), isTrue);
      // ignore: deprecated_member_use
      expect(data.hasFlag(SemanticsFlag.isEnabled), isTrue);
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      handle.dispose();
    });
  });

  group('shouldShowRateTile', () {
    test('returns false on web', () {
      expect(shouldShowRateTile(isWeb: true), isFalse);
    });

    test('returns true off web', () {
      expect(shouldShowRateTile(isWeb: false), isTrue);
    });
  });

  group('buildFeedbackUri', () {
    test('produces mailto with version-stamped body and subject', () {
      final info = PackageInfo(
        appName: 'GeoAgro Srbija',
        packageName: 'com.serbiaOpenData.rpg_claude',
        version: '1.0.2',
        buildNumber: '5',
        buildSignature: '',
      );
      final uri = buildFeedbackUri(info);
      expect(uri.scheme, 'mailto');
      expect(uri.path, 'serbiaopendataapps@gmail.com');
      final params = uri.queryParameters;
      expect(params['subject'], 'GeoAgro Srbija — povratna informacija');
      expect(params['body'], 'Verzija aplikacije: v1.0.2+5\n\n');
    });

    test('encodes spaces as %20 (RFC 6068), not + (form-urlencoded)', () {
      // Strict mailto handlers render + literally; only %20 is decoded back
      // to a space. `Uri.queryParameters` decoding hides the difference,
      // so this test inspects the raw string.
      final info = PackageInfo(
        appName: 'GeoAgro Srbija',
        packageName: 'com.serbiaOpenData.rpg_claude',
        version: '1.0.2',
        buildNumber: '5',
        buildSignature: '',
      );
      final encoded = buildFeedbackUri(info).toString();

      expect(encoded, contains('GeoAgro%20Srbija'));
      expect(encoded, contains('Verzija%20aplikacije'));
      expect(encoded, isNot(contains('GeoAgro+Srbija')));
      expect(encoded, isNot(contains('Verzija+aplikacije')));
      // Literal '+' between version and build number must survive as %2B.
      expect(encoded, contains('v1.0.2%2B5'));
    });
  });

  group('launch failure fallbacks', () {
    setUp(() {
      PackageInfo.setMockInitialValues(
        appName: 'GeoAgro Srbija',
        packageName: 'com.serbiaOpenData.rpg_claude',
        version: '1.0.1',
        buildNumber: '4',
        buildSignature: '',
      );
    });

    Future<_RecordingUrlLauncher> installLauncher({
      bool result = true,
      Object? throwError,
    }) async {
      final original = UrlLauncherPlatform.instance;
      final launcher = _RecordingUrlLauncher(
        result: result,
        throwError: throwError,
      );
      UrlLauncherPlatform.instance = launcher;
      addTearDown(() => UrlLauncherPlatform.instance = original);
      return launcher;
    }

    Future<void> pumpAt(WidgetTester tester, {Size? size}) async {
      if (size != null) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
      }
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(theme: appTheme, home: const OAplikacijiScreen()),
        ),
      );
      await _settleAbout(tester);
    }

    testWidgets('rate tile shows link error snackbar when launch throws', (
      tester,
    ) async {
      await installLauncher(throwError: PlatformException(code: 'FAILED'));
      await pumpAt(tester, size: const Size(800, 2000));

      await tester.tap(find.text('Oceni aplikaciju'));
      await _settleAbout(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('Nije moguće otvoriti link.'), findsOneWidget);
    });

    testWidgets(
      'rate tile shows link error snackbar when launch returns false',
      (tester) async {
        await installLauncher(result: false);
        await pumpAt(tester, size: const Size(800, 2000));

        await tester.tap(find.text('Oceni aplikaciju'));
        await _settleAbout(tester);

        expect(tester.takeException(), isNull);
        expect(find.text('Nije moguće otvoriti link.'), findsOneWidget);
      },
    );

    testWidgets('portfolio tile opens the publisher website', (tester) async {
      final launcher = await installLauncher();
      await pumpAt(tester, size: const Size(800, 2000));
      await tester.tap(find.text('Sve aplikacije'));
      await _settleAbout(tester);
      expect(
        launcher.launched.single,
        'https://rus89.github.io/serbia-open-data-website/',
      );
    });

    testWidgets('feedback remains usable when package metadata fails', (
      tester,
    ) async {
      final launcher = await installLauncher(result: false);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            packageInfoProvider.overrideWith(
              (ref) async => throw PlatformException(code: 'UNAVAILABLE'),
            ),
          ],
          child: MaterialApp(theme: appTheme, home: const OAplikacijiScreen()),
        ),
      );
      await _settleAbout(tester);
      await tester.scrollUntilVisible(
        find.text('Pošalji povratnu informaciju'),
        150,
      );
      await tester.tap(find.text('Pošalji povratnu informaciju'));
      await _settleAbout(tester);
      expect(
        Uri.parse(launcher.launched.single).queryParameters['body'],
        isEmpty,
      );
      expect(find.textContaining('Pošaljite poruku na'), findsOneWidget);
      expect(find.text('Kopiraj'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('privacy tile launches Privacy Policy URL', (tester) async {
      final launcher = await installLauncher();
      await pumpAt(tester, size: const Size(800, 2000));

      await tester.tap(find.text('Politika privatnosti'));
      await _settleAbout(tester);

      expect(tester.takeException(), isNull);
      expect(launcher.launched, hasLength(1));
      expect(
        launcher.launched.single,
        equals('https://rus89.github.io/serbia-open-data-website/privacy.html'),
      );
    });

    testWidgets('privacy tile shows link error snackbar when launch throws', (
      tester,
    ) async {
      await installLauncher(throwError: PlatformException(code: 'FAILED'));
      await pumpAt(tester, size: const Size(800, 2000));

      await tester.tap(find.text('Politika privatnosti'));
      await _settleAbout(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('Nije moguće otvoriti link.'), findsOneWidget);
    });

    testWidgets(
      'privacy tile shows link error snackbar when launch returns false',
      (tester) async {
        await installLauncher(result: false);
        await pumpAt(tester, size: const Size(800, 2000));

        await tester.tap(find.text('Politika privatnosti'));
        await _settleAbout(tester);

        expect(tester.takeException(), isNull);
        expect(find.text('Nije moguće otvoriti link.'), findsOneWidget);
      },
    );

    testWidgets(
      'feedback tile shows copyable feedback error snackbar when launch throws',
      (tester) async {
        await installLauncher(throwError: PlatformException(code: 'FAILED'));
        await pumpAt(tester, size: const Size(800, 2000));

        await tester.tap(find.text('Pošalji povratnu informaciju'));
        await _settleAbout(tester);

        expect(tester.takeException(), isNull);
        // The SnackBar text must surface the fallback email so the user has
        // something they can act on.
        expect(find.textContaining('Pošaljite poruku na'), findsOneWidget);
        // And a Kopiraj action so they can actually copy the email.
        final action = tester.widget<SnackBarAction>(
          find.byType(SnackBarAction),
        );
        expect(action.label, 'Kopiraj');
      },
    );

    testWidgets(
      'feedback tile Kopiraj action writes the email to the clipboard',
      (tester) async {
        await installLauncher(throwError: PlatformException(code: 'FAILED'));

        final clipboardCalls = <MethodCall>[];
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(SystemChannels.platform, (
          call,
        ) async {
          if (call.method == 'Clipboard.setData') {
            clipboardCalls.add(call);
          }
          return null;
        });
        addTearDown(
          () =>
              messenger.setMockMethodCallHandler(SystemChannels.platform, null),
        );

        await pumpAt(tester, size: const Size(800, 2000));

        await tester.tap(find.text('Pošalji povratnu informaciju'));
        await _settleAbout(tester);

        await tester.tap(find.text('Kopiraj'));
        await _settleAbout(tester);

        expect(clipboardCalls, hasLength(1));
        final args = clipboardCalls.single.arguments as Map;
        expect(args['text'], 'serbiaopendataapps@gmail.com');
      },
    );

    testWidgets('data source link shows snackbar when launch throws', (
      tester,
    ) async {
      await installLauncher(throwError: PlatformException(code: 'FAILED'));
      await pumpAt(tester);

      await tester.ensureVisible(find.text('data.gov.rs'));
      await tester.tap(find.text('data.gov.rs'));
      await _settleAbout(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('Nije moguće otvoriti link.'), findsOneWidget);
    });
  });
}

// Records launchUrl calls so tests can verify the exact URL is passed.
class _RecordingUrlLauncher extends Fake
    with MockPlatformInterfaceMixin
    implements UrlLauncherPlatform {
  _RecordingUrlLauncher({this.result = true, this.throwError});

  final bool result;
  final Object? throwError;
  final List<String> launched = [];

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    launched.add(url);
    if (throwError != null) throw throwError!;
    return result;
  }

  @override
  Future<bool> canLaunch(String url) async => true;
}

Future<void> _settleAbout(WidgetTester tester) async {
  // Let bundled asset I/O finish, then check a bounded number of frames.
  for (var attempt = 0; attempt < 20; attempt++) {
    await tester.runAsync(() => Future<void>(() {}));
    await tester.pump();
    if (find
        .text('Ova aplikacija ne predstavlja nijedan državni organ.')
        .evaluate()
        .isNotEmpty) {
      await tester.pumpAndSettle();
      return;
    }
  }
  fail('The bundled government disclaimer did not render after 20 frames.');
}
