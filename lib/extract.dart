import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;
import 'models.dart';

String collapse(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();

String plainTextFromHtml(String html) {
  final fragment = html_parser.parseFragment(html);
  return collapse(fragment.text ?? '');
}

const _skip = {
  'script', 'style', 'noscript', 'nav', 'aside', 'footer', 'header', 'form',
  'iframe', 'svg', 'button', 'select', 'template', 'video', 'audio', 'canvas',
  'figure', 'figcaption', 'input', 'label', 'dialog', 'menu',
};

const _blockTags = {
  'p', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'li', 'blockquote', 'pre',
  'div', 'section', 'article', 'main', 'body', 'ul', 'ol', 'table', 'thead',
  'tbody', 'tr', 'td', 'th', 'dl', 'dd', 'dt', 'details', 'summary',
};

List<Block> htmlToBlocks(String html) {
  final fragment = html_parser.parseFragment(html);
  final out = <Block>[];
  _collect(fragment, out);
  return cleanBlocks(out);
}

const _noiseBlocks = {
  'weiterlesen nach der anzeige',
  'anzeige',
  'werbung',
  'artikel teilen',
};

List<Block> cleanBlocks(List<Block> blocks) {
  final out = <Block>[];
  for (final b in blocks) {
    final t = collapse(b.text);
    if (t.isEmpty) continue;
    if (_noiseBlocks.contains(t.toLowerCase())) continue;
    if (t.length == 1 && !RegExp(r'[A-Za-zÄÖÜäöüß0-9]').hasMatch(t)) continue;
    if (out.isNotEmpty && out.last.type == b.type && out.last.text == t) {
      continue;
    }
    out.add(Block(b.type, t));
  }
  return out;
}

void _collect(dom.Node parent, List<Block> out) {
  final buffer = StringBuffer();
  void flush() {
    final t = collapse(buffer.toString());
    if (t.isNotEmpty) out.add(Block('p', t));
    buffer.clear();
  }

  for (final n in parent.nodes) {
    if (n is dom.Text) {
      buffer.write(n.data);
      continue;
    }
    if (n is! dom.Element) continue;
    final tag = n.localName ?? '';
    if (_skip.contains(tag)) continue;
    if (_blockTags.contains(tag)) {
      flush();
      _block(tag, n, out);
    } else if (tag == 'br') {
      buffer.write(' ');
    } else {
      buffer.write(n.text);
    }
  }
  flush();
}

void _block(String tag, dom.Element el, List<Block> out) {
  switch (tag) {
    case 'p':
      final t = collapse(el.text);
      if (t.isNotEmpty) out.add(Block('p', t));
    case 'h1':
    case 'h2':
      final t = collapse(el.text);
      if (t.isNotEmpty) out.add(Block('h2', t));
    case 'h3':
    case 'h4':
    case 'h5':
    case 'h6':
      final t = collapse(el.text);
      if (t.isNotEmpty) out.add(Block('h3', t));
    case 'li':
      final t = collapse(el.text);
      if (t.isNotEmpty) out.add(Block('li', t));
    case 'blockquote':
      final t = collapse(el.text);
      if (t.isNotEmpty) out.add(Block('quote', t));
    case 'pre':
      final t = el.text.trim();
      if (t.isNotEmpty) out.add(Block('quote', t));
    default:
      _collect(el, out);
  }
}

class ExtractionResult {
  final List<Block> blocks;
  final int textLength;
  final bool paywall;
  final String? reason;

  const ExtractionResult({
    required this.blocks,
    required this.textLength,
    this.paywall = false,
    this.reason,
  });

  bool get ok => !paywall && textLength >= minTextLength && blocks.isNotEmpty;
  static const minTextLength = 400;
}

const _paywallMarkers = [
  'jetzt weiterlesen',
  'weiterlesen mit',
  'nur für abonnenten',
  'für abonnenten',
  'abo abschließen',
  'jetzt abonnieren',
  'subscribe to continue',
  'already a subscriber',
  'sign in to continue',
  'to continue reading',
  'this article is for subscribers',
];

const _wallMarkers = [
  'cookies zustimmen',
  'um der nutzung aller cookies zuzustimmen',
  'müssen cookies in ihrem browser aktiviert sein',
  'bitte aktivieren sie javascript',
  'enable javascript to',
  'javascript is disabled',
];

ExtractionResult extractArticle(String html, Uri url) {
  final doc = html_parser.parse(html);
  for (final tag in [
    'script', 'style', 'noscript', 'nav', 'aside', 'footer', 'header', 'form',
    'iframe', 'svg', 'button', 'select', 'template', 'dialog',
  ]) {
    for (final e in doc.querySelectorAll(tag)) {
      e.remove();
    }
  }

  dom.Element? best;
  var bestScore = 0;
  for (final el in doc.querySelectorAll(
      'article, main, [role="main"], [itemprop="articleBody"], .article-body, .entry-content, .post-content')) {
    final score = _score(el);
    if (score > bestScore) {
      bestScore = score;
      best = el;
    }
  }
  if (bestScore < 200) {
    for (final el in doc.querySelectorAll('div, section')) {
      final score = _score(el);
      if (score > bestScore) {
        bestScore = score;
        best = el;
      }
    }
  }
  best ??= doc.body;
  final blocks = best == null ? <Block>[] : htmlToBlocks(best.outerHtml);
  final textLength = blocks.fold<int>(0, (sum, b) => sum + b.text.length);
  final pageText = collapse(doc.body?.text ?? '');
  final lower = pageText.toLowerCase();
  final marker = _paywallMarkers.any(lower.contains);
  final markupHint = doc.querySelector(
          '[class*="paywall"], [id*="paywall"], [data-paywall], [class*="subscriber-only"]') !=
      null;
  final paywall = (marker || markupHint) && textLength < 1200;
  final headText = blocks.take(3).map((b) => b.text).join(' ').toLowerCase();
  final wall = _wallMarkers.any(headText.contains) ||
      (_wallMarkers.any(lower.contains) && textLength < 1500);
  if (wall) {
    return ExtractionResult(
        blocks: blocks, textLength: textLength, reason: 'Cookie- oder JavaScript-Wand');
  }
  if (paywall) {
    return ExtractionResult(
        blocks: blocks, textLength: textLength, paywall: true, reason: 'Paywall oder Login');
  }
  if (textLength < ExtractionResult.minTextLength || blocks.length < 2) {
    return ExtractionResult(
        blocks: blocks,
        textLength: textLength,
        reason: 'Kein lesbarer Volltext gefunden');
  }
  return ExtractionResult(blocks: blocks, textLength: textLength);
}

int _score(dom.Element el) {
  var score = 0;
  for (final p in el.querySelectorAll('p')) {
    final len = collapse(p.text).length;
    if (len >= 40) score += len > 2000 ? 2000 : len;
  }
  if (score == 0) {
    for (final p in el.querySelectorAll('div')) {
      final len = collapse(p.text).length;
      if (len >= 80) score += len > 1000 ? 1000 : len;
    }
  }
  final total = collapse(el.text).length;
  final linkLen = el
      .querySelectorAll('a')
      .fold<int>(0, (sum, a) => sum + collapse(a.text).length);
  if (total > 0 && linkLen / total > 0.5) score = (score * 0.2).round();
  final tag = el.localName;
  if (tag == 'article' || tag == 'main') score += 50;
  return score;
}
