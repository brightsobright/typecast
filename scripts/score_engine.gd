class_name ScoreEngine
extends RefCounted

## Deterministic fixed-point integer scoring engine for Typecast.
## Formula (from docs/GDD.md):
##   word_score = (letter_ink + flat_ink) * (combo + cadence) * mult
## mult_x100 uses fixed-point hundredths (100 = 1.00x, cap 100000 = 1000.00x).

const VOWELS: String = "AEIOU"
const COMMON_CONSONANTS: String = "DLNRST"
const MEDIUM_CONSONANTS: String = "BCFGHMPVWY"
const HIGH_RUNES: String = "JKQXZ"

const INK_VOWEL: int = 10
const INK_COMMON: int = 15
const INK_MEDIUM: int = 20
const INK_HIGH_RUNE: int = 35

const SHATTER_FLAT_INK: int = 40
const SHATTER_ON_BEAT_BONUS_INK: int = 25
const SIEGE_MALLET_CRACK_INK: int = 50
const TWIN_RUNE_INK: int = 35
const GILD_INK_MULT: int = 3
const SEAL_ON_BEAT_CADENCE: int = 2
const HIGH_RUNE_MULT: int = 2

const MULT_BASE_X100: int = 100
const MAX_MULT_X100: int = 100000
const MAX_SCORE: int = 999999999999


class WordEvalInput extends RefCounted:
	var word: String = ""
	var next_streak: int = 1
	var sealed_on_beat: bool = false
	var shattered_count: int = 0
	var crack_count: int = 0
	var on_beat_cracks: int = 0
	var on_beat_shatters: int = 0
	var domino_bonus_ink: int = 0
	var blot_bonus_ink: int = 0
	var thorn_cleared: bool = false
	var babel_active: bool = false
	var gild_active: bool = false
	var owned_upgrades: Array[String] = []
	var key_brands: Dictionary = {}
	var tether_pairs: Dictionary = {}
	var oath_mults_x100: Dictionary = {}


class WordPayout extends RefCounted:
	var word: String = ""
	var letter_ink: int = 0
	var flat_ink: int = 0
	var total_ink: int = 0
	var combo: int = 1
	var cadence: int = 0
	var total_combo: int = 1
	var mult: int = 1
	var mult_x100: int = MULT_BASE_X100
	var final_score: int = 0
	var sealed_on_beat: bool = false
	var shattered_count: int = 0
	var on_beat_shatters: int = 0
	var has_high_rune: bool = false
	var high_rune_keys: Array[String] = []
	var domino_ink: int = 0
	var twin_ink: int = 0
	var blot_ink: int = 0
	var leap_keys: Array[String] = []
	var tags: Array[String] = []

	func to_breakdown_dict() -> Dictionary:
		var tags_copy: Array[String] = []
		for t in tags:
			tags_copy.append(t)
		return {
			"letter_ink": letter_ink,
			"flat_ink": flat_ink,
			"combo": combo,
			"cadence": cadence,
			"mult_x100": mult_x100,
			"total_score": final_score,
			"tags": tags_copy,
		}


static func letter_ink_value(letter: String) -> int:
	if letter.length() != 1:
		return 0
	var upper: String = letter.to_upper()
	if VOWELS.contains(upper):
		return INK_VOWEL
	if COMMON_CONSONANTS.contains(upper):
		return INK_COMMON
	if MEDIUM_CONSONANTS.contains(upper):
		return INK_MEDIUM
	if HIGH_RUNES.contains(upper):
		return INK_HIGH_RUNE
	return 0


static func is_high_rune(letter: String) -> bool:
	if letter.length() != 1:
		return false
	return HIGH_RUNES.contains(letter.to_upper())


static func evaluate_word(
	word: String,
	next_streak: int,
	sealed_on_beat: bool,
	shattered_count: int,
	on_beat_cracks: int,
	on_beat_shatters: int
) -> WordPayout:
	var inp: WordEvalInput = WordEvalInput.new()
	inp.word = word
	inp.next_streak = next_streak
	inp.sealed_on_beat = sealed_on_beat
	inp.shattered_count = shattered_count
	inp.crack_count = 0
	inp.on_beat_cracks = on_beat_cracks
	inp.on_beat_shatters = on_beat_shatters
	return evaluate_word_with_upgrades(inp)


static func evaluate_word_with_upgrades(inp: WordEvalInput) -> WordPayout:
	return apply_upgrades_to_word(inp)


