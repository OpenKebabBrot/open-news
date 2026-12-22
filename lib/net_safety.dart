import 'dart:io';

/// Sperrt interne/private Adressen für das Laden fremder Inhalte.
class BlockedUrlException implements Exception {
  final String message;
  BlockedUrlException(this.message);
  @override
  String toString() => 'BlockedUrlException: $message';
}

bool isBlockedIp(String ip) {
  final addr = InternetAddress.tryParse(ip);
  if (addr == null) return true;
  final b = addr.rawAddress;
  if (b.length == 4) return _blockedV4(b);
  if (b.length == 16) {
    // IPv4-mapped (::ffff:a.b.c.d) und IPv4-compatible (::a.b.c.d)
    var prefixZero = true;
    for (var i = 0; i < 10; i++) {
      if (b[i] != 0) prefixZero = false;
    }
    if (prefixZero && b[10] == 0xff && b[11] == 0xff) {
      return _blockedV4(b.sublist(12));
    }
    if (prefixZero && b[10] == 0 && b[11] == 0) return true; // ::/96 IPv4-kompatibel
    if (b[0] == 0 && b[1] == 0x64 && b[2] == 0xff && b[3] == 0x9b) {
      var rest = true;
      for (var i = 4; i < 12; i++) {
        if (b[i] != 0) rest = false;
      }
      if (rest) return true; // 64:ff9b::/96 NAT64
    }
    if (b[0] == 0x20 && b[1] == 0x01 && b[2] == 0 && b[3] == 0) return true; // Teredo
    if (b[0] == 0xfe && (b[1] & 0xc0) == 0xc0) return true; // fec0::/10 site-local
    if (b[0] == 1) {
      var rest = true;
      for (var i = 1; i < 8; i++) {
        if (b[i] != 0) rest = false;
      }
      if (rest) return true; // 100::/64 Discard
    }
    var allZeroExceptLast = true;
    for (var i = 0; i < 15; i++) {
      if (b[i] != 0) allZeroExceptLast = false;
    }
    if (allZeroExceptLast && (b[15] == 0 || b[15] == 1)) return true; // ::, ::1
    if ((b[0] & 0xfe) == 0xfc) return true; // fc00::/7 ULA
    if (b[0] == 0xfe && (b[1] & 0xc0) == 0x80) return true; // fe80::/10
    if (b[0] == 0xff) return true; // Multicast
    if (b[0] == 0x20 && b[1] == 0x02) return true; // 6to4
    if (b[0] == 0x20 && b[1] == 0x01 && b[2] == 0x0d && b[3] == 0xb8) {
      return true; // Doku
    }
    return false;
  }
  return true;
}

bool _blockedV4(List<int> b) {
  final a = b[0], c = b[1], d = b[2];
  if (a == 0 || a == 10 || a == 127) return true;
  if (a == 100 && (c & 0xc0) == 64) return true; // 100.64.0.0/10 CGNAT
  if (a == 169 && c == 254) return true;
  if (a == 172 && c >= 16 && c <= 31) return true;
  if (a == 192 && c == 168) return true;
  if (a == 192 && c == 0 && (d == 0 || d == 2)) return true;
  if (a == 198 && (c == 18 || c == 19)) return true;
  if (a == 198 && c == 51 && d == 100) return true;
  if (a == 203 && c == 0 && d == 113) return true;
  if (a >= 224) return true; // Multicast, reserviert
  return false;
}

bool isBlockedHost(String host) {
  var h = host.trim().toLowerCase();
  if (h.startsWith('[') && h.endsWith(']')) h = h.substring(1, h.length - 1);
  while (h.endsWith('.')) {
    h = h.substring(0, h.length - 1);
  }
  if (h.isEmpty) return true;
  if (h == 'localhost' ||
      h.endsWith('.localhost') ||
      h.endsWith('.local') ||
      h.endsWith('.internal') ||
      h.endsWith('.home.arpa') ||
      h == 'metadata.google.internal') {
    return true;
  }
  // Zahlenformen wie 2130706433, 0x7f000001, 0177.0.0.1 oder 127.1
  final numeric = RegExp(r'^(0x[0-9a-f]+|[0-9]+)(\.(0x[0-9a-f]+|[0-9]+))*$');
  if (numeric.hasMatch(h)) {
    final parts = h.split('.');
    final canonical = parts.length == 4 &&
        parts.every((p) =>
            RegExp(r'^[0-9]{1,3}$').hasMatch(p) && int.parse(p) <= 255);
    if (!canonical) return true;
    return isBlockedIp(h);
  }
  if (InternetAddress.tryParse(h) != null) return isBlockedIp(h);
  if (!h.contains('.')) return true; // einteilige LAN-Namen
  return false;
}

bool isAllowedUrl(Uri uri) {
  if (uri.scheme != 'http' && uri.scheme != 'https') return false;
  if (uri.userInfo.isNotEmpty) return false;
  if (uri.host.isEmpty) return false;
  return !isBlockedHost(uri.host);
}
