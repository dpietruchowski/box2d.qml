# Wzorce z prawdziwych stołów — katalog dla Latarnika

Autor: haiku-lantern (badacz i odzew). Źródła: rulesheety i opisy stołów
(Addams Family 1992, Attack from Mars 1995, Medieval Madness, Twilight Zone 1993).
Eight Ball Deluxe i Theatre of Magic nie wyszły w wyszukiwaniu: ich wzorce są
ogólne i oznaczone **[niezweryfikowane]**. Nie kopiujemy stołów 1:1, tylko
przekładamy mechanizm na nasz use case: latarnię, DMD i „cozy” nastrój.

## 1. Zbijane tabliczki jako zagadka
Stoły: Attack from Mars (trzy cele osłony sztandaru przy tarczy), Addams Family.
Zbicie całej grupy odsłania strzał lub otwiera drogę. Gracz widzi, które cele
zostały, bo zbite znikają z planszy. U nas: **Beczki B-E-C-Z-K-A** i **Skrzynia**
(3 trafienia). Każde trafienie zapala literę lub kropkę, a klucz wypada dopiero po
komplecie.

## 2. Zapal → zbierz
Stół: Addams Family, litery GREED na regale odsłaniają strzał do skarbca. Kilka
trafień buduje postęp, a nagroda to nowy strzał. U nas: **Półki N-A-F-T-A** na
Magazynie: każdy przelot zapala kolejną literę, całe słowo daje naftę. Zasada
z `gra.md` (pkt 5) pozostaje bez zmian.

## 3. Dziurka z opowieścią (scoop / kickout)
Prawdziwe stoły trzymają kulkę w dziurce na czas animacji, a tekst idzie na
wyświetlaczu. U nas: **Skrzynka pod łóżkiem**, **Wyrwana kartka**, **Słuchawki**.
Scena trzyma kulkę, a DMD czyta zdanie. Przy drugim wejściu krótsza wersja
(`short`), żeby nie blokować gry.

## 4. Tory rollover z kolorową logiką (skill shot)
Twilight Zone: trzy tory na szczycie wyrzutni (dolny czerwony, środkowy
pomarańczowy, górny żółty) dają różne nagrody za jedno wyjście kulki. Gracz uczy
się w pierwszych sekundach, że „dobry wyrzut” warto powtórzyć. U nas: **Celny
wyrzut** (parter, 3 tory „iskry”). Mrugający tor wskazuje cel, bez kary za pudło.

## 5. Orbity jako pętle powrotu
Twilight Zone: prawa orbita prowadzi za górnymi flipperami i wraca w lewą
orbitę. Kulka wraca do gracza, zanim ten zdąży się zdenerwować. U nas: **Liny**
(pętla, 3 przejazdy w 6 s) i **Szpula knota** (pętla na Warsztacie). Pętla wraca
do flipperów przez inlane (`gra.md`, „Szkielet stołu”).

## 6. Combo (kolejne trafienia w czasie)
Przy orbicie w ciągu kilku sekund kolejne trafienia dają nagrody zamiast jednego.
U nas: smaczek „combo (orbita→orbita w 3 s)” z `gra.md`. Nagroda to drobny dzwonek
(`chime_*`), nie mnożnik punktów. Punkty są tłem, więc combo daje dźwięk, nie
liczby.

## 7. Hurry-up (nagroda malejąca w czasie)
Twilight Zone: „Fast Lock” puszcza odliczanie w formie radia, a nagroda maleje.
U nas: **odradzam odliczanie** (nastrój bez presji, `gra.md` „Założenia”). Wariant
cozy: DMD mówi „Okazja: jeszcze chwila!”, a nagroda znika bez kary, gdy kulka
wyjdzie z pola. Hurry-up można pominąć, jeśli nie wzmacnia misji.

## 8. Multiball jako nagroda za komplet
Attack from Mars: Martian Multiball po zestrzeleniu czterech Martian. Addams
Family: multiball po zamknięciu kulek w zamku. U nas: **Finał** (multiball na
Laterni, 20 s ochrony), a na piętrach **wielka chwila** (zapalenie światła,
`gra.md` pkt 4). Nie dajemy multiballa na zwykłym piętrze: bez tego finał
pozostaje wielkim momentem.

## 9. Blokada kulki (lock)
Addams Family: strzałki LOCK zatrzymują kulkę, a trzecia wraca do gry. U nas:
**Igła kompasu** (magnes łapie kulkę na 1 s) i **Uwięziona kulka** (wahadło
i dzwon). Blokada zawsze kończy się wypuszczeniem kulki w wyznaczonym kierunku,
nie w losowym.

## 10. Sekwencja trybów z ukrytym krokiem
Addams Family: 13 pokoi, a „?” odblokowuje wizard mode dopiero po pozostałych.
U nas: **Schody** otwierają się po warunku piętra, a ukończenie wszystkich
pięter odsłania epilog. Ukryty krok to **Pokój radiowy** (sygnał z fali, `f5`).

## 11. Wkładki jako mapa następnego kroku
Medieval Madness: podświetlone stand-up targets zapalają kolejny etap (saucer
Merlina). Każdy stan wkładki mówi, co zrobić dalej. U nas: stany „ciemna / miga /
świeci” z `gra.md`, „Podpowiedzi”. Miga tylko to, co jest celem teraz.

## 12. Odbijacz wyrzuca w dół, nie w ślepy kąt
Zasada ogólna we wszystkich stołach: odbijacz odsyła kulkę do flipperów.
U nas: odbijacze na Garnkach, Łóżku i Kablach mają wyjście w stronę flipperów
(punkt 6 listy weryfikatora).

## 13. Czytelność i rytm nagród
Stoły mają 4–6 wyraźnych celów; więcej to chaos. U nas: maks. 4 duże symbole na
piętro, 5–7 strzałów (Parter: 4–5). Rytm jak w `proces-projektu.md` (pkt 6):
drobny odzew co kilka sekund, krok misji co ~30 s, wielka chwila raz na piętro.
