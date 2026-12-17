# GaitSense – build 5 changes (Swedish)

## Automatisk avslutning
- Auto-finish är nu standard på en ny installation.
- Standardgränsen för stillastående är 60 sekunder.
- Appen måste först ha registrerat faktisk rörelse innan stillastående kan starta nedräkningen.
- Automatisk avslutning kräver färska GPS-data med godtagbar positionsnoggrannhet.
- Saknad eller inaktuell GPS nollställer nedräkningen i stället för att tolkas som stillastående.
- Om Core Location rapporterar okänd hastighet (-1) kan appen uppskatta hastighet från två validerade positioner.
- När 60 sekunder bekräftat stillastående har passerat avslutas och sparas sessionen automatiskt.
- En Core Location callback utvärderar regeln även när iOS levererar bakgrundsuppdateringar. Bakgrundsbeteende måste ändå testas med Always-behörighet på fysisk iPhone.
- Manuell avslutning finns kvar som reserv.

## Datavalidering och analys
- Ny `RouteDataValidator` kontrollerar koordinater, noggrannhet, tidsordning och orimliga hopp.
- Distans från GPS beräknas endast från validerade ruttpunkter; CMPedometer används som primär distans när den rapporterar ett positivt värde.
- Höjd- och terränganalys kräver giltig vertikal noggrannhet.
- Små höjdfluktuationer och extrema lutningsvärden filtreras bort.
- Stegintervall sorteras tidsmässigt, uppenbara outliers filtreras med median absolute deviation och CV visas först när tillräckligt många intervall finns.
- Insights innehåller jämförelse mellan de senaste 28 dagarna och föregående 28 dagar samt en distanstrend över åtta veckor.
- Nya regressionstester täcker medianberäkning och GPS-noggrannhet/orimliga GPS-hopp.

## Begränsningar och teststatus
- Automatisk avslutning fungerar endast när appen får användbara GPS-hastighetsdata. Utan GPS fortsätter inspelningen tills användaren avslutar manuellt.
- Om användaren endast har "While Using the App" kan iOS begränsa platsuppdateringar när appen är låst/bakgrundad. För bakgrundsinspelning krävs korrekt Always-behörighet, platsbakgrundsläge och test på fysisk enhet.
- Koden har syntaxkontrollerats med `swiftc -frontend -parse`. Xcode/iOS SDK finns inte i den här miljön; full iOS-build, XCTest och fysisk enhetstestning är inte utförda.
