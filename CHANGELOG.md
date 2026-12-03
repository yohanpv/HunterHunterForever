# Changelog

## 0.1.2-fr1 (version modifiée)

- Compatibilité avec les API du client Forever : `C_PetInfo` (loyauté, points de dressage, nourriture), `C_SpellBook` (grimoire du familier), `C_UnitAuras` (Connaissance des bêtes), sacs sans `ContainerFrame_Update`
- Événements `CRAFT_SHOW` et `CRAFT_UPDATE` enregistrés sans erreur sur Forever
- Fiche du familier fonctionnelle sans `GetPetHappiness`
- Initialisation des SavedVariables corrigée (`petOrigins` manquant)
- Fiche « bête sauvage » masquée pour les familiers de joueurs
- Fiches familier et cible contraintes à l'écran
- Valeurs secrètes du client Forever : plus d'erreur, affichage `-` à la place
- Protections préventives : booléens secrets, auras en combat, événements de sort, GUID
- Descriptions des techniques reprises du client via `C_Spell.GetSpellDescription`
- Compatibilité EllesmereUI (`EllesmereUIUnitFrames_Pet`)
- Nouvelle option : avertissement en combat si le pistage ne correspond pas à la cible (talent Pistage amélioré requis), avec raccourci clavier configurable pour lancer le bon pistage
- Nouvelle option : ne pas afficher les fenêtres du familier et des bêtes sauvages en combat
- Fiche du familier : affichée au survol et refermée quand la souris quitte le cadre, les barres et la fiche ; épinglée au clic
- Localisation française complète
- Détails : `docs/CORRECTIFS_FOREVER_FR.md` (anglais : `docs/FOREVER_FIXES.md`)

## 0.1.2

- Forever-Menüinitialisierung und Wildtier-Mouseover korrigiert

## 0.1.1

- Forever-Datenbankabdeckung und Quellenvalidierung erweitert
- Alle 103 Forever-Fähigkeitsränge einschließlich 33 ausdrücklich quellloser Ränge werden generiert und validiert
- Mindeststufen und Trainingskosten aller Wildränge direkt aus Petopia Forever übernommen; Trainerwerte auf Forever-Ränge korrigiert

## 0.1.0

- Eigenständigen Port für WoW Forever (Interface 16001) erstellt
- Getrennte SavedVariables und eigene Addon-/Medienpfade eingerichtet
- Pet-, Wildtier-, Hilfe-, Optionen-, Minimap- und Munitionsfunktionen übernommen
- Petopia-Forever-Katalog mit 432 Tierquellen, 23 Wildfähigkeiten und 70 belegten Rängen erzeugt
- Neue Forever-Fähigkeiten wie Zerfleischen, Staubwolke, Kneifen, Wilder Riss, Prankenhieb, Sehnenriss und Netz ergänzt
- Lavaatem mit beiden bestätigten, derzeit quelllosen Rängen sichtbar gehalten
- Forever-Datenebene für alle 375 eindeutigen Katalog-NPCs ergänzt; 34 neue Forever-NPCs werden ohne geschätzte Futter- oder Tempowerte angelegt
- Fähigkeitsränge gemeinsamer Classic-NPCs werden mit Petopia-Forever-Daten überschrieben
- TBC-exklusive Familien und Gebiete aus der Laufzeitdatenbank entfernt; Eulen zu Greifvögeln normalisiert
- Verifizierte Forever-MapIDs 2482, 2521, 2524, 2548 und 2652 ergänzt
- Bestätigte QuestieDB-Eingänge für Ruins of Lordaeron und Excavation Site: Wetlands ergänzt
- Globale Item-API-Aliase durch lokale Forever-kompatible Wrapper ersetzt
- Optionale QuestieDB-Forever-Anbindung ersetzt alte Spawnpunkte für exakt passende Hauptgebiete und ergänzt neue NPCs ohne unsichere Untergebietstransformation
- Forever-Einzelrückgabe von `UnitCreatureType` unterstützt und Zielrahmen-Hover auf verschachtelte Forever-Frames erweitert
- `/hhfdiag` erfasst Build, Klasse, zentrale Frames und HunterHunter-Laufzeitfehler
- Vollständige Forever-UI-Analyse und reproduzierbarer Medienpfad-/TGA-Test dokumentiert
- Lokalisierung und SavedVariables werden nach vollständigem Dateiaufbau explizit und idempotent initialisiert; leere Menübeschriftungen behoben
- Wildtierfenster öffnet zusätzlich beim Welt-Mouseover des bereits anvisierten Ziels
- Forever-Hoverstatus in ein Modulobjekt verschoben, damit der Lua-5.1-Hauptchunk unter der 200-Locals-Grenze bleibt
- Bestehende bestätigte Classic-Kartenmarker für gemeinsame NPCs übernommen
- Keine geschätzten Marker für neue Forever-NPCs oder -Gebiete

