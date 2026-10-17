# Parter (L1) — projekt stołu

Plik: `src/qml/floors/Floor01GroundFloor.qml`. Współrzędne świata: x w prawo, y w górę, środek stołu (0,0), sufit y=440, łapki y≈−335. Zrzuty: `tmp/visual-art/l1/f1-dark.png`, `f1-lit.png`, `f1-shots.png` (wachlarz strzałów).

Kolejność dla gracza: **skrzynia → zapałki → latarnia → światło piętra → Schody (lewa góra)**. Beczki → klucz są opcjonalne dla Schodów (jak w gra.md), potrzebne do „ukończenia” piętra.

## Strefy

| strefa | co stoi | dlaczego |
|---|---|---|
| góra | 3 tory skill shota (−40/0/40, y≈392), prowadnice x −60/−20/20/60 z gumowymi słupkami, 3 bumpery (−45,325) (45,325) (0,280) | kulka z wyrzutni wpada w tory, bumpery dostają kulkę z torów i oddają ją w dół, na latarnię i dach beczek |
| środek | latarnia (dziurka) (0,190), dach beczek Λ: lewy bank (−70,112) kąt 0.75, prawy (70,112) kąt −0.75, odstęp 34 | główna atrakcja na osi, osłonięta beczkami (wzorzec AFM: grupa otacza cel) |
| boki | lewa orbita = Schody (x<−120), prawa orbita z drzwiami (spinner (160,150)) | orbity wracają po łuku sufitu na przeciwną stronę i spadają na łapki (flow) |
| dół prawy | skrzynia: 3 deski w trójkącie wokół (105,−15), r=36, deski pod kątem 270°/150°/30° | skrzynia trafiana z lewej łapki, dolna deska patrzy na łapki, górne łapią kulki spadające z góry |
| dół | puste pole nad slingami | czas na reakcję, czytelność |

Elementy (17): SkillShot, 3 bumpery, latarnia, 6 tabliczek B-E-C-Z-K-A, 3 deski skrzyni, drzwi (spinner), 2 gumowe słupki na końcach nóg dachu, 4 słupki prowadnic (neutralne).

## Misje i kolory

| misja | symbol | elementy | warunek | kolor |
|---|---|---|---|---|
| Skrzynia | `crate` w środku trójkąta desek (105,−24) | 3 deski `f1.plank.0..2` (StandupTarget, latchLight) | każda deska raz → `f1.crate` 3/3 → zapałki, 1500 pkt | `Theme.warn` (czerwony) |
| Beczki | `barrel` między nogami dachu (0,112), rozmiar 44 | 6 tabliczek z literami (TargetBank) | wszystkie zbite → klucz, 2500 pkt | `Theme.spark` (niebieski) |
| Latarnia | `storm_lantern` wokół dziurki (0,190), rozmiar 64 | KickoutHole `f1.lamp` | trafienie z zapałkami → `light.1`, 2000 pkt | `Theme.amber` |
| Schody | ikona schodów ramy (lewa góra) | lewa orbita | otwarte po zapaleniu piętra | `Theme.amber` (strzałka) |

Bumpery, prowadnice, słupki, slingi i drzwi są neutralne (mosiądz/żelazo).

## Zasady keepera — jak spełnione

1. **Główna atrakcja najpierw:** latarnia na osi, w połowie wysokości, za dachem beczek.
2. **Wachlarz 6 strzałów** (`f1-shots.png`): 1 Schody (prawa łapka → lewa orbita), 2 lewa noga dachu (prawa łapka), 3 latarnia (lewa łapka, przez szczelinę dachu), 4 prawa noga (lewa łapka), 5 skrzynia (lewa łapka), 6 prawa orbita (lewa łapka, przez (147,71), odbicie od ściany pod ~25°, spinner).
3. **Strzałki** (chevron w kolorze misji, zapalone gdy strzał ma znaczenie): skrzynia (75,−115) do zapałek; dwie niebieskie (±27,−60) do klucza; bursztynowa (0,−5) na latarnię od zapałek do światła; bursztynowa (−172,40) na Schody po zapaleniu.
4. **Flow:** obie orbity kończą na łapkach; jeden kickout (latarnia) wyrzuca (−60,−320) na lewą łapkę.
5. **Bumpery** z torów skill shota, wyjście w dół na latarnię i dach.
6. **Gumowe słupki** na końcach prowadnic torów i na zewnętrznych końcach nóg dachu (±112,71).
7. **Odzew** — niżej.
8. **Kolory misji** — tabela wyżej; maks. 3 kolory + neutralne.

