# Spustenie FullShelves – kontrolný bod 8. 12.

Po rozbalení alebo čerstvom `git clone` (Flutter SDK a Android SDK sú nainštalované):

```bash
cd code/app
flutter create --platforms=android --org=sk.fullshelves --project-name=fullshelves .
flutter pub get
flutter run
```

Aplikácia sa otvorí priamo na obrazovke **Moje predajne**. Zvoľte predajňu a prepínajte medzi piatimi položkami dolnej navigácie. Internet, Firebase projekt a konfiguračné kľúče na **tento navigačný prototyp nie sú potrebné**.

Kontrola kódu a testov:

```bash
flutter analyze
flutter test
```

Ak `flutter create` vypíše otázku k existujúcim súborom, **neprepisujte** existujúce `lib/main.dart` a `pubspec.yaml`; generovať sa majú chýbajúce Android súbory. Ak je v projekte už adresár `android/`, prvý príkaz možno vynechať.

Poznámka: Aplikácia v tomto míľniku používa údaje v pamäti. Formuláre a navigácia fungujú, ale zmeny sa po reštarte neukladajú. Firebase autentifikácia, Firestore synchronizácia, kamera a notifikácie patria do ďalšej etapy do 18. 12.
