extends "res://scripts/console_view.gd"

const Voyage = preload("res://scripts/voyage.gd")
const Sound = preload("res://scripts/audio.gd")
# Horizontal correction for the hull in each cell of shipAnimation.png.
const SHIP_HULL_OFFSETS = [0, 0, 2, 4, 6, 8]
const FLIGHT_EASING := 0.20

var run := Voyage.new()
var sound := Sound.new()
var menu_dialog := ""
var screen := "menu"
var suspended := ""
var trade_item := ""
var trade_port := 0
var buying := true
var trade_quantity := 1
var destination := 0
var fuel_quantity := 0
var fuel_added := 0
var fuel_origin := "port"
var preview_order := {}
var board_dialog := ""
var board_side := 0
var board_item := ""
var board_page := 0
var board_hold := false
var bid_page := 0
var licensed := false
var insured := false
var review_page := 0
var yard_order := {}
var last_outfit := {}
var yard_id := ""
var broker_order := {}
var broker_item := ""
var broker_quantity := 0
var broker_dialog := ""
var page := 0
var board_ports := []
var board_origin := "trade"
var board_focus := "board"
var rescue_order := {}
var manifest_item := ""
var manifest_quantity := 1
var manifest_dialog := ""
var manifest_order := {}
var history_page := 0
var manifest_feedback := ""
var encounter_choice := "pay"
var inspection_choice := ""
var inspection_page := 0
var inspection_rows := []
var inspection_risk := 0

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
	if screen in ["menu","trade","manifest","receipt","trade_market","travel","route_market","encounter","fuel","rescue","board","review","broker","yard","yard_receipt","allocate","policy"] and event is InputEventMouseButton and event.double_click:
		get_viewport().set_input_as_handled()
		return
	if busy or not event is InputEventKey or not event.pressed or event.echo:
		return
	if screen=="encounter" and encounter_shortcut(event.keycode):
		get_viewport().set_input_as_handled()
		return
	if screen=="manifest" and manifest_shortcut(event.keycode):
		get_viewport().set_input_as_handled()
		return
	if screen=="fuel" and fuel_shortcut(event.keycode):
		get_viewport().set_input_as_handled()
		return
	if screen=="broker" and broker_shortcut(event.keycode):
		get_viewport().set_input_as_handled()
		return
	if screen=="yard" and yard_shortcut(event.keycode):
		get_viewport().set_input_as_handled()
		return
	if screen in ["allocate","yard_receipt"] and event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		buttons["return" if screen=="allocate" else "continue"].pressed.emit()
		return
	if screen=="board":
		if not board_dialog.is_empty() and event.keycode==KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			dismiss_board_detail()
			return
		if board_dialog.is_empty() and event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_H]:
			get_viewport().set_input_as_handled()
			if event.keycode==KEY_H:
				board_filter(not board_hold)
			else:
				browse_board(1,1 if event.keycode==KEY_RIGHT else -1)
			return
	if screen=="trade" and trade_shortcut(event.keycode):
		get_viewport().set_input_as_handled()
		return
	match event.keycode:
		KEY_ESCAPE:
			if screen == "menu" and not menu_dialog.is_empty():
				get_viewport().set_input_as_handled()
				close_menu_dialog()
				return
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
		KEY_UP, KEY_DOWN:
			if screen=="travel" and buttons["dest_"+run.ports[destination].id].has_focus():
				get_viewport().set_input_as_handled()
				buttons.board.grab_focus()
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
		"yard","yard_receipt","allocate": draw_yard()
		"policy": draw_policy()
		"route_market": draw_route_market()
		"review": draw_review()
		"trade","receipt","trade_market": draw_trade()
		"manifest": draw_manifest()
		"travel": draw_travel()
		"fuel": draw_fuel()
		"board": draw_board()
		"broker": draw_broker()
		"rescue": draw_rescue()
		"flight": draw_flight()
		"encounter":
			if trip.offer.has("exposed") or not trip.inspection_result.is_empty():
				draw_inspection()
			else:
				draw_encounter(run,trip,encounter_choice,select_response,confirm_response,continue_trip)
		"over": draw_over()
	sound.theme_song("singularity" if screen == "menu" else "world_default")

func resume():
	var previous := suspended
	suspended = ""
	message = ""
	show_screen(previous)

func draw_menu():
	menu_dialog = ""
	var paused := not suspended.is_empty()
	var ready_data := not run.laws.is_empty() and not run.ships.is_empty()
	var status := ""
	if paused:
		status = "PAUSED  /  "
		if suspended=="flight":
			status += "In flight · Bound for "+ROUTE_NAMES[destination]
		elif suspended=="encounter":
			status += trip.news+" · In flight"
		else:
			status += ROUTE_NAMES[run.port]+"   ·   "+encounter_money(run.credits)
	menu_scene(status)
	# Inspect the slot without replacing the active voyage or advancing either RNG.
	var slot := Voyage.new(run)
	slot.save_path = run.save_path
	var exists := FileAccess.file_exists(slot.save_path) or slot.legacy_available()
	var readable := ready_data and exists and not slot.load_slot().is_empty()
	var load_action := open_menu_dialog.bind("LoadGame",slot if readable else null)
	var start_action := open_menu_dialog.bind("NewGame")
	var quit_action := open_menu_dialog.bind("Quit")
	var initial := "NewGame"
	if paused:
		initial = "resume"
		var can_save := trip==null and run.port>=0 and not run.stranded()
		menu_row("resume","Resume Voyage","menu_resume",381,56,resume,true)
		menu_row("SaveGame","Save Game","menu_save",444,56,open_menu_dialog.bind("SaveGame",slot if readable else null),false,"" if can_save else "At port only",can_save)
		menu_row("LoadGame","Load Game","menu_load",507,56,load_action,false,"" if exists else "No saved voyage",exists)
		menu_row("NewGame","New Game","menu_new",570,56,start_action)
		menu_row("Quit","Quit","menu_quit",633,56,quit_action)
	elif readable:
		initial = "LoadGame"
		var summary := "%s · %s · %d %s" % [ROUTE_NAMES[slot.port],encounter_money(slot.credits),slot.completed,"jump" if slot.completed==1 else "jumps"]
		menu_row("LoadGame","Continue","menu_ship",381,106,load_action,true,summary)
		menu_row("NewGame","New Game","menu_new",505,80,start_action)
		menu_row("Quit","Quit","menu_quit",603,80,quit_action)
	else:
		var start := "%d CR  ·  %s" % [run.rules["starting credits"],run.ships.starter.name] if ready_data else "Invalid law or equipment data"
		menu_row("NewGame","New Game","menu_new",366,106,start_action,ready_data,start,ready_data)
		menu_row("LoadGame","Load Game","menu_load",487,106,load_action,false,"Save unavailable" if exists else "No saved voyage",exists and ready_data)
		menu_row("Quit","Quit","menu_quit",608,80,quit_action)
	buttons[initial if ready_data else "Quit"].grab_focus()

func close_menu_dialog():
	var focus := menu_dialog
	show_screen("menu")
	if buttons.has(focus) and not buttons[focus].disabled:
		buttons[focus].grab_focus()

func open_menu_dialog(action: String, slot = null):
	if busy or not menu_dialog.is_empty():
		return
	menu_dialog = action
	var paused := not suspended.is_empty()
	var exists := FileAccess.file_exists(run.save_path)
	match action:
		"NewGame":
			var detail := "Start with a %s, %d CR and a full tank." % [run.ships.starter.name,run.rules["starting credits"]]
			var warning := "Your next save or autosave will replace the old voyage." if exists else "Your first save will create a voyage slot."
			menu_question("Start a new voyage?",detail,"Unsaved progress will be lost." if paused else warning,
				"Start voyage",close_menu_dialog,new_game,false,paused and exists)
		"SaveGame":
			var detail: String = run.ports[run.port].name+"   ·   "+encounter_money(run.credits)
			var warning := "This replaces the existing save." if exists else "This creates your first save."
			if slot!=null and exists:
				warning = "This replaces the save at "+ROUTE_NAMES[slot.port]+"."
			menu_question("Save this voyage?",detail,warning,"Save game",close_menu_dialog,manual_save)
		"LoadGame":
			if slot==null:
				menu_error("Save unavailable","The saved voyage could not be read.",close_menu_dialog)
				return
			if not paused:
				load_game()
				return
			var detail: String = slot.ports[slot.port].name+"   ·   "+encounter_money(slot.credits)
			menu_question("Load saved voyage?",detail,"Unsaved progress will be lost.","Load game",close_menu_dialog,load_game)
		"Quit":
			var detail := "Your saved voyage will stay on this computer." if exists or run.legacy_available() else "You can start a voyage next time."
			menu_question("Quit Star Smuggler?","Unsaved progress will be lost." if paused else detail,
				"You can save when you reach port." if trip!=null else "","Quit game",close_menu_dialog,get_tree().quit,true)

