<div align="center">

![Guilty Gear Hustle](images/logo.png)

# Gear HUD

A Guilty Gear Strive-inspired, client-side HUD mod for **Your Only Move Is HUSTLE** (Godot 3.5.1), built in the game's own flat pixel style.

</div>

| COUNTER! | SLASH! (KO) |
| :---: | :---: |
| ![COUNTER! across the stage behind both fighters](images/counter.png) | ![SLASH! KO moment with PLAYER 1 WIN banner](images/ko.png) |
| **SUPER** | **Strive Combo Counter** |
| ![1000 CUTS super callout](images/super.png) | ![Strive-style combo counter with 7 slanted waveform bars](images/combo.png) |
| **Character Select (Strive)** | **Pre-Match Versus Splash** |
| ![Guilty Gear Strive Versus character select screen](images/character_select.png) | ![Strive-style pre-match Versus screen with rotating gear](images/versus.png) |
| **Character Select (GGXX Wheel)** | **Character Select (Xrd Rev 2)** |
| ![Guilty Gear XX radial wheel character select screen](images/ggxx_select.png) | ![Guilty Gear Xrd Rev 2 honeycomb character select screen](images/xrd_select.png) |

## Features

- **Strive-style top bar:** health bars tuck behind the circular portraits with fighter names (or player usernames + custom colors in online matches) directly on the bar, a thorned center clock showing seconds and ticks, a 75% Whiff Cancel notch on the Burst bar, and a low-HP crimson danger pulse on the health bar and portrait ring below 25% HP.
- **Segmented Tension (Super) bars** with 4 quarter-bar notches that shift from deep rose while charging to pulsing crimson-pink at 1–8 bars and radiant gold at max meter.
- **Three Character Select styles** (switchable live under Mod Options → Gear HUD → **Character select style**): **Strive** (default 8-column slanted grid, 24/page), **GGXX Wheel** (concentric radial wheel with center `RANDOM` core, 24/page), and **Xrd Rev 2** (interlocking 7-row 34-cell honeycomb cluster with center `? RND` hex and angled name ribbons, 34/page). All three share YOMI's P1 lavender / P2 coral-pink palette, a collapsible top-center `MATCH RULES` drawer, a Strive-styled search bar, Strive-styled style/options popups, and ultrawide centering support.
- **Your Only Select** and **Character Codex** compatibility: Your Only Select provides portrait framing and opacity, right-click favorites, filters, custom author wordmarks on the name banners, and local click-to-change picks; Character Codex's `OPTIONS` / `PLAY!` card prompt renders in matching Strive style directly on the roster cards. Turn off **Character select screen** to use another selector's layout.
- **Action selection** defaults to **Gear** (steel plates, spiked DI/Direction/JumpArc dials, centered 8-way pads, translucent sliders, and auto-expanding headers for long attack names). Switch to **Roman Cancel** for cyan magic-halo dials, sliders, and compact switches, or **Vanilla** to restore the entire action bar, DI wheel, character controls, and bottom utility strip to base game — under Mod Options → Gear HUD → **Action selection style**, or press **`F2`** live in-match to cycle between all three.
- **Air Options and Free Cancels** sit between each portrait and Burst. Spent charges dim, counts above four use a number, and fighters with air gauges keep a fuel bar.
- **Full-screen `COUNTER!` and KO moments:** `COUNTER!` and KO callouts (`SLASH!`, `PERFECT`, `TIME'S UP`, `DOUBLE K.O.`) render behind the fighters on the stage floor with a diagonal cut, plus a `PLAYER 1 WIN` / `PLAYER 2 WIN` banner replacing the plain win label.
- **Side pop-ups** use Outlined text by default. Choose Compact bands for color accents. Super shows the move and level for 1.4 seconds, Burst and Parry hold for 1.2 seconds, and Free Cancel and Whiff hold for 1 second.
- **Turn information** includes last move nameplates beneath the health bars and a frame advantage banner above the action buttons.
- **Round start** opens with a Strive-style **Versus** screen (top-left P1 name with lavender shadow, rotating center gear, bottom-right P2 name with coral-pink shadow) followed by `DUEL 1` and `LET'S ROCK!` — works in live matches, modded matchups, and replays.
- **In-match menus & utility strip:** Pause (`Esc`), Post-Match (`Rematch` / `Quit`), Replay Controls (`Playback`), the In-Match Chat Box, and the bottom utility strip all share the same dark-ink and crimson Strive theme.
- **DI and character controls** style the existing inputs, including Mutant's Juke, Cowboy's Sight, 8-way/horizontal pads, semicircle `JumpArc` plots, `Direction` dials, toggle buttons, sliders, and dropdowns.
- **Two combo counter styles:** switch between **Strive** (default — translucent game combo digits that grow with hit count, 7 slanted waveform bars, and `Beat` on combo end) and **Classic** (slashed red/yellow bands) in Mod Options.
- **Custom health bars** are replaced by Gear HUD by default. Enable **Restore custom fighter health bars** in Mod Options to keep a fighter's own HUD on their side. The other player can still use Gear HUD.
- **Visual only (`client_side: true`):** never writes to match state, safe for online play and replays.

## Mod Options

Open **Mod Options → Gear HUD** to configure every section independently:

- **Screens & Compatibility:** Character select screen, Character select style (`Strive` / `GGXX Wheel` / `Xrd Rev 2`), Restore custom fighter health bars.
- **Match Callouts:** Round start (Versus / DUEL 1), `COUNTER!`, `COUNTER! flash brightness (%)`, `KO (SLASH!)`, `SUPER`, `BURST!`, `PARRY`, `FREE CANCEL`, `WHIFF`.
- **HUD & Controls:** Combo counter style (`Strive` / `Classic`), Side pop-up style (`Outlined text` / `Compact bands`), Action selection style (`Gear` / `Roman Cancel` / `Vanilla` — or press `F2` in-match), Frame advantage banner, Last move nameplates, DI wheel, and Character-specific controls.

![Gear HUD page in Mod Options](images/options.png)

## Install

### Manual (from source)

1. Clone or download this repository.
2. Build `GearHUD.zip` with PowerShell (do not zip with Explorer or `Compress-Archive` — Windows backslashes make the game's mod loader skip the zip):

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File build_mod.ps1
   ```

3. Copy `GearHUD.zip` into your game's `mods` folder (e.g. `...\steamapps\common\YourOnlyMoveIsHUSTLE\mods\GearHUD.zip`).
4. Enable mods in-game and restart.

## Compatibility

- Tested on **Your Only Move Is HUSTLE v1.11.4 hotfix 2**.
- Safe with undo, replay playback, and custom stages.

## Development & Testing

`tests/test_in_game.py` builds `GearHUD.zip` and runs automated test scripts inside a sandboxed copy of the game (`.sandbox/`, ignored by git) without touching your real install or saves:

```powershell
python tests/test_in_game.py tests/smoke.gd
python tests/test_in_game.py tests/options.gd
python tests/test_in_game.py tests/ko.gd
python tests/test_in_game.py tests/super_burst.gd
python tests/test_in_game.py tests/hud_polish.gd
python tests/test_in_game.py tests/air_cancel.gd
python tests/test_in_game.py tests/action_style.gd
python tests/test_in_game.py tests/turn_hud.gd
python tests/test_in_game.py tests/character_select.gd
python tests/test_in_game.py tests/select_compat.gd
```
