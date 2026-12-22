# NotchPocket v2

Nativní macOS aplikace v čistém **Swiftu (`AppKit` + `SwiftUI`)** navržená pro **MacBook M2** (cíl pod **~200 MB RAM**, v klidu výrazně méně, 0 externích knihoven). Promění notch v **Apple-crafted kapsu s 15 nástroji**, plnou podporou **`⌘C` / `⌘V` / `⌘X` / `⌘A` / `⌘Z`**, plynulými **60/120 Hz spring animacemi**, **Drag & Drop File Shelfem** a **vícevláknovým AI chatem**.

Build probíhá automaticky přes **GitHub Actions** (`macos-15`, Apple Silicon `arm64`).

---

## Novinky ve v2

- **Opravené klávesové zkratky (`⌘C`, `⌘V`, `⌘X`, `⌘A`, `⌘Z`):** Plnohodnotné nativní macOS Edit menu v `NSApp.mainMenu` + okamžitý focus na první kliknutí + nativní `NSTextView` editor v **Notes**.
- **Plynulé 60/120 Hz GPU animace:** Notch se rozbaluje uvnitř fixního průhledného plátna (`canvasRect`) pomocí SwiftUI pružin (`spring`) bez zadrhávání `NSWindow` resize; mimo panel jsou kliknutí plně průchozí.
- **Apple-crafted design systém:** Obsidian dark-glass panely s jemným horním leskem (`specular bevel`), `matchedGeometryEffect` pilulkové přepínače, Control Center posuvníky, lesklé macOS dock ikony s hover zvednutím a tooltipem.
- **True Drag & Drop File Shelf (`Files`):** Odkládací prostor pro libovolné soubory a složky s náhledy obrázků, nativním **drag-outem zpět do jiných aplikací**, `Copy All`, `Zip`, `AirDrop` a volitelným rozbalovacím konvertorem (`JPG/PNG/HEIC/TIFF/PDF`).
- **Quick AI Chat s vlákny a customizací:** Boční lišta uložených chatů (auto-pojmenování, přejmenování, mazání), presety person (`Concise`, `Coder`, `CZ ↔ EN`, `Editor`, `Custom`), nastavení **Temperature**, **Max Tokens** (`512–4K`), vlastního system promptu, Markdown + bloky kódu s tlačítkem *Copy*, *Retry* a přílohou ze schránky.
- **Bonusy:** **Quick Math kalkulačka** přímo v `⌘K` (`2490 * 1.21` → Enter zkopíruje výsledek) a nativní **Eyedropper (`Pick Color`)** v Clipboardu (`NSColorSampler`).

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

---

## Všech 15 nástrojů

1. **Home** — Now Playing (interaktivní scrubber, animovaný ekvalizér, Music/Spotify), Next Up, Today's tasks, rychlé dlaždice, Thought of the Day
2. **Tasks** — Úkoly, filtry To do / Done, časovač nebo poslání do AI
3. **Timers** — Více souběžných časovačů + Pomodoro presety (kruhový progress vedle zavřeného notche)
4. **Calendar** — Události a připomínky přes nativní `EventKit`
5. **Stats** — Živé CPU, RAM, síť, disk, baterie + cykly (polling jen když je tab otevřený)
6. **Screen Time** — Denní / týdenní přehled aplikací, počet přepnutí a nejdelší fokus
7. **Weather** — Open-Meteo (aktuální, hodinová a 7denní předpověď)
8. **Clipboard** — Historie + **Eyedropper (`Pick Color`)**, HEX vzorky, soubory a obrázky
9. **File Shelf** — Drag & drop odkládací prostor + `Copy All` / `Zip` / `AirDrop` / `Convert`
10. **Notes** — Nativní `NSTextView` editor (`⌘C/⌘V/⌘Z`), streak a *Polish with AI*
11. **Units** — Délka, hmotnost, teplota, data, rychlost, čas, plocha, objem a měny
12. **Emoji** — Rychlé vyhledávání (EN/CZ), kategorie, naposledy použité
13. **LED Message** — Plynule rolující banner vedle zavřeného notche
14. **Sounds** — Procedurální mixér (Rain, Ocean Waves, Fireplace, Brown/Pink Noise)
15. **Quick AI Chat** — Vlákna, persony, temperature/max tokens, Markdown & 7 poskytovatelů (OpenAI, Anthropic, Gemini, OpenRouter, Groq, Ollama, Custom API)
