# Volltext-Test je Quelle

**Lauf:** 2026-12-22T21:30:08.447848Z bis 2026-12-22T21:30:45.119932Z (UTC) · Dauer 36 s

**Methode:** Dasselbe Dart-Modul wie in der App (`lib/fulltext.dart`, `lib/extract.dart`, `lib/fetch.dart`). Je Quelle werden die neuesten 4 Feed-Einträge geladen (tagesschau: 3 pro Ressort). Volltext kommt bei den meisten Quellen aus `content:encoded`/`content`, bei tagesschau aus dem api2u-Detail-JSON, sonst per Readability-artiger Extraktion der Artikelseite. „Lesbar“ = mindestens 400 Zeichen Text, keine Paywall-/Login-Erkennung. Ausgeblendet/als nicht lesbar markiert werden Paywall, Login, HTTP 401/402/403/404/410 oder zu wenig Text.

**Wichtig:** Der Test prüft nur die ersten aktuellen Artikel je Quelle, keine Archivtiefe. Er misst Textlänge unseres Extraktors, nicht wie vollständig er inhaltlich ist.

## Übersicht

| Quelle | Sprache | Kategorien | Feed | getestet | lesbar | Zeichen (min/median/max) | Weg | Fehler |
|---|---|---|---|---|---|---|---|---|
| tagesschau | de | Deutschland | ok | 3 | 3 | 2824 / 4414 / 4777 | tagesschau | – |
| tagesschau | de | Welt | ok | 3 | 3 | 2459 / 2647 / 3186 | tagesschau | – |
| tagesschau | de | Welt | ok | 3 | 3 | 4553 / 4764 / 6517 | tagesschau | – |
| tagesschau | de | Finanzen | ok | 3 | 2 | 3564 / 3640 / 3640 | tagesschau | Kein lesbarer Volltext gefunden |
| netzpolitik.org | de | Deutschland, KI & Tech, Cybersecurity | ok | 4 | 4 | 4032 / 8189 / 10254 | feed | – |
| LobbyControl | de | Deutschland, Finanzen | ok | 4 | 4 | 1194 / 3940 / 4312 | feed | – |
| BitcoinBlog.de | de | Krypto | ok | 4 | 4 | 2084 / 9047 / 9702 | feed | – |
| taz | de | Deutschland, Welt | ok | 4 | 4 | 5056 / 13057 / 19543 | extraktion | – |
| nd | de | Deutschland, Welt | ok | 4 | 4 | 5686 / 8323 / 8586 | extraktion | – |
| heise online | de | KI & Tech, Cybersecurity | ok | 4 | 4 | 3159 / 8369 / 87706 | extraktion | – |
| Der Freitag | de | Deutschland, Welt | ok | 4 | 4 | 5963 / 22715 / 32919 | extraktion | – |
| Correctiv | de | Deutschland | ok | 4 | 4 | 3336 / 11061 / 11836 | extraktion | – |
| n-tv Wirtschaft | de | Finanzen | ok | 4 | 4 | 2476 / 3831 / 3999 | extraktion | – |
| Cointelegraph Deutsch | de | Krypto | ok | 4 | 4 | 4099 / 5725 / 11739 | extraktion | – |
| Kryptoszene.de | de | Krypto | ok | 4 | 4 | 4144 / 4659 / 4877 | extraktion | – |
| The Conversation | en | Welt, KI & Tech, Finanzen | ok | 4 | 4 | 5978 / 6256 / 6682 | feed | – |
| The Verge | en | KI & Tech | ok | 4 | 4 | 680 / 3150 / 5118 | feed | – |
| Krebs on Security | en | Cybersecurity | ok | 4 | 4 | 3908 / 12189 / 14320 | feed | – |
| Schneier on Security | en | Cybersecurity | ok | 4 | 4 | 534 / 1118 / 1251 | feed, extraktion | – |
| DL News | en | Krypto | ok | 4 | 4 | 2356 / 2602 / 2765 | feed | – |
| Unchained | en | Krypto | ok | 4 | 4 | 2646 / 3093 / 3161 | feed | – |

## Getestete Artikel je Quelle

### tagesschau (de) – Deutschland

Feed: https://www.tagesschau.de/inland/index~rss2.xml

