// ABOUTME: Introduces GeoAgro's datasets and provides contextual screen guidance.
// ABOUTME: Remembers completed introductions and dismissed tips across launches.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/preferences_provider.dart';
import 'action_card.dart';

final _guidanceRevision = NotifierProvider<_GuidanceRevision, int>(
  _GuidanceRevision.new,
);

class _GuidanceRevision extends Notifier<int> {
  @override
  int build() => 0;

  void refresh() => state++;
}

class GuidanceGate extends ConsumerWidget {
  const GuidanceGate({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(_guidanceRevision);
    final prefs = ref.watch(preferencesProvider).asData?.value;
    if (prefs != null && !prefs.onboardingSeen) {
      return Introduction(
        onComplete: () async {
          await prefs.setOnboardingSeen(true);
          if (!context.mounted) return;
          ref.read(_guidanceRevision.notifier).refresh();
        },
      );
    }
    return child;
  }
}

class Introduction extends StatefulWidget {
  const Introduction({super.key, required this.onComplete});
  final Future<void> Function() onComplete;

  @override
  State<Introduction> createState() => _IntroductionState();
}

class _IntroductionState extends State<Introduction> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _saving = false;
  String? _error;
  static const _pages = [
    (
      Icons.agriculture,
      'Upoznaj GeoAgro Srbiju',
      'Istraži registrovana poljoprivredna gazdinstva u Srbiji. Pregled donosi broj gazdinstava, veličinu poseda i starosnu strukturu nosilaca.',
    ),
    (
      Icons.location_city,
      'Pronađi svoju opštinu',
      'U Opštinama pretraži naziv i otvori detalje. Pogledaj najnoviju raspodelu aktivnih gazdinstava po obliku organizacije i njihov broj kroz vreme.',
    ),
    (
      Icons.show_chart,
      'Prati promene kroz vreme',
      'U Trendovima izaberi skup podataka, opštinu i kategorije. Grafikoni prikazuju dostupne snimke registra, a ne promene svakog dana.',
    ),
    (
      Icons.map_outlined,
      'Istraži kartu Srbije',
      'Na Mapi uporedi broj aktivnih gazdinstava, prosečnu veličinu poseda, prosečnu starost ili udeo nosilaca mlađih od 40 godina. Dodirni opštinu za detalje.',
    ),
    (
      Icons.info_outline,
      'Podaci imaju datum',
      'Proveri datum uz svaki skup podataka: snimci mogu biti iz različitih perioda. Nula može značiti da podatak nedostaje. GeoAgro koristi javne podatke data.gov.rs i nije državna usluga. U O aplikaciji možeš ponoviti uvod i vratiti savete.',
    ),
  ];

