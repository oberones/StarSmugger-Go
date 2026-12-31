extends Node

var game
var steps := []
var measurements := []
var output := ""
var capture_dir := ""

func stage(label: String):
	if capture_dir.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(capture_dir.path_join(label+".png"))

func record(step: String, passed: bool, detail: String):
	steps.append({"step":step,"passed":passed,"detail":detail})

func measure(group: String, name: String, observed: int, unit := ""):
	measurements.append({"group":group,"name":name,"observed":observed,"unit":unit})

func measure_routes_and_stock(run):
	var local_count := 0
	for id in run.stock:
		if run.items[id].rarity == run.ports[run.port].zone:
			local_count += 1
	measure("market","local goods",local_count)
	measure("market","imported goods",run.stock.size() - local_count)
	# Use independent voyages so these completed trips cannot change the player's test flight.
	var fuel_cost_names := ["same zone fuel","adjacent zone fuel","two zone fuel"]
	var measured := {}
	for to in run.ports.size():
		var distance: int = run.difference(to)
		if to == run.port or measured.has(distance):
			continue
		var trip = game.Voyage.new()
		trip.rng.seed = 12
		trip.start()
		trip.port = run.port
		var before: int = trip.fuel
		if trip.commit_trip(trip.prepare_trip(to)) and trip.news.is_empty():
			measure("travel",fuel_cost_names[distance],before - trip.fuel,"units")
			measured[distance] = true

func tap(id: String) -> bool:
	var button = game.buttons.get(id)
	if not is_instance_valid(button) or button.disabled or not button.is_visible_in_tree():
		return false
	var point: Vector2 = button.get_global_transform_with_canvas() * (button.size * 0.5)
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	get_viewport().push_input(motion,true)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		get_viewport().push_input(event,true)
	return true

func key(code: Key):
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		get_viewport().push_input(event,true)

func check_travel_panel():
	var run = game.run
	var balance: int = run.fuel
	var original: int = game.destination
	var fits := true
	var controls := true
	for fuel in [balance, 0]:
		run.fuel = fuel
		game.destination = 0
		game.show_screen("travel")
		game.buttons.next.grab_focus()
		for i in run.ports.size():
			var fuel_cost: int = run.fuel_cost(i)
			var preview = game.surface.get_node("DestinationPreview")
			fits = fits and preview.texture.resource_path=="res://content/Ports/%sPreview.png" % run.ports[i].id
			fits = fits and game.surface.get_node("DestinationName").text==run.ports[i].name.to_upper()
			fits = fits and game.surface.get_node("RouteCost").text=="%d units" % fuel_cost
			var balance_text: String = game.surface.get_node("RouteBalance").text
			if i==run.port:
				fits = fits and balance_text=="Already at this port"
			elif fuel_cost>fuel:
				fits = fits and balance_text=="Need %d more fuel" % (fuel_cost-fuel)
			else:
				fits = fits and balance_text=="%d fuel after arrival" % (fuel-fuel_cost)
			for node in game.surface.get_children():
				if node is Label:
					fits = fits and game.FULL.encloses(node.get_rect())
					fits = fits and node.get_visible_line_count()==node.get_line_count()
			controls = controls and game.destination == i and game.buttons.prev.disabled == (i == 0)
			controls = controls and game.buttons.next.disabled == (i == run.ports.size()-1)
			controls = controls and game.buttons.has("depart") == (fuel_cost > 0 and fuel_cost <= fuel)
			controls = controls and get_viewport().gui_get_focus_owner() != null
			await stage("route-%d-%d" % [fuel,i])
			key(KEY_RIGHT)
		controls = controls and game.destination == run.ports.size()-1
		key(KEY_LEFT)
		controls = controls and game.destination == run.ports.size()-2
	run.fuel = balance
	tap("back")
	record("route display",fits,"All destinations fit the readout with normal and zero fuel.")
	record("route controls",controls and game.screen == "port","Checked arrows, focus, route limits, Travel availability and Back.")
	game.destination = original
	game.show_screen("travel")

func standard_menu_after_loss() -> bool:
	return game.screen == "menu" and game.suspended.is_empty() and not game.buttons.has("resume") \
		and not game.buttons.has("SaveGame") and game.buttons.LoadGame.has_focus()

func finish():
	var file := FileAccess.open(output,FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"version":1,"steps":steps,"measurements":measurements},"  "))
		file.close()
	if FileAccess.file_exists(game.run.save_path):
		DirAccess.remove_absolute(game.run.save_path)
	get_tree().quit(0 if file and steps.all(func(s): return s.passed) else 1)

func check_trade_panel(item: String):
	var run = game.run
	var balance: int = run.credits
	var price: int = run.price(item)
	var other := ""
	for id in run.stock:
		if id != item and run.price(id) <= 6 * price:
			other = id
			break
	run.credits = 6 * price
	run.cargo[other] = run.capacity - 3
	game.open_market()
	tap("row_"+item)
	tap("max")
	await stage("trade-max")
	record("maximum preview",game.trade_quantity == 3 and game.buttons.plus.disabled
		and game.surface.get_node("TradeLimit").text=="Afford 6  /  Max 3"
		and game.surface.get_node("TradeBalance").text=="%d CR" % (3*price)
		and game.surface.get_node("TradeLoad").text=="30 / 30"
		and game.buttons.confirm.accessibility_name=="Buy 3  ·  %d CR" % (3*price),
		"Six affordable, three fit. Preview shows the exact total, balance and hold.")
	tap("row_"+other)
	var reset: bool = game.trade_quantity == 1
	tap("sell")
	tap("max")
	tap("buy")
	reset = reset and game.trade_quantity == 1
	tap("row_"+item)
	tap("max")
	tap("cancel")
	record("reset preview",reset and game.trade_quantity == 1 and run.credits == 6*price
		and run.cargo == {other:27},"Changing goods, toggling and cancelling discard unconfirmed quantities.")
	tap("sell")
	record("empty sale",game.buttons.confirm.disabled and game.buttons.max.disabled
		and game.surface.get_node("TradePreview").text == "None in hold","No sale without inventory.")
	tap("buy")
	game.buttons.max.grab_focus()
	key(KEY_ENTER)
	game.buttons.confirm.grab_focus()
	key(KEY_ENTER)
	await stage("trade-receipt")
	record("purchase receipt",game.screen=="receipt" and game.buttons["continue"].has_focus()
		and not game.buttons.has("confirm"),"The receipt cannot submit the previous order.")
	key(KEY_ENTER)
	var refreshed: bool = game.buttons["row_"+item].has_focus()
	for id in run.stock:
		refreshed = refreshed and game.surface.get_node("Depth_"+id).text==str(run.depth(id).available)
		refreshed = refreshed and game.surface.get_node("Held_"+id).text==str(run.cargo.get(id,"–"))
	record("full hold",refreshed and run.credits == 3*price and run.cargo.get(item) == 3
		and game.buttons.confirm.disabled and game.surface.get_node("TradePreview").text == "Hold full",
		"Keyboard purchase refreshes all rows and restores focus to the selected good.")
	tap("sell")
	tap("max")
	await stage("trade-sell")
	var selling: bool = game.surface.get_node("CostBasis").text.contains("Margin +0 CR") and game.trade_quantity == 3 and run.credits == 3*price and run.cargo.get(item) == 3
	tap("confirm")
	record("sell all",selling and run.cargo == {other:27} and run.credits == 6*price
		and game.screen=="receipt" and game.preview_order.qty==3 and not game.preview_order.buying,"Sell All affects only the selected good.")
	tap("continue")
	run.cargo.clear()
	run.credits = price - 1
	tap("buy")
	record("insufficient credits",game.buttons.max.disabled and game.buttons.confirm.disabled
		and game.surface.get_node("TradePreview").text == "Not enough credits","Explain an unaffordable purchase.")
	run.credits = balance
	game.open_market()

