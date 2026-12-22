# Nachrichten (private News-App)

Eigene Flutter-App für Android (Pixel 9 Pro), rein privat. Kein Read-You-Fork,
kein GPL-Code übernommen, kein eigener Server.

## Funktionen (v0.2.0)

- Kategorien: Deutschland, Welt, Cybersecurity, KI & Tech, Finanzen, Krypto.
  Die Kategorie wird je Artikel bestimmt (`lib/categorize.dart`: Stichwörter in
  Titel, Feed-Rubrik und Teaser; ohne Treffer die Kategorie der Quelle).
- Bilder in Listen und Artikel: nur Adressen aus dem Feed, geladen über
  dieselbe Adresssperre und 5-MB-Grenze wie Feeds (kein `Image.network`),
  7 Tage lokal gecacht, bei Fehlern still ausgeblendet.
- Startseite „Top 10“ nach festen Regeln ohne KI (Aktualität, Mehrfachmeldung,
  Deutsch bevorzugt, max. 3 je Kategorie). Regel in der App unter
  „So wird gewählt“ erklärt.
- Volltext in der App: Feed-Volltext, tagesschau api2u-Detail-JSON oder
  Readability-artige Extraktion. Extraktion nur beim Öffnen eines Artikels.
- Keine Paywall-/Login-Umgehung: nicht lesbare Artikel werden als solche
  markiert und aus den Listen ausgeblendet.
- Fremdes HTML wird nur als Textblöcke angezeigt (kein JavaScript, keine
  eingebetteten Bilder im Text, keine Frames). Interne/private Adressen werden beim
  Laden gesperrt (IPv4/IPv6, localhost, `.local`/`.internal`, Zahlenformen,
  Redirects, DNS-Auflösung).
- Ausfallanzeige pro Quelle, lokaler Cache (Feeds und Volltext).
- tagesschau-Abruflimit: max. 55 Anfragen/Stunde (Sicherheitsabstand zu 60/h).
- UI Deutsch, hell/dunkel über Systemeinstellung.

## Quellen

Siehe `lib/sources.dart`. Deutsch: tagesschau (4 Ressorts), netzpolitik.org,
LobbyControl, BitcoinBlog.de, n-tv Wirtschaft, Cointelegraph Deutsch,
Kryptoszene.de, taz, nd, heise, Der Freitag, Correctiv.
Englisch ergänzend: The Conversation, The Verge, Krebs on Security,
Schneier on Security, DL News, Unchained. Kein Guardian (API-Key nötig),
kein Golem (Cookie-/JavaScript-Wand), keine Bild, kein Reddit.

## Bauen und testen

```bash
export JAVA_HOME=/home/cedrik/jdk17
export ANDROID_HOME=/home/cedrik/Android/sdk
export ANDROID_SDK_ROOT=$ANDROID_HOME
export PATH=$JAVA_HOME/bin:/home/cedrik/flutter/bin:$PATH
# Proxy-Variablen für Dart/Gradle lokal nicht nutzen (CA-Problem):
unset HTTPS_PROXY HTTP_PROXY https_proxy http_proxy

flutter analyze
flutter test
flutter build apk --release --target-platform android-arm64
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

APK: `build/app/outputs/flutter-apk/app-release.apk`
(release, mit Debug-Key signiert – nur privat installieren, nicht veröffentlichen).

Live-Volltexttest:

```bash
dart run tool/volltext_test.dart --out VOLLTEXT-TEST.md
```

Ergebnis: `VOLLTEXT-TEST.md`.
