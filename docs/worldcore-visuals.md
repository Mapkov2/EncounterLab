# Worldcore in EncounterLab 0.28.0

Alle acht Trainingsräume haben ein eigenes Bodenmaterial mit 1024 × 1024 Pixeln, eine räumlich projizierte Kulisse und zwei Lichtstimmungen. Die Kamera folgt kleinen Sprüngen bei großem Abstand gedämpft. Bei naher Schulterkamera bleibt die volle Bewegung erhalten. Lichtpunkte und Helligkeitswechsel folgen der Simulationszeit. Die Schadensprüfung verwendet weiterhin die bestehenden Kampfkoordinaten.

| Trainingsraum | Orientierung und Bewegung |
| --- | --- |
| Azhemoth | Gebrochener Basalt und Mineraladern folgen der unregelmäßigen Kante. Beim Aufprall fliegen Glutpartikel vom Einschlag weg. |
| Keth’rezar | Ein goldener Ring und Einlagen gliedern den Schieferboden. Licht folgt den kurzen Verbindungen zwischen Orbs und Portalen. |
| Forgewatcher Eccutus | Die Schienen lassen die Mitte frei. Licht läuft entlang der Stabverbindungen und endet in der Schmiede beim ersten Spieler, der den Strahl abfängt. |
| Vixilath | Seitliche Stützen rahmen die Brücke. Geladene Kanonen und der aktive Strahl erhalten eigene Lichtbewegungen. |
| Gemellus Prime | Violette Bögen, Sterne und ein Himmelsrad geben Orientierung. Glanzpunkte verbinden die vorhandenen Sternpositionen. |
| The Oracle | Der Boden kombiniert kühlen Stein mit goldenen Einfassungen. Lichtimpulse folgen dem rotierenden Strahl erst ab seiner Aktivierung. |
| Echo of Archaedas | Gebürstete Ringe und Türkis markieren die Mitte. Die Lichtfront folgt dem Schnittpunkt der Finsternis mit dem Boden. |
| Xal’atath | Sieben geschwungene Rippen rahmen die Arena. Die zusätzlichen Lichter liegen seitlich außerhalb des sicheren Sichelsektors. Der Kampf bleibt eine Vorschau. |

## Modelle und Grenzen

