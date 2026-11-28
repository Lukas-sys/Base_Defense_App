# Hofküche

**Ernten. Einräumen. Verkaufen. Ausbauen.**

Hofküche ist ein 3D-Aufbauspiel fürs Handy (Hochformat). Du baust einen kleinen Hofladen auf,
der wie ein Supermarkt funktioniert, aber vom eigenen Hof beliefert wird: Gemüse ernten,
Regale auffüllen, kassieren, Geld auf Bodenfelder bringen. Ohne Werbung, ohne Kaufen,
ohne Pay-to-Win. (Arbeitstitel für später: „Hofmarkt“.)

> Das ist ein **spielbarer Prototyp** der Phasen 1 bis 3 der Roadmap (Hofladen, Hofmarkt, Ladenzeile).
> Die Einkaufsstraße folgt in einer späteren Phase. Kisten, Laternen und Deko sind fertige
> 3D-Modelle (siehe „Grafik“ unten), Figuren, Regale, Beete und Bodenfelder sind im Code gebaut.

## So wird gespielt

1. **Ernten:** Lauf durchs Beet. Die Gemüsekisten stapeln sich vor dir.
2. **Einräumen:** Stell dich in den **weißen Rahmen** vor dem passenden Regal.
   Die Ware wandert ins Regal.
3. **Verkaufen:** Kunden kommen von der Straße, holen sich ihre Einkaufsliste aus den Regalen
   und stellen sich an der **Kasse** an. Stell dich in den grünen Rahmen, dann bezahlen sie.
4. **Leere Regale kosten Geld:** Fehlt Ware, warten die Kunden davor und über dem Regal
   erscheint ein rotes Ausrufezeichen. Nach einer Weile lassen sie die Ware weg.
5. **Geld einsammeln:** Lauf über den Geldstapel neben der Kasse.
6. **Ausbauen:** Stell dich auf ein **Bezahlfeld** auf dem Boden. Das Geld fließt hinein,
   und wenn es voll ist, wird das Upgrade gebaut.

**Leben im Hof:** Sobald der erste Gärtner da ist, landen ab und zu **Krähen** in Beeten und Feld
und fressen reife Pflanzen. Lauf hin, dann fliegen sie weg (die Pflanzen wachsen einfach nach).
Der **Hofhund** läuft dir hinterher und verscheucht immer eine Krähe. Ab und zu hält ein
**Reisebus** an der Straße, und viele Gäste kommen auf einmal in den Hofladen.

Oben links steht das Ziel der Phase (zufrieden = alles bekommen, was auf der Liste stand):

- **Phase 1, Hofladen:** alle vier Gemüse-Regale bauen und 150 zufriedene Kunden bedienen.
- **Phase 2, Hofmarkt:** Danach erscheint rechts das Bezahlfeld für den Anbau. Es kommen ein
  Weizenfeld, eine Mühle (Weizen rein, Mehl raus), ein Hühnerstall (Weizen als Futter, Eier raus)
  und ein Kuhstall (Milch abholen) dazu, mit drei neuen Regalen. Ziel: alle sieben Regale und
  insgesamt 450 zufriedene Kunden.
- **Phase 3, Ladenzeile:** Links an der Straße öffnen eine **Bäckerei** (Mehl + Eier = Brot) und
  eine **Pizzeria** (Mehl + Tomaten + Milch = Pizza). Zutaten in den weißen Rahmen am Ofen legen,
  fertige Ware am grünen Rahmen abholen, in die **Theke** legen und im grünen **Verkauf**-Rahmen
  stehen: Die Leute auf dem Gehweg bekommen ihre Bestellung. Ab hier werden Mitarbeiter ab und zu
  müde und schlafen ein (Zzz). Lauf einfach zu ihnen, dann sind sie wieder wach.
  Ziel: beide Läden und 150 Kunden an der Theke.

### Was man freischalten kann

