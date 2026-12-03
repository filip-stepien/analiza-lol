// Sprawozdanie z projektu "Analiza i wizualizacja danych".
// Kompilacja: typst compile sprawozdanie.typ  (w katalogu sprawozdanie/)

#let autor = "Filip Stępień"
#let przedmiot = "Analiza i wizualizacja danych – projekt"
#let uczelnia = "Politechnika Świętokrzyska"
#let wydzial = "Wydział Elektrotechniki, Automatyki i Informatyki"
#let kierunek = "Informatyka"
#let data = "grudzień 2026"

#set document(title: "Sprawozdanie – analiza meczów League of Legends", author: autor)
#set text(lang: "pl", size: 11pt)
#set page(paper: "a4", margin: (x: 2.3cm, y: 2.5cm))
#set par(justify: true, leading: 0.65em, spacing: 1em)
#set heading(numbering: "1.1.")
#show heading.where(level: 1): it => { pagebreak(weak: true); v(0.4em); it; v(0.4em) }
#show heading: set block(above: 1.3em, below: 0.8em)
#set figure(gap: 0.8em)
#show figure: set block(breakable: false, above: 1.3em, below: 1.3em)
#show figure.caption: set text(size: 9.5pt)
#show figure.where(kind: table): set figure.caption(position: top)
#set table(
  stroke: (x, y) => if y == 0 { (top: 0.8pt, bottom: 0.5pt) },
  inset: (x: 5pt, y: 3.6pt),
  fill: (x, y) => if y == 0 { luma(238) } else if calc.even(y) { luma(250) },
)
#show table: set text(size: 9pt)
#show table.cell.where(y: 0): strong
#show raw.where(block: false): set text(size: 0.92em)

#let rys(plik, podpis, szer: 100%) = figure(image("rysunki/" + plik, width: szer), caption: podpis)
#let tab(podpis, t) = figure(t, caption: podpis, kind: table)

// --- strona tytułowa --------------------------------------------------------------------------
#page(numbering: none)[
  #align(center)[
    #v(2cm)
    #text(size: 14pt, weight: "bold", uczelnia) \
    #text(size: 12pt, wydzial) \
    #v(0.3cm)
    #text(size: 11pt, przedmiot)
    #v(4cm)
    #text(size: 22pt, weight: "bold")[Analiza statystyczna i eksploracyjna \ meczów League of Legends]
    #v(0.6cm)
    #text(size: 13pt)[Przewidywanie zwycięzcy na podstawie stanu gry po 10 minutach \ (rankingowe mecze Diamond, serwer EUW)]
    #v(1fr)
    #grid(columns: (auto, auto), column-gutter: 1em, row-gutter: 0.6em, align: (right, left),
      [Autor:], [*#autor*],
      [Kierunek:], kierunek,
    )
    #v(2cm)
    #data
  ]
]

#set page(numbering: "1")
#counter(page).update(1)
#outline(title: "Spis treści", depth: 2, indent: auto)

// =============================================================================================
= Wprowadzenie

League of Legends (LoL) to drużynowa gra komputerowa z gatunku MOBA (_multiplayer online battle arena_ –
wieloosobowa arena bitewna). Dwie pięcioosobowe drużyny, nazywane od koloru bazy niebieską i czerwoną,
rywalizują o zniszczenie głównej budowli w bazie przeciwnika. Każdy gracz steruje jedną postacią
(bohaterem), która w trakcie meczu staje się silniejsza dzięki dwóm zasobom: *złotu*, za które kupuje się
przedmioty wzmacniające postać, oraz *doświadczeniu*, które podnosi poziom postaci i odblokowuje jej
umiejętności. Oba zasoby zdobywa się m.in. za pokonywanie przeciwników i kontrolowanych przez grę
jednostek, a drużyna, która zgromadzi ich więcej, ma przewagę w dalszej części meczu. Mecz trwa zwykle
25–35 minut, a jego pierwsze 10 minut nazywa się wczesną fazą gry.

Tematem projektu jest *analiza stanu gry po 10. minucie w rankingowych meczach wysokiego poziomu
(Diamond I – Master)*. Projekt odpowiada na trzy pytania:

+ jakie są rozkłady statystyk drużyn po 10 minutach i jakie zależności występują między nimi
  (analiza statystyczna);
+ które czynniki najsilniej wiążą się z wygraną;
+ czy na podstawie stanu gry po 10 minutach da się przewidzieć zwycięzcę meczu metodami inteligencji
  obliczeniowej, z jaką dokładnością i które informacje są do tego potrzebne (analiza eksploracyjna).

Temat wybrano, ponieważ dostępny zbiór danych jest kompletny, dobrze opisany i duży (prawie 10 tys.
meczów), zawiera zarówno zmienne liczbowe, jak i zmienne typu tak/nie, a pytanie o przewidywalność wyniku
ma jasną interpretację: jeśli wynik da się przewidzieć wcześnie, to wczesna faza gry w dużej mierze
rozstrzyga o zwycięstwie.

// =============================================================================================
= Przegląd literatury i technologii

== Przewidywanie wyników w grach MOBA

Przewidywanie zwycięzcy w grach MOBA jest aktywnym obszarem badań, rozwijanym głównie na przykładzie
gier Dota 2, League of Legends oraz mobilnej gry Honor of Kings. W literaturze rozróżnia się dwa podejścia
@yang2020: *predykcję przed meczem*, opartą na składach drużyn, wybranych postaciach i historii graczy,
oraz *predykcję w trakcie meczu*, opartą na bieżącym stanie gry (złoto, doświadczenie, zabójstwa,
zdobyte cele). Niniejszy projekt należy do drugiej grupy – wykorzystuje stan gry z 10. minuty.

Hodge i in. analizowali predykcję zwycięzcy w grze Dota 2, najpierw w meczach graczy o różnych rangach
@hodge2017, a następnie w meczach profesjonalnych @hodge2021. Praca @hodge2021 zawiera także
uporządkowany przegląd literatury dotyczącej predykcji w Dota 2; autorzy raportują dokładność do 85% już
po 5 minutach gry profesjonalnych drużyn. Yang i in. @yang2020 zaproponowali interpretowalny model
predykcji w czasie rzeczywistym dla Honor of Kings, czyli taki, który oprócz przewidywania wskazuje,
które czynniki o nim zdecydowały.

W przypadku League of Legends Do i in. @do2021 pokazali, że już po wyborze postaci (przed rozpoczęciem
meczu) wynik meczu rankingowego można przewidzieć z dokładnością powyżej 75%, wykorzystując
doświadczenie graczy z wybranymi postaciami – jest to informacja, której nie zawiera analizowany w tym
projekcie zbiór. Praca @lol_realtime2023 dotyczy predykcji w czasie rzeczywistym na podstawie danych
z przebiegu meczu; jej autorzy wskazują, że we wczesnej fazie gry najlepiej sprawdzają się regresja
logistyczna i gradient boosting (metody te opisano w rozdz. 9).

Z przeglądu wynika, że dane z wczesnej fazy gry niosą istotną informację o wyniku, w literaturze stosuje
się szerokie spektrum modeli – od prostych modeli liniowych po sieci neuronowe – a wyniki różnych prac
nie są bezpośrednio porównywalne, ponieważ dotyczą różnych gier, poziomów rozgrywek i momentów meczu.
Z tego powodu w projekcie nie przyjęto z góry jednej metody, lecz porównano kilka metod różnych rodzajów
na tym samym zbiorze i w tych samych warunkach.

== Metody analizy

Część statystyczna opiera się na klasycznych narzędziach statystyki opisowej, współczynniku korelacji
liniowej Pearsona oraz prostej regresji liniowej. Część eksploracyjna wykorzystuje metody uczenia
maszynowego, opisane m.in. w @hastie2009. Uczenie maszynowe to dział inteligencji obliczeniowej,
w którym program nie dostaje gotowych reguł postępowania, lecz sam wyznacza je na podstawie przykładów –
tutaj na podstawie tysięcy meczów o znanym wyniku. Wykorzystano regresję logistyczną, naiwny
klasyfikator Bayesa, metodę k najbliższych sąsiadów @cover1967, drzewa decyzyjne @breiman1984,
las losowy @breiman2001, gradient boosting @friedman2001 oraz sieć neuronową uczoną metodą propagacji
wstecznej @rumelhart1986 z optymalizatorem Adam @kingma2015. Do porównania modeli zastosowano test
McNemara @mcnemar1947, a do oszacowania niepewności wyników – przedział ufności Wilsona @wilson1927.
Wszystkie te pojęcia i metody wyjaśniono w rozdziałach, w których zostały użyte.

== Wykorzystane technologie

Oprogramowanie napisano w języku Python, który jest obecnie standardem w analizie danych – dysponuje
dojrzałymi, powszechnie używanymi bibliotekami do obliczeń statystycznych, uczenia maszynowego
i wizualizacji. Powtarzalne elementy części eksploracyjnej wydzielono do osobnych modułów (pakiet `lol_ml`).

#tab([Wykorzystane technologie],
  table(columns: (auto, 1fr), align: (left, left),
    [Narzędzie], [Zastosowanie w projekcie],
    [Python 3.13], [język implementacji],
    [pandas @mckinney2010], [wczytywanie, walidacja i przekształcanie danych tabelarycznych, statystyki opisowe],
    [NumPy @harris2020], [obliczenia numeryczne na tablicach liczb],
    [SciPy @virtanen2020], [korelacja Pearsona z testem istotności, regresja liniowa, testy statystyczne],
    [scikit-learn @pedregosa2011], [modele uczenia maszynowego, walidacja krzyżowa, miary jakości],
    [matplotlib @hunter2007, seaborn @waskom2021], [wizualizacje],
    [pytest], [testy jednostkowe],
    [uv], [instalacja Pythona i bibliotek w ściśle określonych wersjach (odtwarzalność wyników)],
    [kagglehub], [automatyczne pobranie zbioru danych z serwisu Kaggle],
    [Typst], [przygotowanie niniejszego sprawozdania],
  ))

// =============================================================================================
= Dane – wybór i prezentacja

== Źródło danych

Wykorzystano publicznie dostępny zbiór *League of Legends Diamond Ranked Games (10 min)* z serwisu Kaggle
@kaggle_dataset. Zbiór zawiera *9879 rankingowych meczów* z europejskiego serwera EUW, rozegranych przez
graczy o randze od Diamond I do Master, czyli przez ok. 0,1% najlepszych graczy. Wybór meczów
wysokiego poziomu jest korzystny dla analizy: gracze popełniają mniej przypadkowych błędów, więc
statystyki lepiej odzwierciedlają rzeczywiste przewagi drużyn.

Każdy wiersz zbioru – nazywany dalej *rekordem* – opisuje jeden mecz, a dokładnie stan gry *po 10. minucie*,
osobno dla drużyny niebieskiej (kolumny z przedrostkiem `blue`) i czerwonej (`red`). Każda kolumna to
*zmienna*, czyli jedna cecha opisująca mecz, np. liczba zabójstw drużyny niebieskiej. Szczególną rolę pełni
*zmienna celu* `blueWins` – wielkość, którą chcemy wyjaśnić i przewidzieć: przyjmuje wartość 1, gdy mecz
wygrała drużyna niebieska, i 0, gdy wygrała czerwona.

== Opis zmiennych

Zbiór liczy 40 kolumn: identyfikator meczu (`gameId`), zmienną celu oraz po 19 zmiennych dla każdej drużyny.
Opisują one najważniejsze elementy rozgrywki. *Zabójstwo* to pokonanie postaci przeciwnika (daje złoto
i doświadczenie), a *asysta* – udział w zabójstwie dokonanym przez kolegę z drużyny. *Pierwsza krew*
(_first blood_) to pierwsze zabójstwo w meczu, za które gra przyznaje dodatkowe złoto. *Stwory* (_minions_)
to sterowane przez grę jednostki, które maszerują trzema ścieżkami mapy (alejami) i są głównym, stałym
źródłem złota; *dżungla* to obszar między alejami z neutralnymi potworami, które również dają złoto
i doświadczenie. *Smok* i *Herold* to tzw. potwory epickie – silne potwory, których pokonanie daje
całej drużynie trwałą premię; przed 10. minutą pojawia się tylko po jednym z nich. *Wieże* to budowle
broniące alej, a *wardy* – totemy stawiane na mapie, które dają widoczność jej fragmentu.

