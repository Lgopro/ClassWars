# CLASS WARS — Architecture & Design (Stage 1)

## 1. Guiding principles

* **The rules engine is pure logic.** Everything under `core/` is plain `RefCounted`
  GDScript with no Nodes, no scene tree and no UI. The UI and the AI both talk to the engine
  through the same action API, and every rule is validated by the engine (UI button
  states are hints only).
* **Actions are serializable dictionaries** (`{"type":"play","hand_index":2,"slot":1,"target":7}`).
  `Match.perform(action)` is the single entry point. This keeps a later network layer
  simple: send the action, run `perform` on both ends.
* **Cards are data.** All 150 cards live in JSON under `data/cards/`. Card behaviour is
  composed from a small vocabulary of keywords, triggers, actions and target selectors
  interpreted by `EffectSystem`. No card behaviour is hard-coded in UI or AI code.
* **Class abilities are separate from card effects** (`core/ability_system.gd`), and are
  configured in `data/classes.json`.
* **Deterministic RNG.** Each match owns a seeded `RandomNumberGenerator`, so tests and
  AI-vs-AI simulations are reproducible.

## 2. Project structure

```
classwars/
  project.godot
  autoload/
    game_settings.gd     # chosen class, difficulty, seed (global singleton "Settings")
    sfx.gd               # sound effect player (singleton "Sfx")
  core/                  # rules engine — no Node dependencies
    constants.gd         # enums, limits (board size 5, hand size 10, mana cap 10 …)
    card_database.gd     # loads + validates JSON card / class data
    character.gd         # a bearer or a creature on the battlefield
    player_state.gd      # hand, deck, discard, board, mana, fatigue
    game_state.gd        # both players, turn counter, RNG, event log; deep clone
    mana_system.gd       # centralized mana rules
    combat_system.gd     # centralized damage / heal / shield / death resolution
    effect_system.gd     # data-driven card effect interpreter + triggers
    ability_system.gd    # the six class abilities
    turn_manager.gd      # turn start / end sequence, draw, fatigue
    match.gd             # public action API, validation, legal-action enumeration
    deck_rules.gd        # custom deck construction rules
    deck_storage.gd      # saved custom decks (user://decks.json), slot resolution
  ai/
    ai_player.gd         # Easy / Normal / Hard decision making
    ai_deck_builder.gd   # builds the computer's custom deck when the player uses one
    evaluator.gd         # board evaluation heuristics
  data/
    classes.json
    cards/standard.json  archer.json  mage.json  warrior.json  cleric.json  warlock.json  alchemist.json
  scenes/                # .tscn files (main menu, class select, battle, card, unit …)
  ui/                    # UI scripts
  assets/icons/*.svg     # class icons + card emblems (original, made for this project)
  assets/sfx/*.wav       # synthesized sound effects (original)
  tests/                 # headless automated test suite + AI simulation harness
  tools/                 # card list generator, asset generators
  docs/                  # this file, STATUS.md, CARDS.md
```

## 3. Game state

```
GameState
  players[2]   : PlayerState
  active       : int (0 = human seat, 1 = AI seat)
  turn_number  : int (increments every turn)
  winner       : -1 none, 0/1 player, 2 = draw
  rng          : RandomNumberGenerator
  next_uid     : int (unique id for every character)
  events       : Array[Dictionary]   # consumed by the UI for animations / log

PlayerState
  class_id, bearer: Character, board: Array[Character] (5 slots, null = empty)
  hand: Array[String card ids], deck: Array[String], discard: Array[String]
  mana, max_mana, fatigue, turns_taken, ability_uses_this_turn, spells_cast_this_turn

Character (bearer or creature)
  uid, owner, card_id, is_bearer, attack, hp, max_hp, shield, base_cost,
  keywords (Dictionary), sleeping, attacks_this_turn, stunned, spell_power
```

## 4. Card data structure

```json
{
  "id": "MAG_007", "name": "Ember Adept", "type": "creature", "class": "mage",
  "cost": 3, "attack": 2, "hp": 3, "rarity": "rare",
  "keywords": ["guard"], "spell_power": 1,
  "target": "enemy_any",               // optional: what the player must choose on play
  "effects": [ {"trigger":"play", "action":"damage", "target":"chosen", "amount":2} ],
  "art": "flame", "description": "Arrival: deal 2 damage.", "flavor": "…"
}
```

