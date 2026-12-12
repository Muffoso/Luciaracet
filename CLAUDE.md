# CLAUDE.md

Den här filen ger vägledning till Claude Code (claude.ai/code) vid arbete med koden i detta repo.

## Syfte

Repot innehåller en lösning för att räkna ut och presentera resultat från olika varianter av orientering (t.ex. Luciaracet). Lösningen ska klara tävlingsformer där resultatet inte bara är löptid, utan där stämplade kontroller ger tidsavdrag eller tidstillägg enligt regler som skiljer sig mellan varianterna.

## Arkitektur

- **En HTML-fil (`index.html`)** är själva applikationen. Den körs lokalt i webbläsaren, utan server och utan byggsteg. All logik (inläsning, beräkning, generering) ligger i HTML-filen med inbäddad JavaScript och CSS.
- **Indata: `/SIconfig_files`** – en mapp med CSV-filer exporterade från SportIdent (SI-Config/SI-Config+, utläsning av SI-pinnar). HTML-sidan ska kunna läsa in filerna från denna mapp (t.ex. via filväljare eller mappväljare i webbläsaren, eftersom en lokal sida inte kan läsa filsystemet direkt).
- **Deltagarnamn: `/SINumberToName`** – en mapp med filer som kopplar ihop SI-numret (`SIID`) i SIconfig-filerna med deltagarens namn, så att namnet kan skrivas ut i resultatet. Saknas en koppling för ett SI-nummer ska SI-numret visas i stället.
- **Kontrolldefinitioner: `/Definitions`** – tävlingen har definitioner där varje kontrolls kodsiffra kopplas till ett tidsavdrag eller tidstillägg (t.ex. kod 31 → −2 min, kod 45 → +5 min). Definitionerna ska kunna anges/redigeras på HTML-sidan och sparas så att de kan återanvändas.
- **Regelvarianter** – varje variant av orientering har sina egna regler för hur resultatet räknas fram (t.ex. vilka kontroller som räknas, om en kontroll bara räknas en gång, maxtid, straff för överskriden tid, obligatoriska kontroller). Reglerna ska vara utbytbara så att nya varianter kan läggas till utan att resten av koden påverkas. Reglerna för varje variant ("spel") beskrivs i en egen markdown-fil i `/gameTypes`, t.ex. `gameTypes/unlockAndCollect.md`.
- **Utdata: genererade HTML-sidor** – utifrån de val man gör på HTML-sidan (variant, klasser, sortering, vilka kolumner som visas m.m.) genereras fristående HTML-sidor som presenterar resultatet, t.ex. för utskrift, visning på skärm eller publicering.
- **Publicering: `/docs` och `publicera.cmd`** – `docs/index.html` är den senast uträknade resultatlistan. GitHub Pages är inställt på "Deploy from a branch", `main`, `/ (root)`. Därför visar https://muffoso.github.io/Luciaracet/ uträkningssidan, och resultatlistan finns på https://muffoso.github.io/Luciaracet/docs/. `publicera.cmd` (dubbelklick) commitar och pushar bara `docs/`. Publicering sker bara via skriptet, med användarens vanliga git-inloggning. Sidan har ingen publiceringsknapp och inga GitHub-tokens.
- **Löparinstruktion: `instruktion.html` och `instruktion.docx`** – kort instruktion till löparna om konceptet (färger, upplåsning, avdrag/tillägg, tidsfönster) för utskrift.
- **Tidsstämplade resultatfiler** (`*_resultat_*.html` i rotmappen) skapas vid varje uträkning och ignoreras av git.

## Dataflöde

1. Läs in CSV-filer från `/SIconfig_files`.
2. Tolka varje rad till en löpare/SI-pinne med måltid och en lista med stämplingar (kontrollkod + tid).
3. Koppla SI-numret till deltagarnamn med hjälp av filerna i `/SINumberToName`.
4. Applicera kontrolldefinitionerna (kod → tidsavdrag/tidstillägg).
5. Räkna ut resultat enligt reglerna för vald variant.
6. Generera och visa/spara HTML-sidor med resultatlistor.

## Tävlingsinställningar

Programmet ska **bortse från starttid/startstämpling** i SIconfig-filen om sådan förekommer (kolumnerna `Start CN/DOW/time` och `Start_r CN/DOW/time`). I stället ska HTML-sidan efterfråga:

- **Starttid** – gemensam starttid för tävlingen (klockslag, t.ex. `10:00:00`).
- **Min tid** – minsta tillåtna tid.
- **Max tid** – högsta tillåtna tid.
- **Tidstilläggsfaktor** – hur många gångers tidstillägg spelaren får för den tid som hamnar utanför tidsfönstret mellan min tid och max tid.

Löptiden räknas från den angivna starttiden till målstämplingen (`Finish time`). Ligger löptiden utanför intervallet [min tid, max tid] får spelaren ett tidstillägg på *faktor × antal sekunder utanför intervallet*. Exempel: med faktor 5 och en löptid som är 12 sekunder kortare än min tid (eller 12 sekunder längre än max tid) blir tidstillägget 5 × 12 = 60 sekunder.

