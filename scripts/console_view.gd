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

