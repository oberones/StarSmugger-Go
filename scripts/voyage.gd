extends RefCounted

const ZONES = ["Inner", "Outer", "Fringe"]
const TIERS = ["Common", "MidTier", "Exotic"]
const EVENTS = ["Customs Shake-Down", "Merchant Strike", "Market Glut", "Lost Cargo", "Pirate Ambush", "Engine Malfunction", "Crew Mutiny"]
const FUEL_COSTS = ["same zone fuel", "adjacent zone fuel", "two zone fuel"]
const DURATIONS = ["same zone duration", "adjacent zone duration", "two zone duration"]

var ports: Array
var items: Dictionary
var rules := {}
var rng := RandomNumberGenerator.new()
var profiles: Dictionary
var bulletins: Array
var market_rng := RandomNumberGenerator.new()
var markets := {}
var reports := {}
var bulletin := {}
var port := -1
var credits := 0
var capacity := 30
var cargo := {}
var prices := {}
var stock := []
var jumps := 0
var offer := {}
# Transient display data for the current crossing. The voyage log retains the text report.
var encounter_result := {}
var news := ""
var report := ""
const HISTORY_LIMIT := 50
const EMPTY_STATS := {"trades":0, "margin":0, "fuel_spent":0, "fees":0, "lost":0}
var stats := EMPTY_STATS.duplicate()
var history := []
# Only purchases with known basis are tracked. Older units leave first.
var lots := {}
var effects := {}
var fuel := 0
var completed := 0
var imported := false
var revision := 0
var origin_revision := -1
var save_path := "user://voyage.json"

const PERMIT_COST := 25
const BROKER_LIMIT := 5
const COMMISSION := 10
const PREMIUM_RATE := 145
const STANDARD_RATE := 50
const BROKER_HEAT := 8
const BROKER_REP_COST := 2
var laws := {}
var port_indices := {}
var heat := 0
var reputation := 0
var grace := {}
var clearance := {}
var broker_used := {}
var passage := {}
const DECEPTION_HEAT := 15
var inspection_result := {}

func reset_customs():
	heat = 0
	reputation = 0
	grace = {}
	clearance = {}
	broker_used = {}
	passage = {}
	inspection_result = {}

func valid_laws(source) -> bool:
	if not source is Dictionary or not source.get("brokers") is Array:
		return false
	for key in source.brokers:
		if not port_indices.has(key):
			return false
	for layer in ["zones","ports"]:
		if not source.get(layer) is Dictionary:
			return false
		for key in source[layer]:
			if (key not in ZONES if layer=="zones" else not port_indices.has(key)):
				return false
			var rows = source[layer][key]
			if not rows is Dictionary:
				return false
			for id in rows:
				if not items.has(id) or not rows[id] is Dictionary:
					return false
				for action in rows[id]:
					if action not in ["import","export","sale"] or rows[id][action] not in ["legal","restricted","prohibited"]:
						return false
	return true

func law(index: int, id: String, action: String) -> String:
	var place: Dictionary = ports[index]
	var zone: Dictionary = laws.zones.get(ZONES[int(place.zone)],{}).get(id,{})
	return laws.ports.get(place.id,{}).get(id,{}).get(action,zone.get(action,"legal"))

func sale_limit(id: String) -> int:
	match law(port,id,"sale"):
		"prohibited": return 0
		"restricted": return clearance.get(id,0)
	return cargo.get(id,0)

func legal_text(index: int, id: String) -> String:
	var parts := PackedStringArray()
	for action in ["import","export","sale"]:
		var status := law(index,id,action)
		if status != "legal":
			parts.append(action+" "+("permit" if status=="restricted" else "banned"))
	return "May carry & sell" if parts.is_empty() else ", ".join(parts)

func crossing(to: int, licensed := false, insured := false) -> Dictionary:
	var exposed := {}
	var hidden := {}
	var covered := {}
	var restricted := false
	var controlled := 0
	var value := 0
	for id in cargo:
		var checks := [law(port,id,"export"),law(to,id,"import")]
		var protected_units := int(grace.get(id,0))
		if "prohibited" in checks or "restricted" in checks:
			controlled += 1
		if "prohibited" not in checks and ("restricted" in checks or law(to,id,"sale")=="restricted"):
			if "licence" in modules and ports[to].id==upgrades.licence.port and id==upgrades.licence.item and checks[0]=="legal":
				protected_units = cargo[id]
			if cargo[id] > protected_units:
				restricted = true
			if licensed:
				protected_units = cargo[id]
		if protected_units > 0:
			covered[id] = protected_units
		if ("prohibited" in checks or "restricted" in checks) and cargo[id] > protected_units:
			var masked := mini(concealed.get(id,0),cargo[id]-protected_units)
			if masked>0:
				hidden[id] = masked
			if masked+protected_units==cargo[id]:
				continue
			exposed[id] = cargo[id]-protected_units-masked
			value += int(items[id].base)*int(exposed[id])
	var fee := PERMIT_COST if restricted and licensed else 0
	var weight := 1 + controlled*2 + floori(heat/10.0)
	var probability := 100.0*float(rules["arrival event chance"])*weight/(6+weight)
	var policy := policy_quote(to,covered)
	var premium := int(policy.premium) if insured else 0
	var cash := maxi(0,credits-fee-premium)
	var bribe := 20 if value>0 else 0
	return {"hidden":hidden,"policy":policy,"insured":insured,"premium":premium,"exposed":exposed,"covered":covered,"restricted":restricted,"fee":fee,
		"weight":weight,"probability":probability,"bribe":bribe,"fine":mini(cash,ceili(value*0.5)),
		"bribe_fine":mini(maxi(0,cash-bribe),ceili(value*0.5))}

func change_heat(delta: int, reason: String):
	var old := heat
	heat = clampi(old+delta,0,100)
	if old != heat:
		log_entry("%s   Heat %+d → %d" % [reason,heat-old,heat])

func broker_demand(id: String) -> int:
	var key: String = ports[port].id
	if key not in laws.brokers:
		return 0
	return BROKER_LIMIT-int(broker_used.get(key,{}).get(id,0))

func broker_limit(id: String) -> int:
	return mini(cargo.get(id,0),broker_demand(id))

func broker_rate(id: String) -> int:
	return PREMIUM_RATE if law(port,id,"sale")=="prohibited" else STANDARD_RATE

func broker_quote(id: String, qty: int) -> Dictionary:
	if qty < 1 or qty > broker_limit(id):
		return {}
	var rate := broker_rate(id)
	var unit := maxi(1,floori(base_quote(ports[port].id,id)*rate/100.0))
	var gross := unit*qty
	var fee := floori(unit*COMMISSION/100.0)*qty
	return {"id":id,"qty":qty,"rate":rate,"unit":unit,"fee":fee,"net":gross-fee,
		"balance":credits+gross-fee,"heat":mini(100,heat+BROKER_HEAT),
		"reputation":maxi(-100,reputation-BROKER_REP_COST*qty),"revision":revision}

