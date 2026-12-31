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

# Port services use the 1536 × 1024 FigCraft artboard. Keep text live for
# changing hulls, market alerts, arrival messages and imported saves.
const PORT_MINT := Color("#6ef1d2")
const PORT_WHITE := Color("#f3f6e9")
const PORT_GRAY := Color("#abc5c6")
const PORT_GOLD := Color("#ffc16b")
const PORT_CORAL := Color("#ff907d")
const PORT_EDGE := Color("#305057")
const PORT_INK := Color("#06191f")
const PORT_ICONS := {
	"menu_load": "....xx...... ....xxx..... ....xxxx.... ....xxxxx... xxxxxxxxxx.. xxxxxxxxxxx. xxxxxxxxxxxx xxxxxxxxxxx. xxxxxxxxxx.. ....xxxxx... ....xxxx.... ....xxx..... ....xx......",
	"menu_resume": "..xx........ ..xxxx...... ..xxxxxx.... ..xxxxxxxx.. ..xxxxxxxxxx ..xxxxxxxx.. ..xxxxxx.... ..xxxx...... ..xx........",
	"menu_new": ".....xx..... .....xx..... .....xx..... .....xx..... .....xx..... xxxxxxxxxxxx xxxxxxxxxxxx .....xx..... .....xx..... .....xx..... .....xx..... .....xx.....",
	"menu_quit": ".....xx..... .....xx..... ..xx.xx.xx.. .xx..xx..xx. xx...xx...xx xx...xx...xx xx........xx xx........xx .xx......xx. ..xx....xx.. ...xxxxxx...",
	"menu_save": "xxxxxxxxxx.. xx.x....x.x. xx.x....x.xx xx.x....x.xx xx.xxxxxx.xx xx........xx xxxxxxxxxxxx xx........xx xx.xxxxxx.xx xx........xx xx.xxxxxx.xx xxxxxxxxxxxx",
	"menu_arrow": "xx.... .xx... ..xx.. ...xx. ....xx ...xx. ..xx.. .xx... xx....",
	"menu_ship": "..xxx......... ...xxx........ ....xxx....... ..xxxxxxx..... xxxxxxxxxxx... xxxxxxxxxxxxx. ..xxxxxxxxxxxx xxxxxxxxxxxxx. xxxxxxxxxxx... ..xxxxxxx..... ....xxx....... ...xxx........ ..xxx.........",
	"pay": "..xxxxxxxx.. .x........x. x..xxxxxx..x .x........x. ..xxxxxxxx.. x..........x .xxxxxxxxxx. ............ x..........x .xxxxxxxxxx. x..........x .xxxxxxxxxx.",
	"escape": ".......xxxxxx ......xxxxxxx .....xx....xx ....xx..xx.xx ...xx..xx.xx. .xxxx....xx.. xx..xx..xx... x....xxxx.... ....xx..x.... ..x....xx.... .x..x..x..... x..x.........",
	"engine": "..xx....xx.. ..xxxxxxxx.. .xx......xx. xx..xxxx..xx xx.xx..xx.xx .x.xx..xx.x. .x.xx..xx.x. xx.xx..xx.xx xx..xxxx..xx .xx......xx. ..xxxxxxxx.. ..xx....xx..",
	"crew": "....xxxx.... ...xx..xx... ...xx..xx... ....xxxx.... ............ .xx.xxxx.xx. xx.xx..xx.xx xx.x....x.xx ...x....x... ..xx....xx.. ..xxxxxxxx..",
	"bluff": "xxxxxxxxxxxx x..........x x..xx..xx..x x..........x x....xx....x xx........xx .xxxx..xxxx. ....xxxx....",
	"cargo": ".....xx..... ...xx..xx... .xx......xx. x....xx....x x..xx..xx..x xx....x...xx x.xx..x.xx.x x...xxx....x x.....x....x .xx...x..xx. ...xx.x.x... .....xxx....",
	"strike": "......xxxxxx ........xxxx ........xxxx .......xx..x ......xx...x ..xx.xx..... .xxxx....... xx..x....... x...........",
	"check": "..........xx .........xxx ........xxx. .......xxx.. xx....xxx... xxx..xxx.... .xxxxxx..... ..xxxx...... ...xx.......",
	"cross": "xx........xx xxx......xxx .xxx....xxx. ..xxx..xxx.. ...xxxxxx... ....xxxx.... ....xxxx.... ...xxxxxx... ..xxx..xxx.. .xxx....xxx. xxx......xxx xx........xx",
	"glut": "x........... xx..x....... .xxxx....... ..xx.xx..... ......xx...x .......xx..x ........xxxx ........xxxx ......xxxxxx",

	"surrender": "....xxxx.... ...x....x... ..xxxxxxxx.. .x........x. .x..xxxx..x. .x........x. .x........x. .xxxxxxxxxx. ............ .....xx..... ...xxxxxx... ....xxxx.... .....xx.....",
	"bribe": "..xxxxxx.... .x......x... x........x.. .xxxxxxxx... x.......xx.. .xxxxxxx.xx. x....xx...xx .xxxx.x.x..x x....x..x..x .xxxx.x...x. ......xxxx..",
	"forge": ".......xxx.. ......x...x. .....x.x...x ....x...x.x. ...x.....x.. ..x.....x... .x.....x.... .xx...x..... x..xxx...... xxxx........ ............ xxxxxxxxxxxx",
	"declare": "xxxxxxxxx... x.......x... x.xxxxx.x... x.......x... x.xxx...x..x x.......x.x. x......x.x.. x....x..x... x.....xx.... x........... xxxxxxxxx...",
	"shield": ".....xx..... ...xxxxxx... .xxx....xxx. .x........x. .x.......xx. .x..x...x.x. .x...x.x..x. ..x...x..x.. ..x......x.. ...x....x... ....x..x.... .....xx.....",

	"Ship": "......xx ......xxx .......xxx ...xxx.xxxx .++xxxxoooox xxxoooooooxxxx .++xxxxxxxxxxxx ...xxx.xxxx .......xxx ......xxx ......xx",
	"Trader": "..xxxxxxxxx ..x+++x+++x .xx+++x+++xx .x++++x++++x xxxxxxxxxxxxx xxooxxooxxoox .x.........x .x.xxxx.xx.x .x.x++x.xx.x .x.x++x....x .xxxxxxxxxxx",
	"Market": ".........xxxx ..........xxx ......xx.xx.x .....xxxxxx ....xx..xx .x.xx ..xx .........xxx .....xxx.xxx .xxx.xxx.xxx .xxx.xxx.xxx .xxx.xxx.xxx",
	"Yard": "..xx.....xx .xxxx...xxxx .xxx.....xxx .xxxx...xxxx ..xxxxxxxxx ...+xxxxx+ .....xxx ....xxxxx ...xxx.xxx ..xxx...xxx .xxo.....oxx .xxx.....xxx",
	"Fuel": "..xxxxxxx .xxxxxxxxx .xooooooox.xx .xooooooox..xx .xooooooox...x .xxxxxxxxx..xx .xxxxx+xxxxx.x .xxxx++xxx.x.x .xxx++xxxx.x.x .xxxxxxxxx.xxx .xxxxxxxxx xxxxxxxxxxx",
	"Broker": "....xxxxx ...xx+++xx ..xx+++++xx .xx+++++++xx xx+++++++++xx xx.........xx xx.oo...oo.xx .x..oo.oo..x .xx.......xx ..xxx...xxx .xx.xxxxx.xx xx.........xx",
	"Prev": "....xx ...xx ..xx .xx xx .xx ..xx ...xx ....xx",
	"Next": "xx .xx ..xx ...xx ....xx ...xx ..xx .xx xx",
	"Signal": "...x...x ..x.....x .x..x.x..x .x.x...x.x .x.x.x.x.x .x..x.x..x ..x..x..x ...x.x.x .....x ....xxx ...xx.xx",
	"Arrow": "........x ........xx .........xx ..........xx xxxxxxxxxxxxx xxxxxxxxxxxxx ..........xx .........xx ........xx ........x"
}

var port_icons := {}
var port_mono := port_font(["Menlo","Consolas","DejaVu Sans Mono"],700)
var port_sans := port_font(["Avenir Next","Segoe UI","DejaVu Sans"],600)
var port_body := port_font(["Avenir Next","Segoe UI","DejaVu Sans"],400)
var port_title := port_font(["DIN Condensed","Bahnschrift Condensed","Liberation Sans Narrow","DejaVu Sans Condensed"],700)

func port_font(families: PackedStringArray, weight: int) -> SystemFont:
	var font := SystemFont.new()
	font.font_names = families
	font.font_weight = weight
	font.fallbacks = [FONT]
	return font

func port_label(words: String, box: Rect2, pt: int, tint: Color, font: Font, wrap := false) -> Label:
	if not wrap:
		var width := font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
		if width>box.size.x:
			pt = floori(pt*box.size.x/width)
	var label := caption(words,box,pt,tint,false,wrap)
	label.add_theme_font_override("font",font)
	label.clip_text = true
	return label

# The prototype's pixel grids use x for the accent, + for shade and o for highlights.
func port_icon(id: String, x: int, y: int, tint: Color, scale_px := 4):
	var key := id+tint.to_html()
	if not port_icons.has(key):
		var rows := str(PORT_ICONS[id]).split(" ")
		var width := 0
		for row in rows:
			width = maxi(width,row.length())
		var image := Image.create(width,rows.size(),false,Image.FORMAT_RGBA8)
		for j in rows.size():
			for i in rows[j].length():
				match rows[j][i]:
					"x": image.set_pixel(i,j,tint)
					"+": image.set_pixel(i,j,Color(tint,0.45))
					"o": image.set_pixel(i,j,PORT_WHITE)
		port_icons[key] = ImageTexture.create_from_image(image)
	var icon := TextureRect.new()
	icon.texture = port_icons[key]
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(icon,Rect2(Vector2(x,y),icon.texture.get_size()*scale_px))

func grouped_number(value: int) -> String:
	var digits := str(absi(value))
	for i in range(digits.length()-3,0,-3):
		digits = digits.insert(i,",")
	return ("-" if value<0 else "")+digits

func port_status(run):
	panel(Rect2(0,0,1536,112),Color("#06151c"))
	panel(Rect2(0,110,1536,2),PORT_EDGE)
	port_icon("Ship",57,34,PORT_MINT)
	port_label(run.ships[run.hull].name.to_upper(),Rect2(142,24,196,64),28,PORT_WHITE,port_mono).name = "Hull"
	var credits := grouped_number(run.credits)
	var stats := [
		["Credits",385,credits+" CR",PORT_GOLD],
		["Cargo",635,"%d / %d" % [run.cargo_load(),run.capacity],PORT_WHITE],
		["Fuel",867,"%d / %d" % [run.fuel,run.tank_capacity()],PORT_MINT],
		["Heat",1127,str(run.heat),PORT_CORAL if run.heat>0 else PORT_WHITE],
		["Reputation",1308,"%+d" % run.reputation,PORT_WHITE]]
	for i in stats.size():
		var stat: Array = stats[i]
		var x: int = stat[1]
		var width: int = stats[i+1][1]-x-50 if i+1<stats.size() else 1536-x-16
		panel(Rect2(x-36,26,2,60),PORT_EDGE)
		port_label(stat[0].to_upper(),Rect2(x,10,width,34),21,PORT_GRAY,port_mono)
		port_label(stat[2],Rect2(x,42,width,52),34,stat[3],port_mono).name = stat[0]

func foreground_fade(area: Rect2, opacity: float):
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0,Color("#03101800"))
	fade.gradient.set_color(1,Color("#031018"))
	fade.gradient.add_point(0.5,Color("#031018",opacity))
	fade.fill_to = Vector2.DOWN
	var shade := TextureRect.new()
	shade.texture = fade
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(shade,area)

func port_scene(run, tip: String):
	var p: Dictionary = run.ports[run.port]
	picture("Ports/"+p.id,FULL)
	foreground_fade(Rect2(0,588,1040,436),0.79)
	panel(Rect2(1040,112,496,912),Color("#06191ff7"))
	panel(Rect2(1040,112,2,912),Color("#417075"))
	port_status(run)
	var y := 152
	if not run.news.is_empty():
		var height := 112 if port_sans.get_string_size(run.report,HORIZONTAL_ALIGNMENT_LEFT,-1,28).x<=850 else 190
		panel(Rect2(48,y,918,height),Color("#06191fed"))
		panel(Rect2(48,y,6,height),PORT_CORAL)
		port_label(run.news.to_upper()+"   /   ARRIVAL REPORT",Rect2(80,y+10,856,38),21,PORT_CORAL,port_mono)
		port_label(run.report,Rect2(80,y+44,856,height-54),28,PORT_WHITE,port_sans,true).name = "ArrivalReport"
		y += height+14
	if not tip.is_empty():
		panel(Rect2(48,y,918,88),Color("#06191fed"))
		panel(Rect2(48,y,6,88),PORT_MINT)
		port_label(tip,Rect2(80,y,856,88),25,PORT_WHITE,port_body,true).name = "PortTip"
	panel(Rect2(60,639,360,54),Color("#06191ff5"))
	panel(Rect2(80,659,14,14),PORT_MINT)
	port_label("DOCKED / "+run.ZONES[int(p.zone)].to_upper()+" ZONE",Rect2(112,639,296,54),24,PORT_MINT,port_mono)
	port_label(p.name.to_upper(),Rect2(58,696,924,104),92,PORT_WHITE,port_title).name = "PortName"
	port_label(p.description,Rect2(62,790,920,54),32,PORT_WHITE,port_body).name = "PortDescription"
	port_label("PORT SERVICES",Rect2(1089,158,394,56),24,PORT_MINT,port_mono)
	panel(Rect2(1088,226,401,2),PORT_EDGE)

