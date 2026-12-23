extends "res://scripts/console_view.gd"

const Voyage = preload("res://scripts/voyage.gd")
const Sound = preload("res://scripts/audio.gd")
const MENU_LAYOUT = "res://content/UI/MenuLayouts/main-menu.json"
# Horizontal correction for the hull in each cell of shipAnimation.png.
const SHIP_HULL_OFFSETS = [0, 0, 2, 4, 6, 8]
const FLIGHT_EASING := 0.20

var run := Voyage.new()
var sound := Sound.new()
var menu_font := FontVariation.new()
var menu: Dictionary
var screen := "menu"
var suspended := ""
var trade_item := ""
var buying := true
var trade_quantity := 1
var destination := 0
var trip
var skipped := false
var presented := false
var elapsed := 0.0
var ship: Sprite2D
var skip: Button
var message := ""
var busy := false
var shot_path := ""
var test_path := ""

func _ready():
	add_child(sound)
	sound.setup(run.rules)
	menu_font.base_font = FONT
	menu_font.variation_embolden = 0.45
	menu = JSON.parse_string(FileAccess.get_file_as_string(MENU_LAYOUT))
	var args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	for i in range(args.size()-1):
		if args[i] == "--screenshot":
			shot_path = args[i+1]
		if args[i] == "--self-test":
			test_path = args[i+1]
	if test_path.is_empty() and shot_path.is_empty():
		get_window().unfocusable = false
		get_window().grab_focus()
	else:
		sound.quiet = true
		AudioServer.set_bus_mute(0, true)
		OS.low_processor_usage_mode = false
	get_window().min_size = Vector2i(720,480)
	if not test_path.is_empty():
		run.save_path = test_path + ".voyage-" + str(OS.get_process_id())
		run.rng.seed = 69143
	show_screen("menu")
	if not shot_path.is_empty():
		take_picture()
	elif not test_path.is_empty():
		var pilot = preload("res://scripts/flight_check.gd").new()
		add_child(pilot)
		pilot.call_deferred("fly", self, test_path)

func clicked():
	if not sound.quiet:
		sound.fx.play()

func _input(event):
	if event is InputEventKey and event.echo and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		return
	if screen == "encounter" and event is InputEventMouseButton and event.double_click:
		get_viewport().set_input_as_handled()
		return
	if busy or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_ESCAPE:
			if screen == "menu" and suspended.is_empty():
				return
			get_viewport().set_input_as_handled()
			if screen == "over":
				leave_game_over()
			elif screen == "menu":
				resume()
			else:
				suspended = screen
				show_screen("menu")
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
			if screen == "flight" and elapsed > run.rules["skip delay"]:
				get_viewport().set_input_as_handled()
				skip_flight()
		KEY_LEFT, KEY_RIGHT:
			if screen == "travel":
				get_viewport().set_input_as_handled()
				select_destination(1 if event.keycode == KEY_RIGHT else -1)

func show_screen(next: String):
	screen = next
	reset_view()
	match screen:
		"menu": draw_menu()
		"port": draw_port()
		"trade": draw_trade()
		"travel": draw_travel()
		"flight": draw_flight()
		"encounter":
			if trip.in_transit():
				picture("Screens/travelBackground", FULL)
			else:
				picture("Ports/"+str(run.ports[destination].id), FULL)
			draw_encounter(trip, choose_response, continue_trip)
		"over": draw_over()
	sound.theme_song("singularity" if screen == "menu" else "world_default")

func resume():
	var previous := suspended
	suspended = ""
	message = ""
	show_screen(previous)

func draw_menu():
	picture(menu.BackgroundAsset, FULL)
	var paused := not suspended.is_empty()
	menu_console(paused)
	if paused:
		var return_button := button("resume", "Resume Voyage", Rect2(756,305,304,66), resume, true, false, 32)
		return_button.add_theme_color_override("font_color", GREEN)
		return_button.add_theme_color_override("font_focus_color", GREEN)
		return_button.add_theme_color_override("font_hover_color", GREEN)
	var actions := {"NewGame":new_game,"LoadGame":load_game,"SaveGame":manual_save,"Quit":get_tree().quit}
	for entry in menu.Elements:
		var box := Rect2(entry.X, entry.Y, entry.Width, entry.Height)
		if entry.Id == "title":
			box.position.x -= 360
			box.size.x += 720
			var title := caption(entry.Text, box, 24*int(entry.FontScale), Color("#38f58b"), true)
			title.add_theme_font_override("font", menu_font)
		if entry.Type != "ButtonMask":
			continue
		var enabled := true
		var tip := ""
		if entry.Action == "LoadGame":
			enabled = FileAccess.file_exists(run.save_path) or run.legacy_available()
			tip = "" if enabled else "A saved voyage will appear here."
		if entry.Action == "SaveGame":
			enabled = trip == null and run.port >= 0 and not run.stranded()
			tip = "" if enabled else "Save between journeys at a port."
		button(entry.Action, entry.Label, box, actions[entry.Action], enabled, false, 32, tip)
	buttons["resume" if paused else "NewGame"].grab_focus()
	if not message.is_empty():
		notice(message)

