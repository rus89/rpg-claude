// ABOUTME: Verifies the reachable offline About disclosure against pinned requirements.
// ABOUTME: Guards the bundled government sentence and every official source action.

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:rpg_claude/app.dart';
import 'package:rpg_claude/data/fetch_error.dart';
import 'package:rpg_claude/data/models/snapshot.dart';
import 'package:rpg_claude/navigation/router.dart';
import 'package:rpg_claude/providers/data_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

void main() {
  testWidgets('offline app reaches the exact disclaimer and all official sources', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    rootBundle.evict('assets/government_sources.json');
    PackageInfo.setMockInitialValues(
      appName: 'GeoAgro Srbija',
      packageName: 'com.serbiaOpenData.rpg_claude',
      version: '1.0.4',
      buildNumber: '9',
      buildSignature: '',
    );
    final launcher = _RecordingLauncher();
    final original = UrlLauncherPlatform.instance;
    UrlLauncherPlatform.instance = launcher;
    addTearDown(() => UrlLauncherPlatform.instance = original);
    final container = ProviderContainer(
      overrides: [
        dataRepositoryProvider.overrideWith(() => _OfflineRepository()),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const App()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preskoči'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('O aplikaciji i pomoć'));
    // Let bundled asset I/O finish, then check a bounded number of frames.
    for (var attempt = 0; attempt < 20; attempt++) {
      await tester.runAsync(() => Future<void>(() {}));
      await tester.pump();
      if (find
          .text('Ova aplikacija ne predstavlja nijedan državni organ.')
          .evaluate()
          .isNotEmpty) {
        break;
      }
    }
    await tester.pumpAndSettle();
    expect(
      container.read(routerProvider).routeInformationProvider.value.uri.path,
      '/o-aplikaciji',
    );
    final disclaimer = find.text(
      'Ova aplikacija ne predstavlja nijedan državni organ.',
    );
    expect(
      disclaimer.hitTestable(),
      findsOneWidget,
      reason:
          'Show the exact disclaimer in the initial About viewport, directly under the publisher.',
    );
    const sources = {
      'data.gov.rs':
          'https://data.gov.rs/sr/datasets/rpg-broj-svikh-registrovanikh-poljoprivrednikh-gazdinstava-aktivna-gazdinstva/',
      'Veličina gazdinstava':
          'https://data.gov.rs/sr/datasets/velichina-pg-poljoprivrednikh-gazdinstava-u-republitsi-srbiji/',
      'Starosna struktura nosilaca':
          'https://data.gov.rs/sr/datasets/rpg-broj-nosiotsa-aktivnikh-gazdinstava-prema-starosnoj-strukturi/',
    };
    for (final label in sources.keys) {
      final link = find.text(label);
      await tester.ensureVisible(link);
      expect(link.hitTestable(), findsOneWidget);
      await tester.tap(link);
      await tester.pumpAndSettle();
    }
    expect(launcher.launched, sources.values.toList());
  });
}

class _OfflineRepository extends DataRepository {
  @override
  Future<List<Snapshot>> build() async =>
      throw const FetchException(FetchError.noInternet);
}

class _RecordingLauncher extends Fake
    with MockPlatformInterfaceMixin
    implements UrlLauncherPlatform {
  final launched = <String>[];
  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    launched.add(url);
    return true;
  }
}
