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
	var fare_names := ["same zone fare","adjacent zone fare","two zone fare"]
	var measured := {}
	for to in run.ports.size():
		var distance: int = run.difference(to)
		if to == run.port or measured.has(distance):
			continue
		var trip = game.Voyage.new()
		trip.rng.seed = 12
		trip.start()
		trip.port = run.port
		var before: int = trip.credits
		if trip.commit_trip(trip.prepare_trip(to)) and trip.news.is_empty():
			measure("travel",fare_names[distance],before - trip.credits,"credits")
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
	var balance: int = run.credits
	var original: int = game.destination
	var fits := true
	var controls := true
	for credits in [balance, 0]:
		run.credits = credits
		game.destination = 0
		game.show_screen("travel")
		game.buttons.next.grab_focus()
		for i in run.ports.size():
			var fare: int = run.fare(i)
			var lines := []
			for node in game.surface.get_children():
				if node is Label:
					lines.append(node.text)
					fits = fits and game.TRAVEL_READOUT.encloses(node.get_rect())
			fits = fits and lines.has(run.ports[i].name) and lines.has("%d credits aboard" % credits)
			fits = fits and lines.has("Insufficient credits") == (fare > credits)
			fits = fits and lines.has("Currently docked here") == (i == run.port)
			controls = controls and game.destination == i and game.buttons.prev.disabled == (i == 0)
			controls = controls and game.buttons.next.disabled == (i == run.ports.size()-1)
			controls = controls and game.buttons.depart.disabled == (fare == 0 or fare > credits)
			controls = controls and get_viewport().gui_get_focus_owner() != null
			await stage("route-%d-%d" % [credits,i])
			key(KEY_RIGHT)
		controls = controls and game.destination == run.ports.size()-1
		key(KEY_LEFT)
		controls = controls and game.destination == run.ports.size()-2
	run.credits = balance
	tap("back")
	record("route display",fits,"All destinations fit the readout with normal and zero credits.")
	record("route controls",controls and game.screen == "port","Checked arrows, focus, route limits, Travel availability and Back.")
	game.destination = original
	game.show_screen("travel")

