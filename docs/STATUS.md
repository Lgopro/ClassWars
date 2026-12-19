# CLASS WARS — Project Status

**Version 2.9.1, playable from start to finish.** Engine: Godot 4.3, GDScript.

## Changelog

* **v2.9.1 — Free version is single-player, and also for Windows and Linux.** The free version no longer has
  Play Online. New export presets "Windows Desktop (Free)" and "Linux (Free)" (feature tag `free_version`) build it
  for desktop, next to "Web (CrazyGames)". The full versions are unchanged.

* **v2.9 — Free browser version for CrazyGames.** A second web build ("Web (CrazyGames)" export preset, feature tag
  `free_version`) with no Deck Builder. Every class instead has two fixed 50-card decks, both holding all 20 class cards:
  * **Offensive deck** — cheap, fast-hitting creatures and direct damage (Swift, Flurry, Marksman).
  * **Defensive deck** — Guard creatures, healing, shields and big late-game creatures.
  * The 30 general cards of each deck are picked by `tools/gen_preset_decks.py` (style score + mana curve) and stored in
    `data/preset_decks.json`. AI-vs-AI check, 288 games each: Offensive vs Defensive wins 49.7% on Hard, 45.8% on Normal.
  * The computer plays one of its class's two decks. Online works with everyone, because the server already accepts
    any legal 50-card deck and the card data (and so the online data hash) did not change.
  * The full version is unchanged apart from the version number.