func sell_illicit(order: Dictionary) -> bool:
	if order.is_empty() or order != broker_quote(order.id,order.qty):
		return false
	var key: String = ports[port].id
	if not broker_used.has(key):
		broker_used[key] = {}
	broker_used[key][order.id] = broker_used[key].get(order.id,0)+order.qty
	if unknown_units(order.id)==0:
		stats.margin += order.net-allocated_cost(order.id,order.qty)
	remove_units(order.id,order.qty)
	credits = order.balance
	stats.trades += 1
	reputation = order.reputation
	change_heat(BROKER_HEAT,"Black market")
	log_entry("Illicit %d × %s   +%d CR net   %d CR commission" % [order.qty,items[order.id].name,order.net,order.fee])
	revision += 1
	return true

func resolve_customs(choice: String) -> bool:
	if not offer.has("exposed"):
		return false
	var exposed: Dictionary = offer.exposed
	if exposed.is_empty():
		if choice != "declare":
			return false
		inspection_result = {"choice":choice,"before":heat,"seized":0,"bribe":0,"fine":0}
		report = "Declaration accepted. All cargo cleared."
		offer = {}
		return true
	if choice not in ["surrender","bribe","forge"] or (choice=="bribe" and credits<offer.bribe):
		return false
	var before := heat
	var bribe: int = offer.bribe if choice=="bribe" else 0
	var paid := bribe
	var seized := 0
	var success := choice!="surrender" and rng.randi_range(1,3) <= (2 if choice=="bribe" else 1)
	if not success:
		if choice!="surrender":
			paid += int(offer.bribe_fine if choice=="bribe" else offer.fine)
			change_heat(DECEPTION_HEAT,"Failed deception")
		for id in exposed:
			var qty := int(exposed[id])
			# Exposed purchases follow the protected, older units in the hold.
			remove_units(id,qty,true)
			seized += qty
			stats.lost += qty
			log_entry("Seized %d × %s" % [qty,items[id].name])
	credits -= paid
	stats.fees += paid
	inspection_result = {"choice":choice,"before":before,"seized":seized,"bribe":bribe,"fine":paid-bribe}
	report = "%s • %s. %d CR paid, %d units seized. Heat %d." % [choice.capitalize(),
		"cleared" if success else ("accepted" if choice=="surrender" else "failed"),paid,seized,heat]
	offer = {}
	return true

func valid_customs(data: Dictionary) -> bool:
	if not whole(data.get("heat"),0,100) or not whole(data.get("reputation"),-100,100):
		return false
	for field in ["grace","clearance"]:
		if not data.get(field) is Dictionary:
			return false
		for id in data[field]:
			if not whole(data[field][id],1,int(data.cargo.get(id,0))):
				return false
	if not data.get("broker_used") is Dictionary:
		return false
	for key in data.broker_used:
		if key not in laws.brokers or not data.broker_used[key] is Dictionary:
			return false
		for id in data.broker_used[key]:
			if not items.has(id) or not whole(data.broker_used[key][id],1,BROKER_LIMIT):
				return false
	return true

var ships := {}
var upgrades := {}
var hull := "starter"
var starter_capacity := 30
var modules := []
var concealed := {}
var claims_paid := 0
var premiums_paid := 0
var last_claim := 0

const DEDUCTIBLE := 10
const CLAIM_LIMIT := 500
const CIRCUIT_INCOME := 257

func valid_equipment(models, parts) -> bool:
	if not models is Dictionary or not parts is Dictionary:
		return false
	var effects := {"scanner":100,"drive":15,"extension":10,"hidden":4,"defense":3,"crew":7}
	if not models.has_all(["starter","courier","freighter"]) or not parts.has_all(effects.keys()+["licence"]):
		return false
	for id in models.keys()+parts.keys():
		var is_ship: bool = models.has(id)
		var spec = models[id] if is_ship else parts[id]
		if not spec is Dictionary or not spec.get("name") is String or not whole(spec.get("resale"),0,99):
			return false
		if not whole(spec.get("price"),0 if id=="starter" else 1,1000000):
			return false
		if is_ship:
			if not whole(spec.get("slots"),1,7) or not whole(spec.get("capacity"),1,100):
				return false
			if not whole(spec.get("burn"),50,200) or not whole(spec.get("overhead"),0,10):
				return false
		else:
			if not spec.get("description") is String or not spec.get("hulls") is Array or spec.hulls.is_empty():
				return false
			if not models.has_all(spec.hulls) or (id!="licence" and (not effects.has(id) or spec.get("effect")!=effects[id])):
				return false
	return models.starter.price==0 and models.starter.capacity==rules["cargo capacity"] and models.starter.burn==100 and models.starter.overhead==0 and port_indices.has(parts.licence.get("port")) and items.has(parts.licence.get("item"))

func reset_ship(base: int):
	hull = "starter"
	starter_capacity = base
	modules = []
	concealed = {}
	claims_paid = 0
	premiums_paid = 0
	last_claim = 0

func hold_size(model: String, fitted: Array, base: int) -> int:
	var size := base if model=="starter" else int(ships[model].capacity)
	return size + (int(upgrades.extension.effect) if "extension" in fitted else 0)

func burn(distance: int, model: String, fitted: Array) -> int:
	var factor := 100-int(upgrades.drive.effect) if "drive" in fitted else 100
	var spec: Dictionary = ships[model]
	return maxi(1,roundi(rules[FUEL_COSTS[distance]]*spec.burn*factor/10000.0))+int(spec.overhead)

func resale(spec: Dictionary) -> int:
	return floori(spec.price*spec.resale/100.0)

func yard_quote(id: String) -> Dictionary:
	var model := hull
	var fitted := modules.duplicate()
	var refund := 0
	var reason := ""
	var cost := 0
	var action := ""
	if ships.has(id):
		model = id
		action = "Trade for "+ships[id].name
		cost = int(ships[id].price)
		refund = resale(ships[hull])
		if model==hull:
			cost = 0
			refund = 0
			reason = "Current hull"
	elif upgrades.has(id):
		if id in fitted:
			fitted.erase(id)
			action = "Sell "+upgrades[id].name
			refund = resale(upgrades[id])
			if id=="hidden" and not concealed.is_empty():
				reason = "Clear concealed assignments first"
		else:
			action = "Install "+upgrades[id].name
			cost = int(upgrades[id].price)
			fitted.append(id)
	else:
		return {}
	var space := hold_size(model,fitted,starter_capacity)
	var balance := credits+refund-cost
	var minimum := burn(difference(nearest(port)),model,fitted)
	var reserve := maxi(0,minimum-fuel)*fuel_price()
	var blocked := PackedStringArray()
	for part in fitted:
		if model not in upgrades[part].hulls:
			blocked.append(upgrades[part].name)
	if not blocked.is_empty():
		reason = "Incompatible • "+", ".join(blocked)
	elif fitted.size()>ships[model].slots:
		reason = "Free a module slot first"
	elif cargo_load()>space:
		reason = "Unload %d units first" % (cargo_load()-space)
	elif balance<0:
		reason = "Short %d CR" % -balance
	elif balance<reserve and cost>refund:
		reason = "Keep %d CR for minimum refill" % reserve
	return {"id":id,"revision":revision,"action":action,"model":model,"fitted":fitted,
		"space":space,"balance":balance,"cost":cost,"refund":refund,"minimum":minimum,
		"reserve":reserve,"reason":reason}