  Future<void> _finish() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onComplete();
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Nije moguće sačuvati uvod. Pokušaj ponovo.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kratki vodič')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                Expanded(
                  child: PageView(
                    controller: _controller,
                    onPageChanged: (page) => setState(() => _page = page),
                    children: [
                      for (final page in _pages)
                        Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              children: [
                                Icon(
                                  page.$1,
                                  size: 80,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                const SizedBox(height: 24),
                                Text(
                                  page.$2,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.headlineSmall,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  page.$3,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyLarge,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Semantics(
                        liveRegion: true,
                        child: Text('${_page + 1} od ${_pages.length}'),
                      ),
                      if (_error != null)
                        Text(
                          _error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      const SizedBox(height: 16),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 16,
                        children: [
                          TextButton(
                            onPressed: _saving ? null : _finish,
                            child: const Text('Preskoči'),
                          ),
                          if (_page > 0)
                            TextButton(
                              onPressed: _saving
                                  ? null
                                  : () => _controller.previousPage(
                                      duration: const Duration(
                                        milliseconds: 250,
                                      ),
                                      curve: Curves.easeInOut,
                                    ),
                              child: const Text('Nazad'),
                            ),
                          FilledButton(
                            onPressed: _saving
                                ? null
                                : _page == _pages.length - 1
                                ? _finish
                                : () => _controller.nextPage(
                                    duration: const Duration(milliseconds: 250),
                                    curve: Curves.easeInOut,
                                  ),
                            child: Text(
                              _page == _pages.length - 1
                                  ? 'Počni istraživanje'
                                  : 'Dalje',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum GuidanceScreen {
  overview('overview'),
  municipalities('municipalities'),
  trends('trends'),
  map('map'),
  municipality('municipality');

  const GuidanceScreen(this.id);
  final String id;
}

const _hints = {
  GuidanceScreen.overview: 'Proveri datum uz svaki skup podataka.',
  GuidanceScreen.municipalities: 'Pretraži opštinu i otvori detalje.',
  GuidanceScreen.trends: 'Izaberi podatke, opštinu i kategorije.',
  GuidanceScreen.municipality: 'Pogledaj raspodelu i promene kroz vreme.',
  GuidanceScreen.map: 'Dodirni opštinu za detalje.',
};

const _screenHelp = {
  GuidanceScreen.overview:
      'Svaki skup podataka ima svoj datum snimka. Aktivna gazdinstva su deo ukupno registrovanih; promena se poredi sa prethodnim dostupnim snimkom.',
  GuidanceScreen.municipalities:
      'Pretraži naziv opštine i dodirni rezultat za detalje i trend aktivnih gazdinstava. Nazivi se usklađuju između registra i karte.',
  GuidanceScreen.trends:
      'Izaberi podatke o gazdinstvima, veličini poseda ili starosti nosilaca, pa opštinu i kategorije. Tačke predstavljaju dostupne datume snimaka registra.',
  GuidanceScreen.municipality:
      'Za izabranu opštinu prikazana je najnovija raspodela aktivnih gazdinstava po obliku organizacije. Linijski grafikon prikazuje njihov broj kroz dostupne snimke registra.',
  GuidanceScreen.map:
      'Dodirni opštinu za detalje. Boje zavise od izabranog prikaza: aktivna gazdinstva, prosečna veličina poseda, prosečna starost ili udeo nosilaca mlađih od 40 godina. Nula može značiti da podatak nije dostupan.',
};

class ScreenGuidance extends ConsumerWidget {
  const ScreenGuidance({super.key, required this.screen, required this.child});
  final GuidanceScreen screen;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(_guidanceRevision);
    final prefs = ref.watch(preferencesProvider).asData?.value;
    final hint = _hints[screen]!;
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        children: [
          if (prefs != null && !prefs.isHintDismissed(screen.id))
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: constraints.maxHeight * 0.4,
              ),
              child: Material(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(hint),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Sakrij savet',
                        icon: const Icon(Icons.close),
                        onPressed: () async {
                          await prefs.dismissHint(screen.id);
                          if (!context.mounted) return;
                          ref.read(_guidanceRevision.notifier).refresh();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class GuidanceHelpButton extends StatelessWidget {
  const GuidanceHelpButton({super.key, required this.screen});
  final GuidanceScreen screen;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Pomoć za ekran',
    icon: const Icon(Icons.help_outline),
    onPressed: () => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Pomoć za ekran'),
        content: Text(_screenHelp[screen]!),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Zatvori'),
          ),
        ],
      ),
    ),
  );
}

class GuidanceActions extends ConsumerWidget {
  const GuidanceActions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(preferencesProvider).asData?.value;
    return ActionCard(
      icon: Icons.replay,
      title: 'Ponovi uvod',
      subtitle: 'Kratak vodič kroz aplikaciju',
      semanticsLabel: 'Ponovi uvod kroz aplikaciju',
      onTap: prefs == null
          ? null
          : () async {
              await prefs.resetHints();
              if (!context.mounted) return;
              ref.read(_guidanceRevision.notifier).refresh();
              await showDialog<void>(
                context: context,
                builder: (dialogContext) => Dialog.fullscreen(
                  child: Introduction(
                    onComplete: () async {
                      Navigator.of(dialogContext).pop();
                    },
                  ),
                ),
              );
            },
    );
  }
}