func new_game():
	if busy:
		return
	busy = true
	for row in buttons.values():
		row.disabled = true
	await get_tree().create_timer(float(run.rules["new game delay"])).timeout
	trip = null
	run.start()
	suspended = ""
	message = ""
	busy = false
	menu_dialog = ""
	show_screen("port")

func manual_save():
	if trip != null or run.port < 0 or run.stranded():
		return
	var target := "travel" if suspended == "travel" else "port"
	var success := run.save(target)
	show_screen("menu")
	menu_dialog = "SaveGame"
	if success:
		menu_saved(run,close_menu_dialog)
	else:
		menu_error("Save failed","Check available disk space and try again.",close_menu_dialog)

func load_game():
	var loaded := run.load_slot()
	if loaded.is_empty():
		menu_error("Save unavailable","The saved voyage could not be read.",close_menu_dialog)
		return
	menu_dialog = ""
	message = ""
	suspended = ""
	trip = null
	if loaded == "travel":
		open_routes()
	else:
		show_screen(loaded)

func notice(words: String):
	if screen=="travel":
		route_notice(words)
		return
	if screen=="port":
		panel(Rect2(48,472,918,98),PORT_INK)
		port_label(words,Rect2(80,472,856,98),26,PORT_GOLD,port_sans,true)
		return
	panel(Rect2(230,935,1076,51))
	caption(words, Rect2(240,935,1056,51), 22, AMBER, true)

func status_text() -> String:
	return "%d CR   Cargo %d/%d   Fuel %d/%d" % [run.credits,run.cargo_load(),run.capacity,run.fuel,run.tank_capacity()]

func draw_port():
	var tip := run.trade_tip()
	if run.credits<run.minimum_refill_cost() and run.can_sell_equipment():
		tip = "Need fuel? Trade in equipment at the shipyard."
	port_scene(run,tip)
	port_service("market","Visit trader","Buy and sell cargo","Trader",228,PORT_GOLD,open_market)
	port_service("board","Market board","Prices, news & laws","Market",343,Color("#79c7ff"),open_board)
	port_service("yard","Shipyard","Hulls & equipment","Yard",458,Color("#c7a3ff"),open_yard)
	var fuel_note := "%d CR per unit" % run.fuel_price()
	if run.fuel==run.tank_capacity():
		fuel_note = "Tank full"
	elif run.refuel_limit()==0:
		fuel_note = "Insufficient credits"
	port_service("fuel","Refuel ship",fuel_note,"Fuel",573,PORT_MINT,open_fuel,run.refuel_limit()>0)
	if run.ports[run.port].id in run.laws.brokers:
		port_service("broker","Black market","Illicit trade","Broker",688,PORT_CORAL,open_broker)
	port_departure(open_routes)
	port_bulletin(run,open_board.bind("bulletin"))
	buttons.market.grab_focus()

func open_yard():
	pick_part(run.hull)

func pick_part(id: String):
	yard_id = id
	message = ""
	show_screen("yard")

func open_modules():
	for id in YARD_MODULES:
		if id not in run.modules and run.hull in run.upgrades[id].hulls:
			pick_part(id)
			return
	pick_part(YARD_MODULES[0])

func yard_shortcut(code: Key) -> bool:
	if code in [KEY_H,KEY_M]:
		buttons["hulls" if code==KEY_H else "modules"].pressed.emit()
		return true
	var focused = buttons.find_key(get_viewport().gui_get_focus_owner())
	if focused==null or not focused.begins_with("part_"):
		return false
	var ids := YARD_HULLS if yard_id in run.ships else YARD_MODULES
	var stride := 1 if yard_id in run.ships else 2
	var direction := {KEY_LEFT:-1,KEY_RIGHT:1,KEY_UP:-stride,KEY_DOWN:stride}
	if not direction.has(code):
		return false
	var index := wrapi(ids.find(focused.trim_prefix("part_"))+direction[code],0,ids.size())
	buttons["part_"+ids[index]].pressed.emit()
	return true

func draw_yard():
	yard_order = run.yard_quote(yard_id)
	var hull := yard_id in run.ships
	var sale := yard_id in run.modules
	yard_scene(run,yard_order.model)
	trade_button("return","‹ Back to port",Rect2(36,131,219,54),return_to_port.bind("yard"),true,Color.TRANSPARENT,22)
	trade_button("hulls","Hulls",Rect2(36,549,167,62),open_yard,true,PORT_MINT if hull else Color.TRANSPARENT)
	trade_button("modules","Modules",Rect2(215,549,186,62),open_modules,true,Color.TRANSPARENT if hull else PORT_MINT)
	for i in int(run.ships[run.hull].slots):
		var x := 565+i*38
		if i<run.modules.size():
			var id: String = run.modules[i]
			var slot := port_action("slot_"+id,run.upgrades[id].name,Rect2(x-3,551,35,56),pick_part.bind(id))
			slot.tooltip_text = run.upgrades[id].name
			panel(Rect2(x,566,28,28),PORT_MINT)
			board_text("✓",x,566,28,28,19,PORT_INK).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		else:
			panel(Rect2(x,566,28,28),Color("#173139"))
	trade_button("allocate","Concealed hold",Rect2(728,549,221,62),open_allocations,true,Color.TRANSPARENT,21)
	for id in (YARD_HULLS if hull else YARD_MODULES):
		yard_card(run,id,id==yard_id,pick_part.bind(id))
	yard_panel(run,yard_order)
	var action := "Trade hull" if hull else ("Sell module" if sale else "Install module")
	var delta: int = yard_order.refund-yard_order.cost
	var label := "%s · %s%s CR" % [action,"+" if delta>0 else "",grouped_number(absi(delta))]
	if not yard_order.reason.is_empty():
		label = "Current hull" if run.hull==yard_id else "Unavailable"
	trade_button("confirm",label,Rect2(1026,920,468,76),confirm_yard,yard_order.reason.is_empty(),PORT_GOLD if sale else PORT_MINT)
	match screen:
		"yard_receipt":
			yard_receipt(run,last_outfit,message)
			if last_outfit.id=="hidden" and "hidden" in run.modules:
				trade_button("continue","Continue",Rect2(343,756,313,77),pick_part.bind(yard_id)).grab_focus()
				trade_button("assign","Assign cargo",Rect2(678,756,513,77),open_allocations,true,PORT_MINT)
			else:
				trade_button("continue","Continue outfitting",Rect2(343,756,848,77),pick_part.bind(yard_id),true,PORT_MINT).grab_focus()
		"allocate":
			draw_cargo_options()
		_:
			buttons["part_"+yard_id].grab_focus()

func return_to_port(service: String):
	show_screen("port")
	buttons[service].grab_focus()

func confirm_yard():
	if screen!="yard" or not run.outfit(yard_order):
		return
	last_outfit = yard_order
	message = "" if run.save("port") else "Change applied. Autosave failed. Retry from menu."
	show_screen("yard_receipt")

func open_allocations():
	if "hidden" not in run.modules:
		pick_part("hidden")
		return
	message = ""
	records("allocate",0)

func assign_unit(id: String, delta: int):
	if screen!="allocate" or not run.assign_hidden(id,delta):
		return
	message = "" if run.save("port") else "Autosave failed. Retry from menu."
	show_screen("allocate")
	var focus := ("hide_" if delta>0 else "show_")+id
	if buttons[focus].disabled:
		focus = ("show_" if delta>0 else "hide_")+id
	buttons[focus].grab_focus()