func outfit(order: Dictionary) -> bool:
	if origin_revision>=0 or not order.get("id") is String or order!=yard_quote(order.id) or order.reason!="":
		return false
	hull = order.model
	modules = order.fitted.duplicate()
	capacity = order.space
	credits = order.balance
	revision += 1
	log_entry("%s   %+d CR" % [order.action,order.refund-order.cost])
	return true

func hidden_count() -> int:
	var count := 0
	for units in concealed.values():
		count += int(units)
	return count

func assign_hidden(id: String, delta: int) -> bool:
	if origin_revision>=0 or "hidden" not in modules or delta not in [-1,1]:
		return false
	var next := int(concealed.get(id,0))+delta
	if next<0 or next>cargo.get(id,0) or hidden_count()+delta>upgrades.hidden.effect:
		return false
	if next==0:
		concealed.erase(id)
	else:
		concealed[id] = next
	revision += 1
	return true

func report_cost() -> int:
	return 0 if "scanner" in modules else int(rules["report cost"])

func valid_ship(data: Dictionary) -> bool:
	if not data.get("hull") is String or not ships.has(data.hull) or not whole(data.get("starter_capacity"),1,2147483647):
		return false
	if not data.get("modules") is Array or data.modules.size()>ships[data.hull].slots:
		return false
	for part in data.modules:
		if not part is String or not upgrades.has(part) or data.modules.count(part)!=1 or data.hull not in upgrades[part].hulls:
			return false
	if data.capacity!=hold_size(data.hull,data.modules,int(data.starter_capacity)):
		return false
	if not data.get("concealed") is Dictionary:
		return false
	var count := 0
	for id in data.concealed:
		if not whole(data.concealed[id],1,int(data.cargo.get(id,0))):
			return false
		count += int(data.concealed[id])
	if count>upgrades.hidden.effect or (count>0 and "hidden" not in data.modules):
		return false
	return whole(data.get("claims_paid"),0,9007199254740991) and whole(data.get("premiums_paid"),0,9007199254740991) and whole(data.get("last_claim"),0,int(data.completed))

# All current covered encounters remove one unit. Freeze the oldest unit's
# valuation before any arrival price changes, using the same order as lots.
func policy_quote(to: int, declared: Dictionary) -> Dictionary:
	var units := {}
	var values := {}
	var total := 0
	var maximum := 0
	for id in cargo:
		if law(to,id,"sale")=="prohibited" or law(port,id,"sale")=="prohibited":
			continue
		var qty := int(cargo[id])
		if law(port,id,"export")!="legal" or law(to,id,"import")!="legal" or law(to,id,"sale")!="legal":
			qty = int(declared.get(id,0))
		if qty==0:
			continue
		var unknown := mini(qty,unknown_units(id))
		var fallback := floori(items[id].base*0.2)
		var value := fallback if unknown>0 else allocated_cost(id,1)
		if trade_limit(id,false)>0:
			value = mini(value,price(id,false))
		var basis := unknown*fallback+allocated_cost(id,qty)
		units[id] = qty
		values[id] = value
		total += basis
		maximum = maxi(maximum,claim_value(value))
	return {"units":units,"values":values,"basis":total,"maximum":maximum,
		"premium":ceili(total*0.01) if maximum>0 else 0}

func claim_value(value: int) -> int:
	return mini(CLAIM_LIMIT,floori(maxi(0,value-DEDUCTIBLE)*70/100.0))

func potential_claim(id: String) -> int:
	if not passage.get("insured",false) or last_claim>=completed or news not in ["Lost Cargo","Pirate Ambush"]:
		return 0
	return claim_value(passage.policy.values.get(id,0))

func pay_claim(id: String):
	var amount := potential_claim(id)
	if amount<=0 or cargo.get(id,0)>=passage.departure_units.get(id,0):
		return
	encounter_result.claim = amount
	last_claim = completed
	claims_paid += amount
	credits += amount
	log_entry("Flight %d • Claim 1 × %s   +%d CR" % [completed,items[id].name,amount])
	report += " Insurance +%d CR." % amount

func _init(source = null):
	# Static data is shared. A trip owns its mutable economy and random state.
	if source != null:
		ships = source.ships
		upgrades = source.upgrades
		port_indices = source.port_indices
		laws = source.laws
		ports = source.ports
		items = source.items
		rules = source.rules
		profiles = source.profiles
		bulletins = source.bulletins
		return
	var models = JSON.parse_string(FileAccess.get_file_as_string("res://data/ships.json"))
	var parts = JSON.parse_string(FileAccess.get_file_as_string("res://data/upgrades.json"))
	var catalog = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	profiles = JSON.parse_string(FileAccess.get_file_as_string("res://data/markets.json"))
	bulletins = JSON.parse_string(FileAccess.get_file_as_string("res://data/market_events.json"))
	ports = catalog.ports
	items = catalog.items
	for index in ports.size():
		port_indices[ports[index].id] = index
	var source_laws = JSON.parse_string(FileAccess.get_file_as_string("res://data/laws.json"))
	if valid_laws(source_laws):
		laws = source_laws
	else:
		push_error("Invalid port or commodity in data/laws.json")
		laws = {}
	for setting in JSON.parse_string(FileAccess.get_file_as_string("res://mechanics.json")).values:
		rules[setting.name] = setting.value
	if valid_equipment(models,parts):
		ships = models
		upgrades = parts
	else:
		push_error("Invalid ship or module data")

func trade_tip() -> String:
	if reputation <= -4:
		return "Broker tip • Luna pays %d%% for Neurodust before commission." % PREMIUM_RATE
	if reputation >= 4:
		for id in profiles[ports[port].id].buyers:
			if depth(id).wanted>0 and law(port,id,"sale")=="legal":
				return "Trader tip • %d %s wanted here at %d CR first bid." % [depth(id).wanted,items[id].name,price(id,false)]
	return ""

func start():
	encounter_result = {}
	reset_customs()
	port = rng.randi_range(0, 3)
	credits = int(rules["starting credits"])
	capacity = int(ships.starter.capacity)
	reset_ship(capacity)
	jumps = 0
	cargo.clear()
	lots.clear()
	history.clear()
	stats = EMPTY_STATS.duplicate()
	fuel = tank_capacity()
	completed = 0
	imported = false
	revision += 1
	news = ""
	report = ""
	effects = {}
	prices = {}
	initialize_markets()

func cargo_load() -> int:
	var units := 0
	for qty in cargo.values():
		units += int(qty)
	return units

func difference(to: int) -> int:
	return absi(int(ports[port].zone) - int(ports[to].zone))

func fuel_cost(to: int) -> int:
	return consumption(port,to)

func consumption(origin: int, to: int) -> int:
	var distance := absi(int(ports[origin].zone) - int(ports[to].zone))
	return 0 if origin == to else burn(distance,hull,modules)