* `type`: `creature` or `spell`. Spells have no attack/HP and go to the discard pile after resolving.
* `rarity`: common / rare / epic / legendary (frame gem colour).
* **Player-facing names (v2.8).** Internal ids in data and code are unchanged (saves, art files and the
  network protocol depend on them); only the text players see changed. Classes: `mage` = **Arcanist**,
  `warrior` = **Vanguard**, `warlock` = **Occultist** (Archer, Cleric, Alchemist unchanged). Keywords: `charge` = **Swift**,
  `windfury` = **Flurry**, `lifesteal` = **Drain**, `elusive` = **Veiled** (Guard, Barrier, Marksman, Venom unchanged).
  Card text: play trigger = **Arrival:**, `spell_power` = **Spell Boost +N**, `silence` = **Nullify**, the spell-cast
  condition = **Follow-up:**, deck-out damage = **Exhaustion**. Display names live in `GameConst.KEYWORD_NAME`,
  `data/classes.json` and `tools/author_cards.py`.
* **Keywords** (v1.3 adds `windfury` and `elusive`, trigger `damaged`, actions `silence` and `take_control`): `charge` (may attack the turn it is summoned), `guard` (protects its bearer:
  enemy creatures must attack Guard creatures before other creatures or the bearer), `barrier` (prevents the next instance of damage),
  `lifesteal` (damage dealt heals its bearer), `marksman` (v2.2: deals +1 damage when it attacks the enemy bearer; it no longer bypasses Guard — the old rule: may attack the enemy bearer
  even past Guard creatures), `venom` (destroys any creature it damages).
* **Triggers**: `play`, `death`, `turn_start`, `turn_end`, `attack`, `own_ability`
  (after its owner uses the class ability), `spell_cast` (owner casts a spell),
  `friendly_healed`, `transmuted` (this creature was created by a transformation).
* **Actions**: `damage`, `heal`, `shield`, `draw`, `buff`, `add_keyword`, `summon`,
  `destroy`, `gain_mana`, `pay_hp`, `stun`, `transform`, `return_to_hand`,
  `add_card_to_hand`, `discard_random`.
* **Targets**: `chosen`, `self`, `own_bearer`, `enemy_bearer`, `adjacent`,
  `all_enemy_creatures`, `all_friendly_creatures`, `other_friendly_creatures`,
  `all_creatures`, `all_enemies`, `all_characters`, `random_enemy_creature`,
  `random_enemy`, `random_friendly_creature`.
* Optional modifiers: `amount_from` (e.g. `own_shield`, `friendly_creature_count`),
  `condition` (e.g. `spell_cast_this_turn`, `bearer_damaged`, `has_shield`).

## 5. Combat rules (as implemented)

1. A creature may attack once per turn, not on the turn it was summoned (unless `charge`),
   and not while stunned. Creatures with 0 attack cannot attack.
2. Targets: enemy creatures or the enemy bearer. **Guard rule (changed on request, v1.1):** only
   `guard` creatures protect the bearer. While the enemy controls at least one Guard creature, creature
   attacks must target a Guard (not other creatures, not the bearer). Non-Guard creatures never block.
   **v2.2 (requested change):** no creature bypasses Guard, including `marksman`. Class abilities that bypass defense
   (Precision Shot) are unaffected. This replaces the brief's original rule ("any enemy creature
   protects the bearer").
3. Creature-vs-creature combat is simultaneous: both deal their attack to each other.
   Bearers have no attack and do not retaliate.
4. Damage order: `barrier` (creatures) → shield → HP. Precision Shot ignores shields.
5. Creatures at 0 HP are removed to the owner's discard pile, then `death` triggers fire.
6. A bearer at 0 HP loses immediately. If both bearers reach 0 at the same moment the match is a **draw**.

## 6. Documented assumptions (ambiguities in the brief)

