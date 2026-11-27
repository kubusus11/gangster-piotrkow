# GANGSTER: PIOTRKÓW

Sandbox strategiczny na iPhone'a z fikcyjnymi organizacjami osadzonymi na mapie Piotrkowa Trybunalskiego. Organizacje, nieruchomości przypisane do sektorów i działania należą do symulacji.

## Uruchomienie w Xcode

1. Sklonuj to repozytorium na Macu i otwórz `GangsterPiotrkow.xcodeproj`.
2. Poczekaj, aż Xcode pobierze MapLibre przez Swift Package Manager.
3. Wybierz schemat **GangsterPiotrkow** i symulator iPhone'a z iOS 17 lub nowszym. Uruchom grę przez **Product → Run**.
4. Na fizycznym iPhonie wybierz swój zespół w **Signing & Capabilities**. Jeśli Xcode zgłasza zajęty identyfikator pakietu, ustaw własny.

## Rozgrywka

Stwórz organizację i założyciela, wybierz siedzibę, majątek początkowy i od 4 do 20 przeciwników. Zatrudniaj ludzi, zmieniaj ich stanowiska, kupuj lokale, zakładaj firmy i rozwijaj relacje. Przycisk **Zakończ dzień** rozlicza przychody i koszty, uruchamia decyzje NPC i otwiera raport. Edytor w karcie sektora zmienia jego nazwę, położenie, promień i parametry.

Gra automatycznie zapisuje postęp na urządzeniu. Menu gry pozwala wykonać zapis w jednym z trzech ręcznych slotów. Mapa ulic używa MapLibre i danych OpenStreetMap dostarczanych przez OpenFreeMap. Pierwsze pobranie kafelków wymaga internetu. W widoku **Mapa offline** można przeglądać sektory i grać lokalnie bez kafelków ulic.