func fly(bridge, path: String):
	game = bridge
	output = path
	var args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	var opt := args.find("--capture-stages")
	if opt >= 0 and opt+1 < args.size():
		capture_dir = args[opt+1]
	await get_tree().process_frame
	await stage("menu")
	var initial_focus: bool = game.buttons.NewGame.has_focus()
	key(KEY_TAB)
	record("menu",initial_focus and game.buttons.Quit.has_focus() and not game.buttons.has("SaveGame")
		and game.buttons.LoadGame.disabled and not game.buttons.LoadGame.tooltip_text.is_empty(),
		"New Game starts focused and Tab skips unavailable Load.")
	key(KEY_ENTER)
	var cancel_focus: bool = game.buttons.cancel.has_focus() and game.buttons.size()==2
	key(KEY_ESCAPE)
	record("cancel quit",cancel_focus and game.buttons.Quit.has_focus(),"Escape dismisses Quit and restores focus.")
	# Only write to the self-test slot, never the player's save.
	var invalid := FileAccess.open(game.run.save_path,FileAccess.WRITE)
	invalid.store_string("{}")
	invalid.close()
	game.show_screen("menu")
	tap("LoadGame")
	var unavailable: bool = game.buttons.has("return") and game.buttons.size()==1
	key(KEY_ESCAPE)
	record("invalid save",unavailable and game.buttons.LoadGame.has_focus()
		and FileAccess.get_file_as_string(game.run.save_path)=="{}","Unreadable slot is preserved and the error can be dismissed.")
	DirAccess.remove_absolute(game.run.save_path)
	game.show_screen("menu")
	tap("NewGame")
	await stage("new-voyage")
	key(KEY_RIGHT)
	key(KEY_ENTER)
	await get_tree().create_timer(0.48).timeout
	if game.screen != "port":
		record("start",false,"New Game did not open a port.")
		finish()
		return
	await stage("port")
	key(KEY_ESCAPE)
	await stage("paused")
	var stable: bool = game.buttons.resume.has_focus() and game.buttons.LoadGame.disabled
	tap("SaveGame")
	tap("cancel")
	stable = stable and not FileAccess.file_exists(game.run.save_path) and game.buttons.SaveGame.has_focus()
	tap("SaveGame")
	tap("confirm")
	await stage("saved")
	var saved: bool = game.buttons["return"].has_focus()
	key(KEY_ESCAPE)
	saved = saved and not game.buttons.LoadGame.disabled
	key(KEY_ESCAPE)
	var resumed: bool = game.screen == "port"
	key(KEY_ESCAPE)
	tap("resume")
	record("paused menu",stable and saved and resumed and game.screen == "port",
		"Save requires confirmation, shows the receipt and enables Load. Escape and Resume return to port.")
	game.suspended = ""
	game.show_screen("menu")
	await stage("continue-voyage")
	var can_continue: bool = game.buttons.LoadGame.has_focus() and game.buttons.LoadGame.accessibility_name=="Continue"
	key(KEY_ENTER)
	record("continue voyage",can_continue and game.screen=="port","Continue loads the existing save directly.")
	await check_port_services()
	await check_trader_flow()
	await check_market_board()
	await check_route_selector()
	var run = game.run
	var from: int = run.port
	var starting_credits: int = run.credits
	measure("start","starting credits",starting_credits,"credits")
	measure("start","cargo capacity",run.capacity,"units")
	measure("start","starting cargo",run.cargo_load(),"units")
	measure_routes_and_stock(run)
	var matched := 0
	for sample in measurements:
		if sample.observed == run.rules.get(sample.name):
			matched += 1
	record("rules",matched == 8 and measurements.size() == 8,
		"%d of 8 starting, market and fuel measurements matched the mechanics sheet." % matched)
	await check_fuel()
	tap("market")
	await stage("trade-prompt")
	game.buttons.back.grab_focus()
	key(KEY_TAB)
	record("trade strip",game.buttons.board.has_focus() and game.buttons.back.get_rect().end.x<game.buttons.board.position.x,
		"Tab moves from Back to port to Market board.")
	var item := ""
	for id in run.stock:
		if run.items[id].rarity == 0 and run.trade_limit(id,true) >= 2:
			item = id
			break
	var price: int = run.price(item)
	var original_depth: Dictionary = run.markets[run.ports[from].id].depth[item].duplicate()
	await check_trade_panel(item)
	run.markets[run.ports[from].id].depth[item] = original_depth.duplicate()
	await check_accounts(item)
	run.markets[run.ports[from].id].depth[item] = original_depth
	await check_living_markets()
	await check_customs()
	await check_inspection_responses()
	await check_broker()
	await check_shipyard()
	await check_yard_catalogue()
	game.open_market()
	tap("row_"+item)
	tap("plus")
	tap("confirm")
	tap("continue")
	await stage("trader")
	var bought: bool = run.cargo.get(item,0) == 2 and run.credits == starting_credits-2*price
	tap("sell")
	tap("max")
	tap("minus")
	tap("confirm")
	tap("continue")
	tap("buy")
	tap("max")
	record("act",bought and run.cargo.get(item,0)==1 and run.credits==starting_credits-price,
		"Bought two units of %s at %d credits each, sold one and retained %d." % [run.items[item].name,price,run.cargo.get(item,0)])
	tap("back")
	record("back",game.screen == "port" and run.cargo.get(item,0)==1 and run.credits==starting_credits-price,
		"Back returned to port with the completed trades intact.")
	tap("market")
	tap("done")
	var verify = game.Voyage.new()
	verify.save_path = run.save_path
	var old_screen: String = verify.restore()
	record("save",old_screen == "travel" and verify.fuel == run.fuel and verify.lots == run.lots and verify.history == run.history and verify.stock == run.stock and verify.cargo == run.cargo and verify.credits == run.credits and verify.prices == run.prices,"Reopened the trading autosave and compared cargo, credits, all quotes and visit stock.")
	await check_travel_panel()
	if game.destination == run.port:
		tap("next")
	await stage("navigation")
	var to: int = game.destination
	var fuel_cost: int = run.fuel_cost(to)
	var before: int = run.fuel
	run.rules["arrival event chance"] = 0.0
	tap("depart")
	tap("launch")
	run.rules["arrival event chance"] = 0.3
	if game.screen != "flight":
		record("move",false,"Travel did not depart.")
		finish()
		return
	var x: float = game.ship.position.x
	var crossing: float = game.FULL.size.x - x
	var visible_time: float = run.duration(to) * crossing / (crossing - x)
	var first: float = game.flight_progress(0.25)
	var last: float = game.flight_progress(0.75)
	record("flight easing",first > 0.0 and first < 0.25 and is_equal_approx(first + last, 1.0)
		and game.flight_progress(0.5) == 0.5 and game.flight_progress(1.0) == 1.0,
		"Entry and exit ease symmetrically around the original midpoint.")
	var seen := {}
	# Uncorrected hull displacement measured in the six sprite cells.
	var hull_shift := [0, 0, -2, -4, -6, -8]
	var aligned := true
	while game.screen == "flight" and game.elapsed < 1.32:
		seen[game.ship.frame] = true
		var hull_x: float = game.ship.position.x + game.ship.offset.x + hull_shift[game.ship.frame]
		var expected_x: float = x + crossing * game.flight_progress(game.elapsed / visible_time)
		aligned = aligned and absf(hull_x - expected_x) < 0.01
		await get_tree().process_frame
	record("ship alignment",aligned,"Hull follows the eased path across the exhaust loop.")
	# Capture movement before waiting for a rendered frame. The ship is freed on arrival.
	if game.screen!="flight":
		record("move",false,"Flight finished before the movement sample.")
		finish()
		return
	var distance: float = game.ship.position.x - x
	var frame_advanced: bool = seen.size() > 1
	await stage("flight")
	if game.screen=="flight":
		key(KEY_SPACE)
	else:
		record("skip window",false,"Flight finished during capture. Repeat with a fixed frame rate.")
	var hud = game.surface.get_node_or_null("Cargo")
	record("move",distance>0 and frame_advanced and run.port==to and run.port!=from and run.fuel==before-fuel_cost and run.credits==starting_credits-price,
		"Ship moved %.1f pixels before skipping, used %d fuel and docked at %s." % [distance,fuel_cost,run.ports[run.port].name])
	record("hud",is_instance_valid(hud) and hud.is_visible_in_tree() and hud.text=="%d / %d" % [run.cargo_load(),run.capacity]
		and game.surface.get_node("Fuel").text=="%d / %d" % [run.fuel,run.tank_capacity()] and game.screen=="port",
		"%s at %s." % [game.status_text(),run.ports[run.port].name])
	key(KEY_ESCAPE)
	tap("LoadGame")
	key(KEY_ESCAPE)
	record("cancel load",game.buttons.LoadGame.has_focus() and game.suspended=="port","Cancelled load preserves the active port.")
	tap("LoadGame")
	tap("confirm")
	record("arrival save",game.screen=="port" and run.port==to and run.jumps==1,"Loaded the arrival autosave through the main menu.")
	# Exercise the original stranded-save flow using the isolated test slot.
	verify.restore()
	for i in verify.ports.size():
		if verify.ports[i].name.length() > verify.ports[verify.port].name.length():
			verify.port = i
	verify.stock_visit()
	verify.credits = 7
	verify.fuel = 0
	verify.cargo.clear()
	verify.lots.clear()
	verify.save("over")
	key(KEY_ESCAPE)
	tap("LoadGame")
	tap("confirm")
	var stranded_screen: bool = game.screen == "over" and run.stranded()
	var view = game.surface
	record("game over summary",view.get_node("FinalHull").text==run.ships[run.hull].name.to_upper()
		and view.get_node("FinalJumps").text=="1 JUMP" and view.get_node("FinalPort").text=="Stranded at "+run.ports[run.port].name
		and view.get_node("FinalCredits").text=="7 CR" and view.get_node("FinalCargo").text=="0 CR"
		and view.get_node("FinalRefuel").text=="15 CR" and view.get_node("FuelShortfall").text.begins_with("You need 8 more credits"),
		"The restored voyage shows its hull, lifetime jumps, port, balance and minimum top-up.")
	await stage("stranded")
	var over_focus: bool = game.buttons.restart.has_focus()
	key(KEY_RIGHT)
	over_focus = over_focus and game.buttons.menu.has_focus()
	key(KEY_LEFT)
	over_focus = over_focus and game.buttons.restart.has_focus()
	key(KEY_TAB)
	over_focus = over_focus and game.buttons.menu.has_focus()
	key(KEY_ENTER)
	record("game over focus",over_focus and standard_menu_after_loss(),"Tab and Enter selected Main Menu without restarting.")
	await stage("after-loss")
	tap("LoadGame")
	key(KEY_ESCAPE)
	record("game over escape",standard_menu_after_loss(),"Escape returned to the standard menu without a Save action.")
	tap("LoadGame")
	tap("menu")
	record("game over click",standard_menu_after_loss(),"Main Menu left the stranded save available to load.")
	tap("LoadGame")
	stranded_screen = stranded_screen and game.screen == "over" and run.credits == 7 and run.port == verify.port
	# Exercise partial fuel and a single market bid without touching the stranded save.
	run.port = 0
	run.fuel = 2
	run.credits = 2
	run.completed = 12
	run.bulletin.begins = 13
	run.effects.clear()
	run.markets.mercury.offers = ["alloy"]
	run.stock_visit()
	run.cargo = {"alloy":1}
	run.prices.mercury.alloy = 10
	run.markets.mercury.depth.alloy = {"supply":20,"available":20,"wanted":1,"demand":1}
	game.show_screen("over")
	view = game.surface
	record("game over shortfall",run.stranded() and view.get_node("FinalJumps").text=="12 JUMPS"
		and view.get_node("FinalCargo").text=="10 CR" and view.get_node("FinalRefuel").text=="13 CR"
		and view.get_node("FuelShortfall").text.begins_with("You need 1 more credit to"),
		"Partial fuel and the local bid reduce the shortfall to one credit.")
	await stage("stranded-cargo")
	game.load_game()
	key(KEY_ENTER)
	await get_tree().create_timer(0.48).timeout
	record("restart",stranded_screen and game.screen=="port" and run.credits==500,"Loaded a stranded voyage and pressed Enter to begin a new one.")
	await check_encounter_variants()
	await check_encounters()
	finish()


