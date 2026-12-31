class_name UpgradeCatalog
extends RefCounted

## Exact 8 locked v1.0 rule-bending upgrades (Key Brands & Decrees).
## All descriptions stay strictly inside medieval fantasy letterpress theming.

const ALL_IDS: Array[String] = [
	"siege_mallet",
	"hoarfrost_spill",
	"domino_stamp",
	"blotting_stone",
	"tethered_twin",
	"oath_key",
	"babels_favor",
	"spill_the_ink",
]

const DOMINO_CONSONANTS: Array[String] = ["D", "L", "N", "R", "S", "T", "F", "G", "H", "M"]
const TETHER_VOWELS: Array[String] = ["A", "E", "I", "O", "U"]
const RARE_RUNES: Array[String] = ["Q", "X", "Z", "J", "K"]
const OATH_CANDIDATES: Array[String] = ["A", "E", "I", "O", "U", "D", "L", "N", "R", "S", "T"]


static func get_all_ids() -> Array[String]:
	var out: Array[String] = []
	for uid in ALL_IDS:
		out.append(uid)
	return out


static func get_short_name(upgrade_id: String) -> String:
	match upgrade_id:
		"siege_mallet":
			return "SIEGE MALLET"
		"hoarfrost_spill":
			return "HOARFROST SPILL"
		"domino_stamp":
			return "DOMINO STAMP"
		"blotting_stone":
			return "BLOTTING STONE"
		"tethered_twin":
			return "TETHERED TWIN"
		"oath_key":
			return "OATH KEY"
		"babels_favor":
			return "BABEL'S FAVOR"
		"spill_the_ink":
			return "SPILL THE INK"
	return upgrade_id.to_upper()


static func pick_offers(
	rng: RandomNumberGenerator,
	owned: Array[String],
	existing_brands: Dictionary = {},
	count: int = 3
) -> Array[Dictionary]:
	var pool: Array[String] = []
	for uid in ALL_IDS:
		if not owned.has(uid):
			pool.append(uid)

	if pool.is_empty():
		return []

	# Deterministic Fisher-Yates shuffle on the isolated forge RNG stream.
	var n: int = pool.size()
	for i in range(n - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: String = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp

	var used_letters: Dictionary = {}
	for k in existing_brands.keys():
		used_letters[str(k).to_upper()] = true

	var offers: Array[Dictionary] = []
	var take_count: int = mini(maxi(0, count), pool.size())
	for idx in range(take_count):
		var uid: String = pool[idx]
		var offer: Dictionary = _build_offer(rng, uid, used_letters)
		var bound: String = str(offer.get("bind_letter", ""))
		if bound != "":
			used_letters[bound] = true
		offers.append(offer)

	return offers


static func apply_offer(state: RunState, offer: Dictionary) -> void:
	if state == null:
		return
	var uid: String = str(offer.get("id", ""))
	if uid == "":
		return
	if not state.owned_upgrades.has(uid):
		state.owned_upgrades.append(uid)

	var bind_letter: String = str(offer.get("bind_letter", "")).to_upper()
	var twin_rune: String = str(offer.get("twin_rune", "")).to_upper()

	if bind_letter.length() == 1:
		state.key_brands[bind_letter] = uid
		if uid == "tethered_twin" and twin_rune.length() == 1:
			state.tether_pairs[bind_letter] = twin_rune
		elif uid == "oath_key" and not state.oath_mults_x100.has(bind_letter):
			state.oath_mults_x100[bind_letter] = 0


static func _build_offer(
	rng: RandomNumberGenerator,
	uid: String,
	used_letters: Dictionary
) -> Dictionary:
	var bind_letter: String = ""
	var twin_rune: String = ""
	var kind_tag: String = "DECREE"
	var desc_text: String = ""

	match uid:
		"siege_mallet":
			kind_tag = "SPACE"
			desc_text = "SPACE CRACKS +50 INK; SHATTER x1.5 MULT"
		"hoarfrost_spill":
			kind_tag = "SPACE"
			desc_text = "SHATTER SPREADS ICE TO 2 KEYS; +0.5x EACH"
		"domino_stamp":
			kind_tag = "KEY"
			bind_letter = _pick_unbranded(rng, DOMINO_CONSONANTS, used_letters)
			desc_text = "TYPING %s ADDS NEIGHBOR KEYS INK" % bind_letter
		"blotting_stone":
			kind_tag = "BACK"
			desc_text = "BACK BLOTS LAST LETTER (1/WORD): NEXT x2 INK"
		"tethered_twin":
			kind_tag = "KEY"
			bind_letter = _pick_unbranded(rng, TETHER_VOWELS, used_letters)
			twin_rune = RARE_RUNES[rng.randi_range(0, RARE_RUNES.size() - 1)]
			desc_text = "VOWEL %s PAYS RUNE %s (+35 INK)" % [bind_letter, twin_rune]
		"oath_key":
			kind_tag = "KEY"
			bind_letter = _pick_unbranded(rng, OATH_CANDIDATES, used_letters)
			desc_text = "ON-BEAT %s WORDS ADD +0.1x PERMANENTLY" % bind_letter
		"babels_favor":
			kind_tag = "DECREE"
			desc_text = "BABEL ACTIVE: x3 SCORE & x2 SPELL CHARGE"
		"spill_the_ink":
			kind_tag = "DECREE"
			desc_text = "FIRST TYPO/WORD KEEPS STREAK & CLEANS CURSE"

	return {
		"id": uid,
		"title": get_short_name(uid),
		"kind": kind_tag,
		"desc": desc_text,
		"bind_letter": bind_letter,
		"twin_rune": twin_rune,
	}


static func _pick_unbranded(
	rng: RandomNumberGenerator,
	candidates: Array[String],
	used_letters: Dictionary
) -> String:
	var available: Array[String] = []
	for ch in candidates:
		if not used_letters.has(ch):
			available.append(ch)
	if not available.is_empty():
		return available[rng.randi_range(0, available.size() - 1)]
	return candidates[rng.randi_range(0, candidates.size() - 1)]