## 1.3.3

- Entwicklungsstand nach Veröffentlichung von 1.3.2 begonnen
- Ersthinweise für diesen Entwicklungsstand einmalig erneut aktiviert
- Das über das Petfenster geöffnete HunterHunter-Menü erscheint mit Abstand rechts neben dem Mouseover
- Ausgerüstete, für die Spieler-Stufe veraltete Pfeile oder Kugeln lassen den passenden Köcher gelb pulsieren und zeigen eine Mouseover-Warnung
- Neue Option zum Ein- und Ausschalten der Warnung für bessere Munition
- Schwächere Munitionsstapel im Inventar pulsieren gelb und können laut HunterHunter-Tooltip per Linksklick ausgerüstet werden
- Munitionswarnungen vergleichen die erforderliche Munitionsstufe direkt mit der aktuellen Charakterstufe
- Inventarmarkierungen und HunterHunter-Tooltip funktionieren auch in Bagnon statt nur in Blizzard-Taschen
- Alle veralteten Pfeil- und Kugelstapel werden unabhängig von der aktuell ausgerüsteten Munitionsart markiert
- Anniversary-kompatible Pfeil-, Kugel- und Köchererkennung ohne fehlerhafte numerische `GetItemFamily`-Aufrufe
- Leere Bagnon-Slots werden ohne ungültigen `GetItemInfo(nil)`-Aufruf übersprungen
- Inventarstapel pulsieren nur bei geringerer Stärke als die ausgerüstete Munition; gleichwertige Stapel und aktuelle Köcher bleiben ruhig
- Bagnon-Tooltip zeigt den HunterHunter-Rechtsklickhinweis; nach dem ersten Mouseover bleibt schwächere Munition statisch gelb statt weiter zu pulsieren
- Bagnons numerisch indizierte Buttonliste wird korrekt über ihre Frame-Werte statt über die Indexschlüssel verarbeitet

## 1.3.2

- Neue Wildtierfähigkeiten-Bibliothek mit klickbaren Fähigkeitssymbolen und Rängen
- Bibliothek mit Bedienhinweis, einmaligem Puls am ersten Symbol und ausgeschriebenen Rangbezeichnungen ergänzt
- Quellenansicht hierarchisch nach Kontinent, Gebiet und Tier gegliedert; gewähltes Gebiet wird für den späteren Kartenhandler übergeben
- Tierklick öffnet direkt die passende Gebietskarte und markiert alle bestätigten pfQuest-Fundorte mit HunterHunter-Pins
- 9.794 validierte Outdoor-Spawnpunkte für 308 Bibliotheks-NPCs auf den verifizierten Classic-Anniversary-Karten
- Kleine, gelb umrandete Spawnmarkierungen; HunterHunter bleibt während der Kartenansicht geöffnet hinter der Weltkarte
- Instanztiere öffnen die passende Außenkarte und markieren den bestätigten Eingang des Dungeons oder Raids
- Instanzeingänge verwenden einen deutlich größeren Marker auf der speziellen Dungeon-Eingangsebene
- Instanzmarker liegen vor anderen Kartenpins; Rechtsklick auf ein Fähigkeitsicon öffnet die Bibliothek mit dieser Fähigkeit
- Pet- und Wildtier-Mouseover bleiben beim Wechsel in die Fähigkeiten-Bibliothek sichtbar
- Rechtsklick-Hinweis im Fähigkeitstooltip direkt unter dem SHIFT-Hinweis mit Trennlinie angeordnet
- Menüpunkt in Wildtierkatalog umbenannt und Tooltip-Hinweise durch eine echte dünne Linie getrennt
- HunterHunter-Markierungen werden beim Schließen der Weltkarte vollständig entfernt
- Kartenwechsel nach vollständiger WorldMap-Initialisierung verzögert, damit immer das gewählte Gebiet statt der aktuellen Karte geöffnet wird
- Ausgewählte Hauptfähigkeit in der Bibliothek mit einem dezenten goldenen Rahmen markiert
- Auswahlrahmen der Hauptfähigkeit deutlich über das Symbol hinaus vergrößert
- Auswahlrahmen auf die volle WoW-Actionbutton-Ringgröße erweitert
- Auswahlrahmen minimal vergrößert; fremde Blizzard-Panels schließen das Petfenster, HunterHunter selbst lässt es zum Vergleichen angeheftet
- Vollständige Petopia-Quellenliste mit 450 Tierquellen für 77 belegte Fähigkeitsränge
- Alle Tiernamen sind als Vorbereitung für die spätere Tier-, Gebiets- und Kartenansicht klickbar
- Bestätigte quelllose Ränge Sturmangriff 4 sowie Aufspießen 5 und 6 bleiben sichtbar
- Petopia-Daten werden nach Pflichtfeldern, zulässigen Familien, Eindeutigkeit und Konflikten mit der HunterHunter-Datenbank geprüft

