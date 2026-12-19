# Gear HUD: handoff

A visual-only HUD mod for **Your Only Move Is HUSTLE** (Godot **3.5.1**, GDScript 3, not Godot 4).
It has Guilty Gear Strive's layout, drawn in YOMI's own flat pixel style. Version 0.3 is finished and
installed at `E:\SteamLibrary\steamapps\common\YourOnlyMoveIsHUSTLE\mods\GearHUD.zip`, and the user likes it.

## Next task: a settings page

Add a "Gear HUD" page to the game's built-in Mod Options menu:
- COUNTER! on/off, and a 0-100% strength for its full-screen white flash
- PARRY, FREE CANCEL and WHIFF, each on/off

How the game's options work (read `SoupModOptions/ModOptions.gd` after unpacking the source, see below):
- Create `GearHUD/ModOptions.gd` with `extends "res://SoupModOptions/ModOptions.gd"`. In `_ready()` call
  `generate_menu("GearHUD", "Gear HUD")`, then `add_label(id, text)`, `add_bool(id, text, default)`,
  `add_number_slider(id, text, default, {"min_value": 0, "max_value": 100})`, and finally `add_menu(page)`.
- Register it in `ModMain.gd`'s `_init(modLoader)`: `modLoader.installScriptExtension("res://GearHUD/ModOptions.gd")`.
- Read values with `get_node("/root/Main/ModOptions").menu.menus["GearHUD"].current_values`. That path can be
  missing early on, so check for null and use defaults. Godot saves the settings by itself.
- `Watcher.gd` decides what to show, so the on/off checks belong there. `CounterMoment.gd` draws COUNTER!;
  a lower strength should dim the letters, not remove the dark outline that keeps them readable.
- A working page from an earlier version of this mod is in `../yomi-strive-hud/StriveHUD/ModOptions.gd`.

Ideas after that: a KO moment (show the user a picture first), then supers and bursts, then the Steam Workshop.

## Files

| File | Job |
|---|---|
| `GearHUD/ModMain.gd` | Entry point. The loader only runs names starting with `modmain`. F2 swaps HUDs |
| `GearHUD/Adapter.gd` | Reads the match into a dictionary, fades and moves vanilla HUD pieces |
| `GearHUD/Watcher.gd` | Detects counters, parries, whiffs and free cancels |
| `GearHUD/CounterMoment.*`, `cut.gdshader` | The full-screen COUNTER! |
| `GearHUD/hud/Hud.*` | Draws the dictionary. `Side.tscn` is one player's side, mirrored for player 2 |
| `GearHUD/hud/SlantBar.gd`, `Icons.gd`, `Combo.*`, `Popup.*` | Bars, air/cancel icons, combo number, pop-ups |
| `build_mod.ps1` | Builds `GearHUD.zip` |
| `tests/` | Runs the mod in a private copy of the game |

## Build, test, install

```powershell
python tests/test_in_game.py tests/smoke.gd     # builds the zip, then tests it in the real game
python tests/test_in_game.py --source           # unpacks the game's scripts to .sandbox/source to read
```

Each `CHK` line says what to expect. Also look at the screenshots in `.sandbox/shots`.
To test with other mods, add their zips: they are in the game's `mods` folder and in
`E:\SteamLibrary\steamapps\workshop\content\2212330`. Some modded fighters will not load this way,
with or without this mod, because the test skips the game's character loader.

To install, close the game and copy `GearHUD.zip` over the one in its `mods` folder. Ask the user first.

## Rules learned the hard way

- **Never write to the match.** Online play depends on it, and `_metadata` says `client_side: true`.
- **Never zip with `Compress-Archive` or Explorer.** Use `build_mod.ps1`: backslash paths make the loader skip the mod.
- Fade vanilla nodes with `modulate.a`; do not hide them. The game keeps updating them and reads their visibility.
- Read fighter values through `_get()`. Modded fighters may lack them.
- Some fighters bring their own HUD (Hacker, Green, Red, Wrath). `Adapter._has_own_hud()` leaves their side alone.
- COUNTER! must stay inside the Game node (`z_index -5`). On a layer behind it, custom stages cover it.
- The game renders at 640x360, so every pixel counts. Use the game's own font, `res://ui/PixeloidSans-Bold.ttf`, at multiples of 9.
- Undo and replays rewind the clock (`current_tick` drops, `ReplayManager.resimulating`). Skip animations then.
- Super bars stay still during turns and sit at the bottom only in replays and after a KO. The user asked for this.
- Script errors from the Green and Spellblade mods in the game's log were there before this mod.

## What the user likes

They rejected two earlier looks as "AI generated": steel with gradients and gloss, then flat slabs with
scratched lettering. They approved this one, which copies the layout of Strive's real HUD and keeps the game's
own art. They do not want to draw anything. **Show a picture and get a yes before building any new look.**

## Not tested yet

Online matches, and the fighters Yellow, Edda, Umbra, The Dark Lord and Kirin.
