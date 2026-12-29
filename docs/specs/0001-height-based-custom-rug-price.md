# 0001 · Konfigurowalna cena własnego dywanu

**Status**: Accepted
**Date**: 2026-12-29
**Authorized by**: Mikołaj, podczas rozmowy projektowej

## Summary

Administrator będzie mógł zmieniać opłatę bazową, stawkę za wymiar, próg pola oraz stałą dopłatę za format wielkogabarytowy w panelu. Te same ustawienia będą używane na stronie wyboru, w formularzu klienta i podczas zapisu zgłoszenia przez serwer. Ograniczenia wymiarów, zaokrąglenie i przedział orientacyjnej ceny pozostaną stałymi zabezpieczeniami.

## Context

Obecna cena własnego dywanu zawiera stałą opłatę bazową 249 zł oraz stawkę 4,20 zł za centymetr wysokości, a przy podanej szerokości uwzględnia także proporcję szerokości do 100 cm. Wartości są zapisane w kodzie, więc każda zmiana wymaga wdrożenia aplikacji.

Wycena jest używana w kilku miejscach. Strona wyboru pokazuje cenę początkową, formularz pokazuje przedział ceny, a serwer zapisuje pojedynczą wartość w zgłoszeniu. Wszystkie te miejsca muszą używać tego samego źródła ustawień. Istniejące zamówienia nie mogą zmieniać ceny po późniejszej zmianie ustawień.

## Requirements

**User stories**:
- Jako administrator chcę zmienić opłatę bazową i stawkę za wymiar, aby dostosować wycenę bez zmiany kodu.
- Jako klient chcę widzieć wycenę obliczoną według aktualnych ustawień.

**Acceptance criteria**:
- **AC-1**: Panel administratora pokazuje bieżącą opłatę bazową oraz stawkę za wymiar i pozwala zapisać obie wartości jedną akcją.
- **AC-2**: Zapis ustawień jest dostępny wyłącznie dla uwierzytelnionego administratora. Nieprawidłowe wartości są odrzucane z czytelnym komunikatem.
- **AC-3**: Formularz klienta, strona wyboru i serwerowe tworzenie zgłoszenia używają tych samych ustawień zapisanych w `site_settings`.
- **AC-4**: Wzór nadal uwzględnia stałą podstawę 100 cm przy podanej szerokości, zaokrągla wynik w górę do pełnych 10 zł i pokazuje przedział ±20%.
- **AC-5**: Minimalny i maksymalny wymiar pozostają odpowiednio 20 cm i 300 cm. Zmiana ustawień ceny nie zmienia tych ograniczeń.
- **AC-6**: Istniejące zamówienia zachowują zapisane ceny. Zmiana ustawień wpływa wyłącznie na nowe wyceny.
- **AC-7**: Gdy ustawienia są nieobecne albo nieprawidłowe, aplikacja używa wartości domyślnych 249 zł i 4,20 zł za centymetr zamiast przerywać wycenę.
- **AC-8**: Panel administratora pozwala ustawić próg pola w m² oraz stałą dopłatę w zł dla dywanów, których pole jest równe progowi lub większe.
- **AC-9**: Dopłata wielkogabarytowa jest doliczana tylko wtedy, gdy klient poda szerokość. Przy samym podaniu wysokości cena pozostaje bez tej dopłaty.

## Options considered

### Option 1: Ustawienia w istniejącej tabeli `site_settings`

Dodać do istniejącego rekordu globalnego dwa pola i odczytywać je w każdym miejscu wyceny.

**Pros**:
- Wykorzystuje istniejący mechanizm ustawień i uprawnień.
- Jedno źródło prawdy dla panelu, klienta i serwera.
- Mała migracja i proste wycofanie zmiany.

**Cons**:
- Tabela zawiera ustawienia różnych obszarów aplikacji.
- Odczyt ustawień wymaga obsługi wartości domyślnych.

### Option 2: Osobna tabela konfiguracji cen

Utworzyć tabelę przeznaczoną wyłącznie na konfigurację wyceny własnych dywanów.

**Pros**:
- Wyraźne oddzielenie konfiguracji cen od pozostałych ustawień.
- Łatwiejsze rozszerzenie o wiele niezależnych cenników w przyszłości.

