import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:xml/xml.dart';

import 'extract.dart';
import 'models.dart';
import 'net_safety.dart';

const _userAgent =
    'Mozilla/5.0 (Linux; Android 15; Pixel 9 Pro) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36';

class FetchException implements Exception {
  final String message;
  final int? status;
  FetchException(this.message, {this.status});
  @override
  String toString() => 'FetchException: $message';
}

String shortError(Object e) {
  if (e is FetchException) return e.message;
  if (e is BlockedUrlException) return e.message;
  if (e is TimeoutException) return 'Zeitüberschreitung';
  if (e is SocketException) return 'Keine Verbindung';
  if (e is HttpException) return 'Netzwerkfehler';
  if (e is FormatException) return 'Ungültiges Format';
  final s = e.toString();
  return s.length > 160 ? s.substring(0, 160) : s;
}

class SafeResponse {
  final Uri finalUri;
  final String body;
  SafeResponse(this.finalUri, this.body);
}

/// Lädt eine öffentliche http(s)-Adresse. Interne/private Ziele werden vor
/// jedem Request, nach jedem Redirect und an der tatsächlichen Socket-Adresse
/// gesperrt.
Future<SafeResponse> safeFetch(
  Uri uri, {
  Duration timeout = const Duration(seconds: 20),
  int maxRedirects = 5,
  int maxBytes = 5 * 1024 * 1024,
}) async {
  final client = HttpClient()..connectionTimeout = timeout;
  client.connectionFactory = (u, proxyHost, proxyPort) async {
    if (!isAllowedUrl(u)) {
      throw BlockedUrlException('Adresse gesperrt: ${u.host}');
    }
    // Namen vorab auflösen und alle Treffer prüfen, bevor verbunden wird.
    final addrs = await InternetAddress.lookup(u.host);
    for (final a in addrs) {
      if (isBlockedIp(a.address)) {
        throw BlockedUrlException('Interne Adresse gesperrt: ${a.address}');
      }
    }
    // Die aufgelöste Adresse trägt den Hostnamen (TLS/SNI und Zertifikatsprüfung).
    final target = addrs.first;
    final task = u.scheme == 'https'
        ? await SecureSocket.startConnect(target, u.port)
        : await Socket.startConnect(target, u.port);
    return task;
  };

  try {
    var current = uri;
    for (var hop = 0; hop <= maxRedirects; hop++) {
      if (!isAllowedUrl(current)) {
        throw BlockedUrlException('Adresse gesperrt: ${current.host}');
      }
      final req = await client.getUrl(current).timeout(timeout);
      req.followRedirects = false;
      req.headers.set(HttpHeaders.userAgentHeader, _userAgent);
      req.headers.set(HttpHeaders.acceptHeader,
          'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8');
      req.headers.set(HttpHeaders.acceptLanguageHeader, 'de-DE,de;q=0.9,en;q=0.8');
      final resp = await req.close().timeout(timeout);
      final status = resp.statusCode;
      if (status >= 300 && status < 400) {
        final loc = resp.headers.value(HttpHeaders.locationHeader);
        await resp.drain<void>();
        if (loc == null) throw FetchException('Weiterleitung ohne Ziel', status: status);
        if (hop == maxRedirects) throw FetchException('Zu viele Weiterleitungen');
        current = current.resolve(loc);
        continue;
      }
      final bytes = await resp.fold<BytesBuilder>(BytesBuilder(copy: false),
          (b, chunk) {
        if (b.length + chunk.length > maxBytes) {
          throw FetchException('Antwort zu groß (über 5 MB)');
        }
        return b..add(chunk);
      }).timeout(timeout);
      if (status < 200 || status >= 300) {
        throw FetchException('HTTP $status', status: status);
      }
      return SafeResponse(
          current,
          _decodeBody(bytes.takeBytes(),
              resp.headers.value(HttpHeaders.contentTypeHeader)));
    }
    throw FetchException('Zu viele Weiterleitungen');
  } finally {
    client.close(force: true);
  }
}

String _decodeBody(List<int> bytes, String? contentType) {
  final ct = (contentType ?? '').toLowerCase();
  if (ct.contains('iso-8859-1') || ct.contains('windows-1252')) {
    return latin1.decode(bytes, allowInvalid: true);
  }
  return utf8.decode(bytes, allowMalformed: true);
}

DateTime? parseDate(String? raw) {
  if (raw == null) return null;
  final s = raw.trim();
  if (s.isEmpty) return null;
  final iso = DateTime.tryParse(s);
  if (iso != null) return iso.toLocal();
  final m = RegExp(
          r'^(?:[A-Za-z]{3,},\s*)?(\d{1,2})\s+([A-Za-z]{3})[a-z]*\s+(\d{2,4})\s+(\d{1,2}):(\d{2})(?::(\d{2}))?\s*([+-]\d{2}:?\d{2}|[A-Za-z]{1,5})?')
      .firstMatch(s);
  if (m == null) return null;
  const months = {
    'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6,
    'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
  };
  final month = months[m.group(2)!.toLowerCase()];
  if (month == null) return null;
  var year = int.parse(m.group(3)!);
  if (year < 100) year += year < 70 ? 2000 : 1900;
  var dt = DateTime.utc(
      year,
      month,
      int.parse(m.group(1)!),
      int.parse(m.group(4)!),
      int.parse(m.group(5)!),
      int.tryParse(m.group(6) ?? '') ?? 0);
  final tz = m.group(7);
  if (tz != null) {
    if (RegExp(r'^[+-]').hasMatch(tz)) {
      final sign = tz.startsWith('-') ? -1 : 1;
      final digits = tz.substring(1).replaceAll(':', '');
      final hh = int.parse(digits.substring(0, 2));
      final mm = int.parse(digits.substring(2, 4));
      dt = dt.subtract(Duration(minutes: sign * (hh * 60 + mm)));
    } else {
      const offsets = {
        'gmt': 0, 'utc': 0, 'ut': 0, 'est': -5, 'edt': -4, 'cst': -6,
        'cdt': -5, 'pst': -8, 'pdt': -7, 'cet': 1, 'cest': 2,
      };
      final h = offsets[tz.toLowerCase()];
      if (h != null) dt = dt.subtract(Duration(hours: h));
    }
  }
  return dt.toLocal();
}

