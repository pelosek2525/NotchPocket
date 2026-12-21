# NotchPocket

Nativní macOS aplikace v čistém **Swiftu (`AppKit` + `SwiftUI`)** navržená pro **MacBook M2 a minimální spotřebu RAM** (0 externích knihoven, žádný Electron/WebView). Promění notch v kapsu s **15 nástroji** — včetně **rychlého AI chatu přes API** s výběrem poskytovatele.

Build probíhá automaticky přes **GitHub Actions** (`macos-15`, Apple Silicon `arm64`), takže nepotřebuješ mít nainstalovaný Xcode.

---

## Jak stáhnout a spustit (bez Xcode)

1. Otevři záložku **Actions** v tomto GitHub repozitáři.
2. Klikni na nejnovější zelený běh workflow **Build NotchPocket (macOS Apple Silicon)**.
3. V sekci **Artifacts** stáhni **`NotchPocket-arm64`**.
4. Rozbal zip a otevři `NotchPocket-arm64.dmg` → přetáhni **NotchPocket.app** do **Applications**.
5. Protože je aplikace podepsaná jen ad-hoc (bez placeného Apple Developer certifikátu), při prvním spuštění spusť v Terminálu:
   ```bash
   xattr -cr /Applications/NotchPocket.app
   open /Applications/NotchPocket.app
   ```
6. Najeď myší nad notch (nebo stiskni **`⌥Space`**).

---

## Proč šetří RAM

- **Lazy view lifecycle:** Při zavřeném notchi se SwiftUI strom rozbaleného panelu kompletně odpojí.
- **Pouze 1 aktivní nástroj:** Místo `TabView` (které drží všechny panely v paměti) se vždy renderuje jen aktuálně vybraný nástroj.
- **Bez těžkých blur vrstev:** Čistě matná `#0A0A0C` splývá s fyzickým notchem a šetří paměť `WindowServer`u.
- **On-demand senzory:**
  - `Stats` (CPU, RAM, síť, disk, baterie + cykly) běží **jen** při otevřeném tabu `Stats`.
  - `Screen Time` nepoužívá žádný timer — pouze event `NSWorkspace.didActivateApplicationNotification`.
  - `Clipboard` ukládá obrázky jako zmenšené JPEG náhledy na disk místo bitmap v RAM (max 50 položek, lze pozastavit).
  - `Sounds` generuje déšť/vlny/krb/šum procedurálně přes `AVAudioEngine` (0 MB zvukových souborů) a po vypnutí engine uvolní.
  - V **Settings** vidíš živou hodnotu RAM (`phys_footprint`) a můžeš vypnout jakýkoliv nástroj.

---

## Všech 15 nástrojů

1. **Home** — Now Playing (Apple Music & Spotify), Next Up (Kalendář), Today's tasks, rychlé dlaždice, Thought of the Day
2. **Tasks** — Úkoly, filtry To do / Done, spuštění časovače nebo poslání do AI
3. **Timers** — Více souběžných časovačů + Pomodoro presety (zobrazují se vedle zavřeného notche)
4. **Calendar** — Události a připomínky přes nativní `EventKit` (funguje s iCloud i Google účty v macOS Calendar)
5. **Stats** — Živé CPU, RAM, síť, disk, zdraví a počet cyklů baterie
6. **Screen Time** — Denní / týdenní přehled aplikací, počet přepnutí a nejdelší fokus
7. **Weather** — Aktuální počasí, hodinová a 7denní předpověď (Open-Meteo, bez API klíče)
8. **Clipboard** — Historie textů, odkazů, HEX barev, souborů a obrázků
9. **Files** — Drag & drop na notch + konverze JPG / PNG / HEIC / TIFF / PDF → `~/Downloads` + AirDrop
10. **Notes** — Rychlé poznámky, počítadlo slov, denní streak a *Polish with AI*
11. **Units** — Délka, hmotnost, teplota, data, rychlost, čas, plocha, objem a měny (ECB / offline fallback)
12. **Emoji** — Rychlé vyhledávání (EN/CZ), kategorie, naposledy použité
13. **LED Message** — Status banner vedle zavřeného notche (*„On a call 📞“*, *„Back in 5“*…)
14. **Sounds** — Procedurální mixér (Rain, Ocean Waves, Fireplace, Brown/Pink Noise)
15. **Quick AI Chat** — Rychlý streamovaný AI chat přes API uložené bezpečně v macOS **Keychain**:
    - **OpenAI** (`gpt-4o-mini`, `gpt-4o`, `o4-mini`)
    - **Anthropic** (`claude-3-5-haiku-latest`, `claude-sonnet-4-20250514`)
    - **Google Gemini** (`gemini-2.5-flash`, `gemini-2.5-pro`)
    - **OpenRouter** (`openai/gpt-4o-mini`, `anthropic/claude-3.5-sonnet`, `google/gemini-2.5-flash`)
    - **Groq** (`llama-3.3-70b-versatile`, `llama-3.1-8b-instant`)
    - **Ollama (Local)** (`llama3.2`, `qwen2.5:3b`, `mistral` — bez API klíče)
    - **Custom OpenAI-compatible API** (vlastní endpoint a model)
