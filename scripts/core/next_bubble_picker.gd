class_name NextBubblePicker
extends RefCounted
## Picks the next bubble colour (task 1.3). Pure core logic: no UI.
## Colour is drawn only from colours still present on the board, using
## a RandomNumberGenerator seeded from the level seed so a level plays
## out the same way every time (docs: all randomness uses level seed).

const BubbleTypesScript := preload("res://scripts/core/bubble_types.gd")

var _rng := RandomNumberGenerator.new()


func _init(level_seed: int) -> void:
	_rng.seed = level_seed


## Next colour from colours present on the board,
## or BubbleColor.EMPTY if the board is empty.
func pick(grid: RefCounted) -> int:
	var colours: Array[int] = grid.colours_present()
	if colours.is_empty():
		return BubbleTypesScript.BubbleColor.EMPTY
	return colours[_rng.randi_range(0, colours.size() - 1)]
