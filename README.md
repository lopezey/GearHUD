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

## Features

- **Strive-style top bar:** health bars tuck behind the circular portraits with fighter names (or player usernames + custom colors in online matches) directly on the bar, a thorned center clock showing seconds and ticks, and a 75% Whiff Cancel notch on the Burst bar.
- **Full-screen `COUNTER!` and KO moments:** `COUNTER!` and KO callouts (`SLASH!`, `PERFECT`, `TIME'S UP`, `DOUBLE K.O.`) render behind the fighters on the stage floor with a diagonal cut, plus a `PLAYER 1 WIN` / `PLAYER 2 WIN` banner replacing the plain win label.
- **Action callouts:** slashed banners for **SUPER** (showing the move's actual name and super level), **BURST!**, **PARRY!**, **FREE CANCEL**, and **WHIFF**.
- **Two combo counter styles:** switch between **Strive** (default — translucent game combo digits that grow with hit count, 7 slanted waveform bars, and `Beat` on combo end) and **Classic** (slashed red/yellow bands) in Mod Options.
- **Custom HUD compatibility:** fighters that bring their own custom HUD (such as Hacker, Green, Red, and Wrath) keep their side untouched.
- **Visual only (`client_side: true`):** never writes to match state, safe for online play and replays.

## Controls & Mod Options

- **`F2`** — swap between Gear HUD and the vanilla HUD at any time.
- **`F1`** — the game's built-in toggle still hides everything cleanly.
- **Mod Options → Gear HUD** — toggle `COUNTER!`, `COUNTER! flash brightness (%)`, `KO (SLASH!)`, `SUPER`, `BURST!`, `PARRY`, `FREE CANCEL`, `WHIFF`, and **Combo counter style** (`Strive` / `Classic`).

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
```

## License

[MIT](LICENSE)
