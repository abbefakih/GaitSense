# GaitSense Build 7 – UI och auto-finish-korrigeringar

## Auto-finish och inaktivitet
- Stationary interval är nu begränsat till 10–60 sekunder i steg om 5 sekunder.
- Nyinstallation använder 30 sekunder som standard.
- Giltiga tidigare val inom 10–60 sekunder bevaras; äldre värden utanför intervallet normaliseras till 30 sekunder i Settings.
- TrackingPreferences validerar intervallet och använder 30 sekunder som fallback.
- SessionViewModel läser det valda intervallet när en ny inspelning startar.
- Status- och hjälpt texter visar valt värde i stället för ett hårdkodat 60-sekunderspåstående.

## Overview och tema
- Ljust läge är standard på en ny installation.
- MetricTile använder temats ytfärg i stället för ett separat mörkt utseende.
- Dashboardens kadensgraf filtrerar bort sessioner utan giltig positiv kadens.
- Ett informativt tomt läge visas när sessioner saknas eller saknar giltiga kadensvärden, i stället för en ensam punkt i en tom graf.

## QA som fortfarande måste göras i Xcode/iPhone
1. Bygg Debug och Release.
2. Testa intervallets ändpunkter 10 och 60 sekunder samt mellanvärden.
3. Ändra intervallet, starta en ny inspelning och kontrollera att nedräkningen använder valet.
4. Kontrollera att en pågående inspelning inte ändrar gräns om inställningen ändras mitt under sessionen (valet gäller nästa inspelning).
5. Testa ljust/mörkt läge på Overview, Settings, Record, Map och Insights.
6. Testa Overview med 0 sessioner, sessioner utan kadens och sessioner med giltig kadens.
7. Testa porträtt och landskap på fysisk enhet.
