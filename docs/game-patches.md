# PS5 game patches

Patch files in the PS-Game-Patch XML format change a game's executable when it starts. Read from
each project's own page on 2026-11-28.

## The watch list

- `pst game-patches` reads only the repositories in `GAME_PATCH_REPOS` in [`pst.py`](../pst.py).
- A repository joins the list by a reviewed commit, after its patch file was read: a patch file
  rewrites game code, so no repository is followed because a search or a link found it.

## Loaders

| | [PS Patch System][pps] | [OnionHEN][onion] |
|---|---|---|
| What it is | A patch loader with a web page on port 23900 | A toolbox: overlay, fan control, payload manager, patch engine |
| Ships as | ELF payloads only | One ELF payload |
| Firmware its page lists | PS5 3.00 to 12.70 | 13.0 to 13.6 since v0.9.0 |
| Reads PS5 patch files from | `/data/user/patches/xml_prospero/` | Game Patches: `/data/OnionHEN/patches/xml/<TITLEID>.xml` or `<TITLEID>_<VERSION>.xml`; Cheats also read them from `/data/OnionHEN/cheats/` |
| Reads PS-Game-Patch XML | Yes | Since [PR #127][onion127], merged after v0.9.0; the nightly build has it |
| Forces 120 Hz output | Yes, a setting | Since v1.0.0: Game Tools has Unlock HFR / VRR and Force 120Hz, both off by default |
| Applies a patch | When the game starts | Game Patches: when the game starts, with the toggles kept per game. Cheats: into the running game, reset at every start. It downloads no XML catalog |
| Limits | | A `bytes` line of at most 255 bytes and a Note of at most 255 characters; a patch over either is skipped whole |

One loader per game: both apply the same file.

## [VI-Patch][vi]

- Patches for PPSA38500. Since v1.7 the release ships `PPSA38500-XML.zip` with one
  `PPSA38500.xml` per game version, in a folder named after it (`01.002.001/`, `01.002.002/`).
- Two forms: the XML files for a loader, and `vi-patch.elf`, sent before every game start. Use
  one, not both.
- The 60 FPS and 40 FPS patches need a 120 Hz screen and 120 Hz forced on in PS Patch System.
- The repository carries no licence.
- In OnionHEN, v1.5's Weather fix (a 306-character Note), No clothing and Mandy replaces Lucia
  (lines of 893 and 1127 bytes) are skipped (its log, 2026-11-28).
- Skip intro logos acts when the game starts. VI-Patch's payload, applied to a running game,
  also rewrites the frame time the game computed at 30 FPS; the XML has no such line.

## Frame generation for GTA VI

Read from each project's page on 2026-12-01 and 2026-12-05. LPZ-Framegen publishes its own Payload
Manager catalog; ps5-mvfg is in `WATCHED_PAYLOADS`. Run one at a time, since both inject into the game.

| | [LPZ-Framegen][lpz] | [ps5-mvfg][mvfg] |
|---|---|---|
| Console | Base PS5 | One file for base PS5 and PS5 Pro since v0.9; `auto-mvfg120.elf` stays resident and arms every launch |
| Frames | 30 to 60 | Chosen live in its menu: 40 to 120, 60 to 120, 30 to 60, unlocked, off |
| Generator | MihawkGen; Lossless Scaling's when you own it | MOTION, FSR3 or LSFG; every mode needs `Lossless.dll` 3.2.2.0 at `/data/ps5-lsfg/` |
| Next to patches | Works beside VI-Patch and PS Patch System | Applies its own game patches at start; not beside PS Patch System |
| Tested on | PPSA38500 only | PPSA38500 only |
| Needs | | ShadowMount+ running: the game loads the module from `/data`. With Kraken Mount in its place the game cannot reach `/data` and frame generation does not start (its loader log, 2026-12-05) |

## OnionHEN beside kstuff-fpkg

- It starts its bundled kstuff-lite 1.11 by default, which lists fPKG support up to 11.60.
  Only one kstuff runs.
- To keep another kstuff: load it first and turn the bundled one off in Toolbox > Plugins >
  Kstuff, or with an empty `/data/OnionHEN/no_kstuff`; or put the replacement at
  `/data/OnionHEN/kstuff.elf`, which OnionHEN starts instead.
- Load it last, after a delay. While it starts, ShellUI can freeze, show a system error and
  recover about 30 s later ([#92][onion92], [#119][onion119]); the author's advice is a delay
  before it and no controller input while it shows Starting. A freeze from controller input
  during the start was fixed in [PR #147][onion147], after v0.9.0.
- Its ShadowMount+ and FTP are optional plugins: one ShadowMountPlus only.
- On 13.40 on 2026-11-28 it started cleanly as the last autoload entry, 5 s after the others,
  with its bundled kstuff off and the kstuff 1.15 test3 build loaded first.

[pps]: https://github.com/illusionyy/ps-patch-system
[lpz]: https://github.com/Lilpez/LPZ-Framegen
[mvfg]: https://github.com/Swordpdf/ps5-mvfg
[onion]: https://github.com/aydencharles/onionHEN
[vi]: https://github.com/ZiZc3/VI-Patch
[onion92]: https://github.com/aydencharles/onionHEN/issues/92
[onion119]: https://github.com/aydencharles/onionHEN/issues/119
[onion127]: https://github.com/aydencharles/onionHEN/pull/127
[onion147]: https://github.com/aydencharles/onionHEN/pull/147
