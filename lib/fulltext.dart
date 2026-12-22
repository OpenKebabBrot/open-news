import 'extract.dart';
import 'fetch.dart';
import 'models.dart';
import 'net_safety.dart';

class FullTextOutcome {
  final List<Block> blocks;
  final bool unreadable;
  final String? reason;
  final String via; // tagesschau, feed, extraktion, -

  const FullTextOutcome.ok(this.blocks, {this.via = 'extraktion'})
      : unreadable = false,
        reason = null;
  const FullTextOutcome.unreadable(this.reason, {this.via = '-'})
      : blocks = const [],
        unreadable = true;
}

/// Holt den Volltext eines Artikels: Tagesschau-Detail-JSON, Volltext aus dem
/// Feed oder Extraktion der frei zugänglichen Seite. Paywall/Login und zu
/// wenig Text gelten als "nicht lesbar" (keine Umgehung). Netzwerkfehler
/// werden geworfen, damit die Oberfläche sie als Ausfall anzeigen kann.
Future<FullTextOutcome> fetchFullText(Article a, FeedSource? source) async {
  try {
    if (source?.kind == SourceKind.tagesschau) {
      final detail = tagesschauDetailUrl(a.link);
      if (detail == null) {
        return const FullTextOutcome.unreadable('Kein Volltext verfügbar');
      }
      final resp = await safeFetch(Uri.parse(detail));
      final blocks = tagesschauBlocks(resp.body);
      final len = blocks.fold<int>(0, (s, b) => s + b.text.length);
      if (len < 400) {
        return const FullTextOutcome.unreadable('Kein lesbarer Volltext gefunden');
      }
      return FullTextOutcome.ok(blocks, via: 'tagesschau');
    }

    List<Block>? blocks;
    String via = 'extraktion';
    if (source?.feedFullText == true && a.contentHtml != null) {
      final fb = htmlToBlocks(a.contentHtml!);
      final len = fb.fold<int>(0, (s, b) => s + b.text.length);
      if (len >= 400) {
        blocks = fb;
        via = 'feed';
      }
    }
    if (blocks == null) {
      final uri = Uri.tryParse(a.link);
      if (uri == null || !isAllowedUrl(uri)) {
        return const FullTextOutcome.unreadable('Adresse nicht erlaubt');
      }
      final resp = await safeFetch(uri);
      final result = extractArticle(resp.body, resp.finalUri);
      if (!result.ok) {
        return FullTextOutcome.unreadable(result.reason ?? 'Nicht lesbar');
      }
      blocks = result.blocks;
    }
    return FullTextOutcome.ok(blocks, via: via);
  } on FetchException catch (e) {
    final status = e.status;
    if (status == 401 ||
        status == 402 ||
        status == 403 ||
        status == 404 ||
        status == 410) {
      return FullTextOutcome.unreadable('Nicht lesbar (HTTP $status)');
    }
    rethrow;
  } on BlockedUrlException catch (e) {
    return FullTextOutcome.unreadable(e.message);
  }
}
