# CLASS WARS — A Strategic Card Battler

A complete single-player fantasy card battler built with **Godot 4.3** and **GDScript**.
Pick one of six classes, build pressure with creatures and spells, use your class ability,
and bring the enemy class bearer from 30 HP to 0 before the AI does the same to you.

* 6 playable classes, each with a unique ability and 20 class cards
* Online lobby: see who's online / in a game, challenge players, secret class & deck picks, server-run matches
* Web version (any browser, including iPhone Safari) and touch controls for phones and tablets
* 130 general cards: the original 30 (in every normal deck) + 100 expansion cards for custom decks
* 250 cards total plus 14 tokens; new mechanics Flurry, Veiled, Nullify and Take Control
* AI opponent with Easy / Normal / Hard difficulty
* Deck Builder: 2 custom 50-card decks per class; with a custom deck, the computer builds its own deck to match
* Main menu, class selection, battlefield, victory/defeat screens, pause menu, rematch
* Drag-and-drop card play, targeting arrows, animations, synthesized sound and music
* 130 automated tests, an AI-vs-AI balance harness and a full UI playthrough test

## Running the game

**From the editor**
1. Install Godot **4.3** (standard build, not .NET) from <https://godotengine.org/download>.
   Godot 4.2+ should also work; 4.3 is what the project was built and tested with.
2. Open Godot → *Import* → select `project.godot` in this folder → *Import & Edit*.
3. Press **F5** (Run Project). The first import takes a few seconds.

**From the command line**
```bash
godot --path /path/to/classwars          # run the game
godot --path /path/to/classwars -e       # open in the editor
```

**Pre-built executables**: if you received `ClassWars-windows.zip` / `ClassWars-linux.zip`,
unzip and run `ClassWars.exe` (Windows) or `ClassWars.x86_64` (Linux). No install needed.
Windows may show a SmartScreen warning because the executable is unsigned
("More info" → "Run anyway").

## Online play

*Main menu → Play Online*: enter a nickname and see everyone online: who is available and who is in a game
(and against whom). Challenge anyone who isn't in a game. If they accept, you both secretly pick a class and
deck, then play with a 90-second turn timer. The server runs the rules, so nobody can cheat or see your hand.

