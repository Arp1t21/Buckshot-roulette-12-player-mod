======================================================================
  BUCKSHOT ROULETTE — 12 PLAYER MOD (UP TO 12 PLAYERS + AI BOTS)
  Target Version: Buckshot Roulette v2.2.0.6 (Steam, Windows x64)
======================================================================

NOTICE / WORK IN PROGRESS:
  This mod is UNFINISHED (Work in Progress). Bugs and rough edges may occur.
  Bug reports: please contact @nimbusoverhead on Telegram (https://t.me/nimbusoverhead)
  Credits: Made with Gemini 4 Carbon.

======================================================================
1. REQUIREMENTS
======================================================================
- Buckshot Roulette v2.2.0.6 (Steam, Windows 64-bit, Godot 4.1.1).
- Windows 10 / 11 (uses built-in PowerShell; NO Python required to install/play).
- Online Steam multiplayer: ALL human players in the lobby must install this mod
  (lobby checks version as v2.2.0.6+12P).
- Solo play with AI bots: only you need the mod installed — you can create a
  lobby alone, fill it with bots, and play 2-12 player matches.

======================================================================
2. HOW TO DOWNLOAD & INSTALL
======================================================================
1. Download the mod folder (Code -> Download ZIP on GitHub or extract the archive).
2. Place the extracted folder inside your Buckshot Roulette Steam directory:
     C:\Program Files (x86)\Steam\steamapps\common\Buckshot Roulette\
   (Or copy all mod files directly next to Buckshot Roulette.exe inside
    Buckshot Roulette_windows\.)
3. Close Buckshot Roulette if it is running.
4. Double-click Install_Mod.bat.
   The installer backs up the original game to Buckshot Roulette.exe.bak,
   copies more_players_12p.pck to mods\, and patches Buckshot Roulette.exe.
5. Launch Buckshot Roulette normally through Steam!

HOW TO UNINSTALL:
- Close the game and run Uninstall_Mod.bat to restore the original
  Buckshot Roulette.exe from Buckshot Roulette.exe.bak (or verify game
  files in Steam).

======================================================================
3. MOD DESCRIPTION & FEATURES
======================================================================
- UP TO 12 PLAYERS IN MULTIPLAYER (MAX_PLAYERS = 12):
  Circular 2-12 seat arena with expanded tabletop, cloned 3D CRT health
  monitors, cloned item-remover claws, raised flat bootup HP displays on
  all seats, obstructing decorative lamps/props removed, 2-column 12-slot
  lobby and ESC pause UI, cyclic Jammer target selector, and raised P2P
  packet limit (PACKET_READ_LIMIT = 64).

- PLAYABLE AI BOTS (SOLO OFFLINE & MIXED ONLINE LOBBIES):
  Lobby buttons (+ ADD BOT, FILL BOTS, REMOVE BOTS) synced over P2P,
  offline solo lobby support, and full bot AI for grabbing items, using
  items, stealing God's Contract, and shooting targets.

- UP TO 12 SHELLS (MAX_SHELLS = 12):
  3D ShellLoader extended to 12 shells, 9-12 shell random batches, and
  Burner Phone callouts extended up to the 12th shell.

- NEW ITEM: GOD'S CONTRACT (SIGNED "GOD"):
  * Uses the bloody contract signed GOD from the game assets.
  * When pulled from the item box or stolen with Adrenaline, plays the
    original singleplayer GrabSpook reveal animation (music cuts out,
    pitched-down god.ogg drone, close-up face view & creepy twitch), then
    stays in your hand instead of returning to the box so you can place it
    on any free desk slot.
  * If on your desk when you die, automatically burns, revives you to 1 HP,
    and grants shotgun target immunity for N turns (Jammer still works).
  * Clicking your own placed contract manually burns/destroys it.
  * Stealing with Adrenaline places it onto your chosen free desk slot
    without consuming it.

- EXACT DIAGONAL AIMING (1..179 DEG) & LOWER AIM SENSITIVITY:
  Shotgun, hands, camera, and smoke rotate to the exact angle of diagonal
  opponents, with softer camera panning and wider deadzone while aiming.

- VISUAL & READABILITY IMPROVEMENTS:
  * Per-player 3D desk pads (2x2 + 2x2) with borders and owner labels.
  * Opponent HP X-ray highlight on monitors + floating charge row while
    holding the shotgun.
  * Center-table 3D ejected shell showcase ([ EJECTED: LIVE / BLANK ])
    with toned-down non-glaring brightness.

======================================================================
4. NEW MULTIPLAYER SETTINGS (CUSTOMIZE MATCH & LOBBY)
======================================================================
- Max Shells per Load: customizable up to 12 total shells (lives + blanks).
- Max Consecutive Shots on Same Target: OFF or 1..10 (default OFF).
  Opponent blanks count; self-blanks do not count and do not reset streak;
  switching opponents resets streak.
- God's Contract Toggle & Immunity Duration: OFF or 0..15 turns (default
  ON, 5 turns).
- Lobby Bot Controls: + ADD BOT, FILL BOTS, REMOVE BOTS.
