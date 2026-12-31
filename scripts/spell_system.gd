class_name SpellSystem
extends RefCounted

## Manages the 3 locked v1.0 spells (THAW, MEND, GILD), charge progression,
## anti-collision opening letters, and Word-Boundary Smart Branching.

const SPELLS: Array[String] = ["THAW", "MEND", "GILD"]
const CHARGE_THRESHOLD: int = 4
const MAX_CHARGES_PER_SPELL: int = 2
const MEND_HEAL_AMOUNT: int = 15
const GILD_WORD_COUNT: int = 3

var active_spell: String = ""
var typed_prefix: String = ""


func reset_branch() -> void:
	active_spell = ""
	typed_prefix = ""


func is_branching() -> bool:
	return active_spell != ""


func can_cast_branch() -> bool:
	return active_spell != "" and typed_prefix == active_spell


func try_start_branch(letter: String, state: RunState) -> bool:
	if state == null or letter.length() != 1:
		return false
	var upper: String = letter.to_upper()
	for sp in SPELLS:
		if sp.begins_with(upper) and state.get_spell_charges(sp) > 0:
			active_spell = sp
			typed_prefix = upper
			return true
	return false


func advance_branch(letter: String) -> String:
	if active_spell == "" or letter.length() != 1:
		reset_branch()
		return "CANCEL"
	var upper: String = letter.to_upper()
	var candidate: String = typed_prefix + upper
	if active_spell == candidate:
		typed_prefix = candidate
		return "COMPLETE"
	if active_spell.begins_with(candidate):
		typed_prefix = candidate
		return "MATCH"
	reset_branch()
	return "CANCEL"


func backspace_branch() -> bool:
	if active_spell == "":
		return false
	if typed_prefix.length() <= 1:
		reset_branch()
		return false
	typed_prefix = typed_prefix.substr(0, typed_prefix.length() - 1)
	return true


static func get_charged_opening_letters(state: RunState) -> Array[String]:
	var out: Array[String] = []
	if state == null:
		return out
	for sp in SPELLS:
		if state.get_spell_charges(sp) > 0:
			var first_ch: String = sp.substr(0, 1)
			if not out.has(first_ch):
				out.append(first_ch)
	return out


static func add_clean_word_charge(state: RunState) -> String:
	if state == null:
		return ""
	var gain: int = 2 if (state.has_upgrade("babels_favor") and state.babel_active) else 1
	state.spell_charge_progress += gain
	if state.spell_charge_progress < CHARGE_THRESHOLD:
		return ""

	state.spell_charge_progress -= CHARGE_THRESHOLD
	var chosen: String = _choose_spell_to_charge(state)
	if chosen == "":
		return ""
	state.set_spell_charges(chosen, mini(MAX_CHARGES_PER_SPELL, state.get_spell_charges(chosen) + 1))
	return chosen


static func _choose_spell_to_charge(state: RunState) -> String:
	var thaw_c: int = state.get_spell_charges("THAW")
	var mend_c: int = state.get_spell_charges("MEND")
	var gild_c: int = state.get_spell_charges("GILD")

	if thaw_c >= MAX_CHARGES_PER_SPELL and mend_c >= MAX_CHARGES_PER_SPELL and gild_c >= MAX_CHARGES_PER_SPELL:
		return ""

	if state.babel_active and mend_c == 0:
		return "MEND"

	if state.current_round == 1:
		if thaw_c <= gild_c and thaw_c < MAX_CHARGES_PER_SPELL:
			return "THAW"
		if gild_c < MAX_CHARGES_PER_SPELL:
			return "GILD"
		if thaw_c < MAX_CHARGES_PER_SPELL:
			return "THAW"
		if state.player_hp < 85 and mend_c < MAX_CHARGES_PER_SPELL:
			return "MEND"
		return "MEND" if mend_c < MAX_CHARGES_PER_SPELL else ""

	# Rounds 2-4: pick lowest-charge spell in order THAW, GILD, MEND.
	var best_sp: String = ""
	var best_val: int = 99
	var order: Array[String] = ["THAW", "GILD", "MEND"]
	for sp in order:
		var c: int = state.get_spell_charges(sp)
		if c < MAX_CHARGES_PER_SPELL and c < best_val:
			best_val = c
			best_sp = sp
	return best_sp
