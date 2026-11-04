# CLAUDE.md

Den här filen ger vägledning till Claude Code (claude.ai/code) vid arbete med koden i detta repo.

## Syfte

Repot innehåller en lösning för att räkna ut och presentera resultat från olika varianter av orientering (t.ex. Luciaracet). Lösningen ska klara tävlingsformer där resultatet inte bara är löptid, utan där stämplade kontroller ger tidsavdrag eller tidstillägg enligt regler som skiljer sig mellan varianterna.

## Arkitektur

- **En HTML-fil** är själva applikationen. Den körs lokalt i webbläsaren, utan server och utan byggsteg. All logik (inläsning, beräkning, generering) ligger i HTML-filen med inbäddad JavaScript och CSS.
- **Indata: `/SIconfig_files`** – en mapp med CSV-filer exporterade från SportIdent (SI-Config/SI-Config+, utläsning av SI-pinnar). HTML-sidan ska kunna läsa in filerna från denna mapp (t.ex. via filväljare eller mappväljare i webbläsaren, eftersom en lokal sida inte kan läsa filsystemet direkt).
- **Deltagarnamn: `/SINumberToName`** – en mapp med filer som kopplar ihop SI-numret (`SIID`) i SIconfig-filerna med deltagarens namn, så att namnet kan skrivas ut i resultatet. Saknas en koppling för ett SI-nummer ska SI-numret visas i stället.
- **Kontrolldefinitioner** – tävlingen har definitioner där varje kontrolls kodsiffra kopplas till ett tidsavdrag eller tidstillägg (t.ex. kod 31 → −2 min, kod 45 → +5 min). Definitionerna ska kunna anges/redigeras på HTML-sidan och sparas så att de kan återanvändas.
- **Regelvarianter** – varje variant av orientering har sina egna regler för hur resultatet räknas fram (t.ex. vilka kontroller som räknas, om en kontroll bara räknas en gång, maxtid, straff för överskriden tid, obligatoriska kontroller). Reglerna ska vara utbytbara så att nya varianter kan läggas till utan att resten av koden påverkas. Reglerna för varje variant ("spel") beskrivs i en egen markdown-fil i `/gameTypes`, t.ex. `gameTypes/unlockAndCollect.md`.
- **Utdata: genererade HTML-sidor** – utifrån de val man gör på HTML-sidan (variant, klasser, sortering, vilka kolumner som visas m.m.) genereras fristående HTML-sidor som presenterar resultatet, t.ex. för utskrift, visning på skärm eller publicering.

## Dataflöde

1. Läs in CSV-filer från `/SIconfig_files`.
2. Tolka varje rad till en löpare/SI-pinne med starttid, måltid och en lista med stämplingar (kontrollkod + tid).
3. Koppla SI-numret till deltagarnamn med hjälp av filerna i `/SINumberToName`.
4. Applicera kontrolldefinitionerna (kod → tidsavdrag/tidstillägg).
5. Räkna ut resultat enligt reglerna för vald variant.
6. Generera och visa/spara HTML-sidor med resultatlistor.

## SportIdent CSV-format

- Exporterna från SI-Config är normalt semikolonseparerade (`;`) och kan ha teckenkodning Windows-1252 eller UTF-8 med BOM – hantera båda.
- Kolumnerna innehåller bl.a. SI-nummer (`SIID`), start-, mål-, clear- och check-stämplingar, antal stämplingar och därefter upprepade kolumngrupper per stämpling (`Record N CN`, `Record N DOW`, `Record N time`).
- Tider kan sakna datum och ha olika format; räkna med att löptid kan passera midnatt eller att start/mål saknas.
- Kontrollera alltid kolumnnamnen mot faktiska filer i `/SIconfig_files` innan parsern ändras – utgå inte från fasta kolumnindex.

## Konventioner

- Användargränssnitt och genererade resultatsidor är på svenska.
- Håll lösningen fristående: inga externa beroenden som kräver nätverk eller installation.