func new_game():
	if busy:
		return
	busy = true
	await get_tree().create_timer(float(run.rules["new game delay"])).timeout
	trip = null
	run.start()
	suspended = ""
	message = ""
	busy = false
	show_screen("port")

func manual_save():
	if trip != null or run.port < 0 or run.stranded():
		return
	var target := "travel" if suspended == "travel" else "port"
	message = "Voyage saved." if run.save(target) else "Save failed. Check available disk space."
	show_screen("menu")

func load_game():
	var loaded := run.restore()
	if loaded.is_empty() and not FileAccess.file_exists(run.save_path):
		loaded = run.restore_legacy()
	if loaded.is_empty():
		message = "Could not read this save. Your current voyage is still available."
		show_screen("menu")
		return
	message = ""
	suspended = ""
	trip = null
	if loaded == "travel":
		open_routes()
	else:
		show_screen(loaded)

func notice(words: String):
	panel(Rect2(230,935,1076,51))
	caption(words, Rect2(240,935,1056,51), 22, AMBER, true)

func status_text() -> String:
	return "%d credits     Cargo %d / %d" % [run.credits, run.cargo_load(), run.capacity]

func draw_port():
	var p: Dictionary = run.ports[run.port]
	picture("Ports/"+str(p.id), FULL)
	picture("UI/infoPanel", Rect2(418,116,700,558))
	caption("Welcome to " + str(p.name), Rect2(478,165,578,76), 34, CYAN, false, true)
	caption(p.description, Rect2(478,254,578,77), 26, INK, false, true)
	if not run.news.is_empty():
		caption("RECENT EVENT", Rect2(478,346,570,30), 21, AMBER)
		caption(run.news, Rect2(478,381,570,45), 32, Color("#ffe59d"))
		caption(run.report, Rect2(478,429,578,92), 24, INK, false, true)
	var hud := caption(status_text(), Rect2(478,534,580,45), 26, GREEN)
	hud.name = "HoldReadout"
	var action_boxes: Array[Rect2] = []
	for i in 3:
		var center_x := FULL.get_center().x + (i - 1) * 294
		action_boxes.append(Rect2(center_x - 132, 914, 264, 60))
		var icon := ["iconTrade","iconShip","iconFuel"][i] as String
		var img := picture("UI/"+icon, Rect2(center_x - 100,782,200,122))
		if i == 2:
			img.modulate = Color("#9babb4")
	button("market","Visit Trader",action_boxes[0],open_market)
	button("ship","Return to Ship",action_boxes[1],open_routes)
	button("fuel","Refuel Ship",action_boxes[2],func(): pass,false,false,25,"Fuel is included in the travel fare.")

func open_market():
	trade_item = run.stock[0]
	buying = true
	trade_quantity = int(run.rules["initial quantity"])
	message = ""
	show_screen("trade")
	buttons["row_"+trade_item].grab_focus()

func open_routes():
	destination = run.rng.randi_range(0,3)
	message = ""
	show_screen("travel")

func select_trade(id: String, buy: bool, action: String):
	if trade_item != id or buying != buy:
		trade_item = id
		buying = buy
		set_trade_quantity(int(run.rules["initial quantity"]), action)

func set_trade_quantity(value: int, action: String):
	trade_quantity = value
	message = ""
	draw_again(action)

func confirm_trade():
	var total := trade_quantity * run.price(trade_item)
	if run.trade(trade_item, trade_quantity, buying):
		var verb := "Bought" if buying else "Sold"
		message = "%s %d × %s for %d credits." % [verb,trade_quantity,run.items[trade_item].name,total]
	else:
		message = "Trade unavailable. Check your credits and cargo."
	trade_quantity = int(run.rules["initial quantity"])
	draw_again("row_"+trade_item)

func draw_again(action: String):
	var was_focused := get_viewport().gui_get_focus_owner() != null
	show_screen(screen)
	if was_focused and buttons.has(action):
		if not buttons[action].disabled:
			buttons[action].grab_focus()
		elif screen == "trade":
			buttons["row_"+trade_item].grab_focus()

