# Build 11.3 – sakligt motiverade förbättringar

## Interactive 3D Lab
- Walking-sekvensen får en närmare kameravy när den spelas, så att rörelsen blir lättare att följa.
- Telefonens sensor-chip pulserar under den pedagogiska sekvensen för att koppla rörelse till sensormätning.
- En tydlig status visar att sekvensen är en konceptuell animation, inte en uppspelning av verkliga sensordata.
- GPS-vyn förklarar skillnaden mellan GNSS-positionering och telefonens rörelsesensorer.
- Satellitmodellen är uttryckligen schematisk. Den visar inte verkligt antal satelliter eller signalstyrka.

## Algoritmer och begränsningar
- Metodiken förklarar att peak detection skapar kandidathändelser, inte verifierade fotisättningar.
- Tröskeln 0,13 och spärrtiden 0,28 s anges som implementationsparametrar som behöver valideras empiriskt.
- GPS horisontell noggrannhet är inte samma sak som höjdnoggrannhet.
- GPS-höjdens osäkerhet på korta, plana promenader förklaras tydligare.
- CoreLocation kan inte ge den här appen en tillförlitlig lista över satellit-ID och satelliternas signalstyrka.

## Avsiktliga avgränsningar
Ingen fejkad live-data, ingen påhittad satellitidentifiering och ingen automatisk omtolkning av en pedagogisk 3D-animation som verklig sensordata. Nya element ska förklara ett faktiskt mätbeslut eller en faktisk begränsning.