func check_encounter_variants():
	var original = game.run
	var run = game.Voyage.new()
	run.save_path = original.save_path+".variants"
	game.run = run
	for title in ["Pirate Ambush","Engine Malfunction","Crew Mutiny","Customs Shake-Down","Lost Cargo"]:
		run.rng.seed = 809
		run.start()
		run.rules["arrival event chance"] = 0.0
		run.port = 4
		run.stock_visit()
		run.credits = 1340
		run.fuel = 79
		run.cargo = {"void_silk":10}
		run.lots = {"void_silk":{"units":10,"cost":2200}}
		run.modules = ["defense","crew"]
		game.destination = 1
		for mode in ["pay","risk"] if title!="Lost Cargo" else ["insured","empty"]:
			if mode=="empty":
				run.cargo.clear()
				run.lots.clear()
			var covered: bool = mode=="insured" or (title=="Pirate Ambush" and mode=="risk")
			var trip = run.prepare_trip(1,false,covered)
			game.trip = trip
			game.skipped = true
			trip.event(title)
			var before: int = trip.credits
			game.present_encounter()
			if title=="Lost Cargo":
				var claim: int = trip.claim_value(trip.passage.policy.values.get("void_silk",0)) if covered else 0
				record("cargo "+mode,trip.credits==run.credits-trip.passage.premium+claim and trip.cargo_load()==(9 if covered else 0)
					and game.surface.get_node("EventClaim").text==game.encounter_money(claim) and game.buttons["continue"].has_focus(),
					"Damage report reflects the actual claim or empty hold.")
				await stage("cargo-"+mode)
				continue
			var offer: Dictionary = trip.offer.duplicate()
			if mode=="pay":
				record(title+" payment preview",game.buttons.pay.has_focus() and game.surface.get_node("EventBalance").text==game.encounter_money(before-offer.bill),
					"Guaranteed balance uses the original quote.")
				tap("confirm")
				record(title+" payment",trip.credits==before-offer.bill and trip.cargo==run.cargo and game.buttons.has("continue"),
					"Payment is applied once with no cargo lost.")
				continue
			tap("risk")
			if title in ["Pirate Ambush","Crew Mutiny"]:
				var odds := "3 in 4" if title=="Pirate Ambush" else "7 in 8"
				record(title+" equipment",game.surface.get_node("Option_risk").text.begins_with(odds),"Installed equipment changes the displayed chance.")
			if covered:
				var claim: int = trip.potential_claim(offer.item)
				record("insured preview",claim>0 and game.surface.get_node("EventClaim").text==game.encounter_money(claim),
					"Preview uses the policy valuation before arrival.")
				await stage("pirates-insured")
				var sample := RandomNumberGenerator.new()
				for seed_value in 128:
					sample.seed = seed_value
					if sample.randi_range(1,offer.total)>offer.wins:
						trip.rng.seed = seed_value
						break
				tap("confirm")
				record("insured loss",trip.cargo_load()==9 and trip.credits==before-offer.loss+claim
					and trip.encounter_result.claim==claim and trip.claims_paid==claim,"Failed escape takes one unit and pays one claim.")
				await stage("pirates-claim")
			else:
				tap("confirm")
	game.trip = null
	game.run = original
	game.show_screen("port")

func check_encounters():
	var run = game.run
	for title in run.EVENTS:
		var normal := []
		for skip in [false,true]:
			run.rng.seed = 42
			run.start()
			run.credits = 2000
			run.cargo = {"medigel":1}
			game.destination = (run.port + 1) % run.ports.size()
			var origin: int = run.port
			# Find a repeatable trip without changing the live odds or committing a preview.
			for seed_value in 512:
				run.rng.seed = seed_value
				if run.prepare_trip(game.destination).news == title:
					break
			game.depart()
			var trip = game.trip
			record(str(title)+" roll",trip.news==title,"Departure reproduces the preview.")
			if skip:
				game.elapsed = float(run.rules["skip delay"]) + 0.01
				game._process(0.0)
				if trip.in_transit():
					key(KEY_SPACE)
				else:
					tap("skip")
			else:
				game._process(game.crossing_time() * 0.51)
				if not trip.in_transit():
					record(title+" timing",game.screen=="flight","Arrival waits for docking.")
					game._process(run.duration(game.destination))
			var label := str(title) + (" skipped" if skip else " normal")
			var art = game.surface.get_node_or_null("EncounterArt")
			var paused: float = game.elapsed
			game._process(0.1)
			record(label,game.screen=="encounter" and art != null and art.texture != null
				and game.elapsed==paused and run.port==origin and run.credits==2000,"Modal freezes travel before commit.")
			if game.screen != "encounter":
				return
			if not skip:
				await stage(game.ENCOUNTERS[title].art)
			var offer: Dictionary = trip.offer.duplicate()
			key(KEY_ESCAPE)
			var blocked: bool = game.screen=="menu" and game.buttons.SaveGame.disabled
			key(KEY_ESCAPE)
			record(label+" pause",blocked and game.screen=="encounter" and trip.offer==offer,"Resume preserves the offer.")
			var story: Label = game.surface.get_node("EncounterStory")
			record(label+" layout",story.get_line_count()<=story.get_visible_line_count() and game.surface.has_node("EncounterTitle"),
				"Story fits the encounter panel.")
			if not offer.is_empty():
				var state: int = trip.rng.state
				var initial: int = trip.credits
				if skip:
					key(KEY_DOWN)
				else:
					tap("risk")
				key(KEY_ESCAPE)
				key(KEY_ESCAPE)
				record(label+" preview",game.buttons.risk.has_focus() and game.surface.get_node("EventWin").text==game.encounter_money(offer.win)
					and game.surface.get_node("EventLoss").text==game.encounter_money(offer.loss) and trip.rng.state==state
					and trip.offer==offer and trip.credits==initial,"Selection and pause preserve odds, wallet and RNG.")
				if skip:
					key(KEY_ENTER)
					record(label+" focus",game.buttons.confirm.has_focus() and trip.rng.state==state,"Keyboard confirmation is separate.")
					key(KEY_ENTER)
				else:
					await stage(game.ENCOUNTERS[title].art+"-preview")
					tap("confirm")
				var after: int = trip.rng.state
				key(KEY_ESCAPE)
				key(KEY_ESCAPE)
				game.confirm_response()
				record(label+" decision",trip.offer.is_empty() and game.buttons["continue"].has_focus() and after==trip.rng.state
					and game.surface.get_node("EventBalance").text==game.encounter_money(trip.credits),"Single outcome survives pause.")
				if not skip:
					await stage(game.ENCOUNTERS[title].art+"-result")
			elif title=="Merchant Strike":
				var matches := true
				for id in trip.stock:
					var prices: Array = trip.encounter_result.prices[id]
					matches = matches and prices[1]==trip.price(id) and game.surface.get_node("EventPrice_"+id).text=="%d → %d" % prices
				record(label+" prices",matches,"Every strike quote matches the local market.")
			elif title=="Market Glut":
				record(label+" glut",game.surface.get_node("EventPrice").text==game.encounter_money(trip.price(trip.encounter_result.item)),
					"The named commodity shows the new local price.")
			else:
				record(label+" damage",trip.cargo.is_empty() and game.surface.get_node("EventClaim").text=="0 CR","Single uninsured loss.")
			var balance: int = trip.credits
			var recap: String = trip.report
			tap("continue")
			if not skip and trip.in_transit():
				record(label+" resume",game.screen=="flight" and game.elapsed==paused,"Resumes the paused crossing.")
				game._process(run.duration(game.destination))
			record(label+" dock",game.screen=="port" and run.port==game.destination and run.news==title
				and run.report==recap and run.credits==balance and run.jumps==1,"One trip and one result.")
			var outcome := [run.credits,run.cargo,run.stock,run.prices,run.report,run.jumps]
			if skip:
				record(label+" parity",outcome==normal,"Skipping preserves the entire outcome.")
			else:
				normal = outcome.duplicate(true)
			game.load_game()
			record(label+" reload",game.screen=="port" and run.report==recap and run.credits==balance
				and run.cargo==trip.cargo and run.prices==trip.prices,"Autosave restores the outcome.")

	# Use the last fuel with no credits. Customs must be seen before game over.
	run.start()
	game.destination = (run.port+1)%run.ports.size()
	run.credits = 0
	run.fuel = run.fuel_cost(game.destination)
	run.rules["arrival event chance"] = 0.0
	game.depart()
	game.trip.event("Customs Shake-Down")
	game.skip_flight()
	record("zero cash notice",game.screen=="encounter" and game.buttons.has("continue")
		and not game.buttons.has("pay"),"Identical stakes show only Continue.")
	tap("continue")
	record("stranded arrival",game.screen=="over" and run.credits==0,"The notice precedes game over.")
	game.load_game()
	record("stranded reload",game.screen=="over" and run.news=="Customs Shake-Down","No replay after game over.")