func nearest(origin: int) -> int:
	var best := -1
	for to in ports.size():
		if to != origin and (best < 0 or consumption(origin,to) < consumption(origin,best)):
			best = to
	return best

func cheapest(origin: int) -> int:
	return consumption(origin,nearest(origin))

func tank_capacity() -> int:
	return int(rules["tank capacity"])

func fuel_price() -> int:
	return int(rules["fuel price"])

func refuel_limit() -> int:
	return mini(tank_capacity()-fuel,floori(float(credits)/fuel_price()))

func refuel(units: int) -> bool:
	if units < 1 or units > refuel_limit():
		return false
	var cost := units * fuel_price()
	credits -= cost
	fuel += units
	stats.fuel_spent += cost
	revision += 1
	log_entry("Refuel   +%d fuel   −%d CR" % [units,cost])
	return true

func minimum_refill_cost() -> int:
	return maxi(0,cheapest(port)-fuel) * fuel_price()

func price_effect(id: String) -> String:
	return effects.get(ports[port].id,{}).get(id,"")

func deviation(id: String, buying := true) -> int:
	var normal := maxi(1,int(items[id].base * (1.0 + markup(id,ports[port].zone))))
	return roundi(100.0 * (price(id,buying)-normal)/normal)

func duration(to: int) -> float:
	return rules[DURATIONS[difference(to)]]

func markup(id: String, zone: int) -> float:
	return rules[TIERS[int(items[id].rarity)] + " " + ZONES[zone]]

# Each port has an independent assortment clock. Stock and demand survive
# rotations, even while a commodity is off the board.
func draw(pool: Array, count: int) -> Array:
	var result := []
	var remaining := pool.duplicate()
	for i in mini(count,remaining.size()):
		result.append(remaining.pop_at(market_rng.randi_range(0,remaining.size()-1)))
	return result

func assortment(place: Dictionary) -> Array:
	var local: Array = profiles[place.id].exports.duplicate()
	var imports := []
	for tier in TIERS.size():
		var pool := []
		for id in items:
			if items[id].rarity == tier and id not in local and law(port_indices[place.id],id,"sale")=="legal":
				pool.append(id)
		if tier == place.zone:
			local.append_array(draw(pool,int(rules["local goods"])-local.size()))
		else:
			imports.append_array(draw(pool,rules["imported goods"]))
	local.append_array(draw(imports,rules["imported goods"]))
	local.sort_custom(func(a,b): return items[a].name < items[b].name)
	return local

func stock_visit():
	stock = markets[ports[port].id].offers

func anchor(place: Dictionary, id: String) -> int:
	var variance: float = rules["price variance"]
	var ratio := 1.0 + markup(id,place.zone) + market_rng.randf_range(-variance,variance)
	return maxi(int(rules["minimum price"]),int(items[id].base * ratio))

func initialize_markets(migrate := false):
	markets = {}
	reports = {}
	market_rng.seed = rng.state
	var cycle := int(rules["market refresh jumps"])
	for index in ports.size():
		var place: Dictionary = ports[index]
		var key: String = place.id
		var offers := assortment(place)
		var delay := cycle - ((index+jumps)%cycle)
		if migrate and index == port:
			offers = stock.duplicate()
			delay = cycle-jumps
		var market := {"offers":offers,"depth":{},"rotation":completed+delay,"expiry":{}}
		markets[key] = market
		if not migrate:
			prices[key] = {}
		for id in items:
			var bounds: Array = rules[TIERS[int(items[id].rarity)]+" depth"]
			var supply := market_rng.randi_range(bounds[0],bounds[1])
			var demand := market_rng.randi_range(bounds[0],bounds[1])
			if id in rules["rotation only goods"]:
				supply = 1
				demand = 1
			var normal_demand := demand
			if migrate and index == port and id in offers:
				# Keep every previously sellable unit in the full-price band.
				demand = maxi(demand,2*int(cargo.get(id,0)))
			market.depth[id] = {"supply":supply,"demand":demand,"available":supply,"wanted":demand}
			if demand != normal_demand:
				market.depth[id].normal = normal_demand
			if not migrate:
				prices[key][id] = anchor(place,id)
			elif effects.get(key,{}).has(id):
				# Earlier saves already include the strike/glut in their price.
				market.expiry[id] = completed + cycle-jumps
				if effects[key][id] == "Merchant Strike":
					prices[key][id] = roundi(float(prices[key][id])/rules["Merchant Strike multiplier"])
				else:
					prices[key][id] *= int(rules["Market Glut divisor"])
	schedule_news(-1)
	stock_visit()

func schedule_news(previous: int):
	var choices := range(bulletins.size())
	choices.erase(previous)
	var index: int = draw(choices,1)[0]
	var begins := completed + int(rules["news lead"])
	bulletin = {"index":index,"begins":begins,"ends":begins+int(bulletins[index].duration)}

func affected(key: String, id: String) -> bool:
	var event_data: Dictionary = bulletins[bulletin.index]
	return completed >= bulletin.begins and key == event_data.port and id in event_data.items

func advance_markets():
	if completed >= bulletin.ends:
		schedule_news(bulletin.index)
	for place in ports:
		var key: String = place.id
		var market: Dictionary = markets[key]
		var rotate: bool = completed >= market.rotation
		if rotate:
			market.offers = assortment(place)
			market.rotation = completed + int(rules["market refresh jumps"])
		for id in market.expiry.keys():
			if completed >= market.expiry[id]:
				market.expiry.erase(id)
				effects[key].erase(id)
				if effects[key].is_empty():
					effects.erase(key)
		for id in items:
			if rotate:
				prices[key][id] = roundi((prices[key][id]+anchor(place,id))*0.5)
			var row: Dictionary = market.depth[id]
			if row.has("normal"):
				# End the upgrade guarantee on departure, retaining units already sold.
				row.wanted = maxi(0,row.normal-(row.demand-row.wanted))
				row.demand = row.normal
				row.erase("normal")
			if id in rules["rotation only goods"] and not rotate:
				continue
			var recovery: float = rules["recovery percent"]/100.0
			row.available = mini(row.supply,row.available+ceili(row.supply*recovery))
			row.wanted = mini(row.demand,row.wanted+ceili(row.demand*recovery))
			if affected(key,id):
				if bulletins[bulletin.index].side == "supply":
					row.available = mini(row.available,ceili(row.supply*0.5))
				elif completed == bulletin.begins:
					row.wanted = row.demand
	stock_visit()

func base_quote(key: String, id: String) -> int:
	var value: int = prices[key][id]
	var factor := 1.0
	if affected(key,id):
		factor = bulletins[bulletin.index].percent/100.0
	match effects.get(key,{}).get(id,""):
		"Merchant Strike": factor *= rules["Merchant Strike multiplier"]
		"Market Glut": factor /= rules["Market Glut divisor"]
	return maxi(1,floori(value*minf(factor,rules["market price cap percent"]/100.0)))