* **v2.8 — Original names (no Hearthstone / Warcraft terms).** Only names and text changed; every card's cost, stats
  and effects are identical, and internal ids are unchanged, so saved decks keep working.
  * Classes: Mage → **Arcanist**, Warrior → **Vanguard**, Warlock → **Occultist** (Archer, Cleric, Alchemist unchanged).
  * Keywords: Charge → **Swift**, Windfury → **Flurry**, Lifesteal → **Drain**, Elusive → **Veiled**.
  * Card text: Battlecry → **Arrival**, Silence → **Nullify**, Spell Damage → **Spell Boost**, Combo → **Follow-up**,
    fatigue → **exhaustion**.
  * 92 card names changed:

  | ID | Old name | New name |
  |---|---|---|
  | ALC_007 | Polymorph | Leaden Curse |
  | ALC_012 | Acid Ooze | Corrosive Sludge |
  | ARC_002 | Quick Shot | Snap Shot |
  | ARC_003 | Hawk Companion | Swiftwing Hawk |
  | ARC_006 | Volley | Arrow Hail |
  | ARC_009 | Elven Sharpshooter | Glade Sharpshooter |
  | ARC_010 | Wolf Pack Leader | Alpha of the Wildwood |
  | ARC_011 | Hunter's Mark | Tracker's Brand |
  | ARC_013 | Rain of Arrows | Arrowfall |
  | ARC_014 | Windrunner | Galeborn Ranger |
  | ARC_015 | Call the Pack | Whistle the Wolves |
  | CLR_001 | Acolyte of Light | Novice of the Dawn |
  | CLR_002 | Holy Ward | Halo Ward |
  | CLR_004 | Prayer of Mending | Hymn of Mending |
  | CLR_006 | Lightwell | Font of Dawn |
  | CLR_007 | Smite | Rebuke |
  | CLR_009 | Divine Aegis | Circle of Grace |
  | CLR_013 | Holy Nova | Radiant Pulse |
  | CLR_014 | Beacon of Hope | Lantern of Hope |
  | CLR_017 | Judgment | Final Verdict |
  | GEN_001 | Tavern Brawler | Alehouse Scrapper |
  | GEN_007 | Silencing Dart | Nullifying Dart |
  | GEN_009 | Dragon Egg | Ember Egg |
  | GEN_010 | Gust Imp | Gust Pixie |
  | GEN_020 | Grave Robber | Tomb Looter |
  | GEN_021 | Shieldmaiden | Buckler Maid |
  | GEN_022 | Pack Mule | Laden Donkey |
  | GEN_023 | Firecracker | Spark Shower |
  | GEN_029 | Bubble Mage | Bubble Conjurer |
  | GEN_031 | Silencer | Null Warden |
  | GEN_037 | Healing Rain | Mending Mist |
  | GEN_038 | Bounty Hunter | Writ Hunter |
  | GEN_041 | Berserk Troll | Berserk Hillman |
  | GEN_043 | Spellbreaker | Runebreaker |
  | GEN_045 | Wyvern Rider | Drake Lancer |
  | GEN_046 | Rat King | Sewer Sovereign |
  | GEN_048 | Chain Lightning | Arcing Bolts |
  | GEN_055 | Thunder Lizard | Stormback Lizard |
  | GEN_056 | Sky Pirate | Cloud Corsair |
  | GEN_058 | Frost Giant | Glacial Hulk |
  | GEN_059 | Purge | Great Unmaking |
  | GEN_065 | Ancient Guardian | Elder Bulwark |
  | GEN_067 | Corrupted Ent | Blighted Oakheart |
  | GEN_078 | Earthquake | Rending Tremor |
  | GEN_082 | Sunlance Paladin | Sunlance Crusader |
  | GEN_088 | Cataclysm | World Sundering |
  | GEN_092 | Mountain King | Peak Thane |
  | GEN_094 | Doom Bringer | Dread Harbinger |
  | MAG_002 | Magic Missiles | Seeker Sparks |
  | MAG_003 | Frost Bolt | Rime Lance |
  | MAG_004 | Mana Wyrm | Spellfed Wyrmling |
  | MAG_006 | Arcane Intellect | Sudden Clarity |
  | MAG_007 | Fireball | Blazing Orb |
  | MAG_009 | Mirror Images | Phantom Doubles |
  | MAG_011 | Frost Nova | Winter's Grip |
  | MAG_012 | Flamestrike | Inferno Wave |
  | MAG_013 | Archmage Tutor | Tower Tutor |
  | MAG_014 | Combustion | Kindle |
  | MAG_017 | Ice Barrier | Frost Mantle |
  | MAG_019 | Phoenix | Cinderwing |
  | STD_017 | Ogre Brute | Stonefist Brute |
  | STD_019 | Bloodfang Bat | Duskwing Bat |
  | STD_021 | Thunderclap | Thunder Roll |
  | STD_022 | Gryphon Rider | Griffin Lancer |
  | STD_025 | Troll Warden | Bridge Warden |
  | STD_026 | Frost Wyvern | Sleet Wyvern |
  | STD_028 | Ancient Treant | Elder Oakwalker |
  | TKN_DRAGONLING | Dragonling | Drakeling |
  | TKN_IMAGE | Mirror Image | Phantom Double |
  | TKN_IMP | Lesser Imp | Ash Imp |
  | TKN_TREANT | Treant Sapling | Oakling |
  | WAR_002 | Shield Bash | Buckler Strike |
  | WAR_004 | Armorsmith | Plate Forger |
  | WAR_007 | Veteran Footman | Veteran Pikeman |
  | WAR_009 | Heroic Strike | Valiant Blow |
  | WAR_013 | Charge Order | Order to Advance |
  | WAR_014 | Berserker | Raging Axeman |
  | WAR_017 | Last Stand | Final Rampart |
  | WLK_001 | Flame Imp | Brimstone Imp |
  | WLK_002 | Soul Siphon | Vital Tithe |
  | WLK_003 | Voidcaller | Rift Summoner |
  | WLK_004 | Dark Pact | Blood Covenant |
  | WLK_005 | Shadow Bolt | Umbral Dart |
  | WLK_006 | Felhound | Gloom Hound |
  | WLK_007 | Hellfire | Brimstone Storm |
  | WLK_008 | Doomguard | Abyssal Herald |
  | WLK_011 | Drain Life | Essence Theft |
  | WLK_013 | Siphon Soul | Devour Spirit |
  | WLK_014 | Void Terror | Rift Horror |
  | WLK_015 | Soulfire | Searing Hex |
  | WLK_016 | Pit Lord | Abyss Tyrant |
  | WLK_019 | Mortal Coil | Grave Whisper |