## 1.3.1

- Erweiterte Pet-Hilfe mit sieben bebilderten Seiten zu Training, Wildfähigkeiten, Rängen, Loyalität und dem Limit von vier aktiven Fähigkeiten
- Neue Jäger-Hilfeseite mit Weiß-Gelb-Rot-Vergleich für die Munitionswarnung
- Konfigurierbare gelbe und rote Munitionsgrenzen; Standardwerte 1000 und 200
- Optionen für Lernmeldungen, Pet-Erfahrungs-/Loyalitätsbalken und pulsierende Ersthinweise
- Gelbe Ersthinweise führen zu Petfenster, Wildtierfenster und Hilfe; sie verschwinden nach der ersten Benutzung
- Wildtierfenster erkennt zusätzliche Kreaturenfähigkeiten samt Originalsymbol und markiert nicht übernehmbare Fähigkeiten rot
- Familienfähigkeiten bleiben vollständig sichtbar; vorhandene Fähigkeiten sind hell, fehlende ausgegraut
- Petfähigkeiten und deutsche Namen wie „Beißen“ werden zuverlässig mit erlernten Rängen verknüpft
- Verbesserte, kompaktere Pet- und Wildtierfenster mit HunterHunter-Kennzeichnung
- Lua-5.1-Limit für lokale Variablen behoben
- Neue Wildtierfähigkeiten-Bibliothek mit klickbaren Symbolen, Rängen und vollständigen klickbaren Tierquellen

## 1.3.0

