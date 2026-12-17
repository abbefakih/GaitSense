# Build 8 – temasynkronisering och movement threshold

## Temasynkronisering
- Infört en gemensam `GaitThemeStore` som publicerar aktuell färgpalett och dark/light-status.
- Alla SwiftUI-vyer och återanvändbara komponenter som läser `GaitTheme` observerar samma store.
- Settings och RootView uppdaterar store direkt när `@AppStorage` ändras.
- RootView tillämpar `preferredColorScheme` från samma publicerade status.
- Ingen `.id(...)`-baserad ombyggnad av hela vyn används; pågående vy-/sessionsstate ska inte behöva nollställas vid temabyte.

## Movement Threshold
- Sliderintervall: `0.10...0.60 m/s`.
- Stegstorlek: `0.05 m/s`.
- Värdet visas med två decimaler.
- Befintliga giltiga sparade värden bevaras; värden utanför intervallet normaliseras till 0.50 m/s.
- `TrackingPreferences.speedThreshold` använder samma intervall, så inspelningslogiken kan inte läsa ett värde utanför UI:ts tillåtna gränser.

## Verifiering
- Swift-filerna parsas med Swift-kompilatorns parser.
- ZIP-arkivets integritet kontrolleras.
- Full Xcode-build och verifiering på fysisk iPhone måste fortfarande köras i Xcode.
