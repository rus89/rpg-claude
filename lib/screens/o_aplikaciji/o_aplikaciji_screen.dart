// ABOUTME: O aplikaciji screen — app identity, source information, and actions.
// ABOUTME: Explains data source and independence from government bodies.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/government_sources.dart';
import '../../layout/breakpoints.dart';
import '../../layout/screen_scaffold.dart';
import '../../providers/package_info_provider.dart';
import '../../theme.dart';
import '../../widgets/guidance.dart';
import '../../widgets/action_card.dart';

const _playStoreUrl =
    'https://play.google.com/store/apps/details?id=com.serbiaOpenData.rpg_claude';
const _feedbackEmail = 'serbiaopendataapps@gmail.com';
const _feedbackSubject = 'GeoAgro Srbija — povratna informacija';
const _linkErrorMessage = 'Nije moguće otvoriti link.';
const _feedbackErrorMessage =
    'Nije moguće otvoriti mail klijent. Pošaljite poruku na $_feedbackEmail';
const _portfolioUrl = 'https://rus89.github.io/serbia-open-data-website/';
const _privacyPolicyUrl = '${_portfolioUrl}privacy.html';

class OAplikacijiScreen extends ConsumerStatefulWidget {
  const OAplikacijiScreen({super.key});

  @override
  ConsumerState<OAplikacijiScreen> createState() => _OAplikacijiScreenState();
}

class _OAplikacijiScreenState extends ConsumerState<OAplikacijiScreen> {
  GovernmentSources? _governmentSources;

  @override
  void initState() {
    super.initState();
    GovernmentSources.load().then((sources) {
      if (mounted) setState(() => _governmentSources = sources);
    });
  }

  Future<void> _openRate() async {
    try {
      final opened = await launchUrl(
        Uri.parse(_playStoreUrl),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) _showSnack(_linkErrorMessage);
    } on PlatformException catch (_) {
      if (mounted) _showSnack(_linkErrorMessage);
    }
  }

  Future<void> _openFeedback(PackageInfo? info) async {
    try {
      final opened = await launchUrl(
        buildFeedbackUri(info),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) _showFeedbackFallback();
    } on PlatformException catch (_) {
      if (mounted) _showFeedbackFallback();
    }
  }

  Future<void> _openLink(String url) async {
    try {
      final opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) _showSnack(_linkErrorMessage);
    } on PlatformException catch (_) {
      if (mounted) _showSnack(_linkErrorMessage);
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _showFeedbackFallback() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(_feedbackErrorMessage),
        duration: const Duration(seconds: 8),
        action: SnackBarAction(
          label: 'Kopiraj',
          onPressed: () =>
              Clipboard.setData(const ClipboardData(text: _feedbackEmail)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final desktop = isDesktop(context);
    final showRate = shouldShowRateTile();
    final packageInfo = ref.watch(packageInfoProvider).value;

    final infoCards = [
      const _InfoCard(
        icon: Icons.info_outline,
        title: 'O aplikaciji',
        body:
            'Ova aplikacija prikazuje otvorene podatke o registrovanim '
            'poljoprivrednim gazdinstvima u Srbiji (RPG), preuzete sa portala '
            'data.gov.rs. Cilj aplikacije je obrazovni — da omogući svim '
            'zainteresovanim građanima lak pristup ovim podacima.',
      ),
      const _InfoCard(
        icon: Icons.gavel,
        title: 'Napomena o nezavisnosti',
        body:
            'Aplikaciju razvija nezavisan izdavač Serbia Open Data i nije '
            'povezana ni sa jednim državnim organom, institucijom ili '
            'organizacijom. Podaci se preuzimaju direktno sa portala '
            'data.gov.rs i koriste se isključivo u informativne i '
            'obrazovne svrhe.',
      ),
      _InfoCard(
        icon: Icons.open_in_new,
        title: 'Izvor podataka',
        body:
            'Podaci Uprave za agrarna plaćanja obuhvataju broj registrovanih '
            'i aktivnih gazdinstava, raspodelu po veličini gazdinstava i '
            'broj nosilaca prema starosnoj strukturi. Preuzimaju se sa '
            'portala data.gov.rs i prikazuju kao datirani snimci, ne kao '
            'podaci u realnom vremenu. Izvorni skupovi:',
        link: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final source
                in _governmentSources?.sources ??
                    <({String label, String url})>[])
              _DataSourceLink(label: source.label, url: source.url),
          ],
        ),
      ),
    ];

