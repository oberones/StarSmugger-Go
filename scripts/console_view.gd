extends Control

const INK = Color("#e5f1f3")
const DIM = Color("#b0c2cf")
const CYAN = Color("#73f2ed")
const GREEN = Color("#82ffb0")
const AMBER = Color("#ffcd7b")
const FONT = preload("res://content/Fonts/ShareTechMono-Regular.ttf")
const FULL = Rect2(0, 0, 1536, 1024)

var surface := Control.new()
var buttons := {}

func reset_view():
	if surface.get_parent():
		remove_child(surface)
		surface.queue_free()
		surface = Control.new()
	add_child(surface)
	surface.size = FULL.size
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buttons.clear()

func place(node: Control, box: Rect2):
	surface.add_child(node)
	node.position = box.position
	node.size = box.size

func picture(asset: String, box: Rect2) -> TextureRect:
	var node := TextureRect.new()
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.texture = load("res://content/"+asset+".png")
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(node, box)
	return node

func caption(value: String, box: Rect2, pt: int, tint: Color = INK, center := false, wrap := false) -> Label:
	var node := Label.new()
	node.add_theme_font_override("font", FONT)
	node.add_theme_font_size_override("font_size", pt)
	node.add_theme_color_override("font_color", tint)
	node.text = value
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if wrap:
		node.clip_text = true
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(node, box)
	return node

