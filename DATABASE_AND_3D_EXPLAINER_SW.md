# GaitSense – datalagring och 3D-labb

## Databas
- Appen använder SwiftData med en persistent `ModelContainer` (`isStoredInMemoryOnly: false`).
- Modellen som registreras är `WalkingSession`.
- `cloudKitDatabase: .none` betyder att CloudKit/iCloud-synkronisering är avstängd i denna build.
- SwiftData sköter den underliggande persistenta lagringen (SQLite-baserad implementation i normal iOS-konfiguration). Appen använder inte en egen serverdatabas.
- iOS placerar databasen i appens privata sandbox. Exakt filnamn/sökväg bör inte hårdkodas eller presenteras som en användaråtkomlig mapp.

## Vad sparas per avslutad session?
- start/sluttid och aktiv varaktighet
- distans, stegantal, kadens, medelhastighet, genomsnittlig steglängd, CV, höjdökning/-förlust, lutning och datakvalitet
- GPS-ruttprover serialiserade som JSON i `routeData`
- terrängsegment serialiserade som JSON i `terrainData`
- paus-händelser serialiserade som JSON i `pauseEventsData`

## Vad sparas inte i den här versionen?
- Råa `MotionFrame`-prover sparas i minnet under inspelningen och används för analys, men `WalkingSession` innehåller inget fält för att persistiera dem. De försvinner därför när sessionen har analyserats och appen släpper inspelningsbufferten.
- Ingen separat backend, PostgreSQL, Firebase eller CloudKit-databas är konfigurerad.

## 3D-labb – designprincip
- GPS: satelliter är schematiska och stilla; signalpulser rör sig från satellitillustrationerna till telefonen. En separat positionsmarkör rör sig längs en rutt. Det illustrerar positionering och successiva positionsfixar, inte stegräkning.
- Elevation: en relativ höjdprofil med start = 0 m, nollbaslinje och en markör som följer profilen. Ingen avatar går genom terrängen.
- Motion: telefonen och tre axlar visas; en puls illustrerar att sensorn samlar rörelsedata.
- Cadence: alternerande fotsteg och pulser illustrerar tidsintervall mellan kandidathändelser.
- Allt i 3D-labbet är pedagogisk modellering, inte live-sensorvärden eller en verklig persons biomekanik.