#tab([Zmienne zbioru danych (każda występuje w wersji `blue` i `red`)],
  table(columns: (auto, 1fr, auto), align: (left, left, left),
    [Zmienna], [Znaczenie], [Typ],
    [`WardsPlaced`, `WardsDestroyed`], [postawione / zniszczone wardy], [liczba całk.],
    [`FirstBlood`], [czy drużyna zdobyła pierwszą krew], [binarna],
    [`Kills`, `Deaths`, `Assists`], [zabójstwa, śmierci i asysty drużyny], [liczba całk.],
    [`EliteMonsters`], [zabite potwory epickie (= `Dragons` + `Heralds`)], [liczba całk.],
    [`Dragons`, `Heralds`], [czy drużyna zabiła smoka / Herolda], [binarna],
    [`TowersDestroyed`], [zniszczone wieże przeciwnika], [liczba całk.],
    [`TotalGold`, `GoldPerMin`], [złoto drużyny łącznie i na minutę], [liczba],
    [`AvgLevel`], [średni poziom postaci w drużynie], [liczba (co 0,2)],
    [`TotalExperience`], [łączne doświadczenie drużyny], [liczba całk.],
    [`TotalMinionsKilled`, `CSPerMin`], [zabite stwory, łącznie i na minutę], [liczba],
    [`TotalJungleMinionsKilled`], [zabite potwory w dżungli], [liczba całk.],
    [`GoldDiff`, `ExperienceDiff`], [różnica złota / doświadczenia względem przeciwnika], [liczba całk.],
  ))

Większość zmiennych to *zmienne numeryczne* – ich wartości są liczbami, na których sensowne są działania
arytmetyczne (np. średnia liczba zabójstw). Część to *zmienne binarne*, przyjmujące tylko dwie wartości:
1 (tak) lub 0 (nie), np. czy drużyna zabiła smoka.

== Podstawowe charakterystyki zbioru

Zbiór nie zawiera brakujących wartości ani zduplikowanych rekordów (powtórzonych wierszy lub
identyfikatorów meczów), a wszystkie kolumny są numeryczne.

Klasy zmiennej celu są zrównoważone. *Klasa* to jedna z możliwych wartości zmiennej celu – tutaj
„wygrali niebiescy” i „wygrali czerwoni”. Drużyna niebieska wygrała *4930* meczów (49,9%), czerwona –
*4949* (50,1%). Zrównoważenie klas ułatwia analizę: gdyby np. niebiescy wygrywali 80% meczów, nawet metoda
zawsze typująca niebieskich miałaby 80% trafień, co utrudniałoby ocenę, czy jakaś metoda rzeczywiście coś
wykrywa.

Część kolumn jest *pochodna*, czyli wyliczona z innych kolumn: `GoldDiff` to różnica złota obu drużyn,
`GoldPerMin` to złoto podzielone przez 10 minut, `EliteMonsters` to suma smoków i Heroldów, a liczba
śmierci jednej drużyny jest równa liczbie zabójstw drugiej. Takie kolumny nie wnoszą nowej informacji,
ale pozwalają sprawdzić spójność danych (rozdz. 4.2) i trzeba je uwzględnić przy doborze danych
wejściowych modeli (rozdz. 8).

// =============================================================================================
= Analiza statystyczna – projekt i implementacja

== Przebieg analizy

Analizę statystyczną zaprojektowano jako ciąg etapów, w którym każdy kolejny etap korzysta z wyników
poprzedniego:

+ wstępna obróbka danych numerycznych i symbolicznych – sprawdzenie poprawności rekordów, czyszczenie
  i uzupełnianie braków;
+ statystyki opisowe zmiennych;
+ współczynnik korelacji liniowej Pearsona dla wybranych par zmiennych;
+ prosta regresja liniowa z wyznaczeniem wzoru;
+ wizualizacje: wykresy kołowe i słupkowe, szereg czasowy z predykcją, histogramy, wykresy pudełkowe,
  wiolinowe oraz wykresy rozrzutu z prostą regresji.

Obróbka danych musi poprzedzać pozostałe etapy, ponieważ błędne wartości zniekształcają wszystkie
obliczane na ich podstawie wielkości – np. jedna nierealnie duża wartość potrafi znacząco zawyżyć średnią.

== Wstępna obróbka danych

=== Reguły poprawności rekordów

Pierwszym krokiem jest *walidacja*, czyli sprawdzenie, czy każdy rekord spełnia warunki, które muszą być
prawdziwe dla poprawnych danych. Ponieważ zbiór nie zawiera braków, błędy mogły mieć jedynie postać
wartości niemożliwych lub wzajemnie sprzecznych. Reguły wyprowadzono z zasad gry (tzw. reguły
dziedzinowe).

*Zakresy wartości:*
- liczności (zabójstwa, stwory, wieże itd.) są nieujemnymi liczbami całkowitymi;
- poziom postaci mieści się w przedziale 1–18;
- każdy z 5 graczy rozpoczyna grę z 500 sztukami złota, więc drużyna ma co najmniej 2500 sztuk złota;
- w ciągu 10 minut drużyna może zabić co najwyżej 2 potwory epickie (smoka i Herolda);
- `AvgLevel` jest średnią z poziomów 5 postaci, a poziomy są liczbami całkowitymi, więc wartość musi być
  wielokrotnością 0,2;
- drużyna stawia najwyżej 100 wardów w ciągu 10 minut – odpowiada to dwóm wardom na gracza na minutę,
  podczas gdy gra pozwala każdemu graczowi utrzymywać na mapie tylko kilka wardów jednocześnie; wyższe
  wartości uznano więc za błędy zapisu danych.

*Zmienne binarne* (`blueWins`, `FirstBlood`, `Dragons`, `Heralds`) przyjmują wyłącznie wartości 0 lub 1
(przed 10. minutą pojawia się tylko jeden smok i jeden Herold).

*Spójność między kolumnami:*
- liczba zabójstw jednej drużyny jest równa liczbie śmierci drugiej;
- pierwszą krew zdobywa dokładnie jedna drużyna, która musi mieć co najmniej jedno zabójstwo;
- `EliteMonsters = Dragons + Heralds`, `GoldPerMin = TotalGold / 10`, `CSPerMin = TotalMinionsKilled / 10`;
- `GoldDiff` i `ExperienceDiff` są równe różnicy odpowiednich wartości drużyn, a `redGoldDiff = −blueGoldDiff`;
- liczba asyst nie przekracza czterokrotności liczby zabójstw (w zabójstwie asystuje najwyżej 4 pozostałych
  graczy drużyny).

=== Wynik walidacji

Wszystkie reguły spójności oraz reguły dotyczące typów i zakresów były spełnione z jednym wyjątkiem –
nierealnej liczby postawionych wardów (do 250 i 276 wardów). Błędne wartości wystąpiły w *216 meczach*,
co stanowi ok. 2,2% rekordów i ok. 1% wartości w każdej z dwóch kolumn.

#tab([Reguły naruszone w surowych danych],
  table(columns: (1fr, auto, auto), align: (left, left, right),
    [Reguła], [Kolumna], [Liczba rekordów],
    [wartość poza zakresem [0, 100]], [`blueWardsPlaced`], [108],
    [wartość poza zakresem [0, 100]], [`redWardsPlaced`], [109],
  ))

=== Czyszczenie danych i uzupełnianie braków

*Czyszczenie danych* polega na usunięciu lub poprawieniu wartości uznanych za błędne. Usunięcie całych
rekordów oznaczałoby utratę pozostałych, poprawnych informacji o 216 meczach, dlatego błędne wartości
potraktowano jak brakujące i *uzupełniono* je wartością zastępczą. Zaimplementowano funkcję, która
wykrywa błędne lub brakujące wartości (na podstawie powyższych reguł) i zastępuje je jedną z trzech wartości:

- *średnią* poprawnych wartości kolumny,
- *medianą* poprawnych wartości kolumny – wartością środkową: po uporządkowaniu wartości od najmniejszej
  do największej połowa z nich jest nie większa, a połowa nie mniejsza od mediany,
- *losową wartością z zadanego zakresu* – z przedziału od kwantyla rzędu 0,1 do kwantyla rzędu 0,9
  poprawnych wartości kolumny (kwantyle wyjaśniono w rozdz. 4.3), czyli z przedziału, w którym mieści się
  środkowe 80% typowych wartości.

Nowa wartość jest zaokrąglana do dokładności danej kolumny (liczby całkowite, `AvgLevel` co 0,2),
a zmieniane są wyłącznie komórki oznaczone jako błędne.

Zastosowano *medianę*. Rozkład liczby wardów jest *prawoskośny*: w większości meczów drużyny stawiają
kilkanaście wardów, ale nieliczne mecze mają wartości wielokrotnie większe, tworzące długi „ogon”
po prawej stronie rozkładu. Średnia jest wrażliwa na takie skrajne wartości, a mediana nie, więc lepiej
opisuje typowy mecz. Widać to w tabeli: usunięcie błędnych wartości zmieniło średnią i odchylenie
standardowe, a mediana pozostała równa 16. Wartość losowa nie została wybrana, ponieważ wprowadza
do danych przypadkowość, a przy ok. 1% zastępowanych wartości nie daje istotnych korzyści.

#tab([Liczba postawionych wardów (`blueWardsPlaced`) przed i po czyszczeniu],
  table(columns: (1fr, auto, auto, auto, auto), align: (left, right, right, right, right),
    [], [Średnia], [Mediana], [Odch. std], [Maksimum],
    [przed czyszczeniem], [22,29], [16], [18,02], [250],
    [po czyszczeniu], [21,01], [16], [13,47], [100],
  ))

Po czyszczeniu walidację uruchomiono ponownie – żaden rekord nie narusza już reguł.

=== Dane symboliczne

*Zmienne symboliczne* (kategoryczne) to zmienne, których wartości są nazwami kategorii, a nie liczbami –
np. „który zespół zdobył pierwszą krew: Niebiescy / Czerwoni”. Na takich wartościach nie wykonuje się
działań arytmetycznych, lecz zlicza się, ile rekordów należy do każdej kategorii. Zbiór zapisuje te
informacje jako pary zmiennych binarnych (`blueFirstBlood`, `redFirstBlood`), dlatego utworzono z nich
zmienne symboliczne opisujące cały mecz. Umożliwiło to zliczenie rekordów w kategoriach (wykresy kołowe
i słupkowe) oraz porównywanie grup meczów, np. wygranych z przegranymi. Zmienną „przewaga złota”
utworzono przez podział różnicy złota na przedziały o granicach ±1000 i ±3000 sztuk. Różnica do 1000 sztuk
odpowiada mniej więcej przewadze dwóch zabójstw (rozdz. 4.5), więc mecz uznano wtedy za wyrównany,
a próg 3000 wyodrębnia mecze z wyraźnie dużą przewagą – ok. 10% meczów po każdej stronie. Wartość równa
granicy trafia do przedziału leżącego po jej prawej stronie (np. przewaga dokładnie 1000 sztuk należy
do kategorii „Niebiescy 1–3k”). Kategorie mają naturalny porządek (od dużej przewagi czerwonych do dużej
przewagi niebieskich), więc jest to zmienna porządkowa. Podział na kategorie upraszcza dane – mecze
z przewagą 1100 i 2900 sztuk trafiają do jednej grupy – dlatego służy wyłącznie do zliczeń
i wykresów, a obliczenia (korelacja, regresja, modele) korzystają z pełnej różnicy złota. Sprawdzono, że wszystkie zmienne przyjmują wyłącznie
dozwolone wartości.

#tab([Zmienne symboliczne i liczebności kategorii],
  table(columns: (auto, 1fr), align: (left, left),
    [Zmienna], [Kategorie (liczba meczów)],
    [zwycięzca], [Niebiescy (4930), Czerwoni (4949)],
    [pierwsza krew], [Niebiescy (4987), Czerwoni (4892)],
    [pierwszy smok], [Niebiescy (3576), Czerwoni (4081), brak (2222)],
    [Herold], [Niebiescy (1857), Czerwoni (1581), brak (6441)],
    [przewaga złota], [Czerwoni 3k+ (1039), Czerwoni 1–3k (2251), wyrównana do 1k (3246),
                       Niebiescy 1–3k (2290), Niebiescy 3k+ (1053)],
  ))

== Statystyki opisowe

*Statystyki opisowe* to liczby, które streszczają rozkład zmiennej, czyli to, jakie wartości przyjmuje
i jak często. Zamiast przeglądać prawie 10 tys. wartości, opisuje się je kilkoma liczbami mówiącymi,
jakie wartości są typowe i jak bardzo wartości się od siebie różnią. Dla każdej zmiennej numerycznej
wyznaczono:

- *minimum i maksimum* – najmniejszą i największą wartość; ich różnica to *rozstęp*, czyli zakres
  przyjmowanych wartości;
- *średnią arytmetyczną* – sumę wartości podzieloną przez ich liczbę $n$:
  $macron(x) = 1/n sum_(i=1)^n x_i$;
- *odchylenie standardowe* – przeciętną odległość wartości od średniej; małe odchylenie oznacza, że
  wartości skupiają się blisko średniej, duże – że są mocno rozproszone. Obliczono je jako odchylenie
  z próby, $s = sqrt(1/(n-1) sum_(i=1)^n (x_i - macron(x))^2)$, ponieważ analizowane mecze są tylko
  próbką wszystkich rozgrywanych meczów, a dzielenie przez $n - 1$ zamiast $n$ koryguje systematyczne
  zaniżenie rozproszenia szacowanego z próby;