## Wymagania właściciela (twarde)

1. **Wolny tor z łapki** (środek kulki, margines ≥ promień 12 od innych ciał), policzone ręcznie:
   - 1 Schody: słupek lewej nogi 61 px od toru.
   - 2/4 nogi: nic na torze (slingi > 100 px).
   - 3 latarnia: wewnętrzne końce dachu 24–33 px od toru (po odjęciu grubości).
   - 5 skrzynia: nic na torze.
   - 6 prawa orbita: słupek prawej nogi 27 px, górna prawa deska 24 px. Tor przez spinner (160,150) dawał tylko 8 px — dlatego celem jest (147,71).
2. **Brak nakładania symboli:** latarnia y 158–222, beczka y 90–134 (odstęp 24 ≥ 22 = pół mniejszego), skrzynia x 77–133 y −52..4, strzałki ≥ 40 px od symboli.
3. **Każdy element czyjś albo neutralny:** tabliczki i deski mają lampki w kolorze misji, reszta neutralna.
4. **Gęstość w grupach:** 17 elementów w 4 grupach (góra, dach+latarnia, skrzynia, orbity), puste pole między skrzynią a dachem i nad slingami.

## Odzew (każde trafienie: światło, dźwięk, punkty)

| element | światło | dźwięk | punkty |
|---|---|---|---|
| deska skrzyni | zatrzaśnięty pierścień `warn` + błysk | `wood_knock`, `tick` przy postępie | StandupTarget score |
| tabliczka beczki | litera gaśnie/zapala się w `spark` | `wood_knock`, `tick` | 50 |
| bumper | błysk i skala 1.25 | `wood_knock` | 100 |
| drzwi | — (obrót) | `wood_creak` | 50 / obrót |
| latarnia | symbol `ready` → `lit` | `match_strike`, `flame_whoosh`, `light_on` | 2000 |
| skill shot | tor | `chime_chord` | 1000 |

## Scena ukończenia misji

Mission `showOff: true`: światła biegną z każdego elementu do symbolu (80 ms odstępu), `chime_chord` + haptyka `item_get`, symbol błyska 600 ms i zostaje `done`. Każdy nowy element misji: `tick` + puls symbolu 260 ms, więc postęp widać zawsze (lampki na elementach + jasność symbolu). Nagroda (zapałki/klucz) mówi narrator, punkty pokazuje floater.

## Liczby (ShotTest, 120 strzałów/łapkę, 1500–1900 px/s)

- Stan `lit`: Schody 10% (lewa 20%), latarnia 11.7%, skrzynia 45%, każda tabliczka 2–10% (misja beczek > 10%), stuck 0, escaped 0.
- Stan `dark`: Schody 0% (fizycznie zamknięte), stuck 0, escaped 0.
- QuestWalk floor=1: ALL OK. CoreCheck: przechodzi (w tym klapa sufitu 1900 px/s).

## Do przeniesienia po akceptacji

- `TargetBank.lightColor/paintColor` (domyślnie stare kolory) — użyć na innych piętrach.
- `Mission.showOff`, kolory misji, `restore()` — włączyć na f2–f10.
- **Błąd kitu:** `Insert` wewnątrz `Body` (KickoutHole.symbol, Bumper.symbol) rysuje się przesunięty o (−r, −r). Na L1 obejście: symbol latarni jako osobny `Insert` na poziomie piętra. Naprawić w kicie i sprawdzić wszystkie piętra.
- `Kit.anchorOf` na ciałach Box2D przed pierwszym krokiem świata daje złe środki; L1 używa pustych `Item`-znaczników w miejscach elementów jako `elements` misji.
- Kickback na lewym outlane (`FloorFrame.leftOutlane`, Sonnet) — po zatwierdzeniu L1 podpiąć pod skill shot (kod już woła `chargeKickback()`, jeśli istnieje).
