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
		if trip.arrive(to) and trip.news.is_empty():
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

func finish():
	var file := FileAccess.open(output,FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"version":1,"steps":steps,"measurements":measurements},"  "))
		file.close()
	if FileAccess.file_exists(game.run.save_path):
		DirAccess.remove_absolute(game.run.save_path)
	get_tree().quit(0 if file and steps.all(func(s): return s.passed) else 1)

func fly(bridge, path: String):
	game = bridge
	output = path
	var args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	var opt := args.find("--capture-stages")
	if opt >= 0 and opt+1 < args.size():
		capture_dir = args[opt+1]
	await get_tree().process_frame
	tap("NewGame")
	await get_tree().create_timer(0.48).timeout
	if game.screen != "port":
		record("start",false,"New Game did not open a port.")
		finish()
		return
	await stage("port")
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
	var item := ""
	for id in run.stock:
		if run.trade_limit(id,true) >= 2:
			item = id
			break
	var price: int = run.price(item)
	tap("plus_"+item)
	tap("buy_"+item)
	await stage("trader")
	var bought: bool = run.cargo.get(item,0) == 2 and run.credits == starting_credits-2*price
	tap("minus_"+item)
	tap("sell_"+item)
	record("act",bought and run.cargo.get(item,0)==1 and run.credits==starting_credits-price,
		"Bought two units of %s at %d credits each, sold one and retained %d." % [run.items[item].name,price,run.cargo.get(item,0)])
	tap("done")
	var verify = game.Voyage.new()
	verify.save_path = run.save_path
	var old_screen: String = verify.restore()
	record("save",old_screen == "travel" and verify.stock == run.stock and verify.cargo == run.cargo and verify.credits == run.credits and verify.prices == run.prices,"Reopened the trading autosave and compared cargo, credits, all quotes and visit stock.")
	if game.destination == run.port:
		tap("next")
	await stage("navigation")
	var to: int = game.destination
	var fare: int = run.fare(to)
	var before: int = run.credits
	tap("depart")
	if game.screen != "flight":
		record("move",false,"Travel did not depart.")
		finish()
		return
	var x: float = game.ship.position.x
	var seen := {}
	while game.screen == "flight" and game.elapsed < 1.32:
		seen[game.ship.frame] = true
		await get_tree().process_frame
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
	verify.credits = 0
	verify.cargo.clear()
	verify.save("over")
	key(KEY_ESCAPE)
	tap("LoadGame")
	var stranded_screen: bool = game.screen == "over" and run.stranded()
	await stage("stranded")
	key(KEY_ENTER)
	await get_tree().create_timer(0.48).timeout
	record("restart",stranded_screen and game.screen=="port" and run.credits==500,"Loaded a stranded voyage and pressed Enter to begin a new one.")
	finish()