- *medianę* – wartość środkową (definicja w rozdz. 4.2);
- *kwartyle Q1 i Q3* – wartości, poniżej których leży odpowiednio 25% i 75% obserwacji; między nimi
  mieści się środkowa połowa wartości, a ich różnica (rozstęp międzykwartylowy, IQR) jest miarą
  rozproszenia odporną na wartości skrajne;
- *kwantyle rzędu 0,1 i 0,9* – wartości, poniżej których leży odpowiednio 10% i 90% obserwacji; między
  nimi mieści się 80% wartości, czyli zakres „typowych” wartości bez skrajności. Kwartyle i mediana są
  szczególnymi przypadkami kwantyli (rzędu 0,25, 0,75 i 0,5).

Tabela przedstawia wyniki dla zmiennych drużyny niebieskiej; statystyki drużyny czerwonej są niemal
identyczne.

#tab([Statystyki opisowe zmiennych drużyny niebieskiej (po czyszczeniu)],
  table(columns: (auto, ..range(9).map(_ => 1fr)), align: (left, ..range(9).map(_ => right)),
    [Zmienna], [Min], [Max], [Średnia], [Odch. std], [Mediana], [Q1], [Q3], [q#sub[0,1]], [q#sub[0,9]],
    [`WardsPlaced`], [5], [100], [21,01], [13,47], [16], [14], [20], [13], [39],
    [`WardsDestroyed`], [0], [27], [2,83], [2,18], [3], [1], [4], [1], [5],
    [`Kills`], [0], [22], [6,18], [3,01], [6], [4], [8], [3], [10],
    [`Deaths`], [0], [22], [6,14], [2,93], [6], [4], [8], [3], [10],
    [`Assists`], [0], [29], [6,65], [4,07], [6], [4], [9], [2], [12],
    [`Dragons`], [0], [1], [0,36], [0,48], [0], [0], [1], [0], [1],
    [`Heralds`], [0], [1], [0,19], [0,39], [0], [0], [0], [0], [1],
    [`TotalGold`], [10730], [23701], [16503], [1535], [16398], [15416], [17459], [14646], [18496],
    [`AvgLevel`], [4,6], [8,0], [6,92], [0,31], [7,0], [6,8], [7,2], [6,6], [7,2],
    [`TotalExperience`], [10098], [22224], [17928], [1201], [17951], [17168], [18724], [16393], [19429],
    [`TotalMinionsKilled`], [90], [283], [216,7], [21,9], [218], [202], [232], [188], [244],
    [`TotalJungleMinions.`], [0], [92], [50,5], [9,9], [50], [44], [56], [39], [64],
    [`GoldDiff`], [−10830], [11467], [14], [2453], [14], [−1586], [1596], [−3078], [3072],
    [`ExperienceDiff`], [−9333], [8348], [−34], [1920], [−28], [−1291], [1212], [−2456], [2386],
  ))

Przykładowo, drużyna niebieska miała po 10 minutach średnio 6,18 zabójstwa; w połowie meczów miała ich
nie więcej niż 6 (mediana), a w 80% meczów – od 3 do 10 (kwantyle 0,1 i 0,9). Dla zmiennych binarnych
średnia jest odsetkiem meczów, w których zmienna wynosi 1 – np. drużyna niebieska zabiła smoka w 36%
meczów; mediana i kwartyle takiej zmiennej mogą wynosić tylko 0 lub 1, więc niosą niewiele informacji
i właściwą miarą jest dla niej średnia. Średnie różnice złota i doświadczenia są bliskie zeru, a mediana jest prawie równa średniej,
co oznacza, że rozkłady są symetryczne i żadna strona mapy nie ma systematycznej przewagi. Dla wardów
średnia (21) jest wyraźnie większa od mediany (16), co potwierdza prawoskośność tego rozkładu.

Aby sprawdzić, czym mecze wygrane różniły się od przegranych już po 10 minutach, te same statystyki
policzono osobno dla obu grup meczów:

#tab([Średnie wartości wybranych zmiennych drużyny niebieskiej w zależności od zwycięzcy meczu],
  table(columns: (1fr, auto, auto), align: (left, right, right),
    [Zmienna], [Wygrali niebiescy], [Wygrali czerwoni],
    [`GoldDiff` – różnica złota], [+1271], [−1237],
    [`ExperienceDiff` – różnica doświadczenia], [+908], [−972],
    [`Kills` – zabójstwa], [7,20], [5,17],
    [`Deaths` – śmierci], [5,14], [7,13],
    [`Assists` – asysty], [7,77], [5,52],
    [`TotalGold` – złoto], [17145], [15864],
    [`AvgLevel` – średni poziom], [7,03], [6,81],
    [`TotalMinionsKilled` – stwory], [221,6], [211,8],
    [`WardsPlaced` – postawione wardy], [21,10], [20,91],
    [`Dragons` – odsetek meczów ze smokiem], [46,5%], [25,9%],
  ))

W meczach wygranych drużyna niebieska miała po 10 minutach średnio ok. 1270 sztuk złota przewagi,
a w przegranych – podobną stratę. Wyraźne różnice dotyczą też zabójstw, śmierci i smoków, natomiast
liczba postawionych wardów jest w obu grupach praktycznie taka sama.

== Współczynnik korelacji liniowej Pearsona

*Korelacja* opisuje, czy dwie zmienne zmieniają się razem: czy wyższym wartościom jednej towarzyszą
zwykle wyższe (lub niższe) wartości drugiej. *Współczynnik korelacji liniowej Pearsona* $r$ mierzy siłę
i kierunek takiej zależności, przy czym wykrywa zależności liniowe, czyli takie, w których punkty
na wykresie układają się wzdłuż linii prostej. Przyjmuje wartości od −1 do 1: $r = 1$ oznacza, że
punkty leżą idealnie na rosnącej prostej, $r = -1$ – na malejącej, a $r = 0$ – brak zależności liniowej.
Wartość dodatnia oznacza, że zmienne rosną razem, ujemna – że gdy jedna rośnie, druga maleje.
Współczynnik oblicza się ze wzoru:

$ r_(x y) = (sum_i (x_i - macron(x))(y_i - macron(y))) / (sqrt(sum_i (x_i - macron(x))^2) dot sqrt(sum_i (y_i - macron(y))^2)) $

Licznik jest dodatni, gdy obie zmienne jednocześnie przyjmują wartości powyżej (lub jednocześnie poniżej)
swoich średnich, a mianownik normuje wynik do przedziału [−1, 1], dzięki czemu nie zależy on od jednostek
zmiennych (złoto liczone w tysiącach i zabójstwa liczone w jednostkach dają porównywalne $r$). Gdy jedna
ze zmiennych jest binarna (np. `blueWins`), współczynnik Pearsona jest równoważny tzw. korelacji
punktowo-dwuseryjnej i mówi, jak bardzo wartości drugiej zmiennej różnią się między meczami wygranymi
a przegranymi. Należy pamiętać, że korelacja nie dowodzi związku przyczynowego – mówi jedynie,
że zmienne występują razem.

Dla każdego współczynnika sprawdzono, czy jest *istotny statystycznie*, czyli czy zależność nie mogła
powstać przypadkiem. Służy do tego test statystyczny: zakłada się *hipotezę zerową*, że w rzeczywistości
zależności nie ma ($rho = 0$, gdzie $rho$ to prawdziwa korelacja we wszystkich meczach), i oblicza
*p-value* – prawdopodobieństwo otrzymania na próbie współczynnika co najmniej tak dalekiego od zera,
gdyby hipoteza zerowa była prawdziwa. Jeśli p-value jest mniejsze od przyjętego *poziomu istotności*
0,05, hipotezę zerową się odrzuca i uznaje korelację za istotną; poziom 0,05 oznacza akceptację 5% ryzyka,
że uznamy za istotną zależność, która powstała przypadkiem. Zastosowano test t dla współczynnika
korelacji: oblicza się statystykę $t = r sqrt(n - 2) \/ sqrt(1 - r^2)$, która przy prawdziwej hipotezie
zerowej ma rozkład t-Studenta o $n - 2$ stopniach swobody, i z tego rozkładu odczytuje się p-value.
Zapis „p < 0,001” w tabeli oznacza, że p-value jest tak małe, że jego dokładna wartość nie ma znaczenia –
korelacja jest istotna przy każdym typowo stosowanym poziomie istotności. Ze wzoru widać, że statystyka
rośnie wraz z $sqrt(n)$, dlatego przy prawie 10 tys. meczów istotne okazują się nawet słabe zależności
(wystarczy |r| powyżej ok. 0,02), a ważniejsza od samej istotności jest siła korelacji. Odwrotnie,
brak istotności nie dowodzi braku związku – oznacza jedynie, że dane nie wykazały zależności liniowej. Do opisu siły korelacji przyjęto progi: |r| < 0,1 – znikoma, < 0,3 – słaba,
< 0,5 – umiarkowana, < 0,7 – silna, ≥ 0,7 – bardzo silna.

Pary zmiennych dobrano tak, aby odpowiedzieć na trzy pytania: czy zmienne opisujące przewagę niosą tę
samą informację (np. przewaga złota i doświadczenia), skąd drużyna bierze złoto (zabójstwa, stwory)
oraz co wiąże się z wygraną.

#tab([Współczynnik korelacji Pearsona dla wybranych par zmiennych],
  table(columns: (auto, auto, auto, auto, 1fr), align: (left, left, right, right, left),
    [X], [Y], [r], [p-value], [Interpretacja],
    [`blueKillsDiff`], [`blueGoldDiff`], [0,917], [< 0,001], [bardzo silna, dodatnia],
    [`blueAvgLevel`], [`blueTotalExperience`], [0,901], [< 0,001], [bardzo silna, dodatnia],
    [`blueGoldDiff`], [`blueExperienceDiff`], [0,895], [< 0,001], [bardzo silna, dodatnia],
    [`blueKills`], [`blueTotalGold`], [0,889], [< 0,001], [bardzo silna, dodatnia],
    [`blueGoldDiff`], [`blueWins`], [0,511], [< 0,001], [silna, dodatnia],
    [`blueKills`], [`blueWins`], [0,337], [< 0,001], [umiarkowana, dodatnia],
    [`blueDeaths`], [`blueWins`], [−0,339], [< 0,001], [umiarkowana, ujemna],
    [`blueTotalMinionsKilled`], [`blueTotalGold`], [0,285], [< 0,001], [słaba, dodatnia],
    [`blueDragons`], [`blueWins`], [0,214], [< 0,001], [słaba, dodatnia],
    [`blueWardsPlaced`], [`blueWins`], [0,007], [0,479], [znikoma, nieistotna],
    [`blueKills`], [`blueDeaths`], [0,004], [0,688], [znikoma, nieistotna],
  ))

(`blueKillsDiff` to dodana zmienna – różnica zabójstw obu drużyn.) Zmienne opisujące przewagę są ze sobą
bardzo silnie skorelowane (r ≈ 0,9): drużyna, która ma więcej zabójstw, ma zwykle także więcej złota
i doświadczenia. Z wygraną najsilniej wiąże się różnica złota (r = 0,51). Liczba postawionych wardów
nie jest istotnie skorelowana z wynikiem (p = 0,48), a liczba zabójstw drużyny nie ma związku z liczbą
jej śmierci – agresywna gra nie oznacza więc większej liczby własnych strat.

Aby zobaczyć korelacje wszystkich par jednocześnie, sporządzono *macierz korelacji* – tabelę, w której
przecięcie wiersza i kolumny zawiera współczynnik $r$ dla danej pary zmiennych, a kolor komórki odpowiada
jego wartości (niebieski – korelacja dodatnia, czerwony – ujemna, im intensywniejszy, tym silniejsza).
Pokazano tylko dolny trójkąt macierzy, ponieważ jest ona symetryczna ($r_(x y) = r_(y x)$), a na jej
przekątnej znajdują się jedynki – każda zmienna jest idealnie skorelowana sama ze sobą.

#rys("s_korelacje_macierz.png", [Macierz korelacji Pearsona zmiennych drużyny niebieskiej], szer: 88%)

#rys("s_korelacje_z_wygrana.png", [Korelacja zmiennych z wygraną drużyny niebieskiej], szer: 75%)

Zestawienie korelacji wszystkich zmiennych z wygraną (rysunek 2) pokazuje, że z wygraną najsilniej wiążą
się zmienne opisujące *przewagę nad przeciwnikiem* – różnice złota, doświadczenia i zabójstw (r ≈ 0,5) –
a słabiej bezwzględne statystyki jednej drużyny. Zmienne drużyny czerwonej mają korelacje o przeciwnym
znaku, ponieważ to, co pomaga czerwonym, zmniejsza szansę niebieskich.

== Prosta regresja liniowa

*Regresja liniowa* opisuje zależność jednej zmiennej (objaśnianej, $y$) od innej (objaśniającej, $x$)
za pomocą linii prostej $hat(y) = a x + b$, gdzie $hat(y)$ oznacza wartość przewidywaną przez model.
„Prosta” oznacza, że model ma tylko jedną zmienną objaśniającą. Współczynnik $a$ (*nachylenie*) mówi,
o ile średnio zmienia się $y$, gdy $x$ wzrośnie o 1, a $b$ (*wyraz wolny*) – jaka jest przewidywana wartość
$y$, gdy $x = 0$. W odróżnieniu od korelacji, która mówi tylko o sile zależności, regresja daje wzór
pozwalający przewidywać wartości jednej zmiennej na podstawie drugiej.