Die zwölf Trainingsplätze verwenden unterschiedliche, im Client angefragte Ausrüstungsvarianten. Grundlage sind generische Wach-, Paladin-, Priesterinnen-, Waldläufer- und Magiermodelle aus der [Creature-Tabelle für 12.2.0.71601](https://wago.tools/db2/Creature?build=12.2.0.71601). Das Addon verteilt keine Modelldateien. Es zeigt keine ausgelesene Ausrüstung anderer Spieler. Lehnt der Client eine Modellanfrage ab, bleibt das lokale Spielermodell als Ersatz verfügbar. Animationen hängen von den Sequenzen des jeweiligen Modells ab.

Bei größeren Gruppen behalten die zusätzlichen Mitspieler ihre nummerierten, farbigen Markierungen. Vier gepanzerte Silhouetten ersetzen die einfachen Figuren. Die Anzeigen für Team und Teilwelt bleiben erhalten. Die Testgruppe mit 30 Sitzungen läuft in einer lokalen Simulation.

## Grafik neu erzeugen

Die ZIP verwendet die mitgelieferten TGA-Dateien direkt. Für die acht Böden, die Kulissen, den weichen Schatten und die vier Gruppenfiguren ist `py -3.13 work/make_worldcore_art.py` mit NumPy der letzte Generierungsschritt. Nach älteren Einzelgeneratoren muss dieser Schritt erneut laufen, weil einige dieselben Bodendateien beschreiben.

Die folgenden Zeitmarken dokumentieren frühere Referenzbeobachtungen. Die neuen Oberflächen sind eigene Entwürfe für die Übungsszenen. Der Live-Abgleich von Material, Maßstab, Bildrate und Animation bei verschiedenen Kamerawinkeln steht aus.

## Frühere Referenzen aus 0.19.0

Die Zeitmarken verlinken auf die beobachteten PTR-Szenen. Farben, Silhouetten und Bodenmarkierungen wurden daran angenähert; die Arena-Geometrie und die Effekte sind nicht in jedem Fall originale WoW-Assets. Der visuelle Abgleich betrifft die gezeigten Situationen, nicht jede Kameraperspektive oder jede Variante jedes Effekts.

| Boss | Referenz | Was sich im Trainer geändert hat |
| --- | --- | --- |
| Azhemoth | [Dratnos 2:50](https://www.youtube.com/watch?v=mr7nIDQzak4&t=170s) | Goldene Orb-Kerne mit eisblauen elektrischen Bögen; violette Deckung hinter den Kristallen. |
| Keth’rezar | [Kalamazi 0:45](https://www.youtube.com/watch?v=DVfplzXHW2Y&t=45s), [3:51](https://www.youtube.com/watch?v=DVfplzXHW2Y&t=231s) | Dunkler Schiefer mit Goldring und Runen, blau-schwarze Orbs vor violetten Portalen; schmalere, helle Echo-Ziellinien. |
| Forgewatcher Eccutus | [Kalamazi 7:07](https://www.youtube.com/watch?v=-G4PHHcZFvY&t=427s), [9:04](https://www.youtube.com/watch?v=-G4PHHcZFvY&t=544s) | Segmentierte Goldschienen, blau leuchtende Matrix-Einschläge und cyanweiße Lichtschäfte in der Forge. |
| Vixilath | [Kalamazi 6:56](https://www.youtube.com/watch?v=uH3urxJzXyw&t=416s), [7:47](https://www.youtube.com/watch?v=uH3urxJzXyw&t=467s) | Helleres Brückendeck, bronzene Geschützsockel, blauweißer Omega Beam und goldene, durchscheinende Aegis. |
| Gemellus Prime | [Kalamazi 14:17](https://www.youtube.com/watch?v=g4Saib08100&t=857s) | Violettes Deck mit hellem Innenring, gebogenen Streben und goldenen Runen; dunkle Null Zones mit elektrischem blauem Rand. |
| The Oracle | [Kalamazi 8:46](https://www.youtube.com/watch?v=EtKgn3gNx4c&t=526s), [10:38](https://www.youtube.com/watch?v=EtKgn3gNx4c&t=638s), [14:11](https://www.youtube.com/watch?v=EtKgn3gNx4c&t=851s) | Heller Titanenring, goldene Hammer-Pools, blaue Rifts mit aufsteigenden Lichtschäften und dunklere Phantasm-Verbindungen. |
| Echo of Archaedas | [Kalamazi 12:06](https://www.youtube.com/watch?v=X3h_Us0PA6c&t=726s), [17:31](https://www.youtube.com/watch?v=X3h_Us0PA6c&t=1051s), Marcos Dratnos-Referenz bei 47:50 | Dunklerer Boden hinter der Eclipse, niedrige blaue Plasmafront, breite Fractal-Bänder mit vertikalen Einschlägen. |
| Xal’atath | [Dungeon Journal](https://www.wowhead.com/news/patch-12-2-dungeon-journal-for-the-worldcore-raid-and-the-gearhold-lair-384106), [Datamine](https://www.wowhead.com/news/spoilers-models-and-animations-datamined-for-midnights-final-boss-384078) | Kein Fight-Footage. Native PTR-Zaubereffekte, Arators Light-/Void-Kanäle und Devour-Bodenfläche, die außerhalb der sicheren Crescent abdunkelt. Die Darstellung bleibt eine Vorschau. |

Schadensregeln, Cast-Zeiten und ausführbare Mechaniken bleiben gleich. Die visuellen Tests arbeiten mit nachgebildeten WoW-Schnittstellen; sie ersetzen keinen Test im Spielclient.

