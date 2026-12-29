class_name FxLogic
extends RefCounted
## Pure feel/animation maths for task 2.2: particle budgets, score
## popup values, screen-shake strength, easing and the reduced-motion
## flag. No UI, no scene access; game_board.gd owns the actual
## pooled particles/popups and draws them. Gameplay logic untouched.

## Docs particle cap: total live particles never exceed this.
const PARTICLE_CAP: int = 300
const POP_DROPLETS_PER_BUBBLE: int = 12
const POP_SPARKLES_PER_BUBBLE: int = 6
const CONFETTI_COUNT: int = 130
## Reduced motion: a whisper of feedback, no heavy effects.
const REDUCED_PARTICLES_PER_BUBBLE: int = 2
const REDUCED_CONFETTI_COUNT: int = 0
## Micro-shake only on a big pop or a big drop.
const SHAKE_MIN_POPPED: int = 6
const SHAKE_MIN_DROPPED: int = 4
const SHAKE_MAX_PX: float = 7.0
const SCORE_PER_POPPED: int = 10
const SCORE_PER_DROPPED: int = 20


## Reduced-motion flag from data/config.json content (settings UI
## arrives in 3.4; until then this is the core flag it will flip).
static func reduced_motion_from_config(config: Dictionary) -> bool:
	var accessibility: Dictionary = config.get("accessibility", {})
	return bool(accessibility.get("reduced_motion", false))


static func particle_cap_from_config(config: Dictionary) -> int:
	var effects: Dictionary = config.get("effects", {})
	return clampi(int(effects.get("particle_cap", PARTICLE_CAP)),
			0, PARTICLE_CAP)


## Particles one popped bubble asks for.
static func particles_per_pop(reduced_motion: bool) -> int:
	if reduced_motion:
		return REDUCED_PARTICLES_PER_BUBBLE
	return POP_DROPLETS_PER_BUBBLE + POP_SPARKLES_PER_BUBBLE


static func confetti_count(reduced_motion: bool) -> int:
	return REDUCED_CONFETTI_COUNT if reduced_motion else CONFETTI_COUNT


## How many of `requested` new particles may spawn given `active`
## already live. This is the cap enforcement: the pool can ask for
## any burst size, the total never passes PARTICLE_CAP.
static func particles_allowed(requested: int, active: int,
		cap: int = PARTICLE_CAP) -> int:
	return clampi(mini(requested, cap - active), 0, cap)


## Floating popup values for one resolution: one "+10" per popped
## bubble and one "+20" per dropped bubble, each scaled by the combo
## multiplier that applied to the shot (combo before it landed).
## Returns Array of {"kind": "pop"/"drop", "value": int}.
static func score_popups(popped: int, dropped: int,
		combo_before: int) -> Array[Dictionary]:
	var multiplier: float = 1.0 \
			+ 0.1 * float(clampi(combo_before, 0, 10))
	var popups: Array[Dictionary] = []
	for i in range(maxi(popped, 0)):
		popups.append({"kind": "pop",
				"value": int(round(SCORE_PER_POPPED * multiplier))})
	for i in range(maxi(dropped, 0)):
		popups.append({"kind": "drop",
				"value": int(round(SCORE_PER_DROPPED * multiplier))})
	return popups


## Subtle screen micro-shake (px) for a resolution; 0 for ordinary
## pops and always 0 under reduced motion.
static func shake_strength(popped: int, dropped: int,
		reduced_motion: bool) -> float:
	if reduced_motion:
		return 0.0
	if popped < SHAKE_MIN_POPPED and dropped < SHAKE_MIN_DROPPED:
		return 0.0
	var size: float = float(maxi(popped, dropped))
	return minf(3.0 + 0.5 * size, SHAKE_MAX_PX)


## Ease-out-back for star pop-in / button release: overshoots past
## 1.0 then settles. Input clamped to 0..1, output 0 at t=0, 1 at t=1.
static func ease_out_back(t: float) -> float:
	var x: float = clampf(t, 0.0, 1.0)
	var c1: float = 1.70158
	var c3: float = c1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)


## Pop squash-stretch scale at t (0..1): squash wide first, then
## stretch tall as it bursts. Reduced motion stays near 1.
static func pop_scale(t: float, reduced_motion: bool) -> Vector2:
	var x: float = clampf(t, 0.0, 1.0)
	if reduced_motion:
		var s: float = 1.0 + 0.08 * x
		return Vector2(s, s)
	if x < 0.35:
		var k: float = x / 0.35
		return Vector2(1.0 + 0.22 * k, 1.0 - 0.18 * k)
	var k: float = (x - 0.35) / 0.65
	return Vector2(1.22 - 0.42 * k, 0.82 + 0.68 * k)