**Cons**:
- Drugi mechanizm konfiguracji i dodatkowa migracja.
- Brak obecnej potrzeby na wiele cenników.

## Decision

**Chosen option**: Option 1: Ustawienia w istniejącej tabeli `site_settings`.

Opłata bazowa, stawka, próg pola i dopłata będą przechowywane jako całkowite wartości w najmniejszych jednostkach w rekordzie `id = 'global'`. Panel pokaże kwoty w złotych, a próg w m², z dokładnością do dwóch miejsc po przecinku.

## Rationale

Istniejąca tabela już przechowuje globalne ustawienia strony i ma odpowiedni model uprawnień. Dwa dodatkowe pola pozwalają osiągnąć cel bez rozbudowy architektury. Wartości w groszach unikają błędów zmiennoprzecinkowych w ustawieniach i zachowują zgodność z obecnym kodem cenowym.

## Feature design

**Data model sketch**:

Istniejący rekord `site_settings`:

| Pole | Typ | Wymagane | Reguła |
|---|---|---|---|
| `id` | text | tak | Wartość `global`, klucz główny |
| `custom_rug_base_price_cents` | integer | tak | Domyślnie `24900`, wartość nieujemna |
| `custom_rug_rate_cents_per_height_cm` | integer | tak | Domyślnie `420`, wartość większa od zera |
| `custom_rug_large_area_threshold_cm2` | integer | tak | Domyślnie `100000`, wartość większa od zera |
| `custom_rug_large_area_surcharge_cents` | integer | tak | Domyślnie `0`, wartość nieujemna |

Nie powstają nowe relacje ani rekordy. Migracja uzupełnia istniejący rekord dzięki wartościom domyślnym.

**State transitions**: Nie dotyczy. Ustawienia są nadpisywane atomowo.

**API surface**:

| Endpoint | Method | Key inputs | Key outputs | Auth | Key errors |
|---|---|---|---|---|---|
| Server Action `updateCustomRugPricing` | action | cztery parametry ceny jako liczby całkowite | `success`, zapisane wartości | administrator | wygasła sesja, nieprawidłowe dane, błąd zapisu |
| Public read from `site_settings` | select | `id = 'global'` | cztery pola ceny | publiczny odczyt tylko tych ustawień | brak danych lub błąd, użycie wartości domyślnych |
| Server read during `createContactBooking` | select | `id = 'global'` | konfiguracja ceny | serwerowa ścieżka aplikacji | brak danych lub błąd, użycie wartości domyślnych |

**Value sourcing**:

| Action | Value produced or displayed | Source |
|---|---|---|
| Panel administratora | opłata bazowa i stawka | `site_settings.custom_rug_base_price_cents` oraz `site_settings.custom_rug_rate_cents_per_height_cm` |
| Formularz klienta | przedział orientacyjnej ceny | wzór z `lib/custom-rug-price.ts`, konfiguracja z publicznego odczytu `site_settings` |
| Strona wyboru | cena początkowa typu własnego | opłata bazowa z publicznego odczytu `site_settings` |
| `createContactBooking` | zapisana cena wyceny | wzór z konfiguracją odczytaną serwerowo, plus istniejące koszty dostawy i dodatków |
| Każda wycena | ograniczenia wymiarów | stałe aplikacji `20` i `300` cm |
| Każda wycena | zaokrąglenie | stały krok `1000` groszy |
| Każda wycena | zakres dla klienta | stała proporcja `0.2` |
| Każda wycena | pole dywanu | `widthCm * heightCm`, tylko gdy szerokość została podana |
| Każda wycena | dopłata wielkogabarytowa | `custom_rug_large_area_surcharge_cents`, gdy pole jest równe lub większe od `custom_rug_large_area_threshold_cm2` |

**Formula**:

```text
base = basePriceCents
areaPart = widthCm == null
  ? heightCm * rateCentsPerHeightCm
  : (widthCm / 100) * heightCm * rateCentsPerHeightCm
largeSurcharge = widthCm != null && widthCm * heightCm >= largeAreaThresholdCm2
  ? largeAreaSurchargeCents
  : 0
price = ceil((base + areaPart + largeSurcharge) / 1000) * 1000
```