func standard_menu_after_loss() -> bool:
	return game.screen == "menu" and game.suspended.is_empty() and not game.buttons.has("resume") \
		and game.buttons.SaveGame.disabled and not game.buttons.LoadGame.disabled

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
	var preview: String = game.surface.get_node("TradePreview").text
	record("maximum preview",game.trade_quantity == 3 and game.buttons.plus.disabled
		and game.surface.get_node("Affordable_row_"+item).text == "6"
		and game.surface.get_node("Limit_row_"+item).text == "3"
		and preview == "Cost %d CR     Balance %d CR     Cargo 30/30" % [3*price,3*price],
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
	var refreshed: bool = game.buttons["row_"+item].has_focus()
	for id in run.stock:
		refreshed = refreshed and game.surface.get_node("Limit_row_"+id).text == "0" 			and game.surface.get_node("Affordable_row_"+id).text == str(run.affordable_units(id))
	record("full hold",refreshed and run.credits == 3*price and run.cargo.get(item) == 3
		and game.buttons.confirm.disabled and game.surface.get_node("TradePreview").text == "Hold full",
		"Keyboard purchase refreshes all rows and restores focus to the selected good.")
	tap("sell")
	tap("max")
	await stage("trade-sell")
	var selling: bool = game.trade_quantity == 3 and run.credits == 3*price and run.cargo.get(item) == 3
	tap("confirm")
	record("sell all",selling and run.cargo == {other:27} and run.credits == 6*price
		and game.buttons.confirm.disabled and game.message.begins_with("Sold 3"),"Sell All affects only the selected good.")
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
	var menu_boxes := {}
	for id in game.buttons:
		menu_boxes[id] = game.buttons[id].get_rect()
	var initial_focus: bool = game.buttons.NewGame.has_focus()
	key(KEY_TAB)
	record("menu",initial_focus and game.buttons.Quit.has_focus()
		and game.buttons.SaveGame.disabled and game.buttons.LoadGame.disabled
		and not game.buttons.SaveGame.tooltip_text.is_empty() and not game.buttons.LoadGame.tooltip_text.is_empty(),
		"New Game starts focused and Tab skips unavailable Load and Save buttons.")
	tap("NewGame")
	await get_tree().create_timer(0.48).timeout
	if game.screen != "port":
		record("start",false,"New Game did not open a port.")
		finish()
		return
	await stage("port")
	key(KEY_ESCAPE)
	await stage("paused")
	var stable: bool = game.buttons.resume.has_focus()
	for id in menu_boxes:
		stable = stable and game.buttons[id].get_rect() == menu_boxes[id]
	tap("SaveGame")
	await stage("saved")
	var saved: bool = game.message == "Voyage saved." and not game.buttons.LoadGame.disabled
	key(KEY_ESCAPE)
	var resumed: bool = game.screen == "port"
	key(KEY_ESCAPE)
	tap("resume")
	record("paused menu",stable and saved and resumed and game.screen == "port",
		"Resume takes focus above fixed buttons, manual save enables Load, and Escape and Resume return to port.")
	var panel_fits := true
	for node in game.surface.get_children():
		if node is Label and node.autowrap_mode != TextServer.AUTOWRAP_OFF:
			panel_fits = panel_fits and node.get_rect().end.y <= 590
	record("port text",panel_fits,"Port name and description fit inside the illustrated terminal.")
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
		"%d of 8 starting, market and fare measurements matched the mechanics sheet." % matched)
	tap("market")
	await stage("trade-prompt")
	var back_box: Rect2 = game.buttons.back.get_rect()
	var done_box: Rect2 = game.buttons.done.get_rect()
	game.message = "Bought 30 × Darkmatter Shards for 123456 credits."
	game.show_screen("trade")
	await get_tree().process_frame
	await stage("trade-receipt")
	var feedback: Label = game.surface.get_node("TradeFeedback")
	game.buttons.back.grab_focus()
	key(KEY_TAB)
	var focused: bool = get_viewport().gui_get_focus_owner() == game.buttons.done
	record("trade strip",focused and feedback.get_visible_line_count() == feedback.get_line_count()
		and feedback.get_rect().end.x < back_box.position.x and back_box.end.x < done_box.position.x
		and game.buttons.back.get_rect() == back_box and game.buttons.done.get_rect() == done_box,
		"Receipt fits beside fixed buttons and Tab moves from Back to Done.")
	var item := ""
	for id in run.stock:
		if run.trade_limit(id,true) >= 2:
			item = id
			break
	var price: int = run.price(item)
	await check_trade_panel(item)
	tap("row_"+item)
	tap("plus")
	tap("confirm")
	await stage("trader")
	var bought: bool = run.cargo.get(item,0) == 2 and run.credits == starting_credits-2*price
	tap("sell")
	tap("max")
	tap("minus")
	tap("confirm")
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
	record("save",old_screen == "travel" and verify.stock == run.stock and verify.cargo == run.cargo and verify.credits == run.credits and verify.prices == run.prices,"Reopened the trading autosave and compared cargo, credits, all quotes and visit stock.")
	await check_travel_panel()
	if game.destination == run.port:
		tap("next")
	await stage("navigation")
	var to: int = game.destination
	var fare: int = run.fare(to)
	var before: int = run.credits
	run.rules["arrival event chance"] = 0.0
	tap("depart")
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
	await stage("flight")
	var distance: float = game.ship.position.x - x
	var frame_advanced: bool = seen.size() > 1
	key(KEY_SPACE)
	var hud = game.surface.get_node_or_null("HoldReadout")
	record("move",distance>0 and frame_advanced and run.port==to and run.port!=from and run.credits<=before-fare,
		"Ship moved %.1f pixels before skipping, paid %d credits and docked at %s." % [distance,fare,run.ports[run.port].name])
	record("hud",is_instance_valid(hud) and hud.is_visible_in_tree() and hud.text==game.status_text() and hud.get_global_rect().has_area() and game.screen=="port",
		"%s at %s." % [game.status_text(),run.ports[run.port].name])
	key(KEY_ESCAPE)
	tap("LoadGame")
	record("arrival save",game.screen=="port" and run.port==to and run.jumps==1,"Loaded the arrival autosave through the main menu.")
	# Exercise the original stranded-save flow using the isolated test slot.
	verify.restore()
	for i in verify.ports.size():
		if verify.ports[i].name.length() > verify.ports[verify.port].name.length():
			verify.port = i
	verify.stock_visit()
	verify.credits = 7
	verify.cargo.clear()
	verify.save("over")
	key(KEY_ESCAPE)
	tap("LoadGame")
	var stranded_screen: bool = game.screen == "over" and run.stranded()
	await stage("stranded")
	var over_focus: bool = game.buttons.restart.has_focus()
	key(KEY_TAB)
	over_focus = over_focus and game.buttons.menu.has_focus()
	key(KEY_ENTER)
	record("game over focus",over_focus and standard_menu_after_loss(),"Tab and Enter selected Main Menu without restarting.")
	await stage("after-loss")
	tap("LoadGame")
	key(KEY_ESCAPE)
	record("game over escape",standard_menu_after_loss(),"Escape returned to the standard menu with Save disabled.")
	tap("LoadGame")
	tap("menu")
	record("game over click",standard_menu_after_loss(),"Main Menu left the stranded save available to load.")
	tap("LoadGame")
	stranded_screen = stranded_screen and game.screen == "over" and run.credits == 7 and run.port == verify.port
	key(KEY_ENTER)
	await get_tree().create_timer(0.48).timeout
	record("restart",stranded_screen and game.screen=="port" and run.credits==500,"Loaded a stranded voyage and pressed Enter to begin a new one.")
	await check_encounters()
	finish()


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
				await stage(game.ENCOUNTERS[title][0])
			var offer: Dictionary = trip.offer.duplicate()
			key(KEY_ESCAPE)
			var blocked: bool = game.screen=="menu" and game.buttons.SaveGame.disabled
			key(KEY_ESCAPE)
			record(label+" pause",blocked and game.screen=="encounter" and trip.offer==offer,"Resume preserves the offer.")
			if not offer.is_empty():
				if skip:
					key(KEY_TAB)
					key(KEY_ENTER)
				else:
					tap("risk")
				record(label+" decision",trip.offer.is_empty() and game.buttons.has("continue"),"Choice shows a result.")
				if not skip:
					await stage(game.ENCOUNTERS[title][0]+"-result")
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

	# Spend the last credits on a ticket. Customs must be seen before game over.
	run.start()
	game.destination = (run.port+1)%run.ports.size()
	run.credits = run.fare(game.destination)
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