**Per klass:** de fyra fälten är standardvärden. I tabellen "Starttid, min/max tid och tidstillägg per klass" (en rad per klass i namnfilen, plus "Utan klass") kan varje värde sättas per klass. Ett tomt fält betyder standardvärdet, och platshållaren visar det värdet. Värdena sparas som text i `localStorage` (`luciaracet.classTimes`) och tolkas i `classTiming`. Beräkningen använder `timingFor(settings, classOf(r))`. Har alla klasser i resultatet samma tider visas de på en rad i sidhuvudet, annars på en rad under varje klassrubrik.

## Filformat

Kontrollera alltid kolumnnamnen mot faktiska filer innan parsern ändras. Slå upp kolumner via namn i rubrikraden, inte via fasta kolumnindex.

### `/SIconfig_files` – utläsning från SI-Config

- Semikolonseparerad (`;`), CRLF-radslut, teckenkodning ISO-8859-1/Windows-1252 (hantera även UTF-8 med BOM).
- Första raden är rubrikrad, därefter en rad per utläst SI-pinne.
- Viktiga kolumner:
  - `SIID` – SI-numret, används för koppling mot `/SINumberToName`.
  - `Finish CN`, `Finish DOW`, `Finish time` – målstämpling. `Finish_r *` är en reservkopia av samma stämpling.
  - `Clear *`, `Clear_r *`, `Check *` – clear/check-stämplingar, ignoreras vid resultatberäkning.
  - `Start *`, `Start_r *` – startstämpling, **ignoreras** (se Tävlingsinställningar).
  - `First name`, `Last name`, `Class`, `Club` m.fl. – personuppgifter lagrade i pinnen. Ofta tomma eller felaktiga; namn hämtas i stället från `/SINumberToName`.
  - `No. of records` – antal stämplingar.
  - `Record N CN`, `Record N DOW`, `Record N time` – stämpling nr N: kontrollkod, veckodag och klockslag. `Record N CN` är kolumnen som innehåller kodsiffran för de olika kontroller som spelaren stämplat vid, i stämplingsordning. Det är dessa kodsiffror som matchas mot kontrolldefinitionerna och spelreglerna. Kolumngrupperna upprepas för många N; använd `No. of records` och tomma fält för att avgöra var stämplingarna tar slut.
- Tider anges som klockslag `HH:MM:SS` med inledande mellanslag (t.ex. ` 10:20:01`) och utan datum. Veckodag anges förkortad på engelska (`Mo`, `Tu`, `We`, `Th`, `Fr`, `Sa`, `Su`).
- `Read on` är tidpunkten för utläsningen (`YYYY-MM-DD HH:MM:SS`).
- Decimaltal använder kommatecken (t.ex. `Battery voltage` = `2,98`).

### `/SINumberToName` – koppling SI-nummer → deltagare

- Kommaseparerad (`,`), teckenkodning UTF-8.
- Rubrikrad: `Sportident,Namn,Efternamn,Klass`
  - `Sportident` – SI-numret, matchas mot `SIID` i SIconfig-filen.
  - `Namn` – förnamn.
  - `Efternamn` – efternamn.
  - `Klass` – deltagarens klass (t.ex. `Vuxen/HD14+`). Väljer vilken definition i `/Definitions` som används.
- Exempel (påhittat): `1234567,Anna,Andersson,Vuxen/HD14+`

### `/Definitions` – kontrolldefinitioner

- Kommaseparerad (`,`), teckenkodning UTF-8.
- Rubrikrad: `Kodsiffra upplåsning,Kodsiffror,Avdrag,Färgkod,Klass` – en rad per kontroll som en upplåsande kontroll låser upp.
  - `Kodsiffra upplåsning` – kodsiffran för den upplåsande kontrollen.
  - `Kodsiffror` – kodsiffran som låses upp.
  - `Avdrag` – tidsavdraget vid stämpling på kontrollen när den är upplåst. Enheten (minuter eller sekunder) väljs på HTML-sidan.
  - `Färgkod` – valfri, t.ex. `#00ff00`. Färgen för den upplåsande kontrollen och kontrollerna den låser upp. Används bara för presentation i resultatlistan.
  - `Klass` – valfri. Klassnamnet som i `/SINumberToName` (t.ex. `Ungdom/HD12`, `Vuxen/HD14+`). En fil kan alltså innehålla en definition per klass. Varje deltagare räknas med definitionen för sin klass. Jämförelsen ignorerar skiftläge och mellanslag i början och slutet. Rader utan klass gäller klasser som saknar egen definition. Har en deltagares klass ingen definition räknas alla stämplingar som låsta, och det ges en varning.
- En kodsiffra kan vara både upplåsande kontroll och upplåst av en annan upplåsande kontroll (t.ex. 60 som låses upp av 52).

## Implementation i `index.html`