- Zentrales HunterHunter-Fenster mit Übersicht, Hilfe, Einstellungen und Addon-Informationen
- Hilfe in eigene Bereiche für Pet, Wildtiere und Jäger gegliedert
- Pet-Hilfe mit Seitennavigation und einer automatisch wiederholten Bildfolge
- Zweite Pet-Hilfeseite zu direkt beim Pet-Trainer erlernbaren Fähigkeiten
- Dritte Pet-Hilfeseite zu Fähigkeiten, die durch das Zähmen und Kämpfen mit Wildtieren erlernt werden
- Vierte Pet-Hilfeseite zu Fähigkeitstooltips und höheren Rängen mit SHIFT
- Fünfte Pet-Hilfeseite zu Loyalitätsstufen und Loyalitätsentwicklung
- Sechste Pet-Hilfeseite zur Begrenzung auf vier aktive Fähigkeiten
- Siebte Pet-Hilfeseite zur Meldung beim Erlernen eines Wildfähigkeitsrangs
- Gelb pulsierende Erstbenutzungs-Hinweise auf Pet- und Wildtierportrait bis zum ersten Mouseover
- Erstbenutzungs-Hinweise als größere runde Leuchtringe dargestellt
- Pulsierenden Pet-Hinweis fest am Petportrait statt am Spielerportrait verankert
- Pulsierende Hinweise werden mit diesem Update einmalig erneut gezeigt und können in den Optionen deaktiviert werden
- Optionen zum Abschalten der Lernmeldung sowie der Erfahrungs- und Loyalitätsbalken unter dem Pet
- Munitionsanzeige in ein eigenes Modul ausgelagert, um die Lua-5.1-Grenze für lokale Variablen einzuhalten
- Verzerrte Portrait-Hinweise durch einen echten runden, zentrierten Leuchtring ersetzt
- Portrait-Hinweise verwenden kräftigere Farben bei unveränderter Pulsbewegung; der Pet-Hinweis ist fest am Petframe verankert
- Pet-Hinweis verwendet ausschließlich lokale PetFrame-Koordinaten und kann nicht mehr am Jägerportrait verankert werden
- Wildtier-Hinweis fest im Zielrahmen verankert, damit das Jägerportrait niemals pulsiert
- Pet-Hinweis relativ zu den korrekt positionierten Petbalken direkt auf das Petportrait gesetzt
- Pet-Hinweis anhand der offiziellen Anniversary-UI direkt an `PetFrame.portrait` verankert
- Fehlerhafte Runtime-Portraitreferenz entfernt; Pet-Hinweis nutzt das offizielle Portraitzentrum innerhalb des PetFrames
- Pulsierende Portrait-Hinweise mit einer zweiten additiven Schicht kräftig leuchtend gelb dargestellt
- Eigene rein gelbe Ringtextur ohne grünen Farbstich; Wildtier-Hinweis direkt am offiziellen Zielportrait verankert
- Pet-Hinweis exakt am offiziellen `PetPortrait` zentriert
- Sichtbaren Mittelpunkt des Petportraits mit einem kleinen Ringoffset ausgeglichen
- Richtung des visuellen Pet-Ringoffsets korrigiert
- Pet-Ringoffset auf eine feine Korrektur von zwei Pixeln reduziert
- Pet-Ring um einen weiteren Pixel feinjustiert
- Letzte Feinjustierung des Pet-Rings in die korrekte Richtung gesetzt
- Pet-Ring horizontal um einen Pixel nach links feinjustiert
- Pet- und Wildtier-Hinweise mit einer beschrifteten `HunterHunter`-Hinweisblase ergänzt
- Pet- und Wildtierfenster oben links dauerhaft mit `HunterHunter` gekennzeichnet
- Addonname als dezentes Wasserzeichen direkt unter dem Tiernamen; Ersthinweise für dieses Update erneut aktiviert
- Kopfbereich der Pet- und Wildtierfenster vergrößert und gesamten Inhalt mit konstantem Abstand nach unten versetzt
- Redundanten Datenbank-Textblock bei bekannten Wildtieren entfernt und Fenster an den verbleibenden Inhalt angepasst
- Redundante Datenbank-Begründung entfernt; Fähigkeiten und Fensterhöhe rücken ohne Leerzeile nach oben
- Redundante Seltenheitszeile entfernt, da die Klassifizierung bereits im Fenstertitel steht
- Zahnrad pulsiert nach dem ersten Pet-Mouseover bis zum ersten Klick und öffnet anschließend direkt `Hilfe & Tipps` für Pets
- Gelbe und rote Munitionsgrenze als einblendbares Untermenü der Köcherwarnung frei konfigurierbar
- Weiße, gelbe und rote Köchervorschau rechts neben den kompakten Grenzwertoptionen angezeigt
- Köcherwarnung als sauber ausgerichteten dreizeiligen Block ohne Text- oder Optionsüberlappung angeordnet
- Köcher-Häkchen vom darunterliegenden Vergleichsblock getrennt; weiße Vorschau erhält eine eigene Zeile ohne Eingabefeld
- Jäger-Hilfeseite mit proportionalem Weiß-Gelb-Rot-Köchervergleich untereinander und Verweis auf die konfigurierbaren Optionen
- Grenzwertbeschriftungen und Eingabefelder in getrennten Spalten angeordnet, damit Texte niemals Felder überdecken
- Köcheroptionen verwenden gemessene Textbreiten, feste Zeilencontainer und automatisch angepasste Fensterbreite statt freier Koordinaten
- Wildtier-Hilfe mit Seitennavigation und einer automatisch wiederholten Bildfolge
- Fähigkeitsquellen empfehlen bevorzugt normale, nicht-elitäre Wildtiere statt Rare- oder Elite-Tiere
- Korrigierte Angriffstempi und ergänzte Quelle für Blitzschlagatem Rang 1
- Historisch quelllose Ränge werden ausdrücklich als nicht von Wildtieren erlernbar gekennzeichnet
- Datenbankgenerator prüft Pflichtfelder, Familien, IDs, Ränge, Merge-Konflikte und Quellenabdeckung
- Eigenes verschiebbares Minimap-Symbol
- Eigenes HunterHunter-Logo für Fenster, Minimap und DataBroker-Launcher
- LibDataBroker-Unterstützung für HidingBar und vergleichbare Launcher-Addons
- Minimap-Symbol kann in den Einstellungen ein- und ausgeschaltet werden
- Eigener Optionen-Reiter mit abschaltbarer Köcher-Farbwarnung sowie separater Sprache-Reiter
- Hauptfenster passt seine Höhe an den tatsächlichen Hilfeinhalt an
- Wildtierkunde erkennt auch zusätzliche Kreaturenfähigkeiten außerhalb der Pet-Fähigkeitsdatenbank
- Englische Datenbanknamen und abweichende Schreibweisen werden auf die deutschen WoW-Fähigkeitsnamen vereinheitlicht
- Zusätzliche Wildtierfähigkeiten übernehmen ihr Symbol aus dem Bestiary-Tooltip und bleiben rot als nicht erlernbar markiert
- Bestiary-Listen mit trainierbaren Familienfähigkeiten werden nicht mehr als tatsächlich vom Wildtier beherrschte Fähigkeiten gewertet
- Das Wildtierfenster zeigt wieder alle Fähigkeiten der Familie; nicht vorhandene Fähigkeiten bleiben ausgegraut
- Nur vom aktuellen Pet erlernte Fähigkeiten werden hell; der grüne Rahmen erscheint nur bei zugleich erfasstem Wildfähigkeitsrang
- Deutsche Petzaubernamen werden kanonisch zugeordnet, damit erlernte Ränge wie Beißen korrekt im Petfenster erscheinen
- Fähigkeitstooltips zeigen den vom Jäger freigeschalteten Rang unabhängig vom Rang des aktuellen Pets