func check_fuel():
	var original = game.run
	var run = game.Voyage.new()
	run.save_path = original.save_path + ".fuel"
	run.rng.seed = 51
	run.start()
	game.run = run
	game.show_screen("port")
	record("full tank",game.buttons.fuel.disabled and not tap("fuel") and game.screen=="port","Port disables refuelling at full capacity.")
	run.fuel = 10
	tap("ship")
	while game.destination < 7:
		key(KEY_RIGHT)
	record("empty route",not game.buttons.has("depart") and game.buttons.has("fuel"),"Credits alone cannot buy passage.")
	tap("fuel")
	await stage("refuel")
	key(KEY_DOWN)
	key(KEY_LEFT)
	record("pump preview",game.fuel_quantity==79 and game.surface.get_node("TankAfter").text=="89 / 100"
		and game.surface.get_node("PumpBalance").text=="421 CR","Keyboard previews tank and credits before paying.")
	key(KEY_RIGHT)
	key(KEY_UP)
	record("pump max",game.fuel_quantity==90 and game.buttons.max.disabled,"Tank capacity caps the order.")
	tap("exact")
	record("jump refill",game.fuel_quantity==run.fuel_cost(7)-10 and game.surface.get_node("FuelRange").text=="0 fuel left on arrival",
		"Set for jump adds only the shortfall.")
	key(KEY_M)
	tap("fuel-10")
	tap("fuel-1")
	tap("back")
	record("cancel refill",run.fuel==10 and run.credits==500 and game.destination==7,"Keep the selected port and wallet.")
	tap("fuel")
	tap("fuel-10")
	tap("refuel")
	record("refill receipt",game.fuel_quantity==0 and game.screen=="fuel" and game.surface.has_node("FuelReceipt") and not tap("refuel"),
		"After confirming, a second purchase requires a new quantity.")
	await stage("refuel-receipt")
	tap("back")
	var saved = game.Voyage.new()
	saved.save_path = run.save_path
	record("fuel purchase",game.destination==7 and game.buttons.depart.has_focus()
		and run.fuel==90 and run.credits==420 and saved.restore()=="travel" and saved.fuel==90
		and saved.stats.fuel_spent==80,"Partial refill enables Travel and saves the purchase.")
	run.fuel = 12
	run.credits = 18
	game.show_screen("travel")
	tap("fuel")
	record("fuel budget",game.buttons.exact.disabled and game.fuel_quantity==18
		and game.surface.get_node("FuelRange").text=="Short by 8 fuel after refill","Unaffordable jump stays short.")
	await stage("refuel-budget")
	tap("refuel")
	tap("again")
	record("pump empty",game.buttons.refuel.disabled and run.credits==0 and run.fuel==30
		and game.surface.get_node("PumpLimit").text=="Sell cargo to buy fuel.","An empty wallet disables the pump.")
	tap("back")
	record("short route",game.destination==7 and game.buttons.has("dock"),"The route stays selected and locked.")
	run.port = 1
	run.credits = 1340
	run.fuel = 24
	run.stock_visit()
	game.show_screen("port")
	tap("fuel")
	await stage("refuel-port")
	tap("fuel-10")
	tap("refuel")
	key(KEY_ESCAPE)
	record("pump again",game.fuel_quantity==10 and run.fuel==90 and run.credits==1274
		and saved.restore()=="port" and saved.fuel==90,"Partial port order saves once and offers the remaining space.")
	tap("back")
	for model in run.ships:
		run.hull = model
		run.modules = ["drive"]
		game.show_screen("port")
		tap("fuel")
		var matches := true
		for distance in 3:
			matches = matches and game.surface.get_node("JumpCost%d" % distance).text=="%d fuel" % run.burn(distance,model,run.modules)
		record("pump "+model,matches,"Fitted drive and hull costs match navigation.")
		tap("back")
	DirAccess.remove_absolute(run.save_path)
	game.run = original
	game.show_screen("port")

func check_accounts(item: String):
	var run = game.run
	var state: int = run.rng.state
	var initial: int = run.credits
	run.credits = 3 * run.price(item)
	tap("row_"+item)
	tap("max")
	tap("confirm")
	tap("manifest")
	await stage("manifest")
	tap("switch")
	await stage("history")
	record("account views",game.screen=="manifest" and game.manifest_dialog=="history" and run.cargo.get(item)==3
		and run.history[0].contains(run.items[item].name),"Manifest and ledger reflect the purchase.")
	tap("close")
	tap("return")
	tap("sell")
	tap("max")
	tap("confirm")
	record("sale receipt",game.screen=="receipt" and game.preview_order.margin.contains("Margin +0") and run.lots.is_empty()
		and run.rng.state == state,"Local sale clears the cost without rolling a trip.")
	run.credits = initial
	game.open_market()

