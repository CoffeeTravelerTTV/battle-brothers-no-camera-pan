# No Camera Pan — a Battle Brothers mod

**Stops the tactical camera from auto-panning to each unit when its turn begins.**
The camera stays exactly where you left it, so you keep control of the view during a fight.
Your **manual** "center on unit" button and click-a-portrait-to-focus still work.

---

## Why this exists

In vanilla Battle Brothers, every time a unit becomes active the game slides the camera over to
it — a ~200ms animated pan. In a big battle with units scattered around (often off-screen), that
pan fires constantly and yanks the camera away from where you wanted it. This mod suppresses the
*automatic* pans while leaving *manual* camera control untouched.

## How it works (the 1-line idea)

The pan lives in one vanilla function:

```
scripts/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut
  → moveToEntity(_entity, _jumpToEntity = false, _force = false)
      → camera.moveTo(_entity, 200.0)   // the slow animated pan
```

Reading the source, every **manual** camera move passes `_force = true` (the Center button,
clicking a portrait), and every **automatic** pan passes `_force = false`. So this mod wraps
`moveToEntity` and simply ignores the non-forced calls:

```squirrel
q.moveToEntity = @(__original) function ( _entity, _jumpToEntity = false, _force = false ) {
    if (!_force) return;                                 // skip automatic pans (incl. turn-start)
    return __original(_entity, _jumpToEntity, _force);   // keep manual centering
}
```

It uses the **Modern Hooks** framework to wrap that one function — so it's tiny, survives game
updates, and fails *loudly* in the log if the game ever renames the function (instead of silently
breaking the turn bar).

---

## Install

You need two zips in your game's `data/` folder: the Modern Hooks framework, and this mod.

1. **Modern Hooks framework** (one-time dependency, free, no Nexus account):
   download the release zip from <https://github.com/MSUTeam/Modern-Hooks/releases> (e.g. `mod_modernhooks.zip`).

2. **This mod:** run `build.ps1` in this folder to produce `mod_no_camera_pan.zip`:
   ```powershell
   powershell -ExecutionPolicy Bypass -File build.ps1
   ```

3. Drop **both** zips (do **not** extract them) into:
   ```
   C:\Program Files (x86)\Steam\steamapps\common\Battle Brothers\data\
   ```
   (In Steam: right-click Battle Brothers → Manage → Browse Local Files → `data`.)

4. Launch the game.

> The game auto-loads every zip in `data/` on startup. No mod manager or "enable" step.
> Load order is alphabetical and mod names sort after `data_001.dat`, so they override vanilla.

## Verify it works

1. **No load errors:** after launching, open `C:\Users\<you>\Documents\Battle Brothers\log.html`
   in a browser. There should be **no red error** mentioning `mod_no_camera_pan` or `moveToEntity`.
   (Tip: delete `log.html` before launch so you only see fresh messages.)
2. **In a fight:** start a battle, then end your turn / let a unit become active.
   - ✅ **Pass:** the camera does **not** slide over to the acting unit — it stays put.
   - Press the **Center** button (top bar) → the camera **does** snap to your active unit.
     That confirms manual control still works.

## Uninstall

Delete `mod_no_camera_pan.zip` from the `data/` folder. (Optionally remove Modern Hooks too,
if no other mod uses it.)

---

## Enemy turns (handled in v2)

There are **two** systems that move the camera, and v2 of this mod neutralises **both**:

1. **Turn-sequence bar** (`turn_sequence_bar.moveToEntity`) — the re-center when any unit becomes
   active. (Hook 1.)
2. **AI agent** (`scripts/ai/tactical/agent.nut`) — the camera snapping to / following an enemy on
   its turn, via `think()` (`moveToExactly`), `adjustCameraToTarget`, and
   `adjustCameraToDestination`. (Hook 2.)

For Hook 2 the AI normally waits on an `IsCameraReady` flag that a camera-move callback flips once
the pan finishes. The mod instead queues **no** camera move and marks the camera ready immediately —
`agent.nut`'s `isReady()` also returns true whenever the camera director is idle — so enemy turns
run without stalling and the camera stays put. The player's own `AlwaysFocusCamera` ("Camera Follow
Mode") option is left untouched: the `think()` hook forces it off only for the duration of that one
call, then restores it.

> You do **not** need to change any in-game option with v2. (The vanilla "Camera Follow Mode" toggle
> in Options → Gameplay still exists and only affects System 2 — it's now redundant with this mod.)

## No-dependency alternative (if you'd rather not install Modern Hooks)

The same effect can be shipped as a **loose-file override**: a full copy of the vanilla
`turn_sequence_bar.nut` with the `moveToEntity` change baked in, placed at the same path inside a
zip. It needs no framework, but it replaces the *entire* ~1,100-line file (so it can revert
unrelated changes on a future patch and conflicts with other mods touching that file). Ask and I'll
generate that variant — it's intentionally not the default because the hook is safer.

---

## Sources / further reading

- Decompiled vanilla scripts (3 independent dumps agree): `kovasap/battle-bros-decompiled`,
  `Manpapper/BattleBrothers_Traduction_FR`, `BattleBrothersGameCN/cn-scripts`
- Reference mods: `Enduriel/Battle-Brothers-Swifter` (Nexus 542), `Suor/battle-brothers-mods` (autopilot)
- Modding docs: <https://bbmodding.enduriel.com/docs/> · Adam Milazzo mod kit · `MSUTeam/Modern-Hooks`
- Full research writeup: [`_research/RESEARCH_SYNTHESIS.md`](_research/RESEARCH_SYNTHESIS.md)