func port_action(id: String, title: String, area: Rect2, callback: Callable, enabled := true) -> Button:
	var row := button(id,"",area,callback,enabled,true)
	row.accessibility_name = title
	row.add_theme_stylebox_override("hover",style(Color("#173a40"),PORT_MINT,1))
	row.add_theme_stylebox_override("pressed",style(Color("#235459"),PORT_MINT,2))
	row.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,PORT_MINT,3))
	return row

func port_service(id: String, title: String, note: String, icon: String, y: int, tint: Color, callback: Callable, enabled := true):
	port_action(id,title+", "+note,Rect2(1072,y,431,111),callback,enabled)
	port_icon(icon,1091,y+31,tint if enabled else Color("#789192"))
	port_label(title,Rect2(1174,y+8,280,52),34,PORT_WHITE if enabled else PORT_GRAY,port_sans)
	port_label(note,Rect2(1175,y+55,280,40),24,PORT_GRAY,port_body)
	if enabled:
		port_icon("Next",1461,y+39,PORT_GRAY,3)
	panel(Rect2(1088,y+113,401,2),PORT_EDGE)

func port_departure(callback: Callable):
	var row := port_action("ship","Return to ship",Rect2(1084,874,408,104),callback)
	row.add_theme_stylebox_override("normal",style(PORT_MINT,PORT_MINT,0))
	row.add_theme_stylebox_override("hover",style(Color("#a5ffea"),PORT_WHITE,2))
	row.add_theme_stylebox_override("pressed",style(Color("#47cdb2"),PORT_WHITE,3))
	row.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,PORT_WHITE,4))
	port_label("Return to ship",Rect2(1115,894,284,64),32,PORT_INK,port_sans)
	port_icon("Arrow",1410,908,PORT_INK)

func port_bulletin(run, callback: Callable):
	var headline: Dictionary = run.bulletins[run.bulletin.index]
	var timing := "NEXT JUMP" if run.completed<run.bulletin.begins else "ACTIVE"
	var row := port_action("bulletin","Market board, "+timing+", "+headline.name,Rect2(60,886,916,90),callback)
	row.add_theme_stylebox_override("normal",style(Color("#102932e8"),Color("#36535d"),2))
	port_icon("Signal",83,910,PORT_GOLD)
	port_label(timing,Rect2(156,902,164,58),23,PORT_GOLD,port_mono)
	port_label(headline.name,Rect2(335,901,568,60),30,PORT_WHITE,port_sans).name = "PortBulletin"
	port_icon("Next",918,914,PORT_WHITE)

const COMMODITIES := preload("res://content/UI/commodities.svg")
const COMMODITY_IDS := [
	"synthspice","alloy","stimpatches","holochips","plasteel_scraps","medigel",
	"neurodust","void_silk","quantum_seeds","neural_implants","grav_crystals","biofoam",
	"enceladite","cryobloom_spores","temporal_relics","darkmatter_shards","starlight_essence","aetherium_core"]

func commodity_icon(id: String, x: int, y: int, pixels := 60):
	var atlas := AtlasTexture.new()
	atlas.atlas = COMMODITIES
	atlas.region = Rect2(COMMODITY_IDS.find(id)*60,0,60,60)
	var sprite := TextureRect.new()
	sprite.texture = atlas
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	place(sprite,Rect2(x,y,pixels,pixels))

func trader_scene(run, buy: bool):
	var p: Dictionary = run.ports[run.port]
	panel(FULL,PORT_INK)
	# Align each portrait with the narrow banner without stretching the source.
	var offsets := {"mars":Vector2(355,-134),"luna":Vector2(453,-136),"mercury":Vector2(115,14),
		"ceres":Vector2(240,-32),"titan":Vector2(295,-45),"europa":Vector2(208,-40),"kuiper":Vector2(208,-20)}
	var origin: Vector2 = offsets.get(p.id,Vector2(208,7))
	picture("Trade/%sTrade" % p.id,Rect2(origin,Vector2(1104,736))).name = "TraderPortrait"
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0,PORT_INK)
	fade.gradient.set_color(1,Color(PORT_INK,0))
	fade.gradient.add_point(0.5,Color(PORT_INK,0.95))
	fade.fill_to = Vector2.RIGHT
	var shade := TextureRect.new()
	shade.texture = fade
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(shade,Rect2(origin.x,112,695-origin.x,248))
	foreground_fade(Rect2(0,254,1000,125),0.28)
	panel(Rect2(0,360,1000,664),Color("#06151c"))
	panel(Rect2(1000,112,536,912),PORT_INK)
	panel(Rect2(1000,112,2,912),PORT_EDGE)
	port_status(run)
	port_label(run.ZONES[int(p.zone)].to_upper()+" ZONE   /   TRADER",Rect2(48,138,547,48),22,PORT_MINT,port_mono)
	port_label(p.name.to_upper(),Rect2(46,185,582,97),74,PORT_WHITE,port_title)
	var left: int = run.markets[p.id].rotation-run.completed
	var rotation := "Market rotates next jump" if left==1 else "Market rotates in %d jumps" % left
	port_label(rotation,Rect2(49,283,520,52),27,PORT_WHITE,port_sans)
	var headings := ["GOODS","BUY / CR" if buy else "SELL / CR","VS ZONE","HELD","STOCK" if buy else "WANTED"]
	for i in headings.size():
		port_label(headings[i],Rect2([48,416,556,686,814][i],373,136,43),21,PORT_GRAY,port_mono)
	panel(Rect2(44,425,910,2),PORT_EDGE)

func trade_row(run, id: String, y: int, buy: bool, selected: bool, select: Callable):
	var depth: Dictionary = run.depth(id)
	var count: int = depth.available if buy else depth.wanted
	var owned: int = run.cargo.get(id,0)
	var title: String = run.items[id].name
	var price := str(run.price(id,buy)) if count else "—"
	var change: int = run.deviation(id,buy)
	var marker := "%+d%%" % change if count else "—"
	var accent := PORT_MINT if buy else PORT_GOLD
	var favorable := change<0 if buy else change>0
	var tint := PORT_MINT if favorable else PORT_GOLD
	match run.price_effect(id):
		"Merchant Strike":
			marker = "Strike"
			tint = PORT_CORAL
		"Market Glut":
			marker = "Glut"
			tint = CYAN
	var info := "%s, price %s, held %d, stock %d, wanted %d" % [title,price,owned,depth.available,depth.wanted]
	var row := port_action("row_"+id,info,Rect2(32,y,936,74),select)
	if selected:
		var fill := Color("#123d40" if buy else "#393125")
		row.add_theme_stylebox_override("normal",style(fill,fill,0))
		panel(Rect2(32,y,6,74),accent)
		port_icon("Next",925,y+24,accent,3)
	else:
		panel(Rect2(50,y+74,901,2),PORT_EDGE)
	commodity_icon(id,53,y+8)
	port_label(title,Rect2(135,y,271,74),29,accent if selected else PORT_WHITE,port_sans)
	port_label(price,Rect2(418,y,122,74),28,PORT_WHITE,port_mono)
	port_label(marker,Rect2(554,y,116,74),25,tint if count else PORT_GRAY,port_mono)
	port_label(str(owned) if owned else "–",Rect2(697,y,87,74),28,PORT_WHITE if owned else PORT_GRAY,port_mono).name = "Held_"+id
	port_label(str(count),Rect2(824,y,88,74),28,PORT_WHITE if count else PORT_CORAL,port_mono).name = "Depth_"+id

func trade_button(id: String, title: String, area: Rect2, action: Callable, enabled := true, fill := Color.TRANSPARENT, pt := 25) -> Button:
	var row := port_action(id,title,area,action,enabled)
	var tint := PORT_WHITE if enabled else PORT_GRAY
	if fill.a>0:
		tint = PORT_INK if enabled else PORT_GRAY
		row.add_theme_stylebox_override("normal",style(fill,fill,0))
		row.add_theme_stylebox_override("hover",style(fill.lightened(0.2),PORT_WHITE,2))
		row.add_theme_stylebox_override("pressed",style(fill.darkened(0.15),PORT_WHITE,2))
		row.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,PORT_WHITE,4))
	else:
		row.add_theme_stylebox_override("normal",style(Color("#102c34"),Color("#41646a"),2))
	row.add_theme_stylebox_override("disabled",style(Color("#10262c"),PORT_EDGE,1))
	port_label(title,area.grow(-6),pt,tint,port_mono).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return row

func trade_primary(id: String, title: String, action: Callable, enabled := true, tint := PORT_MINT):
	return trade_button(id,title,Rect2(1044,905,448,86),action,enabled,tint,29)

func trade_label(words: String, y: int, pt := 25, tint := PORT_WHITE, height := 46) -> Label:
	return port_label(words,Rect2(1044,y,448,height),pt,tint,port_sans)

func trade_heading(tag: String, title: String):
	port_label(tag,Rect2(1044,148,448,46),22,PORT_MINT,port_mono)
	trade_label(title,196,45,PORT_WHITE,76)
	panel(Rect2(1044,287,448,2),PORT_EDGE)

func trade_pair(title: String, value: String, y: int, tint := PORT_WHITE) -> Label:
	port_label(title,Rect2(1044,y,192,42),25,PORT_GRAY,port_sans)
	var label := port_label(value,Rect2(1244,y,248,42),25,tint,port_mono)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return label

func trade_details(run, id: String, order: Dictionary, feedback: String, average: String):
	var item: Dictionary = run.items[id]
	var buy: bool = order.buying
	var accent := PORT_MINT if buy else PORT_GOLD
	trade_label(item.name,232,44,PORT_WHITE,64)
	port_label(item.description,Rect2(1044,296,448,77),23,PORT_GRAY,port_body,true)
	var status: String = run.legal_text(run.port,id)
	var legal := status == "May carry & sell"
	if legal:
		status = "Legal to trade"
		if id not in run.stock:
			status = "Buyer only"
		elif id in run.profiles[run.ports[run.port].id].exports:
			status = "Local export"
		if id in run.rules["rotation only goods"]:
			status = "Restocks at rotation only"
	port_label(status.to_upper(),Rect2(1044,373,448,43),21,accent if legal else PORT_CORAL,port_mono)
	panel(Rect2(1044,420,448,2),PORT_EDGE)
	port_label("QUANTITY",Rect2(1044,441,145,46),22,PORT_GRAY,port_mono)
	var hint := "Afford %d" % run.affordable_units(id) if buy else "Held %d" % run.cargo.get(id,0)
	hint += "  /  Max %d" % order.limit
	var limit := port_label(hint,Rect2(1192,441,300,46),23,PORT_WHITE,port_mono)
	limit.name = "TradeLimit"
	limit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	port_label(str(order.qty),Rect2(1114,503,116,68),36,PORT_WHITE,port_mono).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var preview: String = order.bands+" CR"
	if order.qty==0:
		preview = "None in hold"
		if run.law(run.port,id,"sale")=="prohibited":
			preview = "Local trade banned"
		elif buy:
			preview = "Hold full" if run.cargo_load()==run.capacity else "Not enough credits"
			if not run.depth(id).available:
				preview = "No stock available"
		elif run.cargo.has(id):
			preview = "Import permit required" if not run.sale_limit(id) else "No remaining demand"
	port_label(preview,Rect2(1044,587,448,46),23,accent if order.qty else PORT_CORAL,port_mono).name = "TradePreview"
	if order.qty:
		trade_pair("Average price","%.2f CR" % order.average,639)
	panel(Rect2(1044,695,448,2),PORT_EDGE)
	trade_pair("Balance after","%d CR" % order.balance,707,PORT_GOLD).name = "TradeBalance"
	trade_pair("Cargo after","%d / %d" % [order.load,run.capacity],752).name = "TradeLoad"
	if not buy and order.qty:
		var color := PORT_CORAL if order.margin.contains(" -") else PORT_MINT
		trade_pair(average,order.margin,797,color).name = "CostBasis"
	if not feedback.is_empty():
		trade_label(feedback,840,22,PORT_CORAL).name = "TradeFeedback"

func trade_receipt(run, order: Dictionary):
	trade_heading("TRADE COMPLETE","Purchase confirmed" if order.buying else "Sale confirmed")
	commodity_icon(order.id,1044,337)
	port_label(run.items[order.id].name,Rect2(1124,337,368,60),31,PORT_WHITE,port_sans)
	trade_pair("Bought" if order.buying else "Sold","1 unit" if order.qty==1 else "%d units" % order.qty,440)
	trade_pair("Paid" if order.buying else "Received","%d CR" % order.total,502,PORT_MINT if order.buying else PORT_GOLD)
	if not order.buying:
		trade_pair("Margin",order.margin.trim_prefix("Margin "),561)
	panel(Rect2(1044,640,448,2),PORT_EDGE)
	trade_pair("Credits","%d CR" % order.balance,669,PORT_GOLD)
	trade_pair("Cargo","%d / %d" % [order.load,run.capacity],729)