func draw_trade():
	var p: Dictionary = run.ports[run.port]
	picture("Trade/%sTrade" % p.id,FULL)
	picture("Trade/tradeTerminal",Rect2(133,102,1270,835))
	caption(p.name,Rect2(222,165,660,56),37,AMBER)
	var hud := caption(status_text(),Rect2(865,176,455,42),24,CYAN)
	hud.name = "HoldReadout"
	trade_headers()
	for i in run.stock.size():
		draw_listing(run.stock[i], 256+i*44)
	var limit := run.trade_limit(trade_item,buying)
	trade_quantity = clampi(trade_quantity,mini(1,limit),limit)
	draw_trade_panel(limit)
	var feedback := "Select a good, then review your trade." if message.is_empty() else message
	trade_control_strip()
	caption(feedback, Rect2(232,816,777,70),23,GREEN,false,true).name = "TradeFeedback"
	button("back","Back",Rect2(1043,819,116,64),func(): show_screen("port"))
	button("done","Done",Rect2(1175,819,116,64),done_trading)

func draw_listing(id: String, y: int):
	var quote := run.price(id)
	var expected := maxi(1,int(run.items[id].base * (1.0 + run.markup(id,run.ports[run.port].zone))))
	var ratio := float(quote)/expected
	var tint := GREEN
	var marker := ""
	if absf(ratio-run.rules["strike ratio"]) < run.rules["strike tolerance"]:
		marker = "++"
		tint = Color("#ff8e80")
	elif absf(ratio-run.rules["glut ratio"]) < run.rules["glut tolerance"]:
		marker = "--"
		tint = CYAN
	elif ratio < run.rules["bargain ratio"]:
		tint = INK
	elif ratio > run.rules["expensive ratio"]:
		tint = AMBER
	var action := "row_"+id
	trade_row(y,action,select_trade.bind(id,buying,action),id == trade_item,
		run.items[id].name,"%d%s" % [quote,marker],tint,run.cargo.get(id,0),
		run.affordable_units(id),run.trade_limit(id,true))

func draw_trade_panel(limit: int):
	var item: Dictionary = run.items[trade_item]
	var total := trade_quantity * run.price(trade_item)
	var change := trade_quantity if buying else -trade_quantity
	var preview := "%s %d CR     Balance %d CR     Cargo %d/%d" % [
		"Cost" if buying else "Receive",total,run.credits-total if buying else run.credits+total,
		run.cargo_load()+change,run.capacity]
	if limit == 0:
		preview = "None in hold"
		if buying:
			preview = "Hold full" if run.cargo_load() == run.capacity else "Not enough credits"
	trade_details(item.name,item.description,trade_quantity,preview,limit > 0)
	trade_mode("buy","Buy",222,buying,select_trade.bind(trade_item,true,"buy"))
	trade_mode("sell","Sell",342,not buying,select_trade.bind(trade_item,false,"sell"))
	button("minus","−",Rect2(523,599,60,56),set_trade_quantity.bind(trade_quantity-1,"minus"),trade_quantity>1)
	button("plus","+",Rect2(668,599,60,56),set_trade_quantity.bind(trade_quantity+1,"plus"),trade_quantity<limit)
	button("max","Buy Max" if buying else "Sell All",Rect2(750,599,177,56),set_trade_quantity.bind(limit,"max"),limit>0)
	button("confirm","Confirm Buy" if buying else "Confirm Sale",Rect2(1032,599,272,56),confirm_trade,limit>0)
	button("cancel","Cancel",Rect2(1032,666,272,56),set_trade_quantity.bind(int(run.rules["initial quantity"]),"row_"+trade_item),limit>0)

func done_trading():
	var next := "over" if run.stranded() else "travel"
	var saved := run.save(next)
	if next == "travel":
		open_routes()
	else:
		show_screen(next)
	if not saved:
		notice("Autosave failed. You can try Save Game from the menu.")

func draw_travel():
	var p: Dictionary = run.ports[destination]
	picture("UI/cockpit",FULL)
	picture("Ports/%sPreview" % p.id,Rect2(387,137,740,551))
	picture("UI/terminalTransparent",Rect2(318,60,900,904))
	var cost := run.fare(destination)
	travel_control_panel()
	var info := "%s zone    Fare %d credits" % [run.ZONES[int(p.zone)],cost]
	if cost == 0:
		info = "Currently docked here"
	var warning := cost > 0 and run.credits < cost
	var y := 761 if warning else 770
	caption(p.name,Rect2(423,y,437,40),30,CYAN)
	caption(info,Rect2(423,y+40,437,30),22,AMBER)
	caption("%d credits aboard" % run.credits,Rect2(423,y+70,437,30),22,INK)
	if warning:
		caption("Insufficient credits",Rect2(423,y+100,437,30),22,Color("#ff8e80"))
	button("prev","Prev.",Rect2(891,762,114,60),select_destination.bind(-1),destination>0)
	button("next","Next",Rect2(1017,762,114,60),select_destination.bind(1),destination<run.ports.size()-1)
	button("back","Back",Rect2(891,836,114,60),func(): show_screen("port"))
	button("depart","Travel",Rect2(1017,836,114,60),depart,cost>0 and cost<=run.credits)