Współczynniki wyznaczono *metodą najmniejszych kwadratów*. Dla każdego meczu różnica między wartością
rzeczywistą a przewidywaną to *reszta* (błąd dopasowania), a metoda wybiera takie $a$ i $b$, dla których
suma kwadratów reszt jest najmniejsza. Reszty podnosi się do kwadratu, aby błędy dodatnie i ujemne się
nie znosiły oraz aby duże błędy były karane silniej niż małe.

Jakość dopasowania opisano dwiema miarami. *Współczynnik determinacji* $R^2$ to odsetek zmienności $y$,
który wyjaśnia prosta: $R^2 = 1 - (sum (y_i - hat(y)_i)^2) \/ (sum (y_i - macron(y))^2)$, czyli jeden minus
stosunek błędu prostej do błędu, jaki popełnilibyśmy, przewidując zawsze średnią. $R^2 = 1$ oznacza,
że wszystkie punkty leżą na prostej, $R^2 = 0$ – że prosta nie jest lepsza od samej średniej (w prostej
regresji $R^2$ jest równy kwadratowi współczynnika korelacji).
*RMSE* (pierwiastek z błędu średniokwadratowego), $sqrt(1/n sum (y_i - hat(y)_i)^2)$, to typowa wielkość
błędu przewidywania wyrażona w jednostkach zmiennej $y$. Sprawdzono również istotność nachylenia
(hipoteza zerowa: $a = 0$, czyli brak zależności).

Do regresji wybrano pary o najsilniejszej korelacji z poprzedniego rozdziału, w tym parę różnica złota –
wygrana, aby wyrazić siłę związku przewagi złota z wynikiem w zrozumiałych jednostkach. W odróżnieniu
od korelacji regresja nie jest symetryczna – prosta przewidująca $y$ na podstawie $x$ jest inna niż prosta
przewidująca $x$ na podstawie $y$ – dlatego jako zmienną objaśnianą przyjęto zawsze wielkość, którą
chcemy wyjaśnić: złoto wyjaśniano zabójstwami i doświadczeniem, a wygraną – przewagą złota.

#tab([Wyznaczone wzory regresji liniowej (wszystkie nachylenia istotne, p < 0,001)],
  table(columns: (1fr, auto, auto), align: (left, right, right),
    [Wzór regresji], [$R^2$], [RMSE],
    [`blueGoldDiff` = 1,14305 · `blueExperienceDiff` + 52,844], [0,801], [1095,6],
    [`blueTotalGold` = 453,21051 · `blueKills` + 13700,835], [0,790], [703,8],
    [`blueGoldDiff` = 536,22862 · `blueKillsDiff` − 10,392], [0,841], [978,5],
    [`blueWins` = 0,00010 · `blueGoldDiff` + 0,498], [0,261], [0,43],
  ))

Z drugiego wzoru wynika, że drużyna bez zabójstw ma po 10 minutach przewidywane ok. 13 700 sztuk złota,
a każde zabójstwo dodaje średnio ok. *453 sztuki*; drużyna z 10 zabójstwami ma więc przewidywane
ok. 18 230 sztuk, a typowy błąd takiego przewidywania to ok. ±700 sztuk (RMSE). Trzeci wzór pokazuje,
że przewaga w zabójstwach wyjaśnia 84% zmienności przewagi złota ($R^2$ = 0,84). Ponieważ za każde
zabójstwo gra przyznaje złoto, jest to związek wynikający bezpośrednio z zasad gry – przewaga ekonomiczna
bierze się przede wszystkim z zabójstw.

W ostatnim wzorze zmienna objaśniana jest binarna, więc przewidywaną wartość można czytać jako
prawdopodobieństwo wygranej: przy zerowej różnicy złota wynosi ono ok. 0,5, a każde *1000 sztuk złota
przewagi* podnosi je o ok. 0,1, czyli o *10 punktów procentowych* (p.p. – różnica między dwiema
wartościami procentowymi, np. z 50% do 60%). Niskie $R^2$ tego modelu wynika z tego, że $y$ przyjmuje
tylko wartości 0 i 1, a prosta nie może przez nie przechodzić; prosta regresja liniowa jest dla takiej
zmiennej jedynie przybliżeniem (właściwym narzędziem jest regresja logistyczna, opisana w rozdz. 9).

== Wizualizacje

=== Liczebność rekordów w kategoriach

Liczebność rekordów w kategoriach zmiennych symbolicznych przedstawiono na dwa sposoby. *Wykres kołowy*
pokazuje udział każdej kategorii jako wycinek koła, co dobrze oddaje proporcje w stosunku do całości.
*Wykres słupkowy* przedstawia liczebność jako wysokość słupka; ponieważ długości łatwiej porównywać
niż kąty, lepiej sprawdza się przy porównywaniu kategorii o zbliżonych liczebnościach.

#rys("s_kolowe.png", [Struktura meczów – wykresy kołowe liczebności kategorii])

#rys("s_slupkowe.png", [Liczebność rekordów w kategoriach – wykresy słupkowe])

Obie drużyny wygrywają i zdobywają pierwszą krew równie często. Smoka przed 10. minutą zabito w 78%
meczów (częściej drużyna czerwona), a Herolda – tylko w 35%.

Ten sam rodzaj wykresu wykorzystano dla zmiennej „przewaga złota”, zestawiając liczbę meczów w każdej
kategorii z odsetkiem wygranych drużyny niebieskiej w tej kategorii:

#rys("s_przewaga_zlota.png", [Liczba meczów i odsetek wygranych niebieskich w zależności od przewagi złota po 10 minutach])

#tab([Odsetek wygranych drużyny niebieskiej w zależności od przewagi złota],
  table(columns: (1fr, auto, auto), align: (left, right, right),
    [Przewaga złota po 10 minutach], [Liczba meczów], [Wygrane niebieskich],
    [Czerwoni 3000+], [1039], [8,8%],
    [Czerwoni 1000–3000], [2251], [25,1%],
    [wyrównana (do 1000)], [3246], [49,6%],
    [Niebiescy 1000–3000], [2290], [74,8%],
    [Niebiescy 3000+], [1053], [90,3%],
  ))

Drużyna z przewagą co najmniej 3000 sztuk złota wygrywa ok. 90% meczów, a przy wyrównanym złocie wynik
jest praktycznie losowy (49,6%).

#rys("s_cele_wygrane.png", [Odsetek wygranych niebieskich w zależności od tego, kto zdobył dany cel], szer: 85%)

Drużyna, która zdobyła pierwszą krew, pierwszego smoka lub Herolda, wygrywa ok. 60–64% meczów
(wobec 37–40%, gdy cel zdobyli rywale). Najsilniej z wynikiem wiąże się smok (64,1% wobec 37,4%).
Wykres nie rozstrzyga jednak kierunku tej zależności: smok może dawać drużynie przewagę, ale równie
dobrze drużyna, która już prowadzi, może łatwiej go zdobywać.

=== Szereg czasowy i predykcja

*Szereg czasowy* to ciąg wartości uporządkowanych w czasie, np. odsetek wygranych w kolejnych okresach.
Zbiór nie zawiera daty meczu, dlatego przyjęto założenie, że identyfikatory meczów (`gameId`) rosną
wraz z czasem rozegrania meczu, a posortowanie według nich daje przybliżoną kolejność chronologiczną.
Pojedynczy mecz ma wynik 0 lub 1, co nie tworzy czytelnego szeregu, dlatego kolejne mecze połączono
w bloki po 100 i dla każdego bloku obliczono odsetek wygranych drużyny niebieskiej – tak powstał szereg
98 wartości. Ostatnie 79 meczów nie tworzy pełnego bloku i zostało pominięte, aby każdy punkt szeregu był
liczony z tej samej liczby meczów. Rozmiar bloku jest kompromisem: przy 100 meczach odsetek wygranych
w bloku waha się przypadkowo o ok. ±5 p.p., a jednocześnie szereg ma wystarczająco wiele punktów,
aby ocenić trend.

Celem było sprawdzenie, czy w szeregu występuje *trend*, czyli długookresowa tendencja wzrostowa lub
spadkowa, i przewidzenie kolejnych wartości (*predykcja*). Do szeregu dopasowano prostą regresji
(numer bloku jako $x$, odsetek wygranych jako $y$) i przedłużono ją o 20 kolejnych bloków. Wybrano trend
liniowy, ponieważ szereg nie wykazuje regularnych wahań (np. okresowych), które uzasadniałyby bardziej
złożony model.

#rys("s_szereg_czasowy.png", [Odsetek wygranych niebieskich w kolejnych blokach po 100 meczów wraz z prognozą trendu liniowego])

Szereg waha się losowo wokół 50%, a prognoza wynosi 50,2–50,3% – trendu brak. Nie stwierdzono
zależności między wynikami kolejnych meczów – wcześniejsze mecze nie pozwalają przewidzieć wyników
kolejnych.

=== Histogramy

*Histogram* przedstawia rozkład zmiennej numerycznej: zakres jej wartości dzieli się na przedziały,
a wysokość słupka nad przedziałem odpowiada liczbie meczów z wartością z tego przedziału. Pozwala to
ocenić kształt rozkładu – czy jest symetryczny, czy ma „ogon” po jednej stronie (skośność) i czy ma jedno,
czy kilka skupisk wartości. Dla zmiennych o niewielu możliwych wartościach (np. zabójstwa) każdy przedział
odpowiada jednej wartości.

#rys("s_histogramy.png", [Histogramy zmiennych drużyny niebieskiej])

Złoto, doświadczenie i liczba stworów mają rozkłady zbliżone do *rozkładu normalnego* – symetrycznego,
o kształcie dzwonu, w którym najwięcej jest wartości bliskich średniej, a im dalej od niej, tym rzadziej.
Zabójstwa, asysty i wardy mają rozkłady prawoskośne. Rozkład liczby postawionych wardów nawet
po czyszczeniu odbiega od oczekiwanego – oprócz głównego skupiska ma dodatkowe skupiska w okolicach
40 i 80 – dlatego tę zmienną należy interpretować ostrożnie. Słupek przy wartości 16 jest nieco wyższy
niż w surowych danych, ponieważ tą wartością (medianą) zastąpiono błędne wartości wardów.

Nakładając histogramy meczów wygranych i przegranych, można porównać ich rozkłady:

#rys("s_histogramy_wg_zwyciezcy.png", [Rozkłady różnicy złota i doświadczenia w zależności od zwycięzcy meczu])

Rozkłady różnic złota i doświadczenia dla meczów wygranych przez obie drużyny są wyraźnie przesunięte
względem siebie, ale w znacznym stopniu się nakładają – w części meczów drużyna z przewagą
po 10 minutach ostatecznie przegrywa.

=== Wykresy pudełkowe

*Wykres pudełkowy* streszcza rozkład zmiennej za pomocą kwartyli. Pudełko rozciąga się od Q1 do Q3,
czyli obejmuje środkową połowę wartości, a linia wewnątrz pudełka oznacza medianę. Linie wychodzące
z pudełka (wąsy) sięgają do najbardziej skrajnych wartości leżących nie dalej niż 1,5·IQR od pudełka,
a punkty poza wąsami to *obserwacje odstające* – wartości nietypowo duże lub małe w porównaniu
z resztą. Granica 1,5·IQR to powszechnie stosowana umowna reguła (zaproponowana przez J. Tukeya) – dla
rozkładu normalnego poza nią leży tylko ok. 0,7% wartości. Ze względu na zwartą formę wykresy pudełkowe dobrze nadają się do porównywania rozkładów
kilku grup obok siebie.

#rys("s_pudelkowe_wg_zwyciezcy.png", [Wykresy pudełkowe wybranych zmiennych w zależności od zwycięzcy meczu])

#rys("s_pudelkowe_druzyny.png", [Porównanie rozkładów statystyk drużyny niebieskiej i czerwonej])

Mediany zmiennych opisujących przewagę wyraźnie różnią się między meczami wygranymi a przegranymi,
natomiast mediany liczby postawionych wardów – nie. Rozkłady statystyk obu drużyn są niemal identyczne,
co potwierdza, że strona mapy nie daje przewagi.

=== Wykresy wiolinowe

*Wykres wiolinowy* łączy cechy wykresu pudełkowego i histogramu. Jego szerokość na danej wysokości
odpowiada temu, jak często występują wartości w tym miejscu – im szerszy kształt, tym więcej meczów ma
taką wartość. Kształt wyznacza się metodą estymacji jądrowej gęstości, czyli wygładzonej wersji
histogramu. Linie wewnątrz oznaczają kwartyle Q1, Q3 i medianę. W odróżnieniu od wykresu pudełkowego
wykres wiolinowy pokazuje pełny kształt rozkładu, np. kilka skupisk wartości, których pudełko by nie
ujawniło.

