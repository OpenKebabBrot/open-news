import 'package:flutter_test/flutter_test.dart';
import 'package:news_app/net_safety.dart';

void main() {
  group('Adresssperre', () {
    test('sperrt private und interne IPv4-Adressen', () {
      for (final ip in [
        '0.0.0.0',
        '10.0.0.1',
        '10.255.255.255',
        '100.64.0.1',
        '127.0.0.1',
        '169.254.169.254',
        '172.16.0.1',
        '172.31.255.255',
        '192.168.1.1',
        '192.0.2.10',
        '198.18.0.1',
        '224.0.0.1',
        '255.255.255.255',
      ]) {
        expect(isBlockedIp(ip), isTrue, reason: ip);
      }
    });

    test('sperrt private IPv6-Adressen und IPv4-Mapping', () {
      for (final ip in [
        '::',
        '::1',
        'fc00::1',
        'fd12:3456::1',
        'fe80::1',
        'ff02::1',
        '::ffff:127.0.0.1',
        '::ffff:10.0.0.1',
        '2002:7f00:1::',
        '2001:db8::1',
        '::7f00:1',
        '::a00:1',
        '64:ff9b::7f00:1',
        '2001:0:4136:e378:8000:63bf:3fff:fdd2',
        'fec0::1',
        '100::1',
        '::ffff:0:0',
      ]) {
        expect(isBlockedIp(ip), isTrue, reason: ip);
      }
    });

    test('erlaubt öffentliche IPs', () {
      for (final ip in [
        '1.1.1.1',
        '8.8.8.8',
        '172.32.0.1',
        '192.169.0.1',
        '2606:4700:4700::1111',
      ]) {
        expect(isBlockedIp(ip), isFalse, reason: ip);
      }
    });

    test('sperrt interne Namen und verschleierte Zahlenformen', () {
      for (final host in [
        'localhost',
        'foo.localhost',
        'router.local',
        'metadata.google.internal',
        'intranet',
        '127.0.0.1',
        '127.1',
        '2130706433',
        '0x7f000001',
        '0177.0.0.1',
        '[::1]',
        '10.0.0.1.',
        '',
      ]) {
        expect(isBlockedHost(host), isTrue, reason: host);
      }
    });

    test('erlaubt öffentliche Namen', () {
      for (final host in ['www.tagesschau.de', 'example.com', '8.8.8.8', 'taz.de']) {
        expect(isBlockedHost(host), isFalse, reason: host);
      }
    });

    test('prüft URLs auf Schema, Zugangsdaten und Host', () {
      expect(isAllowedUrl(Uri.parse('https://example.com/a')), isTrue);
      expect(isAllowedUrl(Uri.parse('http://example.com/a')), isTrue);
      expect(isAllowedUrl(Uri.parse('http://127.0.0.1/a')), isFalse);
      expect(isAllowedUrl(Uri.parse('https://localhost/a')), isFalse);
      expect(isAllowedUrl(Uri.parse('https://[::1]/a')), isFalse);
      expect(isAllowedUrl(Uri.parse('ftp://example.com/a')), isFalse);
      expect(isAllowedUrl(Uri.parse('file:///etc/passwd')), isFalse);
      expect(isAllowedUrl(Uri.parse('https://user:pass@example.com/a')), isFalse);
    });
  });
}
