extends RefCounted

const ZONES = ["Inner", "Outer", "Fringe"]
const TIERS = ["Common", "MidTier", "Exotic"]
const EVENTS = ["Customs Shake-Down", "Merchant Strike", "Market Glut", "Lost Cargo", "Pirate Ambush", "Engine Malfunction", "Crew Mutiny"]
const FARES = ["same zone fare", "adjacent zone fare", "two zone fare"]
const DURATIONS = ["same zone duration", "adjacent zone duration", "two zone duration"]

var ports: Array
var items: Dictionary
var rules := {}
var rng := RandomNumberGenerator.new()
var port := -1
var credits := 0
var capacity := 30
var cargo := {}
var prices := {}
var stock := []
var jumps := 0
var news := ""
var report := ""
var save_path := "user://voyage.json"

func _init():
	var catalog = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	ports = catalog.ports
	items = catalog.items
	for setting in JSON.parse_string(FileAccess.get_file_as_string("res://mechanics.json")).values:
		rules[setting.name] = setting.value

func start():
	port = rng.randi_range(0, 3)
	credits = int(rules["starting credits"])
	capacity = int(rules["cargo capacity"])
	jumps = 0
	cargo.clear()
	news = ""
	report = ""
	refresh_prices()
	stock_visit()

func cargo_load() -> int:
	var units := 0
	for qty in cargo.values():
		units += int(qty)
	return units

func difference(to: int) -> int:
	return absi(int(ports[port].zone) - int(ports[to].zone))

func fare(to: int) -> int:
	return 0 if port == to else int(rules[FARES[difference(to)]])

func duration(to: int) -> float:
	return rules[DURATIONS[difference(to)]]

func markup(id: String, zone: int) -> float:
	return rules[TIERS[int(items[id].rarity)] + " " + ZONES[zone]]

func refresh_prices():
	for place in ports:
		var quotes := {}
		for id in items:
			var variance: float = rules["price variance"]
			var multiplier := 1.0 + markup(id, place.zone) + rng.randf_range(-variance, variance)
			quotes[id] = maxi(int(rules["minimum price"]), int(items[id].base * multiplier))
		prices[place.id] = quotes
	jumps = 0

func draw(pool: Array, count: int) -> Array:
	var result := []
	var remaining := pool.duplicate()
	for i in mini(count, remaining.size()):
		result.append(remaining.pop_at(rng.randi_range(0, remaining.size() - 1)))
	return result

func stock_visit():
	var local_stock := []
	var imports := []
	for tier in TIERS.size():
		var pool := []
		for id in items:
			if items[id].rarity == tier:
				pool.append(id)
		if tier == ports[port].zone:
			local_stock = draw(pool, rules["local goods"])
		else:
			imports.append_array(draw(pool, rules["imported goods"]))
	stock = local_stock + draw(imports, rules["imported goods"])
	stock.sort_custom(func(a, b): return items[a].name < items[b].name)

func price(id: String) -> int:
	return int(prices[ports[port].id][id])

func trade_limit(id: String, buying: bool) -> int:
	if id not in stock:
		return 0
	if buying:
		return mini(capacity - cargo_load(), floori(float(credits) / price(id)))
	return int(cargo.get(id, 0))

func trade(id: String, qty: int, buying: bool) -> bool:
	if qty < 1 or qty > trade_limit(id, buying):
		return false
	var delta := qty if buying else -qty
	credits -= delta * price(id)
	cargo[id] = int(cargo.get(id, 0)) + delta
	if cargo[id] == 0:
		cargo.erase(id)
	return true

func sellable_value() -> int:
	var value := 0
	for id in stock:
		value += int(cargo.get(id, 0)) * price(id)
	return value

func stranded() -> bool:
	return credits + sellable_value() < int(rules["stranding threshold"])

func arrive(to: int) -> bool:
	if to < 0 or to >= ports.size() or port == to or credits < fare(to):
		return false
	credits -= fare(to)
	port = to
	stock_visit()
	jumps += 1
	if jumps >= int(rules["market refresh jumps"]):
		refresh_prices()
	news = ""
	report = ""
	if rng.randf() < float(rules["arrival event chance"]):
		event(EVENTS[rng.randi_range(0, EVENTS.size() - 1)])
	return true

func event(title: String):
	var quotes: Dictionary = prices[ports[port].id]
	news = title
	match title:
		"Merchant Strike":
			for id in stock:
				quotes[id] *= int(rules["Merchant Strike multiplier"])
			report = "Local vendors are striking. Prices for every listed good have doubled."
		"Market Glut":
			var id = stock[rng.randi_range(0, stock.size() - 1)]
			quotes[id] = maxi(1, floori(float(quotes[id]) / rules["Market Glut divisor"]))
			report = "A cargo drop flooded the market. %s now sells for %d credits." % [items[id].name, price(id)]
		"Lost Cargo":
			report = "A cargo hatch opened in transit. Your hold was empty."
			if not cargo.is_empty():
				var id = cargo.keys()[rng.randi_range(0, cargo.size() - 1)]
				cargo[id] -= int(rules["Lost Cargo units"])
				if cargo[id] <= 0:
					cargo.erase(id)
				report = "A cargo hatch opened in transit. One unit of %s was lost." % items[id].name
		_:
			var base := rng.randi_range(rules[title+" base minimum"], rules[title+" base maximum"])
			var fraction := rng.randf_range(rules[title+" wealth minimum"], rules[title+" wealth maximum"])
			var paid := mini(credits, maxi(base, int(credits * fraction)))
			credits -= paid
			var descriptions := {"Customs Shake-Down":"Customs demanded a bribe.", "Pirate Ambush":"Pirates intercepted the ship.", "Engine Malfunction":"The engines needed emergency repairs.", "Crew Mutiny":"Your crew demanded higher wages."}
			report = descriptions[title] + " You paid %d credits." % paid