#rys("s_wiolinowe.png", [Wykresy wiolinowe w zależności od zwycięzcy (linie: Q1, mediana, Q3)])

#rys("s_wiolinowe_smok.png", [Przewaga złota w zależności od tego, która drużyna zabiła pierwszego smoka (połówki: zwycięzca meczu)])

Na drugim wykresie każda „wiolina” jest podzielona na połówki odpowiadające meczom wygranym przez drużynę
niebieską i czerwoną. Zdobycie smoka wiąże się z przesunięciem rozkładu przewagi złota na korzyść drużyny,
która go zabiła.

=== Wykresy rozrzutu z prostą regresji

*Wykres rozrzutu* przedstawia każdy mecz jako punkt o współrzędnych równych wartościom dwóch zmiennych,
dzięki czemu widać kształt i siłę zależności między nimi. Na wykresy naniesiono proste regresji
z rozdz. 4.5. Zmienne o niewielu możliwych wartościach (np. liczba zabójstw) powodowałyby nakładanie się
wielu punktów w jednym miejscu, dlatego przesunięto je o niewielką losową wartość (tzw. _jitter_),
aby uwidocznić, ile meczów ma daną kombinację wartości. Przesunięcie dotyczy wyłącznie rysunku – proste
regresji wyznaczono na oryginalnych wartościach.

#rys("s_rozrzut_regresja.png", [Wykresy rozrzutu dla wybranych par zmiennych wraz z prostą regresji liniowej])

#rys("s_rozrzut_xp_zloto.png", [Przewaga złota a przewaga doświadczenia, z podziałem na zwycięzcę meczu], szer: 65%)

Punkty par zmiennych opisujących przewagę układają się wąsko wzdłuż prostej, co odpowiada wysokim
wartościom $R^2$. Na ostatnim wykresie widać, że mecze wygrane przez drużynę niebieską (kolor niebieski)
skupiają się w prawej górnej części, gdzie niebiescy mają przewagę złota i doświadczenia.

== Wnioski z analizy statystycznej

- Dane są wiarygodne – jedynym problemem były nierealne liczby postawionych wardów (ok. 1% wartości
  w każdej kolumnie), które zastąpiono medianą.
- Z wynikiem meczu najsilniej wiąże się *przewaga nad przeciwnikiem*, a nie bezwzględne statystyki
  drużyny – różnice złota, doświadczenia i zabójstw (r ≈ 0,5).
- Każdemu 1000 sztuk złota przewagi odpowiada szansa na wygraną wyższa o ok. 10 p.p., a drużyna
  z przewagą co najmniej 3000 sztuk wygrywa ok. 90% meczów. Przewaga złota w 84% wynika z przewagi
  w zabójstwach ($R^2$ = 0,84).
- Zdobycie pierwszej krwi, smoka lub Herolda wiąże się z wyższą szansą na wygraną (ok. 60–64%);
  najsilniej – smok.
- Nie wykazano związku liczby postawionych wardów z wynikiem, a statystyki obu stron mapy są niemal
  identyczne.
- Zmienne opisujące przewagę są ze sobą silnie powiązane, więc w modelu przewidującym wynik wystarczy
  kilka z nich. W szeregu wyników kolejnych meczów nie ma trendu.

// =============================================================================================
= Testowanie procesu analizy statystycznej

Błąd w obróbce danych przeniósłby się na wszystkie dalsze wyniki, dlatego poprawność procesu sprawdzono
na trzech poziomach.

*1. Kontrole wbudowane w proces.* Po czyszczeniu danych walidacja jest uruchamiana ponownie i proces
zostaje przerwany, jeśli jakakolwiek komórka lub reguła spójności nadal jest naruszona. Analogicznie
po utworzeniu zmiennych symbolicznych sprawdzane jest, czy żadna z nich nie przyjmuje niedozwolonej
wartości.

*2. Testy jednostkowe.* *Test jednostkowy* to krótki program, który uruchamia pojedynczą funkcję
na przygotowanych danych wejściowych i automatycznie sprawdza, czy wynik jest zgodny z oczekiwanym.
Funkcje walidacji i czyszczenia przetestowano w ten sposób z użyciem biblioteki pytest: testy wprowadzają
do poprawnych danych znane błędy i sprawdzają, czy funkcje je wykrywają i poprawnie usuwają. Zaletą
takich testów jest to, że po każdej zmianie kodu można je uruchomić ponownie i od razu wykryć
ewentualne błędy.

#tab([Testy jednostkowe wstępnej obróbki danych],
  table(columns: (1fr, auto), align: (left, center),
    [Sprawdzana własność], [Wynik],
    [wykrywanie wartości spoza zakresu, braków (NaN) i niepoprawnego `AvgLevel`], [zaliczony],
    [wykrywanie niespójności między kolumnami (np. błędne `GoldDiff`)], [zaliczony],
    [czyszczenie medianą zmienia wyłącznie błędne komórki, a nowa wartość równa się medianie], [zaliczony],
    [czyszczenie wartością losową mieści się w zakresie [q#sub[0,1], q#sub[0,9]]], [zaliczony],
    [pełny zbiór po czyszczeniu nie narusza żadnej reguły], [zaliczony],
    [nieznana metoda czyszczenia jest odrzucana z błędem], [zaliczony],
  ))

*3. Powtarzalność.* Cały proces analizy statystycznej uruchomiono ponownie od początku w czystym
środowisku (ze świeżo zainstalowanymi bibliotekami) – wykonał się bez błędów i dał identyczne wyniki.
Wszystkie operacje losowe (wartość losowa przy czyszczeniu, przesunięcia punktów na wykresach rozrzutu)
korzystają ze stałego *ziarna generatora liczb losowych*. Komputer generuje liczby losowe deterministycznym
algorytmem, a ziarno to jego wartość początkowa – to samo ziarno daje zawsze ten sam ciąg liczb, dzięki
czemu każde uruchomienie analizy daje identyczne wyniki.

// =============================================================================================
= Oprogramowanie do analizy statystycznej

Oprogramowanie do analizy statystycznej realizuje cały proces – od pobrania danych do wniosków –
a każdy etap daje wyniki w postaci tabel oraz wykresów. Kolejne etapy odpowiadają wymaganiom:
(1) wstępna obróbka danych, (2) statystyki opisowe, (3) korelacja Pearsona, (4) regresja liniowa,
(5) wizualizacje.

Właściwości oprogramowania:
- zbiór danych jest pobierany automatycznie z serwisu Kaggle, jeśli nie ma go na dysku;
- reguły walidacji zapisano w jednym miejscu (słownik zakresów i lista reguł spójności), dzięki czemu
  łatwo je zmienić lub rozszerzyć;
- metodę uzupełniania braków (średnia, mediana, wartość losowa) wybiera się jednym parametrem;
- wszystkie wykresy mają jednolity styl i spójne kolory (drużyna niebieska – niebieski,
  czerwona – czerwony);
- środowisko (wersja Pythona i bibliotek) jest odtwarzalne dzięki narzędziu uv i plikowi zapisującemu
  dokładne wersje bibliotek.

// =============================================================================================
= Analiza eksploracyjna – projekt procesu

Analiza statystyczna wykazała, że wynik meczu wiąże się z przewagą po 10 minutach. Celem analizy
eksploracyjnej jest sprawdzenie, *jak dokładnie można na tej podstawie przewidzieć zwycięzcę*
i *które informacje są do tego potrzebne*. Wykorzystano do tego metody uczenia maszynowego, w których
program sam wyznacza reguły przewidywania na podstawie przykładów.

Zastosowano *uczenie z nauczycielem* – każdy przykład (mecz) ma znaną poprawną odpowiedź, nazywaną
*etykietą* (tutaj: zwycięzcę), a program uczy się odtwarzać tę odpowiedź na podstawie danych wejściowych.
Dane wejściowe nazywa się *cechami* – są to zmienne opisujące mecz po 10 minutach. Ponieważ przewidywana
wartość jest kategorią (wygrali niebiescy / wygrali czerwoni), a nie liczbą, zadanie jest *klasyfikacją*,
a ponieważ możliwe są dwie kategorie – *klasyfikacją binarną*.

*Model* to funkcja matematyczna z regulowanymi *parametrami*, która na podstawie cech zwraca
przewidywanie. *Uczenie* (trenowanie) modelu polega na takim dobraniu parametrów, aby jego przewidywania
były jak najbardziej zgodne z etykietami przykładów uczących. Większość modeli zwraca
*prawdopodobieństwo* wygranej drużyny niebieskiej (np. 0,68), a przewidywaną klasę uzyskuje się, porównując
je z *progiem* – domyślnie 0,5: powyżej progu model typuje wygraną niebieskich, poniżej – czerwonych.

Celem nie jest dobre odtwarzanie wyników meczów, na których model się uczył, lecz trafne przewidywanie
wyników meczów nowych – tę zdolność nazywa się *generalizacją*. Z tego wynikają kluczowe decyzje
projektowe:

- *Zbiór testowy jest odłożony na początku* i nie bierze udziału ani w uczeniu, ani w doborze ustawień
  modeli. Ocena modelu na meczach, na których się uczył, byłaby zawyżona, ponieważ model mógł dopasować
  się do ich przypadkowych szczegółów; ocena na odłożonych meczach odpowiada sytuacji, w której model
  przewiduje wyniki zupełnie nowych meczów.
- *Porównano wiele modeli różnych rodzajów* (liniowe, probabilistyczne, oparte na podobieństwie, drzewa,
  zespoły drzew, sieci neuronowe). Nie istnieje metoda najlepsza dla wszystkich problemów, a każdy model
  zakłada coś innego o postaci zależności w danych, więc to, które założenia pasują do danych, można
  ustalić dopiero przez porównanie.
- *Zastosowano punkty odniesienia* – proste metody, które niczego się nie uczą. Bez nich nie da się
  ocenić, czy wynik modeli jest dobry: metoda „zawsze ta sama klasa” wyznacza poziom zgadywania, a reguła
  „wygrywa drużyna z przewagą złota” – wynikająca wprost z analizy statystycznej – sprawdza, czy modele
  dają więcej niż najprostsza logiczna reguła.
- *Wszystkie operacje losowe korzystają ze stałego ziarna*, aby wyniki były powtarzalne.

Proces podzielono na trzy moduły, z których każdy zaimplementowano jako osobny plik pakietu `lol_ml`:

#figure(
  {
    let krok(tytul, tresc) = block(width: 100%, inset: 8pt, radius: 4pt, stroke: 0.6pt + luma(140),
      fill: luma(247))[#set par(justify: false); *#tytul* \ #text(size: 9pt, tresc)]
    let strzalka = align(center + horizon, text(size: 16pt, sym.arrow.r))
    grid(columns: (1fr, auto, 1fr, auto, 1fr), column-gutter: 6pt,
      krok[Moduł przetwarzania danych][walidacja i czyszczenie, budowa cech, podział na zbiór uczący
        i testowy],
      strzalka,
      krok[Moduł uczenia][7 modeli + 2 punkty odniesienia, dobór hiperparametrów walidacją krzyżową],
      strzalka,
      krok[Moduł testowania i wizualizacji][miary jakości, testy istotności, wykresy, analiza błędów
        i ważności cech],
    )
  },
  caption: [Schemat procesu analizy eksploracyjnej],
)

// =============================================================================================
= Przygotowanie danych – moduł przetwarzania

== Czyszczenie

Moduł przetwarzania stosuje te same reguły walidacji i tę samą metodę czyszczenia (mediana) co analiza
statystyczna (rozdz. 4.2). Zastąpiono 217 błędnych wartości w 216 meczach; po czyszczeniu żaden
rekord nie narusza reguł.

== Budowa cech

Zbiór zawiera 38 kolumn opisujących obie drużyny, jednak przekazanie ich wszystkich modelom nie byłoby
korzystne. Wiele z nich jest redundantnych (np. `Deaths` jednej drużyny to `Kills` drugiej,
`redGoldDiff` = −`blueGoldDiff`), a analiza statystyczna pokazała, że z wynikiem wiąże się przewaga, a nie
wartości bezwzględne. Dlatego cechami modeli są *różnice „niebiescy − czerwoni”* każdej statystyki
(wartość dodatnia oznacza przewagę niebieskich, ujemna – czerwonych) oraz informacja o pierwszej krwi –
łącznie *13 cech*. Takie cechy mają też naturalną własność: zamiana drużyn miejscami zmienia jedynie
ich znak, więc model nie musi osobno uczyć się zachowania każdej strony mapy.

#tab([Cechy wejściowe modeli i ich korelacja z wygraną drużyny niebieskiej],
  table(columns: (auto, 1fr, auto, auto, auto), align: (left, left, right, right, right),
    [Cecha], [Opis], [Min], [Max], [r z wygraną],
    [`GoldDiff`], [różnica złota], [−10830], [11467], [0,511],
    [`ExperienceDiff`], [różnica doświadczenia], [−9333], [8348], [0,490],
    [`KillsDiff`], [różnica zabójstw], [−17], [16], [0,479],
    [`AvgLevelDiff`], [różnica średniego poziomu], [−2,6], [2,4], [0,453],
    [`AssistsDiff`], [różnica asyst], [−25], [23], [0,386],
    [`MinionsDiff`], [różnica zabitych stworów], [−120], [127], [0,309],
    [`DragonsDiff`], [smok: +1 niebiescy, −1 czerwoni, 0 nikt], [−1], [1], [0,234],
    [`FirstBlood`], [pierwsza krew niebieskich (0/1)], [0], [1], [0,202],
    [`JungleMinionsDiff`], [różnica potworów w dżungli], [−72], [64], [0,169],
    [`TowersDiff`], [różnica zniszczonych wież], [−2], [4], [0,156],
    [`HeraldsDiff`], [Herold: +1 niebiescy, −1 czerwoni, 0 nikt], [−1], [1], [0,122],
    [`WardsDestroyedDiff`], [różnica zniszczonych wardów], [−23], [23], [0,075],
    [`WardsPlacedDiff`], [różnica postawionych wardów], [−84], [84], [0,028],
  ))

