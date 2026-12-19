# Buckshot Roulette — 12 Player Mod (v0.1)

> [!WARNING]
> **Mod Version: `v0.1` (Work in Progress)** — This mod is still unfinished, so bugs and rough edges may happen.
>
> **Bug Reports:** Telegram **[@nimbusoverhead](https://t.me/nimbusoverhead)**  
> **Credits:** Made with **Gemini 4 Carbon**.

---

## Requirements

- **Buckshot Roulette** (`v2.2.0.6`, Steam, Windows).
- For online multiplayer, every friend in the lobby needs this mod installed. *(If you are playing solo with AI bots, only you need it.)*

---

## How to Download & Install

1. Click **`<> Code` → `Download ZIP`** on this page and extract the folder into your *Buckshot Roulette* game folder (right next to `Buckshot Roulette_windows\`).  
   *(Or drop the files directly inside `Buckshot Roulette_windows\` next to `Buckshot Roulette.exe`.)*
2. Close *Buckshot Roulette* if it is running.
3. Double-click **`Install_Mod.bat`** (it automatically backs up your original game).
4. Launch *Buckshot Roulette* through Steam as usual!

**How to Uninstall:** Close the game and double-click **`Uninstall_Mod.bat`** to restore the original game.

---

## Screenshots

| 12-Player Table & Framed Item Zones | Aiming Shotgun + Enemy HP Highlight |
| :---: | :---: |
| ![12-Player Arena](screenshots/03_12p_table_arena.png) | ![Shotgun Aim HP Highlight](screenshots/04_shotgun_aim_hp_xray.png) |

| God's Contract Reveal Animation | 12-Shell Belt (6 Live + 6 Blank) |
| :---: | :---: |
| ![God's Contract Reveal](screenshots/05_god_contract_spook.png) | ![12-Shell Loader Belt](screenshots/06_12_shells_belt.png) |

| 12-Player Lobby with AI Bots | New Match Settings (`CUSTOMIZE MATCH`) |
| :---: | :---: |
| ![12-Player Lobby](screenshots/01_lobby_12_players.png) | ![Match Customization Settings](screenshots/02_match_settings.png) |

| Center-Table Ejected Shell Display |
| :---: |
| ![Center-Table Ejected Shell](screenshots/07_shell_ejection_showcase.png) |

---

## What This Mod Changes

- **Up to 12 Players in Multiplayer:** Play with 2–12 players around a bigger circular table, with individual health monitors and framed item zones so it's clear whose items belong to whom.
- **AI Bots:** Add, fill, or remove bots right in the lobby — play solo against bots or mix friends and bots together.
- **Up to 12 Shells:** Load up to 12 shells into the shotgun, including a 12-shell belt and Burner Phone callouts up to 12.
- **New Item — God's Contract:**
  - The bloody release form signed **`GOD`**.
  - When pulled from the item box (or stolen with Adrenaline), it plays the creepy close-up reveal animation from singleplayer, then lets you place it in any free slot on your desk.
  - If you die while it is on your desk, it automatically burns, revives you at `1` HP, and gives you shooting immunity for several turns (**Jammer** still works on you).
  - Clicking your own contract on the desk manually destroys it.
- **Better Aiming & Visibility:**
  - Accurate shotgun aiming toward diagonal players instead of snapping only to left, forward, or right.
  - Lower, smoother camera sensitivity while picking a target.
  - Enemy HP bolts light up through items on the table when you pick up the shotgun.
  - Ejected shells appear over the center of the table so all 12 players can see whether it was live or blank.
  - Removed decorative lamps blocking outer-seat cameras and fixed the round-start HP screen on all seats.

### New Multiplayer Settings (`CUSTOMIZE MATCH` & Lobby)

- **Shell Count up to 12:** Set live and blank shells up to 12 total per load.
- **Target Shot Limit (`OFF` or `1–10`):** Prevents shooting the same opponent more than a chosen number of times in a row.
- **God's Contract (`ON/OFF` & `0–15` turns):** Toggle the item on/off and set how many turns of shooting immunity it grants after revival (default: `5`).
- **Lobby Bot Controls:** **`+ ADD BOT`**, **`FILL BOTS`**, and **`CLEAR BOTS`** buttons for the host.

---

<details>
<summary><b>More Details (Exact Rules & Info for Modders)</b></summary>

### Exact Rules
- **Target Shot Limit:**
  - Shooting an opponent with either a live or a blank shell counts toward the streak on that player.
  - Shooting **yourself with a blank** does **not** count and does **not** reset the active streak on an opponent.
  - Shooting any **other opponent** resets the streak.
  - If no other shootable opponent is left alive, the limit automatically lifts so the round can continue.
- **God's Contract:**
  - Stealing an opponent's God's Contract with Adrenaline does **not** use or burn it — it plays the reveal animation and lets you put it onto any free slot on your own desk.
  - Immunity protects you from being targeted by the shotgun for the configured number of turns, while **Jammer** can still be used on you.
- **Lobby Version Check:** All human players in an online lobby must run matching mod version (`v2.2.0.6+12P-v0.1`).

### For Modders (Rebuilding from Source)
- All modified/added GDScript files are inside [`src/`](src/).
- If you edit any scripts, rebuild the pack with Python 3 (`python build_mod_pck.py`) and run `Install_Mod.bat`.
- Technical architecture notes are documented in [`HANDOFF_NOTES.md`](HANDOFF_NOTES.md).

</details>
