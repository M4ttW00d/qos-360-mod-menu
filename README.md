# Quantum of Solace (Xbox 360) – System Link Mod Menu

A GSC script mod menu for the multiplayer side of **007: Quantum of Solace** on a
JTAG/RGH Xbox 360, made for system link games between friends. No Dashlaunch plugins,
no memory patching: the menu is a game script that lives inside the game's own
`common_mp.ff` fast file, and it works with **Title Update 2 left enabled**.

Made for the lols with a friend. Offline / system link only. Don't be the person who
takes this anywhere near other people's games.

**This repository contains no game files.** You patch your own copy of the game with
the tools here; nothing from the disc or the title update is distributed.

## Controls (any button layout)

| Action | Input |
|---|---|
| Open / close | **Jump, then press X while in the air**, or **hold X for one second** |
| Move down | **RB** (grenade button) |
| Move up | **X** |
| Select | **RT** (fire button) |

Weapons are disabled while the menu is open so RT and RB are safe. Picking a weapon
closes the menu and hands you the gun. Every player in the match gets their own menu;
only the **host** console needs the mod installed, but install it on both so the files match.
Pages show 8 rows; moving past the last row scrolls.

## What's in it

- **Player Mods (you):** God Mode, Infinite Ammo, Explosive Bullets, Third Person, Wide FOV,
  all perks, Become Bond, Become Henchman, Hero Type cycle, Full Health, Kill Myself.
- **Weapons (given to you):** Golden Gun, gold variants, M32 launcher, Nail Gun, WA2000, M60E3,
  Magnum, SW500, S1300 auto shotgun, Glock 18, Phone, Max Ammo.
- **Game Mods (everyone):** Gravity, Jump Height, Speed, Time Scale, One-Shot Kills,
  Headshots Only, No Fall Damage, Unlimited Sprint, Knockback, Explode On Death,
  Weapon Roulette every 30 s.
- **Fun Stuff:** Earthquake, Explosion at aim, Bond statues, Vision modes, Drunk Mode,
  Body Double, Fireworks, Launch Everyone, Add Bots (experimental).
- **Other Players:** Teleport to someone, Bring Everyone, Swap Places, Freeze Others,
  Spin Others, Kill Others, Golden Guns For All, Everyone Is Bond, Explode Others.
- **Match:** Unlimited Time, No Score Limit, Restart Match.

Server dvars the menu changes are captured when the game session starts and restored on
every map load, so "Normal" always means the game's real default.

## Requirements

- An RGH/JTAG Xbox 360 running Aurora (or any dashboard with FTP) and the game installed
  as extracted files, e.g. `Hdd1/Games/Quantum Of Solace/`.
- Python 3 on a PC. No other dependencies.
- Your own `english/common_mp.ff` from the game folder (other languages: patch that
  language's `common_mp.ff` instead; `build_tu.py` currently patches the English file).
- If you have Title Update 2 installed (Aurora keeps it in `Hdd1/Cache/TU_10LC1VV_...`),
  your own copy of that file too.

## Install

1. FTP `english/common_mp.ff` from the console to your PC and **keep an untouched copy**.
2. Validate and build:

   ```
   python3 tools/gsc_check.py menu/qos_menu.gsc --builtins tools/builtins_confirmed.txt --strict
   python3 tools/build_ff.py path/to/original/common_mp.ff menu/qos_menu.gsc out/common_mp.ff
   ```

   The build verifies that the rest of the zone is byte-identical and re-extracts the
   script to check it. The checker warns about the two `path::function` calls it cannot
   verify without the game's scripts; to check those too, extract the scripts from your
   `common_mp.ff` (see `gsc_analyze.py`) and pass `--rawroot <that directory>`.
3. If Title Update 2 is installed, also build a hooked copy of it:

   ```
   python3 tools/build_tu.py path/to/original/TU_10LC1VV_000000S000000.00000000000G7 out/TU_10LC1VV_000000S000000.00000000000G7
   ```

   Aurora keeps **two** copies of a title update: the live one in `Hdd1/Cache/` and a
   backup under `Hdd1/Apps/Aurora/Data/TitleUpdates/<profile>/415607FF/<hash>/`. Replace
   both, otherwise Aurora copies the original back when you launch the game.
   Without the title update, skip this step; the base game is hooked by `build_ff.py` alone.
4. FTP `out/common_mp.ff` to `english/common_mp.ff` on the console (and the TU copies if
   applicable). Launch the game from the dashboard.
5. Host a system link match. About two seconds after you spawn a yellow
   "Mod menu loaded" message confirms the script is running.

To uninstall, put your untouched copies back.

## How it works

- `common_mp.ff` is a 28-byte header followed by one zlib stream. Scripts inside are raw
  files stored as `FFFFFFFF <len> FFFFFFFF <name>\0 <data>\0`.
- The menu is written into the slot of `maps/_vehicle.gsc`, a single-player script that
  the multiplayer game never loads, padded to exactly the original length so no size or
  header field changes. The padding is short comment lines, never a long whitespace run.
- One comment line in `maps/mp/gametypes/_globallogic.gsc` (`// hack to allow maps with no
  scripts to run correctly`) is replaced, same length, by `thread maps\_vehicle::init();`.
  Every gametype's `main()` calls that `init()`, so the menu starts in every mode.
- Title Update 2 ships its own `patch_mp.ff` containing a newer `_globallogic.gsc` that
  overrides the base one, so `build_tu.py` applies the same hook inside the TU's
  `patch_mp.ff` and recomputes the STFS package hashes (`stfs_rehash.py`). RGH kernels skip
  the signature check but still verify the hash chain.
- Damage effects use the `level.tweakPlayerDamage` hook that the game's own
  `Callback_PlayerDamage` already calls.

## Things learned the hard way (read before editing the script)

- **Only call engine functions in `tools/builtins_confirmed.txt`.** That list was built by
  finding every script the MP game actually compiles (`tools/gsc_analyze.py`) and
  collecting the engine functions they use. An unknown function is a compile error that
  stops every MP map from loading, which on an RGH console looks like a hard crash.
- **A single token longer than the script lexer's buffer kills the console.** Never pad a
  script with a long whitespace run or a giant block comment.
- **Each player only has a couple of free HUD element slots.** The game uses nearly all of
  the per-client budget; elements beyond it are silently never drawn. The whole menu is
  one text element plus one background shader.
- **Text elements longer than about 256 characters are dropped.** Keep each page short.
- **Text size 1.6 renders reliably.** Smaller sizes were never confirmed to draw.
- Run `gsc_check.py` with `--strict` before every build. It checks syntax against a grammar
  validated on all 124 scripts the game compiles, resolves every call, checks argument
  counts for script functions and rejects duplicate `case` labels.

## Repository layout

```
menu/qos_menu.gsc           the mod menu source
menu/stage1_test.gsc        tiny script that only prints a message, for testing the hook
tools/build_ff.py           patch a common_mp.ff with a script
tools/build_tu.py           patch Title Update 2's patch_mp.ff and rehash the package
tools/stfs_list.py          minimal STFS (CON/LIVE/PIRS) reader
tools/stfs_rehash.py        verify / recompute STFS hash tables
tools/gsc_check.py          GSC syntax and call checker
tools/gsc_analyze.py        find the compiled script set and confirmed builtins
tools/builtins_confirmed.txt  engine functions proven to exist in QoS MP
tools/compiled_files.txt    the scripts the MP game compiles
```

## License

MIT. The game, its scripts and its title update belong to Activision; nothing of theirs is
included here.