#rys("e_korelacje_cech.png", [Macierz korelacji między cechami modeli], szer: 80%)

Cechy związane z przewagą (złoto, doświadczenie, poziom, zabójstwa, asysty) są ze sobą silnie
skorelowane (r = 0,6–0,9), a więc w dużej mierze niosą tę samą informację. Takie zjawisko nazywa się
*współliniowością* cech. Nie przeszkadza ono w przewidywaniu, ale utrudnia ustalenie, która z powiązanych
cech „naprawdę” wpływa na wynik – ma to znaczenie przy interpretacji modeli (rozdz. 11.5). Pozostałe
cechy są od nich prawie niezależne, ale słabiej związane z wynikiem.

== Podział na zbiór uczący i testowy

Dane podzielono losowo na *zbiór uczący* (80% meczów), na którym modele się uczą i na którym dobiera się
ich ustawienia, oraz *zbiór testowy* (20%), służący wyłącznie do końcowej oceny. Proporcja 80/20 to
kompromis: zbiór uczący jest wystarczająco duży, aby modele dobrze się nauczyły, a ok. 2000 meczów
testowych pozwala oszacować dokładność z niepewnością rzędu ±2 p.p. (rozdz. 10).

Zastosowano *podział warstwowy*, który zachowuje w obu zbiorach taką samą proporcję klas jak w całych
danych. Przy zwykłym losowaniu proporcja wygranych w zbiorze testowym mogłaby przypadkowo odbiegać od
rzeczywistej, przez co zbiór testowy gorzej odzwierciedlałby całe dane.

#tab([Podział danych],
  table(columns: (1fr, auto, auto), align: (left, right, right),
    [Zbiór], [Liczba meczów], [Odsetek wygranych niebieskich],
    [uczący], [7903], [49,9%],
    [testowy], [1976], [49,9%],
  ))

Część modeli wymaga *standaryzacji* cech, czyli przekształcenia każdej cechy według wzoru
$z = (x - macron(x)) / s$, po którym ma ona średnią 0 i odchylenie standardowe 1. Cechy mają bardzo
różne skale – różnica złota sięga tysięcy, a różnica smoków przyjmuje tylko wartości −1, 0 i 1.
Modele, które mierzą odległości między meczami lub nakładają kary na duże wartości parametrów
(kNN, regresja logistyczna, sieć neuronowa – rozdz. 9), bez standaryzacji praktycznie ignorowałyby
cechy o małej skali. Drzewa decyzyjne porównują pojedynczą cechę z progiem, więc skala nie ma dla nich
znaczenia i standaryzacji nie stosowano. Średnią i odchylenie do standaryzacji wyznaczano wyłącznie
na zbiorze uczącym – gdyby uwzględnić w nich zbiór testowy, informacja o meczach testowych przedostałaby
się do procesu uczenia (tzw. wyciek danych) i zawyżyła ocenę. Z tego samego powodu w walidacji
krzyżowej (rozdz. 9.2) standaryzację wyznaczano od nowa w każdym podziale, wyłącznie na częściach
służących do uczenia. Standaryzowano także cechy naiwnego klasyfikatora Bayesa, choć na jego wyniki nie
ma to wpływu – szacuje on rozkład każdej cechy osobno, więc zmiana skali niczego nie zmienia.

// =============================================================================================
= Moduł uczenia modeli

== Zastosowane modele

Porównano siedem modeli uczących się, reprezentujących różne podejścia do klasyfikacji, oraz dwa punkty
odniesienia. Wszystkie otrzymują te same 13 cech.

*Klasa większościowa* (punkt odniesienia) zawsze przewiduje tę klasę, która w zbiorze uczącym
występowała częściej, bez patrzenia na cechy. Przy zrównoważonych klasach odpowiada to zgadywaniu
i wyznacza dolną granicę – model, który jej nie przekracza, niczego się nie nauczył.

*Reguła „przewaga złota”* (punkt odniesienia) to reguła ustalona ręcznie, bez uczenia: wygrywa drużyna,
która po 10 minutach ma więcej złota. Wynika wprost z analizy statystycznej i pozwala sprawdzić,
czy modele uczenia maszynowego wnoszą coś ponad tę oczywistą zasadę. Aby regułę można było ocenić tymi
samymi miarami co modele (w tym krzywą ROC, rozdz. 10), przypisano jej prawdopodobieństwo wygranej
rosnące wraz z przewagą złota (funkcja logistyczna różnicy złota wyrażonej w tysiącach); przy progu 0,5
daje to dokładnie regułę „wygrywa drużyna z większą ilością złota”.

*Regresja logistyczna* przypisuje każdej cesze wagę, sumuje cechy pomnożone przez wagi, a sumę
przekształca funkcją logistyczną w prawdopodobieństwo wygranej:
$p = 1 / (1 + e^(-(w_1 x_1 + w_2 x_2 + dots + w_k x_k + b)))$. Funkcja logistyczna ma kształt litery
„S” i zamienia dowolną liczbę na wartość z przedziału (0, 1). Duża dodatnia suma oznacza prawdopodobieństwo
bliskie 1, suma bliska zeru – ok. 0,5, a duża ujemna – bliskie 0. Wagi dobiera się iteracyjnie tak, aby
zminimalizować tzw. stratę logarytmiczną – karę, która jest tym większa, im mniejsze prawdopodobieństwo
model przypisał rzeczywistemu wynikowi meczu. Do tej kary dodaje się karę za duże wagi (regularyzacja,
rozdz. 9.2), której siłę ustala hiperparametr C. W odróżnieniu od regresji liniowej z rozdz. 4.5 model zawsze
zwraca poprawne prawdopodobieństwo, dlatego jest właściwym narzędziem dla zmiennej binarnej. Jest prosty,
szybki, a jego wagi da się interpretować – znak wagi mówi, której drużynie sprzyja dana cecha.

*Naiwny klasyfikator Bayesa* opiera się na twierdzeniu Bayesa,
$P("klasa" | "cechy") = P("cechy" | "klasa") dot P("klasa") \/ P("cechy")$, które pozwala obliczyć
prawdopodobieństwo klasy po zobaczeniu cech meczu (prawdopodobieństwo _a posteriori_) na podstawie tego,
jak typowe są te wartości cech dla danej klasy, oraz tego, jak często klasa występuje w ogóle
(prawdopodobieństwo _a priori_). Model szacuje
dla każdej klasy rozkład normalny każdej cechy (np. typową różnicę złota w meczach wygranych przez
niebieskich) i dla nowego meczu sprawdza, przy której klasie jego wartości cech są bardziej
prawdopodobne. Nazwa „naiwny” pochodzi od założenia, że cechy są od siebie niezależne – w naszych
danych jest ono wyraźnie naruszone (współliniowość), co pozwala sprawdzić, jak bardzo to uproszczenie
szkodzi.

*Metoda k najbliższych sąsiadów (kNN)* @cover1967 nie wyznacza żadnego wzoru, lecz zapamiętuje
wszystkie mecze uczące. Dla nowego meczu odnajduje k meczów najbardziej do niego podobnych – leżących
najbliżej w przestrzeni standaryzowanych cech, w sensie zwykłej odległości euklidesowej (długości
odcinka łączącego dwa punkty) – i przewiduje wynik, który przeważał wśród nich. Głosy sąsiadów mogą być
równe albo ważone odległością (bliżsi sąsiedzi mają większy wpływ); liczby sąsiadów w siatce
hiperparametrów są nieparzyste, aby przy dwóch klasach nie mogło dojść do remisu.
Reprezentuje podejście oparte na podobieństwie: „podobne mecze kończą się podobnie”.

*Drzewo decyzyjne* @breiman1984 przewiduje wynik, zadając serię pytań o pojedyncze cechy, np. „czy różnica
złota jest większa niż 212?”, i w zależności od odpowiedzi przechodzi do kolejnego pytania, aż dotrze
do *liścia* z decyzją. Podczas uczenia w każdym *węźle* (miejscu zadania pytania) wybierane jest pytanie,
które najlepiej rozdziela mecze wygrane od przegranych. Jakość podziału mierzy *indeks Giniego* –
miara tego, jak bardzo wymieszane są w węźle mecze obu klas (0 oznacza węzeł zawierający mecze tylko
jednej klasy, 0,5 – pół na pół); wybierany jest podział, po którym ta miara spada najbardziej. Zaletą drzewa jest pełna czytelność – można je
narysować i odczytać jako zestaw reguł.

*Las losowy* @breiman2001 to zespół 300 drzew decyzyjnych. Każde drzewo uczy się na *próbie
bootstrapowej* – tylu meczach, ile liczy zbiór uczący, ale losowanych ze zwracaniem, więc część meczów
się powtarza, a część zostaje pominięta – i przy każdym pytaniu wybiera spośród losowego podzbioru cech, dzięki czemu drzewa różnią
się od siebie. O wyniku decyduje głosowanie wszystkich drzew. Pojedyncze drzewo łatwo dopasowuje się
do przypadkowych szczegółów danych, a uśrednienie wielu różnych drzew te przypadkowe błędy znosi.

*Gradient boosting* @friedman2001 również łączy wiele drzew, ale buduje je kolejno: każde następne,
niewielkie drzewo uczy się korygować błędy popełniane przez dotychczasowy zespół, a jego wkład jest
pomniejszany przez *współczynnik uczenia*, aby poprawki były ostrożne. Metoda ta należy do najskuteczniejszych
w zadaniach na danych tabelarycznych i była wskazywana w literaturze jako skuteczna w predykcji wyników
LoL @lol_realtime2023.

*Sieć neuronowa* w postaci *perceptronu wielowarstwowego* (MLP) przetwarza cechy przez *warstwę ukrytą*
złożoną z *neuronów*. Każdy neuron oblicza ważoną sumę wejść i przepuszcza ją przez nieliniową funkcję
aktywacji (tu ReLU, która zeruje wartości ujemne), a wyjście sieci łączy wyniki neuronów
w prawdopodobieństwo wygranej. Dzięki nieliniowości sieć może odwzorować bardziej złożone zależności niż
model liniowy. Wagi uczone są metodą *propagacji wstecznej* @rumelhart1986: sieć porównuje swoje
przewidywania z etykietami, oblicza, jak każda waga wpłynęła na błąd, i nieznacznie ją koryguje;
krok ten powtarza się wielokrotnie, a sposób korygowania wag określa optymalizator Adam @kingma2015,
który dla każdej wagi osobno dopasowuje wielkość kroku na podstawie jej dotychczasowych poprawek.
Zastosowano *wczesne zatrzymanie* – uczenie jest przerywane, gdy wynik na odłożonych 10% danych uczących
przestaje się poprawiać, co chroni sieć przed nadmiernym dopasowaniem do danych uczących.

== Dobór hiperparametrów

Oprócz parametrów, które model wyznacza sam podczas uczenia (np. wagi regresji logistycznej, progi
w węzłach drzewa), każdy model ma *hiperparametry* – ustawienia wybierane przed uczeniem, które
określają, jak model się uczy i jak bardzo może być złożony, np. maksymalna głębokość drzewa
czy liczba sąsiadów w kNN.

Hiperparametry decydują o tym, czy model nie będzie zbyt prosty ani zbyt złożony. Model zbyt złożony
(np. bardzo głębokie drzewo) dopasowuje się nie tylko do rzeczywistych zależności, ale też do
przypadkowego szumu w danych uczących – osiąga na nich bardzo dobre wyniki, a na nowych danych gorsze.
Zjawisko to nazywa się *przeuczeniem*. Model zbyt prosty nie wychwytuje nawet rzeczywistych zależności –
jest *niedouczony*. Część hiperparametrów steruje *regularyzacją*, czyli celowym ograniczaniem złożoności
modelu (np. karaniem zbyt dużych wag), która przeciwdziała przeuczeniu.

