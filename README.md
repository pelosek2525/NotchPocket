# NotchPocket v3

Nativní macOS aplikace v čistém **Swiftu (`AppKit` + `SwiftUI`)** navržená pro **MacBook M2** (0 externích knihoven). Promění notch v bleskově rychlou **Midnight Navy** kapsu s **15 nástroji** a čistými nativními **Apple SF Symbol** ikonami.

Build probíhá automaticky přes **GitHub Actions** (`macos-15`, Apple Silicon `arm64`).

---

## Novinky ve v3

- **Bleskové 120 fps GPU animace notche:** `NSPanel` zůstává trvale na pevném průhledném plátně (žádný `setFrame` při hoveru), otevírání běží výhradně přes GPU `scaleEffect` + `opacity` bez animovaného stínu a dotazy na pozadí (Calendar/Music/Bluetooth) se spouští až **po** dojetí pružiny.
- **Midnight Navy téma (výchozí):** Námořnicky modrý gradient (`#070F1E → #102344`) s volitelným přepnutím na **Graphite** nebo **Obsidian** v *Settings*.
- **Čisté Apple SF Symbols ikony:** Minimalistické hierarchické Apple ikony bez barevných krabiček.
- **Opravené `⌘K` vyhledávání bez pípání:** Nativní AppKit `NSTextField` s okamžitým focusem, plnou navigací **`↑` / `↓`**, spuštěním přes **`Enter`**, zavřením přes **`Esc`**, **Quick Math kalkulačkou**, **OCR** i vyhledáváním **Snippetů**.
- **Zjednodušený Quick AI Chat:** Čistá 3dílná lišta bez duplicitních šipek, **trvale ukládané vlastní modely** (přidej ručně nebo stáhni živě přes **`Fetch`**), přehledný **Error Banner** (žádný uříznutý JSON!) a tlačítko **`OCR → AI`**.
- **AirPods / Bluetooth baterie & Audio Switcher:** Rychlé přepínání audio výstupu (reproduktory / AirPods / sluchátka) a baterie připojených zařízení přímo v **Home** i **Stats**.
- **Snippets:** Rychlé šablony textů (podpis, IBAN, rychlá odpověď) v **Clipboard → Snippets** i přes `⌘K`.
- **Lokální Vision OCR Screenshot:** Vybereš oblast obrazovky (nebo obrázek ze schránky) a Apple Vision (`cs-CZ` + `en-US`) zdarma a offline vytáhne text do schránky nebo AI chatu.
- **Minimální Markdown v Notes:** Lišta `H / B / I / • / ☐ / </>` + režim **`Preview`** s **interaktivními zaškrtávacími checkboxy**.

---

## Jak stáhnout a spustit (bez Xcode)

1. Otevři záložku **Actions** v tomto GitHub repozitáři.
2. Klikni na nejnovější zelený běh workflow **Build NotchPocket (macOS Apple Silicon)**.
3. V sekci **Artifacts** stáhni **`NotchPocket-arm64`**.
4. Rozbal zip a otevři `NotchPocket-arm64.dmg` → přetáhni **NotchPocket.app** do **Applications**.
5. Při prvním spuštění odstraň karanténu v Terminálu (ad-hoc podpis bez placeného Developer certifikátu):
   ```bash
   xattr -cr /Applications/NotchPocket.app
   open /Applications/NotchPocket.app
   ```
6. Najeď myší nad notch (nebo stiskni **`⌥Space`**).
