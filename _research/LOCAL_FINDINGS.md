# Battle Brothers — local game-file recon (camera pan mod)

Date: 2026-06-21
Install: `C:\Program Files (x86)\Steam\steamapps\common\Battle Brothers`

## How scripts are stored
- Game data lives in `data\data_*.dat` — these are **ZIP archives**.
- Scripts inside are **compiled Squirrel `.cnut`** (bytecode), not readable `.nut` source.
  - `data_001.dat` (1.26 GB) holds the script tree under `scripts/...` (9,234 entries).
- Mods are written as **`.nut` source** that the game compiles at load; a mod `.nut` at the
  same logical path overrides the base `.cnut` (to be confirmed by web research / framework docs).

## Smoking-gun file
- `scripts/camera/tactical_camera_director.cnut` (17,869 bytes) — the only file under `scripts/camera/`.
  This is the class that *directs* the tactical camera (the animated pan you want to stop).

### Methods recovered from the bytecode (string literals)
The compiled file's serialization uses a `TRAP` delimiter between tokens; cleaned identifiers:
- Camera-move API: **`MoveTo`** (animated move), **`JumpTo`** (instant), **`Focus`**, **`setPos`**
- State/queue: `isIdle`, `clear`, `update`, `create`, and a queue of timed move-commands
  (`insert` / `remove` / `push` / `len`) each carrying `_delay`, `_tag`, `Type`, `Time`.

**Interpretation:** the director queues camera movements with per-move delay/duration. The slow
"pan to the acting unit" is almost certainly a `MoveTo`/`Focus` enqueued when the active entity
changes. Candidate levers: make `MoveTo` behave like `JumpTo` (instant), or suppress the
turn-triggered focus entirely.

## Other relevant files
- `scripts/states/tactical_state.cnut` (185,863 bytes) — references `camera` and `Scroll`.
  Likely contains/owns the turn flow and the accessor that calls the director. (Exact accessor
  name not recoverable from bytecode — needs decompiled source or an existing mod for symbols.)
- `scripts/entity/world/combat_manager.cnut` (19,602 bytes) — combat/turn management candidate.
- `gfx/ui/icons/cameralock.png` + `cameralock_disabled.png` — there is an existing in-game
  **camera-lock** toggle. Worth checking whether it already gates the auto-pan.

## What local recon could NOT determine (deferred to web research)
1. The director's **class name** and the **accessor** used in code
   (e.g. `this.Tactical.getCameraDirector()` or similar).
2. The exact **call site** that enqueues the pan on turn start / active-entity change.
3. Whether a mod should **override the file**, **hook via modhooks/MSU**, or flip an **option**.
4. Precedent: any existing "instant/no camera scroll" mod and the exact symbol it touches.