Hiperparametry dobrano *przeszukiwaniem siatki*: dla każdego modelu wskazano kilka wartości każdego
hiperparametru i sprawdzono wszystkie ich kombinacje. Każdą kombinację oceniono *5-krotną walidacją
krzyżową* na zbiorze uczącym. Zbiór uczący dzielono na 5 równych części (tzw. _foldów_); model uczono
na 4 częściach i oceniano na piątej, powtarzając to 5 razy tak, aby każda część raz posłużyła do oceny.
Wynikiem jest średnia z 5 ocen. Walidacji krzyżowej użyto, ponieważ do wyboru hiperparametrów nie można
wykorzystać zbioru testowego (przestałby on być niezależny), a pojedynczy podział zbioru uczącego dawałby
wynik zależny od przypadkowego doboru meczów. Podział na części był warstwowy, tak jak podział
na zbiór uczący i testowy. Kryterium wyboru była dokładność (odsetek poprawnych przewidywań), a model
z najlepszymi hiperparametrami uczono następnie ponownie na całym zbiorze uczącym – w walidacji
krzyżowej każdy model widział tylko 4/5 danych, a model ostateczny może wykorzystać wszystkie.

#tab([Przeszukiwane siatki hiperparametrów i wybrane wartości],
  table(columns: (auto, 1fr, auto), align: (left, left, left),
    [Model], [Przeszukiwane wartości], [Wybrane],
    [Regresja logistyczna], [C (odwrotność siły regularyzacji) ∈ {0,001; 0,01; 0,1; 1; 10}], [C = 1],
    [Naiwny Bayes], [brak hiperparametrów], [–],
    [kNN], [liczba sąsiadów ∈ {15; 51; 101; 201}, głosy równe / ważone odległością], [201, równe],
    [Drzewo decyzyjne], [głębokość ∈ {2; 3; 4; 6; 8}, min. meczów w liściu ∈ {20; 50; 100}], [2; 20],
    [Las losowy], [głębokość ∈ {4; 8; bez limitu}, min. meczów w liściu ∈ {5; 20; 50}], [8; 50],
    [Gradient boosting], [wsp. uczenia ∈ {0,03; 0,1}, głębokość ∈ {2; 3}, liczba drzew ∈ {100; 300}],
      [0,03; 3; 100],
    [Sieć neuronowa], [neurony w warstwach ukrytych ∈ {(16); (32, 16)}, regularyzacja α ∈ {0,001; 0,1; 1}],
      [(16); 1],
  ))

Siatki obejmują wartości od małej do dużej złożoności modelu. W większości modeli wybrane zostały
ustawienia najprostsze lub najsilniej regularyzowane: drzewo o głębokości zaledwie 2, aż 201 sąsiadów
(silne uśrednianie), mniejsza sieć z najsilniejszą regularyzacją, najmniejszy współczynnik uczenia;
w regresji logistycznej wybrano wartość pośrednią C = 1. Wskazuje to, że zależność w danych jest prosta,
a bardziej złożone wersje modeli przeuczałyby się. Część wybranych wartości leży na brzegu siatki
(np. 201 sąsiadów), więc jeszcze prostsze ustawienia mogłyby dać podobny wynik – nie zmieniłoby to
jednak wniosków, ponieważ wszystkie modele osiągają dokładność na tym samym poziomie.

== Wyniki walidacji krzyżowej

#tab([Dokładność modeli w poszczególnych częściach walidacji krzyżowej (zbiór uczący)],
  table(columns: (1fr, auto, auto, auto, auto, auto, auto), align: (left, ..range(6).map(_ => right)),
    [Model], [Część 1], [Część 2], [Część 3], [Część 4], [Część 5], [Średnia],
    [Regresja logistyczna], [74,3%], [74,5%], [73,1%], [71,5%], [75,2%], [*73,7%*],
    [Gradient boosting], [74,8%], [73,5%], [72,5%], [71,0%], [74,8%], [73,3%],
    [Sieć neuronowa (MLP)], [74,8%], [73,2%], [73,0%], [71,8%], [73,2%], [73,2%],
    [kNN], [74,8%], [73,3%], [72,5%], [71,6%], [73,7%], [73,2%],
    [Naiwny Bayes], [74,4%], [73,2%], [72,9%], [71,5%], [73,1%], [73,0%],
    [Las losowy], [74,1%], [73,2%], [72,4%], [70,9%], [73,6%], [72,9%],
    [Reguła: przewaga złota], [73,1%], [72,5%], [73,2%], [71,3%], [72,0%], [72,4%],
    [Drzewo decyzyjne], [72,9%], [72,5%], [72,6%], [70,8%], [72,3%], [72,2%],
    [Klasa większościowa], [50,1%], [50,1%], [50,1%], [50,1%], [50,1%], [50,1%],
  ))

Wyniki jednego modelu w poszczególnych częściach różnią się o 3–4 p.p., natomiast różnice średnich
między modelami nie przekraczają 1,5 p.p. – są więc mniejsze niż wahania wynikające z samego doboru
meczów. Do szczegółowej analizy wybrano model o najwyższej średniej dokładności w walidacji krzyżowej –
*regresję logistyczną*. Wyboru dokonano wyłącznie na podstawie zbioru uczącego, aby końcowa ocena
na zbiorze testowym pozostała niezależna.

== Krzywa uczenia

*Krzywa uczenia* pokazuje, jak dokładność modelu zmienia się wraz z liczbą meczów, na których się uczy.
Model uczono na coraz większych częściach zbioru uczącego (od ok. 300 do ok. 6300 meczów) i dla każdej
wielkości mierzono dokładność na meczach, na których się uczył, oraz na meczach walidacyjnych, których
nie widział (średnio z 5 części walidacji krzyżowej). Duża i utrzymująca się różnica między tymi
krzywymi świadczy o przeuczeniu, a krzywa walidacyjna rosnąca do samego końca – o tym, że więcej danych
poprawiłoby wynik.

#rys("e_krzywa_uczenia.png", [Krzywa uczenia regresji logistycznej (średnia z 5 części walidacji krzyżowej)], szer: 85%)

Przy ok. 300 meczach model częściowo dopasowuje się do przypadkowych szczegółów danych uczących
(77% na danych uczących wobec 72,5% na walidacyjnych). Od ok. 1000 meczów obie krzywe są płaskie
i niemal się pokrywają na poziomie 73–74%. Oznacza to, że model nie jest przeuczony, a zwiększenie
liczby danych nie poprawiłoby wyników – ograniczeniem jest informacja zawarta w stanie gry po 10 minutach.

// =============================================================================================
= Moduł testowania i wizualizacji wyników

Moduł testowania ocenia nauczone modele na odłożonym zbiorze testowym (1976 meczów) i przygotowuje
wizualizacje wyników. Punktem wyjścia jest *macierz pomyłek* – tabela, która zestawia rzeczywiste wyniki
meczów z przewidywaniami modelu. Za klasę *pozytywną* przyjęto wygraną drużyny niebieskiej, co daje
cztery możliwe przypadki. Wybór klasy pozytywnej jest umowny – dokładność i ROC AUC od niego nie zależą,
a precyzja i czułość liczone dla drugiej klasy dałyby tu bardzo podobne wartości, ponieważ klasy są
zrównoważone. Słowa „prawdziwie/fałszywie” mówią, czy przewidywanie było trafne, a „pozytywne/negatywne” –
którą klasę model wskazał:

- *TP* (prawdziwie pozytywne) – model przewidział wygraną niebieskich i niebiescy wygrali;
- *TN* (prawdziwie negatywne) – model przewidział wygraną czerwonych i czerwoni wygrali;
- *FP* (fałszywie pozytywne) – model przewidział wygraną niebieskich, a wygrali czerwoni;
- *FN* (fałszywie negatywne) – model przewidział wygraną czerwonych, a wygrali niebiescy.

Dla regresji logistycznej na zbiorze testowym TP = 712, TN = 703, FP = 287, FN = 274. Na tej podstawie
obliczono miary jakości:

- *dokładność* – odsetek wszystkich poprawnych przewidywań,
  $("TP" + "TN") / ("TP" + "TN" + "FP" + "FN") = 1415 / 1976 = "71,6"%$;
- *precyzja* – jaki odsetek meczów, w których model wskazał wygraną niebieskich, rzeczywiście wygrali
  niebiescy: $"TP" / ("TP" + "FP") = 712 / 999 = "71,3"%$;
- *czułość* – jaki odsetek wygranych niebieskich model wykrył: $"TP" / ("TP" + "FN") = 712 / 986 = "72,2"%$;
- *swoistość* – jaki odsetek wygranych czerwonych model rozpoznał: $"TN" / ("TN" + "FP") = 703 / 990 = "71,0"%$;
- *F1* – średnia harmoniczna precyzji i czułości, $2 dot ("precyzja" dot "czułość") / ("precyzja" + "czułość")$;
  jest wysoka tylko wtedy, gdy obie miary są wysokie (tu 0,717).

Dokładność jest najbardziej intuicyjną miarą i przy zrównoważonych klasach dobrze oddaje jakość modelu,
ale nie mówi, jakiego rodzaju błędy model popełnia – precyzja i czułość pokazują, czy model nie typuje
zbyt często lub zbyt rzadko jednej z drużyn.

Wszystkie powyższe miary oceniają model przy jednym progu (0,5). Aby ocenić model niezależnie od progu,
wykorzystano *krzywą ROC*. Dla każdego możliwego progu oblicza się czułość (oś pionowa) oraz odsetek
fałszywie pozytywnych, $"FP" / ("FP" + "TN") = 1 - "swoistość"$, czyli jaki odsetek meczów wygranych
przez czerwonych model błędnie uznał za wygraną niebieskich (oś pozioma), i nanosi je jako punkt
na wykresie. Wysoki próg oznacza mało fałszywie pozytywnych, ale też mało wykrytych wygranych niebieskich
(więcej fałszywie negatywnych); niski – odwrotnie. Krzywa łączy te punkty od (0, 0) przy progu 1
do (1, 1) przy progu 0. Model zgadujący losowo przy każdym progu wskazuje wygraną niebieskich w takim
samym odsetku meczów wygranych i przegranych, więc jego punkty leżą na przekątnej wykresu, gdzie czułość
równa się odsetkowi fałszywie pozytywnych; krzywa poniżej przekątnej oznaczałaby model gorszy
od zgadywania. Im bardziej krzywa wybrzusza się w stronę lewego górnego rogu, tym lepiej model odróżnia
mecze wygrane od przegranych.
Krzywą streszcza *ROC AUC* – pole pod krzywą, od 0,5 (zgadywanie) do 1 (model idealny). AUC ma prostą
interpretację: jest to prawdopodobieństwo, że losowo wybrany mecz wygrany przez niebieskich otrzyma
od modelu wyższe prawdopodobieństwo wygranej niż losowo wybrany mecz przez nich przegrany. Mierzy więc,
jak dobrze model porządkuje mecze według szans, a nie tylko, czy trafił przy progu 0,5.

Zbiór testowy ma skończoną liczność, więc zmierzona na nim dokładność jest jedynie oszacowaniem
dokładności, jaką model osiągnąłby na wszystkich możliwych meczach. Niepewność tego oszacowania opisano
*przedziałem ufności* na poziomie 95%. Jest to przedział wyznaczony metodą, która – gdyby wielokrotnie
losować nowy zbiór testowy – w 95% przypadków dawałaby przedział zawierający prawdziwą dokładność.
Zastosowano przedział Wilsona @wilson1927, przeznaczony do szacowania proporcji (dokładność jest
proporcją poprawnych przewidywań). Najprostszy przedział, $p plus.minus "1,96" dot sqrt(p(1-p) \/ n)$,
jest jedynie przybliżeniem, które dla proporcji bliskich 0 lub 1 albo małej liczby obserwacji bywa zbyt
wąskie i może nawet wychodzić poza przedział [0, 1]; przedział Wilsona nie ma tych wad. Przy 1976 meczach
i dokładności ok. 72% oba dają prawie to samo: ok. ±2 p.p.

Do sprawdzenia, czy dwa modele różnią się istotnie, zastosowano *dokładny test McNemara* @mcnemar1947.
Oba modele oceniane są na tych samych meczach, więc test bierze pod uwagę tylko mecze, w których modele
się różnią – w których trafił tylko jeden z nich. Jeśli modele są równie dobre (hipoteza zerowa), takie
mecze powinny rozkładać się między nimi mniej więcej po połowie. Liczba meczów, w których trafił tylko
pierwszy model, ma wtedy rozkład dwumianowy z prawdopodobieństwem 0,5 – tak jak liczba orłów w serii
rzutów monetą – i z tego rozkładu oblicza się p-value: prawdopodobieństwo otrzymania zaobserwowanego lub
jeszcze bardziej nierównego podziału (w którąkolwiek stronę), gdyby modele były równie dobre. Dokładna
wersja testu liczy to prawdopodobieństwo wprost, bez przybliżeń. Mecze, w których oba modele trafiły
lub oba się pomyliły, nie mówią nic o tym, który model jest lepszy, dlatego test je pomija. Test McNemara jest właściwy
w tej sytuacji, ponieważ uwzględnia, że oba modele oceniano na tych samych meczach – porównywanie samych
dokładności jak dwóch niezależnych proporcji pomijałoby tę informację.

