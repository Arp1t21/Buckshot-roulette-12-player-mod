extends RefCounted

const BOT_NAME_POOL = ["RAM", "CROM", "BIT", "VOLT", "HEX", "FLUX", "KILO", "VEX", "ZED", "AXON", "CORE"]

static func _state() -> Dictionary:
	if not Engine.has_meta("mp12_bot_state"):
		Engine.set_meta("mp12_bot_state", {"bots": [], "seq": 1})
	return Engine.get_meta("mp12_bot_state")

static func get_bots() -> Array:
	return _state()["bots"]

static func clear_bots() -> void:
	var st = _state()
	st["bots"].clear()
	st["seq"] = 1

static func make_next_bot() -> Dictionary:
	var st = _state()
	var bots : Array = st["bots"]
	var used = {}
	for b in bots:
		used[str(b.get("steam_name", ""))] = true
	var chosen = ""
	for candidate in BOT_NAME_POOL:
		var full = "[BOT] " + candidate
		if not used.has(full):
			chosen = full
			break
	var seq : int = int(st["seq"])
	if chosen == "":
		chosen = "[BOT] UNIT " + str(seq)
	var bot_id = -(1000 + seq)
	st["seq"] = seq + 1
	return {"steam_id": bot_id, "steam_name": chosen}

static func is_bot_id(uid : int) -> bool:
	return uid < -1

static func resolve_name(uid : int, fallback : String = "") -> String:
	if uid == -1 or uid == 0:
		return fallback if fallback != "" else "N/A"
	if is_bot_id(uid):
		for b in get_bots():
			if int(b.get("steam_id", 0)) == uid:
				return str(b.get("steam_name", "BOT"))
		for m in GlobalSteam.LOBBY_MEMBERS:
			if int(m.get("steam_id", 0)) == uid:
				return str(m.get("steam_name", "BOT"))
		return fallback if fallback != "" else ("BOT #" + str(absi(uid) - 1000))
	var persona = Steam.getFriendPersonaName(uid)
	if persona != "":
		return persona
	for m in GlobalSteam.LOBBY_MEMBERS:
		if int(m.get("steam_id", 0)) == uid && str(m.get("steam_name", "")) != "":
			return str(m.get("steam_name"))
	return fallback if fallback != "" else "GAMBLER"