- lesbar · 2824 Z. · via tagesschau · [Kosten für Pflege: Kommunen müssen weiter einspringen](https://www.tagesschau.de/inland/innenpolitik/bundesverfassungsgericht-elternunterhalt-100.html)
- lesbar · 4414 Z. · via tagesschau · [Syrische Mutter mit Kind hängt am Flughafen München fest](https://www.tagesschau.de/inland/innenpolitik/abschiebung-nach-syrien-mutter-und-tochter-am-flughafen-muenchen-100.html)
- lesbar · 4777 Z. · via tagesschau · [Absage an Prüfung von AfD-Verbotsverfahren: Kritik an Kanzler Merz](https://www.tagesschau.de/inland/innenpolitik/afd-verbotsverfahren-merz-kritik-100.html)

### tagesschau (de) – Welt

Feed: https://www.tagesschau.de/ausland/index~rss2.xml

- lesbar · 2647 Z. · via tagesschau · [US-Zentrale des Roten Kreuzes vor Verkauf an Trump-Stiftung?](https://www.tagesschau.de/ausland/amerika/zentrale-rotes-kreuz-usa-an-trump-stiftung-100.html)
- lesbar · 2459 Z. · via tagesschau · [Lotterie "El Gordo" versetzt spanische Stadt in Freudentaumel](https://www.tagesschau.de/ausland/europa/spanien-lotterie-elgordo-100.html)
- lesbar · 3186 Z. · via tagesschau · [Türkei: Hunderte Jahre Haft für Ekrem İmamoğlu gefordert](https://www.tagesschau.de/ausland/europa/tuerkei-prozess-imamoglu-plaedoyer-staatsanwaltschaft-100.html)

### tagesschau (de) – Welt

Feed: https://www.tagesschau.de/wissen/technologie/index~rss2.xml

- lesbar · 4553 Z. · via tagesschau · [Warum der Große Bär gerade besonders gut zu sehen ist](https://www.tagesschau.de/wissen/forschung/sternbilder-grosser-baer-100.html)
- lesbar · 4764 Z. · via tagesschau · [ESA-Mission: Wozu der neue Satellit "Biomass" gebraucht wird](https://www.tagesschau.de/wissen/forschung/esa-biomass-100.html)
- lesbar · 6517 Z. · via tagesschau · [Neutrinos: "Geisterteilchen" auf der genauesten Waage der Welt](https://www.tagesschau.de/wissen/forschung/geisterteilchen-neutrinos-100.html)

### tagesschau (de) – Finanzen

Feed: https://www.tagesschau.de/wirtschaft/index~rss2.xml

- nicht lesbar · 0 Z. · via - · Kein lesbarer Volltext gefunden · [Wirtschaft vor acht vom 22.12.2026](https://www.tagesschau.de/video/video-1705728.html)
- lesbar · 3640 Z. · via tagesschau · [Marktbericht: Weihnachtsrally am Aktienmarkt](https://www.tagesschau.de/wirtschaft/finanzen/marktberichte/boerse-dow-dax-100.html)
- lesbar · 3564 Z. · via tagesschau · [US-Exportkontrollen sollen auch Europäer treffen](https://www.tagesschau.de/wirtschaft/finanzen/us-exportkontrollen-asml-zeiss-100.html)

### netzpolitik.org (de) – Deutschland, KI & Tech, Cybersecurity

Feed: https://netzpolitik.org/feed/

- lesbar · 8189 Z. · via feed · [So funktioniert die Elektrofessel: Polizeieinsatz wegen Akkuproblem](https://netzpolitik.org/2026/so-funktioniert-die-elektrofessel-polizeieinsatz-wegen-akkuproblem/)
- lesbar · 4032 Z. · via feed · [Kritik an Vorratsdatenspeicherung: Drei Monate auf Vorrat – aber ohne Begründung](https://netzpolitik.org/2026/kritik-an-vorratsdatenspeicherung-drei-monate-auf-vorrat-aber-ohne-begruendung/)
- lesbar · 10254 Z. · via feed · [Ausweispflicht für App-Entwickler: 2027 macht Google es schwerer, selbstbestimmt Software…](https://netzpolitik.org/2026/ausweispflicht-fuer-app-entwickler-2027-macht-google-es-schwerer-selbstbestimmt-software-zu-installieren/)
- lesbar · 7693 Z. · via feed · [Predator-Skandal: Trojaner-Hersteller bringt griechische Regierung in Bedrängnis](https://netzpolitik.org/2026/predator-skandal-trojaner-hersteller-bringt-griechische-regierung-in-bedraengnis/)

### LobbyControl (de) – Deutschland, Finanzen

Feed: https://www.lobbycontrol.de/feed/

- lesbar · 1194 Z. · via feed · [Maut-Prozess gegen Andreas Scheuer: Ein Zeichen gegen die Konsequenzlosigkeit](https://www.lobbycontrol.de/pressemitteilung/maut-prozess-gegen-andreas-scheuer-ein-zeichen-gegen-die-konsequenzlosigkeit-128204/)
- lesbar · 4312 Z. · via feed · [Rücknahme des Verbrenner-Aus: Vorfahrt für die deutsche Autolobby](https://www.lobbycontrol.de/pressemitteilung/ruecknahme-des-verbrenner-aus-vorfahrt-fuer-die-deutsche-autolobby-128072/)
- lesbar · 1871 Z. · via feed · [Karoline Herfurth vergibt „brennenden Öltropfen“ an Auto-und Verbrennerlobby](https://www.lobbycontrol.de/lobbyismus-und-klima/karoline-herfurth-vergibt-brennenden-oeltropfen-an-auto-und-verbrennerlobby-128049/)
- lesbar · 3940 Z. · via feed · [Wie Amazon mit Lobbymacht Einfluss nimmt](https://www.lobbycontrol.de/macht-der-digitalkonzerne/wie-amazon-mit-lobbymacht-einfluss-nimmt-127997/)

### BitcoinBlog.de (de) – Krypto

Feed: https://bitcoinblog.de/feed/

- lesbar · 2084 Z. · via feed · [It Was Beautiful](https://bitcoinblog.de/2025/06/30/it-was-beautiful/)
- lesbar · 2191 Z. · via feed · [Schön war’s](https://bitcoinblog.de/2025/06/30/schoen-wars/)
- lesbar · 9047 Z. · via feed · [Bitcoin is a New Store of Value. Now What?](https://bitcoinblog.de/2025/06/27/bitcoin-is-a-new-store-of-value-now-what/)
- lesbar · 9702 Z. · via feed · [Bitcoin ist ein neuer Wertspeicher. Und nun?](https://bitcoinblog.de/2025/06/27/bitcoin-ist-ein-neuer-wertspeicher-und-nun/)

### taz (de) – Deutschland, Welt

Feed: https://taz.de/!p4608;rss/

- lesbar · 19543 Z. · via extraktion · [Marienverehrung: Heilige Bitch Gottes](https://taz.de/Marienverehrung/!6240424/)
- lesbar · 13057 Z. · via extraktion · [Nachhaltigkeit in der Spielwarenbranche: Knallharter Markt statt magischer Maschine](https://taz.de/Nachhaltigkeit-in-der-Spielwarenbranche/!6239121/)
- lesbar · 5638 Z. · via extraktion · [Friedrich Merz gegen AfD-Verbot: Wahnsinnig ermüdend](https://taz.de/Friedrich-Merz-gegen-AfD-Verbot/!6235428/)
- lesbar · 5056 Z. · via extraktion · [Streit um AfD-Verbotsverfahren: Was jetzt noch zu prüfen bleibt](https://taz.de/Streit-um-AfD-Verbotsverfahren/!6240709/)

### nd (de) – Deutschland, Welt

Feed: https://www.nd-aktuell.de/rss/aktuell.php

- lesbar · 5686 Z. · via extraktion · [Uno | Catherine Polland: Eine Verwalterin für die Welt](https://www.nd-aktuell.de/artikel/1204766.uno-catherine-polland-eine-verwalterin-fuer-die-welt.html)
- lesbar · 8586 Z. · via extraktion · [Wohnen | »Rigaer 94«: Selbst Anwälte müssen draußen bleiben](https://www.nd-aktuell.de/artikel/1204765.wohnen-rigaer-selbst-anwaelte-muessen-draussen-bleiben.html)
- lesbar · 7922 Z. · via extraktion · [Kunst | Donald Judd: Skulpturen und Schinkenhäger](https://www.nd-aktuell.de/artikel/1204764.kunst-donald-judd-skulpturen-und-schinkenhaeger.html)
- lesbar · 8323 Z. · via extraktion · [Zapatisten | Mexiko: »Wir suchen, bis wir sie finden«](https://www.nd-aktuell.de/artikel/1204762.zapatisten-mexiko-wir-suchen-bis-wir-sie-finden.html)

### heise online (de) – KI & Tech, Cybersecurity

Feed: https://www.heise.de/rss/heise-atom.xml

- lesbar · 5464 Z. · via extraktion · [Österreich reguliert KI – mit vielen Behörden](https://www.heise.de/news/Oesterreich-reguliert-KI-mit-vielen-Behoerden-11569030.html?wt_mc=rss.red.ho.ho.atom.beitrag.beitrag)
- lesbar · 87706 Z. · via extraktion · [Top 5: Das beste selbstreinigende Katzenklo im Test – mit Geruchsminderung & App](https://www.heise.de/bestenlisten/testsieger/top-5-das-beste-selbstreinigende-katzenklo-im-test-mit-geruchsminderung-und-app/bbcjzsc?wt_mc=rss.red.ho.ho.atom.beitrag.beitrag)
- lesbar · 8369 Z. · via extraktion · [Fruchtfliegen: 30 Aminosäuren lenken Enzymkomplex zu Entwicklungsgenen](https://www.heise.de/news/Fruchtfliegen-30-Aminosaeuren-lenken-Enzymkomplex-zu-Entwicklungsgenen-11567396.html?wt_mc=rss.red.ho.ho.atom.beitrag.beitrag)
- lesbar · 3159 Z. · via extraktion · [„Zelda“-Film: Nintendo zeigt ersten Trailer mit Link, Zelda und Ganondorf](https://www.heise.de/news/Erster-Trailer-zum-Zelda-Film-So-sehen-Link-Zelda-und-Ganondorf-aus-11569981.html?wt_mc=rss.red.ho.ho.atom.beitrag.beitrag)

### Der Freitag (de) – Deutschland, Welt

Feed: https://www.freitag.de/feed

- lesbar · 22715 Z. · via extraktion · [AfD in Sachsen-Anhalt: Warum Ulrich Siegmund schon an der Regierungsrealität scheitert](https://www.freitag.de/autoren/michael-bartsch/sachsen-anhalt-warum-ulrich-siegmund-schon-an-der-regierungsrealitaet-scheitert)
- lesbar · 5963 Z. · via extraktion · [Die Huthis warnen Saudi-Arabien vor bisher „unvorstellbaren Angriffen“](https://www.freitag.de/autoren/the-observer/die-huthis-warnen-saudi-arabien-vor-bisher-unvorstellbaren-angriffen)
- lesbar · 12935 Z. · via extraktion · [AfD verbieten? Ein neues Buch argumentiert deutlich dafür. Nur das Ende ist nicht bedacht](https://www.freitag.de/autoren/wolfgang-michal/afd-verbieten-neues-buch-von-peter-unfried-argumentiert-dafuer)
- lesbar · 32919 Z. · via extraktion · [Ferat Koçak über Issa Remmo: „Ich dachte: Wenn hier Kameras sind, bin ich am Arsch“](https://www.freitag.de/autoren/can-tim-akinci/ferat-kocak-erstes-interview-nach-der-remmo-affaere-scheissegal-wer-regiert)

### Correctiv (de) – Deutschland

Feed: https://correctiv.org/feed/

- lesbar · 11836 Z. · via extraktion · [Per Dekret geschmückt: Wie Autokraten und Populisten den Dezember für sich beanspruchen](https://correctiv.org/aktuelles/international/2026/12/22/per-dekret-geschmueckt-wie-autokraten-und-populisten-den-dezember-fuer-sich-beanspruchen/)
- lesbar · 11061 Z. · via extraktion · [Verboten und trotzdem online: TikTok spielt massenhaft Betrugsanzeigen aus](https://correctiv.org/aktuelles/kuenstliche-intelligenz/2026/12/22/verboten-und-trotzdem-online-tiktok-spielt-massenhaft-betrugsanzeigen-aus/)
- lesbar · 3336 Z. · via extraktion · [Machtwechsel in Sachsen-Anhalt: CORRECTIV schaut genau hin](https://correctiv.org/in-eigener-sache/2026/12/21/machtwechsel-in-sachsen-anhalt-correctiv-schaut-genau-hin/)
- lesbar · 9658 Z. · via extraktion · [PingTok-Trend: Auf TikTok filmen sich Jugendliche im Drogenrausch](https://correctiv.org/aktuelles/salon5/2026/12/21/pingtok-trend-jugendliche-filmen-sich-auf-tiktok-im-drogenrausch/)

### n-tv Wirtschaft (de) – Finanzen

Feed: https://www.n-tv.de/wirtschaft/rss

- lesbar · 2665 Z. · via extraktion · [Nach Wirbel um CEO Jensen Huang: Ratingagentur S&P stuft Nvidias Kreditwürdigkeit herab](https://www.n-tv.de/wirtschaft/Ratingagentur-S-P-stuft-Nvidias-Kreditwuerdigkeit-herab-id31673524.html)
- lesbar · 3831 Z. · via extraktion · [Mensch zur Sicherheit an Bord: Behörde erlaubt Audi autonome Autobahn-Testfahrten](https://www.n-tv.de/wirtschaft/Behoerde-erlaubt-Audi-autonome-Autobahn-Testfahrten-id31672809.html)
- lesbar · 3999 Z. · via extraktion · [Nur für Besserverdienende?: Arbeitsmarktforscher lobt Aktivrente - DIW bleibt skeptisch](https://www.n-tv.de/wirtschaft/Arbeitsmarktforscher-lobt-Aktivrente-DIW-bleibt-skeptisch-id31672542.html)
- lesbar · 2476 Z. · via extraktion · [Gewerkschafter fürchten Sparkurs: Ex-Lufthansa-Manager soll offenbar Chef-Aufseher der Ba…](https://www.n-tv.de/wirtschaft/Ex-Lufthansa-Manager-soll-offenbar-Chef-Aufseher-der-Bahn-werden-id31672531.html)

### Cointelegraph Deutsch (de) – Krypto

Feed: https://de.cointelegraph.com/rss

- lesbar · 4099 Z. · via extraktion · [Nomuras Krypto-Handelsstopp schickt Mitarbeiter auf den Padelplatz: Bericht](https://cointelegraph.de/news/nomuras-crypto-trading-freeze-sends-staff-padel-courts-report?utm_source=rss_feed&utm_medium=rss&utm_campaign=rss_partner_inbound)
- lesbar · 11739 Z. · via extraktion · [Gespräche über Verkauf von CoinDesk tauchen drei Jahre nach Übernahme durch Bullish auf](https://cointelegraph.de/news/coindesk-sale-talk-surfaces-3-years-after-bullish-takeover?utm_source=rss_feed&utm_medium=rss&utm_campaign=rss_partner_inbound)
- lesbar · 4552 Z. · via extraktion · [VanEck tritt vor Inkrafttreten des GENIUS Act in den Wettbewerb um Stablecoin-Reserven ein](https://cointelegraph.de/news/vaneck-tokenized-money-market-fund-stablecoin-genius-act?utm_source=rss_feed&utm_medium=rss&utm_campaign=rss_partner_inbound)
- lesbar · 5725 Z. · via extraktion · [Das geschah heute in der Kryptowelt](https://cointelegraph.de/news/what-happened-in-crypto-today?utm_source=rss_feed&utm_medium=rss&utm_campaign=rss_partner_inbound)

### Kryptoszene.de (de) – Krypto

Feed: https://kryptoszene.de/feed/

- lesbar · 4659 Z. · via extraktion · [Block zahlt 964,4 Millionen Dollar: Was das Abkommen mit den US-Staatsanwälten vorsieht](https://kryptoszene.de/news/block-doj-dpa-kryptoszene-wp/)
- lesbar · 4877 Z. · via extraktion · [Nach HTX: EU verhängt Transaktionsverbot gegen zweite große Offshore-Börse KuCoin](https://kryptoszene.de/news/nach-htx-eu-verhaengt-transaktionsverbot-gegen-zweite-grosse-offshore-boerse-kucoin/)
- lesbar · 4144 Z. · via extraktion · [Coinbase trennt sich nach Datenschutzvorfall vom KYC-Dienstleister AU10TIX](https://kryptoszene.de/news/coinbase-trennt-sich-nach-datenschutzvorfall-vom-kyc-dienstleister-au10tix/)
- lesbar · 4431 Z. · via extraktion · [Tether beendet USD₮-Unterstützung auf Tezos und Kava](https://kryptoszene.de/news/tether-usdt-tezos-kava-eingestellt/)

### The Conversation (en) – Welt, KI & Tech, Finanzen

Feed: https://theconversation.com/articles.atom

- lesbar · 5978 Z. · via feed · [NZ neighbourhoods are getting hotter. Planners must make room for trees and wildlife](https://theconversation.com/nz-neighbourhoods-are-getting-hotter-planners-must-make-room-for-trees-and-wildlife-298344)
- lesbar · 6682 Z. · via feed · [NZ report card 2026: how the country fared in 30 key global and domestic rankings](https://theconversation.com/nz-report-card-2026-how-the-country-fared-in-30-key-global-and-domestic-rankings-297045)
- lesbar · 6092 Z. · via feed · [Sam Neill and Taika Waititi cut their teeth in theatre. Without volunteer archivists, we’…](https://theconversation.com/sam-neill-and-taika-waititi-cut-their-teeth-in-theatre-without-volunteer-archivists-wed-never-know-298346)
- lesbar · 6256 Z. · via feed · [‘Dune: Part Three’ imagines a world that banned thinking machines](https://theconversation.com/dune-part-three-imagines-a-world-that-banned-thinking-machines-297626)

### The Verge (en) – KI & Tech

Feed: https://www.theverge.com/rss/index.xml

- lesbar · 682 Z. · via feed · [Mathematicians challenge OpenAI to show its receipts](https://www.theverge.com/ai-artificial-intelligence/1061344/mathematicians-challenge-openai-to-show-receipts-millennium-prize)
- lesbar · 680 Z. · via feed · [Xbox service is ‘back to normal’ after this morning’s outage](https://www.theverge.com/games/1060896/xbox-live-down-outage-sign-in-issues)
- lesbar · 3150 Z. · via feed · [Steam’s Winter Sale is a great chance to grab some of our favorite games of 2026](https://www.theverge.com/gadgets/1060604/steam-winter-sale-2026-pc-game-deals-shark-chillpill-fan-sale)
- lesbar · 5118 Z. · via feed · [Amazon is now knocking more than 80 percent off select streaming services](https://www.theverge.com/gadgets/1059690/amazon-prime-video-digital-deals-week-2026-amc-crunchyroll-starz-deal-sale)

### Krebs on Security (en) – Cybersecurity

Feed: https://krebsonsecurity.com/feed/

- lesbar · 14320 Z. · via feed · [Alleged ShinyHunters Members Indicted as Murder-for-Hire Details Emerge](https://krebsonsecurity.com/2026/12/alleged-shinyhunters-members-indicted-as-murder-for-hire-details-emerge/)
- lesbar · 12189 Z. · via feed · [AI Attack Tools are Making Margin Calls on Tech Debt](https://krebsonsecurity.com/2026/12/ai-attack-tools-are-making-margin-calls-on-tech-debt/)
- lesbar · 10889 Z. · via feed · [Sanctioned Exchange Cryptomus Rebrands, Embraces Botnet Model](https://krebsonsecurity.com/2026/12/sanctioned-exchange-cryptomus-rebrands-embraces-botnet-model/)
- lesbar · 3908 Z. · via feed · [Microsoft Patches 1,300+ Flaws, Warns of Exchange Zero-Day](https://krebsonsecurity.com/2026/12/microsoft-patches-1300-flaws-warns-of-exchange-zero-day/)

### Schneier on Security (en) – Cybersecurity

Feed: https://www.schneier.com/feed/atom/

- lesbar · 1251 Z. · via feed · [Meta Spies on Muse Conversations](https://www.schneier.com/blog/archives/2026/12/meta-spies-on-muse-conversations.html)
- lesbar · 534 Z. · via extraktion · [Friday Squid Blogging: Two Hours of Squid](https://www.schneier.com/blog/archives/2026/12/friday-squid-blogging-two-hours-of-squid.html)
- lesbar · 590 Z. · via feed · [AI Used to Recover Shredded Documents](https://www.schneier.com/blog/archives/2026/12/ai-used-to-recover-shredded-documents.html)
- lesbar · 1118 Z. · via feed · [New Cryptanalytic Results Against ECC](https://www.schneier.com/blog/archives/2026/12/new-cryptanalytic-results-against-ecc.html)

### DL News (en) – Krypto

Feed: https://www.dlnews.com/arc/outboundfeeds/rss/

- lesbar · 2394 Z. · via feed · [Cash App linked 47% of peer-to-peer Bitcoin volume to flagged users](https://www.dlnews.com/articles/regulation/cash-app-linked-47percent-of-bitcoin-p2p-volume-to-flagged-users/)
- lesbar · 2356 Z. · via feed · [Ethereum developers back quantum-resistant wallet upgrades](https://www.dlnews.com/articles/defi/ethereum-developers-back-quantum-resistant-wallet-upgrades/)
- lesbar · 2765 Z. · via feed · [WisdomTree gets SEC staff no-action letter for tokenized ETF](https://www.dlnews.com/articles/regulation/wisdomtree-gets-sec-staff-no-action-letter-for-tokenized-etf/)
- lesbar · 2602 Z. · via feed · [OCC opens stablecoin licensing under Genius Act](https://www.dlnews.com/articles/regulation/occ-opens-stablecoin-licensing-under-genius-act/)

### Unchained (en) – Krypto

Feed: https://unchainedcrypto.com/feed/

- lesbar · 3093 Z. · via feed · [Samson Mow Says Bitcoin’s Quantum Fight Could Lead to a Rival Activation Client, as in 20…](https://unchainedcrypto.com/samson-mow-says-bitcoins-quantum-fight-could-lead-to-a-rival-activation-client-as-in-2017/)
- lesbar · 2989 Z. · via feed · [BNY, Coinbase Join Bitmine Alliance to Ready Ethereum Validators for Quantum-Safe Keys](https://unchainedcrypto.com/bny-coinbase-join-bitmine-alliance-to-ready-ethereum-validators-for-quantum-safe-keys/)
- lesbar · 3161 Z. · via feed · [Austin Campbell Says His Firm Has Dropped Claude Over Financial-Crime Refusals](https://unchainedcrypto.com/austin-campbell-says-his-firm-has-dropped-claude-over-financial-crime-refusals/)
- lesbar · 2646 Z. · via feed · [Circle Backs Crypto, Stock and Commodity Derivatives on Arc With $300 Million Commitment](https://unchainedcrypto.com/circle-backs-crypto-stock-and-commodity-derivatives-on-arc-with-300-million-commitment/)

## Abdeckung je Kategorie (deutsch vs. englisch)

| Kategorie | Quellen (de) | Quellen (en) | lesbare Artikel (de) | lesbare Artikel (en) |
|---|---|---|---|---|
| Deutschland | tagesschau, netzpolitik.org, LobbyControl, taz, nd, Der Freitag, Correctiv |  | 27 | 0 |
| Welt | tagesschau, taz, nd, Der Freitag | The Conversation | 18 | 4 |
| Cybersecurity | netzpolitik.org, heise online | Krebs on Security, Schneier on Security | 8 | 8 |
| KI & Tech | netzpolitik.org, heise online | The Conversation, The Verge | 8 | 8 |
| Finanzen | tagesschau, LobbyControl, n-tv Wirtschaft | The Conversation | 10 | 4 |
| Krypto | BitcoinBlog.de, Cointelegraph Deutsch, Kryptoszene.de | DL News, Unchained | 12 | 8 |

Hinweis: Quelle kann in mehreren Kategorien zählen. Deutsch ist Hauptsprache; englische Quellen ergänzen Lücken. Die Tabelle zeigt die Rückfall-Kategorien der Quellen; die tatsächliche Kategorie wird je Artikel bestimmt (`lib/categorize.dart`).

## Geprüft und nicht aufgenommen (Stand 2026-12-22)

- **BTC-ECHO** (`btc-echo.de/feed/`): Text wird geladen, aber die Extraktion nimmt Teaser fremder Artikel mit auf, und eine Pro-Paywall lässt sich so nicht sicher erkennen. Daher nicht aufgenommen.
- **Coin-Update** (`coin-update.de/feed`): Volltext im Feed lesbar, aber der Feed ist veraltet (neuester Eintrag 2026-09-30).
- **Handelsblatt**: Paywall, keine Umgehung.
- **Deutschlandfunk Wirtschaft, Finanztip, bitcoin-2go, Finanzfluss, Verbraucherzentrale**: unter den getesteten Adressen kein RSS-Feed (HTTP 404 bzw. HTML statt Feed).
- **n-tv Wirtschaft**: lesbar (8 von 8 weiteren Stichproben), allerdings hängt die Extraktion die Themen-Schlagwortzeile als letzten Absatz an.