Ponadto moduł zawiera:
- *dokładność w podziale na przewagę złota* – pokazuje, w jakich meczach model się myli;
- *ważność permutacyjną cech* – wartości jednej cechy w zbiorze testowym losowo się przestawia między
  meczami, co zrywa jej związek z wynikiem, i mierzy, o ile spada dokładność modelu. Duży spadek oznacza,
  że model w dużym stopniu opiera się na tej cesze. Metoda działa dla każdego modelu, ponieważ wymaga
  jedynie jego przewidywań; procedurę powtórzono 20 razy i uśredniono wyniki;
- *współczynniki regresji logistycznej* – wagi cech, które dzięki standaryzacji można porównywać ze sobą;
- wizualizacje: krzywe ROC, macierze pomyłek, ważność cech oraz rysunek drzewa decyzyjnego.

// =============================================================================================
= Testowanie narzędzia i analiza wyników

== Wyniki na zbiorze testowym

#tab([Miary jakości modeli na zbiorze testowym (CV – średnia dokładność w walidacji krzyżowej)],
  table(columns: (1fr, auto, auto, auto, auto, auto, auto), align: (left, ..range(6).map(_ => right)),
    [Model], [Dokładność], [Precyzja], [Czułość], [F1], [ROC AUC], [CV],
    [Gradient boosting], [*72,4%*], [72,3%], [72,6%], [0,724], [*0,806*], [73,3%],
    [Drzewo decyzyjne], [72,1%], [73,4%], [69,0%], [0,711], [0,781], [72,2%],
    [Sieć neuronowa (MLP)], [71,9%], [71,2%], [73,4%], [0,723], [0,803], [73,2%],
    [Las losowy], [71,9%], [71,8%], [71,7%], [0,718], [0,805], [72,9%],
    [kNN], [71,9%], [71,5%], [72,6%], [0,720], [0,804], [73,2%],
    [Naiwny Bayes], [71,8%], [72,0%], [71,3%], [0,716], [0,803], [73,0%],
    [Reguła: przewaga złota], [71,8%], [72,0%], [71,3%], [0,716], [0,797], [72,4%],
    [Regresja logistyczna], [71,6%], [71,3%], [72,2%], [0,717], [*0,806*], [*73,7%*],
    [Klasa większościowa], [50,1%], [–], [0,0%], [0,000], [0,500], [50,1%],
  ))

Wszystkie modele uczące się osiągnęły na zbiorze testowym dokładność 71,6–72,4% i ROC AUC ok. 0,80,
czyli w ok. 80% par „mecz wygrany – mecz przegrany” poprawnie wskazują, który mecz był wygrany.
Dokładność na zbiorze testowym jest nieco niższa niż w walidacji krzyżowej, ale mieści się w zakresie
wahań między częściami walidacji. Wynik walidacji krzyżowej jest też nieco zawyżony: spośród wielu
sprawdzonych ustawień hiperparametrów wybierano te, które wypadły najlepiej, a więc także te, którym
przypadkowo sprzyjał podział danych. Zbiór testowy nie brał udziału w żadnym wyborze, dlatego daje ocenę
bezstronną. Kolejność modeli na zbiorze testowym różni się od kolejności
w walidacji krzyżowej – najlepsza w walidacji regresja logistyczna ma na zbiorze testowym najniższą
dokładność spośród modeli uczących się – co sugeruje, że różnice między modelami są przypadkowe.
Weryfikuje to kolejny podrozdział.

== Istotność różnic między modelami

#tab([Przedziały ufności dokładności (95%, metoda Wilsona) i test McNemara względem regresji logistycznej],
  table(columns: (1fr, auto, auto, auto, auto, auto), align: (left, ..range(5).map(_ => right)),
    [Model], [Dokładność], [95% PU], [Tylko reg. log. trafia], [Tylko ten model trafia], [p-value],
    [Gradient boosting], [72,4%], [70,4–74,3%], [22], [38], [0,052],
    [Drzewo decyzyjne], [72,1%], [70,0–74,0%], [83], [92], [0,545],
    [Sieć neuronowa (MLP)], [71,9%], [69,9–73,9%], [57], [63], [0,648],
    [Las losowy], [71,9%], [69,8–73,8%], [42], [47], [0,672],
    [kNN], [71,9%], [69,8–73,8%], [57], [62], [0,714],
    [Naiwny Bayes], [71,8%], [69,8–73,8%], [54], [58], [0,777],
    [Reguła: przewaga złota], [71,8%], [69,8–73,8%], [82], [86], [0,817],
    [Klasa większościowa], [50,1%], [47,9–52,3%], [712], [287], [< 0,001],
  ))

Przedziały ufności wszystkich modeli uczących się mają szerokość ok. ±2 p.p. i w dużej mierze się
pokrywają. Przykładowo, gradient boosting i regresja logistyczna różnią się tylko w 60 meczach:
w 38 trafił tylko gradient boosting, a w 22 – tylko regresja logistyczna. Taki podział mógłby z dość
dużym prawdopodobieństwem powstać przypadkiem (p = 0,052 > 0,05), więc różnicy nie można uznać
za istotną. Wynik leży jednak tuż przy progu i nie należy go czytać jako dowodu, że modele są równie
dobre – brak istotnej różnicy oznacza jedynie, że dane nie pozwalają jej stwierdzić; nawet gdyby
różnica istniała, wynosiłaby ok. 1 p.p. Test McNemara nie wykazał istotnej różnicy między żadnym modelem a regresją logistyczną –
także między regresją logistyczną a prostą regułą przewagi złota. Istotnie gorszy jest jedynie punkt
odniesienia „klasa większościowa”. *Złożone modele (las losowy, gradient boosting, sieć neuronowa)
nie dają więc żadnej przewagi nad modelami prostymi ani nad regułą przewagi złota.*

== Krzywe ROC i macierze pomyłek

#rys("e_roc.png", [Krzywe ROC wybranych modeli na zbiorze testowym], szer: 60%)

Na wykresie pokazano regresję logistyczną, gradient boosting, sieć neuronową i regułę przewagi złota.
Ich krzywe ROC niemal się pokrywają – modele nie różnią się nie
tylko przy progu 0,5, ale przy żadnym progu.

#rys("e_macierze_pomylek.png", [Macierze pomyłek na zbiorze testowym (wiersze: wynik rzeczywisty, kolumny: przewidywanie; wspólna skala kolorów)])

W każdej macierzy wiersze odpowiadają rzeczywistemu wynikowi, a kolumny – przewidywaniu, w kolejności:
wygrali czerwoni, wygrali niebiescy. Lewa górna komórka to TN, prawa dolna – TP, prawa górna – FP, a lewa
dolna – FN; w komórkach podano liczbę meczów i jej udział w całym zbiorze testowym, a kolor odpowiada
liczbie meczów według wspólnej dla wszystkich macierzy skali, aby ten sam odcień oznaczał tę samą
liczbę meczów. Poprawne przewidywania leżą więc na przekątnej (lewa górna i prawa dolna komórka),
a błędy – poza nią. Regresja logistyczna i reguła złota mylą się równie często w obie strony (ok. 14%
meczów każdego rodzaju błędu). Drzewo decyzyjne częściej przewiduje wygraną czerwonych, przez co ma
niższą czułość i wyższą precyzję.

== Analiza błędów – dokładność w zależności od przewagi złota

#rys("e_dokladnosc_wg_zlota.png", [Dokładność regresji logistycznej w zależności od przewagi złota po 10 minutach], szer: 85%)

#tab([Dokładność regresji logistycznej w zależności od przewagi złota (zbiór testowy)],
  table(columns: (1fr, auto, auto), align: (left, right, right),
    [Przewaga złota po 10 minutach], [Liczba meczów], [Dokładność],
    [Czerwoni 3000+], [211], [93,8%],
    [Czerwoni 1000–3000], [437], [74,4%],
    [wyrównana (do 1000)], [629], [54,2%],
    [Niebiescy 1000–3000], [461], [73,5%],
    [Niebiescy 3000+], [238], [89,1%],
  ))

Przy przewadze złota powyżej 3000 model trafia w ok. 90% meczów, natomiast w meczach wyrównanych
(32% zbioru testowego) – w 54%, czyli niewiele lepiej niż przy losowym zgadywaniu. Właśnie mecze
wyrównane po 10 minutach odpowiadają za większość błędów: ich wynik rozstrzyga się w dalszej części gry,
o której dane nie zawierają informacji.

== Ważność cech

#rys("e_waznosc_cech.png", [Ważność permutacyjna cech dla regresji logistycznej (u góry) oraz współczynniki regresji logistycznej dla cech standaryzowanych (u dołu)], szer: 88%)

Przestawienie wartości różnicy złota obniża dokładność o ok. 18 p.p., różnicy doświadczenia i informacji
o smoku – o ok. 1 p.p., a pozostałych cech – praktycznie wcale. Model opiera się więc niemal wyłącznie
na przewadze złota. Nie oznacza to, że zabójstwa czy stwory nie mają znaczenia dla gry – ich wpływ jest już
zawarty w złocie (współliniowość, rozdz. 8.2), więc po uwzględnieniu złota nie wnoszą nowej informacji.

Współczynniki regresji logistycznej prowadzą do tego samego wniosku: największą wagę ma różnica złota
(+1,30), a następnie doświadczenia (+0,46) i smok (+0,29). Ujemne współczynniki dla zabójstw czy stworów
nie oznaczają, że te cechy szkodzą drużynie – przy współliniowości współczynnik opisuje wpływ cechy przy
ustalonych wartościach pozostałych cech, więc jest jedynie niewielką poprawką do wpływu złota (przy tej
samej przewadze złota większa przewaga w zabójstwach minimalnie obniża przewidywaną szansę), a nie
samodzielnym efektem tej cechy.

#rys("e_drzewo.png", [Drzewo decyzyjne wybrane walidacją krzyżową (kolor węzła: odsetek wygranych niebieskich)])

Najlepsze drzewo decyzyjne ma głębokość 2, czyli zadaje tylko dwa pytania, i korzysta wyłącznie z różnicy
złota (progi ok. +200 oraz ±1770). W każdym węźle podano odsetek meczów uczących, które do niego trafiły
(_samples_), udział wygranych czerwonych i niebieskich (_value_) oraz przewidywaną klasę (_class_).
Mimo tak prostej budowy drzewo osiąga 72,1% dokładności – tyle co modele złożone.

// =============================================================================================
= Podsumowanie i wnioski

W projekcie przeprowadzono analizę statystyczną i eksploracyjną prawie 10 tys. rankingowych meczów
League of Legends na podstawie stanu gry po 10. minucie.

*Analiza statystyczna* wykazała, że dane są wiarygodne (jedynym problemem były nierealne liczby
postawionych wardów w ok. 2% rekordów), a z wynikiem meczu najsilniej wiąże się przewaga nad
przeciwnikiem – różnica złota, doświadczenia i zabójstw. Każdemu 1000 sztuk złota przewagi odpowiada
szansa na wygraną wyższa o ok. 10 p.p., a przewaga złota bierze się przede wszystkim z zabójstw. Cele
mapy (pierwsza krew, smok, Herold) wiążą się z wyższą szansą na wygraną; związku liczby wardów i strony
mapy z wynikiem nie wykazano.

*Analiza eksploracyjna* wykazała, że:

+ po 10 minutach można przewidzieć zwycięzcę w ok. *72%* meczów (ROC AUC ok. 0,80);
+ siedem modeli różnych rodzajów – od regresji logistycznej po sieć neuronową – osiąga wyniki, między
  którymi nie ma istotnych statystycznie różnic; *złożone modele nie dają przewagi* nad prostymi;
+ prosta reguła „wygrywa drużyna z przewagą złota” jest równie skuteczna jak modele uczenia maszynowego –
  różnica złota zawiera niemal całą użyteczną informację o wyniku;
+ ograniczeniem nie jest metoda ani liczba danych (krzywa uczenia stabilizuje się przy ok. 1000 meczów),
  lecz sama informacja: mecze wyrównane po 10 minutach (ok. 1/3 meczów) pozostają nieprzewidywalne;
+ wyniki są spójne z analizą statystyczną i z literaturą, według której wczesna faza gry niesie istotną,
  ale niepełną informację o wyniku.

Jako model końcowy rekomendowana jest *regresja logistyczna*. Skoro różnice dokładności między modelami
nie są istotne, o wyborze decydują inne cechy modelu: współczynniki regresji logistycznej są
interpretowalne, model zwraca prawdopodobieństwa wygranej wyznaczone z danych i uczy się w ułamku
sekundy. Nieco wyższa dokładność testowa gradient boostingu (o 0,8 p.p.) mieści się w granicach
przypadku, a model ten jest znacznie trudniejszy do interpretacji. Reguła przewagi złota jest równie
dokładna, ale nie uczy się z danych – nie wyznacza prawdopodobieństw na ich podstawie i nie pozwala ocenić
roli pozostałych cech.

#bibliography("bibliografia.bib", title: "Bibliografia", style: "ieee")
