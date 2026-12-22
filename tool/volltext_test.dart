// Live-Test: ruft je Quelle echte Artikel ab und misst den Volltext mit
// demselben Code, den die App verwendet. Aufruf:
//   dart run tool/volltext_test.dart [--out VOLLTEXT-TEST.md]
import 'dart:io';

import 'package:news_app/fetch.dart';
import 'package:news_app/fulltext.dart';
import 'package:news_app/models.dart';
import 'package:news_app/sources.dart';

class SampleResult {
  final String title;
  final String link;
  final bool ok;
  final int chars;
  final String via;
  final String? error;

  SampleResult({
    required this.title,
    required this.link,
    required this.ok,
    required this.chars,
    required this.via,
    this.error,
  });
}

class SourceResult {
  final FeedSource source;
  final List<SampleResult> samples = [];
  String? feedError;

  SourceResult(this.source);
}

int _median(List<int> values) {
  final v = [...values]..sort();
  if (v.isEmpty) return 0;
  return v[v.length ~/ 2];
}

Future<void> main(List<String> args) async {
  String? outPath;
  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--out' && i + 1 < args.length) outPath = args[i + 1];
  }

  final results = <SourceResult>[];
  final started = DateTime.now();

  for (final source in kSources) {
    final r = SourceResult(source);
    results.add(r);
    stdout.writeln('→ ${source.name} [${source.categories.first.label}]');
    try {
      final resp = await safeFetch(Uri.parse(source.url),
          timeout: const Duration(seconds: 20));
      final items = parseFeed(resp.body, source);
      if (items.isEmpty) {
        r.feedError = 'Feed ohne Einträge';
        stdout.writeln('  Feed ohne Einträge');
        continue;
      }
      // Neueste zuerst, je Quelle 4 (tagesschau 3), mindestens 2 bei kleinen Feeds.
      items.sort((a, b) {
        final pa = a.published, pb = b.published;
        if (pa == null && pb == null) return 0;
        if (pa == null) return 1;
        if (pb == null) return -1;
        return pb.compareTo(pa);
      });
      final limit = source.kind == SourceKind.tagesschau ? 3 : 4;
      final sample = items.take(limit).toList();
      if (sample.length < 2) {
        r.feedError = 'zu wenige Einträge (${sample.length})';
      }
      for (final a in sample) {
        try {
          final outcome = await fetchFullText(a, source);
          final chars = outcome.blocks.fold<int>(0, (s, b) => s + b.text.length);
          r.samples.add(SampleResult(
            title: a.title,
            link: a.link,
            ok: !outcome.unreadable && chars > 0,
            chars: chars,
            via: outcome.via,
            error: outcome.unreadable ? outcome.reason : null,
          ));
          stdout.writeln('  ${outcome.unreadable ? 'LESBAR' : 'ok    '} '
              '${chars.toString().padLeft(5)} Z. ${outcome.via.padRight(11)} '
              '${outcome.reason ?? ''} ${a.title}');
        } catch (e) {
          r.samples.add(SampleResult(
            title: a.title,
            link: a.link,
            ok: false,
            chars: 0,
            via: '-',
            error: shortError(e),
          ));
          stdout.writeln('  FEHLER ${shortError(e)} – ${a.title}');
        }
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
    } catch (e) {
      r.feedError = shortError(e);
      stdout.writeln('  Feed-Fehler: ${r.feedError}');
    }
  }

  final finished = DateTime.now();
  final report = _renderReport(results, started, finished);
  if (outPath != null) {
    await File(outPath).writeAsString(report);
    stdout.writeln('\nBericht geschrieben: ${File(outPath).absolute.path}');
  } else {
    stdout.writeln(report);
  }
}

String _short(String s, int max) =>
    s.length <= max ? s : '${s.substring(0, max - 1)}…';