func save(screen: String) -> bool:
	var data := {"version":1, "port":port, "credits":credits, "capacity":capacity, "cargo":cargo, "prices":prices, "stock":stock, "jumps":jumps, "news":news, "report":report, "screen":screen}
	var temp := save_path + ".%d.tmp" % OS.get_process_id()
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(data))
	file.flush()
	var written := file.get_error() == OK
	file.close()
	if not written:
		return false
	return DirAccess.rename_absolute(temp, save_path) == OK

func whole(value, minimum: int, maximum: int) -> bool:
	return typeof(value) in [TYPE_FLOAT, TYPE_INT] and value == floor(value) and value >= minimum and value <= maximum

func valid(data) -> bool:
	if not data is Dictionary or data.get("version") != 1 or not whole(data.get("port"), 0, ports.size()-1):
		return false
	if not whole(data.get("credits"), 0, 2147483647) or not whole(data.get("capacity"), 1, 2147483647) or not whole(data.get("jumps"), 0, 3):
		return false
	if data.get("screen") not in ["port","travel","over"] or not data.get("news") is String or not data.get("report") is String:
		return false
	if not data.get("prices") is Dictionary or not data.get("cargo") is Dictionary or not data.get("stock") is Array or data.stock.size() != 6:
		return false
	var listed := {}
	for id in data.stock:
		if not items.has(id) or listed.has(id):
			return false
		listed[id] = true
	for place in ports:
		var quotes = data.prices.get(place.id)
		if not quotes is Dictionary:
			return false
		for id in items:
			if not whole(quotes.get(id), 1, 2147483647):
				return false
	var load_total := 0
	for id in data.cargo:
		if not items.has(id) or not whole(data.cargo[id], 1, int(data.capacity)):
			return false
		load_total += int(data.cargo[id])
	return load_total <= int(data.capacity)

func restore() -> String:
	if not FileAccess.file_exists(save_path):
		return ""
	var data = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	return restore_data(data)

func restore_data(data) -> String:
	if not valid(data):
		return ""
	port = int(data.port)
	credits = int(data.credits)
	capacity = int(data.capacity)
	jumps = int(data.jumps)
	cargo = data.cargo
	prices = data.prices
	normalize_units()
	stock = data.stock
	news = data.news
	report = data.report
	return "over" if stranded() else str(data.screen)


# Read an existing MonoGame slot once. All subsequent writes use the Godot slot.
func legacy_path() -> String:
	if save_path != "user://voyage.json":
		return ""
	var home := OS.get_environment("HOME")
	var roots := [OS.get_data_dir(), OS.get_config_dir()]
	if not home.is_empty():
		roots.append_array([home.path_join(".config"), home.path_join(".local/share"), home.path_join("Library/Application Support")])
	for root in roots:
		var path := str(root).path_join("StarSmugglerGame/save.json")
		if FileAccess.file_exists(path):
			return path
	return ""

func legacy_available() -> bool:
	return not legacy_path().is_empty()

func restore_legacy(path := "") -> String:
	if path.is_empty():
		path = legacy_path()
	if path.is_empty():
		return ""
	var old = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not old is Dictionary or not old.get("CargoHold") is Dictionary:
		return ""
	var index := -1
	for i in ports.size():
		if ports[i].name == old.get("CurrentPortName"):
			index = i
	if index < 0:
		return ""
	var converted := {}
	for label in old.CargoHold:
		var match_id := ""
		for id in items:
			if items[id].name == label:
				match_id = id
				break
		if match_id.is_empty():
			return ""
		converted[match_id] = old.CargoHold[label]
	# Original saves omit local stock and the price refresh counter.
	var previous_port := port
	var previous_stock := stock
	port = index
	stock_visit()
	var offered := stock
	port = previous_port
	stock = previous_stock
	var next := "port"
	if old.get("SavedState") == 3:
		next = "travel"
	elif old.get("SavedState") == 5:
		next = "over"
	var data := {"version":1, "port":index, "credits":old.get("Credits"), "capacity":old.get("CargoLimit"), "cargo":converted, "prices":old.get("Prices"), "stock":offered, "jumps":0, "news":"", "report":"", "screen":next}
	return restore_data(data)

func normalize_units():
	# JSON numbers are floats. Restore discrete units at the persistence boundary.
	for id in cargo:
		cargo[id] = int(cargo[id])
	for quotes in prices.values():
		for id in quotes:
			quotes[id] = int(quotes[id])
