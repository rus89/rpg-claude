// ABOUTME: Introduces GeoAgro's datasets and provides contextual screen guidance.
// ABOUTME: Remembers completed introductions and dismissed tips across launches.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
      'Dobrodošli',
      'Istraži poljoprivredna gazdinstva u Srbiji',
    ),
    (
      Icons.home_outlined,
      'Pregled',
      'Pogledaj broj gazdinstava, veličinu poseda i starost nosilaca. '
          'Proveri datum uz svaki skup podataka — snimci mogu biti iz različitih perioda.',
    ),
    (
      Icons.location_city_outlined,
      'Opštine',
      'Pretraži naziv opštine i otvori detalje. Uporedi aktivna gazdinstva '
          'po obliku organizacije i prati njihov broj kroz vreme.',
    ),
    (
      Icons.show_chart,
      'Trendovi',
      'Izaberi skup podataka, opštinu i kategorije. Grafikoni prikazuju '
          'dostupne snimke registra, a ne promene svakog dana.',
    ),
    (
      Icons.map_outlined,
      'Mapa',
      'Uporedi gazdinstva, posede ili starost nosilaca na karti Srbije. '
          'Dodirni opštinu za detalje. Nula može značiti da podatak nedostaje.',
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
      body: SafeArea(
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
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 24,
                        ),
                        child: Column(
                          children: [
                            Icon(
                              page.$1,
                              size: 80,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(height: 32),
                            Text(
                              page.$2,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.headlineMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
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
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_error != null)
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: _saving ? null : _finish,
                            child: const Text('Preskoči'),
                          ),
                        ),
                      ),
                      Semantics(
                        label: 'Korak ${_page + 1} od ${_pages.length}',
                        liveRegion: true,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(_pages.length, (index) {
                            final active = index == _page;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              width: active ? 16 : 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: active
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(
                                        context,
                                      ).colorScheme.outlineVariant,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            );
                          }),
                        ),
                      ),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton(
                            onPressed: _saving
                                ? null
                                : _page == _pages.length - 1
                                ? _finish
                                : () => _controller.nextPage(
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.easeInOut,
                                  ),
                            child: Text(
                              _page == _pages.length - 1 ? 'Počni' : 'Dalje',
                            ),
                          ),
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
                      GoRouter.maybeOf(context)?.go('/pregled');
                    },
                  ),
                ),
              );
            },
    );
  }
}