String _renderReport(
    List<SourceResult> results, DateTime started, DateTime finished) {
  final buf = StringBuffer();
  buf.writeln('# Volltext-Test je Quelle');
  buf.writeln();
  buf.writeln('**Lauf:** ${started.toUtc().toIso8601String()} bis '
      '${finished.toUtc().toIso8601String()} (UTC) · '
      'Dauer ${finished.difference(started).inSeconds} s');
  buf.writeln();
  buf.writeln('**Methode:** Dasselbe Dart-Modul wie in der App '
      '(`lib/fulltext.dart`, `lib/extract.dart`, `lib/fetch.dart`). Je Quelle '
      'werden die neuesten 4 Feed-Einträge geladen (tagesschau: 3 pro Ressort). '
      'Volltext kommt bei den meisten Quellen aus `content:encoded`/`content`, '
      'bei tagesschau aus dem api2u-Detail-JSON, sonst per Readability-artiger '
      'Extraktion der Artikelseite. „Lesbar“ = mindestens 400 Zeichen Text, '
      'keine Paywall-/Login-Erkennung. Ausgeblendet/als nicht lesbar markiert '
      'werden Paywall, Login, HTTP 401/402/403/404/410 oder zu wenig Text.');
  buf.writeln();
  buf.writeln('**Wichtig:** Der Test prüft nur die ersten aktuellen Artikel je '
      'Quelle, keine Archivtiefe. Er misst Textlänge unseres Extraktors, '
      'nicht wie vollständig er inhaltlich ist.');
  buf.writeln();

  // Gesamtübersicht
  buf.writeln('## Übersicht');
  buf.writeln();
  buf.writeln('| Quelle | Sprache | Kategorien | Feed | getestet | lesbar | '
      'Zeichen (min/median/max) | Weg | Fehler |');
  buf.writeln('|---|---|---|---|---|---|---|---|---|');
  for (final r in results) {
    final s = r.samples;
    final ok = s.where((x) => x.ok).toList();
    final chars = ok.map((x) => x.chars).toList();
    final via = ok.map((x) => x.via).toSet().join(', ');
    final errors = <String>{
      if (r.feedError != null) 'Feed: ${r.feedError}',
      ...s.where((x) => !x.ok).map((x) => x.error ?? 'nicht lesbar'),
    }.join('; ');
    buf.writeln('| ${r.source.name} | ${r.source.language} | '
        '${r.source.categories.map((c) => c.label).join(', ')} | '
        '${r.feedError == null ? 'ok' : 'Fehler'} | ${s.length} | ${ok.length} | '
        '${chars.isEmpty ? '–' : '${chars.reduce((a, b) => a < b ? a : b)} / ${_median(chars)} / ${chars.reduce((a, b) => a > b ? a : b)}'} | '
        '${via.isEmpty ? '–' : via} | ${errors.isEmpty ? '–' : errors} |');
  }
  buf.writeln();

  // Detail je Quelle
  buf.writeln('## Getestete Artikel je Quelle');
  buf.writeln();
  for (final r in results) {
    buf.writeln('### ${r.source.name} (${r.source.language}) – '
        '${r.source.categories.map((c) => c.label).join(', ')}');
    buf.writeln();
    buf.writeln('Feed: ${r.source.url}');
    if (r.feedError != null) buf.writeln('\n**Feed-Fehler:** ${r.feedError}');
    buf.writeln();
    for (final x in r.samples) {
      buf.writeln('- ${x.ok ? 'lesbar' : 'nicht lesbar'} · ${x.chars} Z. · '
          'via ${x.via}${x.error == null ? '' : ' · ${x.error}'} · '
          '[${_short(x.title, 90)}](${x.link})');
    }
    buf.writeln();
  }

  // Kategorien-Abdeckung
  buf.writeln('## Abdeckung je Kategorie (deutsch vs. englisch)');
  buf.writeln();
  buf.writeln('| Kategorie | Quellen (de) | Quellen (en) | lesbare Artikel (de) | '
      'lesbare Artikel (en) |');
  buf.writeln('|---|---|---|---|---|');
  for (final cat in Category.values) {
    final relevant = results
        .where((r) => r.source.categories.contains(cat))
        .toList();
    final deSources = relevant.where((r) => r.source.language == 'de').toList();
    final enSources = relevant.where((r) => r.source.language == 'en').toList();
    final deOk = deSources.fold<int>(0, (n, r) => n + r.samples.where((s) => s.ok).length);
    final enOk = enSources.fold<int>(0, (n, r) => n + r.samples.where((s) => s.ok).length);
    buf.writeln('| ${cat.label} | ${deSources.map((r) => r.source.name).toSet().join(', ')} | '
        '${enSources.map((r) => r.source.name).toSet().join(', ')} | $deOk | $enOk |');
  }
  buf.writeln();
  buf.writeln('Hinweis: Quelle kann in mehreren Kategorien zählen. '
      'Deutsch ist Hauptsprache; englische Quellen ergänzen Lücken. Die '
      'Tabelle zeigt die Rückfall-Kategorien der Quellen; die tatsächliche '
      'Kategorie wird je Artikel bestimmt (`lib/categorize.dart`).');
  buf.writeln();
  buf.writeln('## Geprüft und nicht aufgenommen (Stand 2026-12-22)');
  buf.writeln();
  buf.writeln('- **BTC-ECHO** (`btc-echo.de/feed/`): Text wird geladen, aber die '
      'Extraktion nimmt Teaser fremder Artikel mit auf, und eine Pro-Paywall '
      'lässt sich so nicht sicher erkennen. Daher nicht aufgenommen.');
  buf.writeln('- **Coin-Update** (`coin-update.de/feed`): Volltext im Feed lesbar, '
      'aber der Feed ist veraltet (neuester Eintrag 2026-09-30).');
  buf.writeln('- **Handelsblatt**: Paywall, keine Umgehung.');
  buf.writeln('- **Deutschlandfunk Wirtschaft, Finanztip, bitcoin-2go, '
      'Finanzfluss, Verbraucherzentrale**: unter den getesteten Adressen kein '
      'RSS-Feed (HTTP 404 bzw. HTML statt Feed).');
  buf.writeln('- **n-tv Wirtschaft**: lesbar (8 von 8 weiteren Stichproben), '
      'allerdings hängt die Extraktion die Themen-Schlagwortzeile als letzten '
      'Absatz an.');
  buf.writeln();
  return buf.toString();
}