| Bezahlfeld | Wirkung | Stufen |
|---|---|---|
| Größerer Korb | Du trägst mehr (Personal auch etwas mehr) | 10 |
| Karotten / Kartoffeln / Salat | Neues Beet und neues Regal, teurere Ware | je 1 |
| Kassiererin | Kassiert, du musst nicht mehr an der Kasse stehen | 1 |
| Gartenhilfe | Gärtner, zweiter Gärtner, dann Erntemaschine. Räumen das leerste Regal auf, sind aber langsamer als du | 3 |
| Größere Regale | Mehr Platz pro Regal | 5 |
| Hofschild | Mehr Kundschaft und größere Einkaufslisten | 5 |
| Beete vergrößern | Mehr Reihen in allen Beeten | 3 |
| Bio-Qualität | Alles bringt 25 % mehr Geld pro Stufe | 8 |
| Hofhund | Läuft dir hinterher und verscheucht Krähen | 1 |
| Hofmarkt-Anbau | Phase 2: Anbau mit Mehl-Regal, Weizenfeld und Mühle | 1 |
| Hühnerstall / Kuhstall | Eier und Milch mit eigenem Regal | je 1 |
| Hofhelfer | Erntet Weizen und füttert Mühle und Hühner | 1 |
| Regal-Auffüller | Holt Mehl, Eier und Milch und räumt sie ein (langsam) | 2 |
| Mühle schneller / Mehr Tiere | Stationen arbeiten schneller | je 5 |
| Bäckerei / Pizzeria | Phase 3: Fachladen mit Ofen und Verkaufstheke zur Straße | je 1 |
| Verkäuferin / Verkäufer | Steht an der Theke und verkauft | je 1 |
| Bäcker / Pizzabäcker | Trägt die fertige Ware vom Ofen in die Theke (langsam) | je 1 |
| Lieferhelfer | Bringt Mehl, Eier, Milch und Tomaten zu dem Ofen, dem am meisten fehlt | 2 |
| Öfen schneller | Beide Öfen backen schneller | 4 |
| Straßenwerbung | Mehr Laufkundschaft an den Theken | 3 |

Neue Bezahlfelder erscheinen erst, wenn die vorherigen gekauft sind. Jedes neue Personal
kommt zusammen mit einer neuen Ware, die man erst wieder selbst ernten muss.

Der Spielstand wird automatisch gespeichert, und zwar sicher: erst in eine Zwischendatei, dann wird
die alte Version als Sicherung behalten. Wird die App mitten im Speichern beendet, lädt das Spiel
beim nächsten Start einfach die Sicherung. Spielstände der alten Pizzeria werden nicht übernommen,
der Hofladen beginnt frisch. Unten links gibt es einen **Neustart**-Knopf (zweimal tippen),
der den Spielstand löscht.

**Steuerung:**

- Handy: Finger irgendwo auf den Bildschirm legen und ziehen.
- PC: **W A S D** oder **Pfeiltasten**, oder mit gedrückter Maustaste ziehen.

---

## Weg 1: Spiel aufs Handy holen (am einfachsten, nichts installieren)

Bei jedem Hochladen auf GitHub baut GitHub das Spiel automatisch.

1. Öffne das Repository auf GitHub und klicke oben auf **Actions**.
2. Klicke auf den obersten Lauf mit grünem Haken („Spiel testen und bauen“).
3. Scrolle nach unten zu **Artifacts** und lade **Hofkueche-Android** herunter.
   (Am besten direkt am Handy im Browser, angemeldet bei GitHub.)
4. Die heruntergeladene Datei ist eine ZIP. Öffne sie, darin liegt `Hofkueche.apk`.
5. Tippe auf die APK. Android fragt, ob du Apps aus „unbekannten Quellen“ erlauben willst:
   das einmal für deinen Browser bzw. Dateimanager erlauben.
6. Installieren, fertig.

Für den PC gibt es dort genauso **Hofkueche-Windows** (ZIP mit `Hofkueche.exe`, einfach starten).

> Warum „unbekannte Quellen“? Die App kommt nicht aus dem Play Store, sondern direkt von dir.
> Das ist bei selbst gebauten Apps normal.

## Weg 2: Am PC mit Godot öffnen und selbst ändern

Das Spiel ist mit der **Godot Engine** gebaut. Godot ist kostenlos, Open Source und läuft
ohne Installation.

1. Lade **Godot 4.3** (die normale Version, *nicht* „.NET“) herunter:
   https://godotengine.org/download/archive/4.3-stable/
2. Lade dieses Projekt herunter: auf GitHub grüner Knopf **Code → Download ZIP**, und entpacken.
3. Godot starten → **Importieren** → die Datei `project.godot` im entpackten Ordner wählen →
   **Importieren & Bearbeiten**.