The game needs a server on the internet. `docs/ONLINE.md` has the step-by-step guide to run one on
Railway (recommended) or Render (plus the web version, playable in any phone or desktop browser, including iPhone without a Mac).
The game connects to `wss://classwars-server-production.up.railway.app` (set in `data/online.json`;
players can't change it). For a quick local test: `godot --headless --path . res://server/server_main.tscn`,
then start the game with `CW_SERVER_URL=ws://localhost:8080`.

## Phones and tablets (Android / iPhone / iPad)

The game runs on phones and tablets in landscape. The layout scales from 16:9 laptops to 20:9 phones
and 4:3 iPads, and touch controls replace the mouse:

| Action | Touch |
|---|---|
| Play a card | Drag it onto a free slot (or double-tap it) |
| Attack | Tap a creature with a green glow, then tap an enemy |
| Read a card, creature, bearer or ability | **Press and hold** (a large readable card appears; tap anywhere to close) |
| Stop choosing a target | Tap **Cancel** |
| Deck Builder | Tap a card to add it, hold to preview, tap a row in the deck list to remove it |

### Android: build the APK on your PC (one-time setup, about 15 minutes)

The project includes a ready Android export preset (`com.classwars.game`, landscape, full screen,
icons). The APK has to be signed, which needs Google's Android tools installed once:

1. Install **Android Studio** (https://developer.android.com/studio). When it starts, let it install the
   default Android SDK. Note the SDK path it shows (on Windows usually `C:\Users\<you>\AppData\Local\Android\Sdk`).
2. Open this project in **Godot 4.3**. Go to *Editor → Editor Settings → Export → Android*. Set
   *Android SDK Path* to the path above, and *Java SDK Path* to Android Studio's bundled JDK
   (`C:\Program Files\Android\Android Studio\jbr`).
3. *Editor → Manage Export Templates → Download and Install* (4.3).
4. *Project → Export… → Android → Export Project*. In the save dialog keep **Export With Debug** ticked:
   Godot then signs the APK with a debug key it creates automatically. Save `ClassWars.apk`.
   (A release export needs your own keystore under *Keystore → Release* in the preset.)
5. Copy the APK to your phone and open it. Allow "install from unknown sources" when Android asks.

(For Google Play you would instead create your own release keystore and export an AAB with Gradle build
enabled; see Godot's "Exporting for Android" documentation.)

### iPhone / iPad: build in Xcode (needs a Mac)

`ClassWars-ios-xcode.zip` is the exported Xcode project. Apple only allows installing apps that were built
and signed on a Mac:

1. On a Mac with **Xcode**, unzip and open `ClassWars.xcodeproj`.
2. Select the *ClassWars* target → *Signing & Capabilities*. Choose your Team (a free Apple ID works for
   your own devices), and change the bundle identifier if Xcode asks (e.g. `com.yourname.classwars`).
3. Connect your iPhone, select it as the run destination and press **Run**. On the phone, trust the
   developer under *Settings → General → VPN & Device Management*.

No Mac? You can rent a cloud Mac (for example MacinCloud or AWS EC2 Mac) or borrow one. A free Apple ID
build expires after 7 days; a paid Apple Developer account ($99/year) removes that limit and allows
TestFlight / App Store distribution. To regenerate the Xcode project: *Project → Export… → iOS*
(set your real Team ID in the preset).

## How to play

| Action | Control |
|---|---|
| Play a card | Drag it from your hand onto a free battlefield slot (or double-click it) |
| Choose a target | Click a highlighted (pulsing red) creature or bearer |
| Attack | Click one of your creatures with a green glow, then click an enemy |
| Class ability | Click the ability button next to your bearer |
| Card details | Hover any card, creature or bearer (right-click also works) |
| Cancel | Right-click or Esc |
| End turn | End Turn button or Space |
| Pause / help / speed / music & sound volume | ☰ button or Esc |
| Concede (give up, counts as a defeat) | ☰ → *Concede* → confirm |

**Custom decks**: open *Deck Builder* from the main menu (or *Edit Decks* on the class screen).
Choose a class and *Deck 1* or *Deck 2*. Left-click cards to add and right-click to remove, then
*Save Deck*. Type a name and press *Rename* to rename a saved deck; no two decks can share a name. A deck has 50 cards: any of the 130 general cards plus at most 20 class cards (copies count),
up to 2 copies of a card and 1 of a Legendary. Unfinished decks save as drafts. Pick *Your deck* on the
class screen. With a custom deck, the computer builds its own custom deck for the match, which is
revealed after the match (*View Enemy Deck*). With the standard deck, the computer uses its standard deck too.
Decks are stored in Godot's user data folder (`user://decks.json`, e.g. `%APPDATA%\Godot\app_userdata\Class Wars`
on Windows).

Rules summary: 1 mana on your first turn, +1 max mana per turn (max 10), full refill each turn.
Creatures can't attack on the turn they're summoned, attack once per turn, and trade damage both ways.
Creatures can attack the enemy bearer directly unless the enemy controls a **Guard** creature; Guards must
be destroyed first; no creature can skip this, not even Marksman (only class abilities such as Precision Shot and Arcane Spark ignore Guards). Marksman creatures deal +1 damage when they attack the enemy bearer. Other creatures never block. Shields absorb damage before HP. Drawing from an empty deck causes
escalating exhaustion damage. Full rules, assumptions and architecture: `docs/DESIGN.md`.

## If the game closes unexpectedly

The game writes a log on every run. On Windows it is at
`%APPDATA%\Godot\app_userdata\Class Wars\logs\godot.log` (Linux: `~/.local/share/godot/app_userdata/Class Wars/logs/`).
Send that file along with a description of what you were doing.

## Exporting

Export presets for **Windows Desktop**, **Linux**, **Android**, **iOS** and **Web** are included
(`export_presets.cfg`). The `build/` folder has a `.gdignore` file so exports never pick up files from
earlier builds.

1. In the editor: *Editor → Manage Export Templates → Download and Install* (4.3 templates).
2. *Project → Export…* → choose a preset → *Export Project*.

Or headless:
```bash
godot --headless --path . --export-release "Windows Desktop" build/windows/ClassWars.exe
godot --headless --path . --export-release "Linux" build/linux/ClassWars.x86_64
```
The JSON card data is included through the presets' include filter (`data/*.json, data/cards/*.json`).
To add macOS or Web, add a preset in the Export dialog; no code changes are needed.

## Running the tests

**Everything at once** (Linux/macOS with `xvfb-run`; about 40 minutes, `QUICK=1` for about 20):
```bash
bash tests/run_all.sh
```
It runs the unit tests, every screen test (desktop and touch), the online tests (rules, bot matches, lobby
screen), the AI-vs-AI matrix, the **engine fuzz test** (`tests/fuzz.gd`: hundreds of random matches with
broken and illegal moves, invariant checks and replay determinism), the **screen crash test**
(`tests/crash_ui.gd`: damaged save files, rapid screen switching, window resizes, full battles), the
random-input **monkey** test and the **online stress test** (`tests/net_stress.sh`: dozens of clients sending
legal play, garbage, oversized messages and constant disconnects/reconnects). It prints PASS/FAIL per group.

Individual tests:
```bash
# Unit / rules / card / AI tests (≈1 s)
godot --headless --path . -s res://tests/run_tests.gd
# One suite only
TEST_ONLY=abilities godot --headless --path . -s res://tests/run_tests.gd
# AI-vs-AI balance and termination matrix (all 36 class pairings)
GAMES=8 DIFF_A=normal DIFF_B=normal godot --headless --path . -s res://tests/simulate.gd
# Deck builder end-to-end UI test (needs a display):
#   godot --path . -s res://tests/ui_decks.gd
# Random-input stress test on every screen (needs a display):
#   DURATION=300 godot --path . -s res://tests/monkey.gd      (BATTLE=1 for battles only, CUSTOM=1 for custom decks)
# Regression test for the accidental-quit bug:
#   godot --path . -s res://tests/ui_focus.gd
# End-to-end UI test: plays full matches through the real UI with simulated mouse input
# (needs a display; on a server use xvfb-run)
GAMES=1 PCLASS=cleric ACLASS=archer godot --path . -s res://tests/ui_playthrough.gd
```
On the first run from a fresh checkout, run `godot --headless --path . --import` once so the
class names are registered.

## Project layout

```
core/        rules engine (pure logic): state, mana, combat, effects, abilities, turns, match API
ai/          AI opponent (simulation-based) and board evaluator
data/        classes.json, cards/*.json (all card definitions), art_map.json
ui/          battle screen, menus, card/creature/bearer views, effects
scenes/      .tscn entry points (main menu, class select, battle)
autoload/    Settings (selected class/difficulty) and Sfx
assets/      icons (SVG), backgrounds, fonts, sound effects
tests/       automated tests, simulation harness, screenshot + UI playthrough tools
tools/       Python generators for icons, backgrounds, sound and docs/CARDS.md
docs/        DESIGN.md (architecture + assumptions), STATUS.md, CARDS.md
```

## Adding or changing cards

All cards live in `data/cards/<class>.json`. Each card is data only: stats, keywords, and a list of
effects built from triggers (`play`, `death`, `turn_end`, `own_ability`, …), actions (`damage`, `heal`,
`summon`, `transform`, …) and targets (`chosen`, `all_enemies`, `random_enemy`, …). The full vocabulary
is in `core/constants.gd` and `docs/DESIGN.md`. After editing, run the test suite:
`test_cards.gd` validates every card and plays each one against every legal target.
Regenerate the card list with `python3 tools/gen_card_list.py`. `tools/author_cards.py` is the
authoring script that writes the JSON files with descriptions generated from the effects. If you use
it, edit cards there; otherwise edit the JSON directly.

### Music

Original music, composed and synthesized by `tools/gen_music.py` (numpy/scipy + ffmpeg; no samples):
`assets/music/peace.ogg` (menus, class select, Deck Builder, online lobby: harp, flute and warm pads in
D major), `battle.ogg` (war drums, driving strings and horns in D minor), `battle_intense.ogg` (faster,
heavier, with choir; starts when either bearer is at 10 HP or less and stays until the end),
`victory.ogg` / `defeat.ogg` (short stingers, then the peaceful music fades back in). Tracks crossfade
(`autoload/music.gd`). Music and Sound effects volumes are separate sliders in the main menu's
*Settings* and the battle ☰ menu, saved in `user://settings.cfg`. In a browser, sound starts after the
first click or tap (browsers block audio until then).

### Card pictures

Every card has its own painted picture in `assets/card_art/<CARD_ID>.webp` (360x212). The card's sign is
shown as a small badge at the bottom centre of the picture (in hand, in the Deck Builder, in the card
details and on board creatures). Pictures are drawn by code — `tools/cardart/` (Python: cairocffi,
opencv-python, numpy). Each card's picture is described in `tools/cardart/specs.py`; regenerate with
`python3 tools/cardart/gen_card_art.py` (all cards) or `... gen_card_art.py ARC_004 MAG` (some cards;
`--sheet out.png` writes a contact sheet). A new card needs an entry in `specs.py`; a test fails if any
card has no picture. New picture files are imported by Godot as lossless by default: copy an existing
`assets/card_art/*.webp.import` file's `[params]` (lossy 0.85 + mipmaps) to keep the build small. If a
picture is missing the card falls back to its sign on a gradient.

Each class also has a picture, `assets/class_art/<class>.webp` (720x424): a nameless class figure in its
own landscape (no named heroes). It is shown on the Choose Your Class tiles and details panel, as the
round bearer portrait in battle, on the Victory/Defeat screen, in the main menu and in the online class
pick. Regenerate with `python3 tools/cardart/gen_class_art.py`.

## Credits and licenses

* Code, card design, card pictures, icons, backgrounds, sound effects and music: original to this project.
  Card pictures, icons, backgrounds and audio are generated by the scripts in `tools/`.
* Fonts: **Cinzel** (© The Cinzel Project Authors) and **Crimson Text**
  (© The Crimson Text Project Authors), both under the SIL Open Font License 1.1 — see `assets/fonts/*-OFL.txt`.
* Engine: Godot Engine (MIT license).

## Free browser version (CrazyGames)

`Project → Export → Web (CrazyGames)`, `Windows Desktop (Free)` and `Linux (Free)` build the free version into
`build/crazygames/`, `build/windows_free/` and `build/linux_free/`: the same game, single-player only (no Play Online) and without the
Deck Builder, where every class has a fixed **Offensive** and **Defensive** deck (both with all 20 class cards).
The switch is the `free_version` feature tag of that export preset (or `CW_FREE=1` when running from the editor or tests).
To change the decks, edit `tools/gen_preset_decks.py` and run `python3 tools/gen_preset_decks.py`.
Test: `CW_FREE=1 godot --path . -s tests/ui_free.gd`.