func check_living_markets():
	var original = game.run
	var run = game.Voyage.new()
	run.rng.seed = 51
	run.start()
	run.port = 0
	run.stock_visit()
	run.save_path = original.save_path+".markets"
	game.run = run
	game.show_screen("port")
	tap("board")
	tap("return")
	record("port news",game.screen=="port" and game.buttons.board.has_focus(),"Free forecast opens the board at the current port.")
	game.open_market()
	tap("row_alloy")
	tap("max")
	await stage("bulk")
	tap("board")
	await stage("trade-market")
	record("trade market",game.screen=="trade_market" and game.buttons.compare.has_focus()
		and "alloy" in run.profiles[run.ports[game.trade_port].id].buyers,"Selected goods lead to a regular buyer.")
	tap("compare")
	tap("port_1_1")
	var before: int = run.credits
	tap("report_1")
	tap("confirm")
	var loaded = game.Voyage.new()
	loaded.save_path = run.save_path
	record("report reload",loaded.restore()=="port" and loaded.reports==run.reports
		and loaded.markets==run.markets and loaded.credits==run.credits,"Report purchase saves its snapshot and cost.")
	await stage("board")
	record("market comparison",game.screen=="board" and run.credits==before-10
		and game.buttons.report_1.disabled and run.completed==0,"One paid snapshot beside live local prices.")
	tap("return")
	tap("return")
	record("restore trade",game.screen=="trade" and game.trade_item=="alloy" and game.buttons.board.has_focus(),
		"Report purchase returns to the order with the new balance.")
	tap("back")
	tap("ship")
	var target: int = game.destination
	tap("board")
	tap("return")
	record("route board",game.screen=="travel" and game.destination==target and game.buttons.board.has_focus(),"Board leaves navigation and fuel untouched.")
	run.cargo = {"biofoam":2}
	game.open_market()
	tap("manifest")
	await stage("buyers")
	record("unknown lots",game.surface.get_node("Buyer_biofoam").text=="2 of 2" and not game.buttons.review.disabled,
		"An imported good with no purchase cost can still be sold.")
	tap("review")
	tap("max")
	record("legacy margin",game.manifest_order.margin=="Margin unknown","Missing costs stay unknown during review.")
	tap("confirm")
	record("regular buyer",run.cargo.is_empty() and run.credits>before,"Sell through the manifest.")
	tap("close")
	record("empty hold",game.buttons["return"].has_focus() and not game.buttons.has("review"),"No stale offer after the final sale.")
	await stage("manifest-empty")
	run.credits = 0
	run.fuel = 0
	run.cargo = {"alloy":4}
	run.markets.mercury.depth.alloy.wanted = 0
	game.done_trading()
	await stage("rescue")
	record("rescue reload",loaded.restore()=="rescue" and loaded.emergency_offer().total==18,"A pending offer is still optional after load.")
	record("rescue preview",game.screen=="rescue" and run.cargo.alloy==4 and game.buttons.review.has_focus(),"Salvage requires confirmation.")
	tap("review")
	tap("rescue")
	key(KEY_ESCAPE)
	record("cancel salvage",run.credits==0 and run.cargo.alloy==4 and game.buttons.has("rescue"),"Cancelling preserves surplus cargo.")
	tap("rescue")
	tap("confirm")
	record("salvage receipt",game.manifest_dialog=="receipt" and loaded.restore()=="port" and loaded.cargo.alloy==1,
		"Emergency sale saves only the confirmed surplus.")
	tap("close")
	tap("return")
	tap("back")
	tap("fuel")
	tap("refuel")
	record("emergency refill",run.cargo.alloy==1 and run.fuel>=15 and not run.stranded(),"Only surplus units needed for fuel were sold.")
	DirAccess.remove_absolute(run.save_path)
	game.run = original

func check_customs():
	var original = game.run
	var run = game.Voyage.new()
	run.rng.seed = 43
	run.start()
	run.save_path = original.save_path+".customs"
	run.port = 4
	run.stock_visit()
	run.cargo = {"neurodust":2,"neural_implants":1}
	run.rules["arrival event chance"] = 0.3
	game.run = run
	game.destination = 2
	game.show_screen("travel")
	tap("board")
	await stage("route-market")
	var law = game.surface.get_node("LocalLaw2")
	record("market laws",law.text.contains("Neural Implants") and law.text.contains("permit")
		and law.get_rect().end.y<game.buttons.compare.position.y,"Luna's final restriction fits above price comparison.")
	tap("compare")
	tap("laws_0")
	await stage("laws")
	record("jurisdiction",game.board_dialog=="laws" and game.board_ports[game.board_side]==2,"Destination import and sale rules.")
	tap("return")
	tap("return")
	tap("return")
	tap("depart")
	tap("permit")
	await stage("review")
	tap("return")
	record("cancel permit",game.screen=="travel" and run.credits==500 and run.fuel==100,"No debit before launch.")
	tap("depart")
	tap("permit")
	tap("launch")
	game.trip.event("Customs Shake-Down")
	game.skip_flight()
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	await stage("inspection")
	record("customs hold",game.buttons.surrender.has_focus() and game.trip.offer.exposed=={"neurodust":2}
		and run.fuel==100,"Inspection survives skip and pause. Permit protects implants.")
	tap("surrender")
	tap("confirm")
	tap("continue")
	record("seizure",run.cargo=={"neural_implants":1} and run.credits==475 and run.fuel==83
		and run.trade_limit("neural_implants",false)==1,"Single clearance, fuel debit and seizure.")
	run.cargo.neurodust = 2
	tap("broker")
	await stage("broker")
	tap("deal_neurodust")
	tap("review")
	await stage("deal")
	tap("confirm")
	var loaded = game.Voyage.new()
	loaded.save_path = run.save_path
	record("broker reload",loaded.restore()=="port" and loaded.heat==8 and loaded.reputation==-4
		and loaded.broker_used.luna.neurodust==2 and loaded.history==run.history
		and loaded.credits==run.credits and loaded.fuel==83,"Illicit sale and seizure persist once.")
	DirAccess.remove_absolute(run.save_path)
	game.run = original


func check_inspection_responses():
	var original = game.run
	for choice in ["bribe","forge","declare","short","mixed"]:
		for failed in [false,true] if choice in ["bribe","forge"] else [false]:
			var run = game.Voyage.new()
			run.save_path = original.save_path+".inspection"
			run.rng.seed = 711
			run.start()
			run.port = 4
			run.stock_visit()
			run.credits = 1340
			run.heat = 24
			run.fuel = 41
			run.modules = ["licence"]
			run.cargo = {"neurodust":2,"quantum_seeds":1,"neural_implants":3,"medigel":4}
			if choice=="declare":
				run.cargo.erase("neurodust")
				run.modules = []
			if choice=="short":
				run.credits = 12
				run.heat = 96
			if choice=="mixed":
				run.modules = ["hidden"]
				run.cargo.neurodust = 4
				run.concealed = {"neurodust":1}
				run.grace = {"neurodust":1}
			game.run = run
			game.destination = 2
			game.show_screen("travel")
			tap("depart")
			if choice=="declare":
				tap("permit")
			tap("launch")
			var trip = game.trip
			trip.event("Customs Shake-Down")
			game.skip_flight()
			if choice=="declare":
				await stage("inspection-documents")
				record("documents",game.buttons.declare.has_focus() and not game.buttons.has("surrender")
					and game.inspection_risk==0,"A covered crossing only needs documents.")
				tap("declare")
				record("document clearance",trip.inspection_result.seized==0 and trip.credits==1315
					and trip.cargo==run.cargo,"Clearance adds no charge to the existing permit.")
			elif choice=="short":
				await stage("inspection-short")
				var disabled: bool = game.buttons.bribe.disabled and not tap("bribe")
				key(KEY_DOWN)
				record("inspection budget",disabled and game.inspection_choice=="forge"
					and game.surface.get_node("InspectionCost").text=="12 CR"
					and game.surface.get_node("InspectionHeat").text=="96 → 100","Skip unaffordable bribe and cap the fine and heat.")
				key(KEY_UP)
				tap("confirm")
			elif choice=="mixed":
				var split: bool = game.inspection_rows.size()==6 and game.inspection_risk==6
				tap("next")
				await stage("inspection-page")
				record("inspection pages",split and game.inspection_page==1 and game.buttons.next.disabled,
					"Concealed and declared portions are separate from exposed units.")
				tap("prev")
				tap("confirm")
				record("protected remainder",trip.cargo=={"neurodust":2,"medigel":4} and trip.concealed.neurodust==1,
					"Only exposed quantities were surrendered.")
			else:
				var wins := 2 if choice=="bribe" else 1
				var sample := RandomNumberGenerator.new()
				for seed_value in 100:
					sample.seed = seed_value
					if (sample.randi_range(1,3)>wins)==failed:
						trip.rng.seed = seed_value
						break
				var state: int = trip.rng.state
				var cargo: Dictionary = trip.cargo.duplicate()
				if choice=="bribe" and not failed:
					await stage("inspection-luna")
				tap(choice)
				key(KEY_ESCAPE)
				key(KEY_ESCAPE)
				var cost := "20 CR + 290 CR" if choice=="bribe" else "290 CR"
				record(choice+" preview",game.buttons[choice].has_focus() and trip.rng.state==state
					and trip.cargo==cargo and trip.credits==1340 and game.surface.get_node("InspectionCost").text==cost,
					"Preview and pause keep the original random state, cargo and wallet.")
				if not failed:
					await stage("inspection-"+choice)
				if choice=="bribe":
					key(KEY_ENTER)
					record("inspection confirmation",game.buttons.confirm.has_focus() and trip.rng.state==state,
						"Keyboard selection focuses confirmation before spending.")
					key(KEY_ENTER)
				else:
					tap("confirm")
				var paid := (20 if choice=="bribe" else 0)+(290 if failed else 0)
				record(choice+(" failure" if failed else " success"),trip.credits==1340-paid
					and trip.heat==(39 if failed else 24) and trip.cargo_load()==(7 if failed else 10)
					and trip.inspection_result.seized==(3 if failed else 0) and trip.cargo.neural_implants==3,
					"Only the reviewed fees and exposed quantities are at stake.")
				key(KEY_ESCAPE)
				key(KEY_ESCAPE)
				game.answer_customs()
				record(choice+" report",game.buttons["continue"].has_focus() and not tap("confirm")
					and trip.credits==1340-paid and run.credits==1340 and run.port==4,"Resolved inspection cannot be rerolled.")
				if failed:
					await stage("inspection-"+choice+"-failed")
			tap("continue")
			var loaded = game.Voyage.new()
			loaded.save_path = run.save_path
			record(choice+" arrival",loaded.restore()=="port" and loaded.port==2 and loaded.credits==trip.credits
				and loaded.cargo==trip.cargo and loaded.heat==trip.heat and loaded.fuel==24 and loaded.completed==1,
				"One flight and one inspection result survive reload.")
			DirAccess.remove_absolute(run.save_path)
	game.run = original
	game.show_screen("port")

