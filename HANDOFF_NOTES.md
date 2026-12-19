# HANDOFF NOTES FOR NEXT AI — Buckshot Roulette 12-Player + Bots + God's Contract Mod

## 1. Project & Build Architecture
- **Target Game:** *Buckshot Roulette* `v2.2.0.6` (Steam, Windows x64), built on **Godot 4.1.1 custom build** (`Pack format 2`, unencrypted embedded PCK at `pck_start = 57826816`, `file_base = 58282384`).
- **Clean Vanilla Backup (NEVER overwrite!):**
  `c:\Program Files (x86)\Steam\steamapps\common\Buckshot Roulette\Buckshot Roulette_windows\Buckshot Roulette.exe.bak` (`796,325,472` bytes).
- **Mod Source Directory (38 GDScript files):**
  `c:\Program Files (x86)\Steam\steamapps\common\Buckshot Roulette\MorePlayersMod_12P\src\`
- **Dual-Layer Loading Mechanism:**
  1. `build_mod_pck.py` packs all `.gd` scripts under `MorePlayersMod_12P\src\` into `MorePlayersMod_12P\more_players_12p.pck`.
  2. `patcher.ps1 -Action install`:
     - Copies `more_players_12p.pck` to `Buckshot Roulette_windows\mods\more_players_12p.pck`.
     - If `Buckshot Roulette.exe` is NOT currently running/locked, restores `.exe` from `.exe.bak` and patches the 35 existing vanilla script entries directly inside the embedded PCK at the end of `Buckshot Roulette.exe`.
     - If `Buckshot Roulette.exe` IS running/locked (and `.exe.bak` already exists), `patcher.ps1` updates `mods\more_players_12p.pck` without failing; `GlobalVariables._init()` calls `ProjectSettings.load_resource_pack(".../mods/more_players_12p.pck", true)` on next game launch!
     - **Important nuance:** Because `GlobalVariables.gd` is the very first autoload singleton, it loads BEFORE `GlobalVariables._init()` loads `mods/more_players_12p.pck`. Therefore, if you add new fields/methods to `GlobalVariables.gd` itself while the user has the game open, either wait for the game to close so `patcher.ps1` updates `.exe`, OR store new cross-scene state in `Engine.set_meta(...)` / standalone `RefCounted` helpers (`MP_BotHelper.gd`, `MP_DeskVisualsHelper.gd`, `MP_GodContractHelper.gd`) which load *after* `load_resource_pack`.
- **Friends Deliverable Archive:**
  `c:\Program Files (x86)\Steam\steamapps\common\Buckshot Roulette\MorePlayersMod_12P_ForFriends.zip`
  Contains `more_players_12p.pck`, `patcher.ps1`, `Install_Mod.bat`, `Uninstall_Mod.bat`, `README.txt`, `README.md` (zero Python dependency for end users).

## 2. How to Test Headlessly in Godot 4.1.1
- `Buckshot Roulette.exe` is a Windows GUI-subsystem binary, so in PowerShell use `Start-Process ... -ArgumentList @("--headless", "--script", $gdPath) -RedirectStandardError $errFile -Wait` and write test output via `FileAccess.open(..., WRITE)` or `printerr(...)` (GUI C `stdout` buffers `<4KB` unless flushed).
- **Important `--script` quirk:** A custom `SceneTree` script passed via `--script` is parsed BEFORE autoload singletons (`GlobalVariables`, `GlobalSteam`) register. Inside custom test scripts (`extends SceneTree`), access `root.get_node("GlobalVariables")` dynamically and use `load(...)` at runtime rather than `preload(...)` or static class type annotations (`: MP_UserInstanceProperties`) so parse-time resolution doesn't fail.
- Extracted reference vanilla scripts & binary `.scn` parsers live in:
  `C:\Users\Admin\.gemini\antigravity\brain\9af4905b-9f03-43b7-bc13-dbc98cdda06e\scratch\` (`extracted\`, `scenes\`, `parse_scn.py`, `verify_all_8_features.gd`, `verify_bots_match.gd`).

## 3. All Features Implemented So Far (38 Scripts)
1. **Up to 12 Players (`MAX_PLAYERS = 12`):**
   - Circular seating trigonometry in `GlobalVariables.gd` (`GetRadialOffset(slots) = (6.85 / tan(PI / slots)) - 6.05` for `slots > 4`; `socket 0..11` angles `-360 * s / slots`).
   - Expanded tabletop, cloned vertical CRT monitors (`health counter parent1`), cloned magnetic item-remover claws (`MP_ItemRemover_Main.gd`), shortest-arc centerpiece rotation (`MP_CenterPiece.gd`), 2-column 12-slot Lobby UI (`MP_LobbyUI.gd`) and `ESC` pause menu (`MP_IngameLobbyUI.gd`), cyclic Jammer target selector within Left/Forward/Right sectors (`MP_Jammer.gd`), and `PACKET_READ_LIMIT = 64`.
2. **Playable AI Bots (Solo Offline & Mixed Online Steam Lobbies):**
   - `MP_BotHelper.gd` stores bots with negative IDs (`-1001, -1002, ...`, `[BOT] RAM`, `[BOT] CROM`, etc.) in `Engine.get_meta("mp12_bot_state")`.
   - Host lobby buttons `+ ДОБАВИТЬ БОТА`, `ЗАПОЛНИТЬ БОТАМИ (N)`, `УБРАТЬ БОТОВ [K]` in `MP_LobbyUI.gd` + P2P sync packet `91` (`"sync bots"`), offline fallback `LOBBY_ID = -999` when Steam is offline.
   - Full Bot AI in `MP_ItemManager.gd` (`Bot_GrabItemsRoutine`) and `MP_RoundManager.gd` (`ScheduleBotTurn` / `RunBotTurnRoutine`), driving host-verified packets (`17, 19, 22, 24, 10, 15, 12`).
3. **Exact Diagonal Shotgun Aiming (`1°..179°`) & Lower Aiming Sensitivity:**
   - `MP_ShotgunInteraction.gd` (`process_priority = 50`): on `>4P` tables when `target != self`, plays `"user shoot forward"` (FP) / `"user shoot forward thirdperson"` (TP) while smoothly rotating `localparent_shotgun` around `AIM_PIVOT_LOCAL = Vector3(14.19, 0, 0)`, `camera secondary parent` around world/instance `Vector3.UP`, and `user third person view` around `AIM_PIVOT_TP_LOCAL = Vector3(14.8, 0, 0)` to `exact_yaw - 90.0` (plus rotated `SmokeParticles`).
   - `MP_CameraManager.gd` (`UpdateWideArenaPanning`) uses wider center deadzone `[0.34..0.66]`, `pow(..., 1.55)` curve, `max_yaw = 35°`, `pan_speed = 3.8`; `MP_UserCameraLook.gd` scales free-look sensitivity by `0.62x` while holding shotgun.
4. **Max Shells Increased to 12 (`MAX_SHELLS = 12`):**
   - `MP_ShellLoader.gd` dynamically clones 2 extra belt segments (`sequence segment_ext_10..11`) onto `sequence segment0` and centers `holder_parent.position.x`.
   - `MP_MatchCustomization.gd` allows `lives + blanks <= 12`; `MP_GameStateManager.gd` adds 9..12-shell random batches and lifts Burner Phone index cap to `12`; `MP_BurnerPhone.gd` localizes 8th..12th shell strings.
5. **Max Consecutive Shots on Same Target (`active_max_consecutive_shots`, `OFF / 1..10`):**
   - Configurable in `CUSTOMIZE MATCH` (`MP_MatchCustomization.gd`), synced via Packet 34 & Packet 6.
   - `MP_GameStateManager.gd` (`RecordShotForTargetStreak`, `IsTargetProtectedFromConsecutiveShots`): blank/live shots into an opponent count; self-blank does NOT count and does NOT reset the streak; shooting another opponent (or self-live) switches/resets the streak. Safeguarded if `other_targetable_opponents == 0`. Enforced in `MP_HoverPan.gd`, `MP_PacketVerification.gd`, `MP_UserStateManager.gd` (`[ЗАЩИТА K/K]`), and Bot AI.
6. **Per-Player 3D Desk Trays & Fixed Bootup Flat HP Screen + Removed Obstructing Lamps:**
   - `MP_DeskVisualsHelper.gd` builds `2x2 + 2x2` industrial desk pads, outer borders, slot dividers, black screen cavity, and owner stencil label for each seat when `total_slots > 4`.
   - **Flat HP Screen Fix (Latest):** Because `tabletop main parent_001` only has 4 physical pit cutouts (`0°, 90°, 180°, 270°`) at `y = +0.124`, diagonal seats previously buried the `y = -0.29` flat bootup HP display under solid tabletop. Fixed by lifting `hb0`/`hb_clone` (`MP_UserInstanceHandler.gd`), `health indicator ui parent` / `round indicator` / `ui_parent_winner` (`MP_HealthCounter.gd`), and the `"health counter"` camera socket (`MP_CameraManager.gd`) by `+0.43` on `Y` when `total_slots > 4`, over a pitch-black screen well (`y = 0.128`).
   - **Obstructing Lamps/Props Fix (Latest):** In `MP_UserInstanceHandler.gd` (`ConfigureExpandedArena`), increased `room_scale = (14.2 + radial_offset) / 10.2` (scaling `dancers parent` too), counter-scaled `tabletop lower wood frame` by `table_scale / room_scale`, and hid all inner decorative lamps/props (`theater light top parent`, `theater light top parent_001`, `device combinator`, `device voltmeter`, `power supply cart`, `speaker tall`, `wires`, etc.) that previously clipped into outer player cameras.
   - **Verification Status:** Rebuilt `more_players_12p.pck` (`396,336` bytes, 38 scripts), patched `Buckshot Roulette.exe`, repackaged `MorePlayersMod_12P_ForFriends.zip`, and passed all 29/29 headless assertions in `verify_all_8_features.gd` with 0 `SCRIPT ERROR`s.
7. **Opponent HP Highlight on Shotgun Pickup & Toned-Down Shell Ejection Showcase:**
   - `MP_HealthCounter.gd`: while local viewer holds shotgun (`!is_shooting`), enables X-ray `no_depth_test` on opponent monitor charges AND shows a billboarded `mp_health counter charge1.png` row at `Vector3(12.85, 4.95, 0)`.
   - `MP_ShellEjection.gd`: highlights local ejected shell + arcs a visible 3D shell over table center `(0, 1.85, 0)` with `[ ГИЛЬЗА: БОЕВОЙ / ХОЛОСТОЙ ]`. **Latest fix:** switched from bright `UNSHADED` + `OmniLight3D` energy `2.8` to subtle shaded `roughness = 0.78`, `emission_energy_multiplier = 0.16..0.18`, and `light_energy = 0.22..0.26` to prevent HDR bloom glare.
8. **New Item — God's Contract (`ITEM_ID_GOD_CONTRACT = 11`, `MP_GodContractHelper.gd`):**
   - Uses `res://misc/release form bloody god.png` (`1000x1294` bloodstained contract signed `GOD` — note: do NOT load `release form patched2.glb`, which is an unused Godot 4.3 format v6 asset incompatible with Godot 4.1.1; our procedural `BoxMesh` + `QuadMesh` wrapper around `mp_item_cigarettes.tscn` works 100% natively).
   - **Singleplayer `GrabSpook` Reveal + Free-Slot Placement (Latest):** Both when pulling God's Contract from the item briefcase (`MP_ItemManager.GrabItem`) AND when stealing it via Adrenaline (`MP_ItemInteraction.BeginStolenContractPlacement_FirstPerson`), `GodContractHelper.play_spook_reveal_and_hold` plays the exact singleplayer `GrabSpook` reveal (cuts room music via `SnapVolume(false)`, plays `res://audio/god.ogg` at `pitch_scale = 0.30, volume_db = 5.01`, raises the contract up to fill ~82% of the briefcase camera view, performs the iconic 0.05s twitch/jolt, holds ~1.85s, stops `god.ogg` and fades music back in) — then instead of returning it to the box, settles it to the held-above-desk pose (`scale = 1.0`, colliders temporarily disabled) and enables free desk grid slots so the player chooses where to place it (Adrenaline steal syncs chosen slot via packets `92`/`93` in `MP_PacketVerification.gd`, `MP_UserInstanceProperties.gd`, and `MP_ItemInteraction.gd`).
   - Passive trigger in `MP_ShotgunInteraction.ShootingOutcome()` when bearer's `health_current` drops to `0`: consumes contract, sets `health_current = 1` (triggering defibrillator revival and preventing premature round win in `CheckIfShooterEndingTurnAfterShot` / `CheckIfUserHasWon`), and grants `active_god_contract_immunity_turns` (default `5`, configurable `0..15` + toggleable in `CUSTOMIZE MATCH`) turns of shotgun target immunity (`[ИММУНИТЕТ: N]`). Jammer still works on immune players. Manual use on your own placed contract burns/destroys it.