func game_over_scene(run):
	picture("Screens/gameover_broke",FULL).texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# FigCraft's stepped shade and lettering share one transparent layer.
	var title := TextureRect.new()
	title.texture = preload("res://content/UI/game_over.svg")
	title.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.accessibility_name = "Game Over"
	place(title,Rect2(Vector2.ZERO,title.texture.get_size()))

	port_icon("menu_ship",80,49,PORT_GOLD,2)
	var hull: String = run.ships[run.hull].name.to_upper()
	var divider := 127+ceili(port_mono.get_string_size(hull,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x)+36
	port_label(hull,Rect2(127,40,divider-127,42),21,PORT_GOLD,port_mono).name = "FinalHull"
	panel(Rect2(divider,51,2,21),PORT_EDGE)
	var jumps := grouped_number(run.completed)+(" JUMP" if run.completed==1 else " JUMPS")
	port_label(jumps,Rect2(divider+25,40,710-divider,42),21,PORT_GRAY,port_mono).name = "FinalJumps"

	var location: String = "Stranded at "+run.ports[run.port].name
	port_label(location,Rect2(78,226,675,52),32,PORT_WHITE,port_sans).name = "FinalPort"
	var cargo: int = run.sellable_value()
	var refill: int = run.minimum_refill_cost()
	var gap: int = refill-run.credits-cargo
	# Older saves can explicitly end a voyage under different fuel rules.
	var reason := "This voyage has ended."
	if gap>0:
		reason = "You need %d more %s to refuel for the shortest jump." % [gap,"credit" if gap==1 else "credits"]
	port_label(reason,Rect2(80,275,660,45),25,PORT_GRAY,port_body).name = "FuelShortfall"
	var labels := ["Credits aboard","Sellable cargo","Minimum refuel"]
	var amounts := [run.credits,cargo,refill]
	var names := ["FinalCredits","FinalCargo","FinalRefuel"]
	panel(Rect2(80,450,650,2),PORT_EDGE)
	for i in labels.size():
		var y := 345+i*54
		port_label(labels[i],Rect2(80,y,350,44),27,PORT_WHITE if i==2 else PORT_GRAY,port_sans)
		var amount := port_label(encounter_money(amounts[i]),Rect2(430,y,300,44),26,PORT_GOLD if i==2 else PORT_WHITE,port_mono)
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		amount.name = names[i]

func game_over_action(id: String, label: String, x: int, action: Callable, primary: bool) -> Button:
	var row := menu_button(id,label,Rect2(x,534,315,83),action,primary,true)
	if primary:
		port_icon("menu_new",x+37,557,PORT_INK,3)
	else:
		for i in 3:
			panel(Rect2(x+37,560+i*12,33,6),PORT_MINT)
	port_label(label,Rect2(x+94,534,208,83),29,PORT_INK if primary else PORT_WHITE,port_sans)
	return row

func menu_scene(status: String):
	picture("UI/MainMenuAlienSystem",FULL).texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var logo := TextureRect.new()
	logo.texture = preload("res://content/UI/menu_logo.svg")
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(logo,Rect2(384,74,768,264))
	var sky := Color("#020a16")
	panel(Rect2(490,337,550,356),sky)
	panel(Rect2(853,931,134,44),sky)
	var version := "v"+str(ProjectSettings.get_setting("application/config/version"))
	port_label(version,Rect2(853,931,134,44),21,PORT_GRAY,port_mono).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not status.is_empty():
		port_label(status,Rect2(500,338,536,35),19,PORT_GOLD,port_mono).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func menu_button(id: String, title: String, area: Rect2, action: Callable, primary: bool, enabled: bool) -> Button:
	var row := port_action(id,title,area,action,enabled)
	var fill := PORT_MINT if primary else Color("#0b2431")
	row.add_theme_stylebox_override("normal",style(fill,PORT_MINT if primary else Color("#32525e"),2))
	row.add_theme_stylebox_override("disabled",style(Color("#0b1928"),Color("#203540"),2))
	if primary:
		row.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,PORT_WHITE,3))
		row.add_theme_stylebox_override("hover",style(fill.lightened(0.2),PORT_WHITE,2))
		row.add_theme_stylebox_override("pressed",style(fill.darkened(0.15),PORT_WHITE,2))
	return row

func menu_row(id: String, title: String, icon: String, y: int, height: int, action: Callable, primary := false, note := "", enabled := true):
	var area := Rect2(511,y,514,height)
	var row := menu_button(id,title,area,action,primary,enabled)
	var accent := PORT_INK if primary else PORT_MINT
	if not note.is_empty():
		row.accessibility_description = note
		row.tooltip_text = note if not enabled else ""
	var center := y+floori(height*0.5)
	var rows := str(PORT_ICONS[icon]).count(" ")+1
	port_icon(icon,538,center-ceili(rows*1.5),accent if enabled else Color("#54707b"),3)
	if enabled:
		port_icon("menu_arrow",978,center-14,PORT_INK if primary else PORT_GRAY,3)
	var color := PORT_INK if primary else PORT_WHITE if enabled else Color("#729093")
	var label_box := Rect2(600,y+7,360,52) if height==106 else Rect2(600,y,360,height)
	port_label(title,label_box,28 if height==56 else 32,color,port_sans)
	if not note.is_empty():
		var box := Rect2(601,y+54,366,39) if height==106 else Rect2(781,y,218,height)
		port_label(note,box,21 if height==106 else 19,Color("#164445") if primary else PORT_GRAY,port_mono)

func menu_sheet(title: String, y: int, height: int):
	# Keep the menu visible behind the sheet without leaving live focus targets.
	for row in buttons.values():
		row.focus_mode = Control.FOCUS_NONE
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buttons.clear()
	panel(FULL,Color("#010916c9"))
	panel(Rect2(331,y,874,height),Color("#37656a"))
	panel(Rect2(334,y+3,868,height-6),PORT_INK)
	port_label("STAR SMUGGLER",Rect2(385,y+40,766,40),21,PORT_MINT,port_mono)
	port_label(title,Rect2(382,y+85,770,74),46,PORT_WHITE,port_sans)
	panel(Rect2(385,y+181,766,2),PORT_EDGE)

func menu_question(title: String, detail: String, warning: String, accept: String, cancel: Callable, confirm: Callable, quitting := false, overwrite := false):
	menu_sheet(title,222,580)
	port_label(detail,Rect2(385,440,766,54),27,PORT_WHITE,port_body)
	port_label(warning,Rect2(385,501,766,54),26,PORT_GRAY,port_body)
	if overwrite:
		port_label("The next save or autosave replaces your old voyage.",Rect2(385,559,766,54),25,PORT_GOLD,port_body)
	trade_button("cancel","Cancel",Rect2(385,666,300,79),cancel).grab_focus()
	trade_button("confirm",accept,Rect2(705,666,446,79),confirm,true,PORT_CORAL if quitting else PORT_MINT)

func menu_saved(run, close: Callable):
	menu_sheet("Voyage saved",164,696)
	var values := [run.ships[run.hull].name,run.ports[run.port].name,encounter_money(run.credits),
		"%d / %d" % [run.cargo_load(),run.capacity],"%d / %d" % [run.fuel,run.tank_capacity()]]
	var labels := ["Ship","Docked at","Credits","Cargo","Fuel"]
	for i in labels.size():
		port_label(labels[i],Rect2(385,370+i*61,175,52),27,PORT_GRAY,port_body)
		port_label(values[i],Rect2(560,370+i*61,591,52),26,PORT_GOLD if i==2 else PORT_WHITE,port_mono).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	trade_button("return","Back to pause menu",Rect2(385,727,766,77),close,true,PORT_MINT).grab_focus()

func menu_error(title: String, detail: String, close: Callable):
	menu_sheet(title,264,496)
	port_label(detail,Rect2(385,474,766,62),28,PORT_GRAY,port_body)
	trade_button("return","Back to menu",Rect2(385,628,766,77),close,true,PORT_MINT).grab_focus()

# The bottom strip uses the original FigCraft pixel vectors in catalogue order.
const DESTINATIONS := preload("res://content/UI/destinations.svg")
const ROUTE_NAMES := ["Mercury","Venus","Luna","Mars","Ceres","Europa","Titan","Pluto","Kuiper"]
const ROUTE_SIDEBAR := Rect2(1040,112,496,912)

func route_label(words: String, y: int, pt := 26, color := PORT_WHITE, wrap_height := 0) -> Label:
	var height := wrap_height if wrap_height>0 else pt+14
	return port_label(words,Rect2(1089,y,401,height),pt,color,port_body if wrap_height else port_sans,wrap_height>0)

func route_tag(words: String, y: int, color := PORT_GRAY):
	port_label(words,Rect2(1089,y,400,32),21,color,port_mono)

func route_button(id: String, title: String, area: Rect2, action: Callable, enabled := true) -> Button:
	var row := port_action(id,title,area,action,enabled)
	row.add_theme_stylebox_override("normal",style(Color("#143339"),PORT_EDGE,1))
	row.add_theme_stylebox_override("disabled",style(Color("#10262c"),PORT_EDGE,1))
	port_label(title,area.grow(-7),25,PORT_WHITE if enabled else PORT_GRAY,port_sans).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return row

func route_primary(id: String, title: String, action: Callable, color := PORT_MINT, enabled := true):
	var row := port_action(id,title,Rect2(1084,874,408,104),action,enabled)
	row.add_theme_stylebox_override("normal",style(color,color,0))
	row.add_theme_stylebox_override("hover",style(color.lightened(0.25),PORT_WHITE,2))
	row.add_theme_stylebox_override("pressed",style(color.darkened(0.2),PORT_WHITE,3))
	row.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,PORT_WHITE,4))
	row.add_theme_stylebox_override("disabled",style(PORT_EDGE,PORT_EDGE,0))
	port_label(title,Rect2(1112,894,282,64),32,PORT_INK if enabled else PORT_GRAY,port_sans)
	if enabled:
		port_icon("Arrow",1411,908,PORT_INK)

func route_scene(run, to: int, heading: String, select: Callable, back: Callable, back_title: String, back_id: String):
	var p: Dictionary = run.ports[to]
	var preview := picture("Ports/%sPreview" % p.id,Rect2(0,112,1040,694))
	preview.name = "DestinationPreview"
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	foreground_fade(Rect2(0,485,1040,322),0.6)
	panel(ROUTE_SIDEBAR,PORT_INK)
	panel(Rect2(1040,112,2,912),Color("#417075"))
	port_status(run)
	var back_row := port_action(back_id,back_title,Rect2(44,148,254,65),back)
	back_row.add_theme_stylebox_override("normal",style(Color("#06191ff0"),Color("#49727a"),2))
	port_icon("Prev",69,167,PORT_MINT,3)
	port_label(back_title,Rect2(105,149,181,63),26,PORT_WHITE,port_sans)
	panel(Rect2(54,585,223,48),Color("#06191ff5"))
	panel(Rect2(71,602,14,14),PORT_MINT)
	port_label(run.ZONES[int(p.zone)].to_upper()+" ZONE",Rect2(100,585,174,48),23,PORT_MINT,port_mono)
	port_label(p.name.to_upper(),Rect2(51,641,940,97),86,PORT_WHITE,port_title).name = "DestinationName"
	port_label(p.description,Rect2(55,729,940,56),29,PORT_WHITE,port_body)
	panel(Rect2(0,806,1040,218),Color("#06151c"))
	panel(Rect2(0,805,1040,2),PORT_EDGE)
	for group in [[0,4],[4,7],[7,9]]:
		var left: int = 44+group[0]*108
		port_label(run.ZONES[int(run.ports[group[0]].zone)].to_upper(),Rect2(left,812,90,36),20,PORT_GRAY,port_mono)
		panel(Rect2(left+98,831,108*(group[1]-group[0])-120,2),PORT_EDGE)
	for i in run.ports.size():
		var x: int = 40+108*i
		var tile := port_action("dest_"+run.ports[i].id,run.ports[i].name,Rect2(x,854,96,149),select.bind(i))
		if i==to:
			tile.add_theme_stylebox_override("normal",style(Color("#12333b"),PORT_EDGE,0))
			panel(Rect2(x,991,96,4),PORT_MINT)
		planet_icon(i,x+4,870)
		port_label(ROUTE_NAMES[i],Rect2(x,946,96,40),22,PORT_MINT if i==to else PORT_WHITE,port_mono).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	route_tag(heading,154,PORT_MINT)
	panel(Rect2(1088,214,401,2),PORT_EDGE)

func route_plan(run, to: int, step: Callable):
	var cost: int = run.fuel_cost(to)
	var remaining: int = run.fuel-cost
	var plan: Dictionary = run.crossing(to)
	for delta in [-1,1]:
		var x := 44 if delta<0 else 922
		var enabled: bool = to+delta>=0 and to+delta<run.ports.size()
		var row := port_action("prev" if delta<0 else "next","Previous destination" if delta<0 else "Next destination",
			Rect2(x,374,74,86),step.bind(delta),enabled)
		var normal := style(Color("#06191feb"),PORT_EDGE,2)
		row.add_theme_stylebox_override("normal",normal)
		row.add_theme_stylebox_override("disabled",normal)
		port_icon("Prev" if delta<0 else "Next",x+25,399,PORT_WHITE if enabled else PORT_EDGE)
	port_label("%02d / %02d" % [to+1,run.ports.size()],Rect2(1371,154,124,32),22,PORT_GRAY,port_mono)
	panel(Rect2(1098,261,14,14),PORT_GRAY)
	for y in range(284,352,14):
		panel(Rect2(1103,y,4,7),Color("#5d7a81"))
	panel(Rect2(1095,355,20,20),PORT_MINT)
	port_label("FROM",Rect2(1142,225,341,32),20,PORT_GRAY,port_mono)
	port_label(run.ports[run.port].name,Rect2(1140,253,350,49),30,PORT_WHITE,port_sans)
	port_label("TO" if cost else "DOCKED",Rect2(1142,318,341,32),20,PORT_MINT,port_mono)
	port_label(ROUTE_NAMES[to],Rect2(1140,347,350,53),34,PORT_WHITE,port_sans)
	panel(Rect2(1088,429,401,2),PORT_EDGE)
	route_tag("FUEL REQUIRED",453)
	port_label("%d units" % cost,Rect2(1335,446,152,44),28,PORT_GOLD if remaining>=0 else PORT_CORAL,port_sans).name = "RouteCost"
	# Mint survives the jump, gold will burn, coral is the refill shortfall.
	for i in 20:
		var x := 1090+i*20
		panel(Rect2(x,507,16,14),PORT_EDGE)
		for band in [[cost,PORT_CORAL],[run.fuel,PORT_GOLD],[remaining,PORT_MINT]]:
			var fraction := clampf(20.0*band[0]/run.tank_capacity()-i,0,1)
			if fraction>0:
				panel(Rect2(x,507,16*fraction,14),band[1])
	var balance := "%d fuel after arrival" % remaining if cost else "Already at this port"
	if remaining<0:
		balance = "Need %d more fuel" % -remaining
	route_label(balance,530,26,PORT_CORAL if remaining<0 else PORT_MINT).name = "RouteBalance"
	route_label("Inspection   %.2f%%" % plan.probability if cost else "No flight selected",591,27)
	var risk := "No seizure risk" if cost else "Select another destination"
	var exposed := 0
	for qty in plan.exposed.values():
		exposed += int(qty)
	if cost and exposed:
		risk = "%d %s at risk of seizure" % [exposed,"unit" if exposed==1 else "units"]
	route_label(risk,632,24,PORT_CORAL if cost and exposed else PORT_GRAY).name = "RouteRisk"
	panel(Rect2(1088,690,401,2),PORT_EDGE)