## 1.2.0

- Eigene NPC-ID-Datenbank mit 678 zähmbaren TBC-Wildtieren
- Konkrete Fähigkeitsränge werden ohne andere Bestiary-Addons erkannt
- Höhere Ränge zeigen mit SHIFT passende Tiere, Stufen und Gebiete
- Deutsche NPC-Namen werden aus einer MIT-lizenzierten Namensbasis geladen
- Enthält Familie, Stufenbereich, Gebiet, Nahrung, Seltenheit und Elite-Status
- Zahnrad-Einstellungen mit vollständiger deutscher und englischer Oberfläche

## 1.1.0

- Wildtier-Informationsfenster beim Mouseover über den Zielrahmen
- Zeigt Modell, Familie, Stufe, Seltenheit und Zähmbarkeit
- Wertet nach Wildtierkunde die von WoW enthüllten Fähigkeiten und Werte aus
- Erklärt sichere Gründe wie zu hohe Stufe oder ungeeignete Wildtierfamilie
- Markiert vom Jäger freigeschaltete Wildtierfähigkeiten mit einem grünen Rahmen
- Zeigt beim Erlernen einer Wildtierfähigkeit eine animierte Bildschirmmeldung
- Eigene Rang-Quelldatenbank mit Wildtier-Stufe, Tiernamen und Gebieten

## 1.0.0

- Kompaktes Petfenster mit Modell, Werten, Widerständen, Erfahrung und Loyalität
- Anzeige erlernter und fehlender Petfähigkeiten nach Trainer- und Wildtierquelle
- Anzeige akzeptierter Futterarten und freier Trainingspunkte
- Speicherung der ursprünglichen Seltenheitsklasse bei neuen Zähmungen
- Vollständige Munitionszahl auf Köchern und Munitionsbeuteln
