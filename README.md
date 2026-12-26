<div align="center">

![Gear HUD](images/logo.png)

# Gear HUD

A Guilty Gear Strive-inspired, **100% client-side** HUD & Character Select overhaul for **Your Only Move Is HUSTLE**.  
Built in the game's flat pixel style.

Available on **[Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3860118776)**, as a **[GitHub download](https://github.com/lopezey/GearHUD/releases/latest)**, or build from source below.

</div>

| COUNTER! | SLASH! (KO) |
| :---: | :---: |
| ![COUNTER!](images/counter.png) | ![SLASH! KO](images/ko.png) |
| **Strive Combo Counter** | **DUEL 1** |
| ![Combo Counter](images/combo.png) | ![DUEL 1](images/duel.png) |
| **Character Select (Strive)** | **Character Select (Ultimax)** |
| ![Strive Select](images/character_select.png) | ![Ultimax Select](images/ultimax_select.png) |

## Features

| Category | Highlights |
| :--- | :--- |
| **Strive Top HUD** | Translucent health bars, embossed split-color names, circular portraits, spiked clock with a faded ninja, 75% Burst notch, low-HP pulse, and Air Options / Free Cancels |
| **Tension Bars** | 4-notch segmented Super meters that shift color from charging to ready to max |
| **5 Character Select Styles** | Switch live between **Strive**, **Strive (Alt)**, **GGXX Wheel**, **Xrd Rev 2**, and **Ultimax** — with collapsible Match Rules, Strive search/popups, and ultrawide centering |
| **Match Intro** | Animated **Versus** → arched **DUEL 1** → **LET'S ROCK!** sequence in live matches and when a replay is opened (or a short one with no wait) |
| **Callouts & Combos** | **COUNTER!** on the side or full screen by how hard it hits, full-screen **SLASH!** KO, Strive & Classic combo counters (with damage/proration and Replay-only scaling), frame advantage banner, last move plates, and side pop-ups |
| **Styled Menus** | Strive-themed Pause (`Esc`), Post-Match, Replay Controls, and In-Match Chat |
| **Mod Compatibility** | Built-in support for **Your Only Select**, **Character Codex**, and custom fighter HUDs (keep them for every fighter, or only the ones you pick) |

## Mod Options

Everything can be toggled or customized live under **Mod Options → Gear HUD**:

- **Screens & Compatibility:** Character select screen, Character select style (`Strive` / `Strive (Alt)` / `GGXX Wheel` / `Xrd Rev 2` / `Ultimax`), Names on character select portraits, Restore all custom fighter health bars, Characters that keep their own bar.
- **Added in 1.3:** Look preset *(Workshop version)*, Announcer voice *(Workshop version)*: `With Strive HUD art` / `Always` / `Replays only` / `Off`, COUNTER! size (`By how hard it hits` / `Always big` / `Always small`), Replay intro (`Full` / `Short (no wait)` / `Off`), Zoom and freeze on big counters (replays only), Keep callouts with other HUD styles.
- **Added in 1.2:** Super meter position (`Bottom of screen` / `Under health bar` / `Same as the base game`, which is under the health bar in a match and at the bottom in replays), LETHAL! warning on predicted kills, Show combo counter (`Always` / `Always + replays with HUD off` / `Replays only, even with HUD off`), search box for the character list.
- **Text font** *(Workshop version)*: `Game font` (default) or `Guilty Gear Strive` for Gear HUD's text. The game's own menus and buttons keep the game font.
- **HUD art** *(Workshop version)*: `GG Hustle` (default) or `Guilty Gear Strive` for the gears, wings, clock crest, KO and round-start words and combo numbers.
- **Match Callouts:** Round start, `COUNTER!` + flash brightness, `KO (SLASH!)` + delay (0 to 3 seconds), `SUPER`, `BURST!`, `PARRY`, `PUNISH`, `REVERSAL`, `FREE CANCEL`, `WHIFF`.
- **New in 1.5:** Character select shows portraits the way the game's own buttons do, on rounded cards. `Strive (Alt)` has slanted cards with bright portraits, and the names on them can be turned off in every style. The Xrd hexagons are bigger, with bronze frames on orange. The GGXX wheel is bigger too, with steel plates and characters on both rings. `Ultimax` is a new style with a slanted strip of portraits that swells toward both ends of a red and black screen. The move preview shows the damage it will do as a number (`Damage number in the move preview`). With the Lethal Indicator mod on, LETHAL! style picks `Gear HUD`'s word or that mod's picture. Fighters who can hold more health than their maximum get another bar on top. SLASH! waits for the Impact Frame mod to finish. On `GGXX Wheel` and `Xrd Rev 2`, fighters can be picked while searching with Your Only Select on, and the styles menus fit their lists. Names too long for a portrait get a second line or are shortened instead of being squashed, and portraits keep their pixels sharp.
- **Added in 1.4:** Exact health, super and burst numbers on the bars when Quality Of Life or Ranked Utilities shows them. The combo number is now behind the fighters. The sections in Mod Options open and close. On character select you can click a side to change that pick (local matches). The Lethal Indicator mod's own picture shows on the health bar. So do Quality Of Life's health sections, when that mod has them on. In the Strive look, COUNTER, PUNISH and REVERSAL match Strive's own, and the pop-ups and the last move sit on its faint banner.
- **HUD & Controls:** Combo counter style (`Strive` / `Classic`), Strive combo scaling (`Always` / `Replays only` / `Off`), Side pop-up style (`Outlined text` / `Compact bands`), Frame advantage banner, Last move nameplates.

## Install

### Steam Workshop (Recommended)
1. Subscribe to **[Gear HUD on Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3860118776)**.
2. Enable mods in-game and restart.

### GitHub Release
1. Download **[GearHUD.zip](https://github.com/lopezey/GearHUD/releases/latest/download/GearHUD.zip)** from the [latest release](https://github.com/lopezey/GearHUD/releases/latest). Don't unzip it.
2. Put it in your game's `mods` folder (`...\YourOnlyMoveIsHUSTLE\mods\GearHUD.zip`).
3. Enable mods in-game and restart.

This version has the game look only, and you update it yourself. Use it or the Workshop version, not both.

### From Source
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File build_mod.ps1
```
Copy `GearHUD.zip` into your game's `mods` folder (`...\YourOnlyMoveIsHUSTLE\mods\GearHUD.zip`) and restart. *(Use `build_mod.ps1`, not Explorer or `Compress-Archive`, so zip paths use forward slashes.)*

The Guilty Gear Strive font, art and voice lines belong to Arc System Works and are not in this repository. A build from source uses the game look shown above, and leaves out the settings that need those files.

## Compatibility & Testing

- Tested on **Your Only Move Is HUSTLE v1.11.5** (`client_side: true`, safe with online play, undo, replays, and custom stages).
- Automated sandbox tests: `python tests/test_in_game.py tests/smoke.gd` (see `tests/` for all suites).
- Local online match between two copies of the game: `python tests/online_match.py` (compares both sides every turn).