4. Oben rechts auf **▶** klicken (oder **F5**). Das Spiel startet.

Direkt aus Godot aufs Handy spielen geht auch, braucht aber einmalig Android-SDK und Java:
https://docs.godotengine.org/en/4.3/tutorials/export/exporting_for_android.html (englisch).
Bis dahin ist Weg 1 viel bequemer.

---

## Wie das Projekt aufgebaut ist

```
project.godot          Projekteinstellungen (Name, Hochformat, Android-tauglicher Renderer)
export_presets.cfg     Einstellungen zum Bauen für Android und Windows
scenes/main.tscn       Die Startszene (enthält nur das Hauptskript)
scripts/
  main.gd              Herz des Spiels: Hofladen, Upgrades, Kunden, Kasse, Speichern
  carrier.gd           Grundlage für alle Figuren, die Dinge tragen
  player.gd            Deine Spielfigur
  helper.gd            Personal: Gärtner, Kassiererin, Bäcker, Lieferhelfer ... (und das Einschlafen)
  field.gd             Beete (Gemüse wächst nach)
  shelf.gd             Regale im Hofladen
  shopper.gd           Kunden mit Einkaufsliste
  producer.gd          Mühle, Hühnerstall, Kuhstall
  specialty_shop.gd    Fachläden der Ladenzeile (Bäckerei, Pizzeria) mit Ofen und Theke
  street_customer.gd   Laufkundschaft an den Theken
  crow.gd, dog.gd      Krähen im Beet und der Hofhund
  money_pile.gd        Geldstapel
  pay_tile.gd          Bezahlfelder auf dem Boden
  pile.gd              Sichtbare Stapel
  balance_bot.gd       Testspieler für die Balance (--balance, --balance2 / --balance3 starten in Phase 2 / 3)
  hud.gd, joystick.gd  Anzeige und Touch-Steuerung
  util.gd              Helfer für die einfachen 3D-Formen
.github/workflows/     Automatischer Test und Bau auf GitHub
```

Alle Preise, Kosten und Stufen stehen gut lesbar oben in `scripts/main.gd` in der Tabelle
`UPGRADES` und bei `BASE_PRICE`. Dort kann man am einfachsten am Spielgefühl drehen.

**Selbsttest:** GitHub startet das Spiel bei jedem Hochladen im Zeitraffer ohne Bildschirm
(Option `--smoke`). Die Figur erntet Tomaten und räumt sie ein, dann werden alle Upgrades
gekauft, und das Personal muss selbstständig im Hofladen und an den Theken der Ladenzeile
verkaufen. Schlafende Mitarbeiter werden dabei geweckt. Außerdem wird
das sichere Speichern mit einem simulierten Abbruch geprüft. Klappt das nicht, ist der Lauf unter **Actions** rot.

## Updates aufs Handy

Bei jedem Hochladen veröffentlicht GitHub eine neue Version unter **Releases**
(APK, Spielpaket `hofkueche.pck` und `version.json`). Das Spiel fragt beim Start dort nach
und lädt neuere Spielpakete selbst (`scripts/boot.gd`). Dafür muss das Repo öffentlich sein.
Braucht eine Änderung ein neues APK (z. B. neue Android-Einstellungen oder neue `class_name`-Skripte),
die Zahl in `min_apk.txt` auf die neue Versionsnummer setzen: dann bietet das Spiel die Installation an.

## Grafik

Die fertigen 3D-Modelle stammen aus den kostenlosen **KayKit**-Paketen von Kay Lousberg
(Restaurant Bits, City Builder Bits, Furniture Bits), Lizenz **CC0** (frei nutzbar, auch kommerziell).
Sie liegen in `assets/kaykit/`. Der Workflow `.github/workflows/assets.yml` lädt sie bei Bedarf neu.

## Ideen für die nächsten Schritte

Die ganze Roadmap (Hofladen → Hofmarkt mit Tieren → Ladenzeile mit Bäckerei und Pizzeria →
Einkaufsstraße mit Mode → Marktplatz) steht im Projekt als „Hofmarkt Roadmap“. Als Nächstes:

- Erntefest, Kundentypen, Mitarbeiter-Eigenheiten, Katze im Laden
- Phase 4: Bienen, Kompost, Gold-Qualität, Schubkarre; Phase 5: Hofcafé mit Sitzplätzen
- Eigene Figuren-Modelle, Sound, Musik