static func apply_upgrades_to_word(inp: WordEvalInput) -> WordPayout:
	var payout: WordPayout = WordPayout.new()
	var upper_word: String = inp.word.to_upper()
	payout.word = upper_word
	payout.sealed_on_beat = inp.sealed_on_beat
	payout.shattered_count = maxi(0, inp.shattered_count)
	payout.on_beat_shatters = clampi(inp.on_beat_shatters, 0, payout.shattered_count)

	var seen_high: Dictionary = {}
	var seen_letters: Dictionary = {}
	var seen_leap: Dictionary = {}
	var ink_sum: int = 0
	var twin_hits: int = 0

	for i in range(upper_word.length()):
		var ch: String = upper_word.substr(i, 1)
		ink_sum += letter_ink_value(ch)
		seen_letters[ch] = true
		if is_high_rune(ch):
			payout.has_high_rune = true
			if not seen_high.has(ch):
				seen_high[ch] = true
				payout.high_rune_keys.append(ch)
				_add_unique_key(payout.leap_keys, seen_leap, ch)

		if inp.owned_upgrades.has("tethered_twin") and inp.tether_pairs.has(ch):
			twin_hits += 1
			_add_unique_key(payout.leap_keys, seen_leap, ch)
			var linked_rune: String = str(inp.tether_pairs[ch]).to_upper()
			if linked_rune.length() == 1:
				_add_unique_key(payout.leap_keys, seen_leap, linked_rune)

	var safe_blot: int = maxi(0, inp.blot_bonus_ink)
	payout.blot_ink = safe_blot
	payout.letter_ink = ink_sum + safe_blot

	var safe_domino: int = maxi(0, inp.domino_bonus_ink)
	payout.domino_ink = safe_domino
	payout.twin_ink = twin_hits * TWIN_RUNE_INK

	var mallet_crack_ink: int = 0
	var has_mallet: bool = inp.owned_upgrades.has("siege_mallet")
	if has_mallet:
		mallet_crack_ink = maxi(0, inp.crack_count) * SIEGE_MALLET_CRACK_INK

	payout.flat_ink = (
		payout.shattered_count * SHATTER_FLAT_INK
		+ payout.on_beat_shatters * SHATTER_ON_BEAT_BONUS_INK
		+ mallet_crack_ink
		+ payout.domino_ink
		+ payout.twin_ink
	)

	var raw_ink: int = payout.letter_ink + payout.flat_ink
	if inp.gild_active:
		payout.total_ink = clampi(raw_ink * GILD_INK_MULT, 0, MAX_SCORE)
	else:
		payout.total_ink = clampi(raw_ink, 0, MAX_SCORE)

	payout.combo = maxi(1, inp.next_streak)
	var seal_cadence: int = SEAL_ON_BEAT_CADENCE if inp.sealed_on_beat else 0
	payout.cadence = seal_cadence + maxi(0, inp.on_beat_cracks)
	payout.total_combo = payout.combo + payout.cadence

	var mult_x100: int = MULT_BASE_X100
	if payout.has_high_rune:
		mult_x100 = _mul_mult_x100(mult_x100, 200)

	if has_mallet and payout.shattered_count > 0:
		mult_x100 = _mul_mult_x100(mult_x100, 150)

	var has_spill_frost: bool = inp.owned_upgrades.has("hoarfrost_spill")
	var spill_bonus_x100: int = 0
	if has_spill_frost and payout.shattered_count > 0:
		spill_bonus_x100 = payout.shattered_count * 50
		mult_x100 = mini(MAX_MULT_X100, mult_x100 + spill_bonus_x100)

	var oath_bonus_total: int = 0
	if inp.owned_upgrades.has("oath_key"):
		for key_item in seen_letters.keys():
			var lk: String = str(key_item)
			if inp.oath_mults_x100.has(lk):
				var bonus_val: int = maxi(0, int(inp.oath_mults_x100[lk]))
				if bonus_val > 0:
					oath_bonus_total += bonus_val
					_add_unique_key(payout.leap_keys, seen_leap, lk)
		if oath_bonus_total > 0:
			mult_x100 = mini(MAX_MULT_X100, mult_x100 + oath_bonus_total)

	var babel_bonus_active: bool = inp.owned_upgrades.has("babels_favor") and inp.babel_active
	if babel_bonus_active:
		mult_x100 = _mul_mult_x100(mult_x100, 300)

	payout.mult_x100 = clampi(mult_x100, MULT_BASE_X100, MAX_MULT_X100)
	payout.mult = maxi(1, int(round(float(payout.mult_x100) / 100.0)))

	# Compute clamped integer product to avoid 64-bit overflow under huge cascades.
	var base_prod: int = _safe_mul_capped(payout.total_ink, payout.total_combo, MAX_SCORE)
	var scaled_prod: int = _safe_mul_div100(base_prod, payout.mult_x100, MAX_SCORE)
	payout.final_score = clampi(scaled_prod, 0, MAX_SCORE)

	if payout.sealed_on_beat:
		payout.tags.append("ON BEAT")
	if payout.shattered_count > 0:
		payout.tags.append("SHATTER!")
	if payout.has_high_rune:
		payout.tags.append("HIGH RUNE x%d" % HIGH_RUNE_MULT)
	if payout.twin_ink > 0:
		payout.tags.append("TWIN")
	if payout.domino_ink > 0:
		payout.tags.append("DOMINO")
	if payout.blot_ink > 0:
		payout.tags.append("BLOT x2")
	if inp.thorn_cleared:
		payout.tags.append("THORN CLEAR")
	if has_mallet and payout.shattered_count > 0:
		payout.tags.append("MALLET x1.5")
	if spill_bonus_x100 > 0:
		payout.tags.append("SPILL +%s" % format_mult_x100(spill_bonus_x100).substr(1))
	if oath_bonus_total > 0:
		payout.tags.append("OATH +%s" % format_mult_x100(oath_bonus_total).substr(1))
	if babel_bonus_active:
		payout.tags.append("BABEL x3")
	if inp.gild_active:
		payout.tags.append("GILD x3")

	return payout


