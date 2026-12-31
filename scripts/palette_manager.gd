class_name PaletteManager
extends RefCounted

## Single source of truth for Typecast per-round visual palette evolution.
## Round 1 stays strictly cold-stark monochrome woodcut.
## Round 2 unlocks Crimson Wax (#B8292F).
## Round 3 unlocks Relic Gold (#D4A13B).
## Round 4 (Boss) layers full gilded arcane accents, denser ash, and stronger vignette.

const ABYSS: Color = Color(0.0392157, 0.0509804, 0.0470588, 1.0)    # #0A0D0C
const SLATE: Color = Color(0.0980392, 0.121569, 0.113725, 1.0)     # #191F1D
const BEVEL: Color = Color(0.427451, 0.482353, 0.462745, 1.0)      # #6D7B76
const BONE: Color = Color(0.862745, 0.901961, 0.878431, 1.0)       # #DCE6E0
const CRIMSON: Color = Color(0.721569, 0.160784, 0.184314, 1.0)    # #B8292F
const GOLD: Color = Color(0.831373, 0.631373, 0.231373, 1.0)       # #D4A13B


static func has_crimson(round_index: int) -> bool:
	return round_index >= 2


static func has_gold(round_index: int) -> bool:
	return round_index >= 3


static func is_boss(round_index: int) -> bool:
	return round_index >= 4


static func danger_color(round_index: int) -> Color:
	return CRIMSON if round_index >= 2 else BONE


static func thorn_color(round_index: int) -> Color:
	return CRIMSON if round_index >= 2 else BONE


static func relic_color(round_index: int) -> Color:
	return GOLD if round_index >= 3 else BONE


static func brand_color(round_index: int) -> Color:
	return GOLD if round_index >= 3 else BONE


static func mult_tag_color(round_index: int) -> Color:
	if round_index >= 3:
		return GOLD
	if round_index >= 2:
		return CRIMSON
	return BONE


static func frame_border_color(round_index: int) -> Color:
	return GOLD if round_index >= 4 else BONE


static func frame_inner_color(round_index: int) -> Color:
	return CRIMSON if round_index >= 4 else BEVEL


static func enemy_hp_color(round_index: int, is_overkill: bool) -> Color:
	if is_overkill:
		return GOLD if round_index >= 3 else BONE
	return CRIMSON if round_index >= 2 else BONE


static func fuse_color(round_index: int, urgent: bool) -> Color:
	if urgent:
		return CRIMSON if round_index >= 2 else BONE
	return BEVEL


static func player_hp_color(round_index: int, low_hp: bool) -> Color:
	if low_hp and round_index >= 2:
		return CRIMSON
	return BONE


static func dust_amount(round_index: int) -> int:
	if round_index >= 4:
		return 44
	if round_index == 3:
		return 30
	if round_index == 2:
		return 24
	return 20


static func dust_color(round_index: int) -> Color:
	if round_index >= 4:
		return Color(GOLD.r, GOLD.g, GOLD.b, 0.38)
	if round_index == 3:
		return Color(GOLD.r, GOLD.g, GOLD.b, 0.28)
	if round_index == 2:
		return Color(BONE.r, BONE.g, BONE.b, 0.25)
	return Color(BONE.r, BONE.g, BONE.b, 0.22)


static func vignette_color(round_index: int) -> Color:
	if round_index >= 4:
		return Color(CRIMSON.r, CRIMSON.g, CRIMSON.b, 0.085)
	if round_index == 3:
		return Color(GOLD.r, GOLD.g, GOLD.b, 0.045)
	if round_index == 2:
		return Color(CRIMSON.r, CRIMSON.g, CRIMSON.b, 0.045)
	return Color(BEVEL.r, BEVEL.g, BEVEL.b, 0.03)


static func vignette_peak_alpha(round_index: int) -> float:
	if round_index >= 4:
		return 0.18
	if round_index == 3:
		return 0.13
	if round_index == 2:
		return 0.12
	return 0.10
