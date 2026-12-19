# Buckshot Roulette — 12 Player Mod

> [!WARNING]
> **Work in Progress (Unfinished Mod):** This mod is still unfinished and actively in development. You may encounter visual quirks, sync edge cases, or bugs during large matches.
>
> **Bug Reports:** Please send all bug reports to Telegram: **[@nimbusoverhead](https://t.me/nimbusoverhead)**
>
> **Credits:** Made with **Gemini 4 Carbon**.

---

## Requirements

- **Game:** *Buckshot Roulette* **v2.2.0.6** (Steam, Windows 64-bit, Godot `4.1.1`).
- **OS:** Windows 10 / 11 with built-in PowerShell (**no Python or external dependencies required** to install and play).
  - *Python 3 is only needed if you edit scripts in `src/` and want to rebuild `more_players_12p.pck`.*
- **Multiplayer:** For online Steam lobbies, **every human player in the lobby must have this mod installed** (the lobby checks game version as `v2.2.0.6+12P`).
- **Solo vs. Bots:** Only you need the mod installed — you can create a lobby alone, fill it with AI bots, and play 2–12 player matches offline or online.

---

## How to Download & Install

1. **Download the mod:**
   - Click the green **`<> Code`** button on this page and choose **Download ZIP** (or clone this repository with `git clone`).
2. **Extract into your game folder:**
   - Extract the downloaded folder into your Steam *Buckshot Roulette* folder so that it sits right next to `Buckshot Roulette_windows\`:
     ```text
     C:\Program Files (x86)\Steam\steamapps\common\Buckshot Roulette\Buckshot-roulette-12-player-mod\
     ```
   - *(Alternatively, you can copy all files from this repository directly into `...\Buckshot Roulette\Buckshot Roulette_windows\` next to `Buckshot Roulette.exe`.)*
3. **Close *Buckshot Roulette*** if it is currently running.
4. **Run `Install_Mod.bat`:**
   - Double-click **`Install_Mod.bat`**.
   - The script automatically creates a clean backup (`Buckshot Roulette.exe.bak`), installs `mods\more_players_12p.pck`, and embeds the mod scripts into `Buckshot Roulette.exe`.
5. **Launch the game** normally via Steam!

### How to Uninstall (Restore Vanilla Game)

- Close *Buckshot Roulette* and double-click **`Uninstall_Mod.bat`**.
- This removes `mods\more_players_12p.pck` and restores your original `Buckshot Roulette.exe` from `Buckshot Roulette.exe.bak`.
- *(You can also restore the vanilla executable anytime via Steam → Right-click Buckshot Roulette → Properties → Installed Files → Verify integrity of game files.)*

---

## Screenshots

| 12-Player Circular Arena & Per-Player Desk Zones | Shotgun Aiming + Opponent HP X-Ray Highlight |
| :---: | :---: |
| ![12-Player Arena](screenshots/03_12p_table_arena.png) | ![Shotgun Aim HP Highlight](screenshots/04_shotgun_aim_hp_xray.png) |

| God's Contract (`GrabSpook` Reveal Animation) | 12-Shell Extended Loader Belt (6 Live + 6 Blank) |
| :---: | :---: |
| ![God's Contract Reveal](screenshots/05_god_contract_spook.png) | ![12-Shell Loader Belt](screenshots/06_12_shells_belt.png) |

| 12-Player Lobby with AI Bots | New Multiplayer Settings (`CUSTOMIZE MATCH`) |
| :---: | :---: |
| ![12-Player Lobby](screenshots/01_lobby_12_players.png) | ![Match Customization Settings](screenshots/02_match_settings.png) |

| Center-Table Ejected Shell Showcase & Status Badges |
| :---: |
| ![Center-Table Ejected Shell](screenshots/07_shell_ejection_showcase.png) |

---

## Mod Description & Features

This mod expands *Buckshot Roulette*'s 4-player multiplayer mode to support up to **12 players**, adds **AI bots**, raises the shotgun shell cap to **12**, introduces a brand-new **God's Contract** item, and adds several quality-of-life, visual, and rule-customization upgrades.

### Core Gameplay & Arena Expansion

- **Up to 12 Players (`MAX_PLAYERS = 12`):**
  - Dynamically arranges 2–12 seats in a circle around an expanded tabletop with wider radial spacing so player desks never overlap.
  - Clones physical 3D vertical CRT health monitors and magnetic item-remover claws for every seat.
  - Expands room walls and removes inner decorative ceiling lamps and corner props (`theater light`, `device combinator`, carts, speakers, hanging wires, etc.) that otherwise blocked outer-seat cameras in large games.
  - Raises the flat round-start HP/round displays and `"health counter"` camera socket above the tabletop surface so the bootup HP animation renders cleanly on all 12 seats (including diagonal seats where the vanilla 4-player table mesh has no pit cutout).
  - Expands the Lobby UI and `ESC` pause menu into a 2-column 12-player layout, adds shortest-arc centerpiece rotation, cyclic Jammer targeting across Left/Forward/Right sectors, and increases the P2P `PACKET_READ_LIMIT` to `64`.
- **Playable AI Bots (Solo Offline & Mixed Online Lobbies):**
  - Host can add, fill, or remove AI bots directly in the lobby — synced to all human peers over P2P.
  - Supports offline solo play (creates a local lobby automatically when playing alone).
  - Bots autonomously grab items from the briefcase, use tactical items (Magnifying Glass, Inverter, Beer, Cigarettes, Jammer, Adrenaline, etc.), steal God's Contract, and obey all match protection rules.
- **Up to 12 Shells (`MAX_SHELLS = 12`):**
  - Raises the maximum shell capacity from 8/10 up to **12 shells** across both random rounds and custom matches.
  - Dynamically extends the 3D `ShellLoader` belt with extra cloned segments to display all 12 physical shells.
  - Adds 9–12 shell random sequence batches and extends Burner Phone voice/text callouts up to the 12th shell.
- **New Item — God's Contract (`ITEM_ID = 11`):**
  - Uses the bloodstained release form signed **`GOD`** from the game assets (`release form bloody god.png`).
  - **Singleplayer Reveal Animation:** Whenever you pull God's Contract from the item box — or steal it from another player with Adrenaline — the original singleplayer `GrabSpook` reveal plays (room music cuts silent, pitched-down `god.ogg` drone plays, the contract flies close to your face and twitches). Instead of going back into the box, it settles into your hand and lets you choose any free slot on your desk to place it.
  - **Passive Death Revival & Target Immunity:** If God's Contract is sitting on your desk when you take lethal damage, it automatically burns, revives you with `1` charge, and grants shotgun target immunity for a configurable number of turns (other players can still use **Jammer** on you).
  - **Manual Use & Stealing:** Clicking your own placed contract manually consumes/destroys it with no effect. Stealing an opponent's contract via Adrenaline places it onto your chosen free desk slot without consuming it.

### Controls, Aiming & Visual Improvements

- **Exact Diagonal Shotgun Aiming (`1°–179°`):**
  - First-person shotgun, third-person character/hands, camera, and muzzle smoke smoothly rotate to the exact real angle of diagonal targets instead of snapping only to `0°`, `90°`, or `180°`.
- **Lower Aiming Sensitivity:**
  - Wider center deadzone, softer panning curve, and reduced free-look sensitivity while holding the shotgun so selecting specific targets in a 12-player ring is smooth and accurate.
- **Per-Player 3D Desk Zones:**
  - Each seat receives a clearly framed `2x2 + 2x2` industrial desk pad with colored borders and an owner name stencil so it is immediately clear which items belong to whom.
- **Opponent HP Highlight When Aiming:**
  - Picking up the shotgun makes opponent monitor HP bolts shine through tabletop props (`no_depth_test`) and displays a floating HP indicator row above live opponents.
- **Visible Center-Table Ejected Shell Showcase:**
  - Ejected shells are subtly highlighted and arc visibly over the center of the table (`[ EJECTED: LIVE / BLANK ]`) with toned-down non-glaring brightness so all 12 players can clearly see every spent shell.

---

## New Multiplayer Settings Added

Inside **`CUSTOMIZE MATCH`** (and the Multiplayer Lobby), the host has access to new settings synchronized to all connected players:

1. **Shell Load Capacity (Up to 12 Shells):**
   - Configure live + blank shell counts per sequence up to **12 total shells**.
2. **Max Consecutive Shots on Same Target (`OFF` / `1–10`, default `OFF`):**
   - Prevents shooting the same opponent more than `N` times in a row (displays `[PROTECTED K/K]` on the target's nametag and locks targeting).
   - Blank shots aimed at an opponent **count** toward the streak.
   - Shooting **yourself with a blank** does **not** count and does **not** reset the active opponent streak.
   - Shooting any **other opponent** resets the streak. Automatically yields if no other targetable opponent is alive.
3. **God's Contract Toggle & Immunity Turns (`OFF` or `0–15` turns, default `ON`, `5` turns):**
   - Turn God's Contract spawning on or off and adjust how many turns of shotgun target immunity a revived player receives (shows `[IMMUNE: N]` on nametag).
4. **Lobby Bot Controls:**
   - **`+ ADD BOT`**, **`FILL BOTS`**, and **`REMOVE BOTS`** buttons directly in the lobby UI for the host.

---

## Rebuilding from Source (Optional — For Modders)

All 38 modified/added GDScript source files live in [`src/`](src/). If you modify any `.gd` script:

```powershell
python build_mod_pck.py
.\Install_Mod.bat
```

See [`HANDOFF_NOTES.md`](HANDOFF_NOTES.md) for technical architecture details, Godot 4.1.1 PCK layout notes, and headless testing instructions.