- Spelvarianter registreras i `GAME_TYPES` med en `compute`-funktion (t.ex. `computeUnlockAndCollect`). En ny variant läggs till genom en ny post där.
- Tolkningar i `computeUnlockAndCollect` som inte står uttryckligen i `gameTypes/unlockAndCollect.md`:
  - En upplåsande kontroll ger aldrig tidstillägg.
  - Är en upplåsande kontroll samtidigt upplåst ges först avdraget, därefter byts upplåsningen.
  - Stämpling på låst kontroll (fel färg eller okänd kodsiffra) ger bara tidstillägg. Den upplåsta färgen är kvar, så följande stämplingar i rätt färg ger avdrag. Regel 4 i `gameTypes/unlockAndCollect.md`.
  - Tidstillägget för stämpling på låst kontroll är antingen kontrollens värde i definitionsfilen eller ett fast värde (val på sidan). Kodsiffror som saknas i definitionsfilen får det fasta värdet.
- Totaltid = löptid + tillägg för max/min tid − avdrag + tillägg för låsta kontroller. Lägst totaltid vinner.
- Resultatet delas alltid upp per klass (klassen står som rubrik, ingen klasskolumn). Användaren kan välja en enskild klass, så att varje klass kan räknas ut för sig med en egen definitionsfil. Kolumner: Plac, Namn, SI-nr, Löptid, Avdrag, Tillägg, Tillägg max/min tid, Totaltid.
- Stämplingarna visas som chips i kontrollens färgkod (`punchChip`). Upplåsande kontroll (färgkontroll): rund form med mörk ring och hänglås, och en upplåsande kontroll har alltid sin egen färg. Avdrag: fylld i färgen. Låst kontroll: ljus ton med kantlinje, ✘ och tillägg. Inget händer: streckad kantlinje.
- Resultatsidan: sidhuvudet (`header.top`: titel, datum, inställningar) är sticky överst. Klassnamnet ligger i tabellhuvudet, och hela `thead` är sticky direkt under sidhuvudet (`top: var(--top-h)`, höjden mäts med skript), så att klass och kolumnrubriker ligger kvar inom varje klass. Namn kan redigeras direkt på sidan (contenteditable). Ändringarna sparas i `localStorage` per tävling (titel + datum) och följer inte med om sidan laddas ner på nytt. Autoscroll-kontrollerna ligger till höger i sidhuvudet. När sidan laddas startar autoscrollen automatiskt från botten av listan med fart 4/10 och scrollar sedan upp och ner genom hela listan, med paus i ändarna. Knapparna −/+ ändrar farten i 10 steg, och farten sparas inte, så varje laddning börjar på fart 4. Kontrollerna döljs vid utskrift. Längst till höger i sidhuvudet finns en QR-kod (länk) till adressen i fältet "Adress till resultatlistan" (standard https://muffoso.github.io/Luciaracet/docs/, tomt fält = ingen QR-kod). QR-koden skapas som SVG av den inbäddade kodaren `qrCode`/`qrSvg` (byte-läge, felkorrigering M, inga externa beroenden). Den visas vid utskrift men döljs på smala skärmar.
- Resultatsidan genereras som en fristående HTML-fil och kan öppnas i ny flik eller laddas ner. Inställningar sparas i webbläsarens `localStorage`.
- Varje klick på "Räkna ut resultat" sparar en ny resultatfil `<titel>[_<klass>]_resultat_ÅÅÅÅ-MM-DD_TT-MM-SS.html` i en mapp som användaren valt en gång (tänkt: mappen där `index.html` ligger). Mappreferensen (`showDirectoryPicker`, readwrite) sparas i IndexedDB under nyckeln `resultDir`. Utan stöd för `showDirectoryPicker` laddas filen ner i stället. Resultatsidans sidhuvud har raden "Senast uppdaterad" med samma tidpunkt som filnamnet (`settings.generatedAt`). De tidsstämplade filerna ignoreras av git (`.gitignore`).
- Publicering på GitHub Pages: med kryssrutan "Uppdatera även docs/index.html" (förvald) skrivs den senaste resultatlistan också till `docs/index.html`, plus `docs/.nojekyll`. `publicera.cmd` commitar och pushar bara de filerna, och skriver ut adressen till resultatlistan (https://muffoso.github.io/Luciaracet/docs/). GitHub Pages är inställt på "Deploy from a branch", `main`, `/ (root)`.
- Senast valda filer: en webbläsare kan inte fylla i en filväljare i förväg. Därför sparas för varje filfält i IndexedDB (`luciaracet`/`files`) filnamn, en kopia av innehållet och, i Chrome/Edge, en filreferens (`FileSystemFileHandle` via `showOpenFilePicker`). Vid omladdning läses filen från disk om behörigheten finns kvar, annars används den sparade kopian. Knappen "↻ Läs om filerna" ber om behörighet och läser filerna från disk igen. Utan stöd för `showOpenFilePicker` (t.ex. Firefox) används vanlig filväljare och sparad kopia.

## Konventioner

- Användargränssnitt och genererade resultatsidor är på svenska.
- Håll lösningen fristående: inga externa beroenden som kräver nätverk eller installation.