func depth_at(key: String, id: String) -> Dictionary:
	var market: Dictionary = markets[key]
	var offered: bool = id in market.offers
	var wanted: bool = offered or id in profiles[key].buyers or (affected(key,id) and bulletins[bulletin.index].side=="demand")
	var status := law(port_indices[key],id,"sale")
	if status!="legal":
		offered = false
		if status=="prohibited":
			wanted = false
	var row: Dictionary = market.depth[id]
	return {"base":base_quote(key,id),"available":row.available if offered else 0,
		"wanted":row.wanted if wanted else 0,"supply":row.supply,"demand":row.demand}

func depth(id: String) -> Dictionary:
	return depth_at(ports[port].id,id)

func unit_price(row: Dictionary, buying: bool, offset := 0) -> int:
	var left: int = (row.available if buying else row.wanted) - offset
	var full: int = row.supply if buying else row.demand
	var adjustment := 0
	if left*5 <= full:
		adjustment = int(rules["low depth adjustment"])
	elif left*2 <= full:
		adjustment = int(rules["half depth adjustment"])
	var percent := 100 + (adjustment if buying else -adjustment)
	return maxi(1,floori(row.base*percent/100.0))

func fill(row: Dictionary, qty: int, buying: bool) -> Dictionary:
	var total := 0
	var bands := {}
	for i in qty:
		var unit := unit_price(row,buying,i)
		total += unit
		bands[unit] = bands.get(unit,0)+1
	var breakdown := PackedStringArray()
	for unit in bands:
		breakdown.append("%d×%d" % [bands[unit],unit])
	return {"total":total,"bands":" + ".join(breakdown),"average":float(total)/maxi(1,qty)}

func price(id: String, buying := true) -> int:
	return unit_price(depth(id),buying)

func affordable_units(id: String) -> int:
	var row := depth(id)
	var balance := credits
	for i in row.available:
		balance -= unit_price(row,true,i)
		if balance < 0:
			return i
	return row.available

func trade_limit(id: String, buying: bool) -> int:
	if not items.has(id):
		return 0
	if buying:
		return mini(capacity-cargo_load(),affordable_units(id))
	return mini(sale_limit(id),depth(id).wanted)

func log_entry(detail: String):
	history.push_front("%s   %s" % [ports[port].name,detail])
	if history.size() > HISTORY_LIMIT:
		history.pop_back()

func unknown_units(id: String) -> int:
	return int(cargo.get(id,0)) - int(lots.get(id,{}).get("units",0))

func allocated_cost(id: String, qty: int) -> int:
	var known := maxi(0,qty-unknown_units(id))
	if known == 0:
		return 0
	@warning_ignore("integer_division")
	return int(lots[id].cost) * known / int(lots[id].units)

func margin_text(id: String, qty: int) -> String:
	if unknown_units(id) > 0:
		return "Margin unknown"
	return "Margin %+d CR" % (fill(depth(id),qty,false).total - allocated_cost(id,qty))

func quote(id: String, qty: int, buying: bool) -> Dictionary:
	var limit := trade_limit(id,buying)
	if qty < 0 or qty > limit:
		return {}
	var execution := fill(depth(id),qty,buying)
	var total: int = execution.total
	var balance := credits-total if buying else credits+total
	return {"id":id,"qty":qty,"buying":buying,"revision":revision,"limit":limit,
		"price":price(id,buying),"bands":execution.bands,"average":execution.average,"total":total,"balance":balance,
		"load":cargo_load() + (qty if buying else -qty),
		"margin":"" if buying else margin_text(id,qty)}

func trade(id: String, qty: int, buying: bool, preview := {}) -> bool:
	if qty < 1 or qty > trade_limit(id,buying):
		return false
	var order := quote(id,qty,buying)
	if not preview.is_empty() and preview != order:
		return false
	credits = order.balance
	markets[ports[port].id].depth[id]["available" if buying else "wanted"] -= qty
	if buying:
		if not lots.has(id):
			lots[id] = {"units":0,"cost":0}
		lots[id].units += qty
		lots[id].cost += order.total
		cargo[id] = int(cargo.get(id,0)) + qty
	else:
		if unknown_units(id) == 0:
			stats.margin += order.total - allocated_cost(id,qty)
		reputation = mini(100,reputation+qty)
		remove_units(id,qty)
	stats.trades += 1
	revision += 1
	log_entry("%s %d × %s   %d CR   %s" % ["Bought" if buying else "Sold",qty,items[id].name,order.total,order.margin])
	return true

func sellable_value() -> int:
	var total := 0
	for id in cargo:
		total += fill(depth(id),trade_limit(id,false),false).total
	return total

# Normal bids take priority. Consider only the unsold surplus for salvage.
func emergency_offer() -> Dictionary:
	var shortage := minimum_refill_cost()-credits
	if shortage <= 0:
		return {}
	shortage -= sellable_value()
	if shortage <= 0:
		return {}
	var candidates := []
	for id in cargo:
		var extra := sale_limit(id)-trade_limit(id,false)
		var value := maxi(1,floori(minf(items[id].base,prices[ports[port].id][id])*rules["emergency percent"]/100.0))
		for i in mini(extra,shortage):
			candidates.append({"id":id,"value":value})
	candidates.sort_custom(func(a,b): return a.value < b.value)
	var sale := {}
	var total := 0
	while total < shortage and not candidates.is_empty():
		# Largest first minimises units. Use the cheapest sufficient final unit.
		var index := 0
		while index+1 < candidates.size() and candidates[index].value < shortage-total:
			index += 1
		var unit: Dictionary = candidates.pop_at(index)
		sale[unit.id] = sale.get(unit.id,0)+1
		total += unit.value
	if total < shortage:
		return {}
	var cost := 0
	var known := true
	for id in sale:
		known = known and unknown_units(id)==0
		cost += allocated_cost(id,sale[id])
	return {"units":sale,"total":total,"margin":total-cost,"known":known,"revision":revision}

func accept_emergency(order: Dictionary) -> bool:
	if order.is_empty() or order != emergency_offer():
		return false
	for id in order.units:
		remove_units(id,order.units[id])
	credits += order.total
	if order.known:
		stats.margin += order.margin
	stats.trades += 1
	revision += 1
	log_entry("Emergency sale   +%d CR" % order.total)
	return true

func stranded() -> bool:
	var available := credits+sellable_value()
	if available >= minimum_refill_cost() or not emergency_offer().is_empty():
		return false
	# Only residual units can fund a refill through the optional broker.
	for id in cargo:
		var qty := mini(broker_limit(id),int(cargo[id])-trade_limit(id,false))
		available += int(broker_quote(id,qty).get("net",0))
	if available>=minimum_refill_cost():
		return false
	return not can_sell_equipment()

func can_sell_equipment() -> bool:
	# The yard is optional. A player may clear assignments before selling a hold.
	var candidates := modules.duplicate()
	if hull!="starter":
		candidates.append("starter")
	for id in candidates:
		var order := yard_quote(id)
		var can_clear: bool = id=="hidden" and not concealed.is_empty()
		if (order.reason.is_empty() or can_clear) and order.balance>=order.reserve:
			return true
	return false

func dock_screen(normal: String) -> String:
	if not emergency_offer().is_empty():
		return "rescue"
	return "over" if stranded() else normal