func route_notice(words: String, color := PORT_GOLD):
	var lines := words.split("\n")
	var height := 26+lines.size()*40
	panel(Rect2(44,239,944,height),Color("#06191ff5"))
	panel(Rect2(44,239,6,height),color)
	for i in lines.size():
		var label := port_label(lines[i],Rect2(72,252+40*i,892,40),24,PORT_WHITE,port_body)
		label.name = "RouteNotice" if i==0 else "RouteNotice%d" % i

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


const ENCOUNTERS := {
	"Pirate Ambush":{"art":"pirates","accent":PORT_CORAL,"icon":"escape",
		"text":"A raider has locked onto your ship. The captain demands tribute for safe passage.",
		"pay":"Pay tribute","risk":"Attempt escape","paid":"Tribute paid"},
	"Engine Malfunction":{"art":"engine","accent":PORT_GOLD,"icon":"engine",
		"text":"The drive is overheating. Your engineer can replace the regulator or try a temporary patch.",
		"pay":"Order repairs","risk":"Patch the drive","paid":"Drive repaired"},
	"Crew Mutiny":{"art":"crew","accent":Color("#c5aaff"),"icon":"crew",
		"text":"The crew has shut down the bridge. They want a raise before they return to work.",
		"pay":"Meet demands","risk":"Negotiate","paid":"Raise approved"},
	"Customs Shake-Down":{"art":"customs","accent":Color("#ffc265"),"icon":"bluff",
		"text":"An officer is holding your clearance papers. Pay to get them back or try to bluff your way through.",
		"pay":"Pay the bribe","risk":"Bluff","paid":"Papers released"},
	"Lost Cargo":{"art":"cargo","accent":Color("#79c7ff"),"icon":"cargo",
		"text":"A pressure alarm sounds in the cargo bay. The outer hatch has sprung open."},
	"Merchant Strike":{"art":"strike","accent":PORT_GOLD,"icon":"strike",
		"text":"Merchants have shut their stalls in protest. The few suppliers still trading have raised their prices."},
	"Market Glut":{"art":"glut","accent":PORT_MINT,"icon":"glut",
		"text":"A convoy has unloaded a surplus shipment. Dealers are clearing space at a discount."}
}

func encounter_money(amount: int) -> String:
	return grouped_number(amount)+" CR"

func draw_encounter(run, trip, choice: String, select: Callable, confirm: Callable, proceed: Callable):
	var info: Dictionary = ENCOUNTERS[trip.news]
	var accent: Color = info.accent
	panel(FULL,Color("#06151c"))
	port_status(trip)
	var art := Rect2(0,112,984,328)
	var banner := picture("Encounters/"+info.art,art)
	banner.name = "EncounterArt"
	banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	foreground_fade(Rect2(0,370,984,70),0.25)
	panel(Rect2(0,437,984,3),accent)
	panel(Rect2(984,112,552,912),PORT_INK)
	panel(Rect2(984,112,2,912),PORT_EDGE)
	for i in 3:
		panel(Rect2(46+i*12,485,7,19),accent)
	var route := "AT PORT   /   "+str(trip.ports[trip.port].name).to_upper()
	if trip.in_transit():
		route = "IN TRANSIT   /   %s TO %s" % [ROUTE_NAMES[run.port].to_upper(),ROUTE_NAMES[trip.port].to_upper()]
	board_text(route,100,469,838,50,21,accent,true).name = "EncounterLocation"
	port_label(trip.news.to_upper(),Rect2(41,510,900,118),85,PORT_WHITE,port_title).name = "EncounterTitle"
	port_label(info.text,Rect2(47,630,888,123),30,PORT_WHITE,port_sans,true).name = "EncounterStory"
	panel(Rect2(46,774,891,2),PORT_EDGE)
	encounter_context(trip,info)
	panel(Rect2(46,898,891,2),PORT_EDGE)
	board_text("FLIGHT %03d" % trip.completed,46,930,278,52,21,PORT_GRAY,true)
	var destination := "Bound for " if trip.in_transit() else "Arriving at "
	board_text(destination+trip.ports[trip.port].name,335,930,602,52,25,PORT_GRAY).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var primary := Rect2(1028,894,464,82)
	if not trip.offer.is_empty():
		board_text("YOUR RESPONSE",1028,144,464,52,22,accent,true)
		encounter_options(trip,info,choice,select)
		var label := "Pay "+encounter_money(trip.offer.bill) if choice=="pay" else str(info.risk)
		trade_button("confirm",label,primary,confirm,true,accent,27)
		buttons[choice].grab_focus()
		return
	match info.art:
		"strike","glut": encounter_market(trip,info)
		"cargo": encounter_damage(trip)
		_: encounter_report(trip,info)
	trade_button("continue","Continue",primary,proceed,true,PORT_MINT,27).grab_focus()

func encounter_context(trip, info: Dictionary):
	var pending: bool = not trip.offer.is_empty()
	var details: Dictionary = trip.offer if pending else trip.encounter_result
	var label := ""
	var value := ""
	var color: Color = info.accent
	var item := ""
	match info.art:
		"pirates","cargo":
			item = details.get("item","")
			if item.is_empty():
				label = "Cargo hold"
				value = "Empty"
				color = PORT_GRAY
			else:
				label = "Cargo at stake" if pending else "Cargo retained"
				if details.get("units",0)>0:
					label = "Cargo lost"
					color = PORT_CORAL
				value = "%d × %s" % [maxi(1,details.get("units",0)),trip.items[item].name]
		"engine","crew":
			label = "Repair estimate" if info.art=="engine" else "Crew demand"
			value = encounter_money(details.get("bill",0))
		"customs":
			label = "Clearance papers"
			value = "Withheld" if pending else "Released"
			color = PORT_GOLD if pending else PORT_MINT
		"strike","glut":
			label = "Local effect"
			value = "%d jumps" % trip.rules["local event jumps"]
	if item.is_empty():
		port_icon(info.icon,51,813,color)
	else:
		commodity_icon(item,49,809,54)
	board_text(label,137,800,346,68,27,PORT_GRAY)
	board_text(value,485,800,449,68,28,color,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func encounter_options(trip, info: Dictionary, choice: String, select: Callable):
	var offer: Dictionary = trip.offer
	for key in ["pay","risk"]:
		var y := 221 if key=="pay" else 365
		var selected: bool = key==choice
		var color: Color = info.accent if selected else PORT_WHITE
		var row := port_action(key,info[key],Rect2(1028,y,464,124),select.bind(key))
		row.add_theme_stylebox_override("normal",style(Color("#1b3039") if selected else Color("#102a33"),
			info.accent if selected else PORT_EDGE,3 if selected else 2))
		row.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,info.accent if selected else PORT_MINT,3))
		port_icon("pay" if key=="pay" else info.icon,1052,y+37,color)
		board_text(info[key],1126,y+9,345,57,30,color)
		var detail := encounter_money(offer.bill)+"  ·  Guaranteed" if key=="pay" else "%d in %d chance of success" % [offer.wins,offer.total]
		board_text(detail,1126,y+58,345,51,22,PORT_GRAY).name = "Option_"+key
	panel(Rect2(1028,530,464,2),PORT_EDGE)
	if choice=="pay":
		board_text("GUARANTEED OUTCOME",1028,557,464,48,20,PORT_GRAY,true)
		encounter_pair("Payment",encounter_money(offer.bill),636,PORT_GOLD)
		if info.art=="pirates":
			encounter_pair("Cargo lost","None",703,PORT_MINT)
		else:
			encounter_pair("Success chance","100%",703,PORT_MINT)
		encounter_pair("Balance after",encounter_money(trip.credits-offer.bill),770).name = "EventBalance"
		return
	board_text("POSSIBLE COSTS",1028,548,464,48,20,PORT_GRAY,true)
	encounter_pair("On success",encounter_money(offer.win),615,PORT_MINT).name = "EventWin"
	encounter_pair("On failure",encounter_money(offer.loss),671,PORT_CORAL).name = "EventLoss"
	if info.art=="pirates":
		var cargo := "None" if offer.item.is_empty() else "1 × "+str(trip.items[offer.item].name)
		encounter_pair("Cargo at risk",cargo,727,PORT_WHITE if offer.item.is_empty() else PORT_CORAL)
		if not offer.item.is_empty() and trip.passage.insured:
			encounter_pair("Claim if lost",encounter_money(trip.potential_claim(offer.item)),783,PORT_MINT).name = "EventClaim"
		elif not offer.item.is_empty():
			board_text("No cargo insurance.",1028,775,464,51,23,PORT_GRAY)
	else:
		encounter_pair("Save on success",encounter_money(offer.bill-offer.win),727,PORT_MINT)
	if info.art=="pirates" and "defense" in trip.modules:
		board_text("Evasion suite improves the odds.",1028,825,464,47,23,BOARD_BLUE)
	elif info.art=="crew" and "crew" in trip.modules:
		board_text("Crew quarters improve the odds.",1028,784,464,54,23,BOARD_BLUE)

func encounter_report(trip, info: Dictionary):
	var result: Dictionary = trip.encounter_result
	var success: bool = result.get("success",true)
	var color := PORT_MINT if success else PORT_CORAL
	board_text("ENCOUNTER REPORT",1028,144,464,52,22,PORT_MINT,true)
	port_icon("check" if success else "cross",1029,242,color,6)
	if result.is_empty():
		board_text("Nothing taken",1028,346,464,76,42)
		board_text("No credits aboard.",1028,435,464,52,24,PORT_GRAY)
		panel(Rect2(1028,550,464,2),PORT_EDGE)
		encounter_pair("Payment","0 CR",602)
		encounter_pair("Balance",encounter_money(trip.credits),666)
		return
	board_text(result.outcome if result.risk else info.paid,1026,331,466,87,43,color).name = "EventOutcome"
	panel(Rect2(1028,447,464,2),PORT_EDGE)
	encounter_pair("Paid",encounter_money(result.paid),487,PORT_GOLD)
	if info.art=="pirates":
		encounter_pair("Cargo lost","1 × "+str(trip.items[result.item].name) if result.units else "None",548,PORT_CORAL if result.units else PORT_WHITE)
		encounter_pair("Insurance","+"+encounter_money(result.claim) if trip.passage.insured else "Uninsured",609,PORT_MINT if result.claim else PORT_GRAY)
	else:
		encounter_pair("Original quote",encounter_money(result.bill),548)
		var extra: int = result.paid-result.bill
		encounter_pair("Extra cost" if extra>0 else "Saved",encounter_money(absi(extra)),609,PORT_CORAL if extra>0 else PORT_MINT)
	encounter_pair("Balance",encounter_money(trip.credits),670,PORT_GOLD).name = "EventBalance"

func encounter_damage(trip):
	var result: Dictionary = trip.encounter_result
	board_text("DAMAGE REPORT",1028,144,464,52,22,PORT_MINT,true)
	var coverage := "—"
	if result.units:
		commodity_icon(result.item,1030,245,105)
		board_text(trip.items[result.item].name,1028,382,464,77,45)
		board_text(unit_count_text(result.units)+" lost through the hatch.",1028,453,464,54,24,PORT_GRAY)
		coverage = "Uninsured"
		if trip.passage.insured:
			coverage = "Covered" if trip.passage.policy.units.has(result.item) else "Excluded"
	else:
		port_icon("cargo",1030,245,BOARD_BLUE,8)
		board_text("Hold empty",1028,382,464,77,45)
		board_text("Nothing was lost.",1028,453,464,54,24,PORT_GRAY)
	panel(Rect2(1028,541,464,2),PORT_EDGE)
	encounter_pair("Hold after","%d / %d" % [trip.cargo_load(),trip.capacity],594)
	encounter_pair("Insurance",coverage,655,PORT_MINT if coverage=="Covered" else PORT_GRAY)
	encounter_pair("Claim paid",encounter_money(result.claim),716,PORT_MINT if result.claim else PORT_GRAY).name = "EventClaim"
	encounter_pair("Balance",encounter_money(trip.credits),777,PORT_GOLD).name = "EventBalance"

