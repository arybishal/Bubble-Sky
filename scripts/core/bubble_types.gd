class_name BubbleTypes
extends RefCounted
## Shared bubble colour definitions (task 1.2).
## Pure core data: no UI, no scene access.

enum BubbleColor {
	EMPTY = -1,
	RED = 0,
	BLUE = 1,
	GREEN = 2,
	YELLOW = 3,
	PURPLE = 4,
	ORANGE = 5,
	# Special occupancy values (task 3.2): these occupy a cell and
	# block shots like a bubble, but they are not colours and never
	# match. Colour specials (ice/chain/hidden/changer) keep their
	# real colour in the grid plus an overlay in SpecialBubbles.
	STONE = 10,
	BOMB = 11,
	PORTAL = 12,
}

const EMPTY_CODE: String = "."

const CODE_TO_COLOR: Dictionary = {
	"R": BubbleColor.RED,
	"B": BubbleColor.BLUE,
	"G": BubbleColor.GREEN,
	"Y": BubbleColor.YELLOW,
	"P": BubbleColor.PURPLE,
	"O": BubbleColor.ORANGE,
}

const COLOR_TO_CODE: Dictionary = {
	BubbleColor.RED: "R",
	BubbleColor.BLUE: "B",
	BubbleColor.GREEN: "G",
	BubbleColor.YELLOW: "Y",
	BubbleColor.PURPLE: "P",
	BubbleColor.ORANGE: "O",
}

const COLOR_NAMES: Dictionary = {
	BubbleColor.RED: "red",
	BubbleColor.BLUE: "blue",
	BubbleColor.GREEN: "green",
	BubbleColor.YELLOW: "yellow",
	BubbleColor.PURPLE: "purple",
	BubbleColor.ORANGE: "orange",
}


static func is_valid_code(code: String) -> bool:
	return code == EMPTY_CODE or CODE_TO_COLOR.has(code)


static func is_colour_code(code: String) -> bool:
	return CODE_TO_COLOR.has(code)


static func code_to_color(code: String) -> int:
	if code == EMPTY_CODE:
		return BubbleColor.EMPTY
	return int(CODE_TO_COLOR.get(code, BubbleColor.EMPTY))


static func color_to_code(color: int) -> String:
	if color == BubbleColor.EMPTY:
		return EMPTY_CODE
	return String(COLOR_TO_CODE.get(color, EMPTY_CODE))


static func color_name(color: int) -> String:
	return String(COLOR_NAMES.get(color, "empty"))


static func is_valid_color(color: int) -> bool:
	return color >= BubbleColor.RED and color <= BubbleColor.ORANGE


## Stone / bomb / portal occupancy (task 3.2), not a colour.
static func is_special_occupancy(color: int) -> bool:
	return color == BubbleColor.STONE or color == BubbleColor.BOMB \
			or color == BubbleColor.PORTAL