func snapshot(key: String) -> Dictionary:
	var rows := {}
	for id in items:
		var row := depth_at(key,id)
		if id in markets[key].offers or row.wanted > 0:
			rows[id] = row
	return {"time":completed,"rows":rows}

func observed(index: int) -> Dictionary:
	var key: String = ports[index].id
	return snapshot(key) if index == port else reports.get(key,{})

func report_status(index: int) -> String:
	var cost := report_cost()
	if index == port or reports.get(ports[index].id,{}).get("time",-1)==completed:
		return "Current"
	if credits < cost:
		return "Insufficient cash"
	if cost>0 and credits-cost < minimum_refill_cost():
		return "Keep refuel cash"
	return ""

func buy_report(index: int) -> bool:
	if index < 0 or index >= ports.size() or not report_status(index).is_empty():
		return false
	var cost := report_cost()
	credits -= cost
	stats.fees += cost
	reports[ports[index].id] = snapshot(ports[index].id)
	revision += 1
	log_entry("Report • %s   −%d CR" % [ports[index].name,cost] if cost else "Scanned "+str(ports[index].name))
	return true

func cargo_bid(observation: Dictionary, index: int, id: String) -> int:
	if not observation.rows.has(id) or law(index,id,"sale")=="prohibited":
		return 0
	var row: Dictionary = observation.rows[id]
	var qty := sale_limit(id) if index==port else int(cargo[id])
	return fill(row,mini(row.wanted,qty),false).total

func cargo_estimate(observation: Dictionary, index: int) -> int:
	var total := 0
	for id in cargo:
		total += cargo_bid(observation,index,id)
	return total

# Work on an isolated voyage until the player has finished the trip.
func prepare_trip(to: int, licensed := false, insured := false):
	if to < 0 or to >= ports.size() or port == to or fuel < fuel_cost(to):
		return null
	if laws.is_empty():
		return null
	var plan := crossing(to,licensed,insured)
	if plan.fee+plan.premium > credits or (insured and plan.premium==0):
		return null
	var trip = get_script().new(self)
	trip.passage = plan
	trip.passage.departure_units = cargo.duplicate()
	trip.hull = hull
	trip.starter_capacity = starter_capacity
	trip.modules = modules.duplicate()
	trip.concealed = concealed.duplicate()
	trip.premiums_paid = premiums_paid+plan.premium
	trip.claims_paid = claims_paid
	trip.last_claim = last_claim
	trip.clearance = plan.covered.duplicate()
	trip.heat = heat
	trip.reputation = reputation
	trip.broker_used = broker_used.duplicate(true)
	for key in broker_used:
		for id in broker_used[key]:
			trip.broker_used[key][id] = maxi(0,broker_used[key][id]-1)
	trip.rng.state = rng.state
	trip.origin_revision = revision
	trip.completed = completed + 1
	trip.imported = imported
	trip.lots = lots.duplicate(true)
	trip.effects = effects.duplicate(true)
	trip.stats = stats.duplicate()
	trip.history = history.duplicate()
	trip.credits = credits-plan.fee-plan.premium
	trip.stats.fees += plan.fee+plan.premium
	trip.fuel = fuel - fuel_cost(to)
	trip.port = to
	trip.log_entry("Flight from %s   −%d fuel" % [ports[port].name,fuel_cost(to)])
	if plan.fee:
		trip.log_entry("One-trip permit   −%d CR" % plan.fee)
	if insured:
		trip.log_entry("Cargo insurance • %d CR basis   −%d CR" % [plan.policy.basis,plan.premium])
	for id in plan.hidden:
		trip.log_entry("Concealed %d × %s" % [plan.hidden[id],items[id].name])
	if not grace.is_empty():
		trip.log_entry("Legacy declaration expired on arrival")
	if plan.exposed.is_empty() and plan.hidden.is_empty():
		trip.change_heat(-5,"Legal passage")
	else:
		for id in plan.exposed:
			trip.log_entry("Undeclared %d × %s" % [plan.exposed[id],items[id].name])
	trip.capacity = capacity
	trip.cargo = cargo.duplicate()
	trip.prices = prices.duplicate(true)
	trip.market_rng.state = market_rng.state
	trip.markets = markets.duplicate(true)
	trip.reports = reports.duplicate(true)
	trip.reports[ports[port].id] = snapshot(ports[port].id)
	trip.bulletin = bulletin.duplicate()
	trip.jumps = (jumps+1)%int(rules["market refresh jumps"])
	trip.advance_markets()
	if trip.rng.randf() < float(rules["arrival event chance"]):
		var roll: int = trip.rng.randi_range(0,5+plan.weight)
		trip.event(EVENTS[roll if roll<7 else 0])
	return trip

func commit_trip(trip) -> bool:
	if trip == null or trip.origin_revision != revision or trip.port == port or not trip.offer.is_empty():
		return false
	revision += 1
	concealed = trip.concealed.duplicate()
	premiums_paid = trip.premiums_paid
	claims_paid = trip.claims_paid
	last_claim = trip.last_claim
	heat = trip.heat
	reputation = trip.reputation
	broker_used = trip.broker_used
	clearance = trip.clearance
	grace = {}
	fuel = trip.fuel
	completed = trip.completed
	stats = trip.stats
	history = trip.history
	lots = trip.lots
	effects = trip.effects
	port = trip.port
	if not trip.news.is_empty():
		log_entry(trip.news + "   " + trip.report)
	credits = trip.credits
	prices = trip.prices
	markets = trip.markets
	market_rng.state = trip.market_rng.state
	reports = trip.reports
	bulletin = trip.bulletin
	stock = trip.stock
	cargo = trip.cargo
	jumps = trip.jumps
	rng.state = trip.rng.state
	news = trip.news
	report = trip.report
	return true

func in_transit() -> bool:
	return news in ["Pirate Ambush", "Engine Malfunction", "Crew Mutiny", "Lost Cargo"]

func remove_units(id: String, units: int, newest := false):
	if not newest:
		for protection in [grace,clearance]:
			if protection.has(id):
				protection[id] -= units
				if protection[id]<=0:
					protection.erase(id)
	var known := mini(units,lots.get(id,{}).get("units",0)) if newest else maxi(0,units-unknown_units(id))
	if known > 0:
		lots[id].cost -= allocated_cost(id,known+unknown_units(id))
		lots[id].units -= known
		if lots[id].units == 0:
			lots.erase(id)
	cargo[id] -= units
	if concealed.has(id):
		concealed[id] = mini(concealed[id],cargo[id])
		if concealed[id]<=0:
			concealed.erase(id)
	if cargo[id] <= 0:
		cargo.erase(id)

func random_cargo() -> String:
	var roll := rng.randi_range(1,cargo_load())
	for id in cargo:
		roll -= int(cargo[id])
		if roll<=0:
			return id
	return ""

func mark_effect(id: String, title: String):
	var place: String = ports[port].id
	if not effects.has(place):
		effects[place] = {}
	effects[place][id] = title
	markets[place].expiry[id] = completed+int(rules["local event jumps"])