func encounter_market(trip, info: Dictionary):
	var result: Dictionary = trip.encounter_result
	var strike: bool = info.art=="strike"
	board_text("MARKET UPDATE",1028,144,464,52,22,PORT_MINT,true)
	port_icon(info.icon,1030,239,info.accent,6)
	board_text("Strike pricing" if strike else "Surplus shipment",1028,326,464,83,44,info.accent)
	board_text("All listed goods" if strike else "One listed commodity",1028,408,464,54,24,PORT_GRAY)
	panel(Rect2(1028,496,464,2),PORT_EDGE)
	if strike:
		board_text("LISTED GOODS",1028,520,220,48,19,PORT_GRAY,true)
		board_text("BEFORE → NOW (CR)",1248,520,244,48,19,PORT_GRAY,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var y := 579
		for id in result.prices:
			var prices: Array = result.prices[id]
			commodity_icon(id,1028,y,34)
			board_text(trip.items[id].name,1083,y-4,207,46,23)
			var quote := board_text("%d → %d" % prices,1296,y-4,196,46,23,PORT_GOLD,true)
			quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			quote.name = "EventPrice_"+id
			y += 48
	else:
		commodity_icon(result.item,1028,551,67)
		board_text(trip.items[result.item].name,1121,552,371,67,30)
		encounter_pair("Previous price",encounter_money(result.previous),680)
		encounter_pair("New price",encounter_money(result.current),751,PORT_MINT).name = "EventPrice"

const REFUEL_BAY := preload("res://content/UI/refuel_bay.svg")
const FUEL_BLUE := Color("#79c7ff")

func fuel_gauge(current: int, qty: int, capacity: int):
	var after := current+qty
	board_text("FUEL TANK",46,447,320,50,21,PORT_GRAY,true)
	var level := board_text("%d / %d" % [after,capacity],470,426,468,80,45,PORT_MINT,true)
	level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	level.name = "TankAfter"
	panel(Rect2(46,523,892,108),PORT_EDGE)
	panel(Rect2(48,525,888,104),Color("#0f2a34"))
	var gauge := Control.new()
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gauge.draw.connect(func():
		var pitch := 870.0/capacity
		for i in capacity:
			var color := FUEL_BLUE if i<current else (PORT_MINT if i<after else Color("#24434a"))
			var gap := 4 if i%5==4 else 0
			gauge.draw_rect(Rect2(i*pitch,0,maxf(1,pitch-gap),84),color)
	)
	place(gauge,Rect2(58,535,870,84))
	var labels := ["On board  %d" % current,"Adding  +%d" % qty,"Free  %d" % (capacity-after)]
	for i in 3:
		var x := 47+i*320
		panel(Rect2(x,669,18,18),[FUEL_BLUE,PORT_MINT,Color("#416169")][i])
		board_text(labels[i],x+34,653,235,48,25,PORT_WHITE,true)
	panel(Rect2(46,727,892,2),PORT_EDGE)

func fuel_range(run, after: int, to: int):
	if to>=0 and to!=run.port:
		var cost: int = run.fuel_cost(to)
		board_text("SELECTED ROUTE",46,749,680,50,21,PORT_GRAY,true)
		board_text("%s to %s" % [ROUTE_NAMES[run.port],ROUTE_NAMES[to]],46,796,650,65,35)
		board_text("%d fuel" % cost,708,799,230,60,30,PORT_GOLD,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var status := "Short by %d fuel after refill" % (cost-after) if after<cost else "%d fuel left on arrival" % (after-cost)
		board_text(status,46,855,890,56,27,PORT_CORAL if after<cost else PORT_MINT).name = "FuelRange"
		return
	board_text("JUMP COSTS",46,749,450,50,21,PORT_GRAY,true)
	for i in 3:
		var x := 46+i*305
		board_text(["Same zone","One zone away","Two zones away"][i],x,808,280,56,27,PORT_GRAY)
		board_text("%d fuel" % run.burn(i,run.hull,run.modules),x,852,280,65,32,PORT_WHITE,true).name = "JumpCost%d" % i
	var reach := 0
	for i in run.ports.size():
		if i!=run.port and run.fuel_cost(i)<=after:
			reach += 1
	var status := "You can reach every port from %s." % ROUTE_NAMES[run.port]
	if not reach:
		status = "You need %d more fuel for the nearest jump." % (run.cheapest(run.port)-after)
	elif reach<run.ports.size()-1:
		status = "You can reach %d of %d other ports." % [reach,run.ports.size()-1]
	board_text(status,46,933,892,56,26,PORT_MINT if reach else PORT_CORAL).name = "FuelRange"

func fuel_panel(run, qty: int, to: int):
	panel(FULL,Color("#06151c"))
	port_status(run)
	var bay := Rect2(0,112,984,304)
	var p: Dictionary = run.ports[run.port]
	picture("Ports/%sPreview" % p.id,bay).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pixel_art(REFUEL_BAY,bay)
	yard_sprite(run.hull,538,191,3.4).name = "FuelHull"
	board_text(p.name.to_upper(),46,151,470,52,23,PORT_MINT,true)
	port_label("REFUEL SHIP",Rect2(42,192,450,132),100,PORT_WHITE,port_title)
	var hull := board_text(run.ships[run.hull].name,47,327,246,54,28)
	var dot := 70+ceili(port_sans.get_string_size(hull.text,HORIZONTAL_ALIGNMENT_LEFT,-1,28).x)
	panel(Rect2(dot,350,8,8),PORT_MINT)
	board_text("Standard tank",dot+30,327,220,54,28,PORT_GRAY)
	panel(Rect2(0,414,984,2),PORT_EDGE)
	fuel_gauge(run.fuel,qty,run.tank_capacity())
	fuel_range(run,run.fuel+qty,to)
	panel(Rect2(984,112,552,912),PORT_INK)
	panel(Rect2(984,112,2,912),PORT_EDGE)
	board_text("FUEL ORDER",1030,151,460,52,23,PORT_MINT,true)
	board_text("Quantity",1030,216,215,58,29)
	board_text("%d CR / unit" % run.fuel_price(),1246,216,244,58,24,PORT_GOLD,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	panel(Rect2(1030,292,460,106),PORT_EDGE)
	panel(Rect2(1032,294,456,102),Color("#06151c"))
	board_text("+%d" % qty,1053,293,277,104,58,PORT_MINT if qty else PORT_GRAY,true)
	board_text("units",1340,323,125,58,26,PORT_GRAY,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var space: int = run.tank_capacity()-run.fuel
	var limit: int = run.refuel_limit()
	var note := "Tank space  ·  %d units" % space
	if not limit:
		note = "Sell cargo to buy fuel." if space else "Tank full"
	elif limit<space:
		note = "Budget limit  ·  %d units" % limit
	board_text(note,1030,502,460,54,25,PORT_GOLD if not limit or limit<space else PORT_GRAY).name = "PumpLimit"
	panel(Rect2(1030,587,460,2),PORT_EDGE)
	var cost: int = qty*run.fuel_price()
	board_text("Total cost",1030,620,200,58,29)
	board_text("%d CR" % cost,1230,607,260,75,43,PORT_GOLD,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	board_text("Credits left",1030,696,186,58,27,PORT_GRAY)
	var balance := board_text(grouped_number(run.credits-cost)+" CR",1216,696,274,58,28,PORT_WHITE,true)
	balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	balance.name = "PumpBalance"

func fuel_receipt(run, added: int, to: int, feedback: String):
	board_popup(run.ports[run.port].name.to_upper(),"Refuel complete")
	board_pair("Fuel added","+%d" % added,355,PORT_MINT)
	board_pair("Tank level","%d / %d" % [run.fuel,run.tank_capacity()],421)
	board_pair("Paid","%d CR" % (added*run.fuel_price()),487,PORT_GOLD)
	board_pair("Balance",grouped_number(run.credits)+" CR",553)
	panel(Rect2(343,630,848,2),PORT_EDGE)
	var status := "Tank full. Ready for departure." if run.fuel==run.tank_capacity() else "Fuel transferred."
	var tint := PORT_MINT
	if to>=0 and to!=run.port:
		var shortage: int = run.fuel_cost(to)-run.fuel
		status = "%s in range." % ROUTE_NAMES[to]
		if shortage>0:
			status = "Still short by %d fuel for %s." % [shortage,ROUTE_NAMES[to]]
			tint = PORT_CORAL
	board_text(status,343,646,848,48,27,tint).name = "FuelReceipt"
	board_text(feedback,343,696,848,43,24,PORT_CORAL)

const MANIFEST_BAY := preload("res://content/UI/manifest_bay.svg")
const HOLD_ROWS := 5
const HISTORY_ROWS := 5

func manifest_scene(run):
	panel(FULL,Color("#06151c"))
	port_status(run)
	var bay := Rect2(0,112,984,248)
	var p: Dictionary = run.ports[run.port]
	picture("Ports/%sPreview" % p.id,bay).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pixel_art(MANIFEST_BAY,bay)
	board_text(p.name.to_upper(),46,132,440,48,22,PORT_MINT,true)
	port_label("MANIFEST",Rect2(42,163,438,129),92,PORT_WHITE,port_title)
	var held: int = run.cargo_load()
	var pitch: float = 330.0/run.capacity
	for i in run.capacity:
		panel(Rect2(46+i*pitch,307,maxf(1,pitch-3),19),PORT_MINT if i<held else Color("#34525b"))
	panel(Rect2(383,298,111,38),Color("#06151ccc"))
	board_text("%d free" % (run.capacity-held),392,293,102,46,22,PORT_WHITE,true)
	panel(Rect2(0,358,984,2),PORT_EDGE)
	panel(Rect2(984,112,552,912),PORT_INK)
	panel(Rect2(984,112,2,912),PORT_EDGE)
	for col in [["CARGO",46],["HELD",404],["AVG COST",524],["BUYER",696],["BID",884]]:
		board_text(col[0],col[1],375,155,48,19,PORT_GRAY,true)
	panel(Rect2(40,429,902,2),PORT_EDGE)
	panel(Rect2(40,889,902,2),PORT_EDGE)
	board_text("SELLABLE HERE",543,933,185,48,19,PORT_GRAY,true)
	var total := board_text(grouped_number(run.sellable_value())+" CR",733,920,208,72,32,PORT_GOLD,true)
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	total.name = "ManifestTotal"
	board_text("CARGO DETAILS",1030,140,237,48,22,PORT_MINT,true)
	if not held:
		board_text("Your hold is empty",46,525,840,72,40)
		board_text("Visit the trader to buy cargo.",46,599,840,56,28,PORT_GRAY)
		board_text("No cargo selected",1030,215,460,63,34)
		board_text("All %d slots are available." % run.capacity,1030,289,460,56,26,PORT_GRAY)

func hold_average(run, id: String) -> String:
	if run.unknown_units(id)>0 or not run.lots.has(id):
		return "Unknown"
	var lot: Dictionary = run.lots[id]
	return ("%.2f" % (float(lot.cost)/lot.units)).trim_suffix(".00")+" CR"

func manifest_row(run, id: String, y: int, selected: bool, choose: Callable):
	var title: String = run.items[id].name
	var row := port_action("cargo_"+id,title,Rect2(28,y,928,80),choose)
	if selected:
		row.add_theme_stylebox_override("normal",style(Color("#113a40"),PORT_EDGE,0))
		panel(Rect2(28,y,6,80),PORT_MINT)
	commodity_icon(id,51,y+19,42)
	board_text(title,112,y,276,80,27,PORT_MINT if selected else PORT_WHITE)
	var count: int = run.trade_limit(id,false)
	var buyer := "%d of %d" % [count,run.cargo[id]] if count else "No bid"
	var tint := PORT_MINT if count else PORT_GRAY
	if not run.sale_limit(id):
		var banned: bool = run.law(run.port,id,"sale")=="prohibited"
		buyer = "Banned" if banned else "Locked"
		tint = PORT_CORAL if banned else PORT_GOLD
	var bid := grouped_number(run.quote(id,count,false).total)+" CR" if count else "—"
	board_text(str(run.cargo[id]),390,y,68,80,25,PORT_WHITE,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	board_text(hold_average(run,id),468,y,166,80,23,PORT_GRAY,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	board_text(buyer,680,y,111,80,22,tint,true).name = "Buyer_"+id
	board_text(bid,793,y,141,80,23,PORT_GOLD if count else PORT_GRAY,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func manifest_detail(run, id: String):
	var marks := PackedStringArray()
	if run.concealed.has(id):
		marks.append("%d concealed" % run.concealed[id])
	if run.grace.has(id):
		marks.append("%d declared" % run.grace[id])
	var protection := board_text(" · ".join(marks),1268,140,222,48,21,PORT_GOLD,true)
	protection.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	protection.name = "CargoProtection"
	panel(Rect2(1030,211,460,165),Color("#081f2a"))
	for i in 14:
		panel(Rect2(1051+32*i,211,1,165),Color("#12333c"))
	for i in 5:
		panel(Rect2(1030,229+32*i,460,1),Color("#12333c"))
	for x in [1030,1487]:
		for y in [211,373]:
			panel(Rect2(x,y if y==211 else y-19,3,22),PORT_MINT)
			panel(Rect2(x if x==1030 else x-19,y,22,3),PORT_MINT)
	commodity_icon(id,1197,230,126)
	board_text(run.items[id].name,1030,387,460,70,38).name = "CargoTitle"
	var law: String = run.legal_text(run.port,id)
	var tint := PORT_MINT
	if run.law(run.port,id,"sale")=="restricted":
		law = "%d cleared for sale" % run.sale_limit(id) if run.sale_limit(id) else "Import and sale permit required"
		tint = PORT_GOLD
	elif run.law(run.port,id,"sale")=="prohibited":
		tint = PORT_CORAL
	elif law!="May carry & sell":
		law = law.left(1).to_upper()+law.substr(1)
		tint = PORT_GOLD
	board_text(law,1030,450,460,54,25,tint).name = "CargoLaw"
	panel(Rect2(1030,522,460,2),PORT_EDGE)
	var count: int = run.trade_limit(id,false)
	var order: Dictionary = run.quote(id,count,false)
	var margin: String = order.margin.trim_prefix("Margin ") if count else "—"
	var margin_color := PORT_GRAY
	if count and not run.unknown_units(id):
		margin_color = PORT_CORAL if margin.begins_with("-") else PORT_MINT
	for field in [["On board","%d units" % run.cargo[id],552,PORT_WHITE],["Average cost",hold_average(run,id),603,PORT_WHITE],
			["Buyer wants","%d of %d" % [count,run.cargo[id]],654,PORT_WHITE],
			["Total bid",grouped_number(order.total)+" CR" if count else "—",705,PORT_GOLD],["Sale margin",margin,756,margin_color]]:
		board_text(field[0],1030,field[2]-11,205,52,25,PORT_GRAY)
		board_text(field[1],1236,field[2]-11,254,52,25,field[3],true).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func manifest_review(run, order: Dictionary):
	board_popup(run.ports[run.port].name.to_upper(),"Review sale")
	board_pair(run.items[order.id].name,"Up to %d units" % order.limit,340)
	board_text(str(order.qty),451,407,120,66,32,PORT_WHITE,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board_text("%d left aboard" % (run.cargo[order.id]-order.qty),871,407,320,66,23,PORT_GRAY,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	board_text(order.bands+" CR",343,488,848,52,25,PORT_GRAY,true)
	board_pair("Proceeds",grouped_number(order.total)+" CR",548,PORT_GOLD)
	board_pair("Margin before fuel",order.margin.trim_prefix("Margin "),606,PORT_CORAL if order.margin.contains(" -") else PORT_WHITE)
	board_pair("Balance after",grouped_number(order.balance)+" CR",664)

func manifest_receipt(run, order: Dictionary, feedback: String):
	board_popup(run.ports[run.port].name.to_upper(),"Sale complete")
	if order.has("id"):
		board_pair(run.items[order.id].name,"%d sold" % order.qty,351)
	else:
		board_pair("Emergency sale","Salvaged cargo",351)
	board_pair("Proceeds","+"+grouped_number(order.total)+" CR",423,PORT_MINT)
	board_pair("Credits aboard",grouped_number(run.credits)+" CR",495,PORT_GOLD)
	board_pair("Cargo remaining","%d / %d" % [run.cargo_load(),run.capacity],567)
	board_text(feedback,343,637,848,93,25,PORT_CORAL if feedback.contains("failed") else PORT_MINT,true)

func manifest_history(run, index: int, pages: int):
	board_popup("VOYAGE HISTORY   /   %d OF %d" % [index+1,pages],"Recent activity")
	var summary := "%s   %d jumps   %d trades   Known margin %+d CR\nTravel %d CR   Fees %d CR   Lost %d units" % [
		"Since import" if run.imported else "Voyage",run.completed,run.stats.trades,
		run.stats.margin,run.stats.fuel_spent,run.stats.fees,run.stats.lost]
	for i in 2:
		board_text(summary.get_slice("\n",i),343,330+36*i,848,36,23,PORT_GOLD,true)
	if run.history.is_empty():
		board_text("No entries yet",343,445,848,55,26,PORT_GRAY)
	for i in range(index*HISTORY_ROWS,mini(run.history.size(),(index+1)*HISTORY_ROWS)):
		var y := 411+65*(i%HISTORY_ROWS)
		panel(Rect2(343,y,848,2),PORT_EDGE)
		port_label(run.history[i],Rect2(343,y,848,64),22,PORT_WHITE,port_body,true)

func salvage_review(run, order: Dictionary):
	board_popup(run.ports[run.port].name.to_upper(),"Emergency sale")
	var names := PackedStringArray()
	for id in order.units:
		names.append("%d × %s" % [order.units[id],run.items[id].name])
	port_label(", ".join(names),Rect2(343,332,848,105),25,PORT_WHITE,port_sans,true)
	board_pair("Minimum refill","%d CR" % run.minimum_refill_cost(),436)
	board_pair("Salvage proceeds","%d CR" % order.total,487,PORT_GOLD)
	board_pair("Margin before fuel","%+d CR" % order.margin if order.known else "Unknown",538)
	board_pair("Balance after",grouped_number(run.credits+order.total)+" CR",589)
	var shortfall: int = run.minimum_refill_cost()-run.credits-order.total
	var advice := "Then refuel at port." if shortfall<=0 else "Then sell %d CR of regular cargo and refuel." % shortfall
	port_label("Salvage pays %d%% of the lower base or local price. %s" % [run.rules["emergency percent"],advice],
		Rect2(343,639,848,94),24,PORT_GRAY,port_body,true)

func planet_icon(i: int, x: int, y: int):
	var atlas := AtlasTexture.new()
	atlas.atlas = DESTINATIONS
	atlas.region = Rect2(i*88,0,88,72)
	var icon := TextureRect.new()
	icon.texture = atlas
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(icon,Rect2(x,y,88,72))

const BOARD_ROWS := 6
const BOARD_BLUE := Color("#79c7ff")

func board_text(words: String, x: int, y: int, width: int, height: int, pt := 25, tint := PORT_WHITE, fixed := false) -> Label:
	return port_label(words,Rect2(x,y,width,height),pt,tint,port_mono if fixed else port_sans)

func board_base(run):
	panel(FULL,Color("#06151c"))
	panel(Rect2(0,112,450,803),PORT_INK)
	port_status(run)
	port_label("MARKET BOARD",Rect2(34,193,394,102),70,PORT_WHITE,port_title)
	board_text("COMMODITY",40,388,260,52,21,PORT_GRAY,true)
	board_text("HELD",345,388,90,52,21,PORT_GRAY,true)
	for y in [440,814,913]:
		panel(Rect2(0,y,1536,2),PORT_EDGE)

func board_header(run, index: int, x: int, report: Dictionary):
	var p: Dictionary = run.ports[index]
	var area := Rect2(x,112,543,191)
	var art := picture("Ports/%sPreview" % p.id,area)
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	foreground_fade(area,0.22)
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0,Color("#04151dd6"))
	fade.gradient.set_color(1,Color("#04151d00"))
	fade.fill_to = Vector2.RIGHT
	var shade := TextureRect.new()
	shade.texture = fade
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(shade,area)
	board_text(run.ZONES[int(p.zone)].to_upper()+" ZONE",x+30,125,320,40,20,PORT_MINT,true)
	port_label(ROUTE_NAMES[index].to_upper(),Rect2(x+28,164,370,84),66,PORT_WHITE,port_title)
	var burn: int = run.fuel_cost(index)
	var route := "Docked" if not burn else "%d fuel" % burn
	if burn>run.fuel:
		route = "Short %d fuel" % (burn-run.fuel)
	var wait: int = run.markets[p.id].rotation-run.completed
	var rotation := "Rotates next jump" if wait==1 else "Rotates in %d jumps" % wait
	board_text(route+"   /   "+rotation,x+29,247,493,49,23,PORT_CORAL if burn>run.fuel else PORT_WHITE)
	panel(Rect2(x,303,543,83),Color("#0d2931"))
	var age := "Public listings"
	var tint := PORT_GRAY
	if not report.is_empty():
		var elapsed: int = run.completed-report.time
		age = "Live market" if index==run.port else "Current report"
		tint = PORT_MINT
		if elapsed:
			age = "Seen 1 jump ago" if elapsed==1 else "Seen %d jumps ago" % elapsed
			tint = PORT_GOLD
	panel(Rect2(x+29,339,11,11),tint)
	board_text(age,x+53,317,220,55,24,tint).name = "Report_"+p.id
	board_text("BUY",x+91,388,144,52,21,PORT_GRAY,true)
	board_text("SELL",x+314,388,144,52,21,PORT_GRAY,true)
	board_text("Hold bids",x+28,836,129,55,24,PORT_GRAY)
	var total := "Unknown" if report.is_empty() else "%d CR" % run.cargo_estimate(report,index)
	board_text(total,x+162,836,183,55,26,PORT_GRAY if report.is_empty() else PORT_GOLD,true).name = "Bids_"+p.id
	panel(Rect2(x,112,2,801),PORT_EDGE)

func board_row(run, id: String, y: int, markets: Array, observations: Array, select: Callable):
	var held: int = run.cargo.get(id,0)
	var title: String = run.items[id].name
	var row := port_action("item_"+id,title,Rect2(0,y,1536,60),select)
	if held:
		row.add_theme_stylebox_override("normal",style(Color("#0d3034"),PORT_EDGE,0))
		panel(Rect2(0,y,6,60),PORT_MINT)
	commodity_icon(id,36,y+10,42)
	board_text(title,94,y,242,60,25,PORT_MINT if held else PORT_WHITE)
	board_text(str(held) if held else "–",356,y,82,60,24,PORT_WHITE if held else PORT_GRAY,true)
	for side in 2:
		var x := 450+543*side
		var p: Dictionary = run.ports[markets[side]]
		var profile: Dictionary = run.profiles[p.id]
		var role := "E" if id in profile.exports else ("B" if id in profile.buyers else "")
		board_text(role,x+30,y,42,60,21,BOARD_BLUE if role=="E" else PORT_GOLD,true)
		var report: Dictionary = observations[side]
		var depth: Dictionary = report.get("rows",{}).get(id,{})
		for column in 2:
			var left := x+91+223*column
			var qty: int = depth.get("available" if column==0 else "wanted",0)
			if qty:
				var prefix := "%d × " % qty
				var width := roundi(port_mono.get_string_size(prefix,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x)+1
				board_text(prefix,left,y,width,60,23,PORT_GRAY,true)
				board_text(str(run.unit_price(depth,column==0)),left+width,y,213-width,60,25,
					PORT_MINT if column and held else PORT_WHITE,true)
			else:
				board_text("?" if report.is_empty() else "—",left,y,110,60,24,PORT_GRAY,true)
	panel(Rect2(35,y+60,1467,2),PORT_EDGE)

func board_timing(run) -> String:
	var delay: int = run.bulletin.begins-run.completed
	if delay>0:
		return "NEXT JUMP" if delay==1 else "IN %d JUMPS" % delay
	var left: int = run.bulletin.ends-run.completed
	return "ENDS NEXT JUMP" if left==1 else "ENDS IN %d JUMPS" % left

func board_footer(run):
	panel(Rect2(0,915,1536,109),Color("#102932"))
	board_text("E",37,924,23,37,21,BOARD_BLUE,true)
	board_text("Export",63,924,99,37,22)
	board_text("B",166,924,23,37,21,PORT_GOLD,true)
	board_text("Buyer",192,924,75,37,22)
	board_text("Qty × next price in CR",37,961,222,39,21,PORT_GRAY)
	board_text("? Unknown",281,924,160,37,20,PORT_GRAY)
	board_text("— None",281,961,160,39,20,PORT_GRAY)
	panel(Rect2(450,930,2,76),PORT_EDGE)
	var news: Dictionary = run.bulletins[run.bulletin.index]
	planet_icon(run.port_indices[news.port],472,931)
	board_text(board_timing(run),573,921,310,40,20,PORT_GOLD,true)
	board_text(news.name,573,957,310,43,27)
	var goods := PackedStringArray()
	for id in news.items:
		goods.append(run.items[id].name)
	board_text(" & ".join(goods),895,937,302,64,24)
	board_text("+%d%%" % (news.percent-100),1210,937,102,64,25,PORT_GOLD,true)

func board_popup(tag: String, title: String, broker := false):
	# Keep the comparison visible, but remove it from mouse and keyboard navigation.
	for node in buttons.values():
		node.focus_mode = Control.FOCUS_NONE
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buttons.clear()
	panel(FULL,Color("#010a11d6"))
	panel(Rect2(292,144,952,736),Color("#5a527a" if broker else "#46737b"))
	panel(Rect2(294,146,948,732),BROKER_PANEL if broker else PORT_INK)
	board_text(tag,343,177,770,46,22,BROKER_LILAC if broker else PORT_MINT,true)
	board_text(title,340,224,763,80,46).name = "BoardTitle"
	panel(Rect2(343,322,848,2),PORT_EDGE)

func board_pair(title: String, value: String, y: int, color := PORT_WHITE):
	board_text(title,343,y,466,48,27,PORT_GRAY)
	board_text(value,814,y,376,48,27,color,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func board_laws(run, index: int, broker_view := false):
	var p: Dictionary = run.ports[index]
	board_popup("PORT LAWS   /   "+ROUTE_NAMES[index].to_upper(),p.name,broker_view)
	var y := 356
	for id in run.items:
		var status: String = run.legal_text(index,id)
		if status=="May carry & sell":
			continue
		commodity_icon(id,343,y,42)
		board_text(run.items[id].name,406,y,307,43,26)
		board_text(status,725,y,466,43,22,PORT_CORAL if "banned" in status else PORT_GOLD,true)
		y += 65
	board_text("All goods are legal here." if y==356 else "Unlisted goods are legal here.",343,y+12,840,44,24,PORT_GRAY)
	board_text("A %d CR permit covers restricted goods for one trip and sale." % run.PERMIT_COST,343,612,849,46,24)
	var broker := "Black market available at port." if p.id in run.laws.brokers else "No black market at this port."
	board_text(broker,343,659,840,45,24,PORT_GRAY)

func board_commodity(run, id: String, markets: Array, observations: Array):
	board_popup("COMMODITY   /   %d HELD" % run.cargo.get(id,0),run.items[id].name)
	commodity_icon(id,1035,246,42)
	board_text(run.items[id].description,343,337,848,50,25,PORT_GRAY)
	for side in 2:
		var y := 411+133*side
		var index: int = markets[side]
		var law: String = run.legal_text(index,id)
		board_text(ROUTE_NAMES[index],343,y,360,47,29,PORT_MINT)
		board_text(law,343,y+46,368,44,21,PORT_GRAY if law=="May carry & sell" else PORT_GOLD)
		var report: Dictionary = observations[side]
		var depth: Dictionary = report.get("rows",{}).get(id,{})
		if report.is_empty():
			board_text("No report",726,y,465,44,24,PORT_GRAY,true)
		else:
			var buy := "No supply"
			var sell := "No demand"
			if depth.get("available",0):
				buy = "Buy  %d × %d CR" % [depth.available,run.unit_price(depth,true)]
			if depth.get("wanted",0):
				sell = "Sell %d × %d CR" % [depth.wanted,run.unit_price(depth,false)]
			board_text(buy,726,y,465,44,24,PORT_WHITE,true)
			board_text(sell,726,y+44,465,44,24,PORT_WHITE,true)
		panel(Rect2(343,y+111,848,2),PORT_EDGE)
	board_text("Quotes show the next unit. Larger trades can change the price.",343,677,848,50,23,PORT_GRAY)

const SCAN_ROWS := 4
const CUSTOMS_AMBER := Color("#ffc265")
const CUSTOMS_ACTIONS := ["surrender","bribe","forge"]

func unit_count_text(count: int) -> String:
	return "%d unit%s" % [count,"" if count==1 else "s"]

func customs_scene(trip, rows: Array, index: int, risk: int):
	var result: Dictionary = trip.inspection_result
	var complete := not result.is_empty()
	var accent := PORT_MINT if not risk else CUSTOMS_AMBER
	panel(FULL,Color("#06151c"))
	port_status(trip)
	var bay := Rect2(0,112,984,328)
	picture("Encounters/customs",bay).name = "EncounterArt"
	var shade := GradientTexture2D.new()
	shade.gradient = Gradient.new()
	shade.gradient.set_color(0,Color("#03151afa"))
	shade.gradient.set_color(1,Color("#16162700"))
	shade.gradient.add_point(0.25,Color("#051922ed"))
	shade.gradient.add_point(0.5,Color("#091c2799"))
	shade.gradient.add_point(0.75,Color("#16162700"))
	shade.fill_to = Vector2.RIGHT
	pixel_art(shade,bay)
	board_text(trip.ports[trip.port].name.to_upper(),46,146,475,52,23,accent,true)
	port_label("CUSTOMS",Rect2(41,187,410,129),96,PORT_WHITE,port_title)
	port_label("INSPECTION",Rect2(41,282,428,129),96,PORT_WHITE,port_title)
	panel(Rect2(0,438,984,2),PORT_EDGE)
	panel(Rect2(984,112,552,912),PORT_INK)
	panel(Rect2(984,112,2,912),PORT_EDGE)
	board_text("CARGO SCAN",46,465,300,51,22,PORT_MINT,true)
	var summary := unit_count_text(risk)+" at risk" if risk else "No units at risk"
	var safe: int = trip.cargo_load()-risk
	var footer := unit_count_text(safe)+" safe from seizure" if risk else "Documents in order"
	var danger := risk>0
	if complete:
		danger = result.seized>0
		summary = unit_count_text(result.seized)+" seized" if danger else "All cargo retained"
		footer = "Inspection resolved"
	var status := board_text(summary,416,458,520,60,27,PORT_CORAL if danger else PORT_MINT,true)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status.name = "ScanSummary"
	for col in [["COMMODITY",46],["UNITS",416],["STATUS",553],["REASON",758]]:
		board_text(col[0],col[1],530,215,48,19,PORT_GRAY,true)
	panel(Rect2(42,580,898,2),PORT_EDGE)
	for i in range(index*SCAN_ROWS,mini(rows.size(),(index+1)*SCAN_ROWS)):
		var row: Dictionary = rows[i]
		var y := 584+72*(i%SCAN_ROWS)
		var label: String = row.status
		if label=="Exposed" and complete:
			label = "Seized" if danger else "Retained"
		var color := PORT_MINT
		if label in ["Seized","Exposed"]:
			color = PORT_CORAL
		elif label=="Concealed":
			color = BOARD_BLUE
		commodity_icon(row.id,48,y+15,42)
		board_text(trip.items[row.id].name,114,y,289,70,27)
		board_text(str(row.qty),416,y,59,70,26,PORT_WHITE,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		board_text(label,552,y,194,70,24,color,true).name = "ScanStatus%d" % i
		board_text(row.reason,757,y,181,70,23,PORT_GRAY)
		panel(Rect2(42,y+70,898,2),PORT_EDGE)
	port_icon("shield",46,926,PORT_MINT,3)
	board_text(footer,101,910,516,66,26,PORT_MINT)
	board_text("INSPECTION REPORT" if complete else "YOUR RESPONSE",1028,144,464,52,22,PORT_MINT if complete else accent,true)

func encounter_pair(title: String, value: String, y: int, tint := PORT_WHITE) -> Label:
	board_text(title,1028,y-12,194,52,24,PORT_GRAY)
	var label := board_text(value,1226,y-12,266,52,24,tint,true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return label

func customs_response(trip, choice: String, selected: bool, y: int, action: Callable):
	var enabled: bool = choice!="bribe" or trip.credits>=trip.offer.bribe
	var title: String = {"surrender":"Surrender","bribe":"Bribe officer","forge":"Forge manifest"}[choice]
	var note: String = {"surrender":"Lose exposed cargo. No fine.","bribe":"2 in 3 keep all cargo","forge":"1 in 3 keep all cargo"}[choice]
	var tint := CUSTOMS_AMBER if selected else (PORT_WHITE if enabled else PORT_GRAY)
	var row := port_action(choice,title,Rect2(1028,y,464,110),action,enabled)
	row.add_theme_stylebox_override("normal",style(Color("#322c22") if selected else Color("#102d36"),
		CUSTOMS_AMBER if selected else PORT_EDGE,3 if selected else 2))
	row.add_theme_stylebox_override("disabled",style(Color("#0d2229"),Color("#233f44"),2))
	row.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,CUSTOMS_AMBER if selected else PORT_MINT,3))
	port_icon(choice,1052,y+31,tint)
	board_text(title,1126,y+5,246 if choice=="bribe" else 343,52,29,tint)
	if choice=="bribe":
		board_text("%d CR" % trip.offer.bribe,1372,y+6,97,52,22,PORT_GOLD if enabled else PORT_GRAY,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	board_text(note if enabled else "Insufficient credits",1126,y+51,347,48,23,PORT_GRAY if enabled else PORT_CORAL)

func customs_preview(trip, choice: String, risk: int):
	var risky := choice!="surrender"
	var offer: Dictionary = trip.offer
	panel(Rect2(1028,617,464,2),PORT_EDGE)
	board_text("IF CAUGHT" if risky else "CERTAIN OUTCOME",1028,641,464,48,20,PORT_CORAL if risky else PORT_GRAY,true)
	encounter_pair("Cargo seized",unit_count_text(risk),704,PORT_CORAL)
	var cost := "%d CR" % (offer.fine if risky else 0)
	if choice=="bribe":
		cost = "%d CR + %d CR" % [offer.bribe,offer.bribe_fine]
	encounter_pair("Bribe + fine" if choice=="bribe" else "Fine",cost,755,PORT_GOLD if risky else PORT_WHITE).name = "InspectionCost"
	var after := mini(100,trip.heat+trip.DECEPTION_HEAT) if risky else int(trip.heat)
	encounter_pair("Heat","%d → %d" % [trip.heat,after],806,PORT_CORAL if risky else PORT_MINT).name = "InspectionHeat"

func customs_documents():
	port_icon("declare",1030,252,PORT_MINT,8)
	board_text("Documents verified",1028,381,464,80,45)
	port_label("Your documents cover this crossing. No additional charge.",Rect2(1028,465,464,124),26,PORT_GRAY,port_body,true)
	panel(Rect2(1028,629,464,2),PORT_EDGE)
	encounter_pair("Units at risk","0",674,PORT_MINT)
	encounter_pair("Extra charge","0 CR",737,PORT_MINT)

func customs_report(trip):
	var result: Dictionary = trip.inspection_result
	var title: String = {"declare":"Cargo cleared","surrender":"Cargo surrendered",
		"bribe":"Bribe refused" if result.seized else "Bribe accepted",
		"forge":"Forgery detected" if result.seized else "Manifest accepted"}[result.choice]
	board_text(title,1028,211,464,80,42,CUSTOMS_AMBER if result.seized else PORT_MINT).name = "InspectionOutcome"
	var note := "Only exposed units were seized." if result.seized else "You kept all cargo."
	board_text("Documents accepted." if result.choice=="declare" else note,1028,290,464,56,26)
	panel(Rect2(1028,381,464,2),PORT_EDGE)
	encounter_pair("Cargo seized","%d of %d" % [result.seized,trip.cargo_load()+result.seized],418,PORT_CORAL if result.seized else PORT_MINT)
	encounter_pair("Bribe paid","%d CR" % result.bribe,480)
	encounter_pair("Fine charged","%d CR" % result.fine,542,PORT_CORAL if result.fine else PORT_WHITE)
	encounter_pair("Balance",grouped_number(trip.credits)+" CR",604,PORT_GOLD)
	encounter_pair("Heat","%d → %d" % [result.before,trip.heat],666,PORT_CORAL if result.before<trip.heat else PORT_MINT)

# Sprite order follows the FigCraft sheets, independently of catalogue order.
const YARD_HULLS := ["starter","courier","freighter"]
const YARD_MODULES := ["scanner","drive","extension","hidden","defense","licence","crew"]
const YARD_SHIPS := preload("res://content/UI/shipyard_hulls.svg")
const YARD_PARTS := preload("res://content/UI/shipyard_modules.svg")
const YARD_BAY := preload("res://content/UI/shipyard_bay.svg")
const HULL_NOTES := {
	"starter":"Balanced cargo space and fuel use. The standard hull at every port.",
	"courier":"Trades cargo space for lower fuel use and a third module slot.",
	"freighter":"More cargo space and four slots. Each flight costs two extra fuel after rounding."
}

func pixel_art(texture: Texture2D, area: Rect2) -> TextureRect:
	var sprite := TextureRect.new()
	sprite.texture = texture
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(sprite,area)
	return sprite

func yard_sprite(id: String, x: int, y: int, scale_px := 1.0) -> TextureRect:
	var atlas := AtlasTexture.new()
	var hull := id in YARD_HULLS
	var size := Vector2(128,54) if hull else Vector2(36,36)
	var index := YARD_HULLS.find(id) if hull else YARD_MODULES.find(id)
	atlas.atlas = YARD_SHIPS if hull else YARD_PARTS
	atlas.region = Rect2(Vector2(index*size.x,0),size)
	return pixel_art(atlas,Rect2(Vector2(x,y),size*scale_px))

func yard_scene(run, model: String):
	panel(FULL,Color("#06151c"))
	var bay := Rect2(0,112,984,410)
	var view := picture("Ports/%sPreview" % run.ports[run.port].id,bay)
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pixel_art(YARD_BAY,bay)
	yard_sprite(model,108,162,6).name = "HullPreview"
	panel(Rect2(662,131,288,54),Color("#06191ff0"))
	board_text(ROUTE_NAMES[run.port].to_upper()+"  /  SHIPYARD",670,131,272,54,21,PORT_MINT,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel(Rect2(984,112,552,912),PORT_INK)
	panel(Rect2(984,112,2,912),PORT_EDGE)
	port_status(run)
	board_text("FITTED",468,549,92,62,20,PORT_GRAY,true)

func yard_card(run, id: String, selected: bool, action: Callable):
	var hull: bool = id in run.ships
	var i := YARD_HULLS.find(id) if hull else YARD_MODULES.find(id)
	var x := 36+309*i if hull else 36+(i%2)*465
	var y := 640 if hull else 638+floori(i/2.0)*90
	var area := Rect2(x,y,294,286) if hull else Rect2(x,y,448,78)
	var spec: Dictionary = run.ships[id] if hull else run.upgrades[id]
	var status := "%s CR" % grouped_number(spec.price) if spec.price else "Free"
	var color := PORT_GOLD
	if id==run.hull or id in run.modules:
		status = "Current hull" if hull else "Fitted"
		color = PORT_MINT
	elif not hull and run.hull not in spec.hulls:
		status = "Blocked"
		color = PORT_CORAL
	var row := port_action("part_"+id,spec.name+", "+status,area,action)
	row.add_theme_stylebox_override("normal",style(Color("#10373c" if selected else "#0a222c"),
		PORT_MINT if selected else PORT_EDGE,3 if selected else 1))
	row.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,PORT_WHITE,2))
	var tint := PORT_MINT if selected else PORT_WHITE
	if hull:
		var role: String = ["MULTIROLE","LIGHT HAULER","HEAVY HAULER"][i]
		board_text(role,x+20,y+11,255,42,19,PORT_MINT if selected else PORT_GRAY,true)
		yard_sprite(id,x+19,y+56,2)
		board_text(spec.name,x+19,y+166,258,57,30,tint)
		board_text(status,x+20,y+220,252,49,24,color,true)
	else:
		yard_sprite(id,x+19,y+20)
		board_text(spec.name,x+72,y,230,78,24,tint)
		board_text(status,x+305,y,126,78,21,color,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func yard_compare(title: String, before: int, after: int, y: int, lower := false):
	board_text(title,1026,y,244,41,24,PORT_GRAY)
	board_text(str(before),1275,y,67,41,24,PORT_WHITE,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var tint := PORT_MINT if (after<before)==lower else PORT_GOLD
	board_text(str(after),1370,y,124,41,24,PORT_WHITE if before==after else tint,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func yard_pair(title: String, value: String, y: int, tint := PORT_WHITE):
	board_text(title,1026,y,210,43,25,PORT_GRAY)
	board_text(value,1242,y,252,43,25,tint,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func yard_panel(run, order: Dictionary):
	var hull: bool = order.id in run.ships
	var sale: bool = order.id in run.modules
	var spec: Dictionary = run.ships[order.id] if hull else run.upgrades[order.id]
	var tag := "HULL COMPARISON" if hull else ("FITTED MODULE" if sale else "MODULE PREVIEW")
	board_text(tag,1026,140,468,49,21,PORT_MINT,true)
	board_text(spec.name,1025,183,470,71,45).name = "YardSelection"
	var detail: String = HULL_NOTES[order.id] if hull else spec.description
	port_label(detail,Rect2(1026,252,468,111),23,PORT_GRAY,port_body,true).name = "YardDescription"
	panel(Rect2(1026,370,468,2),PORT_EDGE)
	board_text("SHIP SPECS",1026,387,218,43,20,PORT_GRAY,true)
	board_text("NOW",1299,387,74,43,20,PORT_GRAY,true)
	board_text("AFTER",1429,387,79,43,20,PORT_MINT,true)
	yard_compare("Cargo capacity",run.capacity,order.space,433)
	yard_compare("Module slots",run.ships[run.hull].slots,run.ships[order.model].slots,480)
	board_text("FUEL PER JUMP",1026,536,320,43,20,PORT_GRAY,true)
	for i in 3:
		yard_compare(["Same zone","Adjacent zone","Two zones"][i],run.burn(i,run.hull,run.modules),
			run.burn(i,order.model,order.fitted),580+41*i,true)
	panel(Rect2(1026,724,468,2),PORT_EDGE)
	if hull:
		yard_pair("Hull price",grouped_number(order.cost)+" CR",740)
		yard_pair("Trade-in credit","+ "+grouped_number(order.refund)+" CR",784,PORT_MINT)
	else:
		yard_pair("Resale value" if sale else "Module price",grouped_number(order.refund if sale else order.cost)+" CR",
			740,PORT_MINT if sale else PORT_WHITE)
		var slots: int = run.ships[order.model].slots
		yard_pair("Slots after","%d / %d" % [order.fitted.size(),slots],784,PORT_CORAL if order.fitted.size()>slots else PORT_WHITE)
	yard_pair("Balance after",grouped_number(order.balance)+" CR",828,PORT_CORAL if order.balance<0 else PORT_GOLD)
	if not order.reason.is_empty() and order.id!=run.hull:
		board_text(order.reason,1026,870,468,43,22,PORT_CORAL).name = "YardWarning"
	elif order.reserve:
		board_text("Refuel reserve  %d CR" % order.reserve,1026,870,468,43,22,PORT_GOLD)
	var payback := "Resale returns part of the purchase price."
	if order.cost>order.refund:
		payback = "Cost equals %d profitable circuits at %d CR each." % [
			ceili(float(order.cost-order.refund)/run.CIRCUIT_INCOME),run.CIRCUIT_INCOME]
	if order.id=="drive" and order.cost:
		var saved: int = run.burn(1,run.hull,run.modules)-run.burn(1,order.model,order.fitted)
		payback = "Save %d fuel per adjacent jump. Break even in %d jumps." % [
			saved,ceili(float(order.cost)/(saved*run.fuel_price()))]
	if order.id=="licence" and order.cost:
		payback = "Break even after %d avoided permits." % ceili(float(order.cost)/run.PERMIT_COST)
	if order.id=="scanner" and order.cost:
		payback = "Pays back after %d remote reports at %d CR each." % [
			ceili(float(order.cost)/run.rules["report cost"]),run.rules["report cost"]]
	if hull:
		board_text("Compatible modules transfer with your ship.",39,937,908,40,23,PORT_GRAY)
		if order.id!=run.hull:
			board_text(payback,39,973,908,38,21,PORT_GRAY)
	else:
		port_label("Select a fitted module to sell it." if sale else payback,Rect2(504,903,445,90),21,PORT_GRAY,port_body,true)

func yard_receipt(run, receipt: Dictionary, feedback: String):
	var hull: bool = receipt.id in run.ships
	var spec: Dictionary = run.ships[receipt.id] if hull else run.upgrades[receipt.id]
	var title := "Hull exchanged" if hull else ("Module sold" if receipt.refund else "Module installed")
	board_popup("SHIPYARD RECEIPT",title)
	board_text(spec.name,343,354,845,65,36)
	board_pair("Ship",run.ships[run.hull].name,460)
	var delta: int = receipt.refund-receipt.cost
	board_pair("Credit change",("− " if delta<0 else "+ ")+grouped_number(absi(delta))+" CR",528)
	board_pair("Balance",grouped_number(run.credits)+" CR",596,PORT_GOLD)
	board_text(feedback,343,669,850,53,23,PORT_CORAL)

const BROKER_ART := preload("res://content/UI/brokers.svg")
const BROKER_BACKDROP := preload("res://content/UI/broker_backdrop.svg")
const BROKER_PORTS := ["luna","titan","kuiper"]
const BROKER_ROWS := 5
const BROKER_LILAC := Color("#caa1ff")
const BROKER_PANEL := Color("#10192b")
const BROKER_EDGE := Color("#36425b")
const BROKER_GRAY := Color("#bbc3d8")

func broker_button(id: String, title: String, area: Rect2, action: Callable, enabled := true, fill := Color.TRANSPARENT, pt := 24) -> Button:
	var row := trade_button(id,title,area,action,enabled,fill,pt)
	if fill.a==0:
		row.add_theme_stylebox_override("normal",style(Color("#1a2540"),Color("#485876"),2))
		row.add_theme_stylebox_override("hover",style(Color("#302341"),BROKER_LILAC,2))
		row.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,BROKER_LILAC,3))
	row.add_theme_stylebox_override("disabled",style(Color("#151e32"),BROKER_EDGE,1))
	return row

func broker_scene(run):
	var p: Dictionary = run.ports[run.port]
	panel(FULL,Color("#091422"))
	port_status(run)
	var banner := Rect2(0,112,984,304)
	picture("Ports/%sPreview" % p.id,banner).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pixel_art(BROKER_BACKDROP,banner)
	var portrait := AtlasTexture.new()
	portrait.atlas = BROKER_ART
	portrait.region = Rect2(BROKER_PORTS.find(p.id)*118,0,118,76)
	pixel_art(portrait,Rect2(491,112,472,304)).name = "BrokerPortrait"
	board_text(p.name.to_upper(),46,151,480,52,24,BROKER_LILAC,true)
	port_label("BLACK MARKET",Rect2(42,192,450,132),98,PORT_WHITE,port_title)
	board_text("Private broker",47,327,208,54,28,BROKER_GRAY)
	panel(Rect2(269,350,8,8),BROKER_LILAC)
	board_text("%d%% commission" % run.COMMISSION,299,327,249,54,28,BROKER_GRAY)
	panel(Rect2(0,414,984,2),BROKER_EDGE)
	panel(Rect2(984,112,552,912),BROKER_PANEL)
	panel(Rect2(984,112,2,912),BROKER_EDGE)
	for col in [["CARGO",46],["HELD",403],["WANTED",518],["RATE",674],["NET / UNIT",791]]:
		board_text(col[0],col[1],427,150,48,20,BROKER_GRAY,true)
	panel(Rect2(40,483,901,2),BROKER_EDGE)
	board_text("BROKER OFFER",1027,140,460,52,22,BROKER_LILAC,true)

func broker_row(run, id: String, y: int, selected: bool, action: Callable):
	var demand: int = run.broker_demand(id)
	var rate: int = run.broker_rate(id)
	var net := grouped_number(run.broker_quote(id,1).net)+" CR" if demand else "No bid"
	var name_text: String = run.items[id].name
	var row := port_action("deal_"+id,"%s, held %d, wanted %d, net %s per unit" % [name_text,run.cargo[id],demand,net],
		Rect2(28,y,927,75),action)
	row.add_theme_stylebox_override("hover",style(Color("#302341"),BROKER_LILAC,2))
	row.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,BROKER_LILAC,2))
	if selected:
		row.add_theme_stylebox_override("normal",style(Color("#302341"),BROKER_EDGE,0))
		panel(Rect2(28,y,6,75),BROKER_LILAC)
	else:
		panel(Rect2(43,y+75,891,2),BROKER_EDGE)
	commodity_icon(id,52,y+16,42)
	board_text(name_text,116,y,280,75,28,BROKER_LILAC if selected else (PORT_WHITE if demand else PORT_GRAY))
	board_text(str(run.cargo[id]),422,y,87,75,26,PORT_WHITE,true)
	board_text(str(demand),552,y,82,75,26,PORT_WHITE if demand else PORT_CORAL,true).name = "Wanted_"+id
	board_text("%d%%" % rate,670,y,104,75,25,PORT_CORAL if rate==run.PREMIUM_RATE else PORT_GRAY,true)
	var price := board_text(net,782,y,137,75,23,PORT_GOLD if demand else PORT_CORAL,true)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	price.name = "Net_"+id

func broker_pair(title: String, value: String, y: int, tint := PORT_WHITE) -> Label:
	board_text(title,1027,y,235,45,24,BROKER_GRAY)
	var label := board_text(value,1266,y,226,45,24,tint,true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return label

func broker_offer(run, id: String, order: Dictionary):
	if id.is_empty():
		board_text("Your hold is empty.",46,540,870,60,31)
		board_text("Return to port to continue your voyage.",46,605,870,48,24,BROKER_GRAY)
		board_text("No cargo aboard",1026,195,465,70,42)
		broker_pair("Balance",grouped_number(run.credits)+" CR",366,PORT_GOLD)
		broker_pair("Heat",str(run.heat),425,PORT_CORAL)
		broker_pair("Reputation","%+d" % run.reputation,484)
		return
	board_text(run.items[id].name,1024,180,470,80,47).name = "BrokerSelection"
	var status := "Legal to sell"
	var sale: String = run.law(run.port,id,"sale")
	if sale=="prohibited":
		status = "Sale banned"
	elif sale=="restricted":
		status = "Sale permit required"
	elif run.law(run.port,id,"import")=="restricted":
		status = "Import permit required"
	board_text("%s   ·   %d%% of local price" % [status,run.broker_rate(id)],1027,254,465,53,23,
		PORT_CORAL if sale=="prohibited" else BROKER_GRAY)
	panel(Rect2(1027,322,465,2),BROKER_EDGE)
	var limit: int = run.broker_limit(id)
	broker_pair("QUANTITY","Max %d" % limit if limit else "Demand exhausted",340,PORT_WHITE if limit else PORT_CORAL)
	board_text(str(order.get("qty",0)),1103,401,131,64,34,PORT_WHITE,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var fee: int = order.get("fee",0)
	var heat: int = order.get("heat",run.heat)
	broker_pair("Gross offer",grouped_number(order.get("net",0)+fee)+" CR",491)
	broker_pair("Commission (%d%%)" % run.COMMISSION,"− "+grouped_number(fee)+" CR",540,PORT_CORAL)
	broker_pair("Balance after",grouped_number(order.get("balance",run.credits))+" CR",589,PORT_GOLD).name = "BrokerBalance"
	panel(Rect2(1027,658,465,2),BROKER_EDGE)
	broker_pair("Heat","%d → %d" % [run.heat,heat],677,PORT_CORAL).name = "BrokerHeat"
	for i in 25:
		var x := 1028+18.6*i
		panel(Rect2(x,739,15,14),Color("#303a50"))
		for level in [heat,run.heat]:
			var width := 3.75*clampi(level-i*4,0,4)
			if width>0:
				panel(Rect2(x,739,width,14),PORT_CORAL if level==run.heat else PORT_GOLD)
	broker_pair("Reputation","%+d → %+d" % [run.reputation,order.get("reputation",run.reputation)],774,
		PORT_CORAL if limit else PORT_WHITE).name = "BrokerRep"
	var hint := "Higher heat increases inspection risk." if limit else "Demand recovers by one unit per jump."
	board_text(hint,1027,831,465,53,23,BROKER_GRAY)

func broker_terms(run):
	board_popup(ROUTE_NAMES[run.port].to_upper()+"   /   BLACK MARKET","Broker terms",true)
	board_pair("Banned for sale here","%d%% of local price" % run.PREMIUM_RATE,344,PORT_CORAL)
	board_pair("All other goods","%d%% of local price" % run.STANDARD_RATE,398)
	board_pair("Commission","%d%% per unit" % run.COMMISSION,452,PORT_GOLD)
	panel(Rect2(343,522,848,2),BROKER_EDGE)
	board_text("Heat rises by %d per sale. Reputation falls by %d per unit." % [run.BROKER_HEAT,run.BROKER_REP_COST],343,539,848,52,26)
	board_text("Each broker buys up to %d units per good. Demand recovers by one per jump." % run.BROKER_LIMIT,343,603,848,47,24,BROKER_GRAY)
	board_text("Commission rounds down separately for each unit.",343,651,848,47,24,BROKER_GRAY)

func broker_review(run, order: Dictionary, sold: bool, feedback: String):
	board_popup("SALE COMPLETE" if sold else "REVIEW ILLICIT SALE","%d × %s" % [order.qty,run.items[order.id].name],true)
	commodity_icon(order.id,1129,240,42)
	board_pair("Gross offer","%d × %s CR" % [order.qty,grouped_number(order.unit)],338)
	board_pair("Broker commission","− "+grouped_number(order.fee)+" CR",392,PORT_CORAL)
	board_pair("Net received" if sold else "You receive",grouped_number(order.net)+" CR",446,PORT_GOLD)
	panel(Rect2(343,516,848,2),BROKER_EDGE)
	board_pair("Balance after",grouped_number(order.balance)+" CR",526)
	board_pair("Heat",str(order.heat) if sold else "%d → %d" % [run.heat,order.heat],582,PORT_CORAL)
	board_pair("Reputation","%+d" % order.reputation if sold else "%+d → %+d" % [run.reputation,order.reputation],638,PORT_CORAL)
	if not feedback.is_empty():
		board_text(feedback,343,694,848,46,23,PORT_CORAL)