static func format_mult_x100(mult_x100: int) -> String:
	var clamped: int = maxi(0, mult_x100)
	var whole: int = int(clamped / 100)
	var frac: int = clamped % 100
	if frac == 0:
		return "x%d" % whole
	if (frac % 10) == 0:
		return "x%d.%d" % [whole, int(frac / 10)]
	return "x%d.%02d" % [whole, frac]


static func format_compact(val: int) -> String:
	var sign_prefix: String = "-" if val < 0 else ""
	var abs_v: int = absi(val)
	if abs_v < 1000:
		return "%s%d" % [sign_prefix, abs_v]
	if abs_v < 100000:
		return "%s%.2fK" % [sign_prefix, float(abs_v) / 1000.0]
	if abs_v < 1000000:
		return "%s%.1fK" % [sign_prefix, float(abs_v) / 1000.0]
	if abs_v < 100000000:
		return "%s%.2fM" % [sign_prefix, float(abs_v) / 1000000.0]
	if abs_v < 1000000000:
		return "%s%.1fM" % [sign_prefix, float(abs_v) / 1000000.0]
	return "%s%.2fB" % [sign_prefix, float(abs_v) / 1000000000.0]


static func format_commas(val: int) -> String:
	var sign_prefix: String = "-" if val < 0 else ""
	var digits: String = str(absi(val))
	var length: int = digits.length()
	if length <= 3:
		return sign_prefix + digits

	var out: String = ""
	for i in range(length):
		if i > 0 and ((length - i) % 3) == 0:
			out += ","
		out += digits.substr(i, 1)
	return sign_prefix + out


static func _mul_mult_x100(cur_x100: int, factor_x100: int) -> int:
	var next_val: int = int((cur_x100 * factor_x100) / 100)
	return clampi(next_val, MULT_BASE_X100, MAX_MULT_X100)


static func _safe_mul_capped(a: int, b: int, cap: int) -> int:
	if a <= 0 or b <= 0:
		return 0
	if a > int(cap / b):
		return cap
	return a * b


static func _safe_mul_div100(base_val: int, mult_x100: int, cap: int) -> int:
	if base_val <= 0 or mult_x100 <= 0:
		return 0
	var whole_part: int = int(mult_x100 / 100)
	var frac_part: int = mult_x100 % 100
	var main_term: int = _safe_mul_capped(base_val, whole_part, cap)
	var frac_term: int = int((base_val / 100) * frac_part + ((base_val % 100) * frac_part) / 100)
	if main_term >= cap - frac_term:
		return cap
	return main_term + frac_term


static func _add_unique_key(target: Array[String], seen: Dictionary, key_ch: String) -> void:
	if not seen.has(key_ch):
		seen[key_ch] = true
		target.append(key_ch)