    return ScreenScaffold(
      title: 'O aplikaciji',
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.alphaBlend(
                      Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.12),
                      Theme.of(context).colorScheme.surface,
                    ),
                    Theme.of(context).colorScheme.surface,
                  ],
                ),
              ),
              child: Column(
                children: [
                  Image.asset(
                    'assets/icon/app_icon.png',
                    width: 80,
                    height: 80,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'GeoAgro Srbija',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text('Serbia Open Data', textAlign: TextAlign.center),
                  if (_governmentSources != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _governmentSources!.disclaimer,
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: 4),
                  const Text(
                    'Poljoprivredna gazdinstva u Srbiji',
                    textAlign: TextAlign.center,
                  ),
                  if (packageInfo != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Verzija ${packageInfo.version}+${packageInfo.buildNumber}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (desktop) ...[
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: infoCards[0]),
                    const SizedBox(width: 12),
                    Expanded(child: infoCards[1]),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              infoCards[2],
            ] else
              ...infoCards.expand((card) => [card, const SizedBox(height: 12)]),
            const SizedBox(height: 24),
            ActionCard(
              icon: Icons.apps,
              title: 'Sve aplikacije',
              subtitle: 'Serbia Open Data — sajt izdavača',
              semanticsLabel: 'Otvori sve aplikacije izdavača Serbia Open Data',
              onTap: () => _openLink(_portfolioUrl),
            ),
            const SizedBox(height: 12),
            if (showRate) ...[
              ActionCard(
                icon: Icons.star_rate,
                title: 'Oceni aplikaciju',
                subtitle: 'Otvori Google Play prodavnicu',
                semanticsLabel: 'Oceni aplikaciju u Google Play prodavnici',
                onTap: _openRate,
              ),
              const SizedBox(height: 12),
            ],
            ActionCard(
              icon: Icons.mail_outline,
              title: 'Pošalji povratnu informaciju',
              subtitle: _feedbackEmail,
              semanticsLabel: 'Prijavite grešku ili predlog autoru aplikacije',
              onTap: () => _openFeedback(packageInfo),
            ),
            const SizedBox(height: 12),
            ActionCard(
              icon: Icons.privacy_tip_outlined,
              title: 'Politika privatnosti',
              subtitle: 'Otvori u pregledaču',
              semanticsLabel: 'Otvori politiku privatnosti u pregledaču',
              onTap: () => _openLink(_privacyPolicyUrl),
            ),
            const SizedBox(height: 12),
            const GuidanceActions(),
          ],
        ),
      ),
    );
  }
}

@visibleForTesting
bool shouldShowRateTile({bool isWeb = kIsWeb}) => !isWeb;

@visibleForTesting
Uri buildFeedbackUri(PackageInfo? info) {
  // Encode per RFC 6068 (spaces as %20). Uri.queryParameters would encode
  // spaces as '+' (form-urlencoded), which strict mailto handlers render
  // literally instead of treating as space.
  final body = info == null
      ? ''
      : 'Verzija aplikacije: v${info.version}+${info.buildNumber}\n\n';
  return Uri.parse(
    'mailto:$_feedbackEmail'
    '?subject=${Uri.encodeComponent(_feedbackSubject)}'
    '&body=${Uri.encodeComponent(body)}',
  );
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.body,
    this.link,
  });
  final IconData icon;
  final String title;
  final String body;
  final Widget? link;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: cardDecoration,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(body),
                  if (link != null) ...[const SizedBox(height: 4), link!],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DataSourceLink extends StatelessWidget {
  const _DataSourceLink({required this.label, required this.url});

  final String label;
  final String url;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _openDataSource(context),
      child: Text(
        label,
        style: TextStyle(
          color: Theme.of(context).colorScheme.primary,
          decoration: TextDecoration.underline,
        ),
      ),
    );
  }

  Future<void> _openDataSource(BuildContext context) async {
    try {
      final opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text(_linkErrorMessage)));
      }
    } on PlatformException catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(_linkErrorMessage)));
    }
  }
}