func event(title: String):
	encounter_result = {}
	inspection_result = {}
	news = title
	report = ""
	offer = {}
	if title=="Customs Shake-Down" and not passage.is_empty() and (not passage.exposed.is_empty() or not passage.covered.is_empty()):
		offer = passage.duplicate(true)
		return
	match title:
		"Merchant Strike":
			encounter_result.prices = {}
			for id in stock:
				var previous := price(id)
				mark_effect(id,title)
				encounter_result.prices[id] = [previous,price(id)]
			report = "Strike pricing on listed goods for %d jumps." % rules["local event jumps"]
		"Market Glut":
			var id = stock[rng.randi_range(0, stock.size() - 1)]
			var previous := price(id)
			mark_effect(id,title)
			encounter_result = {"item":id,"previous":previous,"current":price(id)}
			report = "%s glut, %d to %d credits." % [items[id].name,previous,price(id)]
		"Lost Cargo":
			encounter_result = {"item":"","units":0,"claim":0}
			report = "Your hold was empty. Nothing was lost."
			if not cargo.is_empty():
				var id = random_cargo()
				var units := mini(cargo[id], rules["Lost Cargo units"])
				stats.lost += units
				remove_units(id, units)
				encounter_result.item = id
				encounter_result.units = units
				report = "Lost %d %s in transit." % [units, items[id].name]
				pay_claim(id)
		_:
			var base := rng.randi_range(rules[title+" base minimum"], rules[title+" base maximum"])
			var fraction := rng.randf_range(rules[title+" wealth minimum"], rules[title+" wealth maximum"])
			var bill := mini(credits, maxi(base, int(credits * fraction)))
			var item := ""
			if title == "Pirate Ambush" and not cargo.is_empty():
				item = random_cargo()
			var win := floori(bill * rules[title+" success percent"] / 100.0)
			var loss := mini(credits, floori(bill * rules[title+" failure percent"] / 100.0))
			if not item.is_empty():
				loss = bill
			if bill == win and bill == loss and item.is_empty():
				report = "No credits aboard. Nothing was taken."
				return
			offer = {"bill":bill, "win":win, "loss":loss, "item":item,
				"wins":int(rules[title+" wins"]), "total":int(rules[title+" outcomes"])}
			if title=="Pirate Ambush" and "defense" in modules:
				offer.wins = clampi(upgrades.defense.effect,2,3)
				offer.total = 4
			if title=="Crew Mutiny" and "crew" in modules:
				offer.wins = clampi(upgrades.crew.effect,6,7)
				offer.total = 8

func resolve(risk: bool):
	if offer.is_empty():
		return
	if offer.has("exposed"):
		resolve_customs("declare" if offer.exposed.is_empty() else ("forge" if risk else "surrender"))
		return
	var paid: int = offer.bill
	var lost := ""
	var outcome := "Payment accepted."
	var success := true
	if risk:
		success = rng.randi_range(1, offer.total) <= int(offer.wins)
		paid = offer.win if success else offer.loss
		var results := {
			"Pirate Ambush":["Escaped.", "Escape failed."],
			"Engine Malfunction":["Patch held.", "Patch failed."],
			"Crew Mutiny":["Deal reached.", "Talks failed."],
			"Customs Shake-Down":["Bluff worked.", "Bluff called."]}
		outcome = results[news][0 if success else 1]
		if not success and not offer.item.is_empty():
			lost = " Lost 1 %s." % items[offer.item].name
			stats.lost += 1
			remove_units(offer.item, 1)
	stats.fees += paid
	credits -= paid
	encounter_result = {"bill":offer.bill,"item":offer.item,"paid":paid,"risk":risk,"success":success,
		"outcome":outcome.trim_suffix("."),"units":0 if lost.is_empty() else 1,"claim":0}
	report = "%s %d credits paid.%s" % [outcome, paid, lost]
	if not lost.is_empty():
		pay_claim(offer.item)
	offer = {}

func save(screen: String) -> bool:
	var data := {"version":6,"hull":hull,"modules":modules,"starter_capacity":starter_capacity,
		"concealed":concealed,"premiums_paid":premiums_paid,"claims_paid":claims_paid,"last_claim":last_claim,
		"heat":heat,"reputation":reputation,"grace":grace,
		"clearance":clearance,"broker_used":broker_used, "markets":markets,"reports":reports,"bulletin":bulletin,
		"market_state":str(market_rng.state),"lots":lots, "stats":stats, "history":history, "fuel":fuel,
		"completed":completed, "imported":imported, "effects":effects, "random_state":str(rng.state),
		"port":port, "credits":credits, "capacity":capacity, "cargo":cargo, "prices":prices, "stock":stock, "jumps":jumps, "news":news, "report":report, "screen":screen}
	if FileAccess.file_exists(save_path):
		var previous = JSON.parse_string(FileAccess.get_file_as_string(save_path))
		if previous is Dictionary and whole(previous.get("version"),1,5):
			var backup := save_path + ".v%d" % previous.version
			if not FileAccess.file_exists(backup):
				if DirAccess.copy_absolute(save_path,backup) != OK:
					return false
			if FileAccess.get_sha256(backup) != FileAccess.get_sha256(save_path):
				return false
		elif previous is Dictionary and previous.get("version",0) is float and previous.version > 6:
			return false
	var temp := save_path + ".%d.tmp" % OS.get_process_id()
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return false
	# Cargo draw order must survive a save/load round trip.
	file.store_string(JSON.stringify(data,"",false))
	file.flush()
	var written := file.get_error() == OK
	file.close()
	if written and valid(JSON.parse_string(FileAccess.get_file_as_string(temp))):
		if DirAccess.rename_absolute(temp,save_path) == OK:
			return true
	DirAccess.remove_absolute(temp)
	return false

func whole(value, minimum: int, maximum: int) -> bool:
	return typeof(value) in [TYPE_FLOAT, TYPE_INT] and value == floor(value) and value >= minimum and value <= maximum

func valid(data) -> bool:
	if ships.is_empty() or laws.is_empty() or not data is Dictionary or not whole(data.get("version"),1,6) or not whole(data.get("port"), 0, ports.size()-1):
		return false
	if not whole(data.get("credits"), 0, 2147483647) or not whole(data.get("capacity"), 1, 2147483647) or not whole(data.get("jumps"), 0, int(rules["market refresh jumps"])-1):
		return false
	if data.get("screen") not in ["port","travel","over","rescue"] or not data.get("news") is String or not data.get("report") is String:
		return false
	if not data.get("prices") is Dictionary or not data.get("cargo") is Dictionary or not data.get("stock") is Array or data.stock.size() != int(rules["local goods"] + rules["imported goods"]):
		return false
	var listed := {}
	for id in data.stock:
		if not items.has(id) or listed.has(id):
			return false
		listed[id] = true
	if data.prices.size() != ports.size():
		return false
	for place in ports:
		var quotes = data.prices.get(place.id)
		if not quotes is Dictionary or quotes.size() != items.size():
			return false
		for id in items:
			if not whole(quotes.get(id), 1, 2147483647):
				return false
	var load_total := 0
	for id in data.cargo:
		if not items.has(id) or not whole(data.cargo[id], 1, int(data.capacity)):
			return false
		load_total += int(data.cargo[id])
	return load_total <= int(data.capacity) and (data.version == 1 or valid_progress(data))