**Key invariants**:
- Opłata bazowa jest nieujemną liczbą całkowitą groszy.
- Stawka jest dodatnią liczbą całkowitą groszy za centymetr wysokości.
- Wymiary wejściowe są całkowite i mieszczą się w zakresie 20 do 300 cm.
- Szerokość pozostaje opcjonalna.
- Przedział ±20% i zaokrąglenie do pełnych 10 zł nie są konfigurowane przez panel.
- Próg pola i dopłata są przechowywane jako całkowite wartości, a dopłata jest naliczana najwyżej raz.
- Cena zapisuje się przy utworzeniu zgłoszenia i nie jest później przeliczana.

**Security model**:

Publiczny klient może odczytywać ustawienia ceny tak samo jak obecne publiczne ustawienia strony. Zapis wykonuje tylko server action po sprawdzeniu `getAuthorizedAdminClient`. Klucz service role pozostaje po stronie serwera. Nie są przechowywane dane wrażliwe.

**Configuration required**:

Brak nowych zmiennych środowiskowych.

**Critical test scenarios**:
- Zapis wartości `24900` i `420` przez administratora oraz odczyt tych wartości, weryfikuje **AC-1** i **AC-2**.
- Odrzucenie zera jako stawki oraz wartości ułamkowej po przeliczeniu na grosze, weryfikuje **AC-2**.
- Wycena `70 × 200` po zmianie stawki, zarówno w formularzu, jak i w `createContactBooking`, weryfikuje **AC-3**.
- Brak ustawień lub błąd odczytu daje cenę domyślną, weryfikuje **AC-7**.
- Przekroczenie progu pola dolicza stałą dopłatę, a brak szerokości jej nie dolicza, weryfikuje **AC-8** i **AC-9**.
- Wymiary 19 cm i 301 cm są odrzucane, a wynik prawidłowy zaokrągla się do 10 zł, weryfikuje **AC-4** i **AC-5**.
- Zamówienie z zapisaną ceną pozostaje niezmienione po zmianie konfiguracji, weryfikuje **AC-6**.

## Build plan

1. Dodać migrację czterech pól ceny do `site_settings`, z wartościami domyślnymi i ograniczeniami bazy, spełnia **AC-1**, **AC-2**, **AC-7** i **AC-8**.
2. Rozszerzyć wspólną funkcję wyceny o konfigurację, wartości domyślne i walidację, spełnia **AC-3**, **AC-4**, **AC-5** i **AC-7**.
3. Podłączyć odczyt ustawień do strony wyboru, formularza klienta i serwerowego zapisu zgłoszenia, spełnia **AC-3**, **AC-6** i **AC-7**.
4. Dodać pola oraz server action w panelu admina, unieważnienie cache i komunikaty błędów, spełnia **AC-1**, **AC-2** i **AC-3**.
5. Dodać testy obliczeń, odczytu domyślnego, walidacji zapisu, dopłaty wielkogabarytowej i zachowania istniejącej ceny, spełnia **AC-2**, **AC-4**, **AC-5**, **AC-6**, **AC-7**, **AC-8** i **AC-9**.

## Consequences

**Positive**:
- Administrator zmienia główne parametry ceny bez wdrażania kodu.
- Wszystkie nowe wyceny korzystają z jednego źródła ustawień.
- Ograniczenia bezpieczeństwa i prezentacji pozostają poza panelem.

**Negative / tradeoffs**:
- Zmiana ustawień wpływa na wszystkie nowe wyceny od chwili odświeżenia danych.
- Publiczne strony muszą obsługiwać chwilowy brak ustawień podczas wdrażania migracji.

**Neutral**:
- Stare zamówienia zachowują historyczne ceny.
- Zmiana wymaga zastosowania migracji Supabase przed użyciem pól w panelu.

## Follow-up

- [ ] Po wdrożeniu sprawdzić w produkcyjnym Supabase, czy migracja została wykonana przed wdrożeniem kodu.

## References

**Project sources**:
- `lib/custom-rug-price.ts`, obecny wzór i wartości domyślne.
- `app/admin/dashboard/actions.ts`, istniejący model server actions dla administratora.
- `supabase/migrations/20260819_add_maintenance_mode.sql`, istniejący model globalnych ustawień.

**Practices & standards**:
- Przechowywanie kwot w najmniejszej jednostce waluty.
- Jedno źródło prawdy dla wartości używanych przez klienta i serwer.