* **v2.7.4 — Unique nicknames.** Before entering the online lobby the server checks that nobody online uses
  the same nickname, ignoring upper/lower case and extra spaces ("Ann", "ann", " ANN " are the same name;
  double spaces inside a name are collapsed). If it's taken, the player stays on the nickname screen with
  "The nickname "…" is already used by a player who is online. Please choose another nickname.", and the
  nickname box is selected for a new one. A name is free again once its player leaves (a player who drops
  out mid-match keeps it for the reconnect window). Tests: 5 new online rule checks (33 total) and a
  nickname-taken check in the online screen test (desktop + touch).

* **v2.7.3 — Fixed server address.** The game always connects to
  `wss://classwars-server-production.up.railway.app` (from `data/online.json`). The *Server address* field
  was removed from the online screen, and an address saved by an older version is ignored. Connection
  errors no longer show an address. For testing, `CW_SERVER_URL` overrides it.

* **v2.7.2 — Ready for Railway.** The server `Dockerfile` moved from `server/` to the project's main folder,
  where Railway (and Render) find it without extra settings (Railway's `railway.json` config files are
  deprecated). `docs/ONLINE.md` has Railway steps (from GitHub or with the Railway CLI). Checked by building
  a clean copy the way the container does (fresh import, server start) and playing bot matches through it.

* **v2.7.1 — Full system check (crash tests) and fixes.** New tests: `tests/fuzz.gd` (engine fuzz),
  `tests/crash_ui.gd` (screens), `tests/net_stress.gd` + `net_stress.sh` (online server), and
  `tests/run_all.sh` (runs everything). Bugs found and fixed:
  1. **Malformed actions caused script errors** in the rules engine (e.g. a list or null where a number
     belongs) instead of being refused. A broken or hostile online client could trigger this on the
     server. Now any non-whole-number value is treated as invalid and the action is refused
     (`Match.num`), on the client and the server.
  2. **Server: hostile values in other messages** (`accept`, `protocol`) caused script errors; now
     type-checked.
  3. **Server: "ghost" players** could stay in the lobby forever when one player left during class picking
     while the other was briefly disconnected. Fixed, plus a safety sweep that removes any disconnected
     player who has no match waiting for them and resets players whose match no longer exists.
  4. **Server: saying hello twice** on one connection left a ghost session; now refused.
  5. **Server: invisible / text-direction characters in nicknames** (could be used to fake names) are now
     stripped; letters of all languages are still allowed.
  6. **Damaged `settings.cfg`** (e.g. a list instead of a number) caused a script error at start-up; now
     the default volume is used.
  7. **Exports picked up files from earlier builds** (the web icons ended up in the iOS package); the
     `build/` folder is now ignored by Godot and excluded in every preset.
  8. **Console noise:** hundreds of "Target object freed before starting, aborting Tweener" warnings per
     battle (shown as errors in the browser console on the web build). Animations of cards/creatures are
     now owned by the card/creature itself, so they stop cleanly when it is removed.

* **v2.7 — Music (requested change).** New original medieval-fantasy music made in code
  (`tools/gen_music.py`): a peaceful loop outside battle (harp arpeggios, flute melody, pads; D major,
  76 bpm, 101 s), a war-like battle loop (war drums, string ostinato, horns; D minor, 112 bpm, 69 s) and a
  fiercer loop (138 bpm, double-time drums, choir) once either bearer is at 10 HP or less. Victory fanfare
  / defeat lament at the end of a match, then the peaceful music returns. Crossfades between tracks; the
  peaceful music keeps playing (no restart) while moving between menus. Separate **Music** and **Sound
  effects** volume sliders (main menu → *Settings*, and the battle ☰ menu, which replaces the old Sound
  On/Off button), remembered between sessions. The old ambient battle loop was removed. ~3.1 MB of OGG.
  New test `tests/ui_music.gd` (track switching, stingers, sliders, saving; desktop + touch).