func stat_key(data: Dictionary, key: String) -> String:
	# Retain previous travel spending in upgraded voyages.
	return "fares" if data.version == 2 and key == "fuel_spent" else key

func valid_depth(row) -> bool:
	if not row is Dictionary:
		return false
	if not whole(row.get("supply"),1,10000) or not whole(row.get("demand"),1,10000):
		return false
	if row.has("normal") and not whole(row.normal,1,int(row.demand)):
		return false
	return whole(row.get("available"),0,int(row.supply)) and whole(row.get("wanted"),0,int(row.demand))

func valid_markets(data: Dictionary) -> bool:
	var state = data.get("market_state")
	if not state is String or not state.is_valid_int() or str(state.to_int()) != state:
		return false
	var signal_data = data.get("bulletin")
	if not signal_data is Dictionary or not whole(signal_data.get("index"),0,bulletins.size()-1):
		return false
	if not whole(signal_data.get("begins"),0,int(data.completed)+int(rules["news lead"])):
		return false
	if signal_data.get("ends") != signal_data.begins+bulletins[signal_data.index].duration or signal_data.ends <= data.completed:
		return false
	if not data.get("markets") is Dictionary or data.markets.size()!=ports.size() or not data.get("reports") is Dictionary:
		return false
	for place in ports:
		var market = data.markets.get(place.id)
		if not market is Dictionary or not market.get("depth") is Dictionary or market.depth.size()!=items.size():
			return false
		if not whole(market.get("rotation"),int(data.completed)+1,int(data.completed)+int(rules["market refresh jumps"])):
			return false
		if not market.get("offers") is Array or market.offers.size()!=data.stock.size():
			return false
		for id in market.offers:
			if not items.has(id) or market.offers.count(id)!=1:
				return false
		if not market.get("expiry") is Dictionary or market.expiry.size()!=data.effects.get(place.id,{}).size():
			return false
		for id in market.expiry:
			if not data.effects[place.id].has(id) or not whole(market.expiry[id],int(data.completed)+1,2147483647):
				return false
		for id in items:
			if not valid_depth(market.depth.get(id)):
				return false
	for key in data.reports:
		var record = data.reports[key]
		if not profiles.has(key) or not record is Dictionary or not record.get("rows") is Dictionary:
			return false
		if not whole(record.get("time"),0,int(data.completed)):
			return false
		for id in record.rows:
			var row = record.rows[id]
			if not items.has(id) or not valid_depth(row) or not whole(row.get("base"),1,2147483647):
				return false
	return data.markets[ports[data.port].id].offers == data.stock

func valid_progress(data: Dictionary) -> bool:
	if data.version >= 3 and not whole(data.get("fuel"),0,tank_capacity()):
		return false
	if not whole(data.get("completed"),0,2147483647) or not data.get("imported") is bool:
		return false
	var state = data.get("random_state")
	if not state is String or not state.is_valid_int() or str(state.to_int()) != state:
		return false
	if not data.get("history") is Array or data.history.size() > HISTORY_LIMIT:
		return false
	for entry in data.history:
		if not entry is String or entry.length() > 512:
			return false
	for field in ["stats","lots","effects"]:
		if not data.get(field) is Dictionary:
			return false
	for key in EMPTY_STATS:
		var minimum := -9007199254740991 if key == "margin" else 0
		if not whole(data.stats.get(stat_key(data,key)),minimum,9007199254740991):
			return false
	for id in data.lots:
		var lot = data.lots[id]
		if not lot is Dictionary or not whole(lot.get("units"),1,int(data.cargo.get(id,0))):
			return false
		if not whole(lot.get("cost"),int(lot.units),9007199254740991):
			return false
	for place in data.effects:
		if not ports.any(func(p): return p.id == place) or not data.effects[place] is Dictionary:
			return false
		for id in data.effects[place]:
			if not items.has(id) or data.effects[place][id] not in ["Merchant Strike","Market Glut"]:
				return false
	return (data.version < 4 or valid_markets(data)) and (data.version < 5 or valid_customs(data)) and (data.version < 6 or valid_ship(data))

func load_slot() -> String:
	return restore() if FileAccess.file_exists(save_path) else restore_legacy()

func restore() -> String:
	if not FileAccess.file_exists(save_path):
		return ""
	var data = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	return restore_data(data)

func restore_data(data) -> String:
	if not valid(data):
		return ""
	revision += 1
	fuel = int(data.fuel) if data.version >= 3 else (0 if data.screen == "over" else tank_capacity())
	completed = int(data.get("completed",0))
	imported = data.get("imported",true)
	history = data.get("history",[])
	effects = data.get("effects",{})
	lots = data.get("lots",{})
	stats = EMPTY_STATS.duplicate()
	if data.version >= 2:
		rng.state = data.random_state.to_int()
		for key in stats:
			stats[key] = int(data.stats[stat_key(data,key)])
		for lot in lots.values():
			lot.units = int(lot.units)
			lot.cost = int(lot.cost)
	else:
		rng.seed = JSON.stringify(data).hash()
	port = int(data.port)
	credits = int(data.credits)
	capacity = int(data.capacity)
	reset_ship(capacity)
	if data.version>=6:
		hull = data.hull
		starter_capacity = int(data.starter_capacity)
		modules = data.modules.duplicate()
		concealed = data.concealed.duplicate()
		for id in concealed:
			concealed[id] = int(concealed[id])
		claims_paid = int(data.claims_paid)
		premiums_paid = int(data.premiums_paid)
		last_claim = int(data.last_claim)
	jumps = int(data.jumps)
	cargo = data.cargo
	prices = data.prices
	normalize_units()
	stock = data.stock
	news = data.news
	report = data.report
	reset_customs()
	if data.version >= 5:
		heat = int(data.heat)
		reputation = int(data.reputation)
		grace = data.grace
		clearance = data.clearance
		broker_used = data.broker_used.duplicate(true)
		for usage in broker_used.values():
			for id in usage:
				usage[id] = int(usage[id])
	else:
		grace = cargo.duplicate()
		clearance = cargo.duplicate()
	if data.version >= 4:
		markets = data.markets
		reports = data.reports
		bulletin = data.bulletin
		market_rng.state = data.market_state.to_int()
		for key in bulletin:
			bulletin[key] = int(bulletin[key])
		for observation in reports.values():
			observation.time = int(observation.time)
			for row in observation.rows.values():
				for field in row:
					row[field] = int(row[field])
		for market in markets.values():
			market.rotation = int(market.rotation)
			for key in market.expiry:
				market.expiry[key] = int(market.expiry[key])
			for row in market.depth.values():
				for key in row:
					row[key] = int(row[key])
		stock_visit()
	else:
		initialize_markets(true)
	if data.screen == "over":
		return "over"
	return dock_screen("travel" if data.screen == "travel" else "port")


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
	var previous_state := market_rng.state
	market_rng.seed = JSON.stringify(old).hash()
	var offered := assortment(ports[index])
	market_rng.state = previous_state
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
