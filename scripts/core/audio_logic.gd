class_name AudioLogic
extends RefCounted
## Pure audio/vibration decisions for task 2.3: settings flags from
## data/config.json, pop pitch ladder, pop variant rotation, aim
## stretch pitch, music ducking and vibration durations. No audio
## playback and no scene access here; the AudioManager autoload
## (scripts/autoload/audio_manager.gd) owns players and buses, so
## every rule below is unit-testable headless.

## Pop chain stagger from docs (matches MatchResolver 40 ms).
const POP_STAGGER_SEC: float = 0.04
## Cap simultaneous pop sounds; a 20-bubble pop still reads as a
## chain without turning into noise or exhausting the player pool.
const MAX_POP_SOUNDS: int = 12
const POP_VARIANT_COUNT: int = 3
## Pitch ladder: each chained pop a little higher, combo adds more,
## hard-capped so late chains never squeak.
const POP_PITCH_STEP: float = 0.045
const POP_PITCH_MAX: float = 1.55
## Music duck under win/lose stingers.
const DUCK_DB: float = -14.0
const DUCK_HOLD_SEC: float = 1.6
## Vibration durations (ms). v1.0.5 owner correction: bubble-hit
## vibration is WANTED (light takka on collision/landing,
## satisfying pop). Why it felt absent in v1.0.4: there was NO
## landing/hit haptic at all - only a 15 ms pop tap (below what
## many phones render) and big-drop/win/lose, so a shot that
## landed without popping never vibrated. Durations below are
## short but clearly felt; gated by the Settings vibration
## toggle and reduced motion. VIBRATE permission was present.
const VIBRATE_LAND_MS: int = 30
const VIBRATE_POP_MS: int = 35
const VIBRATE_BIG_POP_MS: int = 55
const VIBRATE_BIG_DROP_MS: int = 60
const VIBRATE_WIN_MS: int = 90
const VIBRATE_LOSE_MS: int = 60
const BIG_POP_COUNT: int = 6
const BIG_DROP_COUNT: int = 4


## Settings from config content; settings UI arrives in 3.4 and will
## flip these same flags. Defaults: everything on.
static func settings_from_config(config: Dictionary) -> Dictionary:
	var audio: Dictionary = config.get("audio", {})
	return {
		"music_on": bool(audio.get("music_on", true)),
		"sfx_on": bool(audio.get("sfx_on", true)),
		"vibration_on": bool(audio.get("vibration_on", true)),
		"music_volume_db": clampf(
				float(audio.get("music_volume_db", -8.0)), -40.0, 0.0),
		"sfx_volume_db": clampf(
				float(audio.get("sfx_volume_db", 0.0)), -40.0, 6.0),
	}


## How many pop sounds one resolution plays (staggered 40 ms).
static func pop_sound_count(popped: int) -> int:
	return clampi(popped, 0, MAX_POP_SOUNDS)


## Pitch for the n-th pop in a chain (0-based) at a combo level.
static func pop_pitch(chain_index: int, combo: int) -> float:
	var steps: float = float(maxi(chain_index, 0)) \
			+ 0.6 * float(clampi(combo, 0, 10))
	return minf(1.0 + POP_PITCH_STEP * steps, POP_PITCH_MAX)


## Rotating pop variant (0..2) so repeated pops never sound stamped.
static func pop_variant(rotation: int, chain_index: int) -> int:
	return posmod(rotation + chain_index, POP_VARIANT_COUNT)


## Aim-stretch pitch from aim angle magnitude (radians from
## vertical, clamped by Trajectory to +/-75 degrees): the bow
## creaks higher the further the shot is pulled sideways.
static func aim_pitch(angle: float) -> float:
	var pull: float = clampf(absf(angle) / deg_to_rad(75.0), 0.0, 1.0)
	return lerpf(0.85, 1.30, pull)


## Music volume while ducked under a stinger.
static func ducked_music_db(music_volume_db: float) -> float:
	return maxf(music_volume_db + DUCK_DB, -40.0)


## Vibration length for an event, 0 = stay silent. Reduced motion
## disables vibration too (same accessibility switch as shake).
static func vibration_ms(event: String, count: int,
		vibration_on: bool, reduced_motion: bool) -> int:
	if not vibration_on or reduced_motion:
		return 0
	match event:
		"land":
			return VIBRATE_LAND_MS
		"pop":
			if count <= 0:
				return 0
			return VIBRATE_BIG_POP_MS if count >= BIG_POP_COUNT \
					else VIBRATE_POP_MS
		"drop":
			return VIBRATE_BIG_DROP_MS if count >= BIG_DROP_COUNT else 0
		"win":
			return VIBRATE_WIN_MS
		"lose":
			return VIBRATE_LOSE_MS
	return 0
