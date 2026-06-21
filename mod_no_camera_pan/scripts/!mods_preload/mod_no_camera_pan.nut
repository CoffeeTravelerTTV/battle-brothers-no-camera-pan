/*
 * mod_no_camera_pan — "Camera stays put"  (v2: zero automatic camera movement)
 * ----------------------------------------------------------------------------
 * Goal: the tactical camera never moves on its own. It stays exactly where you
 * leave it — on your turns AND on enemy turns — leaving you fully in control.
 * Your MANUAL controls still work (the "Center" button, clicking a portrait).
 *
 * Battle Brothers moves the camera automatically from TWO separate systems:
 *
 *   System 1 — the turn-sequence bar (UI): when any unit becomes active it
 *   re-centers the camera on it. See turn_sequence_bar.moveToEntity().
 *
 *   System 2 — the AI agent: as an enemy takes its turn the AI pans the camera
 *   to it (a snap at turn start, plus follows for its moves/attacks). See
 *   agent.think() / adjustCameraToTarget() / adjustCameraToDestination().
 *
 * We hook both. REQUIRES the Modern Hooks framework (provides the global ::Hooks).
 */

local mod = ::Hooks.register("mod_no_camera_pan", "2.0.0", "No Camera Pan");

// ============================================================================
// HOOK 1 — turn-sequence bar: stop the auto-pan when a unit becomes active.
// ----------------------------------------------------------------------------
// moveToEntity() runs camera.moveTo(_entity, 200.0) (a slow pan). Every MANUAL
// camera move passes _force = true (the Center button -> focusActiveEntity(true);
// clicking a portrait -> onEntityClicked). Every AUTOMATIC pan passes _force =
// false. So we skip the non-forced calls and keep manual centering intact.
// ============================================================================
mod.hook(
	"scripts/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar",
	function ( q )
	{
		q.moveToEntity = @(__original) function ( _entity, _jumpToEntity = false, _force = false )
		{
			if (!_force)
			{
				return; // automatic pan (incl. turn-start) — leave the camera where the player put it
			}

			return __original(_entity, _jumpToEntity, _force); // manual Center button / click-to-focus
		}
	}
);

// ============================================================================
// HOOK 2 — AI agent: stop the camera following enemies on their turns.
// ----------------------------------------------------------------------------
// The AI gates its turn on m.IsCameraReady — normally set true by an onCameraReady
// callback once a queued camera move finishes. agent.nut isReady() ALSO returns
// true whenever the CameraDirector is idle and the camera isn't moving. So if we
// queue NO camera move and mark the camera ready immediately, the enemy turn
// proceeds at once and the camera never moves. No stalls.
// ============================================================================
mod.hook(
	"scripts/ai/tactical/agent",
	function ( q )
	{
		// think() snaps to the actor via getCamera().moveToExactly(actor), but only
		// when the AlwaysFocusCamera setting is on. We can't surgically remove that one
		// line from the original, so we temporarily force the flag off for the duration
		// of the original call, then restore the player's real setting (untouched).
		q.think = @(__original) function ( _evaluateOnly = false )
		{
			local gameplay = this.Settings.getGameplaySettings();
			local previous = gameplay.AlwaysFocusCamera;
			gameplay.AlwaysFocusCamera = false;
			local result = __original(_evaluateOnly);
			gameplay.AlwaysFocusCamera = previous;
			return result;
		}

		// Before an attack: don't pan to the target — just report the camera ready.
		q.adjustCameraToTarget = @(__original) function ( _targetTile, _additionalDelay = 0 )
		{
			this.m.IsCameraReady = true;
		}

		// Following an enemy's movement: don't pan to the destination — report ready.
		q.adjustCameraToDestination = @(__original) function ( _dest )
		{
			this.m.IsCameraReady = true;
		}
	}
);