func select_destination(direction: int):
	destination = clampi(destination+direction,0,run.ports.size()-1)
	var focus_next := destination == 0 or (direction > 0 and destination < run.ports.size()-1)
	draw_again("next" if focus_next else "prev")

func depart():
	var cost := run.fare(destination)
	if cost == 0 or cost>run.credits:
		return
	trip = run.prepare_trip(destination)
	if trip == null:
		return
	skipped = false
	presented = false
	elapsed = 0
	show_screen("flight")

func draw_flight():
	picture("Screens/travelBackground",FULL)
	ship = Sprite2D.new()
	ship.texture = preload("res://content/Screens/shipAnimation.png")
	ship.hframes = int(run.rules["ship frames"])
	ship.centered = false
	surface.add_child(ship)
	update_ship()
	var route := "Traveling from %s to %s..." % [run.ports[run.port].name,run.ports[destination].name]
	panel(Rect2(148,840,1240,58),Color("#07121bc9"))
	caption(route,Rect2(155,842,1226,52),28,Color.WHITE,true)
	skip = button("skip","Press SPACE or ENTER to skip",Rect2(520,912,496,51),skip_flight,true,true,25)
	skip.visible = elapsed > run.rules["skip delay"]

func flight_progress(t: float) -> float:
	return lerpf(t, smoothstep(0.0, 1.0, t), FLIGHT_EASING)

func crossing_time() -> float:
	var width := float(ship.texture.get_width()) / ship.hframes
	return run.duration(destination) * (FULL.size.x + width) / (FULL.size.x + 2 * width)

func update_ship():
	var width := float(ship.texture.get_width()) / ship.hframes
	# Ease the visible crossing, preserving the original offscreen delay before landing.
	var crossing := FULL.size.x + width
	var visible_time := crossing_time()
	var progress := flight_progress(clampf(elapsed / visible_time, 0.0, 1.0))
	ship.position = Vector2(-width + crossing * progress, (FULL.size.y - ship.texture.get_height()) / 2.0)
	ship.frame = floori(elapsed*float(run.rules["ship animation rate"])) % ship.hframes
	ship.offset.x = SHIP_HULL_OFFSETS[ship.frame]

func _process(delta):
	if screen != "flight":
		return
	elapsed += delta
	update_ship()
	skip.visible = elapsed > run.rules["skip delay"]
	skip.modulate.a = clampf((elapsed-float(run.rules["skip delay"]))*2.0,0.0,1.0)
	if not presented and trip.in_transit() and elapsed >= crossing_time() * 0.5:
		present_encounter()
	elif elapsed >= run.duration(destination):
		land()

func skip_flight():
	if screen != "flight":
		return
	skipped = true
	land()

func present_encounter():
	presented = true
	show_screen("encounter")

func choose_response(risk: bool):
	if screen == "encounter" and not trip.offer.is_empty():
		trip.resolve(risk)
		show_screen("encounter")

func continue_trip():
	if screen != "encounter" or not trip.offer.is_empty():
		return
	if trip.in_transit() and not skipped:
		show_screen("flight")
	else:
		land()

func land():
	if trip == null:
		return
	if not presented and not trip.news.is_empty():
		present_encounter()
		return
	if not run.commit_trip(trip):
		return
	trip = null
	var next := "over" if run.stranded() else "port"
	var saved := run.save(next)
	show_screen(next)
	if next == "port" and presented:
		buttons.market.grab_focus()
	if not saved:
		notice("Autosave failed. You can try Save Game from the menu.")

func leave_game_over():
	suspended = ""
	message = ""
	show_screen("menu")

func draw_over():
	picture("Screens/gameover_broke",FULL)
	distress_terminal()
	caption("GAME OVER",Rect2(100,90,528,76),62,Color("#ff796e"),true)
	caption("Stranded at "+str(run.ports[run.port].name),Rect2(100,169,528,43),28,CYAN,true)
	var labels := ["Credits aboard", "Sellable cargo value", "Cheapest passage"]
	var values := [run.credits, run.sellable_value(), run.rules["same zone fare"]]
	for i in labels.size():
		var y := 238 + i*43
		caption(labels[i],Rect2(114,y,318,40),26,INK)
		var amount := caption("%d credits" % values[i],Rect2(438,y,176,40),26,AMBER)
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var restart := button("restart","New Game",Rect2(201,405,326,68),new_game,true,false,32)
	button("menu","Main Menu",Rect2(201,483,326,68),leave_game_over,true,false,32)
	restart.grab_focus()

func take_picture():
	for i in 120:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	var result := ERR_CANT_CREATE if frame == null else frame.save_png(shot_path)
	get_tree().quit(0 if result == OK else 1)