* **v2.6 — New Mage ability: Arcane Spark (requested change).** Replaces Arcane Explosion. 2 mana, once per
  turn, needs a target: an **enemy** creature or the enemy bearer takes **1 damage** (ignores Guard; shields
  and Barrier absorb it; enemy Elusive creatures can't be chosen), or a **friendly** creature or your own
  bearer gains **1 shield**. Creatures can now hold shields: shown as a blue shield badge on the creature
  and in its details; it absorbs damage before HP. The computer picks targets with its normal look-ahead and
  values creature shields. Online rules version bumped (2.6), so older clients are asked to update.
  Tests: 8 new Arcane Spark unit tests replace the 3 Arcane Explosion tests (148 total); 3 tests that used
  the old ability as an "everything takes 1" tool now use Hellfire/Flamestrike; new `tests/ui_mage.gd`
  (targets chosen by simulated clicks/taps, desktop + touch).

* **v2.5 — Class pictures (requested change).** Each of the 6 classes has a larger painted picture in the
  card-picture style: a nameless figure in the class's own landscape (archer drawing a glowing bow among
  dusk trees; mage with staff inside a rune ring; armoured warrior with raised sword between war banners;
  cleric with halo and staff in a beam of light; hooded warlock with a skull staff in a fel ritual circle;
  alchemist raising a flask beside an alembic and a bubbling cauldron). Deliberately not hero busts or
  named characters. Shown on the class tiles (round, with the class sign as a small badge at the bottom)
  and behind the details panel, as the bearer portrait in battle (kept round, as chosen; sign badge at the
  bottom), on the Victory/Defeat screen (the winner's class), in the main menu and in the online class
  pick. New test: every class has a picture (143 tests). Also made the touch UI test start its finger drag
  immediately (on the slow software renderer used for tests, waiting a few frames reached the 0.45 s
  long-press, which correctly opens card details instead).

* **v2.4 — Concede (requested change).** ☰ menu → **Concede** in every match (against the computer and
  online), always with a confirmation ("Concede" / "Keep playing"). Conceding ends the match as a defeat
  and shows the normal Defeat screen with "You conceded." (computer's deck reveal, Rematch / Change Class /
  Main Menu; online: opponent's deck and Back to Lobby). Works on your turn and during the computer's turn
  (the computer stops acting). Online, the old "Resign" button became this Concede button (same server
  message, now with confirmation); the opponent sees "<name> conceded." *Main Menu* still leaves a match
  against the computer without a result, as before. Engine: `Match.concede(player)`. Tests: 2 new unit tests
  (142 total), `tests/ui_concede.gd` (simulated clicks/taps, desktop + touch), and `CONCEDE=1` mode for
  `tests/ui_online.gd`.

* **v2.3 — Card pictures (requested change).** All 264 cards (250 cards + 14 tokens) have a unique painted
  picture in place of the big white sign: a "painted silhouette" scene (glowing sky in the class's colours,
  landscape, back-lit dark silhouette of the creature/object, glowing magic, particles). The sign moved to a
  small round badge at the bottom centre of the picture. Shown in hand, Deck Builder, card details popup
  and on board creatures (centre crop). Generated by code (`tools/cardart/`, no AI images); 2.2 MB of WebP,
  imported lossy with mipmaps (~3.6 MB in the build). New test: every card has a picture (140 tests).

* **v2.2 — Marksman no longer bypasses Guard (requested change).** Marksman creatures (8 cards: Forest Ranger,
  Elven Sharpshooter, Windrunner, Camouflaged Stalker, Aelira, Hired Bowman, Shadow Stalker, Doom Bringer) must
  attack Guard creatures first, like every other creature. New Marksman effect, chosen by the user: **+1 damage
  when attacking the enemy bearer** (not against creatures; shields absorb it normally). Archer's Precision Shot
  still ignores Guard. AI threat/lethal math and card ratings updated. Online: a rules version is now part of the
  data check, so v2.1 and v2.2 clients are told to update instead of playing with different rules. Tests: 4 new
  (139 total).

* **v2.1 — Rename decks.** A **Rename** button next to the deck name in the Deck Builder (or press Enter in the
  name box) renames a saved deck without changing its cards. Deck names must differ across all your decks
  (case-insensitive, max 24 characters); duplicates are refused with a message. Everything else about decks is
  unchanged (2 decks per class). Tests: 2 new unit tests (136 total) and 2 new Deck Builder UI checks.
* **v2.0 — Online play.** New *Play Online* tab: nickname login, live player list (Available / Busy /
  In game vs X), challenges with Accept/Decline (expire after 30 s; players in a game or busy can't be
  challenged), secret class + deck picks (60 s, auto-pick on timeout), server-authoritative matches (the
  server runs the rules engine; opponent's hand and both decks are never sent), 90-second turn timer,
  60-second reconnect window (auto-reconnect, otherwise the opponent wins), resign, opponent's deck shown
  after the match, back to lobby. Web version (Godot web export, PWA, no special server headers needed) so
  iPhones and any browser can play. Free Render deployment (`render.yaml`, `Dockerfile` (moved from `server/` to the main folder in v2.7.2 so Railway finds it),
  `docs/ONLINE.md`). Server address set in `data/online.json` and editable in the game.
  - Tests: `test_codec.gd` (4: hidden information, perspective, AI on redacted views); `net_test.sh` (two bots
    played 3 full matches over WebSocket, 224 moves, 0 rejected); `net_rules.gd` (27 checks: names, versions,
    challenge rules incl. "cannot challenge someone in a game", expiry, decline, secret picks, illegal deck,
    turn/actor validation, turn timer, reconnect, forfeit on disconnect, deck reveal); `ui_online.gd`
    (11 checks: the real UI connects, challenges a bot, picks, plays a full match with simulated mouse input,
    returns to the lobby). The web build was tested in headless Chrome: menu, connect, lobby, challenge, pick,
    battle start.
  - Fixed for web: three symbols (●, ☰, ✕) were missing from the game fonts and showed as boxes in browsers;
    they are now drawn icons.
  - Not tested here: the Docker image build and the actual Render deployment (no Docker/Render access in the
    build environment). The server itself was run and tested with the same Godot command the Dockerfile uses.
* **v1.5 — Phones and tablets.** Landscape-only on Android/iOS. The layout scales across 16:9, 20:9 and 4:3
  screens, and keeps the HUD clear of notches (safe area). Touch controls: drag to play, tap-tap to attack,
  **press and hold** for a large readable card (2.35× on phones), an on-screen **Cancel** button (also on
  desktop), and a bigger menu button. Touch screens never show hover popups, so nothing covers the board.
  Larger text in touch mode. Deck Builder: tap to add, hold to preview, and touch-scrolling never adds
  cards by accident.
  - Builds: an iOS **Xcode project** is exported (needs a Mac to build and sign). The Android preset is ready,
    but the APK must be exported on a PC with the Android SDK; see README. Downloading the Android signing
    tool here was refused by an automatic safety check, so no APK is included.
  - Tests: `tests/ui_touch.gd` drives the game with real touch events (14 checks: drag-to-play, tap attack,
    long-press details, Cancel, ability, End Turn, Deck Builder taps and scrolling). Full UI matches also pass
    in touch mode at a 20:9 phone ratio. Screenshots were checked at 20:9, 4:3 and 16:9.
* **v1.4.1 — Stability fixes (unexpected exits).**
  - **Root cause found for "the game exits by itself":** buttons kept keyboard focus after a click (or via the
    arrow/Tab keys). On the main menu, focus could reach **Quit**, and pressing Space or Enter then closed the
    game instantly. Space is also the End Turn key, so this was easy to trigger by habit. Reproduced with a
    random-input stress test. Fix: buttons never take keyboard focus anywhere in the game, and Quit now asks
    for confirmation.
  - **Crash fixed** (introduced in v1.4): leaving a battle while the computer was still building its Hard deck
    could crash the game on exit. Deck building no longer uses a background thread; Hard's test games are spread
    over several frames instead, so the window stays responsive.
  - **Script errors fixed:** clicking or hovering the bearer, discard pile or ability button while the computer
    was still building its deck accessed a match that didn't exist yet. Input is ignored until the match is ready.
  - Fewer harmless "Tweener aborted" warnings (animations on removed creatures/cards are skipped).
  - Log file always written: `%APPDATA%\Godot\app_userdata\Class Wars\logs\godot.log` (Windows).
  - New tests: `tests/monkey.gd` (random clicks/drags/keys on every screen; 7 sessions, about 55 minutes in
    total, 0 crashes after the fixes) and `tests/ui_focus.gd` (6 checks for the Quit bug).
* **v1.4 — The computer builds its own deck.** When you pick a custom deck, the computer builds its own
  legal custom deck for that match (same rules: 50 cards, up to 20 class cards, 2 copies / 1 Legendary, any
  of the 130 general cards), aiming for the strongest deck it can. It builds a new deck every match, and the
  deck's quality depends on difficulty. When you pick the standard deck, the computer uses its standard deck.
  Computer deck slots and the enemy-deck picker were removed; the Deck Builder now edits only your decks. The
  computer's deck is hidden during play and shown with *View Enemy Deck* on the game-over screen.
  Strength of the computer-built decks against the standard decks (AI vs AI): Easy 44%, Normal 66%, Hard 72%.
  So on Normal and Hard, a custom-deck match is harder than a standard one, as you asked: "its best".
  Tests: 130 automated tests; `tests/ui_decks.gd` now has 19 checks covering the new flow.
* **v1.3 — 100 new general cards.** `data/cards/general.json` (GEN_001–GEN_100): 78 creatures, 22 spells,
  costs 1–10, 39 common / 35 rare / 17 epic / 9 legendary, plus 6 new tokens. Normal decks still use the
  original 30; the new cards are available in custom decks for you and the computer. New mechanics:
  **Windfury**, **Elusive**, **Silence**, **Take Control** and a "whenever this survives damage" trigger,
  with creature markers and animations in the battle UI. The Deck Builder now has a cost filter, and
  "Standard" cards are now called "General". Tests: 126 automated tests (every new card is played against
  every legal target; each new mechanic has its own tests). Simulation: random custom decks built from
  the new cards win 47% against the normal decks, and mixed decks 45%, so the new cards are on par with the
  originals. UI playthroughs with expansion decks: 102 actions, 0 failures.
* **v1.2 — Custom decks.** New Deck Builder (main menu, or Edit Decks on the class screen). Each class has
  2 custom deck slots for you and 2 separate slots for the computer. Rules (confirmed with you): 50 cards,
  standard cards plus up to 20 class cards (copies count), max 2 copies per card and 1 per Legendary;
  standard-only decks allowed; drafts can be saved. Before a match, pick your deck and the computer's deck
  (standard / deck 1 / deck 2 / random saved). Empty slots and drafts use the standard deck. The engine
  re-validates every custom deck (`Match.create`), so an illegal deck file can't be used. 12 new automated
  tests (116 total) and an end-to-end UI test (`tests/ui_decks.gd`, 14 checks) cover building with
  simulated clicks, saving, selecting and playing with custom decks.
* **v1.1 — Guard-only bearer protection (requested change).** Creatures can attack the enemy bearer directly;
  only enemy **Guard** creatures block this (they must be destroyed first). Non-Guard creatures never protect
  the bearer. Marksman and Precision Shot still bypass Guards. Engine (`Match.validate_attack`), AI threat
  evaluation, keyword text, How to Play, README and DESIGN.md updated; tests rewritten (104 tests).
  Also fixed a UI bug found while testing it: when choosing a friendly target, a raised hand card could cover
  your own bearer and swallow the click. Hand cards now step aside during targeting.

## Stage summary

| Stage | Status | Evidence |
|---|---|---|
| 1. Architecture | Done | `docs/DESIGN.md` (structure, state, data formats, rules, assumptions A1–A14) |
| 2. Playable combat | Done | `core/`; tests in `test_mana`, `test_combat`, `test_turns`, `test_keywords` |
| 3. Class abilities | Done | `core/ability_system.gd`; 24 tests in `test_abilities` incl. edge cases |
| 4. Cards | Done | 30 standard + 6×20 class cards + 8 tokens in `data/cards/`; `test_cards` validates and plays every card against every legal target |
| 5. AI | Done | `ai/`; 10 tests in `test_ai`; AI-vs-AI matrix in `tests/simulate.gd` |
| 6. Interface & art | Done | Menus, class select, battlefield, drag & drop, targeting, animations, SFX, music |
| 7. QA | Done | 102 automated tests pass; 576-match AI simulation; scripted UI playthroughs with simulated mouse input |

## Implemented features

* **Rules engine** (pure logic, no UI dependencies): mana (1 → 10, refill, temporary mana), 5-slot boards,
  summoning sickness, once-per-turn attacks, simultaneous combat, Guard-only bearer protection (v1.1), shields,
  deaths, death triggers, draw, hand limit and burn, fatigue (1, 2, 3 …), victory / defeat / draw.
* **Six class abilities** exactly as specified (see DESIGN.md for the per-turn-limit assumption).
* **Data-driven cards**: 6 keywords (Charge, Guard, Barrier, Lifesteal, Marksman, Venom), 9 triggers, 15 actions,
  16 target selectors, conditions, scaling amounts, spell damage. No card logic in UI or AI code.
* **Serializable action API** (`Match.perform({...})`): every rule is enforced in the engine; the UI only displays
  the engine's error message. Ready for a future network layer.
* **AI** (Easy / Normal / Hard): simulation-based, no per-card code, cannot see hidden information
  (decks reshuffled and RNG reseeded in its simulations), recognizes lethal, avoids wasting resources.
* **UI**: main menu, How to Play, class selection (opponent + difficulty), battle screen with hand fan,
  drag & drop to slots, targeting arrows, valid-target highlights, hover details, combat log, discard
  viewer, deck/discard counters, mana crystals, ability button, End Turn, pause menu (speed, sound),
  victory / defeat / draw screen with Rematch / Change Class / Main Menu.
* **Animations**: summon pop-in, attack lunges, damage shake + floating numbers, shield/heal effects,
  Precision Shot arrow projectile, Arcane Spark bolt (Arcane Explosion shockwave before v2.6), transmutation flash, Warlock life-payment
  effect, death fade, AI card reveal, turn banners.
* **Assets** (all original): 60 SVG emblems + 6 class icons, painted backgrounds, 19 synthesized sound
  effects, original music (v2.7: peaceful + battle + fierce battle loops, victory/defeat stingers), OFL fonts (Cinzel, Crimson Text).

## Test results (latest run)

* `tests/run_tests.gd`: **148 tests, 0 failures** (≈1 s headless). Covers mana costs, summoning, damage,
  shield absorption & stacking, all six abilities and their edge cases, transformations, healing limits,
  turn progression, victory/defeat/draw, deck exhaustion & fatigue, keywords, card database validity,
  every card × every legal target, every trigger, and AI behaviour.
  Mutation check: deliberately breaking Precision Shot's shield bypass or the bearer-protection rule makes
  the suite fail, so the tests do catch rule regressions.
* `tests/simulate.gd` (Normal vs Normal, 576 matches, all 36 pairings × 16): **576/576 finished with a
  legitimate result**, 0 draws, average 18.5 turns (≈9 per player), no illegal AI actions. First player wins 55%.
* Difficulty check: Hard beats Normal **60%** (108 matches); Easy beats Normal **16%**.
* `tests/ui_playthrough.gd`: complete matches played through the real battle screen with simulated mouse
  input (drag & drop, target clicks, ability and End Turn buttons). Every class has been played as the human
  seat: Warrior vs Mage, Cleric vs Archer, Alchemist vs Warrior, Warlock vs Mage, Archer vs Alchemist,
  Mage vs Cleric. Every match reached the game-over screen; the final 3-match run had 168 UI actions, 0 failures.

## Class balance (AI vs AI, Normal, 576 matches)

| Class | Win rate |
|---|---|
| Cleric | 56.2% |
| Warrior | 55.2% |
| Mage | 53.1% |
| Archer | 49.5% |
| Alchemist | 43.2% |
| Warlock | 42.7% |

All six classes are viable (43–56%, v1.1 rules). Guard-based classes gained under the new rule, and
Alchemist and Warlock are no longer on top. These numbers measure how well the AI plays each class as much as
the class itself. Four balance passes on card numbers brought the range down from 34–66%.

## Design problems found (explained, not silently changed)

1. **Ability strength.** Under the v1.0 rules, Transmutation and Dark Knowledge made Alchemist and Warlock the
   strongest classes, so their cards were toned down. Under the v1.1 Guard rule, faster games favour Guard
   classes and those two are now slightly below 50%. If they need a lift, reverting a few of their v1.0 card
   nerfs is the first lever.
2. **Once-per-turn abilities (assumption A2).** The brief only calls Dark Knowledge reusable. Unlimited
   Precision Shot would deal 10 unblockable damage a turn, which would dominate. Configurable via
   `uses_per_turn`.
3. **No going-second compensation (A3).** The brief specifies 5 opening cards for both players, so none was
   added. The first player wins about 55% under the v1.1 rules (faster games favour tempo). A 6th card or a
   one-time mana coin for the second player would be the usual fix.
4. **Both bearers can reach 0 HP at once** (e.g. Hellfire). That is a draw (A6). (Until v2.6 the Mage's
   Arcane Explosion could also do this; it was replaced by Arcane Spark.)

## Bugs fixed during QA

* UI test harness: four reported "no effect" attacks were false alarms. They were creature-vs-creature trades
  where both survived, which the test's state fingerprint ignored. The fingerprint now includes creature HP.
  As a precaution, creatures that are mid-attack animation or dying now ignore clicks.
* UI: overflowing text on long cards (layout reworked, long descriptions shortened).
* UI: enemy creatures showed "sleeping" during your turn; negative HP displayed at death; main menu layout.

## Incomplete / known limitations

* **Card art is emblem-based**, not painted illustrations. AI image generation wasn't available in the build
  environment. Every card has an `art` key mapped to an icon (`data/art_map.json`), so illustrations can be
  dropped in later without code changes.
* **Builds**: Windows and Linux executables and an iOS Xcode project are exported. The Android APK must be
  exported on your PC (preset included; see README). macOS and Web need a preset added in the Export dialog.
  A macOS build also needs signing for easy distribution.
* **Hard AI** looks two actions ahead within a turn. It does not plan across turns or model the opponent's hand.
* Not implemented (not requested): mulligan, collection/progression, accounts with passwords, ranked play,
  chat, spectating.
* Sounds are synthesized and functional rather than studio quality.

## Broken features

None known.