func check_shipyard():
	var original = game.run
	var run = game.Voyage.new()
	run.rng.seed = 809
	run.start()
	run.credits = 12000
	run.rules["arrival event chance"] = 0.0
	run.save_path = original.save_path+".yard"
	game.run = run
	game.show_screen("port")
	tap("yard")
	tap("part_courier")
	await stage("yard")
	tap("return")
	record("cancel ship",run.hull=="starter" and run.credits==12000 and game.buttons.yard.has_focus(),"Back preserves hull and wallet and restores focus.")
	tap("yard")
	tap("part_courier")
	game.buttons.confirm.grab_focus()
	key(KEY_ENTER)
	await stage("yard-receipt")
	record("keyboard trade-in",run.hull=="courier" and run.capacity==20 and game.screen=="yard_receipt"
		and game.buttons["continue"].has_focus() and not game.buttons.has("confirm"),"Enter buys the selected hull once.")
	key(KEY_ENTER)
	key(KEY_M)
	tap("part_hidden")
	await stage("yard-modules")
	tap("confirm")
	tap("assign")
	record("empty concealed hold",game.screen=="allocate" and game.buttons["return"].has_focus(),"Empty cargo still offers a way back.")
	tap("return")
	key(KEY_H)
	tap("part_freighter")
	await stage("incompatible")
	record("incompatible module",game.buttons.confirm.disabled and "hidden" in run.modules,"Incompatible fitting blocks trade-in.")
	run.cargo = {"neurodust":2,"medigel":1}
	run.lots = {"medigel":{"units":1,"cost":70}}
	tap("allocate")
	tap("hide_neurodust")
	await stage("concealment")
	tap("return")
	tap("modules")
	tap("part_scanner")
	tap("confirm")
	tap("continue")
	tap("return")
	run.port = 4
	run.stock_visit()
	game.destination = 2
	game.show_screen("travel")
	tap("board")
	tap("compare")
	var before: int = run.credits
	tap("report_0")
	tap("confirm")
	record("scanner",run.credits==before and game.buttons.report_0.disabled and run.observed(2).time==0,"Free remote scan saves a dated snapshot.")
	tap("return")
	tap("return")
	tap("depart")
	await stage("outfitted")
	tap("policy")
	await stage("insurance")
	tap("insure")
	record("review policy",game.insured and run.credits==before and run.crossing(2).exposed=={"neurodust":1},"Only legal cargo covered. One unit still exposed.")
	tap("launch")
	game.trip.event("Lost Cargo")
	game.skip_flight()
	tap("continue")
	var restored = game.Voyage.new()
	restored.save_path = run.save_path
	record("equipment reload",restored.restore()=="port" and restored.hull=="courier"
		and restored.modules==run.modules and restored.concealed==run.concealed
		and restored.premiums_paid==1 and restored.credits==run.credits and restored.fuel==88,
		"Load retains modules and allocations after one insured crossing.")
	DirAccess.remove_absolute(run.save_path)
	game.run = original

func check_port_services():
	var original = game.run
	var run = game.Voyage.new()
	run.rng.seed = 72
	run.start()
	run.save_path = original.save_path+".port"
	game.run = run
	var fits := true
	var services := true
	for i in run.ports.size():
		run.port = i
		run.stock_visit()
		game.show_screen("port")
		var p: Dictionary = run.ports[i]
		services = services and game.buttons.has("broker")==bool(p.id in run.laws.brokers)
		services = services and game.buttons.market.has_focus() and game.buttons.fuel.disabled
		fits = fits and game.surface.get_node("PortName").text==p.name.to_upper()
		fits = fits and game.surface.get_node("PortDescription").text==p.description
		for node in game.surface.get_children():
			if node is Label:
				var width: float = node.get_theme_font("font").get_string_size(node.text,HORIZONTAL_ALIGNMENT_LEFT,-1,node.get_theme_font_size("font_size")).x
				fits = fits and width<=node.size.x+1 and game.FULL.encloses(node.get_rect())
		await stage("port-"+p.id)
		tap("market")
		record("trader "+p.id,game.surface.get_node("TraderPortrait").texture.resource_path.ends_with(p.id+"Trade.png")
			and game.buttons["row_"+run.stock[0]].has_focus() and run.stock.size()==6,"Local art, six offers and initial focus.")
		await stage("trade-"+p.id)
	record("port text",fits,"All nine port names, descriptions, stats and service labels fit the artboard.")
	record("port services",services,"Focus starts on trader. Black market follows local laws.")
	run.port = 2
	run.stock_visit()
	run.credits = 1340
	run.fuel = 42
	run.heat = 32
	run.reputation = -4
	run.cargo = {"neurodust":18}
	run.news = "Customs Shake-Down"
	run.report = "Bribe accepted. Paid 20 CR. Cargo cleared."
	game.show_screen("port")
	await stage("port-arrival")
	record("arrival details",game.surface.get_node("ArrivalReport").text==run.report
		and game.surface.has_node("PortTip") and game.surface.get_node("Credits").text=="1,340 CR"
		and game.surface.get_node("Heat").text=="32" and game.surface.get_node("Reputation").text=="-4",
		"Recap, tip, heat and reputation remain visible together.")
	tap("broker")
	tap("return")
	record("broker return",game.screen=="port" and game.buttons.broker.has_focus(),"Return to the black market row.")
	var state: int = run.rng.state
	tap("bulletin")
	tap("return")
	record("bulletin return",game.screen=="port" and game.buttons.bulletin.has_focus()
		and run.rng.state==state and run.credits==1340,"Bulletin opens board without cost and restores focus.")
	game.buttons.market.grab_focus()
	key(KEY_DOWN)
	key(KEY_ENTER)
	record("service keyboard",game.screen=="board" and game.board_ports[0]==2,"Down and Enter open the local market board.")
	tap("return")
	tap("fuel")
	tap("refuel")
	tap("back")
	record("port refill",game.screen=="port" and game.buttons.fuel.disabled and game.buttons.ship.has_focus()
		and run.credits==1282 and run.fuel==100,"Full refill updates status and moves focus to ship.")
	run.outfit(run.yard_quote("scanner"))
	run.credits = 2147483647
	run.outfit(run.yard_quote("freighter"))
	game.show_screen("port")
	await stage("port-freighter")
	record("hull readout",game.surface.get_node("Hull").text=="ATLAS FREIGHTER"
		and game.surface.get_node("Cargo").text=="18 / 55","Live ship and expanded capacity.")
	DirAccess.remove_absolute(run.save_path)
	game.run = original
	game.show_screen("port")

func check_route_selector():
	var original = game.run
	var run = game.Voyage.new()
	run.rng.seed = 72
	run.start()
	run.save_path = original.save_path+".selector"
	run.port = 1
	run.stock_visit()
	run.credits = 1340
	run.fuel = 24
	run.cargo = {"neurodust":2,"neural_implants":1}
	run.lots = {"neurodust":{"units":2,"cost":300},"neural_implants":{"units":1,"cost":320}}
	game.run = run
	var rng: int = run.rng.state
	var market_rng: int = run.market_rng.state
	game.open_routes()
	var direct := true
	for i in run.ports.size():
		var id: String = "dest_"+run.ports[i].id
		direct = direct and tap(id) and game.destination==i and game.buttons[id].has_focus()
	record("destination strip",direct,"All nine icons select their original port and receive focus.")
	tap("dest_venus")
	record("already docked",game.buttons.has("dock") and not game.buttons.has("depart"),"Cannot launch to the current port.")
	tap("dest_europa")
	await stage("europa-plan")
	record("adjacent fuel",game.surface.get_node("RouteBalance").text=="7 fuel after arrival","Adjacent route consumes 17 of 24 fuel.")
	key(KEY_UP)
	key(KEY_ENTER)
	record("route keyboard",game.screen=="route_market" and game.destination==5,"Keyboard moves from the strip into services.")
	tap("return")
	tap("dest_luna")
	await stage("luna-plan")
	record("luna exposure",game.surface.get_node("RouteRisk").text=="3 units at risk of seizure","Exposed count includes implants before a permit.")
	tap("depart")
	tap("permit")
	await stage("luna-review")
	var last_rule = game.surface.get_node("RouteNotice2")
	record("review disclosure",last_rule.text.contains("Neural Implants") and last_rule.get_visible_line_count()==1
		and last_rule.get_rect().end.y<game.surface.get_node("DestinationName").position.y,"Permit and prohibition details remain on separate lines.")
	tap("policy")
	tap("insure")
	record("cover after permit",game.insured and game.licensed and run.credits==1340,"Review stages both charges without debiting the voyage.")
	tap("dest_pluto")
	await stage("pluto-plan")
	record("replan",game.screen=="travel" and game.destination==7 and not game.insured and not game.licensed
		and not game.buttons.has("depart") and run.credits==1340 and run.fuel==24
		and run.rng.state==rng and run.market_rng.state==market_rng,"Switching routes drops pending choices without consuming fuel, credits or random draws.")
	tap("fuel")
	await stage("pluto-refill")
	tap("refuel")
	tap("back")
	record("refuel to range",game.screen=="travel" and game.destination==7 and game.buttons.depart.has_focus()
		and run.fuel==100 and run.credits==1264 and run.completed==0,"Refilling returns to the selected destination and unlocks departure.")
	run.cargo.quantum_seeds = 1
	run.cargo.alloy = 1
	run.cargo.medigel = 1
	tap("dest_luna")
	tap("depart")
	tap("next")
	tap("policy")
	tap("next")
	tap("return")
	record("review paging",game.screen=="review" and game.page==1 and game.buttons.policy.has_focus(),"Insurance restores the prior manifest page.")
	tap("dest_kuiper")
	run.fuel = 0
	run.credits = 0
	game.show_screen("travel")
	record("no fuel cash",game.buttons.has("dock") and not game.buttons.has("depart"),"Return to port to sell cargo if the tank and wallet are empty.")
	DirAccess.remove_absolute(run.save_path)
	game.run = original
	game.show_screen("port")