List<Article> parseFeed(String body, FeedSource source) {
  final doc = XmlDocument.parse(body);
  final root = doc.rootElement;
  final items = <XmlElement>[];
  if (root.localName == 'rss') {
    XmlElement? channel;
    for (final e in root.childElements) {
      if (e.localName == 'channel') {
        channel = e;
        break;
      }
    }
    if (channel != null) {
      items.addAll(channel.childElements.where((e) => e.localName == 'item'));
    }
  } else if (root.localName == 'feed') {
    items.addAll(root.childElements.where((e) => e.localName == 'entry'));
  }

  final out = <Article>[];
  final seen = <String>{};
  for (final e in items) {
    final title = _textOf(e, 'title');
    final link = _linkOf(e);
    if (title == null || link == null) continue;
    final uri = Uri.tryParse(link);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) continue;
    if (!seen.add(link)) continue;

    final description = _firstNonEmpty([
      _elementContent(e, 'description'),
      _elementContent(e, 'summary'),
    ]);
    final content = source.kind == SourceKind.tagesschau
        ? null
        : _firstNonEmpty([
            _elementContent(e, 'encoded'),
            _elementContent(e, 'content'),
          ]);
    final summarySource = description ?? content ?? '';
    final summary = collapse(plainTextFromHtml(collapse(summarySource)));

    final dateRaw = _firstNonEmpty([
      _rawTextOf(e, 'pubDate'),
      _rawTextOf(e, 'published'),
      _rawTextOf(e, 'updated'),
      _rawTextOf(e, 'date'),
      _rawTextOf(e, 'issued'),
      _rawTextOf(e, 'modified'),
    ]);

    out.add(Article(
      id: '${source.id}|$link',
      sourceId: source.id,
      provider: source.provider,
      sourceName: source.name,
      language: source.language,
      categories: source.categories,
      title: collapse(title),
      link: link,
      published: parseDate(dateRaw),
      summary: summary.length > 400 ? '${summary.substring(0, 400)}…' : summary,
      contentHtml: content,
    ));
  }
  return out;
}

String? _textOf(XmlElement e, String localName) {
  for (final c in e.childElements) {
    if (c.localName == localName) {
      final t = collapse(c.innerText);
      if (t.isNotEmpty) return t;
    }
  }
  return null;
}

String? _rawTextOf(XmlElement e, String localName) {
  for (final c in e.childElements) {
    if (c.localName == localName) {
      final t = c.innerText.trim();
      if (t.isNotEmpty) return t;
    }
  }
  return null;
}

/// Gibt bei Atom-XHTML den Markup-Inhalt zurück, sonst den Text (der bei
/// RSS-Feeds typischerweise HTML enthält).
String? _elementContent(XmlElement e, String localName) {
  for (final c in e.childElements) {
    if (c.localName == localName) {
      final hasChildElements = c.children.any((n) => n is XmlElement);
      final value = hasChildElements ? c.toXmlString() : c.innerText.trim();
      if (value.trim().isNotEmpty) return value;
    }
  }
  return null;
}

String? _linkOf(XmlElement e) {
  final links = e.childElements.where((c) => c.localName == 'link').toList();
  for (final l in links) {
    final rel = l.getAttribute('rel');
    final href = l.getAttribute('href');
    if (href != null &&
        href.trim().isNotEmpty &&
        (rel == null || rel == 'alternate')) {
      return href.trim();
    }
  }
  for (final l in links) {
    final t = l.innerText.trim();
    if (t.isNotEmpty) return t;
  }
  for (final c in e.childElements) {
    if (c.localName == 'guid') {
      final t = c.innerText.trim();
      if (t.startsWith('http')) return t;
    }
  }
  return null;
}

String? _firstNonEmpty(List<String?> values) {
  for (final v in values) {
    if (v != null && v.trim().isNotEmpty) return v;
  }
  return null;
}

String? tagesschauDetailUrl(String link) {
  final uri = Uri.tryParse(link);
  if (uri == null || uri.host != 'www.tagesschau.de') return null;
  if (!uri.path.startsWith('/') || !uri.path.endsWith('.html')) return null;
  if (uri.path.startsWith('/infoservices/')) return null;
  final p = '${uri.path.substring(0, uri.path.length - 5)}.json';
  return 'https://www.tagesschau.de/api2u$p';
}

List<Block> tagesschauBlocks(String jsonBody) {
  final data = jsonDecode(jsonBody);
  if (data is! Map) return const [];
  final content = data['content'];
  if (content is! List) return const [];
  final out = <Block>[];
  for (final item in content) {
    if (item is! Map) continue;
    final type = item['type'];
    final value = item['value'];
    if (value is! String || value.trim().isEmpty) continue;
    switch (type) {
      case 'text':
        out.addAll(htmlToBlocks(value));
      case 'headline':
        out.add(Block('h2', collapse(plainTextFromHtml(value))));
      case 'quote':
        out.add(Block('quote', collapse(plainTextFromHtml(value))));
    }
  }
  return cleanBlocks(out);
}
