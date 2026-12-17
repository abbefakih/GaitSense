# GaitSense – korrigerad utvecklingsversion

## Viktigt
Detta är en källkods- och projektkonfigurationsuppdatering. Den är inte byggd eller signerad i Xcode i denna miljö. Öppna projektet på Mac och kör Product > Clean Build Folder och sedan Build/Run.

## Ändringar
- SwiftData använder lokal lagring (`cloudKitDatabase: .none`); iCloud/CloudKit krävs inte.
- Hårdkodat DEVELOPMENT_TEAM-ID borttaget. Välj ditt Team i Xcode.
- Projektet använder den inkluderade `GaitSense/Resources/Info.plist` som enda Info.plist-källa.
- HealthKit-, plats- och rörelsebeskrivningar finns i Info.plist.
- GPS är valfritt för en inspelning. Om platsbehörighet saknas kan rörelse-/stegmätning ändå starta.
- GPS filtrerar gamla och osäkra positioner.
- MotionService lagrar högst 10 Hz och har ett tak på 9 000 mätpunkter för att begränsa minnesanvändningen.
- HealthKit-vyn visar laddning, fel och tomma datatillstånd; HealthKit avslöjar inte direkt om läsbehörighet nekats.
- HealthKit-enheterna visas med rätt enhetsetiketter.

## Installera
1. Packa upp ZIP-filen.
2. Öppna `GaitSense.xcodeproj`.
3. Välj target **GaitSense** > **Signing & Capabilities**.
4. Välj ditt Apple-ID under Team. Låt Automatically manage signing vara aktiverat.
5. Kontrollera att HealthKit capability finns kvar.
6. Välj din iPhone som destination.
7. Kör **Product > Clean Build Folder** (håll Option om menyalternativet är dolt).
8. Tryck `⌘B` först. Om bygget lyckas, tryck Run.

## Verifiera på iPhone
- Första gången: godkänn Motion, Location och Health-behörigheter när iOS frågar.
- Testa först en kort promenad utomhus med appen öppen.
- Tryck Stop & Save och kontrollera att sessionen dyker upp i History.
- Om HealthKit saknar prover visas ett tomt tillstånd; det betyder inte nödvändigtvis att användaren nekat behörighet.
- Om Xcode självt avslutas: detta är separat från ett vanligt app-buildfel. Spara macOS Crash Report från Console/Diagnostic Reports.

## Begränsningar som kvarstår
- Appen är en forskningsprototyp, inte ett medicinskt diagnosverktyg.
- Gånghändelser från accelerationsspikar är preliminära och måste valideras.
- Barometerhöjd är relativ höjdförändring, inte absolut terränghöjd.
- Denna ZIP har inte verifierats genom Xcode-build eller fysisk iPhone-test i den här miljön. Markera inte funktioner som färdigtestade förrän de har verifierats på enheten.


## Build 3 – Inställningar och automatisk paushantering
- Ny flik **Settings** med tre val: **Standard** (förvalt), **Auto-pause** och **Auto-finish**.
- Standard behåller tidigare beteende: användaren startar och avslutar promenaden manuellt.
- Auto-pause pausar aktiv tid efter vald period med stillastående GPS-hastighet och återupptar automatiskt när rörelse upptäcks.
- Auto-finish sparar promenaden automatiskt efter vald stillaståendeperiod.
- Stillaståendetid kan väljas mellan 5 och 30 sekunder (standard 10 sekunder).
- GPS-hastighetsgräns kan justeras mellan 0,2 och 1,0 m/s (standard 0,5 m/s).
- Aktiv tid skiljs från total väggklocketid. Pausperioder räknas inte in i aktiv tid i de automatiska lägena.
- Paushändelser sparas med tidsintervall och GPS-position och visas som markörer på kartan.
- Saknade eller inaktuella GPS-data tolkas inte som nollhastighet. Automatisk hantering kräver att rörelse först har upptäckts.
- Verifiering: Swift-källkodens syntax har parsats. Xcode-build och test på fysisk iPhone återstår.


## Build 4 – UI/UX, responsivitet, kartor och datahantering
- Navigeringen är ombyggd till fem huvudflikar. Historik, Health och Settings ligger under More för att undvika iPhones automatiska overflow-flik.
- Mätkort är kompakta informationskort, inte falska knappar. Rutnätet anpassar sig efter skärmbredd.
- Settings har sex färgteman och beständigt dark/light mode, inspirerat av WeatherLab2.
- Kartans zoom använder aktuell kartregion eller vald inspelad rutt. Ingen hårdkodad Stockholm-position används längre.
- En inspelning kan raderas från sin rapport. Hela historiken kan raderas från History. Båda åtgärderna kräver bekräftelse.
- Terränganalysen använder ackumulerad ruttsträcka och giltiga höjdnoggrannhetsvärden. Saknade höjddata visas som otillgänglig terräng, inte som platt mark.
- GPS är frivilligt för inspelning. Steg/rörelse kan registreras utan platsbehörighet; rutt och GPS-baserad terräng kräver platsdata.
- Vyn för inspelning visar inte längre ett blockerande “Waiting for GPS”-läge. Den förklarar att ruttspårning är valfri.
- Charts och kartor har anpassade höjder för kompakt liggande läge. Projektet har stöd för iPhone och iPad i båda orienteringarna.
- Xcode-projektets hårdkodade Team-ID är borttaget och automatisk signering är aktiverad.
- Två tester har lagts till för terrängklassificering: giltig uppförsbacke och saknad höjdnoggrannhet.
- Validering: 23 Swift-filer klarade syntaxparsning med Swift 6.2. ZIP-kontroll återstår efter paketering. Xcode-build, testkörning och fysisk iPhone/iPad-testning har inte kunnat utföras i denna miljö.

### Apple App Store-punkter – medvetet avgränsade
- Apple Sign in, kontoradering och köp/återställ köp är inte relevanta i nuläget eftersom GaitSense inte har konton eller köp.
- Ingen Stripe- eller extern betalningsintegration har lagts till.
- Appen använder inte demo-inloggning, inbäddad webbplats eller “coming soon”-skärmar.
- Lokal inspelningshistorik kan raderas av användaren. Om konton, molnsynk eller premiumfunktioner införs senare måste konto-/databorttagning, StoreKit-köp och återställning utformas och testas separat.

## Session management & location permission refinement

- Record-screen measurements are now explicitly read-only `MetricReadout` elements, not button-shaped tiles.
- A dedicated **Session history** action opens saved walks. Each recording has a visible delete action and swipe-to-delete; deleting all history remains a separate confirmed action.
- The live screen distinguishes mean cadence, distance, elevation gain and step regularity. Gait symmetry is explicitly marked unavailable because one phone cannot independently measure left/right limb timing; no fabricated symmetry score is shown.
- GPS status now reports the actual authorization state instead of a generic waiting-for-data label.
- Added a user-initiated second-stage `requestAlwaysAuthorization()` flow after When-In-Use access, the Always usage string, and the `location` background mode. Background location updates are enabled only after iOS grants Always.
- Always permission is optional. Foreground-only route tracking and non-GPS walking measurements remain available.

Validation: Swift frontend syntax parsing passed for all Swift files; Info.plist parsed successfully. A full Xcode/iOS SDK build and on-device permission/background tracking test still need to be run in Xcode.