| # | Ambiguity | Decision |
|---|-----------|----------|
| A1 | "Begin with 1 max mana" + "+1 at start of each turn" | A player's **first** turn has 1 max mana; each later turn adds 1 (turn N = min(N,10)). |
| A2 | How often non-Warlock abilities can be used per turn | Only Dark Knowledge is stated as reusable, so the other five abilities are **once per turn**. This is the `uses_per_turn` field in `classes.json` (0 = unlimited) — one-line change if you want otherwise. |
| A3 | Does the first player draw on turn 1? / going-second compensation | Both draw 5; every turn (including the first player's first turn) draws 1. No compensation card in v1 (see balance notes in STATUS.md). The first player is chosen by coin flip. |
| A4 | Hand limit | 10 cards. Drawing with a full hand sends the card to the discard pile ("burned"). |
| A5 | Arcane Spark (was Arcane Explosion before v2.6) vs shields/barrier | Its damage is ordinary damage: shields and Barrier absorb it. Only Precision Shot is defined as bypassing. Like other abilities it ignores Guard; an enemy Elusive creature can't be chosen. On a friendly target it gives +1 shield instead (creatures can hold shields; they absorb damage before HP). |
| A6 | Both bearers at 0 HP at once | Simultaneous 0 HP = draw. |
| A7 | Transmutation pool | Creature cards from the 30 standard cards + the 20 Alchemist cards. The Alchemist card list guarantees a creature at every cost 1–10, so every creature with cost ≤ 9 is transformable. Tokens cost 0 and transform into a 1-cost creature. |
| A8 | Transformed creature's state | It is a new creature: printed attack/HP, previous buffs/damage/statuses gone, it **cannot attack this turn** (it "enters the battlefield") unless it has Charge. Its `transmuted` trigger fires; its `play` (battlecry) does not. |
| A9 | Divine Healing on an undamaged character | Not allowed (no valid effect); the engine rejects it so mana is never wasted. |
| A10 | Spell damage bonus (`spell_power`) | Applies to card spells only, never to class abilities, so ability values stay exact. |
| A11 | Retaliation | Defending creatures deal their attack back to attacking creatures. |
| A12 | Warlock life payment vs shields | Paying HP is a cost, not damage — shields do not absorb it. |
| A13 | Bearer max HP for healing | 30. |
| A15 | Custom decks (v1.2, confirmed with the user) | Exactly 50 cards from the 30 standard + 20 class cards. Up to 2 copies of a card (1 of a Legendary). At most 20 class cards, copies included; standard-only decks are allowed. 2 deck slots per class for the player, saved in `user://decks.json` (v1.4: the computer no longer has saved decks — see A17). Incomplete decks can be saved as drafts but are never used in a match. An empty slot, a draft, or an illegal deck falls back to the standard deck. Constants are in `core/deck_rules.gd`. |
| A16 | 100 expansion general cards (v1.3, decisions confirmed with the user) | `data/cards/general.json`, `"set": "expansion"`, costs 1–10. Normal decks keep the original 30 core general cards; expansion cards are available only in custom decks (yours and the computer's). The Transmutation pool (A7) is unchanged: core general + Alchemist cards. New mechanics: keywords `windfury` (attack twice per turn) and `elusive` (enemies can't choose it as a card/ability target; attacks, random and area effects still hit it), trigger `damaged` (after surviving damage), actions `silence` (removes keywords, triggers and spell damage) and `take_control` (steal an enemy creature; it can't attack that turn; no effect if your board is full). |
| A17 | Computer's deck (v1.4, decisions confirmed with the user) | If the player picks a custom deck, the computer builds its own custom deck for that match under the same DeckRules, trying to make the strongest deck it can (`ai/ai_deck_builder.gd`). It rates every card in its pool by value for cost, fills a mana curve best-first, and builds a new deck every match. Quality depends on difficulty: Easy picks loosely (35% random), Normal picks well, Hard builds 3 candidates and keeps the one that wins most of 6 quick simulated games (≈2 s). If the player picks the standard deck, the computer uses its standard deck too. The computer's deck list is hidden during play and revealed on the game-over screen. |
| A14 | Stun duration | A stunned creature cannot attack during its owner's next turn; stun clears at the end of that turn. |

## 7. AI design

The AI never contains per-card logic. Each step it enumerates legal actions, simulates each
one on a cloned state (decks reshuffled and RNG reseeded so it cannot peek at hidden
information), scores the resulting position with `Evaluator`, and performs the best action
if it improves the position; otherwise it ends the turn.

* **Easy** — simple evaluation with noise, 30% chance of a random legal action, no lethal check.
* **Normal** — full evaluation, greedy single-step, checks for lethal first.
* **Hard** — threat-aware evaluation (incoming damage next turn, low-HP weighting, guard
  value), lethal search, and a 2-step lookahead over the top candidates.

## 8. Online play (v2.0) — see docs/ONLINE.md

`server/server.gd` runs matches with the same `Match` engine. Clients send action dictionaries; the server
validates them with `Match.perform` and returns redacted views made by `core/state_codec.gd`
(opponent hand → HIDDEN placeholders, decks → counts, viewer always seat 0). The battle screen uses the view
as its local state, so single-player and online share all UI code.

## 8b. Original multiplayer-readiness notes

Seats are indexed 0/1, all state changes go through `Match.perform(action_dict)`, and the
UI renders from state + events. A future network mode would replace the AI controller with a
remote controller that receives action dictionaries.