func draw_cargo_options():
	board_popup("CARGO MANAGEMENT","Concealed hold")
	var used := run.hidden_count()
	var limit: int = run.upgrades.hidden.effect
	board_text("Assigned  %d / %d" % [used,limit],343,340,475,53,28,PORT_MINT,true)
	board_text("Uses normal cargo space",826,342,365,50,24,PORT_GRAY)
	var ids := run.cargo.keys()
	var pages := maxi(1,ceili(ids.size()/3.0))
	if ids.is_empty():
		board_text("Your hold is empty.",343,464,800,55,29,PORT_GRAY)
	for i in range(page*3,mini(page*3+3,ids.size())):
		var id: String = ids[i]
		var n := int(run.concealed.get(id,0))
		var y := 420+78*(i%3)
		commodity_icon(id,344,y+8,42)
		board_text(run.items[id].name,408,y,307,57,26)
		board_text("%d aboard" % run.cargo[id],725,y,186,57,23,PORT_GRAY,true)
		trade_button("show_"+id,"−",Rect2(923,y,65,57),assign_unit.bind(id,-1),n>0)
		board_text(str(n),1025,y,55,57,27,PORT_WHITE,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		trade_button("hide_"+id,"+",Rect2(1126,y,65,57),assign_unit.bind(id,1),n<run.cargo[id] and used<limit)
	var advice := "Hidden cargo is uninsured. Port laws and pirate losses still apply."
	board_text(advice if message.is_empty() else message,343,669,848,54,24,PORT_GOLD if message.is_empty() else PORT_CORAL)
	var left := 343
	if pages>1:
		trade_button("prev","‹",Rect2(343,756,70,77),records.bind("allocate",page-1),page>0)
		board_text("%d / %d" % [page+1,pages],432,756,104,77,24,PORT_GRAY,true)
		trade_button("next","›",Rect2(544,756,70,77),records.bind("allocate",page+1),page+1<pages)
		left = 645
	trade_button("return","Done",Rect2(left,756,1191-left,77),close_options,true,PORT_MINT).grab_focus()

func open_policy():
	review_page = page
	records("policy",0)

func close_options():
	if screen=="allocate":
		pick_part(yard_id)
		buttons.allocate.grab_focus()
	else:
		records("review",review_page)
		buttons.policy.grab_focus()

func toggle_cover():
	insured = not insured
	close_options()

func review_departure():
	insured = false
	licensed = false
	records("review",0)

func toggle_permit():
	licensed = not licensed
	insured = false
	draw_again("permit")

func open_broker():
	broker_dialog = ""
	message = ""
	select_broker_item(first_broker_item())

func first_broker_item() -> String:
	for id in run.cargo:
		if run.broker_limit(id)>0:
			return id
	return "" if run.cargo.is_empty() else run.cargo.keys()[0]

func select_broker_item(id: String):
	broker_item = id
	broker_quantity = 0 if id.is_empty() else run.broker_limit(id)
	show_screen("broker")

func broker_shortcut(code: Key) -> bool:
	if not broker_dialog.is_empty():
		if code==KEY_ESCAPE:
			buttons["return"].pressed.emit()
			return true
		return false
	if broker_item.is_empty():
		return false
	if code in [KEY_UP,KEY_DOWN]:
		var ids := run.cargo.keys()
		var delta := 1 if code==KEY_DOWN else -1
		clicked()
		select_broker_item(ids[wrapi(ids.find(broker_item)+delta,0,ids.size())])
		return true
	var action: String = {KEY_LEFT:"minus",KEY_RIGHT:"plus",KEY_M:"max"}.get(code,"")
	if action.is_empty():
		return false
	if not buttons[action].disabled:
		buttons[action].pressed.emit()
	return true

func adjust_deal(qty: int, action: String):
	broker_quantity = qty
	draw_again(action)

func show_broker_dialog(kind: String):
	broker_dialog = kind
	message = ""
	show_screen("broker")

func close_broker_dialog():
	var focus := broker_dialog
	broker_dialog = ""
	message = ""
	show_screen("broker")
	if buttons.has(focus) and not buttons[focus].disabled:
		buttons[focus].grab_focus()

func complete_deal():
	if screen!="broker" or broker_dialog!="review":
		return
	if not run.sell_illicit(broker_order):
		open_broker()
		notice("Offer changed. Review the updated prices.")
		return
	message = "" if run.save("port") else "Sale complete. Autosave failed. Retry from the menu."
	broker_dialog = "receipt"
	if not run.cargo.has(broker_item):
		broker_item = first_broker_item()
	broker_quantity = 0 if broker_item.is_empty() else run.broker_limit(broker_item)
	show_screen("broker")

func draw_broker():
	broker_scene(run)
	var ids := run.cargo.keys()
	var start := maxi(0,ids.find(broker_item))
	start -= start%BROKER_ROWS
	for i in range(start,mini(start+BROKER_ROWS,ids.size())):
		var id: String = ids[i]
		broker_row(run,id,489+(i-start)*78,id==broker_item,select_broker_item.bind(id))
	broker_button("return","‹ Back to port",Rect2(39,919,241,67),return_to_port.bind("broker"),true,Color.TRANSPARENT,23)
	broker_button("terms","Broker terms",Rect2(296,919,224,67),show_broker_dialog.bind("terms"),true,Color.TRANSPARENT,23)
	broker_button("laws","Port laws",Rect2(535,919,183,67),show_broker_dialog.bind("laws"),true,Color.TRANSPARENT,23)
	var pages := maxi(1,ceili(float(ids.size())/BROKER_ROWS))
	var current := floori(float(start)/BROKER_ROWS)+1
	broker_button("prev","‹",Rect2(753,919,53,67),broker_page.bind(start-BROKER_ROWS),current>1,Color.TRANSPARENT,34)
	board_text("%d/%d" % [current,pages],806,919,91,67,23,PORT_WHITE,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	broker_button("next","›",Rect2(897,919,53,67),broker_page.bind(start+BROKER_ROWS),current<pages,Color.TRANSPARENT,34)
	# Keep the reviewed quote intact while drawing the updated hold behind a receipt.
	var preview := run.broker_quote(broker_item,broker_quantity)
	if broker_dialog.is_empty():
		broker_order = preview
	broker_offer(run,broker_item,preview)
	var primary := Rect2(1027,908,465,82)
	if broker_item.is_empty():
		broker_button("back","Back to port",primary,return_to_port.bind("broker"),true,BROKER_LILAC)
		buttons["return"].grab_focus()
	else:
		var limit := run.broker_limit(broker_item)
		broker_button("minus","−",Rect2(1027,401,76,64),adjust_deal.bind(broker_quantity-1,"minus"),broker_quantity>1,Color.TRANSPARENT,34)
		broker_button("plus","+",Rect2(1234,401,76,64),adjust_deal.bind(broker_quantity+1,"plus"),broker_quantity<limit,Color.TRANSPARENT,34)
		broker_button("max","Sell max",Rect2(1327,401,165,64),adjust_deal.bind(limit,"max"),limit>0,Color.TRANSPARENT,23)
		var label := "No demand" if preview.is_empty() else "Review sale · "+grouped_number(preview.net)+" CR"
		broker_button("review",label,primary,show_broker_dialog.bind("review"),not preview.is_empty(),PORT_CORAL,26)
		buttons["deal_"+broker_item].grab_focus()
	if not broker_dialog.is_empty():
		draw_broker_dialog()

func broker_page(start: int):
	select_broker_item(run.cargo.keys()[start])

func draw_broker_dialog():
	match broker_dialog:
		"terms":
			broker_terms(run)
		"laws":
			board_laws(run,run.port,true)
		"review","receipt":
			broker_review(run,broker_order,broker_dialog=="receipt",message)
	if broker_dialog=="review":
		broker_button("return","Cancel",Rect2(343,755,274,77),close_broker_dialog).grab_focus()
		broker_button("confirm","Confirm illicit sale",Rect2(640,755,551,77),complete_deal,true,PORT_CORAL,26)
	else:
		var label := "Continue" if broker_dialog=="receipt" else "Back to broker"
		broker_button("return",label,Rect2(343,755,848,77),close_broker_dialog,true,BROKER_LILAC,26).grab_focus()

func start_inspection():
	inspection_rows.clear()
	inspection_risk = 0
	inspection_page = 0
	var plan: Dictionary = trip.offer
	# Retain the departure scan through resolution, including split shipments.
	for group in ["exposed","hidden","covered","legal"]:
		for id in plan.departure_units:
			var qty: int = plan.departure_units[id]
			if group=="legal":
				for key in ["exposed","hidden","covered"]:
					qty -= int(plan[key].get(id,0))
			else:
				qty = plan[group].get(id,0)
			if qty<=0:
				continue
			var status := "Legal"
			var reason := "Unrestricted"
			match group:
				"exposed":
					inspection_risk += qty
					status = "Exposed"
					reason = "No permit"
					if run.law(trip.port,id,"import")=="prohibited":
						reason = "Import ban"
					elif run.law(run.port,id,"export")=="prohibited":
						reason = "Export ban"
				"hidden":
					status = "Concealed"
					reason = "Hidden hold"
				"covered":
					status = "Cleared"
					reason = "Declaration"
					if run.grace.get(id,0)<qty:
						if "licence" in run.modules and run.ports[trip.port].id==run.upgrades.licence.port and id==run.upgrades.licence.item:
							reason = "Trade licence"
						else:
							status = "Permit"
							reason = "Trip permit"
			inspection_rows.append({"id":id,"qty":qty,"status":status,"reason":reason})
	inspection_choice = "surrender" if inspection_risk else "declare"

func encounter_shortcut(code: Key) -> bool:
	if code in [KEY_LEFT,KEY_RIGHT] and buttons.has("prev"):
		var arrow := "prev" if code==KEY_LEFT else "next"
		if not buttons[arrow].disabled:
			buttons[arrow].pressed.emit()
		return true
	var inspection := buttons.has("surrender")
	if not inspection and not buttons.has("risk"):
		return false
	var selected := inspection_choice if inspection else encounter_choice
	var choices := CUSTOMS_ACTIONS if inspection else ["pay","risk"]
	if code in [KEY_UP,KEY_DOWN]:
		var index := choices.find(selected)
		var delta := 1 if code==KEY_DOWN else -1
		for i in choices.size():
			index = wrapi(index+delta,0,choices.size())
			var option: Button = buttons[choices[index]]
			if not option.disabled:
				option.pressed.emit()
				return true
	if code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and buttons[selected].has_focus():
		clicked()
		buttons.confirm.grab_focus()
		return true
	return false

func select_inspection(choice: String):
	inspection_choice = choice
	show_screen("encounter")

func scan_page(delta: int):
	inspection_page += delta
	draw_again("prev" if delta<0 else "next")

func draw_inspection():
	customs_scene(trip,inspection_rows,inspection_page,inspection_risk)
	var pages := ceili(inspection_rows.size()/float(SCAN_ROWS))
	if pages>1:
		trade_button("prev","‹",Rect2(656,909,70,68),scan_page.bind(-1),inspection_page>0,Color.TRANSPARENT,34)
		board_text("%d / %d" % [inspection_page+1,pages],726,909,140,68,25,PORT_WHITE,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		trade_button("next","›",Rect2(866,909,70,68),scan_page.bind(1),inspection_page+1<pages,Color.TRANSPARENT,34)
	var primary := Rect2(1028,894,464,82)
	if not trip.inspection_result.is_empty():
		customs_report(trip)
		trade_button("continue","Continue",primary,continue_trip,true,PORT_MINT,28).grab_focus()
	elif not inspection_risk:
		customs_documents()
		trade_button("declare","Show documents",primary,answer_customs,true,PORT_MINT,28).grab_focus()
	else:
		for i in CUSTOMS_ACTIONS.size():
			var choice: String = CUSTOMS_ACTIONS[i]
			customs_response(trip,choice,choice==inspection_choice,218+i*126,select_inspection.bind(choice))
		customs_preview(trip,inspection_choice,inspection_risk)
		var label := "Surrender "+unit_count_text(inspection_risk)
		if inspection_choice=="bribe":
			label = "Pay %d CR bribe" % trip.offer.bribe
		elif inspection_choice=="forge":
			label = "Submit forgery"
		trade_button("confirm",label,primary,answer_customs,true,CUSTOMS_AMBER,28)
		buttons[inspection_choice].grab_focus()

func answer_customs():
	if screen=="encounter" and trip.resolve_customs(inspection_choice):
		show_screen("encounter")

func open_fuel():
	fuel_origin = screen
	reset_pump()

func reset_pump():
	fuel_added = 0
	fuel_quantity = run.refuel_limit()
	message = ""
	show_screen("fuel")

func fuel_shortcut(code: Key) -> bool:
	if fuel_added:
		if code==KEY_ESCAPE:
			buttons.again.pressed.emit()
			return true
		return false
	var action: String = {KEY_LEFT:"fuel-1",KEY_RIGHT:"fuel+1",KEY_UP:"fuel+10",KEY_DOWN:"fuel-10",KEY_M:"max"}.get(code,"")
	if action.is_empty():
		return false
	if not buttons[action].disabled:
		buttons[action].pressed.emit()
	return true

func adjust_fuel(delta: int, action: String):
	fuel_quantity = clampi(fuel_quantity+delta,1,run.refuel_limit())
	draw_again(action)

func purchase_fuel():
	if screen!="fuel" or fuel_added or not run.refuel(fuel_quantity):
		return
	fuel_added = fuel_quantity
	fuel_quantity = 0
	if not run.save(fuel_origin):
		message = "Autosave failed. Save from the menu."
	show_screen("fuel")

func leave_fuel():
	message = ""
	if fuel_origin=="travel":
		return_to_route("depart" if fuel_added and run.fuel>=run.fuel_cost(destination) else "fuel")
	else:
		return_to_port("ship" if run.refuel_limit()==0 else "fuel")

func draw_fuel():
	var to := destination if fuel_origin=="travel" else -1
	var back := "Back to route" if to>=0 else "Back to port"
	var limit := run.refuel_limit()
	fuel_panel(run,fuel_quantity,to)
	if to>=0 and to!=run.port:
		var need := run.fuel_cost(to)-run.fuel
		trade_button("exact","Set for jump",Rect2(46,928,349,61),adjust_fuel.bind(need-fuel_quantity,"exact"),
			need>0 and need<=limit and need!=fuel_quantity,Color.TRANSPARENT,23)
	for i in 4:
		var delta: int = [-10,-1,1,10][i]
		var action := "fuel%+d" % delta
		var enabled := fuel_quantity>1 if delta<0 else fuel_quantity<limit
		trade_button(action,"%+d" % delta,Rect2(1030+i*94,419,84,67),adjust_fuel.bind(delta,action),enabled)
	trade_button("max","Max",Rect2(1406,419,84,67),adjust_fuel.bind(limit,"max"),fuel_quantity<limit)
	trade_button("refuel","Confirm refuel",Rect2(1030,803,460,83),purchase_fuel,fuel_quantity>0,PORT_MINT,30)
	trade_button("back",back,Rect2(1030,907,460,73),leave_fuel)
	if fuel_added:
		fuel_receipt(run,fuel_added,to,message)
		trade_button("back",back,Rect2(343,755,412,77),leave_fuel,true,PORT_MINT,27).grab_focus()
		trade_button("again","Refuel more" if limit else "View tank",Rect2(778,755,413,77),reset_pump)
	else:
		buttons["fuel-1" if fuel_quantity>1 else "back"].grab_focus()

func open_market():
	trade_item = run.stock[0]
	buying = true
	trade_quantity = int(run.rules["initial quantity"])
	message = ""
	show_screen("trade")
	buttons["row_"+trade_item].grab_focus()

func open_routes():
	destination = run.nearest(run.port)
	message = ""
	show_screen("travel")

func trade_shortcut(code: Key) -> bool:
	var actions := {KEY_B:"buy",KEY_S:"sell",KEY_M:"max"}
	var action: String = actions.get(code,"")
	var focused = buttons.find_key(get_viewport().gui_get_focus_owner())
	if focused!=null and focused.begins_with("row_"):
		if code in [KEY_UP,KEY_DOWN]:
			var index := run.stock.find(focused.trim_prefix("row_"))
			var step := 1 if code==KEY_DOWN else -1
			action = "row_"+run.stock[wrapi(index+step,0,run.stock.size())]
		elif code in [KEY_LEFT,KEY_RIGHT]:
			action = "plus" if code==KEY_RIGHT else "minus"
	if action.is_empty():
		return false
	if not buttons[action].disabled:
		buttons[action].pressed.emit()
		if focused!=null and focused.begins_with("row_") and trade_item in run.stock:
			buttons["row_"+trade_item].grab_focus()
	return true

func select_trade(id: String, buy: bool, action: String):
	if screen!="trade" or trade_item!=id or buying!=buy:
		trade_item = id
		buying = buy
		trade_quantity = int(run.rules["initial quantity"])
		message = ""
		return_to_trade(action)

func set_trade_quantity(value: int, action: String):
	trade_quantity = value
	message = ""
	draw_again(action)

func confirm_trade():
	if screen != "trade":
		return
	if run.trade(trade_item,trade_quantity,buying,preview_order):
		message = ""
		trade_quantity = int(run.rules["initial quantity"])
		show_screen("receipt")
	else:
		message = "Trade changed. Review your order again."
		trade_quantity = int(run.rules["initial quantity"])
		return_to_trade("row_"+trade_item)

func return_to_trade(action: String):
	show_screen("trade")
	buttons[action if buttons.has(action) else "manifest"].grab_focus()

func open_board(focus := "board"):
	board_focus = focus
	board_origin = screen
	var first := destination if screen=="route_market" else run.port
	board_ports = [first,(first+1)%run.ports.size()]
	if screen=="trade_market" and trade_port!=first:
		board_ports[1] = trade_port
	board_page = 0
	board_hold = false
	board_dialog = ""
	show_screen("board")

func close_board():
	show_screen(board_origin)
	buttons[board_focus].grab_focus()

func set_board_port(side: int, index: int, focus: String):
	if index==board_ports[1-side]:
		return
	board_ports[side] = index
	board_page = 0
	board_dialog = ""
	draw_again(focus)

func browse_board(side: int, delta: int):
	var index: int = wrapi(board_ports[side]+delta,0,run.ports.size())
	if index == board_ports[1-side]:
		index = wrapi(index+delta,0,run.ports.size())
	set_board_port(side,index,"port_%d_%d" % [side,delta])

func board_filter(held: bool):
	board_hold = held
	board_page = 0
	draw_again("held" if held else "all")

func change_board_page(delta: int):
	board_page += delta
	show_screen("board")
	var focus := "next" if delta>0 else "prev"
	if buttons[focus].disabled:
		focus = "prev" if delta>0 else "next"
	buttons[focus].grab_focus()

func show_board_detail(kind: String, side := 0, item := ""):
	board_dialog = kind
	board_side = side
	board_item = item
	bid_page = 0
	show_screen("board")

func dismiss_board_detail():
	var focus := board_dialog+"_"+str(board_side)
	if board_dialog=="item":
		focus = "item_"+board_item
	elif board_dialog=="news":
		focus = "news"
	board_dialog = ""
	draw_again(focus)

func order_report():
	if screen!="board" or board_dialog!="report":
		return
	var bought := run.buy_report(board_ports[board_side])
	board_page = 0
	board_dialog = ""
	show_screen("board")
	buttons["bids_"+str(board_side)].grab_focus()
	if not bought:
		notice("Report unavailable. Check your balance and refuel reserve.")
	elif not run.save("travel" if board_origin=="route_market" else "port"):
		notice("Report purchased. Save failed. Retry from the menu.")

func draw_board():
	board_base(run)
	trade_button("return","‹ Back",Rect2(37,138,143,50),close_board,true,Color.TRANSPARENT,22)
	trade_button("all","All goods",Rect2(36,316,181,55),board_filter.bind(false),true,Color.TRANSPARENT if board_hold else PORT_MINT,22)
	trade_button("held","In hold",Rect2(228,316,175,55),board_filter.bind(true),true,PORT_MINT if board_hold else Color.TRANSPARENT,22)
	var observations := []
	# Only public profiles and recorded observations can reveal remote listings.
	var ids := run.cargo.keys()
	for side in 2:
		var index: int = board_ports[side]
		var report := run.observed(index)
		observations.append(report)
		draw_board_column(side,index,report)
		if not board_hold:
			var profile: Dictionary = run.profiles[run.ports[index].id]
			var rows: Dictionary = report.get("rows",{})
			for id in profile.exports+profile.buyers+rows.keys():
				if id not in ids:
					ids.append(id)
	var pages := maxi(1,ceili(float(ids.size())/BOARD_ROWS))
	board_page = clampi(board_page,0,pages-1)
	var start := board_page*BOARD_ROWS
	for i in range(start,mini(start+BOARD_ROWS,ids.size())):
		var id: String = ids[i]
		board_row(run,id,442+62*(i-start),board_ports,observations,show_board_detail.bind("item",0,id))
	if ids.is_empty():
		board_text("Your hold is empty.",40,495,730,60,29,PORT_GRAY)
		trade_button("show_all","Show all goods",Rect2(40,588,300,63),board_filter.bind(false))
	trade_button("prev","‹",Rect2(37,836,64,55),change_board_page.bind(-1),board_page>0,Color.TRANSPARENT,32)
	board_text("Page %d / %d" % [board_page+1,pages],136,837,189,55,23,PORT_WHITE,true)
	trade_button("next","›",Rect2(335,836,64,55),change_board_page.bind(1),board_page+1<pages,Color.TRANSPARENT,32)
	board_footer(run)
	trade_button("news","View news",Rect2(1322,940,175,56),show_board_detail.bind("news"),true,Color.TRANSPARENT,22)
	if board_dialog.is_empty():
		buttons["return"].grab_focus()
	else:
		draw_board_detail(observations)

func draw_board_column(side: int, index: int, report: Dictionary):
	var x := 450+543*side
	var key := str(side)
	board_header(run,index,x,report)
	var choose := port_action("choose_"+key,"Choose port • "+run.ports[index].name,
		Rect2(x+3,112,398,191),show_board_detail.bind("choose",side))
	choose.add_theme_stylebox_override("hover",style(Color("#6ef1d218"),PORT_MINT,2))
	choose.add_theme_stylebox_override("pressed",style(Color("#6ef1d230"),PORT_MINT,2))
	for delta in [-1,1]:
		var arrow := trade_button("port_%d_%d" % [side,delta],"‹" if delta<0 else "›",
			Rect2(x+(412 if delta<0 else 472),131,51,52),browse_board.bind(side,delta),true,Color.TRANSPARENT,35)
		arrow.accessibility_name = "Previous port" if delta<0 else "Next port"
	var status := run.report_status(index)
	var label := status
	if status.is_empty():
		label = "Free scan" if run.report_cost()==0 else "%s · %d CR" % ["Report" if report.is_empty() else "Refresh",run.report_cost()]
	trade_button("report_"+key,label,Rect2(x+282,316,237,55),show_board_detail.bind("report",side),status.is_empty(),PORT_GOLD,22)
	var bids := port_action("bids_"+key,"Hold bids for "+ROUTE_NAMES[index],Rect2(x+10,824,333,77),show_board_detail.bind("bids",side))
	bids.add_theme_stylebox_override("hover",style(Color("#6ef1d218"),PORT_MINT,2))
	bids.add_theme_stylebox_override("pressed",style(Color("#6ef1d230"),PORT_MINT,2))
	trade_button("laws_"+key,"Port laws",Rect2(x+355,836,163,55),show_board_detail.bind("laws",side),true,Color.TRANSPARENT,22)

func draw_board_detail(observations: Array):
	var index: int = board_ports[board_side]
	var p: Dictionary = run.ports[index]
	match board_dialog:
		"choose":
			board_popup("COMPARE MARKETS","Choose a port")
			for i in run.ports.size():
				var x := 340+(i%3)*290
				var y := 351+floori(i/3.0)*140
				var enabled: bool = i!=board_ports[1-board_side]
				var tile := port_action("pick_"+run.ports[i].id,run.ports[i].name,Rect2(x,y,269,122),
					set_board_port.bind(board_side,i,"choose_"+str(board_side)),enabled)
				tile.add_theme_stylebox_override("normal",style(Color("#0c2831"),PORT_MINT if index==i else PORT_EDGE,2))
				planet_icon(i,x+5,y+26)
				board_text(ROUTE_NAMES[i],x+99,y+16,162,50,28,PORT_WHITE if enabled else PORT_GRAY)
				var burn := run.fuel_cost(i)
				var route := "Docked" if not burn else "%d fuel" % burn
				board_text(route if enabled else "Other column",x+99,y+60,164,42,19,
					PORT_GRAY if not enabled else (PORT_CORAL if burn>run.fuel else PORT_MINT),true)
			buttons["pick_"+p.id].grab_focus()
		"report":
			var cost := run.report_cost()
			board_popup("MARKET REPORT" if cost else "SHIP SCANNER",p.name)
			board_text("Update supply, demand and next-unit prices at "+ROUTE_NAMES[index]+".",343,356,848,47,27)
			board_text("Prices may change before you arrive.",343,408,848,47,26,PORT_GRAY)
			board_pair("Report cost","%d CR" % cost if cost else "Free",523,PORT_GOLD)
			board_pair("Balance after","%d CR" % (run.credits-cost),594)
			trade_button("return","Cancel",Rect2(343,757,233,76),dismiss_board_detail).grab_focus()
			trade_button("confirm","Buy report · %d CR" % cost if cost else "Scan market",
				Rect2(600,757,591,76),order_report,run.report_status(index).is_empty(),PORT_MINT)
		"laws":
			board_laws(run,index)
		"item":
			board_commodity(run,board_item,board_ports,observations)
		"bids":
			draw_board_bids(index,observations[board_side])
		"news":
			draw_board_news()
	if board_dialog in ["item","laws","bids"] and not buttons.has("report"):
		trade_button("return","Back to board",Rect2(343,757,848,76),dismiss_board_detail,true,PORT_MINT).grab_focus()
	var close := trade_button("close","×",Rect2(1130,179,60,56),dismiss_board_detail,true,Color.TRANSPARENT,32)
	close.accessibility_name = "Close details"

func change_bid_page(delta: int):
	bid_page += delta
	show_screen("board")
	var focus := "next" if delta>0 else "prev"
	if buttons[focus].disabled:
		focus = "prev" if delta>0 else "next"
	buttons[focus].grab_focus()

func draw_board_bids(index: int, report: Dictionary):
	board_popup("CARGO ESTIMATE   /   "+ROUTE_NAMES[index].to_upper(),"Hold bids")
	var ids := run.cargo.keys()
	if ids.is_empty():
		board_text("Your hold is empty.",343,364,800,52,27,PORT_GRAY)
	var start := bid_page*4
	for i in range(start,mini(start+4,ids.size())):
		var id: String = ids[i]
		var value := "Unknown" if report.is_empty() else "%d CR" % run.cargo_bid(report,index,id)
		board_pair("%s × %d" % [run.items[id].name,run.cargo[id]],value,339+(i-start)*51)
	if ids.size()>4:
		trade_button("prev","‹",Rect2(343,551,62,46),change_bid_page.bind(-1),start>0)
		trade_button("next","›",Rect2(425,551,62,46),change_bid_page.bind(1),start+4<ids.size())
	panel(Rect2(343,604,848,2),PORT_EDGE)
	board_pair("Estimated proceeds","Unknown" if report.is_empty() else "%d CR" % run.cargo_estimate(report,index),615,PORT_GOLD)
	board_text("Includes bulk discounts. Prices and clearance may change on arrival.",343,674,848,47,23,PORT_GRAY)
	if report.is_empty() and run.report_status(index).is_empty():
		trade_button("report","Get report",Rect2(343,757,848,76),show_board_detail.bind("report",board_side),true,PORT_MINT).grab_focus()

func draw_board_news():
	var news: Dictionary = run.bulletins[run.bulletin.index]
	var target: int = run.port_indices[news.port]
	board_popup("MARKET NEWS   /   "+board_timing(run),news.name)
	var effect := "Reduced supply" if news.side=="supply" else "Increased demand"
	board_text("%s at %s  •  %d jumps total" % [effect,ROUTE_NAMES[target],news.duration],343,351,848,56,29)
	for i in news.items.size():
		var id: String = news.items[i]
		commodity_icon(id,343,451+i*75,42)
		board_pair("      "+run.items[id].name,"+%d%% local price" % (news.percent-100),447+i*75,PORT_GOLD)
	board_text("Check prices and remaining demand again on arrival.",343,649,848,48,25,PORT_GRAY)
	var origin: int = run.port if run.port!=target else (board_ports[1] if board_ports[0]==target else board_ports[0])
	trade_button("compare","Compare %s and %s" % [ROUTE_NAMES[origin],ROUTE_NAMES[target]],
		Rect2(343,757,848,76),compare_news.bind(origin,target),true,PORT_MINT).grab_focus()

func compare_news(origin: int, target: int):
	board_ports = [origin,target]
	board_dialog = ""
	board_hold = false
	board_page = 0
	draw_again("news")

func draw_rescue():
	rescue_order = run.emergency_offer()
	manifest_scene(run)
	salvage_review(run,rescue_order)
	trade_button("review","Review cargo",Rect2(343,755,412,77),review_rescue).grab_focus()
	trade_button("accept","Confirm sale",Rect2(778,755,413,77),accept_rescue,true,PORT_GOLD)

func review_rescue():
	open_market()
	open_manifest()

func accept_rescue():
	if screen != "rescue" or not run.accept_emergency(rescue_order):
		return
	show_screen("port")
	buttons["fuel" if run.credits>=run.minimum_refill_cost() else "market"].grab_focus()
	if not run.save("port"):
		notice("Sale complete. Save failed. Retry from the menu.")

func records(next: String, index: int):
	page = index
	show_screen(next)

func average_cost(id: String) -> String:
	if run.unknown_units(id) > 0:
		return "Avg unknown"
	if not run.lots.has(id):
		return ""
	return "Avg %.2f CR" % (float(run.lots[id].cost)/run.lots[id].units)

func draw_again(action: String):
	var was_focused := get_viewport().gui_get_focus_owner() != null
	show_screen(screen)
	if was_focused and buttons.has(action):
		if not buttons[action].disabled:
			buttons[action].grab_focus()
		elif screen == "trade":
			buttons.get("row_"+trade_item,buttons.manifest).grab_focus()

func draw_trade():
	trader_scene(run,buying)
	for i in run.stock.size():
		var id: String = run.stock[i]
		trade_row(run,id,430+i*77,buying,id==trade_item,select_trade.bind(id,buying,"row_"+id))
	trade_button("back","Back to port",Rect2(43,922,235,69),return_to_port.bind("market"))
	trade_button("board","Market board",Rect2(293,922,242,69),open_trade_market)
	trade_button("manifest","Manifest",Rect2(550,922,191,69),open_manifest)
	trade_button("done","Done →",Rect2(756,922,203,69),done_trading)
	match screen:
		"receipt":
			trade_receipt(run,preview_order)
			trade_primary("continue","Keep trading",return_to_trade.bind("row_"+trade_item)).grab_focus()
		"trade_market":
			draw_trade_market()
		_:
			draw_trade_panel()
			buttons.get("row_"+trade_item,buttons.sell).grab_focus()

func draw_trade_panel():
	var limit := run.trade_limit(trade_item,buying)
	trade_quantity = clampi(trade_quantity,mini(1,limit),limit)
	preview_order = run.quote(trade_item,trade_quantity,buying)
	var buy_item: String = trade_item if trade_item in run.stock else run.stock[0]
	trade_button("buy","Buy",Rect2(1044,151,219,68),select_trade.bind(buy_item,true,"buy"),
		true,PORT_MINT if buying else Color.TRANSPARENT,28)
	trade_button("sell","Sell",Rect2(1273,151,219,68),select_trade.bind(trade_item,false,"sell"),
		true,Color.TRANSPARENT if buying else PORT_GOLD,28)
	trade_details(run,trade_item,preview_order,message,average_cost(trade_item))
	trade_button("minus","−",Rect2(1044,503,70,68),set_trade_quantity.bind(trade_quantity-1,"minus"),trade_quantity>1)
	trade_button("plus","+",Rect2(1230,503,70,68),set_trade_quantity.bind(trade_quantity+1,"plus"),trade_quantity<limit)
	var maximum := "Buy max" if buying else ("Sell max" if limit<run.cargo.get(trade_item,0) else "Sell all")
	trade_button("max",maximum,Rect2(1316,503,176,68),set_trade_quantity.bind(limit,"max"),limit>0)
	if trade_quantity>1:
		var reset := "row_"+trade_item if trade_item in run.stock else "sell"
		trade_button("cancel","Reset quantity",Rect2(1044,842,238,49),set_trade_quantity.bind(1,reset))
	var label := "%s %d  ·  %d CR" % ["Buy" if buying else "Sell",trade_quantity,preview_order.total]
	trade_primary("confirm",label if limit else "Unavailable",confirm_trade,limit>0,PORT_MINT if buying else PORT_GOLD)

func open_manifest():
	manifest_item = trade_item if run.cargo.has(trade_item) else ""
	manifest_dialog = ""
	message = ""
	show_screen("manifest")

func select_cargo(id: String):
	manifest_item = id
	show_screen("manifest")

func manifest_shortcut(code: Key) -> bool:
	var action := ""
	match manifest_dialog:
		"":
			if code in [KEY_UP,KEY_DOWN] and not manifest_item.is_empty():
				var ids := run.cargo.keys()
				var step := 1 if code==KEY_DOWN else -1
				clicked()
				select_cargo(ids[wrapi(ids.find(manifest_item)+step,0,ids.size())])
				return true
			action = {KEY_H:"switch",KEY_S:"review",KEY_LEFT:"prev",KEY_RIGHT:"next"}.get(code,"")
		"review":
			action = {KEY_LEFT:"minus",KEY_RIGHT:"plus",KEY_M:"max"}.get(code,"")
		"history":
			action = {KEY_LEFT:"prev",KEY_RIGHT:"next"}.get(code,"")
	if not manifest_dialog.is_empty() and code==KEY_ESCAPE:
		action = "close"
	if not buttons.has(action):
		return false
	if not buttons[action].disabled:
		buttons[action].pressed.emit()
	return true

func manifest_popup(kind: String):
	manifest_dialog = kind
	manifest_quantity = 1
	history_page = 0
	show_screen("manifest")

func history_turn(delta: int):
	history_page += delta
	draw_again("next" if delta>0 else "prev")

func manifest_amount(qty: int, action: String):
	manifest_quantity = qty
	draw_again(action)

func complete_manifest_sale():
	if screen!="manifest" or manifest_dialog not in ["review","emergency"]:
		return
	var emergency := manifest_dialog=="emergency"
	var sold := run.accept_emergency(manifest_order) if emergency else run.trade(manifest_item,manifest_quantity,false,manifest_order)
	if not sold:
		manifest_popup("")
		notice("Offer changed. Review the current bid.")
		return
	manifest_feedback = "Sale recorded in History."
	if emergency:
		manifest_feedback = "Refuel at port." if run.credits>=run.minimum_refill_cost() else "Sell the remaining regular bids before refuelling."
		if not run.save("port"):
			manifest_feedback = "Sale complete. Save failed. Retry from the menu."
	manifest_popup("receipt")

func draw_manifest():
	var ids := run.cargo.keys()
	if not run.cargo.has(manifest_item):
		manifest_item = "" if ids.is_empty() else ids[0]
	var first := maxi(0,ids.find(manifest_item))
	first -= first%HOLD_ROWS
	var pages := maxi(1,ceili(ids.size()/float(HOLD_ROWS)))
	manifest_scene(run)
	for i in range(first,mini(first+HOLD_ROWS,ids.size())):
		manifest_row(run,ids[i],440+86*(i-first),ids[i]==manifest_item,select_cargo.bind(ids[i]))
	trade_button("switch","History",Rect2(40,922,173,69),manifest_popup.bind("history"))
	if pages>1:
		trade_button("prev","‹",Rect2(242,922,65,69),select_cargo.bind(ids[maxi(0,first-HOLD_ROWS)]),first>0,Color.TRANSPARENT,34)
		board_text("%d / %d" % [1+floori(first/float(HOLD_ROWS)),pages],307,922,126,69,25,PORT_WHITE,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		trade_button("next","›",Rect2(433,922,65,69),select_cargo.bind(ids[mini(ids.size()-1,first+HOLD_ROWS)]),first+HOLD_ROWS<ids.size(),Color.TRANSPARENT,34)
	if not ids.is_empty():
		manifest_detail(run,manifest_item)
		var limit := run.trade_limit(manifest_item,false)
		var label := "Review sale" if limit else "No local bid"
		if not run.sale_limit(manifest_item):
			label = "Sale prohibited" if run.law(run.port,manifest_item,"sale")=="prohibited" else "No clearance"
		var emergency := not run.emergency_offer().is_empty()
		if emergency:
			trade_button("rescue","Emergency sale",Rect2(1030,818,241 if limit else 460,77),manifest_popup.bind("emergency"),true,PORT_GOLD,23 if limit else 28)
		if limit or not emergency:
			var split := emergency and limit>0
			trade_button("review",label,Rect2(1284 if split else 1030,818,206 if split else 460,77),
				manifest_popup.bind("review"),limit>0,PORT_MINT,23 if split else 28)
	trade_button("return","Back to trader",Rect2(1030,913,460,77),return_to_trade.bind("manifest"),true,Color.TRANSPARENT,26)
	if manifest_dialog.is_empty():
		buttons.get("cargo_"+manifest_item,buttons["return"]).grab_focus()
	else:
		draw_manifest_popup()

func draw_manifest_popup():
	match manifest_dialog:
		"history":
			var pages := maxi(1,ceili(run.history.size()/float(HISTORY_ROWS)))
			manifest_history(run,history_page,pages)
			trade_button("prev","Prev",Rect2(343,755,151,77),history_turn.bind(-1),history_page>0)
			trade_button("next","Next",Rect2(508,755,151,77),history_turn.bind(1),history_page+1<pages)
			trade_button("close","Back to manifest",Rect2(681,755,510,77),manifest_popup.bind(""),true,PORT_MINT).grab_focus()
			return
		"receipt":
			manifest_receipt(run,manifest_order,manifest_feedback)
			trade_button("close","Back to manifest",Rect2(343,755,848,77),manifest_popup.bind(""),true,PORT_MINT).grab_focus()
			return
		"review":
			var limit := run.trade_limit(manifest_item,false)
			manifest_order = run.quote(manifest_item,manifest_quantity,false)
			manifest_review(run,manifest_order)
			trade_button("minus","−",Rect2(348,407,90,66),manifest_amount.bind(manifest_quantity-1,"minus"),manifest_quantity>1)
			trade_button("plus","+",Rect2(585,407,90,66),manifest_amount.bind(manifest_quantity+1,"plus"),manifest_quantity<limit)
			trade_button("max","Max",Rect2(694,407,145,66),manifest_amount.bind(limit,"max"),manifest_quantity<limit)
		"emergency":
			manifest_order = run.emergency_offer()
			salvage_review(run,manifest_order)
	trade_button("close","Cancel",Rect2(343,755,285,77),manifest_popup.bind("")).grab_focus()
	trade_button("confirm","Confirm sale",Rect2(650,755,541,77),complete_manifest_sale,true,PORT_GOLD if manifest_dialog=="emergency" else PORT_MINT)

func open_trade_market():
	# Start with a regular buyer for this item, even without a purchased report.
	trade_port = run.nearest(run.port)
	for i in run.ports.size():
		if i!=run.port and trade_item in run.profiles[run.ports[i].id].buyers:
			trade_port = i
			break
	show_screen("trade_market")

func browse_trade_market(delta: int):
	trade_port = wrapi(trade_port+delta,0,run.ports.size())
	draw_again("prev" if delta<0 else "next")

func draw_trade_market():
	var p: Dictionary = run.ports[trade_port]
	trade_heading("MARKET BOARD",p.name)
	var report := run.observed(trade_port)
	var age := "Public listings"
	if not report.is_empty():
		var jumps: int = run.completed-report.time
		age = "Current prices" if not jumps else ("Seen 1 jump ago" if jumps==1 else "Seen %d jumps ago" % jumps)
	trade_label(age,309,25,PORT_GOLD)
	trade_button("prev","‹",Rect2(1336,306,68,55),browse_trade_market.bind(-1))
	trade_button("next","›",Rect2(1423,306,68,55),browse_trade_market.bind(1))
	var burn := run.fuel_cost(trade_port)
	trade_pair("Fuel required","%d / %d" % [burn,run.fuel],386,PORT_MINT if burn<=run.fuel else PORT_CORAL)
	panel(Rect2(1044,459,448,2),PORT_EDGE)
	trade_label("REGULAR BUYERS",475,23,PORT_GRAY)
	var y := 529
	for id in run.profiles[p.id].buyers:
		var bid := "?"
		var row: Dictionary = report.get("rows",{}).get(id,{})
		if not row.is_empty():
			bid = "%d × %d CR" % [row.wanted,run.unit_price(row,false)] if row.wanted else "No bid"
		trade_pair(run.items[id].name,bid,y,PORT_MINT if trade_item==id else PORT_WHITE)
		y += 49
	trade_label("Prices can change before arrival.",693,23,PORT_GRAY)
	trade_button("compare","Compare prices & reports",Rect2(1044,781,448,80),open_board.bind("compare")).grab_focus()
	trade_primary("return","Back to trader",return_to_trade.bind("board"))

func done_trading():
	var next := run.dock_screen("travel")
	var saved := run.save(next)
	if next == "travel":
		open_routes()
	else:
		show_screen(next)
	if not saved:
		notice("Autosave failed. You can try Save Game from the menu.")

func draw_travel():
	route_scene(run,destination,"FLIGHT PLAN",choose_port,return_to_port.bind("ship"),"Back to port","back")
	route_plan(run,destination,select_destination)
	port_action("board","Market board",Rect2(1074,691,430,94),show_screen.bind("route_market"))
	port_icon("Market",1091,716,Color("#79c7ff"))
	port_label("Market board",Rect2(1168,695,282,46),30,PORT_WHITE,port_sans)
	port_label("Prices, news & laws",Rect2(1169,734,282,40),23,PORT_GRAY,port_body)
	port_icon("Next",1462,724,PORT_GRAY,3)
	panel(Rect2(1088,787,401,2),PORT_EDGE)
	var cost := run.fuel_cost(destination)
	var can_buy := run.refuel_limit()>0
	if run.fuel<cost:
		route_label("Review locked until refuel" if can_buy else "Sell cargo to buy fuel",806,24,PORT_GRAY)
		if can_buy:
			route_primary("fuel","Refuel ship",open_fuel,PORT_GOLD)
		else:
			route_primary("dock","Back to port",return_to_port.bind("ship"))
	else:
		var label := "Refuel ship" if can_buy else ("Tank full" if run.fuel==run.tank_capacity() else "Insufficient credits")
		port_action("fuel",label,Rect2(1074,790,430,72),open_fuel,can_buy)
		port_icon("Fuel",1091,803,PORT_MINT if can_buy else PORT_GRAY,3)
		port_label(label,Rect2(1168,797,287,48),28,PORT_WHITE if can_buy else PORT_GRAY,port_sans)
		if can_buy:
			port_icon("Next",1462,808,PORT_GRAY,3)
		if cost:
			route_primary("depart","Review flight",review_departure)
		else:
			route_primary("dock","Back to port",return_to_port.bind("ship"))
	buttons["dest_"+run.ports[destination].id].grab_focus()

func choose_port(index: int):
	if index<0 or index>=run.ports.size():
		return
	destination = index
	licensed = false
	insured = false
	message = ""
	show_screen("travel")

func select_destination(direction: int):
	choose_port(destination+direction)

func return_to_route(action: String):
	choose_port(destination)
	if buttons.has(action) and not buttons[action].disabled:
		buttons[action].grab_focus()

func draw_route_market():
	route_scene(run,destination,"MARKET BOARD",choose_port,return_to_route.bind("board"),"Back to route","return")
	var p: Dictionary = run.ports[destination]
	route_label(ROUTE_NAMES[destination],235,35)
	var y := 308
	for field in ["exports","buyers"]:
		route_tag("REGULAR "+field.to_upper(),y)
		y += 35
		for id in run.profiles[p.id][field]:
			route_label(run.items[id].name,y)
			y += 39
		y += 18
	route_tag("PORT LAWS",615,PORT_GOLD)
	var laws := PackedStringArray()
	for id in run.items:
		var status := run.legal_text(destination,id)
		if status!="May carry & sell":
			var inbound := run.law(destination,id,"import")
			if inbound!="legal" and inbound==run.law(destination,id,"sale") and run.law(destination,id,"export")=="legal":
				status = "import & sale "+("banned" if inbound=="prohibited" else "permit")
			laws.append(run.items[id].name+" • "+status)
	if laws.is_empty():
		laws.append("No local restrictions")
	for i in laws.size():
		route_label(laws[i],648+42*i,23).name = "LocalLaw%d" % i
	route_button("compare","Compare prices & reports",Rect2(1089,798,400,56),open_board.bind("compare"))
	route_primary("route","Back to route",return_to_route.bind("board"))
	buttons.compare.grab_focus()

func route_pages(y: int, count: int):
	var pages := ceili(run.cargo.size()/float(count))
	if pages<=1:
		return
	route_button("prev","Prev",Rect2(1088,y,117,50),records.bind(screen,page-1),page>0)
	route_button("next","Next",Rect2(1371,y,117,50),records.bind(screen,page+1),page+1<pages)
	port_label("%d / %d" % [page+1,pages],Rect2(1206,y,164,50),23,PORT_WHITE,port_mono).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func draw_review():
	route_scene(run,destination,"DEPARTURE REVIEW",choose_port,return_to_route.bind("depart"),"Back to route","return")
	var plan := run.crossing(destination,licensed,insured)
	var cost := run.fuel_cost(destination)
	var balance: int = run.credits-plan.fee-plan.premium
	var risk: bool = not plan.exposed.is_empty()
	route_label(ROUTE_NAMES[run.port]+" → "+ROUTE_NAMES[destination],232,35)
	route_label("%d fuel used   /   %d left" % [cost,run.fuel-cost],294,26,PORT_MINT)
	route_label("Inspection   %.2f%%" % plan.probability,338,25)
	panel(Rect2(1088,387,401,2),PORT_EDGE)
	if run.cargo.is_empty():
		route_label("Empty hold",426,27)
		route_label("No cargo at risk of seizure.",477,23,PORT_GRAY)
	var info := PackedStringArray()
	var ids := run.cargo.keys().slice(page*2,page*2+2)
	for i in ids.size():
		var id: String = ids[i]
		var y := 398+i*82
		route_label("%d × %s" % [run.cargo[id],run.items[id].name],y,26)
		var status := PackedStringArray()
		if plan.exposed.has(id):
			status.append("Seizure risk × %d" % plan.exposed[id])
		if plan.hidden.has(id):
			status.append("Hidden × %d" % plan.hidden[id])
		if plan.covered.has(id):
			status.append("Cleared × %d" % plan.covered[id])
		route_label("May carry" if status.is_empty() else " • ".join(status),y+35,22,PORT_CORAL if plan.exposed.has(id) else PORT_MINT)
		var restrictions := PackedStringArray()
		var export_status := run.law(run.port,id,"export")
		if export_status!="legal":
			restrictions.append("export "+export_status)
		for action in ["import","sale"]:
			var law := run.law(destination,id,action)
			if law!="legal":
				restrictions.append(action+" "+law)
		if run.grace.has(id):
			restrictions.append("%d legacy this trip" % run.grace[id])
		if not restrictions.is_empty():
			info.append(run.items[id].name+" • "+", ".join(restrictions))
	if risk:
		var bribe := "%d CR" % (plan.bribe+plan.bribe_fine) if balance>=plan.bribe else "unavailable"
		info.insert(0,"Max loss plus exposed cargo • Forgery %d CR • Bribe %s" % [plan.fine,bribe])
	elif not plan.hidden.is_empty():
		info.insert(0,"Concealed cargo • No heat reduction. Customs fees may apply.")
	elif plan.fee:
		info.insert(0,"Permit %d CR • Valid through arrival and local sale only" % plan.fee)
	else:
		info.insert(0,"No seizure risk. Clean passage reduces heat by up to 5.")
	route_notice("\n".join(info),PORT_CORAL if risk else PORT_MINT)
	route_pages(566,2)
	if plan.restricted:
		var label := "Remove permit" if licensed else "Add permit • %d CR" % run.PERMIT_COST
		if insured:
			label += " (resets cover)"
		route_button("permit",label,Rect2(1088,627,401,65),toggle_permit,run.credits>=run.PERMIT_COST)
	else:
		route_label("No permit required",640,24,PORT_GRAY)
	var cover := "Insurance • %d CR" % plan.policy.premium if plan.policy.premium else "No eligible coverage"
	if insured:
		cover = "Insured • %d CR" % plan.premium
	route_button("policy",cover,Rect2(1088,706,401,65),open_policy,not run.cargo.is_empty())
	route_label("Balance   %d CR" % balance,800,26)
	route_primary("launch","Risk seizure" if risk else "Launch",depart,PORT_CORAL if risk else PORT_MINT)
	buttons["permit" if plan.restricted and not buttons.permit.disabled else "return"].grab_focus()

func draw_policy():
	route_scene(run,destination,"SINGLE-FLIGHT COVER",choose_port,close_options,"Back to review","return")
	var plan := run.crossing(destination,licensed)
	var policy: Dictionary = plan.policy
	var cost := int(policy.premium)
	route_label("1%% of %d CR  •  Pay %d CR" % [policy.basis,cost],240,26,PORT_MINT)
	route_label("70%% after %d CR deductible. Maximum %d CR." % [run.DEDUCTIBLE,run.CLAIM_LIMIT],287,23,PORT_GRAY,80)
	route_notice("Pirates and lost cargo only. Unknown costs use 20% of base.\nNo cover for seizures, fines or illegal cargo.")
	var ids := run.cargo.keys().slice(page*4,page*4+4)
	for i in ids.size():
		var id: String = ids[i]
		route_label(run.items[id].name,390+i*99,26)
		route_label("%d/%d covered • Next unit %d CR" % [policy.units.get(id,0),run.cargo[id],run.claim_value(policy.values.get(id,0))],428+i*99,22,PORT_GRAY)
	route_pages(794,4)
	var label := "Remove cover" if insured else "Insure • %d CR" % cost
	if not cost:
		label = "No payable losses"
	elif run.credits<cost+plan.fee:
		label = "Insufficient credits"
	route_primary("insure",label,toggle_cover,PORT_MINT,cost>0 and run.credits>=cost+plan.fee)
	buttons["return" if buttons.insure.disabled else "insure"].grab_focus()

func depart():
	var cost := run.fuel_cost(destination)
	if cost == 0 or cost>run.fuel:
		return
	trip = run.prepare_trip(destination,screen=="review" and licensed,screen=="review" and insured)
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
	encounter_choice = "pay"
	if trip.offer.has("exposed"):
		start_inspection()
	show_screen("encounter")

func select_response(choice: String):
	encounter_choice = choice
	show_screen("encounter")

func confirm_response():
	if screen=="encounter" and trip.offer.has("bill"):
		trip.resolve(encounter_choice=="risk")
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
	var next := run.dock_screen("port")
	var saved := run.save(next)
	show_screen(next)
	if not saved:
		notice("Autosave failed. You can try Save Game from the menu.")

func leave_game_over():
	suspended = ""
	message = ""
	show_screen("menu")

func draw_over():
	game_over_scene(run)
	var restart := game_over_action("restart","New Game",80,new_game,true)
	game_over_action("menu","Main Menu",415,leave_game_over,false)
	restart.grab_focus()

func take_picture():
	for i in 120:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	var result := ERR_CANT_CREATE if frame == null else frame.save_png(shot_path)
	get_tree().quit(0 if result == OK else 1)

