# QA – Build 9

1. Installera och starta appen på iPhone 14 Pro Max.
2. Kontrollera Overview: endast dagens värden ska visas. Om inga promenader finns idag ska värdena vara 0/—.
3. Spela in en promenad utomhus i minst 3–5 minuter med GPS-behörighet.
4. Stoppa manuellt och kontrollera att sessionen visas i History efter att appen startats om.
5. Aktivera Auto-finish i Settings. Gå i minst 1 minut, stanna sedan stilla längre än den valda tröskeln.
6. Kontrollera att inspelningen avslutas och att sessionen sparas i History. Kontrollera även att promenadens aktiva tid inte inkluderar stillhetsperioden.
7. Upprepa testet med skärmen låst. Dokumentera om iOS fortsätter leverera GPS-data. Detta test är avgörande för att bedöma bakgrundsbeteendet.
8. Öppna Insights och kontrollera att terrängdiagrammets procentandelar summerar till cirka 100% (avrundning kan ge 99–101%).
9. Om ingen höjddata finns ska terrängdiagrammet visa saknad data, inte anta att rutten var plan.
