// ABOUTME: Exercises navigation from a failed startup into static help and back.
// ABOUTME: Verifies retry reloads data while data screens remain gated offline.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:rpg_claude/app.dart';
import 'package:rpg_claude/data/fetch_error.dart';
import 'package:rpg_claude/data/models/snapshot.dart';
import 'package:rpg_claude/navigation/router.dart';
import 'package:rpg_claude/providers/data_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('offline startup offers static help and a working retry', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'GeoAgro Srbija',
      packageName: 'com.serbiaOpenData.rpg_claude',
      version: '1.0.1',
      buildNumber: '4',
      buildSignature: '',
    );
    var attempts = 0;
    final container = ProviderContainer(
      overrides: [
        dataRepositoryProvider.overrideWith(
          () => _OfflineRepository(() => attempts++),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const App()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Dobrodošli'), findsOneWidget);
    await tester.tap(find.text('Preskoči'));
    await tester.pumpAndSettle();
    expect(find.text(FetchError.noInternet.message), findsOneWidget);
    await tester.tap(find.text('O aplikaciji i pomoć'));
    await tester.pumpAndSettle();
    expect(
      container.read(routerProvider).routeInformationProvider.value.uri.path,
      '/o-aplikaciji',
    );
    expect(find.text('Serbia Open Data'), findsOneWidget);
    expect(
      find.text('Ova aplikacija ne predstavlja nijedan državni organ.'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(find.text('Politika privatnosti'), 150);
    expect(find.text('Politika privatnosti'), findsOneWidget);
    expect(find.text('Vodič kroz aplikaciju'), findsNothing);
    expect(find.text('Kratak vodič kroz aplikaciju'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Ponovi uvod'), 150);
    await tester.tap(find.text('Ponovi uvod'));
    await tester.pumpAndSettle();
    expect(find.text('Dobrodošli'), findsOneWidget);
    await tester.tap(find.text('Preskoči'));
    await tester.pumpAndSettle();
    expect(
      container.read(routerProvider).routeInformationProvider.value.uri.path,
      '/ucitavanje',
    );
    container.read(routerProvider).go('/pregled');
    await tester.pumpAndSettle();
    expect(find.text(FetchError.noInternet.message), findsOneWidget);
    final attemptsBeforeRetry = attempts;
    await tester.tap(find.text('Pokušaj ponovo'));
    await tester.pumpAndSettle();
    expect(attempts, greaterThan(attemptsBeforeRetry));
    expect(find.text(FetchError.noInternet.message), findsOneWidget);
  });
}

class _OfflineRepository extends DataRepository {
  _OfflineRepository(this.onLoad);
  final void Function() onLoad;
  @override
  Future<List<Snapshot>> build() async {
    onLoad();
    throw const FetchException(FetchError.noInternet);
  }
}