func check_trader_flow():
	var original = game.run
	var run = game.Voyage.new()
	run.rng.seed = 72
	run.save_path = original.save_path+".manifest"
	run.start()
	run.port = 1
	run.stock_visit()
	run.credits = 1340
	run.fuel = 74
	run.cargo = {"plasteel_scraps":5,"void_silk":4}
	run.lots = {"plasteel_scraps":{"units":5,"cost":140},"void_silk":{"units":4,"cost":1160}}
	run.markets.venus.depth.void_silk.wanted = 3
	game.run = run
	game.open_market()
	key(KEY_DOWN)
	var moved: bool = game.trade_item==run.stock[1]
	tap("row_synthspice")
	key(KEY_RIGHT)
	record("trade keyboard",moved and game.trade_quantity==2 and game.buttons.row_synthspice.has_focus(),
		"Arrows select a good and adjust the order without committing.")
	key(KEY_LEFT)
	await stage("venus-order")
	key(KEY_M)
	var order: Dictionary = game.preview_order.duplicate()
	record("bulk quote",order.qty>1 and order.bands.contains("+") and order==run.quote("synthspice",order.qty,true),
		"Bulk purchase includes marginal price bands.")
	await stage("venus-bulk")
	tap("confirm")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	record("receipt pause",game.screen=="receipt" and game.buttons["continue"].has_focus()
		and run.credits==order.balance and run.cargo_load()==order.load,"Pause preserves the committed receipt.")
	tap("continue")
	key(KEY_S)
	record("sell shortcut",not game.buying and game.trade_quantity==1,"Changing modes clears the previous quantity.")
	tap("manifest")
	tap("cargo_void_silk")
	tap("review")
	key(KEY_RIGHT)
	key(KEY_M)
	await stage("partial-sale")
	record("partial quote",game.manifest_quantity==3 and game.buttons.max.disabled
		and game.manifest_order==run.quote("void_silk",3,false),"The buyer wants three of four units.")
	var before: int = run.credits
	key(KEY_ESCAPE)
	record("cancel manifest",run.credits==before and run.cargo.void_silk==4 and game.buttons.cargo_void_silk.has_focus(),
		"Cancel returns to the selected item without selling.")
	key(KEY_S)
	tap("max")
	var expected: Dictionary = game.manifest_order.duplicate()
	tap("confirm")
	await stage("manifest-receipt")
	record("manifest payment",game.manifest_dialog=="receipt" and not tap("confirm") and run.credits==expected.balance
		and run.cargo_load()==expected.load and run.history[0].contains("Void Silk"),"Single payment at reviewed price.")
	tap("close")
	record("partial remainder",run.cargo.void_silk==1 and game.buttons.review.disabled
		and game.surface.get_node("Buyer_void_silk").text=="No bid","Keep surplus cargo when demand runs out.")
	tap("return")
	tap("done")
	var saved = game.Voyage.new()
	saved.save_path = run.save_path
	record("manifest reload",saved.restore()=="travel" and saved.cargo==run.cargo and saved.credits==run.credits
		and saved.history==run.history and saved.trade_limit("void_silk",false)==0,"Done persists the remaining units, balance, demand and history.")
	DirAccess.remove_absolute(run.save_path)
	run.port = 2
	run.stock_visit()
	run.cargo = {"medigel":6,"neural_implants":3,"neurodust":2,"stimpatches":4,"void_silk":2,"aetherium_core":1,"quantum_seeds":2,"alloy":2}
	run.lots = {}
	for id in run.cargo:
		run.lots[id] = {"units":run.cargo[id],"cost":run.cargo[id]*run.items[id].base}
	run.modules = ["hidden"]
	run.concealed = {"neurodust":1}
	run.grace = {"quantum_seeds":2}
	run.clearance = {"neural_implants":2}
	run.markets.luna.depth.neural_implants.wanted = 3
	run.credits = 1340
	run.fuel = 24
	game.open_market()
	tap("manifest")
	tap("cargo_medigel")
	await stage("manifest-luna")
	record("hold value",game.surface.get_node("ManifestTotal").text==game.grouped_number(run.sellable_value())+" CR",
		"Combined bids match the economy.")
	key(KEY_DOWN)
	tap("review")
	tap("max")
	record("clearance limit",game.manifest_item=="neural_implants" and game.manifest_order.qty==2,
		"Clearance limits restricted sales.")
	tap("close")
	key(KEY_DOWN)
	var blocked: bool = game.buttons.review.disabled and game.surface.get_node("CargoProtection").text=="1 concealed"
	await stage("trade-restricted")
	run.clearance.clear()
	tap("cargo_neural_implants")
	blocked = blocked and game.buttons.review.disabled
	tap("next")
	tap("cargo_quantum_seeds")
	record("restricted manifest",blocked and game.surface.get_node("CargoProtection").text=="2 declared",
		"Prohibited and unlicensed sales are blocked. More cargo remains accessible.")
	await stage("manifest-page")
	for n in 8:
		run.log_entry("Test flight %d" % n)
	key(KEY_H)
	tap("next")
	record("manifest ledger",game.history_page==1 and game.manifest_dialog=="history","History pages independently of cargo.")
	tap("close")
	record("manifest focus",game.buttons.cargo_quantum_seeds.has_focus(),"History preserves item and page.")
	game.run = original

func check_market_board():
	var original = game.run
	var run = game.Voyage.new()
	run.rng.seed = 72
	run.start()
	run.port = 1
	run.stock_visit()
	run.save_path = original.save_path+".board"
	run.credits = 1340
	run.fuel = 24
	run.completed = 1
	run.bulletin = {"index":0,"begins":2,"ends":6}
	run.cargo = {"synthspice":5,"holochips":3,"neurodust":1}
	run.reports.titan = run.snapshot("titan")
	run.reports.titan.time = 0
	run.reports.titan.rows.synthspice.base += 4
	game.run = run
	game.show_screen("port")
	tap("board")
	tap("choose_1")
	await stage("board-picker")
	record("board picker",game.buttons.pick_venus.disabled and not game.buttons.has("news"),
		"The other column is unavailable and the dialog owns the controls.")
	tap("pick_titan")
	await stage("market-board")
	record("stale board",game.board_ports==[1,6] and game.surface.get_node("Report_titan").text=="Seen 1 jump ago"
		and game.surface.get_node("Bids_titan").text=="%d CR" % run.cargo_estimate(run.reports.titan,6),
		"Compare the local market with a dated cargo estimate.")
	var stale: int = run.cargo_estimate(run.reports.titan,6)
	tap("next")
	record("board paging",game.board_page==1 and not game.buttons.prev.disabled,"Page through shared rows.")
	tap("prev")
	key(KEY_H)
	record("cargo filter",game.board_hold and game.buttons.item_neurodust.visible and game.buttons.next.disabled
		and not game.buttons.has("item_void_silk"),"Only held goods remain, including those without a bid.")
	tap("item_synthspice")
	await stage("board-item")
	key(KEY_ESCAPE)
	record("board detail",game.board_dialog.is_empty() and game.buttons.item_synthspice.has_focus() and game.board_hold,
		"Escape returns to the active commodity without losing the filter.")
	tap("bids_1")
	await stage("board-bids")
	tap("return")
	tap("report_1")
	await stage("board-confirm")
	tap("return")
	record("cancel report",run.credits==1340 and run.reports.titan.time==0 and game.buttons.report_1.has_focus(),
		"Cancellation leaves a stale report intact.")
	tap("report_1")
	tap("confirm")
	record("refresh board",run.credits==1330 and game.buttons.report_1.disabled and run.reports.titan.time==1
		and game.buttons.bids_1.has_focus() and run.cargo_estimate(run.reports.titan,6)!=stale,"Exactly one report fee and a current snapshot.")
	tap("news")
	await stage("board-news")
	tap("compare")
	record("compare forecast",game.board_ports==[1,5] and not game.board_hold and game.board_page==0
		and game.surface.get_node("Bids_europa").text=="Unknown","Public news does not reveal unobserved market data.")
	key(KEY_LEFT)
	record("browse shortcut",game.board_ports==[1,4],"Browse the second port by keyboard.")
	run.credits = 10
	run.fuel = 0
	run.cargo.clear()
	game.show_screen("board")
	tap("held")
	record("reserve and empty hold",game.buttons.report_1.disabled and game.buttons.show_all.visible,
		"Empty cargo gets a way back and the minimum refuel reserve is protected.")
	tap("show_all")
	tap("choose_0")
	tap("pick_pluto")
	record("left comparison",game.board_ports==[7,4] and game.buttons.choose_0.has_focus(),"Changing the left header preserves the second port.")
	tap("news")
	tap("compare")
	for id in run.items:
		run.cargo[id] = 1
	game.show_screen("board")
	tap("bids_0")
	tap("next")
	record("bid paging",game.bid_page==1 and not game.buttons.prev.disabled,"Large manifests page through itemized bids.")
	tap("return")
	tap("return")
	DirAccess.remove_absolute(run.save_path)
	game.run = original

