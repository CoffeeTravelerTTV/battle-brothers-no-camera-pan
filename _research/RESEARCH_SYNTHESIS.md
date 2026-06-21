# Battle Brothers "no camera pan" mod — research synthesis

Date: 2026-06-21 · Confidence: HIGH (triple-verified vs. 2–3 decompiled-script repos + the Swifter reference mod)

## The big finding: there are TWO separate camera behaviors

Players lump these together as "the camera keeps moving," but they live in different files
and need different fixes.

### 1. Turn-START recenter (the slow pan to whoever's turn it is)
- **File:** `scripts/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut`
- **Trigger:** `onEntityEntersFirstSlot(_entityId)` runs when a unit becomes active →
  calls `this.moveToEntity(entity.entity, this.m.JumpToFirstEntity)`.
- **The slow part:** inside `moveToEntity(_entity, _jumpToEntity=false, _force=false)`:
  - `local camera = this.Tactical.getCamera();`
  - smooth-pan branch (`!_jumpToEntity`): **`camera.moveTo(_entity, 200.0)`** ← the ~200ms animated scroll you dislike
  - instant branch (`_jumpToEntity == true`): **`camera.jumpTo(_entity)`** ← already exists, zero animation
- **Not** gated by any in-game option, so vanilla settings can't fix it. Code change required.
- **Fix levers:**
  - (a) force the instant path → `__original(_entity, true, _force)`  → snap, no animation
  - (b) no-op `moveToEntity` (optionally only when `!_entity.isPlayerControlled()`) → camera never recenters

### 2. Enemy-MOVEMENT follow (camera chasing an enemy as it walks/attacks)
- **File:** `scripts/ai/tactical/agent.nut`
- `think()` → `this.Tactical.getCamera().moveToExactly(this.m.Actor)`, plus
  `adjustCameraToTarget(_targetTile, _additionalDelay=0)` and `adjustCameraToDestination(_dest)`.
- **Gated by the real in-game option** `Settings.getGameplaySettings().AlwaysFocusCamera`
  ("camera follow mode" in Options). Turning it OFF stops enemy-chasing with **no mod needed**.
- The Swifter mod scales `adjustCameraToTarget`'s delay by a combat-speed multiplier (it speeds, not disables).

## How BB mods work (packaging)
- A mod = a `.zip` dropped (NOT extracted) into the game's `data/` folder, named to sort
  **after** `data_001.dat` (e.g. `mod_*` or `z_*`). Game auto-loads `data/` zips on launch.
- Two ways to change logic:
  - **Modern Hooks** (framework, Nexus #685): wrap a function at init —
    `q.moveToEntity = @(__original) function(...) { ... }`. Robust, update-resilient, the idiomatic way.
    Requires the user to have the Modern Hooks framework installed (a one-time zip drop). MSU NOT needed.
  - **Loose-file override** (no framework): drop a full replacement `.nut` at the same path.
    Zero dependencies, but must reproduce the whole vanilla file and is brittle across game patches /
    conflicts with other mods touching that file.

## Verify
- Install path (confirmed on this machine): `C:\Program Files (x86)\Steam\steamapps\common\Battle Brothers\data`
- Errors → `C:\Users\whild\Documents\Battle Brothers\log.html` (open in a browser; red = error). Delete before launch for a clean run.
- Manual test: start a fight → end turn → watch an enemy/ally turn. Pass = camera no longer slow-pans to each acting unit.

## Reference sources (decompiled vanilla + real mods)
- kovasap/battle-bros-decompiled · Manpapper/BattleBrothers_Traduction_FR · BattleBrothersGameCN/cn-scripts (3 independent decompiles agree)
- Enduriel/Battle-Brothers-Swifter (Nexus #542) — hooks `agent.adjustCameraToTarget`
- Suor/battle-brothers-mods (autopilot) — proves `turn_sequence_bar` methods are Modern-Hooks-hookable
- Modding docs: bbmodding.enduriel.com · adammil.net mod kit · MSUTeam/MSU wiki
