class_name GameConst
extends RefCounted
## Global rule constants. Change values here, never inline in game logic.

const BEARER_MAX_HP := 30
const BOARD_SLOTS := 5
const HAND_LIMIT := 10
const OPENING_HAND := 5
const STARTING_MAX_MANA := 1
const MANA_CAP := 10
const DECK_STANDARD_COUNT := 30
const DECK_CLASS_COUNT := 20
const EXPANSION_COUNT := 100
const MAX_TRIGGER_DEPTH := 12
const MARKSMAN_BEARER_BONUS := 1  # v2.2: Marksman deals this much extra damage when attacking the enemy bearer
const RULES_VERSION := "2.6"  # part of the online data hash, so old and new clients can't be matched

const CLASSES := ["archer", "mage", "warrior", "cleric", "warlock", "alchemist"]
const RARITIES := ["common", "rare", "epic", "legendary"]
const CARD_TYPES := ["creature", "spell"]
const KEYWORDS := ["charge", "guard", "barrier", "lifesteal", "marksman", "venom", "windfury", "elusive"]
const TRIGGERS := ["play", "death", "turn_start", "turn_end", "attack", "own_ability",
	"spell_cast", "friendly_healed", "transmuted", "damaged"]
const ACTIONS := ["damage", "heal", "shield", "draw", "buff", "add_keyword", "summon",
	"destroy", "gain_mana", "pay_hp", "stun", "transform", "return_to_hand",
	"add_card_to_hand", "discard_random", "silence", "take_control"]
const TARGETS := ["chosen", "self", "own_bearer", "enemy_bearer", "adjacent",
	"all_enemy_creatures", "all_friendly_creatures", "other_friendly_creatures",
	"all_creatures", "all_other_creatures", "all_enemies", "all_characters", "random_enemy_creature",
	"random_enemy", "random_friendly_creature", "player"]
## Rules for the target a player chooses when playing a card / using an ability.
const TARGET_RULES := ["any", "enemy_any", "enemy_creature", "friendly_creature",
	"friendly_any", "any_creature"]
const CONDITIONS := ["spell_cast_this_turn", "bearer_damaged", "has_shield",
	"enemy_has_no_creatures", "ability_used_this_turn", "low_hp"]
const AMOUNT_SOURCES := ["own_shield", "friendly_creature_count", "enemy_creature_count",
	"cards_in_hand", "missing_hp"]

## Player-facing keyword names (the internal ids stay the same so saves and the network protocol do not change).
const KEYWORD_NAME := {
	"charge": "Swift", "guard": "Guard", "barrier": "Barrier", "lifesteal": "Drain",
	"marksman": "Marksman", "venom": "Venom", "windfury": "Flurry", "elusive": "Veiled",
}

const KEYWORD_TEXT := {
	"charge": "Swift: can attack the turn it is summoned.",
	"guard": "Guard: protects its bearer — enemies must attack Guard creatures before other creatures or the bearer.",
	"barrier": "Barrier: prevents the next damage this creature would take.",
	"lifesteal": "Drain: damage this creature deals heals your bearer.",
	"marksman": "Marksman: deals +1 damage when it attacks the enemy bearer. Must still attack Guard creatures first.",
	"venom": "Venom: destroys any creature it damages.",
	"windfury": "Flurry: can attack twice each turn.",
	"elusive": "Veiled: can't be chosen as the target of enemy cards or abilities.",
}


## The free browser version (CrazyGames): no Deck Builder, fixed Offensive / Defensive decks.
## On when the export has the "free_version" feature tag, or CW_FREE=1 (tests).
static func is_free_version() -> bool:
	return OS.has_feature("free_version") or OS.get_environment("CW_FREE") == "1"


static func keyword_name(k: String) -> String:
	return KEYWORD_NAME.get(k, k.capitalize())

enum Winner { NONE = -1, PLAYER0 = 0, PLAYER1 = 1, DRAW = 2 }