func check_yard_catalogue():
	var original = game.run
	var run = game.Voyage.new()
	run.rng.seed = 809
	run.start()
	run.port = 1
	run.stock_visit()
	run.save_path = original.save_path+".catalogue"
	run.credits = 8400
	run.fuel = 16
	run.modules = ["scanner"]
	run.cargo = {"synthspice":5,"neural_implants":3,"neurodust":2}
	game.run = run
	game.show_screen("port")
	tap("yard")
	key(KEY_RIGHT)
	await stage("shipyard")
	record("courier comparison",game.yard_id=="courier" and game.yard_order.balance==4000
		and game.yard_order.space==20 and game.yard_order.minimum==11 and run.hull=="starter",
		"Preview compares the proposed hull without committing.")
	key(KEY_RIGHT)
	await stage("yard-atlas")
	record("freighter reserve",game.yard_id=="freighter" and game.yard_order.reserve==5 and game.yard_order.space==55,
		"Freighter overhead changes the reserve.")
	key(KEY_M)
	var fits := true
	for id in run.upgrades:
		tap("part_"+id)
		var label: Label = game.surface.get_node("YardDescription")
		fits = fits and label.text==run.upgrades[id].description and label.get_line_count()<=label.get_visible_line_count()
		fits = fits and game.yard_order==run.yard_quote(id)
	record("module catalogue",fits,"Every module description fits and matches its quote.")
	tap("part_drive")
	await stage("yard-drive")
	tap("confirm")
	tap("continue")
	tap("part_hidden")
	record("no slots",game.buttons.confirm.disabled and game.yard_order.reason=="Free a module slot first",
		"Fitting a third module on the starter is blocked.")
	tap("slot_drive")
	tap("confirm")
	tap("continue")
	record("drive resale",run.credits==7925 and run.modules==["scanner"],"Selling a fitted module credits half the price.")
	tap("allocate")
	tap("confirm")
	tap("assign")
	for id in ["neurodust","neurodust","neural_implants","neural_implants"]:
		tap("hide_"+id)
	await stage("yard-hidden")
	var saved = game.Voyage.new()
	saved.save_path = run.save_path
	record("concealed limit",game.buttons.hide_synthspice.disabled and run.hidden_count()==4
		and saved.restore()=="port" and saved.concealed==run.concealed,"Assignments stop at four and persist.")
	key(KEY_ESCAPE)
	record("concealed resale blocked",game.buttons.confirm.disabled and game.buttons.allocate.has_focus()
		and game.yard_order.reason.contains("Clear concealed"),"Assigned cargo prevents removal.")
	run.cargo.medigel = 1
	tap("allocate")
	tap("next")
	record("cargo paging",game.page==1 and game.buttons.has("hide_medigel"),"Every commodity can be reached.")
	tap("prev")
	for id in ["neurodust","neurodust","neural_implants","neural_implants"]:
		tap("show_"+id)
	tap("return")
	tap("confirm")
	tap("continue")
	record("hold resale",run.hidden_count()==0 and not "hidden" in run.modules and run.credits==6875,
		"Clearing assignments allows sale and keeps cargo.")
	tap("return")
	DirAccess.remove_absolute(run.save_path)
	game.run = original

func check_broker():
	var original = game.run
	var run = game.Voyage.new()
	run.rng.seed = 809
	run.start()
	run.save_path = original.save_path+".broker"
	run.credits = 1340
	run.heat = 24
	run.reputation = -4
	run.fuel = 24
	run.cargo = {"neurodust":7,"neural_implants":2,"quantum_seeds":3,"synthspice":4,"holochips":2,"biofoam":1,"alloy":1}
	run.broker_used = {"luna":{"synthspice":2}}
	game.run = run
	for index in [6,8,2]:
		run.port = index
		run.stock_visit()
		game.show_screen("port")
		tap("broker")
		var port_id: String = run.ports[index].id
		if index==8:
			tap("deal_quantum_seeds")
		await stage("broker-"+port_id)
		var art: AtlasTexture = game.surface.get_node("BrokerPortrait").texture
		record("broker "+port_id,game.BROKER_PORTS[int(art.region.position.x/118)]==port_id
			and game.broker_order.rate==(50 if index==6 else 145),"Local portrait and sale law determine the offer.")
		if index!=2:
			tap("return")
	tap("terms")
	await stage("broker-terms")
	key(KEY_ESCAPE)
	tap("laws")
	await stage("broker-laws")
	key(KEY_ESCAPE)
	record("broker laws",game.buttons.laws.has_focus() and run.credits==1340,"Local terms and restrictions are free to inspect.")
	tap("next")
	var paged: bool = game.broker_item=="biofoam" and not game.buttons.prev.disabled
	tap("prev")
	key(KEY_DOWN)
	record("broker page",paged and game.broker_item=="neural_implants" and game.broker_order.rate==50,
		"Restricted goods use the ordinary rate. Pagination and keyboard browsing select cargo.")
	key(KEY_UP)
	key(KEY_LEFT)
	record("broker adjustment",game.broker_quantity==4 and game.broker_order==run.broker_quote("neurodust",4)
		and game.surface.get_node("BrokerHeat").text=="24 → 32" and game.surface.get_node("BrokerRep").text=="-4 → -12",
		"Heat applies once, reputation per unit.")
	tap("review")
	var modal: bool = game.buttons["return"].has_focus() and not game.buttons.has("max")
	key(KEY_ENTER)
	record("broker cancellation",modal and game.buttons.review.has_focus() and run.credits==1340 and run.heat==24
		and run.cargo.neurodust==7 and game.broker_quantity==4,"Cancel preserves quantity without committing.")
	key(KEY_M)
	var quote: Dictionary = game.broker_order
	tap("review")
	await stage("broker-review")
	tap("confirm")
	await stage("broker-receipt")
	var loaded = game.Voyage.new()
	loaded.save_path = run.save_path
	record("broker receipt",game.broker_dialog=="receipt" and not game.buttons.has("confirm")
		and run.credits==quote.balance and run.heat==32 and run.reputation==-14 and loaded.restore()=="port"
		and loaded.credits==run.credits and loaded.cargo==run.cargo and loaded.broker_used==run.broker_used,
		"Settled order matches the preview and autosave.")
	key(KEY_ENTER)
	await stage("broker-exhausted")
	record("broker exhausted",run.cargo.neurodust==2 and game.buttons.review.disabled and game.buttons.max.disabled
		and game.surface.get_node("Wanted_neurodust").text=="0" and run.credits==quote.balance,
		"Continuing cannot sell twice. The remaining two units stay aboard.")
	tap("deal_synthspice")
	record("broker remaining demand",game.broker_quantity==3 and game.buttons.plus.disabled,"Remaining demand caps the next sale.")
	run.cargo = {"alloy":1}
	run.heat = 98
	run.reputation = -99
	game.open_broker()
	tap("review")
	tap("confirm")
	tap("return")
	await stage("broker-empty")
	record("broker empty",run.heat==100 and run.reputation==-100 and run.cargo.is_empty()
		and not game.buttons.has("review") and game.buttons["return"].has_focus(),"Final unit clears the hold and clamps risk.")
	tap("return")
	DirAccess.remove_absolute(run.save_path)
	game.run = original
