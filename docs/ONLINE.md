# CLASS WARS — Online play

## What players see

*Main menu → **Play Online***

1. Enter a **nickname** (2–16 letters/digits; no password) and press **Connect**.
2. The lobby lists everyone online:
   - **● Available**: can be challenged.
   - **● Busy**: answering or waiting on a challenge.
   - **● In game vs <name>**: shows who is playing whom. Players in a game cannot be challenged.
3. Press **Challenge** next to an available player. They get a popup with **Accept / Decline**.
   The challenge expires after **30 seconds**.
4. After **Accept**, both players **secretly** pick a class and a deck (standard or one of their saved custom
   decks) within **60 seconds**. Neither sees the other's class until the match starts. If time runs out,
   a random class with the standard deck is chosen.
5. The match plays like single-player, with a **90-second turn timer** (the turn ends automatically).
   Use ☰ → **Resign** to give up. If a player disconnects, they have **60 seconds** to come back (the game
   reconnects automatically); otherwise the opponent wins.
6. After the match: **View Opponent's Deck** and **Back to Lobby**.

Fair play: the **server runs the rules engine**. Clients only send moves and receive what they are allowed
to know: the opponent's hand and both decks are never sent. Illegal moves are rejected by the server.

## Running the server

### On your own computer (for testing or LAN play)
```bash
godot --headless --path /path/to/classwars res://server/server_main.tscn      # listens on port 8080
```
Players can't change the server address (v2.7.3): the game always connects to the address in
`data/online.json`. For local testing, start the game with the environment variable
`CW_SERVER_URL=ws://localhost:8080` (or `ws://<your-PC-LAN-IP>:8080`).

### Cloud hosting on Railway (recommended)

**Live server:** `wss://classwars-server-production.up.railway.app` (Railway project *ClassWars*, service
*classwars-server*, deployed from GitHub `Lgopro/ClassWars`, branch `main`; every push redeploys it).
The game's default address in `data/online.json` points there.

Railway (https://railway.com) runs the server from the `Dockerfile` in the project's main folder; no extra
configuration file is needed. The Hobby plan (about $5/month, includes $5 of usage) keeps the server always
on; the Free plan works too, but the server sleeps when idle and wakes on the next connection.

**Option A: from GitHub (updates deploy automatically)**
1. Put the project on GitHub (new repository → upload the contents of `ClassWars-project.zip`).
2. Railway dashboard → **New Project → Deploy from GitHub repo** → pick the repository. Railway finds the
   `Dockerfile` and builds the server (the first build takes a few minutes).

**Option B: from your PC, without GitHub (Railway CLI)**
1. Install Node.js, then in a terminal: `npm install -g @railway/cli`
2. In the project folder: `railway login` → `railway init` (new project) → `railway up` (uploads and builds).

**Then, either way:**
3. Open the service → **Settings → Networking → Generate Domain**. You get an address like
   `classwars-production.up.railway.app`. The game address is `wss://classwars-production.up.railway.app`.
4. Keep **one** instance of the server (Settings → replicas = 1): matches live in the server's memory.
5. Put the `wss://` address in `data/online.json` (`"server"`) and re-export the game (all platforms, and Web).
6. Web version: host `build/web/` anywhere static (itch.io, GitHub Pages, Netlify, or a second Railway service).

Restarting or redeploying the server ends matches in progress (players return to the lobby).

### Free cloud hosting on Render

You need a free GitHub account and a free Render account (https://render.com).

1. **Put the project on GitHub**: create a new repository and upload the contents of the project folder
   (everything in `ClassWars-project.zip`; GitHub's "Add file → Upload files" works).
2. **Create the services**: Render dashboard → **New → Blueprint** → select the repository. Render reads
   `render.yaml` and creates:
   - `classwars-server`: the game server (Docker, free plan). The first build takes about 5 minutes.
   - `classwars-web`: the web version (static site, free).
3. **Copy the server address**: open `classwars-server` in Render. Its URL looks like
   `https://classwars-server-xxxx.onrender.com`. The game address is the same with `wss://`:
   `wss://classwars-server-xxxx.onrender.com`.
4. **Point the game at your server**: edit `data/online.json` and set `"server"` to that `wss://` address.
5. **Re-export the game** in Godot (*Project → Export…*): Windows / Linux / Android / iOS as needed, and **Web**
   into `build/web/`. Upload the changed files (`data/online.json` and `build/web/*`) to GitHub. Render redeploys
   automatically.
6. **Share**: players on any device open the `classwars-web` URL in a browser (on iPhone: Safari → Share →
   *Add to Home Screen* for a full-screen app), or use the desktop/Android/iOS builds.

Notes on the free plan:
- The server **sleeps after ~15 minutes without players**. The first connection afterwards can take up to a
  minute while it wakes up; if *Connect* fails, wait a moment and press it again. A paid instance (~$7/month)
  stays awake.
- All matches run in memory; restarting the server ends ongoing matches.

Players must run the same game version as the server: the server compares a fingerprint of the card data and
asks outdated games to update.

## Protocol (JSON over WebSocket)

| Client → server | Meaning |
|---|---|
| `hello {name, protocol, data, token}` | log in (token = resume after reconnect) |
| `challenge {to}` / `cancel_challenge` / `respond {from, accept}` | challenges |
| `pick {class, deck}` | secret pick (`deck: []` = standard deck) |
| `action {action}` | a game action (`play` / `attack` / `ability` / `end_turn`, same as `Match.perform`) |
| `resign` (sent by the *Concede* button), `ping` | |

| Server → client | Meaning |
|---|---|
| `welcome {name, token, resumed}` / `error {code, message}` | login result |
| `lobby {players:[{name, status, opponent}]}` | lobby list (status `available` / `busy` / `in_game`) |
| `challenge_in`, `challenge_out`, `challenge_closed {reason}` | challenge flow |
| `pick_start {opponent, seconds}`, `pick_waiting`, `pick_cancelled` | picking |
| `match_start` / `update {view, events, turn_left}` | redacted state (`StateCodec.to_view`); you are always seat 0 |
| `action_error`, `opponent_status {connected}`, `info` | |
| `game_over {result, reason, opponent_deck}` | `win` / `loss` / `draw`; reason `normal` / `resign` / `disconnect` |

## Tests

```bash
./tests/net_test.sh                      # server + two bots play 3 full matches over WebSocket
PORT=8091 CW_FAST_TIMERS=1 godot --headless --path . res://server/server_main.tscn &
godot --headless --path . -s res://tests/net_rules.gd     # 27 lobby/match rule checks
# UI test (needs a display): server on 8092 + a bot named UIBot, then
godot --path . -s res://tests/ui_online.gd
```
