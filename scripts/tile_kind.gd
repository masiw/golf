class_name TileKind
extends RefCounted
## The tile types a hole is built from, with their map characters, colours and names.

enum Type {
	OUT_OF_BOUNDS,
	TEE,
	FAIRWAY,
	ROUGH,
	DEEP_ROUGH,
	FRINGE,
	GREEN,
	HOLE,
	BUNKER,
	WATER,
	TREES,
}

## Characters used in HoleData.rows.
const CHAR_TO_TYPE := {
	"X": Type.OUT_OF_BOUNDS,
	"E": Type.TEE,
	"F": Type.FAIRWAY,
	"R": Type.ROUGH,
	"D": Type.DEEP_ROUGH,
	"C": Type.FRINGE,
	"G": Type.GREEN,
	"H": Type.HOLE,
	"B": Type.BUNKER,
	"W": Type.WATER,
	"T": Type.TREES,
}

const COLORS := {
	Type.OUT_OF_BOUNDS: Color("b9b3a1"),
	Type.TEE: Color("9bd27c"),
	Type.FAIRWAY: Color("7cc45a"),
	Type.ROUGH: Color("5a9a38"),
	Type.DEEP_ROUGH: Color("3f7429"),
	Type.FRINGE: Color("93d46c"),
	Type.GREEN: Color("b4e58a"),
	Type.HOLE: Color("b4e58a"),
	Type.BUNKER: Color("e9d9a2"),
	Type.WATER: Color("3d8fd6"),
	Type.TREES: Color("5a9a38"),
}

const NAMES := {
	Type.OUT_OF_BOUNDS: "Out of bounds",
	Type.TEE: "Tee box",
	Type.FAIRWAY: "Fairway",
	Type.ROUGH: "Rough",
	Type.DEEP_ROUGH: "Deep rough",
	Type.FRINGE: "Fringe",
	Type.GREEN: "Green",
	Type.HOLE: "Hole",
	Type.BUNKER: "Bunker",
	Type.WATER: "Water",
	Type.TREES: "Trees",
}


static func from_char(c: String) -> Type:
	return CHAR_TO_TYPE.get(c, Type.OUT_OF_BOUNDS)


## Whether a ball may come to rest here (used to find a drop spot after water).
static func is_playable(type: Type) -> bool:
	return type not in [Type.OUT_OF_BOUNDS, Type.WATER, Type.TREES, Type.HOLE]
