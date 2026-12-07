class_name RenderGroups
extends RefCounted
## XNALara / XPS "render groups". The number at the start of a mesh name ("22_suit_0.7_20_5" -> 22)
## decides what each entry of the mesh's texture list is, in a fixed order, and a few material traits.
## Without it the second texture can't be told apart: it's a normal map in some groups, but a lightmap,
## specular or mask in others.
##
## Table taken from the XPS render group list (as used by the XNALaraMesh Blender add-on).
## Groups not in the table (custom / newer ones) are `is_known() == false`; callers should fall back to
## "first texture = diffuse, nothing else".

enum Slot { DIFFUSE, LIGHTMAP, NORMAL, MASK, BUMP1, BUMP2, SPECULAR, ENVIRONMENT, EMISSION }
enum Shading { PIXEL, VERTEX, UNLIT }

## One letter per slot, in Slot order. "Bump" in XPS means a tangent-space normal map.
const LETTERS := "DLNM12SEG"

## Meshes whose name has no group number (the old format) are treated as this group: diffuse only, opaque.
const DEFAULT_GROUP := 5

## group -> the textures of a mesh in that group, in order (letters from LETTERS).
const SLOTS := {
	1: "DLNM12",
	2: "DLN",
	3: "DL",
	4: "DN",
	5: "D",
	6: "DN",
	7: "D",
	8: "DLN",
	9: "DL",
	10: "D",
	11: "DN",
	12: "DN",
	13: "D",
	14: "DN",
	15: "DN",
	16: "D",
	17: "DL",
	18: "D",
	19: "DL",
	20: "DLNM12",
	21: "D",
	22: "DLNM12S",
	23: "DLNM12S",
	24: "DLNS",
	25: "DLNS",
	26: "DNEM",
	27: "DNEM",
	28: "DNM12E",
	29: "DNM12E",
	30: "DNG",
	31: "DNG",
	32: "D",
	33: "D",
	34: "DNMS",
	35: "DNMS",
	36: "DNG",
	37: "DNG",
	38: "DNSG",
	39: "DNSG",
	40: "DNS",
	41: "DNS",
	42: "DNS",
	43: "DNS",
}

## Groups whose diffuse alpha is used for transparency.
const ALPHA := [6, 7, 8, 9, 12, 15, 18, 19, 20, 21, 23, 25, 27, 29, 31, 33, 37, 39, 41, 43]

## Groups that ignore lighting (flat, texture only).
const UNLIT := [10, 13, 14, 15, 21]

## Groups that are lit per vertex (static, unskinned meshes in XPS).
const VERTEX_LIT := [11, 12]


## "22_suit_0.7_20_5" -> 22. A name that doesn't start with a number (old format) -> DEFAULT_GROUP.
static func group_of(mesh_name: String) -> int:
	var first := mesh_name.get_slice("_", 0)
	return first.to_int() if first.is_valid_int() else DEFAULT_GROUP

static func is_known(group: int) -> bool:
	return SLOTS.has(group)

## Position of `slot` in the mesh's texture list for this group, or -1 if the group doesn't have that slot.
static func slot_index(group: int, slot: Slot) -> int:
	if not SLOTS.has(group):
		return -1
	return (SLOTS[group] as String).find(LETTERS[slot])

static func uses_alpha(group: int) -> bool:
	return ALPHA.has(group)

static func shading(group: int) -> Shading:
	if UNLIT.has(group):
		return Shading.UNLIT
	if VERTEX_LIT.has(group):
		return Shading.VERTEX
	return Shading.PIXEL
