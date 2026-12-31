class_name ScoreEngine
extends RefCounted

## Deterministic integer scoring engine for Typecast Trial Arena.
## Formula (from docs/GDD.md):
##   word_score = (letter_ink + flat_ink) * (combo + cadence) * mult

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
const SEAL_ON_BEAT_CADENCE: int = 2
const HIGH_RUNE_MULT: int = 2


class WordPayout extends RefCounted:
	var word: String = ""
	var letter_ink: int = 0
	var flat_ink: int = 0
	var total_ink: int = 0
	var combo: int = 1
	var cadence: int = 0
	var total_combo: int = 1
	var mult: int = 1
	var final_score: int = 0
	var sealed_on_beat: bool = false
	var shattered_count: int = 0
	var on_beat_shatters: int = 0
	var has_high_rune: bool = false
	var high_rune_keys: Array[String] = []
	var tags: Array[String] = []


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
	var payout: WordPayout = WordPayout.new()
	var upper_word: String = word.to_upper()
	payout.word = upper_word
	payout.sealed_on_beat = sealed_on_beat
	payout.shattered_count = maxi(0, shattered_count)
	payout.on_beat_shatters = clampi(on_beat_shatters, 0, payout.shattered_count)

	var seen_high: Dictionary = {}
	var ink_sum: int = 0
	for i in range(upper_word.length()):
		var ch: String = upper_word.substr(i, 1)
		ink_sum += letter_ink_value(ch)
		if is_high_rune(ch):
			payout.has_high_rune = true
			if not seen_high.has(ch):
				seen_high[ch] = true
				payout.high_rune_keys.append(ch)

	payout.letter_ink = ink_sum
	payout.flat_ink = (
		payout.shattered_count * SHATTER_FLAT_INK
		+ payout.on_beat_shatters * SHATTER_ON_BEAT_BONUS_INK
	)
	payout.total_ink = payout.letter_ink + payout.flat_ink

	payout.combo = maxi(1, next_streak)
	var seal_cadence: int = SEAL_ON_BEAT_CADENCE if sealed_on_beat else 0
	payout.cadence = seal_cadence + maxi(0, on_beat_cracks)
	payout.total_combo = payout.combo + payout.cadence
	payout.mult = HIGH_RUNE_MULT if payout.has_high_rune else 1
	payout.final_score = payout.total_ink * payout.total_combo * payout.mult

	if payout.sealed_on_beat:
		payout.tags.append("ON BEAT")
	if payout.shattered_count > 0:
		payout.tags.append("SHATTER!")
	if payout.has_high_rune:
		payout.tags.append("HIGH RUNE x%d" % HIGH_RUNE_MULT)

	return payout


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