func style(fill: Color, edge: Color, width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(width)
	box.set_corner_radius_all(4)
	box.content_margin_left = 0
	box.content_margin_right = 0
	box.content_margin_top = 0
	box.content_margin_bottom = 0
	return box

func panel(box: Rect2, tint := Color("#081524eb")):
	var node := ColorRect.new()
	node.color = tint
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(node, box)

func trade_control_strip():
	# Cover the painted hardware below the glass with a recessed metal plate.
	var plate := Rect2(171,792,1194,118)
	panel(plate.grow(3), Color("#505e79"))
	panel(plate, Color("#080b18"))
	panel(plate.grow(-6), Color("#1d253b"))
	panel(plate.grow(-10), Color("#303b54"))
	for x in [193,1333]:
		for y in [811,881]:
			panel(Rect2(x,y,10,12), Color("#52607a"))
			panel(Rect2(x,y,10,9), Color("#101525"))
	var readout := Rect2(215,809,811,84)
	panel(readout.grow(3), Color("#47546c"))
	panel(readout, Color("#080b18"))
	panel(readout.grow(-5), Color("#041d27"))

const TRAVEL_READOUT := Rect2(405,755,473,148)

func teal_plate(plate: Rect2):
	panel(plate.grow(3), Color("#486466"))
	panel(plate, Color("#080f16"))
	panel(plate.grow(-6), Color("#14262d"))
	panel(plate.grow(-10), Color("#284148"))

func distress_terminal():
	teal_plate(Rect2(64,58,600,520))
	var display := Rect2(86,80,556,306)
	panel(display.grow(3), Color("#466063"))
	panel(display, Color("#070e16"))
	panel(display.grow(-5), Color("#071c23"))
	panel(Rect2(114,222,500,2), Color("#284148"))

func menu_console(paused: bool):
	var plate := Rect2(732,356,352,329)
	if paused:
		plate = plate.grow_side(SIDE_TOP, 73)
	teal_plate(plate)
	panel(plate.grow(-15), Color("#466063"))
	panel(plate.grow(-18), Color("#071c23"))

func travel_control_panel():
	teal_plate(Rect2(388,738,760,182))
	panel(TRAVEL_READOUT.grow(3), Color("#466063"))
	panel(TRAVEL_READOUT, Color("#070e16"))
	panel(TRAVEL_READOUT.grow(-5), Color("#071c23"))

func button(id: String, title: String, box: Rect2, callback: Callable, enabled := true, plain := false, pt := 25, hint := "") -> Button:
	var node := Button.new()
	node.text = title
	node.disabled = not enabled
	node.tooltip_text = hint
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
	node.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	node.add_theme_font_override("font", FONT)
	node.add_theme_font_size_override("font_size", pt)
	node.add_theme_color_override("font_color", INK)
	node.add_theme_color_override("font_hover_color", Color.WHITE)
	node.add_theme_color_override("font_disabled_color", Color("#939da8"))
	var idle: StyleBox
	if plain:
		idle = StyleBoxEmpty.new()
	else:
		var texture := StyleBoxTexture.new()
		texture.texture = preload("res://content/UI/terminalButtonNew.png")
		idle = texture
	node.add_theme_stylebox_override("normal", idle)
	node.add_theme_stylebox_override("disabled", idle)
	node.add_theme_stylebox_override("hover", style(Color("#153538f2"), CYAN, 2))
	node.add_theme_stylebox_override("pressed", style(Color("#26504a"), GREEN, 2))
	node.add_theme_stylebox_override("focus", style(Color.TRANSPARENT, GREEN, 2))
	node.pressed.connect(func(): clicked(); callback.call())
	place(node, box)
	buttons[id] = node
	return node

func clicked():
	pass


const ENCOUNTERS = {
	"Pirate Ambush":["pirates", "A raider has locked onto your freighter. The captain demands tribute for safe passage.", "Pay tribute", "Attempt escape"],
	"Engine Malfunction":["engine", "The drive is overheating. Your engineer can fit a new regulator or try a temporary patch.", "Order repairs", "Patch the drive"],
	"Crew Mutiny":["crew", "The crew has shut down the bridge. They want a raise before they return to work.", "Meet demands", "Negotiate"],
	"Customs Shake-Down":["customs", "A customs officer holds your clearance papers hostage. A quiet payment could speed things up.", "Pay the bribe", "Bluff"],
	"Lost Cargo":["cargo", "A pressure alarm sounds in the cargo bay. The outer hatch has sprung open."],
	"Merchant Strike":["strike", "Merchants have shut their stalls in protest. The few suppliers still trading have raised their prices."],
	"Market Glut":["glut", "A convoy has unloaded a surplus shipment at the docks. Dealers are clearing space at a discount."]
}

func draw_encounter(trip, decide: Callable, proceed: Callable):
	var info: Array = ENCOUNTERS[trip.news]
	panel(FULL, Color("#010715a8"))
	teal_plate(Rect2(166,62,1204,900))
	panel(Rect2(180,76,1176,872), Color("#071724"))
	caption(trip.news.to_upper(), Rect2(213,83,725,65), 43, CYAN)
	var location := "IN TRANSIT" if trip.in_transit() else "AT PORT"
	caption(location, Rect2(1026,87,291,58), 28, AMBER, true)
	var art := Rect2(192,152,1152,384)
	panel(art.grow(2),Color("#416978"))
	var banner := picture("Encounters/"+info[0],art)
	banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	banner.name = "EncounterArt"
	caption(info[1],Rect2(220,550,1096,88),32,INK,false,true)
	panel(Rect2(220,651,1096,2),Color("#315261"))
	var offer: Dictionary = trip.offer
	if offer.is_empty():
		caption(trip.report,Rect2(220,665,1096,90),34,AMBER,true,true)
		caption("%d credits remaining" % trip.credits,Rect2(224,754,1088,48),29,GREEN,true)
		button("continue","Continue",Rect2(572,828,392,80),proceed,true,false,34).grab_focus()
		return
	caption("%d credits available" % trip.credits,Rect2(220,663,1096,48),29,GREEN)
	button("pay",info[2],Rect2(220,728,422,74),decide.bind(false),true,false,32).grab_focus()
	button("risk",info[3],Rect2(671,728,645,74),decide.bind(true),true,false,32)
	caption("Pay %d credits" % offer.bill,Rect2(220,812,422,50),30,INK,true)
	var odds := "%d in %d" % [offer.wins,offer.total]
	if 100 % int(offer.total) == 0:
		odds = "%d%%" % (100 * offer.wins / offer.total)
	var benefit := "pay nothing" if offer.win == 0 else "pay %d credits" % offer.win
	caption("%s chance to %s" % [odds,benefit],Rect2(671,809,645,42),29,GREEN,true)
	caption("Failure costs %d credits" % offer.loss,Rect2(671,848,645,42),29,AMBER,true)
	if not offer.item.is_empty():
		caption("plus 1 %s" % trip.items[offer.item].name,Rect2(671,885,645,42),29,AMBER,true)
