extends Node3D
## STANDARD ISSUE v0.3 - 3D open-world small-town tycoon (Schedule I-like mechanics,
## original town/art). Everything is built procedurally in this script:
## large multi-district town, enterable businesses/houses, science-based
## growing/drying/mixing, phone orders, police heat, fronts, dealer, save/load.
## Crafting steps are abstract game actions only - no real-world instructions.

const WORLD := 450.0            # playable town is 900 x 900 metres
const DAY_SECONDS := 1440.0     # 24 real minutes per game day (1 game hour = 60s)
const SAVE_PATH := "user://standard_issue_save.json"
const START_POS := Vector3(-330, 1.2, 354)

# ---------------------------------------------------------------- data tables
const STRAINS := {
	"Palmetto Purple": {"seed_price": 10, "base_price": 38, "yield": 4, "cycle": 200.0, "potency": 0.8, "hardy": 0.8,
		"temp": [20.0, 28.0], "hum": [40.0, 60.0], "ph": [6.0, 6.8], "color": Color(0.55, 0.3, 0.8),
		"desc": "Hardy local favourite. Forgiving, decent yield, mellow calming effect."},
	"Sunshine Haze": {"seed_price": 16, "base_price": 55, "yield": 3, "cycle": 260.0, "potency": 1.0, "hardy": 0.5,
		"temp": [22.0, 30.0], "hum": [35.0, 50.0], "ph": [5.8, 6.5], "color": Color(0.95, 0.8, 0.25),
		"desc": "Bright and uplifting. Loves warmth and dry air, sulks if overwatered."},
	"Swamp Gas": {"seed_price": 22, "base_price": 72, "yield": 5, "cycle": 300.0, "potency": 1.25, "hardy": 0.35,
		"temp": [21.0, 27.0], "hum": [45.0, 65.0], "ph": [6.2, 7.0], "color": Color(0.3, 0.75, 0.35),
		"desc": "Heavy hitter, big yield, fussy genetics. Punishes sloppy conditions."},
	"Mango Mirage": {"seed_price": 30, "base_price": 95, "yield": 3, "cycle": 340.0, "potency": 1.5, "hardy": 0.3,
		"temp": [23.0, 29.0], "hum": [40.0, 55.0], "ph": [5.9, 6.6], "color": Color(0.98, 0.55, 0.2),
		"desc": "Premium fruity genetics. Slow, delicate, customers pay silly money."},
}
# Mixing ingredients: plausible real-world effect science, abstract game step.
const INGREDIENTS := {
	"Energy Soda": {"price": 4, "effect": "Energising", "mult": 1.25, "why": "Caffeine blocks adenosine receptors, so the blend feels alert and buzzy instead of sleepy."},
	"Banana": {"price": 3, "effect": "Giggly", "mult": 1.15, "why": "Sweet esters and potassium-rich fruit sugars give a mellow, giggly, snack-happy profile."},
	"Chili Pepper": {"price": 3, "effect": "Spicy Rush", "mult": 1.2, "why": "Capsaicin triggers heat/pain receptors and an endorphin response - a warm rush, easy to overdo."},
	"Donut": {"price": 4, "effect": "Munchies", "mult": 1.15, "why": "Sugar and fat spike appetite signals; customers get hungry, happy and generous."},
	"Mint Leaves": {"price": 3, "effect": "Cooling", "mult": 1.18, "why": "Menthol activates cold receptors (TRPM8), giving a clean cooling sensation."},
	"Lavender": {"price": 5, "effect": "Calming", "mult": 1.22, "why": "Linalool aroma is associated with relaxation and lower arousal - a wind-down blend."},
	"Citrus Peel": {"price": 3, "effect": "Bright", "mult": 1.18, "why": "Limonene terpenes smell bright and uplifting; aroma strongly shapes perceived effect."},
	"Chocolate": {"price": 5, "effect": "Euphoric", "mult": 1.28, "why": "Theobromine plus sugar: mild stimulation and reward-pathway warmth."},
}
# Supply catalogue: id -> name/price/description. Stores stock subsets at own prices.
const ITEMS := {
	"soil": {"name": "Bag of Soil", "price": 6, "desc": "One bag per planting. Good soil buffers pH and holds moisture."},
	"pot": {"name": "Grow Pot", "price": 25, "desc": "Adds a growing pot to your current grow room."},
	"baggies": {"name": "Pack of Baggies (x10)", "price": 8, "desc": "Packaging for 10 units of cured product."},
	"nutrients": {"name": "Nutrient Bottle", "price": 12, "desc": "N-P-K feed. Veg wants nitrogen, flower wants phosphorus/potassium."},
	"ph_kit": {"name": "pH Adjustment Kit", "price": 14, "desc": "Raise or lower soil pH toward the strain's ideal band."},
	"drying_rack": {"name": "Drying Rack", "price": 120, "desc": "Dry a whole harvest at controlled temperature/humidity."},
	"grow_light": {"name": "LED Grow Light", "price": 250, "desc": "Full-spectrum LED: better light intensity, faster/healthier growth."},
	"shelf": {"name": "Storage Shelf", "price": 90, "desc": "Organised storage. +20% sale prices from tidy stock (quality signal)."},
	"safe": {"name": "Floor Safe", "price": 300, "desc": "Police can only seize half your pocket cash if you own a safe."},
	"food": {"name": "Hot Meal", "price": 9, "desc": "Restores stamina fully. Eat from hotbar."},
	"drink": {"name": "Energy Drink", "price": 5, "desc": "Caffeine: +stamina and a short speed buzz."},
	"skateboard": {"name": "Skateboard", "price": 150, "desc": "Fast traversal. Toggle from hotbar. Schedule-I-style cruising."},
	"valuable": {"name": "Pawnable Valuable", "price": 60, "desc": "Sell at the pawn shop."},
	"flour": {"name": "Flour", "price": 4, "desc": "Baking base. Gluten structure holds edibles together."},
	"sugar": {"name": "Sugar", "price": 4, "desc": "Sweetness, browning (Maillard), candy structure."},
	"cocoa": {"name": "Cocoa", "price": 6, "desc": "Brownies and chocolate drinks."},
	"lemon": {"name": "Lemons", "price": 4, "desc": "Acid brightens flavour and balances sweetness."},
	"coffee": {"name": "Coffee Beans", "price": 9, "desc": "Caffeine. Coffee bags are legit front goods too."},
	"carrier_oil": {"name": "Carrier Oil", "price": 8, "desc": "Fat carries fat-soluble compounds for oils/balms."},
	"wax": {"name": "Beeswax", "price": 7, "desc": "Candles and balm structure."},
	"soap_base": {"name": "Soap Base", "price": 6, "desc": "Melt-and-pour legit soap."},
	"bait": {"name": "Worm Bait", "price": 5, "desc": "Fishing bait - legit marina goods."},
	"pet_food": {"name": "Pet Food", "price": 7, "desc": "Tame and feed pets. Dogs, cats, raccoons approve."},
	"pet_med": {"name": "Pet Medicine", "price": 28, "desc": "Heal an injured pet. Vet at pharmacy also helps."},
	"raw_meat": {"name": "Raw Meat", "price": 9, "desc": "Hunted meat. Cook it at a campfire/kitchen. Raw = risky."},
	"cooked_meat": {"name": "Cooked Meat", "price": 16, "desc": "Grilled meat/fish. Health + stamina."},
	"hide": {"name": "Animal Hide", "price": 24, "desc": "Sell at pawn/chop shop."},
	"feathers": {"name": "Feathers", "price": 7, "desc": "Sell at pawn. Pillows, flies, fashion."},
	"scales": {"name": "Scales", "price": 13, "desc": "Gator/croc/iguana scales. Sell at pawn/marina."},
	"trophy": {"name": "Trophy Part", "price": 220, "desc": "Shark jaw, antlers, golden tooth. Marina/pawn pays big."},
	"rod_basic": {"name": "Basic Fishing Rod", "price": 65, "desc": "Fish dock/pond/river. Upgrade at marina."},
	"rod_pro": {"name": "Pro Fishing Rod", "price": 220, "desc": "Better bite rate, bigger fish, less tension."},
	"rod_deep": {"name": "Deep-Sea Rod", "price": 550, "desc": "Tarpon, mahi, shark fights. Isla Verde grade."},
	"bait_shrimp": {"name": "Shrimp Bait", "price": 8, "desc": "Redfish and trout love shrimp."},
	"bait_lure": {"name": "Shiny Lure", "price": 18, "desc": "Reusable lure. Bass and mahi strike it."},
	"bait_live": {"name": "Live Bait", "price": 12, "desc": "Snook, tarpon, gar. Premium temptation."},
	"cooler": {"name": "Big Fish Cooler", "price": 90, "desc": "Cooler capacity 8 -> 16 fish."},
	"lockpick": {"name": "Bobby Pins / Lockpicks", "price": 6, "desc": "Fallout-style lockpicking consumable. Safes, doors, deposit boxes."},
	"scrap": {"name": "Scrap Metal", "price": 4, "desc": "Craft lockpicks at workshop (2 scrap = 3 pins)."},
	"flipper": {"name": "Flipper-Style Gadget", "price": 180, "desc": "Beeps near hidden secrets. Totally not suspicious."},
	"duct_tape": {"name": "Duct Tape", "price": 5, "desc": "Fixes everything. Junk component."},
	"battery": {"name": "Battery", "price": 9, "desc": "Junk component. Traps, gadgets."},
	"circuit": {"name": "Circuit Board", "price": 16, "desc": "Junk component. Flipper food."},
	"gear": {"name": "Gear", "price": 8, "desc": "Junk component."},
	"screw": {"name": "Screws", "price": 2, "desc": "Junk component."},
	"can": {"name": "Tin Can", "price": 2, "desc": "Junk. Raccoons value it more."},
	"jewellery": {"name": "Jewellery (stolen?)", "price": 85, "desc": "Fence at pawn/chop shop."},
	"stolen_phone": {"name": "Phone (not yours)", "price": 60, "desc": "Fence at pawn."},
	"wallet": {"name": "Wallet", "price": 25, "desc": "Cash inside, conscience optional."},
	"backpack": {"name": "Big Backpack", "price": 140, "desc": "Carry capacity 60 -> 120 kg."},
	"precursor_a": {"name": "Abstract Precursor A", "price": 90, "desc": "Fictional lab ingredient. Game abstraction only."},
	"precursor_b": {"name": "Abstract Precursor B", "price": 90, "desc": "Fictional lab ingredient. Game abstraction only."},
}
const RANKS := [[0, "Street Rat"], [8, "Hustler"], [20, "Dealer"], [40, "Supplier"], [75, "Distributor"], [130, "Kingpin"]]
# 18 named customers: name, home position, favourite strain, budget, unlocked at start?
const CUSTOMER_DEFS := [
	["Darlene", -300, 210, "Palmetto Purple", 1, true], ["Big Ron", -210, 330, "Swamp Gas", 2, true],
	["Kayla", -120, 240, "Sunshine Haze", 1, true], ["Marcus", -60, 90, "Palmetto Purple", 2, true],
	["Priya", 40, -60, "Mango Mirage", 3, true], ["Old Gus", -350, 120, "Palmetto Purple", 1, true],
	["Tanya", -260, -240, "Sunshine Haze", 2, false], ["Devon", -140, -330, "Swamp Gas", 2, false],
	["Mrs. Alvarez", -40, -210, "Mango Mirage", 3, false], ["Chad", 90, -320, "Sunshine Haze", 2, false],
	["Beatrice", 210, -120, "Palmetto Purple", 1, false], ["Hank", 300, 240, "Swamp Gas", 2, false],
	["Lucia", 180, 330, "Mango Mirage", 3, false], ["Tiny Tim", 60, 210, "Palmetto Purple", 1, false],
	["Sasha", -90, -90, "Mango Mirage", 3, false], ["Earl", -380, -120, "Swamp Gas", 1, false],
	["Nina", 330, -300, "Sunshine Haze", 2, false], ["Coach Pete", -200, -60, "Palmetto Purple", 2, false],
]

# ---------------------------------------------------------------- game state
var cash := 120
var bank := 0
var reputation := 0
var heat := 0.0
var wanted := 0
var day := 1
var time_hours := 8.0
var stamina := 100.0
var seeds := {}            # strain -> count
var ingredients := {}      # ingredient -> count
var items := {}            # item id -> count
var batches := []          # {name, qty, quality, moisture, state: raw|drying|curing|cured, timer, effects[], value}
var bagged := {}           # product -> {qty, quality, price, effects[], value}
var orders := []           # {id, customer, product, qty, price, deadline_h, state, spot}
var messages := []         # strings for phone
var customers := []        # dicts with node etc.
var owned := {}            # property/business id -> true
var wash_pool := {}        # business id -> cash being washed
var legit_pool := {}       # business id -> accrued legit income
var dealer := {"recruited": false, "stock": 0, "cash": 0, "product": "", "timer": 0.0}
var upgrades := {"grow_light": false, "shelf": false, "safe": false, "drying_rack": false}
var env := {"temp": 24.0, "humidity": 50.0, "light_hours": 18.0, "spectrum": "Veg"}  # grow-room environment
var dry_env := {"temp": 20.0, "humidity": 55.0, "airflow": 1}  # 0 low 1 med 2 high
var selected_seed := "Palmetto Purple"
var skating := false
var sneaking := false
var started := false
var paused_game := false
var rng := RandomNumberGenerator.new()
var order_seq := 0
var order_timer := 20.0
var save_timer := 30.0
var district_name := ""
var objective_pos := Vector3.ZERO
var has_objective := false
var objective_text := "Grow your first crop in the motel room - then buy a better light + fan at Palmetto Grow Supply"
var counts := {"buildings": 0, "houses": 0, "trees": 0, "lights": 0, "interiors": 0, "npcs": 0}

# ---------------------------------------------------------------- nodes
var player: CharacterBody3D
var head: Node3D
var camera: Camera3D
var sun: DirectionalLight3D
var world_env: WorldEnvironment
var colliders: StaticBody3D
# v0.3.3 animal/NPC steering obstacles, registered from _add_collider()
var obstacles := []        # {pos:Vector3, half:Vector2, rot:float, top:float, bottom:float}
var obstacle_grid := {}    # Vector2i cell (40m) -> Array of obstacle indices
var mats := {}
var interactables := []    # {pos, radius, id, data}
var businesses := []       # dicts: id,name,pos,district,open,close,keeper,stock{},prices{},kind,interior_pos
var cops := []
var peds := []
var pots := []             # {pos, room, strain, growth, moisture, n,p,k, ph, health, quality, maturity, node, plant_node}
var pot_rooms := {}        # room id -> Array of pot indices
var marker: MeshInstance3D
var yaw := 0.0
var pitch := 0.0
var vel_y := 0.0
var joy_vec := Vector2.ZERO
var joy_touch := -1
var look_touch := -1
var look_last := Vector2.ZERO
var current_interact := {}
var toast_timer := 0.0
var district_timer := 0.0
var tick_timer := 0.0

# UI refs
var ui: CanvasLayer
var hud_cash: Label
var hud_time: Label
var hud_heat: Label
var hud_objective: Label
var hud_prompt: Label
var hud_toast: Label
var hud_district: Label
var hud_stamina: ProgressBar
var btn_interact: Button
var btn_sneak: Button
var hotbar_box: HBoxContainer
var start_panel: PanelContainer
var pause_panel: PanelContainer
var phone_panel: PanelContainer
var phone_content: VBoxContainer
var phone_scroll: ScrollContainer
var phone_audio_anchor: Label
var phone_title: Label
var menu_panel: PanelContainer
var menu_box: VBoxContainer
var minimap: Control
var compass: Control
var joy_base: Control
var joy_knob: Control
var phone_tab := "Messages"
var phone_close_btn: Button
# v0.3.2 responsive UI: panels refit to viewport, HUD hidden behind menus
var responsive_panels := []  # {panel, frac:Vector4, off:Vector4, max_w, max_h}
var hud_controls := []
var hud_status_box: Panel
var hud_cross: Label
var _last_vp_size := Vector2.ZERO
# interactive map state (v0.3.1)
var map_filters := {"businesses": true, "customers": true, "properties": true, "vehicles": false, "secrets": true, "territory": false, "animals": false}
var map_center := Vector2.ZERO
var map_scale := 0.0  # px per metre, 0 = fit on first open
var map_selected := {}
var waypoint_active := false
var waypoint_pos := Vector3.ZERO
var waypoint_name := ""
var full_map_control: Control

class MapControl:
	extends Control
	var game = null
	var full := false
	var _touches := {}
	var _press_pos := Vector2.ZERO
	var _press_msec := 0
	var _moved := 0.0
	var _pinch_dist := 0.0
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		clip_contents = true
	func _gui_input(event: InputEvent) -> void:
		if game == null:
			return
		if not full:
			# minimap tap opens the full interactive map
			if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.device != -2):
				game._open_full_map()
				accept_event()
			return
		if event is InputEventScreenTouch:
			var t := event as InputEventScreenTouch
			if t.pressed:
				_touches[t.index] = t.position
				if _touches.size() == 1:
					_press_pos = t.position; _press_msec = Time.get_ticks_msec(); _moved = 0.0
				elif _touches.size() == 2:
					var pts := _touches.values()
					_pinch_dist = (pts[0] as Vector2).distance_to(pts[1])
			else:
				var was_single := _touches.size() == 1
				_touches.erase(t.index)
				if was_single and _moved < 18.0 and Time.get_ticks_msec() - _press_msec < 450:
					game._map_tap(_m2w(t.position))
			accept_event()
		elif event is InputEventScreenDrag:
			var d := event as InputEventScreenDrag
			var before := _touches.duplicate()
			_touches[d.index] = d.position
			if _touches.size() >= 2 and before.size() >= 2:
				var pts := _touches.values()
				var nd: float = (pts[0] as Vector2).distance_to(pts[1])
				if _pinch_dist > 8.0:
					_zoom_at((pts[0] as Vector2 + pts[1] as Vector2) * 0.5, nd / _pinch_dist)
				_pinch_dist = nd
				_moved += 40.0
			elif _touches.size() == 1:
				_moved += d.relative.length()
				game.map_center -= d.relative / game.map_scale
				game._clamp_map_center()
				queue_redraw()
			accept_event()
		elif event is InputEventMagnifyGesture:
			_zoom_at(event.position, event.factor)
			accept_event()
		elif event is InputEventPanGesture:
			game.map_center += event.delta * 6.0 / game.map_scale
			game._clamp_map_center(); queue_redraw()
			accept_event()
		elif event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.device == -2:
				return  # emulated from touch; touch path already handled it
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
				_zoom_at(mb.position, 1.15)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
				_zoom_at(mb.position, 1.0 / 1.15)
			elif mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					_press_pos = mb.position; _press_msec = Time.get_ticks_msec(); _moved = 0.0
				elif _moved < 18.0 and Time.get_ticks_msec() - _press_msec < 450:
					game._map_tap(_m2w(mb.position))
			accept_event()
		elif event is InputEventMouseMotion:
			var mm := event as InputEventMouseMotion
			if mm.device == -2:
				return
			if mm.button_mask & MOUSE_BUTTON_MASK_LEFT:
				_moved += mm.relative.length()
				game.map_center -= mm.relative / game.map_scale
				game._clamp_map_center(); queue_redraw()
				accept_event()
	func _zoom_at(screen_pos: Vector2, factor: float) -> void:
		var before := _m2w(screen_pos)
		game.map_scale = clampf(game.map_scale * factor, 0.25, 6.0)
		var after := _m2w(screen_pos)
		game.map_center += before - after
		game._clamp_map_center()
		queue_redraw()
	func _m2w(px: Vector2) -> Vector2:
		return game.map_center + (px - size * 0.5) / game.map_scale
	func _draw() -> void:
		if game == null:
			return
		if full:
			_draw_full()
			return
		# Circular minimap (CoD-style): centred on player, 380m across, north-up.
		var c := size * 0.5
		var rad := minf(size.x, size.y) * 0.5 - 3.0
		var span := 380.0
		var centre := Vector2.ZERO
		if game.player:
			centre = Vector2(game.player.global_position.x, game.player.global_position.z)
		draw_circle(c, rad, Color(0.07, 0.12, 0.1, 0.88))
		var zones := [
			[Rect2(-450, 150, 300, 300), Color(0.45, 0.3, 0.18)],
			[Rect2(-150, -150, 300, 300), Color(0.35, 0.35, 0.45)],
			[Rect2(-450, -450, 600, 300), Color(0.2, 0.4, 0.2)],
			[Rect2(150, 150, 230, 300), Color(0.4, 0.32, 0.22)],
			[Rect2(150, -450, 230, 300), Color(0.15, 0.5, 0.25)],
			[Rect2(380, -450, 70, 900), Color(0.15, 0.35, 0.7)],
			[Rect2(285, -460, 113, 295), Color(0.12, 0.34, 0.2)],
		]
		var cells := 26
		var cell := rad * 2.0 / float(cells)
		for ix in range(cells):
			for iy in range(cells):
				var p := c - Vector2(rad, rad) + Vector2((ix + 0.5) * cell, (iy + 0.5) * cell)
				if p.distance_to(c) > rad - cell * 0.35:
					continue
				var w := centre + (p - c) / (rad * 2.0) * span
				var col := Color(0.16, 0.3, 0.18, 0.9)
				for z in zones:
					if (z[0] as Rect2).has_point(w):
						col = z[1]
				draw_rect(Rect2(p - Vector2(cell, cell) * 0.52, Vector2(cell, cell) * 1.04), Color(col, 0.82))
		for i in range(-5, 6):
			var gx := c.x + (float(i * 100) - centre.x) / span * rad * 2.0
			if absf(gx - c.x) < rad:
				var dy := sqrt(maxf(0.0, rad * rad - (gx - c.x) * (gx - c.x)))
				draw_line(Vector2(gx, c.y - dy), Vector2(gx, c.y + dy), Color(0, 0, 0, 0.3), 2.0)
			var gy := c.y + (float(i * 100) - centre.y) / span * rad * 2.0
			if absf(gy - c.y) < rad:
				var dx := sqrt(maxf(0.0, rad * rad - (gy - c.y) * (gy - c.y)))
				draw_line(Vector2(c.x - dx, gy), Vector2(c.x + dx, gy), Color(0, 0, 0, 0.3), 2.0)
		for b in game.businesses:
			var bp := c + (Vector2(b.pos.x, b.pos.z) - centre) / span * rad * 2.0
			if bp.distance_to(c) < rad - 6.0:
				draw_circle(bp, 3.5, Color(1, 0.85, 0.2))
		for cu in game.customers:
			if cu.unlocked:
				var cp := c + (Vector2(cu.pos.x, cu.pos.z) - centre) / span * rad * 2.0
				if cp.distance_to(c) < rad - 6.0:
					draw_circle(cp, 3.0, Color(0.4, 1, 0.5))
		if game.has_objective:
			var op := c + (Vector2(game.objective_pos.x, game.objective_pos.z) - centre) / span * rad * 2.0
			op = _clip_circle(op, c, rad - 11.0)
			draw_circle(op, 6.0, Color(1, 0.3, 0.25))
			draw_arc(op, 9.0, 0, TAU, 24, Color.WHITE, 2.0)
		if game.waypoint_active:
			var wp := c + (Vector2(game.waypoint_pos.x, game.waypoint_pos.z) - centre) / span * rad * 2.0
			wp = _clip_circle(wp, c, rad - 11.0)
			draw_colored_polygon(PackedVector2Array([wp + Vector2(0, -9), wp + Vector2(7, 0), wp + Vector2(0, 9), wp + Vector2(-7, 0)]), Color(1, 0.3, 0.95))
			draw_arc(wp, 11.0, 0, TAU, 24, Color.WHITE, 1.8)
		if game.player:
			var fwd := Vector2(-sin(game.yaw), -cos(game.yaw))
			var side := Vector2(-fwd.y, fwd.x)
			draw_colored_polygon(PackedVector2Array([c + fwd * 13.0, c - fwd * 8.0 + side * 7.0, c - fwd * 8.0 - side * 7.0]), Color(1, 0.72, 0.25))
			draw_arc(c, 16.0, 0, TAU, 28, Color(1, 1, 1, 0.55), 1.6)
		draw_arc(c, rad, 0, TAU, 64, Color(1, 1, 1, 0.85), 2.6)
		draw_arc(c, rad - 4.0, 0, TAU, 64, Color(0, 0, 0, 0.45), 1.4)
		draw_string(get_theme_default_font(), c + Vector2(-6, -rad + 20), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
	func _clip_circle(p: Vector2, c: Vector2, rad: float) -> Vector2:
		var off := p - c
		if off.length() > rad:
			return c + off.normalized() * rad
		return p
	func _draw_full() -> void:
		if game.map_scale <= 0.0:
			game.map_scale = minf(size.x, size.y) / 980.0
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.14, 0.1, 0.95))
		var zones := [
			[Rect2(-450, 150, 300, 300), Color(0.45, 0.3, 0.18), "MOTEL ROW"],
			[Rect2(-150, -150, 300, 300), Color(0.35, 0.35, 0.45), "DOWNTOWN"],
			[Rect2(-450, -450, 600, 300), Color(0.2, 0.4, 0.2), "SUBURBS"],
			[Rect2(150, 150, 230, 300), Color(0.4, 0.32, 0.22), "INDUSTRIAL"],
			[Rect2(150, -450, 230, 300), Color(0.15, 0.5, 0.25), "PARK"],
			[Rect2(380, -450, 70, 900), Color(0.15, 0.35, 0.7), "RIVER"],
			[Rect2(285, -460, 113, 295), Color(0.12, 0.34, 0.2), "SWAMP"],
		]
		for z in zones:
			var wr: Rect2 = z[0]
			var p1 := _w2m(wr.position)
			var p2 := _w2m(wr.position + wr.size)
			draw_rect(Rect2(p1, p2 - p1), z[1])
		# faction territory overlay
		if game.map_filters.get("territory", false):
			var terr := [[Rect2(-450, -450, 450, 900), Color(0.3, 0.9, 0.4, 0.20), "PALMETTO CREW"],
				[Rect2(150, -450, 300, 900), Color(0.95, 0.45, 0.2, 0.20), "IRON PALMS MC"],
				[Rect2(-150, -150, 300, 300), Color(0.75, 0.35, 0.95, 0.22), "SYNDICATE"]]
			for t in terr:
				var tr: Rect2 = t[0]
				var tp1 := _w2m(tr.position); var tp2 := _w2m(tr.position + tr.size)
				draw_rect(Rect2(tp1, tp2 - tp1), t[1])
				draw_string(get_theme_default_font(), tp1 + Vector2(8, 20), t[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
		# roads: street grid + I-404 diagonal
		for i in range(-4, 5):
			draw_line(_w2m(Vector2(i * 100, -450)), _w2m(Vector2(i * 100, 450)), Color(0.12, 0.12, 0.14, 0.85), maxf(2.0, 7.0 * game.map_scale))
			draw_line(_w2m(Vector2(-450, i * 100)), _w2m(Vector2(450, i * 100)), Color(0.12, 0.12, 0.14, 0.85), maxf(2.0, 7.0 * game.map_scale))
		draw_line(_w2m(Vector2(-450, 430)), _w2m(Vector2(380, 120)), Color(0.25, 0.25, 0.3, 0.95), maxf(4.0, 14.0 * game.map_scale))
		draw_string(get_theme_default_font(), _w2m(Vector2(-120, 300)), "I-404", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.85, 0.9, 1))
		for z in zones:
			var wr2: Rect2 = z[0]
			draw_string(get_theme_default_font(), _w2m(wr2.position + Vector2(10, 26)), z[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.75))
		# markers per filters
		for m in game._map_markers():
			var mp := _w2m(m.pos)
			if mp.x < -20 or mp.y < -20 or mp.x > size.x + 20 or mp.y > size.y + 20:
				continue
			var col: Color = m.color
			var rad := 7.0 if m.kind in ["hotel", "property"] else 5.5
			draw_circle(mp, rad, col)
			draw_arc(mp, rad, 0, TAU, 20, Color(0, 0, 0, 0.65), 1.6)
			if m.get("owned", false):
				draw_arc(mp, rad + 4.0, 0, TAU, 20, Color(0.4, 0.95, 0.9), 2.2)
		if not game.map_selected.is_empty():
			var sp := _w2m(game.map_selected.pos)
			draw_arc(sp, 15.0, 0, TAU, 28, Color.WHITE, 3.0)
			draw_arc(sp, 19.0, 0, TAU, 28, Color(1, 0.72, 0.25), 2.0)
			draw_string(get_theme_default_font(), sp + Vector2(20, 5), str(game.map_selected.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
		if game.waypoint_active:
			var wp := _w2m(Vector2(game.waypoint_pos.x, game.waypoint_pos.z))
			draw_colored_polygon(PackedVector2Array([wp + Vector2(0, -14), wp + Vector2(10, 0), wp + Vector2(0, 14), wp + Vector2(-10, 0)]), Color(1, 0.3, 0.95))
			draw_arc(wp, 17.0, 0, TAU, 28, Color.WHITE, 2.0)
		if game.has_objective:
			var op := _w2m(Vector2(game.objective_pos.x, game.objective_pos.z))
			draw_circle(op, 7.0, Color(1, 0.25, 0.25))
			draw_arc(op, 11.0, 0, TAU, 24, Color.WHITE, 2.0)
		if game.player:
			var pp := _w2m(Vector2(game.player.global_position.x, game.player.global_position.z))
			var fwd := Vector2(-sin(game.yaw), -cos(game.yaw))
			var side := Vector2(-fwd.y, fwd.x)
			draw_colored_polygon(PackedVector2Array([pp + fwd * 15.0, pp - fwd * 9.0 + side * 8.0, pp - fwd * 9.0 - side * 8.0]), Color.WHITE)
			draw_arc(pp, 18.0, 0, TAU, 28, Color(1, 0.72, 0.25), 2.4)
		draw_rect(Rect2(0, size.y - 30, size.x, 30), Color(0, 0, 0, 0.55))
		draw_string(get_theme_default_font(), Vector2(10, size.y - 9), "Drag pan - pinch/wheel zoom - tap marker/ground - gold biz, green customer, pink hotel, cyan owned, magenta waypoint", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	func _w2m(w: Vector2) -> Vector2:
		return size * 0.5 + (w - game.map_center) * game.map_scale

class CompassControl:
	extends Control
	var game = null
	func _draw() -> void:
		if game == null:
			return
		var heading := rad_to_deg(-game.yaw)
		var font := get_theme_default_font()
		var names := {0: "N", 45: "NE", 90: "E", 135: "SE", 180: "S", 225: "SW", 270: "W", 315: "NW"}
		for deg in range(0, 360, 15):
			var diff := wrapf(float(deg) - heading, -180.0, 180.0)
			if absf(diff) > 72.0:
				continue
			var x := size.x * 0.5 + diff / 72.0 * size.x * 0.5
			var major: bool = deg % 45 == 0
			var fade := 1.0 - absf(diff) / 90.0
			draw_line(Vector2(x, 26), Vector2(x, 26 - (13.0 if major else 7.0)), Color(1, 1, 1, 0.75 * fade), 2.0)
			if major:
				var col := Color(1, 0.72, 0.25) if absf(diff) < 9.0 else Color(1, 1, 1, 0.92 * fade)
				draw_string(font, Vector2(x - 20, 20), names[deg], HORIZONTAL_ALIGNMENT_CENTER, 40, 21 if absf(diff) < 9.0 else 18, col)
			elif deg % 45 == 0:
				pass
			else:
				draw_string(font, Vector2(x - 12, 14), str(deg), HORIZONTAL_ALIGNMENT_CENTER, 24, 11, Color(1, 1, 1, 0.55 * fade))
		if game.has_objective and game.player:
			var to: Vector3 = game.objective_pos - game.player.global_position
			var bearing := rad_to_deg(atan2(to.x, -to.z))
			var diff2 := wrapf(bearing - heading, -180.0, 180.0)
			var x2 := size.x * 0.5 + clampf(diff2, -72.0, 72.0) / 72.0 * size.x * 0.5
			draw_colored_polygon(PackedVector2Array([Vector2(x2, 34), Vector2(x2 - 6, 24), Vector2(x2 + 6, 24)]), Color(1, 0.35, 0.3))
		draw_colored_polygon(PackedVector2Array([Vector2(size.x * 0.5, 38), Vector2(size.x * 0.5 - 6, 28), Vector2(size.x * 0.5 + 6, 28)]), Color(1, 0.72, 0.25))

# CoD-Mobile-style circular touch button: translucent dark disc, thin light
# ring, original white pictogram drawn procedurally (no copied assets).
class CircleButton:
	extends Button
	var icon_kind := "dot"
	var caption := ""
	var count_text := ""
	var shape := "circle"  # circle | slot
	var show_caption := false
	var active_state := false
	func _ready() -> void:
		text = ""
		focus_mode = Control.FOCUS_NONE
		var empty := StyleBoxEmpty.new()
		for s in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(s, empty)
	func _draw() -> void:
		var c := size * 0.5
		var rad := minf(size.x, size.y) * 0.5 - 2.0
		var pressed_now := is_pressed() or active_state
		var bg := Color(0.05, 0.07, 0.08, 0.62) if not pressed_now else Color(0.95, 0.72, 0.25, 0.78)
		var ring := Color(1, 1, 1, 0.88) if not pressed_now else Color(1, 0.85, 0.4, 0.98)
		var ink := Color(1, 1, 1, 0.96) if not pressed_now else Color(0.1, 0.1, 0.1, 0.96)
		if disabled:
			bg.a *= 0.45
			ring.a *= 0.45
			ink.a *= 0.5
		if shape == "slot":
			var r := Rect2(Vector2(2, 2), size - Vector2(4, 4))
			draw_rect(r, bg)
			draw_rect(r, ring, false, 2.0)
			_icon(icon_kind, c + Vector2(0, -5), rad * 0.62, ink)
			if count_text != "":
				draw_string(get_theme_default_font(), Vector2(2, size.y - 5), count_text, HORIZONTAL_ALIGNMENT_CENTER, size.x - 4, 15, ink)
			return
		draw_circle(c, rad, bg)
		draw_arc(c, rad, 0, TAU, 56, ring, 2.6)
		draw_arc(c, rad - 3.5, 0, TAU, 56, Color(0, 0, 0, 0.35), 1.2)
		_icon(icon_kind, c, rad * 0.66, ink)
		if show_caption and caption != "":
			var font := get_theme_default_font()
			var fs := 14
			var tw := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, c + Vector2(-tw * 0.5 + 1, rad + 16), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.8))
			draw_string(font, c + Vector2(-tw * 0.5, rad + 15), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.92))
	func _line(a: Vector2, b: Vector2, col: Color, w: float) -> void:
		draw_line(a, b, col, w, true)
		draw_circle(a, w * 0.5, col)
		draw_circle(b, w * 0.5, col)
	func _figure(c: Vector2, r: float, col: Color, pose: String) -> void:
		var w := maxf(3.0, r * 0.16)
		if pose == "run":
			draw_circle(c + Vector2(r * 0.34, -r * 0.72), r * 0.24, col)
			_line(c + Vector2(r * 0.22, -r * 0.48), c + Vector2(-r * 0.12, r * 0.05), col, w)
			_line(c + Vector2(r * 0.1, -r * 0.3), c + Vector2(r * 0.62, -r * 0.05), col, w)
			_line(c + Vector2(r * 0.1, -r * 0.3), c + Vector2(-r * 0.42, -r * 0.42), col, w)
			_line(c + Vector2(-r * 0.12, r * 0.05), c + Vector2(r * 0.42, r * 0.42), col, w)
			_line(c + Vector2(r * 0.42, r * 0.42), c + Vector2(r * 0.4, r * 0.85), col, w)
			_line(c + Vector2(-r * 0.12, r * 0.05), c + Vector2(-r * 0.58, r * 0.5), col, w)
			_line(c + Vector2(-r * 0.58, r * 0.5), c + Vector2(-r * 0.88, r * 0.34), col, w)
		elif pose == "crouch":
			draw_circle(c + Vector2(r * 0.3, -r * 0.62), r * 0.24, col)
			_line(c + Vector2(r * 0.18, -r * 0.38), c + Vector2(-r * 0.05, r * 0.22), col, w)
			_line(c + Vector2(r * 0.08, -r * 0.22), c + Vector2(r * 0.62, r * 0.05), col, w)
			_line(c + Vector2(-r * 0.05, r * 0.22), c + Vector2(r * 0.45, r * 0.3), col, w)
			_line(c + Vector2(r * 0.45, r * 0.3), c + Vector2(r * 0.45, r * 0.82), col, w)
			_line(c + Vector2(-r * 0.05, r * 0.22), c + Vector2(-r * 0.08, r * 0.82), col, w)
			_line(c + Vector2(-r * 0.08, r * 0.82), c + Vector2(-r * 0.68, r * 0.82), col, w)
		elif pose == "prone":
			draw_circle(c + Vector2(r * 0.72, -r * 0.28), r * 0.23, col)
			_line(c + Vector2(r * 0.52, -r * 0.16), c + Vector2(-r * 0.35, r * 0.28), col, w)
			_line(c + Vector2(r * 0.35, -r * 0.02), c + Vector2(r * 0.78, r * 0.42), col, w)
			_line(c + Vector2(-r * 0.35, r * 0.28), c + Vector2(-r * 0.9, r * 0.55), col, w)
			_line(c + Vector2(-r * 0.35, r * 0.28), c + Vector2(-r * 0.82, r * 0.08), col, w)
			_line(c + Vector2(-r * 0.95, r * 0.82), c + Vector2(r * 0.95, r * 0.82), col, 2.5)
	func _icon(kind: String, c: Vector2, r: float, col: Color) -> void:
		var w := maxf(3.0, r * 0.15)
		match kind:
			"bullet":
				var d := Vector2(0.72, -0.72)
				var s := Vector2(0.72, 0.72)
				var tip := c + d * r * 1.02
				var base := c - d * r * 0.95
				draw_colored_polygon(PackedVector2Array([tip, c + d * r * 0.3 + s * r * 0.21, base + s * r * 0.21, base - s * r * 0.21, c + d * r * 0.3 - s * r * 0.21]), col)
				_line(base + s * r * 0.3, base - s * r * 0.3, col, w)
				_line(base + d * r * 0.22 + s * r * 0.26, base + d * r * 0.22 - s * r * 0.26, col, w * 0.8)
			"ads":
				draw_arc(c, r * 0.82, 0, TAU, 40, col, w)
				draw_circle(c, r * 0.14, col)
				for a in [0.0, PI * 0.5, PI, PI * 1.5]:
					var d := Vector2(cos(a), sin(a))
					_line(c + d * r * 0.45, c + d * r * 1.05, col, w)
			"jump", "sprint":
				_figure(c, r, col, "run")
				if kind == "sprint":
					for i in range(2):
						var x := c.x - r * (0.95 + i * 0.28)
						_line(Vector2(x, c.y - r * 0.35), Vector2(x + r * 0.3, c.y), col, w * 0.8)
						_line(Vector2(x + r * 0.3, c.y), Vector2(x, c.y + r * 0.35), col, w * 0.8)
			"crouch":
				_figure(c, r, col, "crouch")
			"prone":
				_figure(c, r, col, "prone")
			"reload":
				draw_arc(c, r * 0.78, -0.5, PI * 1.45, 36, col, w)
				var p := c + Vector2(cos(-0.5), sin(-0.5)) * r * 0.78
				draw_colored_polygon(PackedVector2Array([p + Vector2(r * 0.42, -r * 0.1), p + Vector2(-r * 0.12, -r * 0.42), p + Vector2(-r * 0.05, r * 0.34)]), col)
				draw_circle(c, r * 0.13, col)
			"swap":
				_line(c + Vector2(-r * 0.85, -r * 0.38), c + Vector2(r * 0.62, -r * 0.38), col, w)
				draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.98, -r * 0.38), c + Vector2(r * 0.5, -r * 0.68), c + Vector2(r * 0.5, -r * 0.08)]), col)
				_line(c + Vector2(r * 0.85, r * 0.38), c + Vector2(-r * 0.62, r * 0.38), col, w)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.98, r * 0.38), c + Vector2(-r * 0.5, r * 0.08), c + Vector2(-r * 0.5, r * 0.68)]), col)
			"melee":
				var d := Vector2(0.72, -0.72)
				var s := Vector2(0.72, 0.72)
				draw_colored_polygon(PackedVector2Array([c + d * r * 1.05, c + s * r * 0.22, c - d * r * 0.18 - s * r * 0.22]), col)
				_line(c - d * r * 0.22 + s * r * 0.34, c - d * r * 0.22 - s * r * 0.34, col, w)
				_line(c - d * r * 0.3, c - d * r * 0.95, col, w * 1.25)
			"throw":
				draw_circle(c + Vector2(0, r * 0.18), r * 0.62, col)
				draw_rect(Rect2(c + Vector2(-r * 0.2, -r * 0.78), Vector2(r * 0.4, r * 0.34)), col)
				draw_arc(c + Vector2(r * 0.42, -r * 0.72), r * 0.3, -1.2, 2.2, 20, col, w * 0.75)
				_line(c + Vector2(-r * 0.45, -r * 0.05), c + Vector2(r * 0.45, -r * 0.05), Color(0.05, 0.07, 0.08, 0.55), 2.5)
				_line(c + Vector2(-r * 0.5, r * 0.42), c + Vector2(r * 0.5, r * 0.42), Color(0.05, 0.07, 0.08, 0.55), 2.5)
			"door":
				draw_rect(Rect2(c + Vector2(-r * 0.52, -r * 0.9), Vector2(r * 1.04, r * 1.8)), col, false, w)
				draw_circle(c + Vector2(r * 0.3, 0), r * 0.11, col)
				_line(c + Vector2(-r * 0.52, -r * 0.9), c + Vector2(-r * 0.52, r * 0.9), col, w)
			"hand":
				draw_arc(c + Vector2(0, r * 0.12), r * 0.58, PI, TAU, 28, col, w)
				for i in range(4):
					var x := c.x - r * 0.45 + i * r * 0.3
					_line(Vector2(x, c.y - r * 0.28), Vector2(x, c.y - r * 0.82 + absf(i - 1.5) * r * 0.12), col, w)
				_line(c + Vector2(-r * 0.58, r * 0.12), c + Vector2(-r * 0.58, r * 0.72), col, w)
				_line(c + Vector2(r * 0.58, r * 0.12), c + Vector2(r * 0.58, r * 0.72), col, w)
				_line(c + Vector2(-r * 0.58, r * 0.72), c + Vector2(r * 0.58, r * 0.72), col, w)
			"talk":
				draw_rect(Rect2(c + Vector2(-r * 0.85, -r * 0.62), Vector2(r * 1.7, r * 1.05)), col, false, w)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.35, r * 0.43), c + Vector2(-r * 0.62, r * 0.95), c + Vector2(r * 0.12, r * 0.43)]), col)
				for i in range(3):
					draw_circle(c + Vector2(-r * 0.42 + i * r * 0.42, -r * 0.1), r * 0.11, col)
			"lock":
				draw_rect(Rect2(c + Vector2(-r * 0.62, -r * 0.05), Vector2(r * 1.24, r * 0.95)), col)
				draw_arc(c + Vector2(0, -r * 0.08), r * 0.45, PI, TAU, 28, col, w)
				draw_circle(c + Vector2(0, r * 0.38), r * 0.14, Color(0.05, 0.07, 0.08, 0.8))
			"phone":
				draw_rect(Rect2(c + Vector2(-r * 0.42, -r * 0.9), Vector2(r * 0.84, r * 1.8)), col, false, w)
				_line(c + Vector2(-r * 0.18, r * 0.62), c + Vector2(r * 0.18, r * 0.62), col, w * 0.8)
			"pause":
				draw_rect(Rect2(c + Vector2(-r * 0.52, -r * 0.72), Vector2(r * 0.34, r * 1.44)), col)
				draw_rect(Rect2(c + Vector2(r * 0.18, -r * 0.72), Vector2(r * 0.34, r * 1.44)), col)
			"menu":
				for i in range(3):
					var y := c.y - r * 0.5 + i * r * 0.5
					_line(Vector2(c.x - r * 0.72, y), Vector2(c.x + r * 0.72, y), col, w)
			"fish":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.95, 0), c + Vector2(-r * 0.1, -r * 0.52), c + Vector2(r * 0.72, 0), c + Vector2(-r * 0.1, r * 0.52)]), col)
				draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.62, 0), c + Vector2(r * 1.0, -r * 0.48), c + Vector2(r * 1.0, r * 0.48)]), col)
				draw_circle(c + Vector2(-r * 0.55, -r * 0.12), r * 0.1, Color(0.05, 0.07, 0.08, 0.85))
			"seed":
				_line(c + Vector2(0, r * 0.85), c + Vector2(0, -r * 0.25), col, w)
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.1), c + Vector2(-r * 0.78, -r * 0.72), c + Vector2(-r * 0.05, -r * 0.92)]), col)
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.35), c + Vector2(r * 0.78, -r * 0.95), c + Vector2(r * 0.05, -r * 0.18)]), col)
			"bag":
				draw_rect(Rect2(c + Vector2(-r * 0.58, -r * 0.35), Vector2(r * 1.16, r * 1.15)), col, false, w)
				_line(c + Vector2(-r * 0.58, -r * 0.35), c + Vector2(0, -r * 0.88), col, w)
				_line(c + Vector2(r * 0.58, -r * 0.35), c + Vector2(0, -r * 0.88), col, w)
				draw_circle(c + Vector2(0, r * 0.22), r * 0.2, col)
			"eat":
				draw_arc(c + Vector2(0, r * 0.05), r * 0.82, PI, TAU, 28, col, w * 1.5)
				_line(c + Vector2(-r * 0.9, r * 0.28), c + Vector2(r * 0.9, r * 0.28), col, w)
				draw_arc(c + Vector2(0, r * 0.34), r * 0.82, 0, PI, 28, col, w * 1.3)
			"skate":
				_line(c + Vector2(-r * 0.95, r * 0.32), c + Vector2(r * 0.75, r * 0.32), col, w * 1.2)
				_line(c + Vector2(r * 0.75, r * 0.32), c + Vector2(r * 1.0, r * 0.02), col, w)
				draw_circle(c + Vector2(-r * 0.55, r * 0.68), r * 0.2, col)
				draw_circle(c + Vector2(r * 0.5, r * 0.68), r * 0.2, col)
			"drop":
				_line(c + Vector2(0, -r * 0.9), c + Vector2(0, r * 0.45), col, w)
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, r * 0.95), c + Vector2(-r * 0.48, r * 0.32), c + Vector2(r * 0.48, r * 0.32)]), col)
			"gun":
				_line(c + Vector2(-r * 0.95, -r * 0.18), c + Vector2(r * 0.95, -r * 0.18), col, w * 1.35)
				_line(c + Vector2(-r * 0.55, -r * 0.18), c + Vector2(-r * 0.72, r * 0.55), col, w)
				_line(c + Vector2(r * 0.28, -r * 0.18), c + Vector2(r * 0.12, r * 0.62), col, w)
				draw_circle(c + Vector2(r * 0.55, -r * 0.42), r * 0.13, col)
			_:
				draw_circle(c, r * 0.32, col)

class StickControl:
	extends Control
	var knob := Vector2.ZERO
	var active := false
	func _draw() -> void:
		var c := size * 0.5
		var rad := minf(size.x, size.y) * 0.5 - 3.0
		draw_circle(c, rad, Color(0.05, 0.07, 0.08, 0.42))
		draw_arc(c, rad, 0, TAU, 64, Color(1, 0.72, 0.25, 0.95), 4.0)
		draw_arc(c, rad - 7.0, 0, TAU, 64, Color(1, 1, 1, 0.28), 1.6)
		var kp := c + knob * rad * 0.58
		draw_circle(kp, rad * 0.34, Color(0.08, 0.1, 0.11, 0.72))
		draw_arc(kp, rad * 0.34, 0, TAU, 48, Color(1, 1, 1, 0.8), 2.4)
		draw_circle(kp, rad * 0.1, Color(1, 0.72, 0.25, 0.9))

class WeaponCard:
	extends Control
	var game = null
	func _gui_input(event: InputEvent) -> void:
		if game == null or game.hud_editing:
			return
		if event is InputEventMouseButton and event.pressed and event.device != -2:
			game._weapon_wheel()
			accept_event()
		if event is InputEventScreenTouch and event.pressed:
			game._weapon_wheel()
			accept_event()
	func _draw() -> void:
		if game == null:
			return
		var r := Rect2(Vector2(1, 1), size - Vector2(2, 2))
		draw_rect(r, Color(0.04, 0.06, 0.07, 0.72))
		draw_rect(r, Color(1, 1, 1, 0.55), false, 1.8)
		var font := get_theme_default_font()
		var wname: String = game.current_weapon
		draw_string(font, Vector2(12, 24), wname.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.55, 17, Color(1, 1, 1, 0.95))
		var mag := -1
		var reserve := -1
		if game.weapons.has(wname):
			mag = int(game.weapons[wname].get("mag", -1))
			reserve = int(game.weapons[wname].get("ammo", -1))
		var ammo := "—" if mag < 0 else str(mag)
		draw_string(font, Vector2(size.x - 88, 46), ammo, HORIZONTAL_ALIGNMENT_RIGHT, 52, 36, Color.WHITE)
		if reserve >= 0:
			draw_string(font, Vector2(size.x - 34, 46), "/" + str(reserve), HORIZONTAL_ALIGNMENT_LEFT, 34, 16, Color(1, 1, 1, 0.75))
		# simple original weapon silhouette
		var c := Vector2(size.x * 0.32, size.y - 14)
		var col := Color(1, 1, 1, 0.92)
		if wname in ["Fists", "Bat", "Wrench", "Taser"]:
			draw_circle(c + Vector2(-18, 0), 11, col)
			draw_line(c + Vector2(-8, 4), c + Vector2(42, -10), col, 7, true)
		else:
			draw_line(c + Vector2(-58, -4), c + Vector2(58, -4), col, 7, true)
			draw_line(c + Vector2(-34, -4), c + Vector2(-44, 12), col, 6, true)
			draw_line(c + Vector2(14, -4), c + Vector2(6, 14), col, 6, true)
			draw_circle(c + Vector2(30, -13), 4, col)

# ---------------------------------------------------------------- setup
func _ready() -> void:
	rng.randomize()
	_make_materials()
	colliders = StaticBody3D.new()
	colliders.name = "Colliders"
	add_child(colliders)
	_build_environment()
	_build_world()
	_build_businesses()
	_build_interiors()
	_build_player()
	_build_npcs()
	_build_ui()
	_build_wildlife()
	_build_secrets_and_locks()
	_build_extra_storefronts()
	_build_traffic_and_loot()
	_build_outdoor_equipment()
	# v0.3.3: later builders add obstacles over earlier animal spawns; relocate
	for a in animals:
		if SPECIES[a.species].move in ["ground", "hop"]:
			var rr := 0.55 * float(SPECIES[a.species].scale) + 0.25
			a.home = _free_ground_pos(a.home, rr)
			if _blocked_at(a.node.global_position, rr):
				a.node.global_position = a.home
				a.target = a.home
	# v0.4: collapse ~27k static meshes into per-material chunks (draw calls)
	_batch_static_geometry()
	get_tree().quit_on_go_back = false  # Back handled by _handle_back stack, never accidental quit
	_setup_controller()
	_reset_state(false)
	if FileAccess.file_exists(SAVE_PATH):
		_load_game()
	_refresh_all_ui()
	_show_start()
	# v0.5: synthesise the sound bank one frame after the start screen paints
	# so the title appears instantly instead of waiting on ~200ms of DSP.
	call_deferred("_setup_audio")
	print("STANDARD_ISSUE_READY counts=", counts, " businesses=", businesses.size(), " customers=", customers.size())
	if "--autotest" in OS.get_cmdline_user_args():
		call_deferred("_autotest")
	if "--screenshot" in OS.get_cmdline_user_args():
		call_deferred("_screenshot")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			call_deferred("_screenshot_wildlife", arg.substr(7))

func _reset_state(clear_save: bool) -> void:
	cash = 120; bank = 0; reputation = 0; heat = 0.0; wanted = 0
	day = 1; time_hours = 8.0; stamina = 100.0; max_stamina = 100.0
	seeds = {"Palmetto Purple": 4, "Sunshine Haze": 2}
	ingredients = {"Energy Soda": 2, "Banana": 2}
	items = {"soil": 8, "baggies": 2, "nutrients": 3, "ph_kit": 1, "food": 1, "drink": 1, "valuable": 2}
	batches = []; bagged = {}; orders = []
	messages = ["Welcome to Palmetto Flats. Your motel room is yours - grow tent's inside.",
		"Darlene: heard you're back in town. Grow something decent and text me. - D"]
	owned = {}; wash_pool = {}; legit_pool = {}
	dealer = {"recruited": false, "stock": 0, "cash": 0, "product": "", "timer": 0.0}
	upgrades = {"grow_light": false, "shelf": false, "safe": false, "drying_rack": false}
	env = {"temp": 24.0, "humidity": 50.0, "light_hours": 18.0, "spectrum": "Veg"}
	for c in customers:
		c.unlocked = c.start_unlocked
	for p in pots:
		p.strain = ""; p.growth = 0.0; p.health = 100.0; p.moisture = 50.0; p.maturity = 0.0
		_update_plant_visual(p)
	for b in businesses:
		_restock(b)
	chips = 0; gym_level = 0; boat_owned = false; plane_owned = false
	owned_equipment = {"light_cfl": 1, "fan_osc": 1, "watering_can": 1, "shears": 1}
	equip_room = "motel_room"; breaker_tripped = false
	_refresh_equipment_visuals()
	mission = {}
	if animals.size() > 0:
		_wildlife_reset()
	if clear_save and FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)

var max_stamina := 100.0
var chips := 0
var gym_level := 0
var boat_owned := false
var plane_owned := false
var vehicle := ""            # "" on foot, "boat", "plane"
var vehicle_speed := 0.0
var vehicle_node: Node3D = null
var mission := {}
var blackjack := {}

# ---------------------------------------------------------------- v0.3 procedural textures
# Ian v0.2.1 playtest: flat colour slabs, skewed, not high quality.
# Every material now carries a generated texture (original, in-code) and
# box() builds UVs from real dimensions, so textures tile at world scale
# on any size of geometry - no stretching, no swimming on moving objects.
var _tex_cache := {}
var _tile_cache := {}

func _hash2(x: int, y: int, seed_v: int) -> float:
	var h := sin(float(x) * 12.9898 + float(y) * 78.233 + float(seed_v) * 37.719) * 43758.5453
	return absf(h - floor(h))

func _vnoise(u: float, v: float, cells: int, seed_v: int) -> float:
	var x := u * float(cells)
	var y := v * float(cells)
	var xi := int(floor(x)); var yi := int(floor(y))
	var xf: float = x - floor(x); var yf: float = y - floor(y)
	var sx: float = xf * xf * (3.0 - 2.0 * xf)
	var sy: float = yf * yf * (3.0 - 2.0 * yf)
	var a := _hash2(xi % cells, yi % cells, seed_v)
	var b := _hash2((xi + 1) % cells, yi % cells, seed_v)
	var c := _hash2(xi % cells, (yi + 1) % cells, seed_v)
	var d := _hash2((xi + 1) % cells, (yi + 1) % cells, seed_v)
	return lerpf(lerpf(a, b, sx), lerpf(c, d, sx), sy)

func _proc_texture(kind: String) -> ImageTexture:
	if _tex_cache.has(kind):
		return _tex_cache[kind]
	var S := 256
	var img := Image.create(S, S, false, Image.FORMAT_RGB8)
	var seed_v := kind.hash() % 997
	for y in range(S):
		for x in range(S):
			var u := float(x) / float(S)
			var v := float(y) / float(S)
			var n1 := _vnoise(u, v, 8, seed_v)
			var n2 := _vnoise(u, v, 32, seed_v + 7)
			var sp := _hash2(x, y, seed_v + 13)
			var lum := 0.92 + (n1 - 0.5) * 0.14 + (n2 - 0.5) * 0.08
			var tint := Color(1, 1, 1)
			match kind:
				"grass":
					lum = 0.62 + n1 * 0.55 + n2 * 0.25
					if sp > 0.93: lum *= 1.35
					elif sp < 0.07: lum *= 0.62
					if (x + int(n2 * 6.0)) % 3 == 0: lum *= 0.88
					tint = Color(0.82, 1.05, 0.78)
				"asphalt":
					lum = 0.78 + n1 * 0.3 + n2 * 0.18
					if sp > 0.96: lum = 1.25
					elif sp < 0.05: lum *= 0.6
					if absf(sin(u * 19.0 + n1 * 5.0)) < 0.012: lum *= 0.55
				"concrete":
					lum = 0.88 + n1 * 0.16 + n2 * 0.08
					if x % 128 < 3 or y % 128 < 3: lum *= 0.58
					if sp > 0.97: lum *= 0.7
				"stucco":
					lum = 0.9 + n1 * 0.12 + (sp - 0.5) * 0.07
					if y > 232: lum *= 0.92
				"brick":
					var row := y / 32
					var off := 64 if row % 2 == 0 else 0
					var mortar: bool = y % 32 < 4 or (x + off) % 128 < 4
					var brick_v := _hash2(((x + off) / 128) % 2, row % 8, seed_v)
					lum = 0.45 if mortar else 0.78 + brick_v * 0.34 + n2 * 0.1
					tint = Color(1.05, 0.92, 0.85)
				"wood":
					var plank := y / 42
					lum = 0.8 + _hash2(0, plank % 7, seed_v) * 0.22 + sin(v * 220.0 + n1 * 9.0) * 0.05
					if y % 42 < 3: lum *= 0.55
					if sp > 0.995: lum *= 0.5
				"floorwood":
					var plank2 := x / 36
					lum = 0.82 + _hash2(plank2 % 8, 0, seed_v) * 0.2 + sin(u * 260.0 + n1 * 7.0) * 0.045
					if x % 36 < 3 or (y + plank2 * 71) % 256 < 3: lum *= 0.58
				"shingle":
					var row2 := y / 36
					lum = 0.72 + _hash2((x / 42) % 7, row2 % 8, seed_v) * 0.3 + n2 * 0.08
					if y % 36 < 5: lum *= 0.5
					if (x + (21 if row2 % 2 == 0 else 0)) % 42 < 3: lum *= 0.65
				"carpet":
					lum = 0.72 + sp * 0.3 + n1 * 0.15
					if (int(u * 8.0) + int(v * 8.0)) % 2 == 0: lum *= 1.07
				"wallpaper":
					lum = 0.92 + (0.05 if x % 32 < 16 else -0.03)
					if (x % 64 == 32 and y % 64 == 32): lum *= 0.82
					lum += (n2 - 0.5) * 0.05
				"ceiling":
					lum = 0.96 + (sp - 0.5) * 0.05
					if x % 128 < 4 or y % 128 < 4: lum *= 0.62
					if sp > 0.985: lum *= 0.8
				"sand":
					lum = 0.88 + sp * 0.18 + n1 * 0.08
					if sp > 0.97: lum *= 0.72
				"water":
					lum = 0.85 + sin((u * 3.0 + v * 9.0 + n1 * 2.2) * TAU) * 0.13 + n2 * 0.08
					tint = Color(0.85, 0.98, 1.1)
				"leaf":
					lum = 0.58 + n1 * 0.62 + n2 * 0.3
					if sp > 0.9: lum *= 1.3
					tint = Color(0.85, 1.05, 0.82)
				"trunk":
					lum = 0.72 + sin(u * 90.0 + n1 * 12.0) * 0.16 + n2 * 0.12
					if (x + int(n1 * 14.0)) % 23 < 3: lum *= 0.6
				"metal":
					lum = 0.9 + sin(v * 500.0) * 0.03 + n1 * 0.08
					if x % 128 < 3 or y % 128 < 3: lum *= 0.72
				"glass":
					lum = 0.95 + v * 0.1
					var diag := absf(u + v - 0.85)
					if diag < 0.09: lum = 1.3
					elif diag < 0.16: lum = 1.12
					tint = Color(0.9, 1.0, 1.08)
				"window":
					# frame + mullions + glass + curtain tops, drawn in texture
					var fr: bool = x < 14 or x > 241 or y < 14 or y > 241 or abs(x - 128) < 7 or abs(y - 150) < 6
					if fr:
						lum = 0.32
						tint = Color(0.9, 0.92, 0.95)
					elif y < 52:
						lum = 0.86 + sin(u * 160.0) * 0.08
						tint = Color(1.05, 0.95, 0.82)
					else:
						lum = 0.92 + v * 0.12
						var diag2 := absf(u + v - 0.95)
						if diag2 < 0.08: lum = 1.32
						tint = Color(0.82, 0.96, 1.1)
				"door":
					lum = 0.88 + n2 * 0.08
					var panel: bool = (x > 34 and x < 222 and ((y > 26 and y < 104) or (y > 128 and y < 230)))
					var edge: bool = panel and (x < 44 or x > 212 or (y > 26 and y < 36) or (y > 94 and y < 104) or (y > 128 and y < 138) or (y > 220 and y < 230))
					if edge: lum *= 0.62
					elif panel: lum *= 1.06
					if x > 228 and y > 118 and y < 138: lum = 1.25
				"fabric":
					lum = 0.84 + (0.05 if (x + y) % 4 < 2 else -0.04) + n1 * 0.08
				"soil":
					lum = 0.55 + sp * 0.45 + n1 * 0.2
					if sp > 0.94: lum = 1.05
				_:
					pass
			img.set_pixel(x, y, Color(clampf(lum * tint.r, 0.0, 1.0),
				clampf(lum * tint.g, 0.0, 1.0), clampf(lum * tint.b, 0.0, 1.0)))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[kind] = tex
	return tex

func _mat_kind(name: String) -> Array:
	# returns [texture kind, world tile size in metres]
	match name:
		"grass", "grass2": return ["grass", 7.0]
		"road": return ["asphalt", 9.0]
		"pavement": return ["concrete", 4.0]
		"water": return ["water", 12.0]
		"sand": return ["sand", 6.0]
		"brick": return ["brick", 4.5]
		"roof": return ["shingle", 4.0]
		"wood", "brown": return ["wood", 3.0]
		"floor": return ["floorwood", 4.0]
		"carpet", "rug": return ["carpet", 4.0]
		"wallpaper": return ["wallpaper", 3.5]
		"ceiling": return ["ceiling", 3.0]
		"leaf", "leaf2": return ["leaf", 2.2]
		"trunk": return ["trunk", 2.0]
		"glass": return ["glass", 3.0]
		"window": return ["window", 2.6]
		"door", "door_teal", "door_red": return ["door", 2.2]
		"grey", "darkgrey", "chrome", "gold": return ["metal", 4.0]
		"soil_dark": return ["soil", 1.2]
		"sofa", "bedding", "curtain": return ["fabric", 2.0]
		"skin1", "skin2", "skin3", "lamp", "marker", "headlight", "taillight": return ["plain", 2.0]
		_: return ["stucco", 5.0]

func _mat(name: String, color: Color, emission := 0.0) -> StandardMaterial3D:
	if mats.has(name):
		return mats[name]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.88
	m.metallic = 0.0
	m.specular_mode = StandardMaterial3D.SPECULAR_SCHLICK_GGX
	var kind_info := _mat_kind(name)
	if kind_info[0] != "plain":
		m.albedo_texture = _proc_texture(kind_info[0])
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.set("texture_repeat", 1)
	_tile_cache[name] = float(kind_info[1])
	if name == "glass" or name == "window":
		m.roughness = 0.16
		m.metallic = 0.25
		m.albedo_color = Color(color.r, color.g, color.b, 0.82 if name == "glass" else 1.0)
		if name == "glass":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	elif name == "water":
		m.roughness = 0.22
		m.metallic = 0.1
		m.albedo_color = Color(color.r, color.g, color.b, 0.88)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	elif name in ["chrome", "gold"]:
		m.roughness = 0.32
		m.metallic = 0.75
	elif name in ["road", "pavement"]:
		m.roughness = 0.96
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
		if m.albedo_texture:
			m.emission_texture = m.albedo_texture
	mats[name] = m
	return m

func _make_materials() -> void:
	_mat("grass", Color(0.2, 0.42, 0.2)); _mat("grass2", Color(0.24, 0.46, 0.22))
	_mat("road", Color(0.34, 0.34, 0.37)); _mat("pavement", Color(0.68, 0.68, 0.66))
	_mat("water", Color(0.14, 0.42, 0.72), 0.12); _mat("sand", Color(0.88, 0.78, 0.54))
	_mat("white", Color(0.96, 0.95, 0.92)); _mat("cream", Color(0.94, 0.86, 0.7))
	_mat("brick", Color(0.72, 0.38, 0.28)); _mat("teal", Color(0.12, 0.58, 0.56))
	_mat("pink", Color(0.96, 0.5, 0.68)); _mat("yellow", Color(0.96, 0.8, 0.3))
	_mat("orange", Color(0.94, 0.54, 0.22)); _mat("blue", Color(0.3, 0.5, 0.88))
	_mat("purple", Color(0.54, 0.36, 0.78)); _mat("grey", Color(0.42, 0.44, 0.47))
	_mat("darkgrey", Color(0.17, 0.18, 0.21)); _mat("brown", Color(0.52, 0.36, 0.22))
	_mat("wood", Color(0.68, 0.5, 0.32)); _mat("black", Color(0.1, 0.1, 0.12))
	_mat("red", Color(0.84, 0.22, 0.2)); _mat("green", Color(0.24, 0.68, 0.34))
	_mat("leaf", Color(0.13, 0.38, 0.18)); _mat("leaf2", Color(0.18, 0.48, 0.22))
	_mat("trunk", Color(0.48, 0.34, 0.2)); _mat("glass", Color(0.62, 0.84, 0.96), 0.3)
	_mat("lamp", Color(1, 0.9, 0.55), 0.2); _mat("gold", Color(0.98, 0.78, 0.24), 0.25)
	_mat("skin1", Color(0.92, 0.72, 0.55)); _mat("skin2", Color(0.62, 0.42, 0.28)); _mat("skin3", Color(0.4, 0.26, 0.16))
	_mat("cop", Color(0.14, 0.24, 0.6)); _mat("floor", Color(0.66, 0.52, 0.38)); _mat("carpet", Color(0.38, 0.26, 0.34))
	# v0.3 detail materials
	_mat("roof", Color(0.42, 0.3, 0.26)); _mat("window", Color(0.92, 0.97, 1.0), 0.18)
	_mat("door", Color(0.55, 0.38, 0.24)); _mat("door_teal", Color(0.14, 0.55, 0.52))
	_mat("door_red", Color(0.72, 0.2, 0.18)); _mat("wallpaper", Color(0.9, 0.84, 0.72))
	_mat("ceiling", Color(0.94, 0.94, 0.92)); _mat("rug", Color(0.55, 0.3, 0.42))
	_mat("sofa", Color(0.42, 0.3, 0.58)); _mat("bedding", Color(0.3, 0.5, 0.85))
	_mat("curtain", Color(0.92, 0.8, 0.62)); _mat("chrome", Color(0.85, 0.88, 0.92))
	_mat("soil_dark", Color(0.32, 0.22, 0.14)); _mat("headlight", Color(1, 0.95, 0.75), 0.7)
	_mat("taillight", Color(0.9, 0.15, 0.12), 0.55); _mat("tyre", Color(0.07, 0.07, 0.08))
	_mat("hair_black", Color(0.12, 0.09, 0.07)); _mat("hair_brown", Color(0.36, 0.22, 0.12))
	_mat("hair_blond", Color(0.85, 0.7, 0.42)); _mat("hair_grey", Color(0.72, 0.72, 0.72))
	_mat("tent_fabric", Color(0.16, 0.2, 0.18)); _mat("growlight", Color(1, 0.92, 0.8), 1.4)
	_mat("led_purple", Color(0.75, 0.45, 1), 1.2); _mat("cloud", Color(1, 1, 1, 0.82))

var _box_mesh: BoxMesh
var _sphere_mesh: SphereMesh
var _cyl_mesh: CylinderMesh
var _uv_box_cache := {}
func _shared_meshes() -> void:
	if _box_mesh: return
	_box_mesh = BoxMesh.new(); _box_mesh.size = Vector3.ONE
	_sphere_mesh = SphereMesh.new(); _sphere_mesh.radius = 0.5; _sphere_mesh.height = 1.0
	_sphere_mesh.radial_segments = 14; _sphere_mesh.rings = 8
	_cyl_mesh = CylinderMesh.new(); _cyl_mesh.top_radius = 0.5; _cyl_mesh.bottom_radius = 0.5
	_cyl_mesh.height = 1.0; _cyl_mesh.radial_segments = 14

func _uv_box_mesh(size: Vector3, tile: float) -> ArrayMesh:
	# Box with UVs in metres/tile per face: texture scale is world-true on
	# every face of every size (the v0.2 stretched-slab fix).
	var key := "%s|%s" % [str(size.snapped(Vector3(0.05, 0.05, 0.05))), str(tile)]
	if _uv_box_cache.has(key):
		return _uv_box_cache[key]
	var hx := size.x * 0.5; var hy := size.y * 0.5; var hz := size.z * 0.5
	var faces := [
		[Vector3(0, 0, 1), Vector3(-hx, -hy, hz), Vector3(size.x, 0, 0), Vector3(0, size.y, 0)],
		[Vector3(0, 0, -1), Vector3(hx, -hy, -hz), Vector3(-size.x, 0, 0), Vector3(0, size.y, 0)],
		[Vector3(1, 0, 0), Vector3(hx, -hy, hz), Vector3(0, 0, -size.z), Vector3(0, size.y, 0)],
		[Vector3(-1, 0, 0), Vector3(-hx, -hy, -hz), Vector3(0, 0, size.z), Vector3(0, size.y, 0)],
		[Vector3(0, 1, 0), Vector3(-hx, hy, hz), Vector3(size.x, 0, 0), Vector3(0, 0, -size.z)],
		[Vector3(0, -1, 0), Vector3(-hx, -hy, -hz), Vector3(size.x, 0, 0), Vector3(0, 0, size.z)],
	]
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for f in faces:
		var base := verts.size()
		var o: Vector3 = f[1]; var u: Vector3 = f[2]; var v: Vector3 = f[3]
		var ul := u.length() / tile; var vl := v.length() / tile
		for p in [o, o + u, o + u + v, o + v]:
			verts.append(p)
			normals.append(f[0])
		for uv in [Vector2(0, vl), Vector2(ul, vl), Vector2(ul, 0), Vector2(0, 0)]:
			uvs.append(uv)
		idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_uv_box_cache[key] = mesh
	return mesh

func box(parent: Node, pos: Vector3, size: Vector3, mat_name: String, collide := false, rot_y := 0.0) -> MeshInstance3D:
	_shared_meshes()
	if not mats.has(mat_name):
		_mat(mat_name, Color(0.8, 0.8, 0.8))
	var mi := MeshInstance3D.new()
	mi.mesh = _uv_box_mesh(size, float(_tile_cache.get(mat_name, 4.0)))
	mi.material_override = mats[mat_name]
	mi.position = pos
	mi.rotation.y = rot_y
	if mat_name in ["glass", "window", "lamp", "water", "cloud"] or size.y <= 0.16:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if collide:
		# P0 FIX (Ian fall-through): colliders must use WORLD transform.
		var wp := pos
		var wr := rot_y
		if parent is Node3D and parent.is_inside_tree():
			wp = parent.global_transform * pos
			wr += parent.global_rotation.y
		_add_collider(wp, size, wr)
	return mi

func ball(parent: Node, pos: Vector3, scale_v: Vector3, mat_name: String) -> MeshInstance3D:
	_shared_meshes()
	if not mats.has(mat_name):
		_mat(mat_name, Color(0.8, 0.8, 0.8))
	var mi := MeshInstance3D.new()
	mi.mesh = _sphere_mesh
	mi.material_override = mats[mat_name]
	mi.position = pos; mi.scale = scale_v
	parent.add_child(mi)
	return mi

func cyl(parent: Node, pos: Vector3, scale_v: Vector3, mat_name: String, collide := false) -> MeshInstance3D:
	_shared_meshes()
	if not mats.has(mat_name):
		_mat(mat_name, Color(0.8, 0.8, 0.8))
	var mi := MeshInstance3D.new()
	mi.mesh = _cyl_mesh
	mi.material_override = mats[mat_name]
	mi.position = pos; mi.scale = scale_v
	parent.add_child(mi)
	if collide:
		var wp := pos
		if parent is Node3D and parent.is_inside_tree():
			wp = parent.global_transform * pos
		_add_collider(wp, Vector3(scale_v.x, scale_v.y, scale_v.z))
	return mi

func _add_collider(pos: Vector3, size: Vector3, rot_y := 0.0) -> void:
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.position = pos
	cs.rotation.y = rot_y
	colliders.add_child(cs)
	_register_obstacle(pos, size, rot_y)

# v0.3.3: animals/NPCs are plain Node3Ds (no physics body), so they walked
# straight through buildings. Every solid collider also registers here as a
# steering obstacle (spatial grid, 40m cells) and movers path around it.
func _register_obstacle(pos: Vector3, size: Vector3, rot_y: float) -> void:
	var top := pos.y + size.y * 0.5
	var bottom := pos.y - size.y * 0.5
	if pos.x > 1400.0:
		return  # interiors: pets teleport in with the player, NPCs don't enter
	if size.x > 90.0 or size.z > 90.0:
		return  # ground / slabs / runways
	if top < 0.9 or bottom > 2.2:
		return  # pavement slabs, kerbs, roofs/awnings overhead
	var idx := obstacles.size()
	obstacles.append({"pos": pos, "half": Vector2(size.x, size.z) * 0.5,
		"rot": rot_y, "top": top, "bottom": bottom})
	var reach := Vector2(size.x, size.z).length() * 0.5 + 2.0
	var c0 := Vector2i(floori((pos.x - reach) / 40.0), floori((pos.z - reach) / 40.0))
	var c1 := Vector2i(floori((pos.x + reach) / 40.0), floori((pos.z + reach) / 40.0))
	for cx in range(c0.x, c1.x + 1):
		for cz in range(c0.y, c1.y + 1):
			var cell := Vector2i(cx, cz)
			if not obstacle_grid.has(cell):
				obstacle_grid[cell] = []
			obstacle_grid[cell].append(idx)

func _blocked_at(p: Vector3, radius: float, feet_y := 0.0) -> bool:
	var cell := Vector2i(floori(p.x / 40.0), floori(p.z / 40.0))
	for cx in range(cell.x - 1, cell.x + 2):
		for cz in range(cell.y - 1, cell.y + 2):
			for idx in obstacle_grid.get(Vector2i(cx, cz), []):
				var o: Dictionary = obstacles[idx]
				if float(o.top) < feet_y + 0.35 or float(o.bottom) > feet_y + 1.6:
					continue
				var d := Vector2(p.x - o.pos.x, p.z - o.pos.z)
				var reach: float = o.half.length() + radius
				if d.length_squared() > reach * reach:
					continue
				var local := d.rotated(float(o.rot))
				if absf(local.x) < o.half.x + radius and absf(local.y) < o.half.y + radius:
					return true
	return false

func _in_water_area(p: Vector3) -> bool:
	if p.x > 394.0 or p.z > 1240.0:
		return true  # river / open water / Isla Verde shore water
	if p.x > 282.0 and p.x < 400.0 and p.z < -160.0 and p.z > -462.0:
		return true  # Palmetto Swamp channels
	var pond := Vector2((p.x - 270.0) / 46.0, (p.z + 300.0) / 36.0)
	return pond.length() < 1.0  # park pond

# Pick a step toward `desired` that doesn't enter an obstacle. Tries the
# direct step, then deflections either side (wall-following), then axis
# slides. If already inside an obstacle (legacy spawn), any step that gets
# out / reduces penetration is allowed so movers never stay trapped.
func _steer_step(pos: Vector3, desired: Vector3, radius: float, feet_y := 0.0, water_only := false, home := Vector3.INF) -> Vector3:
	if desired.length() < 0.0001:
		return Vector3.ZERO
	var flat := Vector3(desired.x, 0, desired.z)
	var cur_blocked := _blocked_at(pos, radius, feet_y)
	var angles := [0.0, 0.6, -0.6, 1.2, -1.2, 1.85, -1.85, 2.6, -2.6]
	for ang in angles:
		var step := flat.rotated(Vector3.UP, ang)
		var cand := pos + step
		if water_only and not _in_water_area(cand) and cand.distance_to(home) > 20.0:
			continue
		if not _blocked_at(cand, radius, feet_y):
			return step
		if cur_blocked and ang != 0.0:
			# escaping: accept a deflection that at least leaves the footprint edge
			var probe := pos + step.normalized() * 2.5
			if not _blocked_at(probe, radius, feet_y):
				return step
	# axis slides as a last resort
	for step in [Vector3(flat.x, 0, 0), Vector3(0, 0, flat.z)]:
		if step.length() > 0.0001 and not _blocked_at(pos + step, radius, feet_y):
			return step
	return Vector3.ZERO

func _free_ground_pos(p: Vector3, radius: float) -> Vector3:
	if not _blocked_at(p, radius):
		return p
	for ring in [4.0, 8.0, 13.0, 19.0, 27.0, 38.0]:
		for i in range(12):
			var cand: Vector3 = p + Vector3(cos(i * TAU / 12.0), 0, sin(i * TAU / 12.0)) * float(ring)
			if not _blocked_at(cand, radius):
				return cand
	return p

func label3d(parent: Node, pos: Vector3, text: String, size_px := 96, color := Color.WHITE, billboard := false, rot_y := 0.0) -> Label3D:
	# v0.3: small plaques/nameplates only. double_sided OFF so text can
	# never read mirrored from behind (Ian's TIXE screenshot); callers on
	# south walls pass rot_y=PI to face into the room.
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = 0.0034 if billboard else clampf(0.0026 + float(size_px) * 0.000022, 0.0034, 0.0075)
	l.modulate = color
	l.outline_size = 6
	l.outline_modulate = Color(0, 0, 0, 0.8)
	l.double_sided = false
	l.shaded = false
	l.no_depth_test = false
	l.visibility_range_end = 34.0 if billboard else 95.0
	l.visibility_range_end_margin = 10.0
	l.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	l.position = pos
	l.rotation.y = rot_y
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(l)
	return l

func add_interact(pos: Vector3, radius: float, id: String, data := {}) -> void:
	interactables.append({"pos": pos, "radius": radius, "id": id, "data": data})

var sky_mat: ProceduralSkyMaterial
var clouds: Array = []
func _build_environment() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 190.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_split_1 = 0.08
	sun.directional_shadow_split_2 = 0.25
	sun.directional_shadow_split_3 = 0.55
	sun.shadow_opacity = 0.62
	sun.shadow_blur = 1.4
	sun.light_energy = 1.25
	sun.light_color = Color(1.0, 0.96, 0.88)
	add_child(sun)
	world_env = WorldEnvironment.new()
	var env_res := Environment.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.48, 0.85)
	sky_mat.sky_horizon_color = Color(0.72, 0.85, 0.95)
	sky_mat.sky_curve = 0.09
	sky_mat.sky_energy_multiplier = 1.15
	sky_mat.ground_bottom_color = Color(0.24, 0.3, 0.24)
	sky_mat.ground_horizon_color = Color(0.66, 0.76, 0.82)
	sky_mat.sun_angle_max = 18.0
	sky_mat.sun_curve = 0.06
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env_res.background_mode = Environment.BG_SKY
	env_res.sky = sky
	env_res.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env_res.ambient_light_energy = 0.85
	env_res.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env_res.fog_enabled = true
	env_res.fog_light_color = Color(0.7, 0.82, 0.92)
	env_res.fog_density = 0.0011
	env_res.fog_sky_affect = 0.35
	env_res.tonemap_mode = Environment.TONE_MAPPER_ACES
	env_res.tonemap_exposure = 0.96
	env_res.tonemap_white = 1.1
	env_res.adjustment_enabled = true
	env_res.adjustment_brightness = 1.02
	env_res.adjustment_contrast = 1.07
	env_res.adjustment_saturation = 1.08
	env_res.glow_enabled = true
	env_res.glow_intensity = 0.35
	env_res.glow_strength = 0.75
	env_res.glow_bloom = 0.08
	world_env.environment = env_res
	add_child(world_env)
	# drifting low-poly clouds (flattened sphere clusters, unshaded white)
	if mats.has("cloud"):
		mats["cloud"].transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mats["cloud"].shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in range(34):
		var cl := Node3D.new()
		cl.position = Vector3(rng.randf_range(-700, 700), rng.randf_range(115, 175), rng.randf_range(-700, 700))
		add_child(cl)
		for j in range(4):
			var puff := ball(cl, Vector3(j * rng.randf_range(7, 12) - 16, rng.randf_range(-1.5, 1.5), rng.randf_range(-5, 5)),
				Vector3(rng.randf_range(20, 38), rng.randf_range(4.5, 7), rng.randf_range(11, 18)), "cloud")
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		clouds.append(cl)
	marker = MeshInstance3D.new()
	_shared_meshes()
	marker.mesh = _sphere_mesh
	marker.material_override = _mat("marker", Color(1, 0.25, 0.25), 1.2)
	marker.scale = Vector3(1.2, 1.2, 1.2)
	marker.visible = false
	add_child(marker)

# ---------------------------------------------------------------- world gen
func _district_at(p: Vector3) -> String:
	if p.z > 900.0: return "Isla Verde Airstrip"
	if p.x > 285.0 and p.x < 398.0 and p.z < -165.0 and p.z > -460.0: return "Palmetto Swamp"
	if p.x > 380.0: return "River & Docks"
	if p.z > 430.0: return "Palmetto Airstrip"
	if p.x < -150.0 and p.z > 150.0: return "Motel Row"
	if p.x >= -150.0 and p.x <= 150.0 and p.z >= -150.0 and p.z <= 150.0: return "Downtown"
	if p.x > 150.0 and p.z > 150.0: return "Industrial"
	if p.x > 150.0 and p.z <= -150.0: return "Palmetto Park"
	if p.z < -150.0: return "The Suburbs"
	return "Palmetto Flats"

func _build_world() -> void:
	var w := Node3D.new(); w.name = "World"; add_child(w)
	_mark_static(w, 96.0)
	# ground + river + island
	box(w, Vector3(0, -0.5, 0), Vector3(1000, 1, 1000), "grass")
	_add_collider(Vector3(0, -0.5, 0), Vector3(1400, 1, 2600))
	box(w, Vector3(435, 0.02, 0), Vector3(110, 0.1, 1000), "water")
	box(w, Vector3(385, 0.03, 0), Vector3(14, 0.12, 1000), "sand")
	# island (international mission destination) far south
	box(w, Vector3(0, -0.4, 1500), Vector3(420, 1.2, 420), "sand")
	box(w, Vector3(0, 0.25, 1500), Vector3(340, 0.2, 340), "grass2")
	box(w, Vector3(0, 0.4, 1500), Vector3(24, 0.15, 300), "road")  # island runway N-S
	for i in range(7):
		box(w, Vector3(0, 0.5, 1380 + i * 40), Vector3(2, 0.05, 16), "white")
	label3d(w, Vector3(0, 14, 1330), "ISLA VERDE", 160, Color(1, 0.9, 0.4))
	for i in range(10):
		_tree(w, Vector3(rng.randf_range(-170, 170), 0, 1500 + rng.randf_range(-170, 170)))
	for i in range(6):
		var hx := -120.0 + i * 45.0
		box(w, Vector3(hx, 2.5, 1660), Vector3(14, 5, 12), ["cream", "pink", "teal", "yellow"][i % 4], true)
		box(w, Vector3(hx, 5.6, 1660), Vector3(16, 1.2, 14), "brick")
	add_interact(Vector3(30, 1, 1500), 6.0, "island_contact")
	# roads grid every 100m + pavements
	for i in range(-4, 5):
		var c := float(i * 100)
		box(w, Vector3(c, 0.04, 0), Vector3(14, 0.08, 920), "pavement")
		box(w, Vector3(c, 0.08, 0), Vector3(10, 0.08, 920), "road")
		box(w, Vector3(0, 0.04, c), Vector3(920, 0.08, 14), "pavement")
		box(w, Vector3(0, 0.08, c), Vector3(920, 0.08, 10), "road")
		for j in range(-9, 10):
			box(w, Vector3(c, 0.13, j * 48.0), Vector3(0.35, 0.02, 5), "yellow")
			box(w, Vector3(j * 48.0, 0.13, c), Vector3(5, 0.02, 0.35), "yellow")
		box(w, Vector3(c - 4.6, 0.12, 0), Vector3(0.28, 0.02, 920), "white")
		box(w, Vector3(c + 4.6, 0.12, 0), Vector3(0.28, 0.02, 920), "white")
		box(w, Vector3(0, 0.12, c - 4.6), Vector3(920, 0.02, 0.28), "white")
		box(w, Vector3(0, 0.12, c + 4.6), Vector3(920, 0.02, 0.28), "white")
	for ix in range(-4, 5):
		for iz in range(-4, 5):
			for s2 in range(5):
				box(w, Vector3(ix * 100.0 - 3.6 + s2 * 1.8, 0.14, iz * 100.0 + 8.6), Vector3(1.05, 0.03, 3.2), "white")
				box(w, Vector3(ix * 100.0 + 8.6, 0.14, iz * 100.0 - 3.6 + s2 * 1.8), Vector3(3.2, 0.03, 1.05), "white")
	# airstrip south edge (z 450..560) runway E-W
	box(w, Vector3(0, 0.05, 505), Vector3(760, 0.1, 120), "grass2")
	box(w, Vector3(0, 0.12, 505), Vector3(700, 0.1, 26), "road")
	for i in range(16):
		box(w, Vector3(-330 + i * 44, 0.2, 505), Vector3(18, 0.04, 2), "white")
	label3d(w, Vector3(-300, 10, 470), "PALMETTO AIRSTRIP", 128, Color(1, 0.9, 0.4))
	# park: pond, paths, benches
	cyl(w, Vector3(270, 0.1, -300), Vector3(90, 0.15, 70), "water")
	box(w, Vector3(270, 0.06, -300), Vector3(8, 0.06, 260), "sand")
	box(w, Vector3(270, 0.06, -300), Vector3(220, 0.06, 8), "sand")
	# filler buildings per block, avoiding roads and named-business plots (checked later by distance)
	var named_plots := _named_plot_positions()
	var palette := ["cream", "white", "brick", "teal", "pink", "yellow", "orange", "blue", "purple", "grey"]
	for bx in range(-4, 4):
		for bz in range(-4, 4):
			var cx := bx * 100.0 + 50.0
			var cz := bz * 100.0 + 50.0
			if cx > 340.0: continue  # river/park edge handled below
			var district := _district_at(Vector3(cx, 0, cz))
			if district == "Palmetto Park": continue
			for k in range(4):
				var px := cx + (26.0 if k % 2 == 0 else -26.0) + rng.randf_range(-4, 4)
				var pz := cz + (26.0 if k < 2 else -26.0) + rng.randf_range(-4, 4)
				var skip := false
				for np in named_plots:
					if Vector2(px, pz).distance_to(np) < 42.0:
						skip = true; break
				if skip: continue
				if district == "The Suburbs" or district == "Motel Row":
					_house(w, Vector3(px, 0, pz), palette[rng.randi() % palette.size()])
				elif district == "Downtown":
					var h := rng.randf_range(16, 42)
					box(w, Vector3(px, 0.4, pz), Vector3(31.2, 0.8, 31.2), "pavement", true)
					box(w, Vector3(px, h / 2.0, pz), Vector3(30, h, 30), palette[rng.randi() % palette.size()], true)
					box(w, Vector3(px, h + 0.35, pz), Vector3(31.6, 0.7, 31.6), "white")
					box(w, Vector3(px, h + 0.95, pz), Vector3(30.8, 0.55, 30.8), "roof")
					box(w, Vector3(px - 7, h + 1.9, pz - 5), Vector3(5, 1.5, 4), "grey")
					cyl(w, Vector3(px + 8, h + 2.1, pz + 6), Vector3(1.0, 1.9, 1.0), "chrome")
					_windows(w, Vector3(px, 0, pz), 30, h)
					counts.buildings += 1
				elif district == "Industrial":
					box(w, Vector3(px, 5, pz), Vector3(38, 10, 30), ["grey", "darkgrey", "blue", "orange"][rng.randi() % 4], true)
					box(w, Vector3(px, 10.45, pz), Vector3(39.6, 0.9, 31.6), "roof")
					box(w, Vector3(px, 3.4, pz + 15.15), Vector3(9, 6.8, 0.3), "chrome")
					for ri in range(5):
						box(w, Vector3(px, 1.0 + ri * 1.25, pz + 15.34), Vector3(9, 0.16, 0.1), "darkgrey")
					box(w, Vector3(px - 11, 1.1, pz + 17.5), Vector3(3.4, 2.2, 2.0), "green", true)
					counts.buildings += 1
				else:
					var h2 := rng.randf_range(8, 18)
					box(w, Vector3(px, h2 / 2.0, pz), Vector3(28, h2, 28), palette[rng.randi() % palette.size()], true)
					_windows(w, Vector3(px, 0, pz), 28, h2)
					counts.buildings += 1
	# park trees + scattered trees
	for i in range(90):
		_tree(w, Vector3(rng.randf_range(170, 370), 0, rng.randf_range(-440, -160)))
	for i in range(120):
		var tx := rng.randf_range(-440, 370); var tz := rng.randf_range(-440, 440)
		if absf(fmod(tx + 500.0, 100.0) - 50.0) < 38.0 and absf(fmod(tz + 500.0, 100.0) - 50.0) < 38.0:
			continue  # keep out of building plots roughly
		_tree(w, Vector3(tx, 0, tz))
	# palm-ish trees along river + motel row
	for i in range(26):
		_palm(w, Vector3(378, 0, -440 + i * 36.0))
	for i in range(14):
		_palm(w, Vector3(-440 + i * 22.0, 0, 405))
	# streetlights along roads
	for i in range(-4, 5):
		for j in range(-4, 5):
			_streetlight(w, Vector3(i * 100.0 + 7, 0, j * 100.0 + 30))
			_streetlight(w, Vector3(i * 100.0 + 30, 0, j * 100.0 + 7))
	# parked cars (simple, colourful)
	for i in range(46):
		var road_x := float(rng.randi_range(-4, 3) * 100)
		var car_pos := Vector3(road_x + 3.5, 0, rng.randf_range(-430, 430))
		if rng.randf() < 0.5:
			car_pos = Vector3(rng.randf_range(-430, 360), 0, float(rng.randi_range(-4, 4) * 100) + 3.5)
		_car(w, car_pos, palette[rng.randi() % palette.size()], rng.randf() < 0.5)
	# perimeter fence posts hint at town edge + welcome sign
	label3d(w, Vector3(-330, 9, 428), "PALMETTO FLATS\npop. 4,206 and falling", 110, Color(1, 0.95, 0.7))
	box(w, Vector3(-330, 3, 430), Vector3(1, 6, 1), "wood", true)
	box(w, Vector3(-318, 3, 430), Vector3(1, 6, 1), "wood", true)

func _named_plot_positions() -> Array:
	var out := []
	for d in BUSINESS_DEFS:
		out.append(Vector2(d[2], d[3]))
	for c in CUSTOMER_DEFS:
		out.append(Vector2(c[1], c[2]))
	out.append(Vector2(-330, 330))  # motel
	out.append(Vector2(250, 505))   # hangar
	out.append(Vector2(360, 60))    # marina
	out.append(Vector2(-385, 235)); out.append(Vector2(0, -100)); out.append(Vector2(322, -70))
	out.append(Vector2(330, 420)); out.append(Vector2(318, -178))
	return out

func _window_unit(w: Node, pos: Vector3, wd: float, ht: float, rot_y := 0.0) -> void:
	var n := Node3D.new(); n.position = pos; n.rotation.y = rot_y; w.add_child(n)
	box(n, Vector3(0, 0, 0), Vector3(wd + 0.36, ht + 0.36, 0.22), "white")
	box(n, Vector3(0, 0, 0.08), Vector3(wd, ht, 0.14), "window")
	box(n, Vector3(0, -ht / 2.0 - 0.28, 0.16), Vector3(wd + 0.55, 0.18, 0.42), "pavement")

func _windows(w: Node, base: Vector3, width: float, height: float) -> void:
	var floors := int(height / 4.0)
	for f in range(floors):
		for i in range(4):
			var off := -width / 2.0 + 5.0 + i * (width - 10.0) / 3.0
			_window_unit(w, Vector3(base.x + off, 2.6 + f * 4.0, base.z + width / 2.0 + 0.1), 2.3, 2.1)
			_window_unit(w, Vector3(base.x + off, 2.6 + f * 4.0, base.z - width / 2.0 - 0.1), 2.3, 2.1, PI)
		# AC units under a couple of windows per floor
		box(w, Vector3(base.x - width / 2.0 + 5.0, 1.15 + f * 4.0, base.z + width / 2.0 + 0.45), Vector3(1.5, 1.0, 0.8), "grey")

func _house(w: Node, pos: Vector3, mat_name: String) -> void:
	box(w, pos + Vector3(0, 0.35, 0), Vector3(16.8, 0.7, 13.8), "pavement", true)
	box(w, pos + Vector3(0, 2.9, 0), Vector3(16, 5.2, 13), mat_name, true)
	box(w, pos + Vector3(0, 5.65, 0), Vector3(16.7, 0.45, 13.7), "white")
	var r1 := box(w, pos + Vector3(0, 7.0, -3.4), Vector3(17.6, 0.42, 8.6), "roof")
	r1.rotation.x = 0.6
	var r2 := box(w, pos + Vector3(0, 7.0, 3.4), Vector3(17.6, 0.42, 8.6), "roof")
	r2.rotation.x = -0.6
	box(w, pos + Vector3(0, 8.65, 0), Vector3(17.6, 0.35, 0.8), "darkgrey")
	box(w, pos + Vector3(5.2, 8.2, -2.5), Vector3(1.3, 2.6, 1.3), "brick")
	# porch: slab, posts, flat roof, door with frame + step + porch light
	box(w, pos + Vector3(0, 0.28, 8.6), Vector3(9, 0.5, 4.2), "pavement")
	for sx in [-4.1, 4.1]:
		cyl(w, pos + Vector3(sx, 2.2, 10.2), Vector3(0.34, 4.0, 0.34), "white", true)
	box(w, pos + Vector3(0, 4.35, 8.8), Vector3(9.6, 0.35, 4.8), "roof")
	box(w, pos + Vector3(0, 2.05, 6.62), Vector3(2.7, 4.1, 0.3), "white")
	box(w, pos + Vector3(0, 1.95, 6.78), Vector3(2.1, 3.7, 0.24), "door_red")
	ball(w, pos + Vector3(0.78, 1.95, 7.0), Vector3(0.22, 0.22, 0.22), "gold")
	box(w, pos + Vector3(1.9, 3.1, 6.75), Vector3(0.42, 0.62, 0.3), "lamp")
	_window_unit(w, pos + Vector3(-4.9, 3.0, 6.62), 2.7, 2.3)
	_window_unit(w, pos + Vector3(4.9, 3.0, 6.62), 2.7, 2.3)
	for sx in [-6.9, -3.0, 3.0, 6.9]:
		box(w, pos + Vector3(sx, 3.0, 6.66), Vector3(0.62, 2.6, 0.16), "teal")
	_window_unit(w, pos + Vector3(-8.1, 3.0, 0), 2.5, 2.2, -PI / 2.0)
	_window_unit(w, pos + Vector3(8.1, 3.0, 0), 2.5, 2.2, PI / 2.0)
	box(w, pos + Vector3(0, 0.09, 13.5), Vector3(4.2, 0.14, 6.5), "pavement")
	for sx in [-6.4, 6.4]:
		ball(w, pos + Vector3(sx, 0.85, 7.6), Vector3(2.3, 1.6, 1.9), "leaf")
	box(w, pos + Vector3(3.4, 0.95, 12.6), Vector3(0.24, 1.9, 0.24), "wood")
	box(w, pos + Vector3(3.4, 2.05, 12.6), Vector3(1.15, 0.72, 0.85), "darkgrey")
	counts.houses += 1
	counts.buildings += 1

func _tree(w: Node, pos: Vector3) -> void:
	var trunk := cyl(w, pos + Vector3(0, 1.9, 0), Vector3(0.78, 3.8, 0.78), "trunk", true)
	trunk.rotation.z = rng.randf_range(-0.045, 0.045)
	for i in range(3):
		var br := cyl(w, pos + Vector3(sin(i * 2.1) * 0.9, 4.1, cos(i * 2.1) * 0.9), Vector3(0.34, 2.4, 0.34), "trunk")
		br.rotation.z = sin(i * 2.1) * 0.65
		br.rotation.x = cos(i * 2.1) * 0.65
	ball(w, pos + Vector3(0, 5.6, 0), Vector3(5.0, 4.4, 5.0), "leaf" if rng.randf() < 0.5 else "leaf2")
	ball(w, pos + Vector3(1.7, 6.7, 0.8), Vector3(3.4, 3.0, 3.4), "leaf2")
	ball(w, pos + Vector3(-1.8, 6.4, -0.7), Vector3(3.1, 2.8, 3.1), "leaf")
	ball(w, pos + Vector3(0.3, 7.6, -0.4), Vector3(2.7, 2.4, 2.7), "leaf2")
	counts.trees += 1

func _palm(w: Node, pos: Vector3) -> void:
	var lean := rng.randf_range(-0.09, 0.09)
	for i in range(4):
		var seg := cyl(w, pos + Vector3(lean * i * 2.2, 1.0 + i * 1.85, 0), Vector3(0.62 - i * 0.07, 2.0, 0.62 - i * 0.07), "trunk", i == 0)
		seg.rotation.z = lean
	var top := pos + Vector3(lean * 8.5, 8.1, 0)
	for i in range(8):
		var frond := box(w, top + Vector3(sin(i * TAU / 8.0) * 2.1, 0.55, cos(i * TAU / 8.0) * 2.1), Vector3(4.6, 0.14, 0.95), "leaf2")
		frond.rotation.y = -i * TAU / 8.0
		frond.rotation.z = 0.42
	for i in range(3):
		ball(w, top + Vector3(sin(i * 2.2) * 0.45, -0.35, cos(i * 2.2) * 0.45), Vector3(0.55, 0.55, 0.55), "brown")
	counts.trees += 1

func _streetlight(w: Node, pos: Vector3) -> void:
	cyl(w, pos + Vector3(0, 0.35, 0), Vector3(0.85, 0.7, 0.85), "pavement")
	cyl(w, pos + Vector3(0, 3.4, 0), Vector3(0.26, 6.8, 0.26), "darkgrey", true)
	var arm := box(w, pos + Vector3(0.85, 6.85, 0), Vector3(1.9, 0.2, 0.24), "darkgrey")
	arm.rotation.z = 0.06
	box(w, pos + Vector3(1.75, 6.78, 0), Vector3(1.05, 0.3, 0.55), "darkgrey")
	box(w, pos + Vector3(1.75, 6.6, 0), Vector3(0.9, 0.14, 0.42), "lamp")
	counts.lights += 1

func _car_body(parent: Node, mat_name: String) -> Node3D:
	var car := Node3D.new()
	parent.add_child(car)
	box(car, Vector3(0, 0.62, 0), Vector3(2.05, 0.72, 4.7), mat_name)
	var hood := box(car, Vector3(0, 0.98, -1.85), Vector3(1.95, 0.34, 1.35), mat_name)
	hood.rotation.x = 0.1
	var trunk_lid := box(car, Vector3(0, 1.02, 1.95), Vector3(1.95, 0.36, 1.05), mat_name)
	trunk_lid.rotation.x = -0.07
	box(car, Vector3(0, 1.32, 0.05), Vector3(1.82, 0.78, 2.35), "glass")
	box(car, Vector3(0, 1.76, 0.05), Vector3(1.7, 0.16, 2.05), mat_name)
	for sx in [-0.88, 0.88]:
		for sz in [-1.02, 1.12]:
			var pillar := box(car, Vector3(sx, 1.34, sz), Vector3(0.14, 0.85, 0.2), mat_name)
			pillar.rotation.x = 0.32 if sz < 0 else -0.32
		box(car, Vector3(sx * 1.14, 1.28, -1.05), Vector3(0.34, 0.24, 0.14), mat_name)
		box(car, Vector3(sx, 0.72, 0.35), Vector3(0.06, 0.1, 0.55), "chrome")
	box(car, Vector3(0, 0.48, -2.42), Vector3(2.05, 0.42, 0.24), "chrome")
	box(car, Vector3(0, 0.48, 2.42), Vector3(2.05, 0.42, 0.24), "chrome")
	box(car, Vector3(0, 0.82, -2.38), Vector3(1.25, 0.34, 0.14), "black")
	for sx in [-0.72, 0.72]:
		box(car, Vector3(sx, 0.84, -2.4), Vector3(0.52, 0.3, 0.14), "headlight")
		box(car, Vector3(sx, 0.88, 2.4), Vector3(0.52, 0.28, 0.14), "taillight")
	box(car, Vector3(0, 0.5, 2.56), Vector3(0.85, 0.42, 0.06), "white")
	for sx in [-0.92, 0.92]:
		for sz in [-1.55, 1.55]:
			var wheel := cyl(car, Vector3(sx, 0.42, sz), Vector3(0.84, 0.34, 0.84), "tyre")
			wheel.rotation.z = PI / 2.0
			var hub := cyl(car, Vector3(sx * 1.03, 0.42, sz), Vector3(0.44, 0.38, 0.44), "chrome")
			hub.rotation.z = PI / 2.0
	return car

func _car(w: Node, pos: Vector3, mat_name: String, along_z: bool) -> void:
	var holder := Node3D.new()
	holder.position = pos
	if not along_z:
		holder.rotation.y = PI / 2.0
	w.add_child(holder)
	_car_body(holder, mat_name)
	_add_collider(pos + Vector3(0, 0.8, 0), Vector3(2.1, 1.6, 4.7) if along_z else Vector3(4.7, 1.6, 2.1))

# ---------------------------------------------------------------- businesses
# [id, name, x, z, kind, open_h, close_h, keeper, colour, buy_price, daily_income, wash_per_day]
const BUSINESS_DEFS := [
	["grow", "Palmetto Grow Supply", -250, 250, "grow", 8, 20, "Fern", "green", 0, 0, 0],
	["grow2", "Bulk Barn Grow Co-op", 250, 250, "grow2", 6, 14, "Hoss", "orange", 0, 0, 0],
	["hardware", "Flats Hardware & Feed", -50, 50, "hardware", 8, 19, "Walter", "orange", 0, 0, 0],
	["convenience", "Gator Gas & Go", -350, 50, "convenience", 0, 24, "Jit", "red", 0, 0, 0],
	["pharmacy", "Sunshine Rx", 50, -50, "pharmacy", 8, 22, "Dr. Lin", "white", 0, 0, 0],
	["pawn", "Lucky Pawn & Loan", -50, -50, "pawn", 9, 18, "Sal", "gold", 6000, 140, 900],
	["laundromat", "Spin Cycle Suds", -250, 350, "laundromat", 0, 24, "Rosa", "teal", 3500, 110, 700],
	["carwash", "Suds & Shine Car Wash", 250, 350, "carwash", 7, 21, "Dre", "blue", 5000, 160, 1000],
	["diner", "Daisy's Waffle Barn", 50, 50, "diner", 6, 22, "Daisy", "pink", 0, 0, 0],
	["bar", "The Rusty Anchor Bar", -50, 250, "bar", 16, 26, "Anchor Annie", "brown", 0, 0, 0],
	["realty", "Palmetto Realty", 50, -150, "realty", 9, 17, "Agent Brooks", "blue", 0, 0, 0],
	["bank", "First Palmetto Bank", -50, -150, "bank", 9, 16, "Ms. Okafor", "grey", 0, 0, 0],
	["casino", "Golden Palmetto Casino", 150, 50, "casino", 10, 26, "Vince", "purple", 20000, 500, 3000],
	["stripclub", "The Velvet Palmetto", 150, -50, "stripclub", 18, 27, "Madame Pearl", "pink", 12000, 320, 1800],
	["athletic", "Palmetto Athletic Club", -150, 50, "athletic", 5, 23, "Coach Dana", "teal", 0, 0, 0],
	["marina", "Palmetto Marina", 355, 60, "marina", 7, 19, "Captain Ruiz", "blue", 0, 0, 0],
	["hangar", "Palmetto Air Hangar", 250, 465, "hangar", 6, 20, "Skyler", "grey", 0, 0, 0],
	["police", "Palmetto Police Station", -150, -50, "police", 0, 24, "Desk Sgt. Ruiz", "cop", 0, 0, 0],
	["motel_office", "Sunset Palms Motel", -295, 330, "motel_office", 0, 24, "Bà Kim", "yellow", 0, 0, 0],
	["speakeasy", "The Back Room", -50, 292, "speakeasy", 19, 27, "Whisper", "purple", 0, 0, 0],
	["gunstore", "Palmetto Arms & Ammo", 250, 150, "gunstore", 9, 20, "Big Earl", "darkgrey", 0, 0, 0],
	["cardealer", "Palmetto Auto Sales", 250, 50, "cardealer", 9, 19, "Slick Rick", "orange", 0, 0, 0],
	["clothing", "Threads & Thrift", -150, 150, "clothing", 9, 20, "Maya", "pink", 0, 0, 0],
	["barber", "Sharp Cuts Barber & Tattoo", 150, 150, "barber", 9, 20, "Ink", "purple", 0, 0, 0],
	["courthouse", "Palmetto Courthouse & Jail", -150, -150, "courthouse", 8, 17, "Clerk Davis", "cream", 0, 0, 0],
	["townhall", "Palmetto Town Hall", 150, -150, "townhall", 8, 17, "Mayor's Aide", "white", 0, 0, 0],
]
const STORE_STOCK := {
	"grow": ["seed:Palmetto Purple", "seed:Sunshine Haze", "seed:Swamp Gas", "soil", "pot", "nutrients", "ph_kit", "baggies", "ing:Mint Leaves", "ing:Lavender", "ing:Citrus Peel", "light_cfl", "light_led", "light_pro", "tent_small", "tent_large", "fan_osc", "exhaust_filter", "humidifier", "dehumidifier", "co2_tank", "drip_kit", "hydro_dwc", "reservoir", "ph_meter", "nutrient_line", "soil_premium", "pots_large", "trellis", "shears", "loupe", "curing_jars", "vac_sealer", "scales_pro"],
	"grow2": ["gummy_depositor", "bottling_line", "rosin_plates", "cartridge_filler", "fume_hood", "tablet_press", "blister_sealer", "coffee_roaster", "display_shelves", "seed:Palmetto Purple", "seed:Sunshine Haze", "seed:Swamp Gas", "seed:Mango Mirage", "soil", "nutrients", "baggies", "ing:Chili Pepper", "ing:Banana", "light_hps", "light_led", "room_buildout", "greenhouse", "ac_unit", "heater", "trim_machine", "label_printer", "generator", "solar", "breaker_panel", "press_pro", "lab_bench_pro"],
	"hardware": ["hand_press", "soap_cutter", "candle_melter", "grinder", "fridge_freezer", "drying_rack", "grow_light", "shelf", "safe", "pot", "soil", "nutrients", "wax", "soap_base", "carrier_oil", "rod_basic", "bait", "bait_lure", "lockpick", "scrap", "pet_food", "backpack", "fan_osc", "heater", "watering_can", "shears", "trellis", "stove_pro", "mixer_pro", "generator", "breaker_panel", "solar", "tent_small"],
	"convenience": ["baggies", "food", "drink", "flour", "sugar", "cocoa", "lemon", "coffee", "ing:Energy Soda", "ing:Donut", "ing:Chocolate", "ing:Banana", "pet_food", "bait"],
	"pharmacy": ["candy_thermometer", "precision_scales", "filtration_kit", "storage_safe", "ing:Energy Soda", "ing:Mint Leaves", "ing:Lavender", "ing:Citrus Peel", "ing:Chocolate", "carrier_oil", "wax", "soap_base", "drink", "food", "ph_kit", "pet_food", "pet_med"],
	"pawn": ["skateboard", "valuable", "drying_rack", "grow_light", "lockpick", "scrap", "flipper", "rod_pro"],
	"speakeasy": ["seed:Mango Mirage", "ing:Chocolate", "ing:Lavender", "ing:Chili Pepper", "valuable", "precursor_a", "precursor_b"],
	"diner": ["food", "drink", "flour", "sugar", "cocoa", "coffee", "lemon", "ing:Donut", "ing:Banana"],
	"bar": ["drink", "food", "ing:Chili Pepper"],
	"stripclub": ["drink", "food"],
	"casino": ["drink", "food"],
	"athletic": ["drink", "food"],
	"marina": ["food", "drink", "bait", "bait_shrimp", "bait_lure", "bait_live", "rod_basic", "rod_pro", "rod_deep", "cooler", "pet_food", "valuable"],
	"hangar": ["food", "drink"],
}
const PRICE_MULT := {"grow": 1.0, "grow2": 0.8, "hardware": 1.0, "convenience": 1.25, "pharmacy": 1.1,
	"pawn": 0.85, "speakeasy": 1.6, "diner": 1.0, "bar": 1.3, "stripclub": 1.8, "casino": 1.5,
	"athletic": 1.1, "marina": 1.2, "hangar": 1.2}

func _item_base_price(key: String) -> int:
	if EQUIPMENT.has(key):
		return int(EQUIPMENT[key].price)
	if key.begins_with("seed:"):
		return int(STRAINS[key.substr(5)].seed_price)
	if key.begins_with("ing:"):
		return int(INGREDIENTS[key.substr(4)].price)
	return int(ITEMS[key].price)

func _item_display_name(key: String) -> String:
	if EQUIPMENT.has(key):
		return str(EQUIPMENT[key].name) + " [" + str(EQUIPMENT[key].cat) + ", " + str(int(EQUIPMENT[key].watts)) + "W]"
	if key.begins_with("seed:"):
		return key.substr(5) + " Seeds"
	if key.begins_with("ing:"):
		return key.substr(4)
	return ITEMS[key].name

func _restock(b: Dictionary) -> void:
	b.stock = {}
	if STORE_STOCK.has(b.kind):
		for key in STORE_STOCK[b.kind]:
			b.stock[key] = rng.randi_range(4, 12) if _item_base_price(key) < 50 else rng.randi_range(1, 3)

func _is_open(b: Dictionary) -> bool:
	var h := time_hours
	var o := float(b.open_h); var c := float(b.close_h)
	if c > 24.0:
		return h >= o or h < c - 24.0
	return h >= o and h < c

func _build_businesses() -> void:
	var w := Node3D.new(); w.name = "Businesses"; add_child(w)
	_mark_static(w, 96.0)
	var idx := 0
	for d in BUSINESS_DEFS:
		var b := {"id": d[0], "name": d[1], "pos": Vector3(d[2], 0, d[3]), "kind": d[4],
			"open_h": d[5], "close_h": d[6], "keeper": d[7], "color": d[8],
			"buy_price": d[9], "daily_income": d[10], "wash_rate": d[11],
			"district": _district_at(Vector3(d[2], 0, d[3])), "stock": {}, "interior": Vector3.ZERO, "door": Vector3.ZERO}
		businesses.append(b)
		_restock(b)
		if b.id == "speakeasy":
			# hidden: no sign, plain back door behind the bar
			box(w, b.pos + Vector3(0, 1.7, 0), Vector3(2.4, 3.4, 0.4), "darkgrey")
			b.door = b.pos + Vector3(0, 1, 2.5)
			add_interact(b.door, 3.2, "door", {"business": b.id})
			idx += 1
			continue
		var h := 9.0 if b.kind in ["casino", "bank", "police", "athletic"] else 6.5
		var bw := 34.0; var bd := 26.0
		if b.kind == "hangar":
			bw = 44.0; bd = 30.0; h = 11.0
		box(w, b.pos + Vector3(0, 0.4, 0), Vector3(bw + 1.2, 0.8, bd + 1.2), "pavement", true)
		box(w, b.pos + Vector3(0, h / 2.0, 0), Vector3(bw, h, bd), b.color, true)
		box(w, b.pos + Vector3(0, h + 0.35, 0), Vector3(bw + 1.6, 0.7, bd + 1.6), "white")
		box(w, b.pos + Vector3(0, h + 0.95, 0), Vector3(bw + 0.6, 0.55, bd + 0.6), "roof")
		for sx in [-bw / 2.0 + 0.4, bw / 2.0 - 0.4]:
			box(w, b.pos + Vector3(sx, h / 2.0, bd / 2.0 + 0.18), Vector3(1.1, h, 0.5), "white")
		# roof AC units + vent
		box(w, b.pos + Vector3(-bw / 4.0, h + 1.75, -2), Vector3(4.2, 1.6, 3.2), "grey")
		cyl(w, b.pos + Vector3(bw / 4.0, h + 1.9, 2), Vector3(0.9, 1.9, 0.9), "chrome")
		# storefront: framed windows, glass door, awning on posts
		for i in range(5):
			if i == 2: continue
			_window_unit(w, b.pos + Vector3(-bw / 2.0 + 5 + i * (bw - 10) / 4.0, 2.7, bd / 2.0 + 0.1), 3.3, 3.0)
		box(w, b.pos + Vector3(0, 2.05, bd / 2.0 + 0.14), Vector3(3.7, 4.1, 0.32), "white")
		box(w, b.pos + Vector3(0, 1.95, bd / 2.0 + 0.3), Vector3(3.0, 3.8, 0.22), "glass")
		box(w, b.pos + Vector3(0, 1.95, bd / 2.0 + 0.44), Vector3(0.18, 3.8, 0.1), "chrome")
		ball(w, b.pos + Vector3(0.55, 1.95, bd / 2.0 + 0.52), Vector3(0.24, 0.24, 0.24), "chrome")
		var awn := box(w, b.pos + Vector3(0, 4.55, bd / 2.0 + 1.9), Vector3(bw * 0.82, 0.32, 3.9), "darkgrey")
		awn.rotation.x = 0.16
		for sx in [-bw * 0.38, bw * 0.38]:
			cyl(w, b.pos + Vector3(sx, 2.15, bd / 2.0 + 3.5), Vector3(0.24, 4.3, 0.24), "darkgrey", true)
		# pavement, parking bays with lines + bumpers, planters, dumpster
		box(w, b.pos + Vector3(0, 0.07, bd / 2.0 + 4.2), Vector3(bw * 0.95, 0.12, 6.5), "pavement")
		box(w, b.pos + Vector3(0, 0.05, bd / 2.0 + 11.5), Vector3(bw * 0.95, 0.09, 8), "road")
		for i in range(6):
			box(w, b.pos + Vector3(-bw * 0.42 + i * bw * 0.168, 0.12, bd / 2.0 + 11.5), Vector3(0.28, 0.04, 7.6), "white")
			box(w, b.pos + Vector3(-bw * 0.42 + i * bw * 0.168 + bw * 0.08, 0.28, bd / 2.0 + 8.1), Vector3(2.6, 0.42, 0.5), "pavement")
		for sx in [-bw / 2.0 + 2.2, bw / 2.0 - 2.2]:
			box(w, b.pos + Vector3(sx, 0.5, bd / 2.0 + 2.6), Vector3(2.6, 1.0, 1.4), "brick")
			ball(w, b.pos + Vector3(sx, 1.35, bd / 2.0 + 2.6), Vector3(2.5, 1.5, 1.5), "leaf")
		box(w, b.pos + Vector3(bw / 2.0 + 2.6, 1.05, bd / 2.0 - 2), Vector3(3.4, 2.1, 2.0), "green", true)
		box(w, b.pos + Vector3(bw / 2.0 + 2.6, 2.2, bd / 2.0 - 2), Vector3(3.55, 0.24, 2.15), "darkgrey")
		_sign_board(w, b, h, bd)
		if b.buy_price > 0:
			label3d(w, b.pos + Vector3(12, 4.5, bd / 2.0 + 1), "FOR SALE $" + str(b.buy_price), 72, Color(0.5, 1, 0.6), true)
		b.door = b.pos + Vector3(0, 1, bd / 2.0 + 2.6)
		add_interact(b.door, 3.6, "door", {"business": b.id})
		counts.buildings += 1
		idx += 1
	# motel building (your room door) + sign
	box(w, Vector3(-330, 0.4, 330), Vector3(41.2, 0.8, 19.2), "pavement", true)
	box(w, Vector3(-330, 3.2, 330), Vector3(40, 6.4, 18), "cream", true)
	box(w, Vector3(-330, 6.65, 330), Vector3(41.6, 0.55, 19.6), "white")
	box(w, Vector3(-330, 7.25, 330), Vector3(42, 0.7, 20), "roof")
	box(w, Vector3(-338, 8.3, 326), Vector3(4.5, 1.5, 3.4), "grey")
	# covered walkway on pillars + balcony rail line
	box(w, Vector3(-330, 4.55, 341.6), Vector3(41, 0.35, 5.4), "teal")
	for i in range(9):
		cyl(w, Vector3(-349 + i * 4.75, 2.2, 343.9), Vector3(0.34, 4.4, 0.34), "white", true)
	box(w, Vector3(-330, 0.12, 341.6), Vector3(41, 0.2, 5.6), "pavement")
	for i in range(6):
		_window_unit(w, Vector3(-346 + i * 6.4, 2.55, 339.12), 2.5, 2.4)
		box(w, Vector3(-343 + i * 6.4, 1.95, 339.14), Vector3(2.3, 3.9, 0.26), "white")
		box(w, Vector3(-343 + i * 6.4, 1.9, 339.3), Vector3(1.85, 3.65, 0.2), "door_teal")
		ball(w, Vector3(-342.35 + i * 6.4, 1.9, 339.48), Vector3(0.2, 0.2, 0.2), "gold")
		box(w, Vector3(-343 + i * 6.4, 4.15, 339.25), Vector3(1.15, 0.55, 0.16), "darkgrey")
		var room_no := label3d(w, Vector3(-343 + i * 6.4, 4.15, 339.38), str(101 + i), 56, Color(1, 0.92, 0.65))
		room_no.pixel_size = 0.0048
		box(w, Vector3(-346 + i * 6.4, 0.85, 339.55), Vector3(1.7, 1.05, 0.8), "grey")
		ball(w, Vector3(-349.5 + i * 6.4, 0.8, 342.8), Vector3(1.9, 1.35, 1.5), "leaf")
	_sign_board(w, {"name": "Sunset Palms Motel", "kind": "motel_office", "pos": Vector3(-330, 0, 330), "color": "pink", "open_h": 0, "close_h": 24}, 6.4, 18.0)
	box(w, Vector3(-330, 0.06, 350), Vector3(46, 0.1, 11), "road")
	for i in range(7):
		box(w, Vector3(-348 + i * 6.0, 0.13, 350), Vector3(0.28, 0.04, 9.5), "white")
		box(w, Vector3(-345 + i * 6.0, 0.26, 345.9), Vector3(2.7, 0.4, 0.5), "pavement")
	add_interact(Vector3(-330, 1, 341.5), 3.6, "door", {"business": "motel_room"})
	counts.buildings += 1
	# purchasable house + warehouse exteriors
	_house(w, Vector3(-250, 0, -250), "yellow")
	label3d(w, Vector3(-250, 8, -242), "FOR SALE $2,500", 80, Color(0.5, 1, 0.6), true)
	add_interact(Vector3(-250, 1, -241), 3.6, "door", {"business": "house"})
	box(w, Vector3(350, 6, 250), Vector3(42, 12, 34), "grey", true)
	box(w, Vector3(350, 12.6, 250), Vector3(44, 1.2, 36), "darkgrey")
	label3d(w, Vector3(350, 15, 268), "WAREHOUSE - FOR SALE $7,500", 100, Color(1, 0.92, 0.55))
	add_interact(Vector3(350, 1, 269), 3.6, "door", {"business": "warehouse"})
	counts.buildings += 1
	# marina docks + boats, gas pumps, ATM, plane prop
	for i in range(5):
		box(w, Vector3(398, 0.5, 20 + i * 22), Vector3(26, 0.5, 4), "wood", true)
	for i in range(6):
		_boat_prop(w, Vector3(412, 0.2, 14 + i * 20), ["white", "red", "blue", "yellow"][i % 4])
	add_interact(Vector3(395, 1, 60), 5.0, "boat")
	for i in range(3):
		box(w, Vector3(-335 + i * 8, 1.1, 68), Vector3(1.4, 2.2, 1), "red", true)
	box(w, Vector3(-50, 1.2, -132), Vector3(1.6, 2.4, 1), "blue", true)
	label3d(w, Vector3(-50, 3.4, -132), "ATM", 80, Color(0.6, 0.9, 1), true)
	add_interact(Vector3(-50, 1, -130), 3.2, "atm")
	_plane_prop(w, Vector3(150, 0, 478))
	add_interact(Vector3(150, 1, 478), 7.0, "plane")
	label3d(w, Vector3(228, 6, 482), "MISSION BOARD", 80, Color(1, 0.9, 0.5), true)
	box(w, Vector3(228, 2, 484), Vector3(6, 4, 0.5), "wood", true)
	add_interact(Vector3(228, 1, 481), 4.0, "mission_board")

func _boat_prop(parent: Node, pos: Vector3, mat_name: String) -> Node3D:
	var n := Node3D.new(); n.position = pos; parent.add_child(n)
	box(n, Vector3(0, 0.5, 0), Vector3(3.2, 1.0, 8), mat_name)
	box(n, Vector3(0, 1.2, -0.6), Vector3(2.4, 0.9, 3.2), "white")
	box(n, Vector3(0, 1.9, -0.6), Vector3(2.2, 0.7, 2.6), "glass")
	return n

func _plane_prop(parent: Node, pos: Vector3) -> Node3D:
	var n := Node3D.new(); n.position = pos; parent.add_child(n)
	var body := cyl(n, Vector3(0, 1.6, 0), Vector3(1.7, 9, 1.7), "white")
	body.rotation.x = PI / 2.0
	box(n, Vector3(0, 2.1, 0.4), Vector3(11, 0.25, 2.0), "red")
	box(n, Vector3(0, 2.6, 4.2), Vector3(4.4, 0.22, 1.4), "red")
	box(n, Vector3(0, 3.2, 4.2), Vector3(0.25, 1.8, 1.4), "red")
	box(n, Vector3(0, 2.3, -2.6), Vector3(1.5, 0.9, 2.0), "glass")
	cyl(n, Vector3(0, 1.6, -4.7), Vector3(2.6, 0.18, 0.35), "black").rotation.z = PI / 2.0
	for sx in [-1.1, 1.1]:
		ball(n, Vector3(sx, 0.45, 0.6), Vector3(0.9, 0.9, 0.9), "black")
	ball(n, Vector3(0, 0.4, -3.4), Vector3(0.7, 0.7, 0.7), "black")
	return n

# ---------------------------------------------------------------- interiors
var interior_seq := 0
func _interior_origin() -> Vector3:
	var o := Vector3(2000 + interior_seq * 80, 0, 0)
	interior_seq += 1
	counts.interiors += 1
	return o

func _room_shell(o: Vector3, wdt: float, dep: float, hgt: float, wall_mat: String, floor_mat := "floor") -> Node3D:
	var r := Node3D.new(); r.position = o; add_child(r)
	_mark_static(r, 24.0)
	box(r, Vector3(0, -0.25, 0), Vector3(wdt, 0.5, dep), floor_mat, true)
	box(r, Vector3(0, 0.03, 0), Vector3(wdt * 0.52, 0.06, dep * 0.5), "rug")
	box(r, Vector3(0, hgt + 0.25, 0), Vector3(wdt, 0.5, dep), "ceiling")
	var wm := "wallpaper" if wall_mat in ["cream", "white"] else wall_mat
	box(r, Vector3(0, hgt / 2.0, -dep / 2.0), Vector3(wdt, hgt, 0.5), wm, true)
	box(r, Vector3(0, hgt / 2.0, dep / 2.0), Vector3(wdt, hgt, 0.5), wm, true)
	box(r, Vector3(-wdt / 2.0, hgt / 2.0, 0), Vector3(0.5, hgt, dep), wm, true)
	box(r, Vector3(wdt / 2.0, hgt / 2.0, 0), Vector3(0.5, hgt, dep), wm, true)
	# wainscot stripe + baseboards + crown moulding
	for sz in [-dep / 2.0 + 0.32, dep / 2.0 - 0.32]:
		box(r, Vector3(0, 0.55, sz), Vector3(wdt - 0.6, 1.1, 0.14), "wood")
		box(r, Vector3(0, 0.14, sz), Vector3(wdt - 0.6, 0.28, 0.2), "white")
		box(r, Vector3(0, hgt - 0.22, sz), Vector3(wdt - 0.6, 0.3, 0.2), "white")
	for sx in [-wdt / 2.0 + 0.32, wdt / 2.0 - 0.32]:
		box(r, Vector3(sx, 0.55, 0), Vector3(0.14, 1.1, dep - 0.6), "wood")
		box(r, Vector3(sx, 0.14, 0), Vector3(0.2, 0.28, dep - 0.6), "white")
	# framed wall art + clock on side walls
	for i in range(2):
		var az := -dep / 4.0 + i * dep / 2.0
		box(r, Vector3(-wdt / 2.0 + 0.36, 2.7, az), Vector3(0.14, 1.7, 2.3), "wood")
		box(r, Vector3(-wdt / 2.0 + 0.45, 2.7, az), Vector3(0.1, 1.45, 2.0), ["teal", "orange", "pink", "blue"][(i + int(o.x) / 80) % 4])
	var clock := cyl(r, Vector3(wdt / 2.0 - 0.36, 3.3, 0), Vector3(0.95, 0.14, 0.95), "white")
	clock.rotation.z = PI / 2.0
	# ceiling light fixtures with shades + warm omni
	for i in range(3):
		var lx := -wdt / 4.0 + i * wdt / 4.0
		cyl(r, Vector3(lx, hgt - 0.3, 0), Vector3(0.12, 0.55, 0.12), "darkgrey")
		var shade := cyl(r, Vector3(lx, hgt - 0.72, 0), Vector3(1.5, 0.55, 1.5), "lamp")
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var omni := OmniLight3D.new()
	omni.position = Vector3(0, hgt - 1.0, 0)
	omni.omni_range = 30.0
	omni.light_energy = 1.05
	omni.light_color = Color(1.0, 0.9, 0.76)
	omni.shadow_enabled = false
	r.add_child(omni)
	return r

func _shelf_row(r: Node, pos: Vector3, rot_y: float, color_mats: Array) -> void:
	var s := Node3D.new(); s.position = pos; s.rotation.y = rot_y; r.add_child(s)
	for sx in [-3.0, 3.0]:
		box(s, Vector3(sx, 1.15, 0), Vector3(0.22, 2.3, 0.9), "darkgrey")
	box(s, Vector3(0, 2.32, 0), Vector3(6.3, 0.2, 0.95), "darkgrey")
	for lvl in range(3):
		box(s, Vector3(0, 0.28 + lvl * 0.72, 0), Vector3(6.2, 0.14, 0.92), "wood")
		for i in range(6):
			var hgt := 0.42 + float((lvl * 6 + i) % 3) * 0.09
			box(s, Vector3(-2.5 + i * 1.0, 0.35 + lvl * 0.72 + hgt / 2.0, 0.08), Vector3(0.55, hgt, 0.45),
				color_mats[(lvl * 6 + i) % color_mats.size()])
			box(s, Vector3(-2.5 + i * 1.0, 0.35 + lvl * 0.72 + hgt + 0.05, 0.08), Vector3(0.4, 0.1, 0.34), "white")

func _npc_body(parent: Node, pos: Vector3, shirt: String, skin: String, hat_mat := "") -> Node3D:
	var n := Node3D.new(); n.position = pos; parent.add_child(n)
	var pants: String = ["darkgrey", "blue", "brown", "black"][abs(hash(shirt + skin)) % 4]
	var hair: String = ["hair_black", "hair_brown", "hair_blond", "hair_grey"][abs(hash(skin + shirt)) % 4]
	for sx in [-0.22, 0.22]:
		box(n, Vector3(sx, 0.48, 0), Vector3(0.34, 0.96, 0.38), pants)
		box(n, Vector3(sx, 0.09, 0.1), Vector3(0.36, 0.18, 0.62), "white" if sx < 0 else "black")
	box(n, Vector3(0, 1.28, 0), Vector3(0.88, 0.88, 0.52), shirt)
	box(n, Vector3(0, 1.05, 0.28), Vector3(0.9, 0.16, 0.06), "white")
	box(n, Vector3(0, 0.9, 0), Vector3(0.9, 0.14, 0.54), "black")
	for sx in [-0.6, 0.6]:
		var arm := box(n, Vector3(sx, 1.22, 0), Vector3(0.27, 0.82, 0.32), shirt)
		arm.rotation.z = 0.1 if sx < 0 else -0.1
		ball(n, Vector3(sx * 1.08, 0.76, 0), Vector3(0.26, 0.3, 0.26), skin)
	ball(n, Vector3(0, 2.0, 0), Vector3(0.62, 0.7, 0.62), skin)
	var hair_cap := ball(n, Vector3(0, 2.18, -0.06), Vector3(0.66, 0.5, 0.66), hair)
	hair_cap.rotation.x = -0.25
	for sx in [-0.14, 0.14]:
		ball(n, Vector3(sx, 2.04, 0.3), Vector3(0.09, 0.11, 0.06), "black")
	ball(n, Vector3(0, 1.92, 0.33), Vector3(0.13, 0.16, 0.12), skin)
	box(n, Vector3(0, 1.8, 0.3), Vector3(0.24, 0.05, 0.05), "red")
	if hat_mat != "":
		cyl(n, Vector3(0, 2.36, 0), Vector3(0.74, 0.24, 0.74), hat_mat)
		box(n, Vector3(0, 2.26, 0.42), Vector3(0.66, 0.08, 0.5), hat_mat)
	counts.npcs += 1
	return n

# ---- v0.3 detailed interior props (assembled primitives, original) ----
func _prop_bed(r: Node, pos: Vector3, rot_y := 0.0) -> void:
	var n := Node3D.new(); n.position = pos; n.rotation.y = rot_y; r.add_child(n)
	box(n, Vector3(0, 0.32, 0), Vector3(3.2, 0.5, 5.2), "wood", true)
	box(n, Vector3(0, 0.95, -2.55), Vector3(3.2, 1.7, 0.28), "wood")
	box(n, Vector3(0, 0.68, 2.55), Vector3(3.2, 0.9, 0.24), "wood")
	box(n, Vector3(0, 0.72, 0), Vector3(3.0, 0.42, 4.9), "white")
	box(n, Vector3(0, 0.88, 0.85), Vector3(3.05, 0.3, 3.3), "bedding")
	box(n, Vector3(0, 0.98, -0.75), Vector3(3.05, 0.16, 0.7), "teal")
	for sx in [-0.78, 0.78]:
		var pillow := box(n, Vector3(sx, 1.0, -1.95), Vector3(1.3, 0.34, 0.95), "white")
		pillow.rotation.x = -0.18

func _prop_sofa(r: Node, pos: Vector3, rot_y := 0.0) -> void:
	var n := Node3D.new(); n.position = pos; n.rotation.y = rot_y; r.add_child(n)
	box(n, Vector3(0, 0.55, 0), Vector3(5.0, 0.85, 2.1), "sofa", true)
	box(n, Vector3(0, 1.25, -0.82), Vector3(5.0, 1.25, 0.55), "sofa")
	for sx in [-2.35, 2.35]:
		box(n, Vector3(sx, 0.95, 0), Vector3(0.62, 1.35, 2.1), "sofa")
	for sx in [-1.15, 1.15]:
		box(n, Vector3(sx, 0.92, 0.18), Vector3(2.0, 0.34, 1.55), "purple")
		var back_c := box(n, Vector3(sx, 1.35, -0.48), Vector3(2.0, 0.95, 0.34), "purple")
		back_c.rotation.x = -0.14
	box(n, Vector3(-0.4, 1.18, -0.2), Vector3(0.85, 0.85, 0.28), "orange")

func _prop_tv(r: Node, pos: Vector3, rot_y := 0.0) -> void:
	var n := Node3D.new(); n.position = pos; n.rotation.y = rot_y; r.add_child(n)
	box(n, Vector3(0, 0.45, 0), Vector3(4.2, 0.9, 1.1), "wood", true)
	box(n, Vector3(0, 1.75, -0.2), Vector3(3.7, 2.1, 0.22), "black")
	if not mats.has("tv_screen"):
		_mat("tv_screen", Color(0.1, 0.22, 0.34), 0.35)
	box(n, Vector3(0, 1.75, -0.06), Vector3(3.4, 1.85, 0.1), "tv_screen")

func _prop_bench(r: Node, pos: Vector3, top_mat := "wood", rot_y := 0.0) -> void:
	var n := Node3D.new(); n.position = pos; n.rotation.y = rot_y; r.add_child(n)
	box(n, Vector3(0, 0.55, 0), Vector3(5.0, 1.1, 2.0), "darkgrey", true)
	box(n, Vector3(0, 1.18, 0), Vector3(5.3, 0.18, 2.3), top_mat)
	for i in range(3):
		box(n, Vector3(-1.65 + i * 1.65, 0.55, 1.04), Vector3(1.35, 0.8, 0.1), "grey")
		ball(n, Vector3(-1.65 + i * 1.65, 0.55, 1.14), Vector3(0.16, 0.16, 0.16), "chrome")
	# pegboard with tools behind
	box(n, Vector3(0, 2.5, -1.05), Vector3(5.0, 1.9, 0.16), "brown")
	for i in range(6):
		box(n, Vector3(-2.0 + i * 0.8, 2.5 + float(i % 2) * 0.35 - 0.2, -0.9), Vector3(0.16, 0.85, 0.12),
			["red", "chrome", "orange", "teal", "gold", "blue"][i])
	# clutter: jars, scale, boxes on top
	for i in range(3):
		cyl(n, Vector3(-1.9 + i * 0.65, 1.55, -0.55), Vector3(0.42, 0.55, 0.42), "glass")
	box(n, Vector3(1.55, 1.38, 0.35), Vector3(1.15, 0.22, 0.95), "chrome")
	box(n, Vector3(1.55, 1.62, 0.05), Vector3(0.7, 0.45, 0.14), "glass")
	box(n, Vector3(2.15, 1.55, -0.5), Vector3(0.8, 0.55, 0.8), "brown")

func _prop_kitchen(r: Node, pos: Vector3, rot_y := 0.0) -> void:
	var n := Node3D.new(); n.position = pos; n.rotation.y = rot_y; r.add_child(n)
	box(n, Vector3(0, 0.55, 0), Vector3(4.6, 1.1, 2.0), "white", true)
	box(n, Vector3(0, 1.16, 0), Vector3(4.85, 0.16, 2.25), "darkgrey")
	for i in range(3):
		box(n, Vector3(-1.5 + i * 1.5, 0.55, 1.03), Vector3(1.25, 0.85, 0.1), "teal")
	# stove with burners + oven window, sink, fridge, kettle, mixer
	box(n, Vector3(-1.45, 1.3, 0), Vector3(1.5, 0.12, 1.6), "black")
	for sx in [-1.85, -1.05]:
		for sz in [-0.42, 0.42]:
			cyl(n, Vector3(sx, 1.4, sz), Vector3(0.52, 0.08, 0.52), "darkgrey")
	box(n, Vector3(0.75, 1.22, 0), Vector3(1.5, 0.14, 1.3), "chrome")
	cyl(n, Vector3(0.75, 1.62, -0.75), Vector3(0.14, 0.75, 0.14), "chrome")
	box(n, Vector3(2.85, 1.55, -0.3), Vector3(1.5, 3.1, 1.7), "grey", true)
	box(n, Vector3(2.85, 2.15, 0.58), Vector3(1.3, 0.08, 0.08), "chrome")
	cyl(n, Vector3(1.95, 1.55, 0.45), Vector3(0.5, 0.62, 0.5), "red")
	box(n, Vector3(-2.6, 2.75, -0.75), Vector3(2.6, 1.5, 0.9), "white")
	box(n, Vector3(0.4, 2.75, -0.75), Vector3(2.6, 1.5, 0.9), "white")

func _prop_chair(r: Node, pos: Vector3, rot_y := 0.0) -> void:
	var n := Node3D.new(); n.position = pos; n.rotation.y = rot_y; r.add_child(n)
	box(n, Vector3(0, 0.62, 0), Vector3(1.35, 0.24, 1.35), "darkgrey", true)
	var back := box(n, Vector3(0, 1.55, -0.62), Vector3(1.35, 1.85, 0.24), "darkgrey")
	back.rotation.x = 0.1
	for sx in [-0.55, 0.55]:
		for sz in [-0.55, 0.55]:
			cyl(n, Vector3(sx, 0.3, sz), Vector3(0.16, 0.62, 0.16), "chrome")
		box(n, Vector3(sx * 1.45, 1.02, 0), Vector3(0.24, 0.16, 1.25), "darkgrey")
		# restraint straps (visual only)
		box(n, Vector3(sx * 1.45, 1.14, 0.35), Vector3(0.3, 0.09, 0.34), "red")
	box(n, Vector3(0, 1.75, -0.44), Vector3(1.0, 0.22, 0.1), "red")

func _prop_lamp(r: Node, pos: Vector3) -> void:
	cyl(r, pos + Vector3(0, 0.12, 0), Vector3(0.7, 0.24, 0.7), "darkgrey")
	cyl(r, pos + Vector3(0, 1.25, 0), Vector3(0.14, 2.3, 0.14), "chrome")
	var shade := cyl(r, pos + Vector3(0, 2.62, 0), Vector3(1.05, 0.85, 1.05), "lamp")
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_interiors() -> void:
	var skins := ["skin1", "skin2", "skin3"]
	var shirts := ["red", "blue", "green", "yellow", "pink", "teal", "orange", "purple"]
	# --- businesses
	for b in businesses:
		var o := _interior_origin()
		b.interior = o + Vector3(0, 1, 6)
		var big: bool = b.kind in ["casino", "stripclub", "athletic", "hangar", "laundromat", "carwash"]
		var r := _room_shell(o, 26.0 if big else 20.0, 18.0 if big else 14.0, 4.6, b.color if b.color != "white" else "cream",
			"carpet" if b.kind in ["casino", "stripclub", "speakeasy"] else "floor")
		label3d(r, Vector3(0, 3.9, -6.6), b.name.to_upper(), 90, Color(1, 0.92, 0.55))
		# counter + keeper
		box(r, Vector3(0, 0.6, -4.6), Vector3(7, 1.2, 1.4), "wood", true)
		var keeper := _npc_body(r, Vector3(0, 0, -6.0), shirts[rng.randi() % shirts.size()], skins[rng.randi() % 3],
			"cop" if b.kind == "police" else "")
		keeper.rotation.y = PI
		label3d(r, Vector3(0, 2.9, -6.0), b.keeper, 64, Color.WHITE, true)
		add_interact(o + Vector3(0, 1, -3.2), 3.4, "counter", {"business": b.id})
		# shelves + themed props
		_shelf_row(r, Vector3(-8.6, 0, -2), PI / 2.0, ["green", "yellow", "red", "blue", "orange"])
		_shelf_row(r, Vector3(8.6, 0, -2), -PI / 2.0, ["teal", "pink", "purple", "cream", "green"])
		_shelf_row(r, Vector3(-6, 0, 4.5), 0, ["orange", "blue", "yellow", "red"])
		match b.kind:
			"laundromat", "carwash":
				for i in range(6):
					box(r, Vector3(-8 + i * 3.2, 0.9, 6.2), Vector3(2.2, 1.8, 1.6), "white", true)
					cyl(r, Vector3(-8 + i * 3.2, 1.0, 5.35), Vector3(1.1, 0.2, 1.1), "glass").rotation.x = PI / 2.0
			"casino":
				for i in range(6):
					box(r, Vector3(-8 + i * 3.2, 1.0, 5.5), Vector3(1.6, 2.0, 1.0), ["red", "purple", "gold"][i % 3], true)
					box(r, Vector3(-8 + i * 3.2, 1.6, 4.95), Vector3(1.2, 0.8, 0.1), "glass")
				box(r, Vector3(5, 0.55, 0.5), Vector3(6, 1.1, 3), "green", true)
				add_interact(o + Vector3(-5, 1, 3.6), 3.4, "slots")
				add_interact(o + Vector3(5, 1, 2.8), 3.4, "blackjack")
			"stripclub", "bar", "speakeasy":
				box(r, Vector3(6, 0.5, 4.5), Vector3(8, 1.0, 4.5), "purple", true)  # stage
				cyl(r, Vector3(6, 2.2, 4.5), Vector3(0.16, 3.4, 0.16), "grey")
				for i in range(3):
					var dancer := _npc_body(r, Vector3(3.6 + i * 2.4, 1.0, 4.5), ["pink", "red", "teal"][i], skins[i % 3])
					label3d(r, Vector3(3.6 + i * 2.4, 3.6, 4.5), ["Candy", "Ruby", "Jade"][i], 56, Color(1, 0.8, 0.9), true)
				for i in range(4):
					cyl(r, Vector3(-7 + i * 3.4, 0.55, 2.5), Vector3(1.7, 1.1, 1.7), "wood", true)
			"athletic":
				for i in range(4):
					box(r, Vector3(-8 + i * 4.4, 0.5, 5), Vector3(2.6, 1.0, 1.4), "darkgrey", true)
					cyl(r, Vector3(-8 + i * 4.4, 1.5, 5), Vector3(0.18, 2.2, 0.18), "grey").rotation.z = PI / 2.0
				box(r, Vector3(7.5, 0.25, 0), Vector3(6, 0.5, 10), "water", true)  # pool
				add_interact(o + Vector3(-4, 1, 3.2), 4.2, "gym")
			"diner":
				for i in range(4):
					cyl(r, Vector3(-7 + i * 4.2, 0.55, 3.5), Vector3(2.0, 1.1, 2.0), "white", true)
					_npc_body(r, Vector3(-7 + i * 4.2, 0, 5.2), shirts[(i + 2) % shirts.size()], skins[i % 3])
			"bank":
				box(r, Vector3(7, 1.6, -5.5), Vector3(4.5, 3.2, 1.2), "darkgrey", true)
				cyl(r, Vector3(7, 1.6, -4.85), Vector3(1.7, 0.25, 1.7), "gold").rotation.x = PI / 2.0
				box(r, Vector3(-7.5, 1.2, 4), Vector3(1.6, 2.4, 1), "blue", true)
				add_interact(o + Vector3(-7.5, 1, 2.4), 3.2, "atm")
			"hangar":
				_plane_prop(r, Vector3(4, 0, 3))
				for i in range(5):
					cyl(r, Vector3(-9 + i * 1.8, 0.7, 6.5), Vector3(1.1, 1.4, 1.1), "red", true)
				add_interact(o + Vector3(6, 1, -3.2), 3.4, "mission_board")
			"marina":
				_boat_prop(r, Vector3(5, 0.3, 3.5), "teal")
			"police":
				for i in range(3):
					box(r, Vector3(-7 + i * 5, 0.55, 4.5), Vector3(3.4, 1.1, 1.8), "grey", true)
				label3d(r, Vector3(0, 3.2, 6.6), "TO PROTECT AND SERVE (mostly)", 64, Color(0.7, 0.85, 1), false, PI)
			"grow", "grow2":
				for i in range(5):
					cyl(r, Vector3(-7 + i * 3.4, 0.5, 5.5), Vector3(1.3, 1.0, 1.3), "brown", true)
					ball(r, Vector3(-7 + i * 3.4, 1.7, 5.5), Vector3(1.8, 1.9, 1.8), "leaf2")
		# exit door
		box(r, Vector3(0, 1.8, 8.6 if big else 6.6), Vector3(3.0, 3.6, 0.3), "brown")
		label3d(r, Vector3(0, 3.9, 8.2 if big else 6.2), "EXIT", 72, Color(0.6, 1, 0.6), false, PI)
		add_interact(o + Vector3(0, 1, 7.6 if big else 5.6), 3.4, "exit", {"business": b.id})
	# --- motel room (grow room) + purchasable house + warehouse
	_build_grow_room("motel_room", "Your Motel Room", 4, true)
	_build_grow_room("house", "Suburban House", 6, true)
	_build_grow_room("warehouse", "Warehouse", 10, false)
	# --- generic enterable customer houses (12)
	var house_idx := 0
	for c in CUSTOMER_DEFS:
		if house_idx >= 12:
			break
		var o := _interior_origin()
		var r := _room_shell(o, 16, 12, 4.2, ["cream", "pink", "teal", "yellow"][house_idx % 4])
		label3d(r, Vector3(0, 3.6, -5.6), c[0] + "'s House", 72, Color(1, 0.95, 0.8))
		_prop_sofa(r, Vector3(-4, 0, 2.5), 0.0)
		_prop_kitchen(r, Vector3(4.2, 0, -4.2), 0.0)
		_prop_bed(r, Vector3(5.3, 0, 3.2), 0.0)
		_prop_tv(r, Vector3(-4, 0, -4.6), PI)
		_prop_lamp(r, Vector3(-7.0, 0, 4.6))
		cyl(r, Vector3(-6, 0.5, -3.5), Vector3(1.1, 1.0, 1.1), "brown", true)
		ball(r, Vector3(-6, 1.6, -3.5), Vector3(1.5, 1.6, 1.5), "leaf2")
		box(r, Vector3(0, 1.8, 5.6), Vector3(3.0, 3.6, 0.3), "brown")
		label3d(r, Vector3(0, 3.8, 5.2), "EXIT", 72, Color(0.6, 1, 0.6), false, PI)
		add_interact(o + Vector3(0, 1, 4.6), 3.4, "exit", {"house_customer": c[0]})
		house_interiors[c[0]] = o + Vector3(0, 1, 3.5)
		house_idx += 1

var house_interiors := {}
var room_interiors := {}   # room id -> {origin, spawn}
func _build_grow_room(room_id: String, title: String, pot_count: int, has_bed: bool) -> void:
	var o := _interior_origin()
	var big := room_id == "warehouse"
	var r := _room_shell(o, 30.0 if big else 20.0, 20.0 if big else 14.0, 5.0, "cream")
	var plaque := label3d(r, Vector3(0, 4.25, -6.62 if not big else -9.62), title.to_upper(), 80, Color(1, 0.92, 0.55))
	plaque.pixel_size = 0.004
	room_interiors[room_id] = {"origin": o, "spawn": o + Vector3(0, 1, 5.5 if not big else 8.5)}
	pot_rooms[room_id] = []
	# --- grow tent: frame poles, fabric back/sides/top, OPEN front so the
	# plants are visible from the room (no glass slab hiding the crop)
	var tent_x := -5.2 if not big else -9.0
	var tent_w := 8.6 if not big else 15.0
	var tent_z := -3.4
	box(r, Vector3(tent_x, 2.15, tent_z - 3.0), Vector3(tent_w, 4.3, 0.22), "tent_fabric")
	box(r, Vector3(tent_x - tent_w / 2.0, 2.15, tent_z), Vector3(0.22, 4.3, 6.2), "tent_fabric")
	box(r, Vector3(tent_x + tent_w / 2.0, 2.15, tent_z), Vector3(0.22, 4.3, 6.2), "tent_fabric")
	box(r, Vector3(tent_x, 4.38, tent_z), Vector3(tent_w + 0.3, 0.24, 6.5), "tent_fabric")
	for sx in [-tent_w / 2.0, tent_w / 2.0]:
		for sz in [-3.0, 3.0]:
			cyl(r, Vector3(tent_x + sx, 2.15, tent_z + sz), Vector3(0.16, 4.3, 0.16), "chrome")
	# rolled-up front flap + reflective inner strip
	var flap := cyl(r, Vector3(tent_x, 4.05, tent_z + 3.05), Vector3(0.42, tent_w, 0.42), "tent_fabric")
	flap.rotation.z = PI / 2.0
	box(r, Vector3(tent_x, 2.15, tent_z - 2.86), Vector3(tent_w - 0.4, 4.1, 0.08), "chrome")
	var tent_tag := label3d(r, Vector3(tent_x, 4.72, tent_z + 3.1), "GROW TENT", 64, Color(0.65, 1, 0.72))
	tent_tag.pixel_size = 0.0045
	# starter light bar over the canopy (equipment lights add on top)
	box(r, Vector3(tent_x, 3.85, tent_z), Vector3(tent_w * 0.72, 0.18, 1.25), "darkgrey")
	box(r, Vector3(tent_x, 3.72, tent_z), Vector3(tent_w * 0.68, 0.1, 1.1), "growlight")
	# pots in rows you can walk between
	var cols := 4 if not big else 5
	for i in range(pot_count):
		var col := i % cols
		var row := i / cols
		var px := tent_x + (float(col) - float(cols - 1) / 2.0) * 2.05
		var pz := tent_z + 1.15 - float(row) * 2.5
		var pot_pos := o + Vector3(px, 0, pz)
		cyl(r, Vector3(px, 0.16, pz), Vector3(1.3, 0.32, 1.3), "darkgrey", true)
		cyl(r, Vector3(px, 0.62, pz), Vector3(1.18, 0.95, 1.18), "brown", true)
		cyl(r, Vector3(px, 1.12, pz), Vector3(1.26, 0.2, 1.26), "orange")
		var plant := Node3D.new()
		plant.position = Vector3(px, 1.08, pz)
		r.add_child(plant)
		var pot := {"pos": pot_pos, "room": room_id, "strain": "", "growth": 0.0, "moisture": 50.0,
			"n": 50.0, "p": 50.0, "k": 50.0, "ph": 6.4, "health": 100.0, "quality": 70.0,
			"maturity": 0.0, "node": plant, "index": pots.size()}
		pots.append(pot)
		pot_rooms[room_id].append(pot.index)
		add_interact(pot_pos + Vector3(0, 1.2, 0), 2.9, "pot", {"index": pot.index})
	add_interact(o + Vector3(tent_x, 1, tent_z + 4.3), 3.8, "tent_env", {"room": room_id})
	# --- drying rack: frame, hanging buds, curing jars on shelf
	var dry_x := 6.5 if not big else 10.0
	var rack := Node3D.new(); rack.position = Vector3(dry_x, 0, -4.6); r.add_child(rack)
	for sx in [-2.1, 2.1]:
		cyl(rack, Vector3(sx, 1.25, 0), Vector3(0.16, 2.5, 0.16), "chrome", true)
	for lvl in range(3):
		var bar := cyl(rack, Vector3(0, 2.35 - lvl * 0.62, 0), Vector3(0.09, 4.3, 0.09), "chrome")
		bar.rotation.z = PI / 2.0
		for i in range(5):
			var bud := cyl(rack, Vector3(-1.7 + i * 0.85, 2.02 - lvl * 0.62, 0), Vector3(0.34, 0.62, 0.34),
				["green", "purple", "orange"][i % 3])
			bud.rotation.x = PI
	box(rack, Vector3(0, 0.32, 0.75), Vector3(4.5, 0.16, 1.1), "wood")
	for i in range(5):
		cyl(rack, Vector3(-1.7 + i * 0.85, 0.68, 0.75), Vector3(0.52, 0.58, 0.52), "glass")
		cyl(rack, Vector3(-1.7 + i * 0.85, 1.02, 0.75), Vector3(0.54, 0.12, 0.54), "gold")
	var dry_tag := label3d(r, Vector3(dry_x, 3.05, -4.6), "DRYING RACK + CURING JARS", 56, Color.WHITE, true)
	dry_tag.pixel_size = 0.0032
	add_interact(o + Vector3(dry_x, 1, -2.9), 3.2, "drying", {"room": room_id})
	# --- stations: detailed benches/kitchen, small tags only
	_prop_bench(r, Vector3(dry_x, 0, 0.5))
	var bench_tag := label3d(r, Vector3(dry_x, 3.35, -0.4), "PACK / MIX BENCH", 56, Color.WHITE, true)
	bench_tag.pixel_size = 0.0032
	add_interact(o + Vector3(dry_x, 1, 2.2), 3.2, "bench", {"room": room_id})
	_prop_kitchen(r, Vector3(-6.8 if not big else -11.0, 0, 5.4 if not big else 3.6), PI if not big else PI / 2.0)
	var kit_tag := label3d(r, Vector3(-6.8 if not big else -11.0, 3.3, 5.4 if not big else 3.6), "KITCHEN", 56, Color.WHITE, true)
	kit_tag.pixel_size = 0.0032
	add_interact(o + Vector3(-6.8 if not big else -9.6, 1, 3.9 if not big else 3.6), 3.2, "craft", {"station": "kitchen", "room": room_id})
	_prop_bench(r, Vector3(dry_x, 0, 2.6 if not big else 4.4))
	var press_tag := label3d(r, Vector3(dry_x, 3.35, 1.7 if not big else 3.5), "PRESS / OILS", 56, Color.WHITE, true)
	press_tag.pixel_size = 0.0032
	add_interact(o + Vector3(dry_x, 1, 4.0 if not big else 5.9), 3.2, "craft", {"station": "press", "room": room_id})
	_prop_bench(r, Vector3(0.5, 0, 5.1), "wood", PI)
	var ws_tag := label3d(r, Vector3(0.5, 3.35, 5.9), "WORKSHOP (LEGIT)", 56, Color.WHITE, true)
	ws_tag.pixel_size = 0.0032
	add_interact(o + Vector3(0.5, 1, 3.6), 3.2, "craft", {"station": "workshop", "room": room_id})
	if big:
		_prop_bench(r, Vector3(0, 0, -7.8), "purple")
		var lab_tag := label3d(r, Vector3(0, 3.4, -8.6), "LAB BENCH (ABSTRACT)", 56, Color(0.9, 0.75, 1), true)
		lab_tag.pixel_size = 0.0032
		add_interact(o + Vector3(0, 1, -5.9), 3.4, "craft", {"station": "lab", "room": room_id})
		# warehouse rows: extra shelving + crates down the sides
		_shelf_row(r, Vector3(-13.2, 0, 3.5), PI / 2.0, ["green", "brown", "teal", "orange"])
		_shelf_row(r, Vector3(13.2, 0, 3.5), -PI / 2.0, ["brown", "green", "gold", "blue"])
		for i in range(5):
			box(r, Vector3(-12.5 + float(i % 2) * 1.7, 0.65 + float(i / 2) * 1.32, 8.2), Vector3(1.55, 1.3, 1.55), "wood", true)
	if has_bed:
		_prop_bed(r, Vector3(6.8, 0, 5.0) if not big else Vector3(11.5, 0, 6.5), PI / 2.0)
		_prop_lamp(r, Vector3(3.7 if not big else 13.4, 0, 6.0 if not big else 0.9))
		var bed_tag := label3d(r, Vector3(6.8, 2.5, 5.0), "BED - SLEEP", 54, Color.WHITE, true)
		bed_tag.pixel_size = 0.003
		add_interact(o + Vector3(6.8, 1, 4.2), 3.4, "bed")
		_prop_sofa(r, Vector3(1.6, 0, -5.9), 0.0)
		_prop_tv(r, Vector3(1.6, 0, -3.5), 0.0)
	_prop_chair(r, Vector3(4.7, 0, -5.2), 0.5)
	var chair_tag := label3d(r, Vector3(4.7, 2.85, -5.2), "HOLDING CHAIR", 54, Color(1, 0.78, 0.68), true)
	chair_tag.pixel_size = 0.003
	add_interact(o + Vector3(4.7, 1, -3.8), 3.2, "holding", {"room": room_id})
	# exit door with frame, correctly-facing EXIT plaque (no mirrored text)
	var exit_z := 6.6 if not big else 9.6
	box(r, Vector3(0, 2.0, exit_z), Vector3(3.4, 4.0, 0.34), "white")
	box(r, Vector3(0, 1.9, exit_z - 0.12), Vector3(2.7, 3.7, 0.26), "door")
	ball(r, Vector3(1.0, 1.9, exit_z - 0.34), Vector3(0.24, 0.24, 0.24), "gold")
	box(r, Vector3(0, 4.32, exit_z - 0.3), Vector3(1.7, 0.62, 0.18), "darkgrey")
	var exit_sign := label3d(r, Vector3(0, 4.32, exit_z - 0.42), "EXIT", 64, Color(0.55, 1, 0.6), false, PI)
	exit_sign.pixel_size = 0.0062
	add_interact(o + Vector3(0, 1, exit_z - 1.1), 3.4, "exit", {"business": room_id})
	_build_equipment_visuals(r, room_id, big)
	_build_craft_visuals(r, room_id, big)

# ---------------------------------------------------------------- player & NPCs
func _build_player() -> void:
	player = CharacterBody3D.new()
	player.position = START_POS
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42; cap.height = 1.8
	cs.shape = cap
	cs.position = Vector3(0, 0.9, 0)
	player.add_child(cs)
	head = Node3D.new()
	head.position = Vector3(0, 1.62, 0)
	player.add_child(head)
	camera = Camera3D.new()
	camera.fov = float(ui_settings.get("fov", 60.0))
	camera.far = 420.0
	head.add_child(camera)
	add_child(player)
	yaw = 0.0

func _build_npcs() -> void:
	var skins := ["skin1", "skin2", "skin3"]
	var shirts := ["red", "blue", "green", "yellow", "pink", "teal", "orange", "purple"]
	# customers at homes / meeting spots + enterable house for first 12
	var ci := 0
	for c in CUSTOMER_DEFS:
		var pos := Vector3(c[1], 0, c[2])
		if ci < 12:
			_house(self, pos + Vector3(0, 0, -11), ["cream", "pink", "teal", "yellow", "white"][ci % 5])
			add_interact(pos + Vector3(0, 1, -4.2), 3.4, "house_door", {"customer": c[0]})
		var node := _npc_body(self, pos + Vector3(3, 0, 2), shirts[ci % shirts.size()], skins[ci % 3])
		label3d(node, Vector3(0, 2.85, 0), c[0], 64, Color.WHITE, true)
		customers.append({"name": c[0], "pos": pos + Vector3(3, 0, 2), "home": pos, "fav": c[3],
			"budget": c[4], "unlocked": c[5], "start_unlocked": c[5], "node": node, "wander_t": rng.randf_range(0, 6)})
		ci += 1
	# police patrols per district + K9 + detective
	var patrols := [
		[Vector3(-300, 0, 300), Vector3(-200, 0, 300), Vector3(-200, 0, 200), Vector3(-300, 0, 200)],
		[Vector3(-100, 0, 0), Vector3(100, 0, 0), Vector3(100, 0, 100), Vector3(-100, 0, 100)],
		[Vector3(-200, 0, -200), Vector3(0, 0, -200), Vector3(0, 0, -300), Vector3(-200, 0, -300)],
		[Vector3(200, 0, 200), Vector3(300, 0, 200), Vector3(300, 0, 300), Vector3(200, 0, 300)],
		[Vector3(200, 0, -200), Vector3(300, 0, -200), Vector3(300, 0, -100), Vector3(200, 0, -100)],
	]
	var cop_names := ["Officer Dale", "Officer Ruiz", "Officer Kim", "Officer Brooks", "Officer Hart"]
	for i in range(patrols.size()):
		var node := _npc_body(self, patrols[i][0], "cop", skins[i % 3], "cop")
		label3d(node, Vector3(0, 2.85, 0), cop_names[i], 60, Color(0.65, 0.8, 1), true)
		cops.append({"name": cop_names[i], "node": node, "route": patrols[i], "wp": 1, "state": "patrol",
			"timer": 0.0, "k9": i == 1, "speed": 2.6})
		if i == 1:
			var dog := Node3D.new(); dog.position = Vector3(1.2, 0, 0.6); node.add_child(dog)
			box(dog, Vector3(0, 0.55, 0), Vector3(0.55, 0.6, 1.1), "brown")
			ball(dog, Vector3(0, 0.85, -0.7), Vector3(0.55, 0.55, 0.55), "brown")
			label3d(dog, Vector3(0, 1.5, 0), "K9 Rex", 52, Color(0.65, 0.8, 1), true)
	# detective (plain clothes, builds investigation meter)
	var det := _npc_body(self, Vector3(-140, 0, -40), "darkgrey", "skin2", "black")
	label3d(det, Vector3(0, 2.85, 0), "Det. Marlowe", 60, Color(0.8, 0.8, 0.9), true)
	cops.append({"name": "Det. Marlowe", "node": det, "route": [Vector3(-140, 0, -40), Vector3(0, 0, -40), Vector3(0, 0, 60), Vector3(-140, 0, 60)],
		"wp": 1, "state": "patrol", "timer": 0.0, "k9": false, "speed": 2.2, "detective": true})
	# driving police cars on simple road loops
	for i in range(3):
		var car := Node3D.new()
		car.position = Vector3(-300 + i * 200, 0, 3.5)
		add_child(car)
		box(car, Vector3(0, 0.75, 0), Vector3(2.0, 0.9, 4.6), "white")
		box(car, Vector3(0, 1.45, -0.2), Vector3(1.8, 0.8, 2.4), "cop")
		box(car, Vector3(0, 2.0, -0.2), Vector3(1.4, 0.3, 0.8), "red")
		label3d(car, Vector3(0, 2.9, 0), "POLICE", 64, Color(0.65, 0.8, 1), true)
		police_cars.append({"node": car, "t": rng.randf_range(0, 100), "lane": 3.5 if i % 2 == 0 else -3.5, "dir": 1.0 if i % 2 == 0 else -1.0})
	# pedestrians wandering pavements
	for i in range(16):
		var px := float(rng.randi_range(-4, 3) * 100) + 7.0
		var pz := rng.randf_range(-420, 420)
		var node := _npc_body(self, Vector3(px, 0, pz), shirts[rng.randi() % shirts.size()], skins[rng.randi() % 3])
		peds.append({"node": node, "target": Vector3(px, 0, pz + rng.randf_range(-80, 80)), "timer": rng.randf_range(2, 8), "name": "Local"})
	# dealer recruit Milo (bar / park) + faction contacts + rival dealers
	var milo := _npc_body(self, Vector3(-44, 0, 238), "orange", "skin2", "black")
	label3d(milo, Vector3(0, 2.85, 0), "Milo (dealer?)", 64, Color(1, 0.85, 0.5), true)
	dealer_node = milo
	_build_factions()

var police_cars := []
var dealer_node: Node3D
var investigation := 0.0
var raid_warned := false
var factions := {}
var rival_dealers := []
const FACTION_DEFS := [
	["crew", "The Palmetto Crew", "red", "Suburbs / Motel Row", Vector3(-260, 0, 180)],
	["bikers", "Iron Palms MC", "black", "Industrial / Marina", Vector3(280, 0, 180)],
	["syndicate", "The Syndicate", "purple", "Downtown / Airstrip", Vector3(120, 0, 120)],
]
func _build_factions() -> void:
	var skins := ["skin1", "skin2", "skin3"]
	for f in FACTION_DEFS:
		factions[f[0]] = {"name": f[1], "color": f[2], "territory": f[3], "rep": 0, "pos": f[4]}
		var contact := _npc_body(self, f[4], f[2], skins[rng.randi() % 3], f[2])
		label3d(contact, Vector3(0, 2.9, 0), f[1], 62, Color(1, 0.75, 0.6), true)
		add_interact(f[4] + Vector3(0, 1, 0), 3.6, "faction", {"faction": f[0]})
		# two rival dealers per faction in their territory
		for i in range(2):
			var rp: Vector3 = f[4] + Vector3(rng.randf_range(-70, 70), 0, rng.randf_range(-70, 70))
			var node := _npc_body(self, rp, f[2], skins[rng.randi() % 3])
			label3d(node, Vector3(0, 2.85, 0), "Rival Dealer", 56, Color(1, 0.6, 0.5), true)
			rival_dealers.append({"node": node, "faction": f[0], "home": rp, "timer": rng.randf_range(0, 10)})

# ---------------------------------------------------------------- UI
func _lbl(parent: Node, text: String, size_px := 22, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", maxi(20, int(size_px * float(ui_settings.get("text_size", 1.12)))))
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# NOTE: clip_text=true collapses autowrap label height in containers
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if parent is HBoxContainer:
		# Row labels must not wrap to dozens of lines at minimum width
		# (that inflated the phone panel to 2122px tall in autotest).
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(l)
	return l

func _btn(parent: Node, text: String, size_px := 24) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", maxi(20, int(size_px * 1.05)))
	b.custom_minimum_size.y = maxf(b.custom_minimum_size.y, 64.0)
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_color_override("font_color", Color(0.96, 0.97, 0.94))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color(0.08, 0.1, 0.1))
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.6, 0.6))
	b.add_theme_stylebox_override("normal", _style(UI_CARD, Color(UI_ACCENT, 0.55), 14, 2))
	b.add_theme_stylebox_override("hover", _style(Color(0.13, 0.23, 0.26, 0.97), UI_ACCENT, 14, 2))
	b.add_theme_stylebox_override("pressed", _style(UI_ACCENT, UI_ACCENT, 14, 2))
	b.add_theme_stylebox_override("disabled", _style(Color(0.06, 0.08, 0.09, 0.7), Color(0.3, 0.35, 0.35, 0.6), 14, 1))
	b.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0), UI_TEAL, 14, 2))
	for sb_name in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBoxFlat = b.get_theme_stylebox(sb_name)
		sb.content_margin_left = 8; sb.content_margin_right = 8
		sb.content_margin_top = 6; sb.content_margin_bottom = 6
	b.button_down.connect(func() -> void:
		b.pivot_offset = b.size / 2.0
		var tw := create_tween()
		tw.tween_property(b, "scale", Vector2(0.96, 0.96), 0.07))
	b.button_up.connect(func() -> void:
		var tw := create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.1))
	b.pressed.connect(func() -> void: _ui_sfx("ui_click"))
	parent.add_child(b)
	return b

func _panel(parent: Node, anchors: Vector4, offsets: Vector4) -> PanelContainer:
	var p := PanelContainer.new()
	p.clip_contents = true
	p.add_theme_stylebox_override("panel", _style(UI_PANEL, Color(UI_ACCENT, 0.75), 22, 2))
	parent.add_child(p)
	# v0.3.2: do NOT rely on anchors alone. A PanelContainer grows past its
	# anchor rect to fit child minimum sizes (long unwrapped labels), which
	# pushed the start panel off Ian's Galaxy screen. Register the intended
	# fractional rect + caps; _fit_responsive_panels() pins an explicit rect
	# inside the viewport, centred, on every resize / UI-scale change.
	responsive_panels.append({"panel": p, "frac": anchors, "off": offsets})
	_fit_panel(responsive_panels[responsive_panels.size() - 1])
	return p

func _fit_panel(e: Dictionary, vp_override := Vector2.ZERO) -> void:
	var p: PanelContainer = e.panel
	if not is_instance_valid(p):
		return
	var vp: Vector2 = vp_override if vp_override.x > 10.0 else get_viewport().get_visible_rect().size
	if vp.x < 10.0 or vp.y < 10.0:
		vp = Vector2(1280, 720)
	var f: Vector4 = e.frac
	var off: Vector4 = e.off
	var margin := 10.0
	# intended rect from fractions (+ pixel offsets, e.g. HUD editor height)
	var x0 := f.x * vp.x + off.x
	var y0 := f.y * vp.y + off.y
	var x1 := f.z * vp.x + off.z
	var y1 := f.w * vp.y + off.w
	if y1 - y0 < 40.0:
		y1 = y0 + maxf(40.0, off.w)
	# cap panel size so ultrawide aspects get a centred card, not a slab
	var max_w := minf(vp.x - margin * 2.0, 980.0)
	var max_h := vp.y - margin * 2.0
	var w := clampf(x1 - x0, 280.0, max_w)
	var h := clampf(y1 - y0, 120.0, max_h)
	# centre horizontally on the intended rect centre; clamp fully on-screen
	var cx := (x0 + x1) * 0.5
	var px := clampf(cx - w * 0.5, margin, maxf(margin, vp.x - w - margin))
	var py := clampf(y0, margin, maxf(margin, vp.y - h - margin))
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.position = Vector2(px, py)
	p.size = Vector2(w, h)
	p.custom_minimum_size = Vector2.ZERO

func _fit_hud_header(vp_override := Vector2.ZERO) -> void:
	# v0.3.3: header gets an explicit rect. It was a bare VBoxContainer at a
	# position with no width; its autowrap labels' minimum width collapsed to
	# ~1 character, so cash/day/heat rendered vertically down Ian's left edge.
	if hud_status_box == null or not is_instance_valid(hud_status_box):
		return
	var vp: Vector2 = vp_override if vp_override.x > 10.0 else get_viewport().get_visible_rect().size
	if vp.x < 10.0 or vp.y < 10.0:
		vp = Vector2(1280, 720)
	# End before the compass strip (starts at 33% width); cap on ultrawide.
	var w := clampf(vp.x * 0.305, 296.0, 430.0)
	w = minf(w, vp.x - 24.0)
	hud_status_box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hud_status_box.position = Vector2(12, 10)
	hud_status_box.size = Vector2(w, 106)
	hud_status_box.custom_minimum_size = Vector2.ZERO
	if hud_cash != null:
		var rows := [[hud_cash, 6.0, 36.0], [hud_time, 43.0, 30.0], [hud_heat, 73.0, 28.0]]
		for r in rows:
			var l: Label = r[0]
			l.position = Vector2(12, float(r[1]))
			l.size = Vector2(w - 24.0, float(r[2]))

func _fit_responsive_panels(vp_override := Vector2.ZERO) -> void:
	for e in responsive_panels:
		_fit_panel(e, vp_override)
	_fit_hud_header(vp_override)
	_refresh_hud_visibility()

func _panel_inside_viewport(p: Control) -> bool:
	var vp := get_viewport().get_visible_rect().size
	var r := p.get_global_rect()
	return r.position.x >= -1.0 and r.position.y >= -1.0 and r.end.x <= vp.x + 1.0 and r.end.y <= vp.y + 1.0

func _refresh_hud_visibility() -> void:
	# No joystick/HUD bleed-through behind start/pause/phone/shop/editor menus.
	# HUD editor is the exception: the buttons ARE the thing being edited.
	var menu_open := false
	for p in [start_panel, pause_panel, phone_panel, menu_panel]:
		if p != null and is_instance_valid(p) and p.visible:
			menu_open = true
	if fish_panel != null and is_instance_valid(fish_panel) and fish_panel.visible:
		menu_open = true
	if timing_panel != null and is_instance_valid(timing_panel) and timing_panel.visible:
		menu_open = true
	if lock_panel != null and is_instance_valid(lock_panel) and lock_panel.visible:
		menu_open = true
	var show := started and (not menu_open or hud_editing)
	for c in hud_controls:
		if c != null and is_instance_valid(c):
			if c == btn_interact and show and not hud_editing:
				continue  # interact show/hide owned by prompt logic in-game
			c.visible = show


func _on_viewport_resized() -> void:
	_apply_hud_layout()
	_fit_responsive_panels()

func _hud_default_layout() -> Dictionary:
	return {
		"fire": [0.882, 0.745, 1.0, 1.0], "ads": [0.772, 0.845, 1.0, 1.0],
		"jump": [0.952, 0.625, 1.0, 1.0], "crouch": [0.852, 0.918, 1.0, 1.0],
		"prone": [0.945, 0.888, 1.0, 1.0], "reload": [0.688, 0.715, 1.0, 1.0],
		"swap": [0.952, 0.49, 1.0, 1.0], "melee": [0.868, 0.502, 1.0, 1.0],
		"throw": [0.782, 0.555, 1.0, 1.0], "interact": [0.632, 0.585, 1.0, 1.0],
		"phone": [0.958, 0.378, 1.0, 1.0], "pause": [0.958, 0.288, 1.0, 1.0],
		"sprint": [0.128, 0.5, 1.0, 1.0], "joystick": [0.102, 0.782, 1.0, 1.0],
	}

func _hud_base_size(id: String) -> float:
	return {"fire": 152.0, "ads": 112.0, "jump": 92.0, "crouch": 84.0, "prone": 84.0,
		"reload": 76.0, "swap": 72.0, "melee": 76.0, "throw": 76.0, "interact": 96.0,
		"phone": 62.0, "pause": 62.0, "sprint": 72.0, "joystick": 196.0}.get(id, 76.0)

func _circle_btn(id: String, icon: String, caption: String) -> CircleButton:
	var b := CircleButton.new()
	b.icon_kind = icon
	b.caption = caption
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(b)
	hud_buttons[id] = b
	b.pressed.connect(func() -> void: _ui_sfx("ui_click", -7.0))
	return b

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	hud_layout = _hud_default_layout()
	_load_hud_layout_file()
	# top-left status header: compact dark-glass card, explicit width via
	# _fit_hud_header() (v0.3.3 — bare VBox + autowrap collapsed to 1 char wide)
	var status_panel := Panel.new()
	hud_status_box = status_panel
	status_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var status_sb := _style(Color(0.03, 0.07, 0.09, 0.62), Color(UI_ACCENT, 0.35), 12, 1)
	status_sb.content_margin_left = 12; status_sb.content_margin_right = 12
	status_sb.content_margin_top = 7; status_sb.content_margin_bottom = 7
	status_sb.shadow_size = 0
	status_panel.add_theme_stylebox_override("panel", status_sb)
	ui.add_child(status_panel)
	hud_cash = _lbl(status_panel, "$120  (bank $0)", 24, Color(0.55, 1, 0.6))
	hud_time = _lbl(status_panel, "Day 1 08:00 Street Rat | Clear", 18)
	hud_heat = _lbl(status_panel, "Heat 0", 17, Color(1, 0.75, 0.5))
	for l in [hud_cash, hud_time, hud_heat]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Header rows are single-line: never autowrap (collapse), ellipsise if
		# a narrow viewport / large UI scale squeezes the card.
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.custom_minimum_size = Vector2(0, 0)
		l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_fit_hud_header()
	# compass top-centre with degree ticks; slim objective under it
	compass = CompassControl.new()
	compass.game = self
	compass.anchor_left = 0.33; compass.anchor_right = 0.67
	compass.offset_top = 4; compass.offset_bottom = 44
	compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(compass)
	hud_objective = _lbl(ui, "", 19, Color(1, 0.92, 0.6))
	hud_objective.anchor_left = 0.3; hud_objective.anchor_right = 0.7
	hud_objective.offset_top = 46
	hud_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # explicit 40% anchor width
	hud_objective.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_district = _lbl(ui, "", 32, UI_ACCENT)
	hud_district.anchor_left = 0.2; hud_district.anchor_right = 0.8
	hud_district.offset_top = 104
	hud_district.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_district.autowrap_mode = TextServer.AUTOWRAP_OFF  # district names are short, 60% anchor width
	hud_district.clip_text = true
	hud_district.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# toast = slim killfeed text upper-left, no box
	hud_toast = _lbl(ui, "", 20, Color(0.8, 1, 0.88))
	hud_toast.anchor_left = 0.014; hud_toast.anchor_right = 0.36
	hud_toast.anchor_top = 0.2; hud_toast.anchor_bottom = 0.2
	hud_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# context prompt slim centred text (button itself carries icon+caption)
	hud_prompt = _lbl(ui, "", 21, Color.WHITE)
	hud_prompt.anchor_left = 0.3; hud_prompt.anchor_right = 0.7
	hud_prompt.anchor_top = 0.6; hud_prompt.anchor_bottom = 0.6
	hud_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # explicit 40% anchor width
	hud_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cross := _lbl(ui, "+", 24, Color(1, 1, 1, 0.85))
	hud_cross = cross
	cross.anchor_left = 0.5; cross.anchor_right = 0.5; cross.anchor_top = 0.5; cross.anchor_bottom = 0.5
	cross.offset_left = -8; cross.offset_top = -15
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	cross.autowrap_mode = TextServer.AUTOWRAP_OFF
	# circular minimap top-right
	minimap = MapControl.new()
	minimap.game = self
	minimap.anchor_left = 1; minimap.anchor_right = 1
	minimap.offset_left = -196; minimap.offset_right = -16
	minimap.offset_top = 12; minimap.offset_bottom = 192
	minimap.mouse_filter = Control.MOUSE_FILTER_STOP  # tap opens full map
	ui.add_child(minimap)
	# joystick (large translucent disc, gold ring)
	joy_base = StickControl.new()
	joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(joy_base)
	joy_knob = joy_base
	# --- circular action cluster (CoD Mobile layout) ---
	btn_interact = _circle_btn("interact", "door", "Interact")
	btn_interact.pressed.connect(_do_current_interact)
	btn_interact.visible = false
	var btn_jump := _circle_btn("jump", "jump", "Jump")
	btn_jump.pressed.connect(_jump)
	btn_sneak = _circle_btn("crouch", "crouch", "Crouch")
	btn_sneak.pressed.connect(func() -> void: _toggle_crouch())
	var btn_prone := _circle_btn("prone", "prone", "Prone")
	btn_prone.pressed.connect(func() -> void: _toggle_prone())
	var btn_phone := _circle_btn("phone", "phone", "Phone")
	btn_phone.pressed.connect(func() -> void: _toggle_phone())
	var btn_pause := _circle_btn("pause", "pause", "Pause")
	btn_pause.pressed.connect(_toggle_pause)
	btn_fire = _circle_btn("fire", "bullet", "Fire")
	btn_fire.button_down.connect(func() -> void: firing = true; _fire_touch_held = true; _fire_weapon(); _rumble(0.4, 0.25, 0.07))
	btn_fire.button_up.connect(func() -> void: firing = false; _fire_touch_held = false)
	var btn_reload := _circle_btn("reload", "reload", "Reload")
	btn_reload.pressed.connect(_reload_weapon)
	var btn_ads := _circle_btn("ads", "ads", "ADS")
	btn_ads.button_down.connect(func() -> void:
		_ads_touch_held = true
		ads_active = not ads_active if ui_settings.ads_toggle else true)
	btn_ads.button_up.connect(func() -> void:
		_ads_touch_held = false
		if not ui_settings.ads_toggle: ads_active = false)
	var btn_melee := _circle_btn("melee", "melee", "Melee")
	btn_melee.pressed.connect(func() -> void: _melee())
	var btn_throw := _circle_btn("throw", "throw", "Throw")
	btn_throw.pressed.connect(func() -> void: _throwable())
	var btn_swap := _circle_btn("swap", "swap", "Swap")
	btn_swap.pressed.connect(func() -> void: _cycle_weapon())
	var btn_sprint := _circle_btn("sprint", "sprint", "Sprint")
	btn_sprint.pressed.connect(func() -> void:
		sprint_lock = not sprint_lock
		toast("Sprint lock " + ("ON - push stick and run" if sprint_lock else "off")))
	# health + stamina slim bars bottom-centre
	hud_health = ProgressBar.new()
	hud_health.min_value = 0; hud_health.max_value = 100; hud_health.value = 100
	hud_health.show_percentage = false
	hud_health.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_health.anchor_left = 0.5; hud_health.anchor_right = 0.5
	hud_health.anchor_top = 1; hud_health.anchor_bottom = 1
	hud_health.offset_left = -160; hud_health.offset_right = 160
	hud_health.offset_top = -104; hud_health.offset_bottom = -97
	hud_health.add_theme_stylebox_override("background", _style(Color(0, 0, 0, 0.45), Color(1, 1, 1, 0.25), 4, 1))
	hud_health.add_theme_stylebox_override("fill", _style(Color(0.9, 0.3, 0.25, 0.95), Color(0.9, 0.3, 0.25), 4, 0))
	ui.add_child(hud_health)
	hud_stamina = ProgressBar.new()
	hud_stamina.min_value = 0; hud_stamina.max_value = 100; hud_stamina.value = 100
	hud_stamina.show_percentage = false
	hud_stamina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_stamina.anchor_left = 0.5; hud_stamina.anchor_right = 0.5
	hud_stamina.anchor_top = 1; hud_stamina.anchor_bottom = 1
	hud_stamina.offset_left = -160; hud_stamina.offset_right = 160
	hud_stamina.offset_top = -93; hud_stamina.offset_bottom = -87
	hud_stamina.add_theme_stylebox_override("background", _style(Color(0, 0, 0, 0.45), Color(1, 1, 1, 0.25), 4, 1))
	hud_stamina.add_theme_stylebox_override("fill", _style(Color(0.35, 0.85, 0.95, 0.95), Color(0.35, 0.85, 0.95), 4, 0))
	ui.add_child(hud_stamina)
	for bar in [hud_health, hud_stamina]:
		for sbn in ["background", "fill"]:
			var sb: StyleBoxFlat = bar.get_theme_stylebox(sbn)
			sb.content_margin_left = 0; sb.content_margin_right = 0
			sb.content_margin_top = 0; sb.content_margin_bottom = 0
			sb.shadow_size = 0
	# hotbar slim icon slots bottom-centre-left + weapon card bottom-centre
	hotbar_box = HBoxContainer.new()
	hotbar_box.anchor_left = 0.5; hotbar_box.anchor_right = 0.5
	hotbar_box.anchor_top = 1; hotbar_box.anchor_bottom = 1
	hotbar_box.offset_left = -402; hotbar_box.offset_right = 40
	hotbar_box.offset_top = -86; hotbar_box.offset_bottom = -18
	hotbar_box.alignment = BoxContainer.ALIGNMENT_CENTER
	hotbar_box.add_theme_constant_override("separation", 7)
	ui.add_child(hotbar_box)
	weapon_card = WeaponCard.new()
	weapon_card.game = self
	weapon_card.anchor_left = 0.5; weapon_card.anchor_right = 0.5
	weapon_card.anchor_top = 1; weapon_card.anchor_bottom = 1
	weapon_card.offset_left = 48; weapon_card.offset_right = 298
	weapon_card.offset_top = -86; weapon_card.offset_bottom = -18
	ui.add_child(weapon_card)
	hud_controls = [hud_status_box, compass, hud_objective, hud_district, hud_toast,
		hud_prompt, hud_cross, minimap, joy_base, hud_health, hud_stamina,
		hotbar_box, weapon_card]
	for id in hud_buttons.keys():
		hud_controls.append(hud_buttons[id])
	# panels
	_build_start_panel()
	_build_pause_panel()
	_build_phone_panel()
	menu_panel = _panel(ui, Vector4(0.24, 0.06, 0.76, 0.94), Vector4.ZERO)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu_panel.add_child(scroll)
	menu_box = VBoxContainer.new()
	menu_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_box.add_theme_constant_override("separation", 8)
	scroll.add_child(menu_box)
	menu_panel.visible = false
	_build_feedback_ui()
	_build_hud_editor()
	_apply_hud_layout()
	get_viewport().size_changed.connect(_on_viewport_resized)
	_fit_responsive_panels()

func _build_start_panel() -> void:
	start_panel = _panel(ui, Vector4(0.23, 0.03, 0.77, 0.97), Vector4.ZERO)
	var sscroll := ScrollContainer.new()
	sscroll.name = "StartScroll"
	sscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	start_panel.add_child(sscroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 7)
	sscroll.add_child(v)
	var title := _lbl(v, "STANDARD ISSUE", 46, UI_ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub := _lbl(v, "PALMETTO FLATS, FLORIDA - v0.5\nStatic-batched world + 34 synthesised sounds with a full audio mixer.", 19, UI_TEAL)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var controls := _lbl(v, "Left stick move (edge = sprint) - drag right to look - round icon buttons do the labelled thing. Controller supported. Settings > HUD Preset Editor to drag/resize buttons.\nGrow -> dry/cure -> package/mix -> sell -> reinvest. Curfew 22:00. Sleep to save.", 17, Color(0.85, 0.9, 0.85))
	controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var play := _btn(v, "\u25b6 PLAY", 36)
	play.custom_minimum_size = Vector2(0, 68)
	play.pressed.connect(_start_game)
	var cont := _btn(v, "Continue (load save)", 22)
	cont.custom_minimum_size.y = 54
	cont.pressed.connect(func() -> void:
		if FileAccess.file_exists(SAVE_PATH):
			_load_game()
			_refresh_all_ui()
		_start_game())
	var how := _btn(v, "How to Play", 22)
	how.custom_minimum_size.y = 54
	how.pressed.connect(func() -> void: _how_to_play())
	var setb := _btn(v, "Settings (UI scale / opacity / handedness)", 20)
	setb.custom_minimum_size.y = 54
	setb.pressed.connect(func() -> void:
		phone_tab = "Settings"
		phone_panel.visible = true
		phone_panel.move_to_front()
		_refresh_phone())
	var newg := _btn(v, "New Game (wipe save)", 20)
	newg.custom_minimum_size.y = 54
	newg.pressed.connect(func() -> void:
		_reset_state(true)
		_refresh_all_ui()
		toast("Fresh start. $120, seeds in pocket, motel room waiting."))
	_lbl(v, "v0.5 - audio pass: 34 sounds synthesised at runtime (no sample files), wired through SFX/UI/Ambient buses with Master, SFX and Ambience sliders, a mute toggle and a test button in Phone > Settings. Weapons, reloads, footsteps by surface, jumping, engines, sirens, weather thunder, cash and menu clicks all fire. v0.4 static batching carries over: draw calls ~4.6k to ~1.7k, scene nodes ~33k to ~16k.", 15, Color(0.7, 0.75, 0.7)).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _build_pause_panel() -> void:
	pause_panel = _panel(ui, Vector4(0.3, 0.12, 0.7, 0.88), Vector4.ZERO)
	var pscroll := ScrollContainer.new()
	pscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pause_panel.add_child(pscroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	pscroll.add_child(v)
	_lbl(v, "PAUSED", 40, Color(0.55, 1, 0.65)).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var resume := _btn(v, "Resume", 28)
	resume.pressed.connect(_toggle_pause)
	var saveb := _btn(v, "Save Game", 24)
	saveb.pressed.connect(func() -> void:
		_save_game()
		toast("Saved."))
	var pset := _btn(v, "Settings", 24)
	pset.pressed.connect(func() -> void:
		phone_tab = "Settings"
		phone_panel.visible = true
		phone_panel.move_to_front()
		_refresh_phone())
	var phud := _btn(v, "HUD Preset Editor (drag buttons)", 24)
	phud.pressed.connect(func() -> void: _open_hud_editor())
	var phow := _btn(v, "How to Play", 24)
	phow.pressed.connect(func() -> void: _how_to_play())
	var help := _lbl(v, "Controls: left stick move/sprint, drag right to look,\nInteract button does the labelled action, Phone for\norders/map/money/science. Sneak to lower police\nattention. Skateboard (pawn shop) = fast travel.", 20)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var quitb := _btn(v, "Save & Quit to Title", 24)
	quitb.pressed.connect(func() -> void:
		_save_game()
		paused_game = false
		pause_panel.visible = false
		started = false
		start_panel.visible = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE)
	pause_panel.visible = false

func _build_phone_panel() -> void:
	phone_panel = _panel(ui, Vector4(0.16, 0.04, 0.84, 0.96), Vector4.ZERO)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	phone_panel.add_child(v)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	v.add_child(header)
	phone_title = _lbl(header, "PHONE", 24, UI_ACCENT)
	phone_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	phone_close_btn = _btn(header, "\u2715 Close", 26)
	phone_close_btn.custom_minimum_size = Vector2(150, 60)
	phone_close_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	phone_close_btn.pressed.connect(_close_phone)
	var tabs := GridContainer.new()
	tabs.columns = 5
	tabs.add_theme_constant_override("h_separation", 4)
	tabs.add_theme_constant_override("v_separation", 4)
	v.add_child(tabs)
	var apps := [["Messages", "\u2709"], ["Map", "\u25a3"], ["Products", "\u25c6"], ["Money", "$"],
		["Science", "\u2697"], ["Equipment", "\u2692"], ["Wildlife", "\u2766"], ["Skills", "\u2605"], ["Secrets", "?"], ["Settings", "\u2699"]]
	for app in apps:
		var tb := _btn(tabs, app[1] + " " + app[0], 15)
		tb.custom_minimum_size = Vector2(0, 44)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tab_name: String = app[0]
		tb.pressed.connect(func() -> void:
			phone_tab = tab_name
			_refresh_phone())
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	phone_content = VBoxContainer.new()
	phone_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	phone_content.add_theme_constant_override("separation", 8)
	phone_scroll = scroll
	scroll.add_child(phone_content)
	var close := _btn(v, "\u2715 Close Phone", 28)
	close.custom_minimum_size = Vector2(0, 74)
	close.pressed.connect(_close_phone)
	phone_panel.visible = false

func _show_start() -> void:
	start_panel.visible = true
	started = false
	var sc := start_panel.find_child("StartScroll", false, false) as ScrollContainer
	if sc:
		sc.set_deferred("scroll_vertical", 0)
	_fit_responsive_panels()

func _start_game() -> void:
	start_panel.visible = false
	started = true
	_last_cash_seen = cash
	_ui_sfx("ui_open")
	if OS.has_feature("pc"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	toast("Day %d. Push joystick to the edge (or Sprint Lock) to RUN - watch stamina. Motel room ahead." % day)

func _toggle_pause() -> void:
	if not started:
		return
	paused_game = not paused_game
	pause_panel.visible = paused_game
	_ui_sfx("ui_open" if paused_game else "ui_close", -6.0)
	if paused_game:
		pause_panel.move_to_front()
	if OS.has_feature("pc"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused_game else Input.MOUSE_MODE_CAPTURED

func _close_phone() -> void:
	# Unconditional: phone can be opened from start/pause Settings where
	# started/paused guards in _toggle_phone made Close a dead button.
	phone_panel.visible = false
	_ui_sfx("ui_close", -6.0)
	if OS.has_feature("pc") and started and not paused_game and not menu_panel.visible:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _open_phone(tab := "") -> void:
	if tab != "":
		phone_tab = tab
	phone_panel.visible = true
	phone_panel.move_to_front()
	_ui_sfx("ui_open", -6.0)
	_refresh_phone()
	if OS.has_feature("pc"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _toggle_phone() -> void:
	if phone_panel.visible:
		_close_phone()
	elif started:
		_open_phone()

# Universal Back: Android system Back, Esc, controller B/Circle.
# One level at a time; no screen traps the player; never quits by accident.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back()

func _input(event: InputEvent) -> void:
	var is_back := false
	if event is InputEventKey and event.pressed and not event.echo:
		is_back = event.keycode in [KEY_ESCAPE, KEY_BACK]
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B:
		is_back = _any_ui_open()  # in open world B stays crouch (CoD muscle memory)
	if is_back:
		_handle_back()
		get_viewport().set_input_as_handled()

func _any_ui_open() -> bool:
	return hud_editing or lockpick.active or fishing.active or timing.active or menu_panel.visible or phone_panel.visible or pause_panel.visible or not started

func _handle_back() -> void:
	if hud_editing:
		_close_hud_editor(false)  # EXIT discards
	elif lockpick.active:
		lockpick.active = false
		lock_panel.visible = false
		toast("Backed away from the lock.")
	elif fishing.active:
		_fishing_end("Reeled in and packed up.")
	elif timing.active:
		timing.active = false
		timing_panel.visible = false
	elif menu_panel.visible:
		close_menu()
	elif phone_panel.visible:
		if phone_tab != "Messages":
			phone_tab = "Messages"  # app -> phone home
			_refresh_phone()
		else:
			_close_phone()
	elif pause_panel.visible:
		paused_game = false
		pause_panel.visible = false
		if OS.has_feature("pc") and started:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif not started:
		show_menu("Quit Standard Issue?", "Progress autosaves. Quit to your home screen?", [
			{"text": "Quit game", "fn": func() -> void: _save_game(); get_tree().quit()},
			{"text": "Stay", "fn": func() -> void: close_menu()}])
	elif started:
		_toggle_pause()  # in-world Back opens pause, never quits

func toast(msg: String) -> void:
	hud_toast.text = msg
	hud_toast.visible = msg != ""
	toast_timer = 4.5

func _menu_open() -> bool:
	return menu_panel.visible or phone_panel.visible or pause_panel.visible or not started or fishing.active or timing.active or lockpick.active

# Generic menu: title, body lines, buttons [{text, fn}], always a Close button.
func show_menu(title: String, body: String, buttons: Array) -> void:
	for child in menu_box.get_children():
		child.queue_free()
	_lbl(menu_box, title, 36, Color(0.55, 1, 0.65))
	if body != "":
		var bl := _lbl(menu_box, body, 24)
		bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for b in buttons:
		var btn := _btn(menu_box, b.text, 26)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var fn: Callable = b.fn
		btn.pressed.connect(func() -> void: fn.call())
	var close := _btn(menu_box, "Close", 26)
	close.pressed.connect(func() -> void:
		menu_panel.visible = false
		if OS.has_feature("pc") and started:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)
	menu_panel.visible = true
	menu_panel.move_to_front()
	for child in menu_box.get_children():
		if child is Button:
			child.grab_focus()
			break
	if OS.has_feature("pc"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close_menu() -> void:
	menu_panel.visible = false
	if OS.has_feature("pc") and started and not phone_panel.visible:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# ---------------------------------------------------------------- input & movement
func _unhandled_input(event: InputEvent) -> void:
	if not started or paused_game:
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		var vp := get_viewport().get_visible_rect().size
		if t.pressed:
			var joy_left: bool = _joy_center().x < vp.x * 0.5
			var in_joy_zone: bool = (t.position.x < vp.x * 0.42) if joy_left else (t.position.x > vp.x * 0.58)
			if in_joy_zone and t.position.y > vp.y * 0.42 and joy_touch == -1 and not _menu_open() and not hud_editing:
				joy_touch = t.index
				_update_joy(t.position)
			elif look_touch == -1 and not _menu_open() and not hud_editing:
				look_touch = t.index
				look_last = t.position
		else:
			if t.index == joy_touch:
				joy_touch = -1
				joy_vec = Vector2.ZERO
				_reset_joy_knob()
			if t.index == look_touch:
				look_touch = -1
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == joy_touch:
			_update_joy(d.position)
		elif d.index == look_touch and not _menu_open():
			yaw -= d.relative.x * 0.0042
			pitch = clampf(pitch - d.relative.y * 0.0042, -1.35, 1.35)
	elif event is InputEventMouseButton and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			firing = mb.pressed
			if mb.pressed:
				_fire_weapon()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var m := event as InputEventMouseMotion
		yaw -= m.relative.x * 0.0022
		pitch = clampf(pitch - m.relative.y * 0.0022, -1.35, 1.35)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_E: _do_current_interact()
			KEY_SPACE: _jump()
			KEY_TAB, KEY_M: _toggle_phone()
			KEY_SHIFT: pass
			KEY_R: _reload_weapon()
			KEY_Q:
				var owned_names := weapons.keys()
				current_weapon = owned_names[(owned_names.find(current_weapon) + 1) % owned_names.size()]
				_update_viewmodel(); _refresh_hotbar()

func _joy_center() -> Vector2:
	var vp := get_viewport().get_visible_rect().size
	var e: Array = hud_layout.get("joystick", [0.102, 0.782, 1.0, 1.0])
	return Vector2(float(e[0]) * vp.x, float(e[1]) * vp.y)

func _update_joy(pos: Vector2) -> void:
	var c := _joy_center()
	var rad := joy_base.size.x * 0.36 if joy_base else 70.0
	var off := pos - c
	if off.length() > rad:
		off = off.normalized() * rad
	joy_vec = off / rad
	var sc := joy_base as StickControl
	if sc:
		sc.knob = joy_vec
		sc.active = true
		sc.queue_redraw()

func _reset_joy_knob() -> void:
	var sc := joy_base as StickControl
	if sc:
		sc.knob = Vector2.ZERO
		sc.active = false
		sc.queue_redraw()

func _jump() -> void:
	if started and not _menu_open() and vehicle == "" and player.is_on_floor():
		vel_y = 6.2
		_sfx("jump", -9.0, rng.randf_range(0.94, 1.06))

func _physics_process(delta: float) -> void:
	if not started or paused_game or _menu_open():
		return
	if vehicle != "":
		_vehicle_physics(delta)
		return
	# input direction (joystick + WASD)
	var input_vec := Vector2(joy_vec.x, joy_vec.y)
	if Input.is_physical_key_pressed(KEY_W): input_vec.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S): input_vec.y += 1.0
	if Input.is_physical_key_pressed(KEY_A): input_vec.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D): input_vec.x += 1.0
	if input_vec.length() > 1.0:
		input_vec = input_vec.normalized()
	var want_sprint: bool = joy_vec.length() > 0.92 or sprint_lock or ui_settings.get("auto_sprint", false) and joy_vec.length() > 0.6 or Input.is_physical_key_pressed(KEY_SHIFT)
	if stamina <= 2.0:
		exhausted = true
	if exhausted and stamina > max_stamina * 0.35:
		exhausted = false
	var sprinting: bool = want_sprint and not exhausted and stamina > 2.0 and not sneaking and not prone and not skating and not ads_active
	sprinting_now = sprinting and input_vec.length() > 0.1
	var speed := 5.2
	if input_vec.length() > 0.55:
		speed = 6.6  # jog tier
	if prone: speed = 1.3
	elif not carrying.is_empty(): speed = 2.8
	elif skating: speed = 11.5
	elif sneaking: speed = 2.6
	elif sprinting: speed = 9.4
	if slide_timer > 0.0:
		slide_timer -= delta
		speed = 11.0
	if _in_swamp(player.global_position):
		speed *= 0.52  # shallow swamp water/mud slows walking
	if mud_stuck > 0.0:
		speed = 0.0
	var drain := 0.0
	if sprinting and input_vec.length() > 0.1:
		drain = 13.0
	if _in_swamp(player.global_position) and input_vec.length() > 0.1:
		drain += 6.0  # wading/swimming effort
	if not carrying.is_empty() and input_vec.length() > 0.1:
		drain += 7.0  # heavy loot/captive
	if weather in ["Heatwave", "Thunderstorm"] or _season() == "Wet Season":
		drain *= 1.45  # Florida humidity tax
	if drain > 0.0:
		stamina = maxf(0.0, stamina - delta * drain)
		stamina_regen_delay = 1.3
		if stamina <= 2.0 and not exhausted:
			exhausted = true
			toast("EXHAUSTED - catch your breath (food/drink/gym helps).")
	else:
		stamina_regen_delay = maxf(0.0, stamina_regen_delay - delta)
		if stamina_regen_delay <= 0.0:
			stamina = minf(max_stamina, stamina + delta * 11.0)
	var basis_y := Basis(Vector3.UP, yaw)
	var dir := (basis_y * Vector3(input_vec.x, 0, input_vec.y))
	if dir.length() > 0.001:
		dir = dir.normalized() * minf(1.0, input_vec.length())
	if player.is_on_floor():
		vel_y = -1.0
	else:
		vel_y -= 22.0 * delta
	player.velocity = Vector3(dir.x * speed, vel_y, dir.z * speed)
	player.move_and_slide()
	# v0.5 footsteps: distance-based so they track speed, not frame rate
	if player.is_on_floor() and input_vec.length() > 0.15 and mud_stuck <= 0.0:
		var travelled: float = player.get_real_velocity().length()
		_step_accum += travelled * delta
		var stride := 0.95 if sprinting_now else (0.62 if sneaking else 0.78)
		if _step_accum >= stride:
			_step_accum = 0.0
			_play_footstep()
	else:
		_step_accum = 0.0
	_apply_camera()
	# keep player in world (town + island + interiors are exempt via x>1500 check)
	var p := player.global_position
	if p.x < 1500.0 and p.z < 900.0:
		p.x = clampf(p.x, -470, 490)
		p.z = clampf(p.z, -470, 580)
		player.global_position = p
	if player.is_on_floor() and p.y > -2.0:
		last_safe_pos = p
	if p.y < -3.0 and p.x > 1500.0 or p.y < -8.0:
		player.global_position = last_safe_pos + Vector3(0, 1.0, 0)
		player.velocity = Vector3.ZERO
		vel_y = 0.0
		toast("Recovered to solid ground. (Fall failsafe)")
	if last_player_pos != Vector3.ZERO and p.distance_to(last_player_pos) > 60.0:
		vel_y = 0.0
		player.velocity.y = 0.0
	last_player_pos = player.global_position

func _apply_camera() -> void:
	player.rotation.y = yaw
	head.rotation.x = pitch
	var target_h := 0.55 if prone else (1.25 if sneaking else 1.62)
	if sprinting_now:
		bob_phase += 0.32
		target_h += sin(bob_phase) * 0.055
	head.position.y = lerpf(head.position.y, target_h, 0.18)
	var base_fov := float(ui_settings.get("fov", 60.0))
	var target_fov := base_fov - 14.0 if ads_active else (base_fov + 5.0 if sprinting_now else base_fov)
	camera.fov = lerpf(camera.fov, target_fov, 0.16)
	if viewmodel:
		viewmodel.position = Vector3(0.0, -0.24, -0.55) if ads_active else (Vector3(0.42, -0.48, -0.6) if sprinting_now else Vector3(0.34, -0.32, -0.65))
		viewmodel.rotation.z = -0.5 if sprinting_now else 0.0

# Vehicles: boat (river) and tiny plane (takeoff/land, island missions).
func _vehicle_physics(delta: float) -> void:
	var throttle := -joy_vec.y
	if Input.is_physical_key_pressed(KEY_W): throttle += 1.0
	if Input.is_physical_key_pressed(KEY_S): throttle -= 1.0
	var steer := joy_vec.x
	if Input.is_physical_key_pressed(KEY_A): steer -= 1.0
	if Input.is_physical_key_pressed(KEY_D): steer += 1.0
	if vehicle == "car":
		var max_spd := float(VEHICLE_SPEEDS.get(str(current_vehicle_ent.get("type", "car")), 24.0))
		vehicle_speed = clampf(vehicle_speed + throttle * delta * 13.0, -8.0, max_spd)
		if throttle == 0.0:
			vehicle_speed = move_toward(vehicle_speed, 0.0, delta * 7.0)
		yaw -= steer * delta * clampf(absf(vehicle_speed) / 12.0, 0.0, 1.0) * 1.15 * signf(vehicle_speed if vehicle_speed != 0.0 else 1.0)
		var cfwd := Basis(Vector3.UP, yaw) * Vector3(0, 0, -1)
		player.velocity = cfwd * vehicle_speed
		player.velocity.y = -4.0
		player.move_and_slide()
		_apply_camera()
		if vehicle_node:
			vehicle_node.global_position = player.global_position + Vector3(0, -0.55, 0)
			vehicle_node.rotation.y = yaw
		hud_objective.text = "Driving - %d km/h. Interact to park." % int(absf(vehicle_speed) * 3.6)
		if absf(vehicle_speed) > 17.0 and wanted == 0 and rng.randf() < delta * 0.05:
			heat = minf(100.0, heat + 6.0)
			toast("Speeding draws police attention...")
	elif vehicle in ["boat", "airboat", "jetski"]:
		var max_spd := 17.0
		var accel := 9.0
		var turn := 0.9
		if vehicle == "airboat":
			max_spd = 28.0 if airboat_up.engine else 23.0
			accel = 13.0; turn = 0.72
		elif vehicle == "jetski":
			max_spd = [0.0, 21.0, 26.0, 32.0][clampi(jetski_tier, 1, 3)] + (3.0 if jetski_up.engine else 0.0)
			accel = 16.0; turn = 1.45
		if water_fuel <= 0.0:
			max_spd = 2.5
			if rng.randf() < delta * 0.2:
				toast("Out of fuel! Limp to marina/shack to refuel ($40).")
		water_fuel = maxf(0.0, water_fuel - delta * absf(vehicle_speed) * 0.045)
		vehicle_speed = clampf(vehicle_speed + throttle * delta * accel, -4.0 if vehicle == "boat" else -1.2, max_spd)
		if throttle == 0.0:
			vehicle_speed = move_toward(vehicle_speed, 0.0, delta * (2.2 if vehicle == "airboat" else 4.5))
		yaw -= steer * delta * turn * clampf(absf(vehicle_speed) / 8.0, 0.0, 1.0) * (1.25 if vehicle == "jetski" else 1.0)
		# grounding: boat/jetski suffer in swamp shallows, airboat skims over
		var in_swamp := _in_swamp(player.global_position)
		var in_channel := absf(player.global_position.x - 322.0) < 9.0 or absf(fmod(player.global_position.z + 420.0, 70.0)) < 9.0
		if in_swamp and not in_channel and vehicle != "airboat":
			if absf(vehicle_speed) > 4.0:
				vehicle_speed = move_toward(vehicle_speed, 3.0, delta * 14.0)
				if rng.randf() < delta * 0.7:
					toast("%s grounding in swamp mud! Channels or airboat only." % vehicle.capitalize())
			if vehicle == "jetski" and absf(vehicle_speed) > 9.0 and rng.randf() < delta * 0.5:
				_jetski_fall("Jetski grounds hard in the mud!")
				return
		var fwd := Basis(Vector3.UP, yaw) * Vector3(0, 0, -1)
		# airboat drift/slide: velocity lags heading
		if vehicle == "airboat":
			vehicle_vel = vehicle_vel.lerp(fwd * vehicle_speed, clampf(delta * 1.35, 0.0, 1.0))
		else:
			vehicle_vel = fwd * vehicle_speed
		# jetski wake-ramp jumps + stunt air
		if vehicle == "jetski":
			for rp in [Vector3(432, 0, -60), Vector3(438, 0, 190), Vector3(425, 0, 330)]:
				if player.global_position.distance_to(rp + Vector3(0, player.global_position.y, 0)) < 7.0 and vehicle_speed > 10.0 and vehicle_air_y <= 0.01:
					vehicle_air_vel = 6.5 + vehicle_speed * 0.22
					toast("AIRBORNE off the wake ramp!")
					if mission.get("type", "") == "thrill":
						mission.ramps = int(mission.get("ramps", 0)) + 1
						if int(mission.ramps) >= 3:
							cash += int(mission.pay); reputation += 1
							toast("Thrill rides complete: +$%d. Passenger survived, mostly." % int(mission.pay))
							mission = {}
			if absf(steer) > 0.85 and absf(vehicle_speed) > 17.0 and rng.randf() < delta * (0.18 if jetski_up.hull else 0.55):
				_jetski_fall("Hard turn at speed!")
				return
		if vehicle_air_y > 0.0 or vehicle_air_vel > 0.0:
			vehicle_air_vel -= 17.0 * delta
			vehicle_air_y = maxf(0.0, vehicle_air_y + vehicle_air_vel * delta)
			if vehicle_air_y <= 0.0:
				vehicle_air_vel = 0.0
				if vehicle == "jetski" and absf(vehicle_speed) > 20.0 and rng.randf() < 0.18:
					_jetski_fall("Rough landing!")
					return
		player.velocity = vehicle_vel
		player.velocity.y = (0.9 + vehicle_air_y - player.global_position.y) * 4.0
		player.move_and_slide()
		_apply_camera()
		if vehicle_node:
			vehicle_node.global_position = player.global_position + Vector3(0, -0.55, 0)
			vehicle_node.rotation.y = yaw
			vehicle_node.rotation.z = clampf(-steer * absf(vehicle_speed) * 0.008, -0.32, 0.32)
			# airboat fan spin + headlamp at night
			for child in vehicle_node.get_children():
				if child.name == "fan_blade":
					child.rotation.z += delta * (4.0 + absf(vehicle_speed) * 2.2)
				if child.name == "headlamp" and child is SpotLight3D:
					child.light_energy = 2.4 if _is_night() else 0.0
		# wake spray
		if absf(vehicle_speed) > 7.0 and rng.randf() < delta * 14.0:
			var spray := ball(self, player.global_position - fwd * 3.4 + Vector3(rng.randf_range(-1, 1), -0.5, rng.randf_range(-1, 1)),
				Vector3(0.7, 0.5, 0.7), "white")
			var tw := create_tween()
			tw.tween_property(spray, "scale", Vector3(1.8, 1.1, 1.8), 0.55)
			tw.tween_callback(spray.queue_free)
		# airboat noise: police/gang attention, scares wildlife
		if vehicle == "airboat" and absf(vehicle_speed) > 6.0 and not airboat_up.muffler:
			if rng.randf() < delta * 0.045 and not _in_swamp(player.global_position):
				heat = minf(100.0, heat + 3.0)
				toast("Airboat fan roar carries across town. Attention rising (muffler = stealth).")
			for a in animals:
				if a.node.global_position.distance_to(player.global_position) < 42.0 and SPECIES[a.species].move == "fly":
					a.target = a.node.global_position + Vector3(rng.randf_range(-80, 80), 16, rng.randf_range(-80, 80))
		if rng.randf() < delta * 0.08:
			_gain_skill("driving", 1)
		hud_objective.text = "%s - %d kn, fuel %d%%. Fish hotbar anchored, Interact to step off.%s" % [
			vehicle.capitalize(), int(absf(vehicle_speed) * 1.9), int(water_fuel),
			" STOLEN " + str(current_vehicle_ent.get("plate", "")) if current_vehicle_ent.get("stolen", false) else ""]
	elif vehicle == "plane":
		vehicle_speed = clampf(vehicle_speed + throttle * delta * 16.0, 0.0, 62.0)
		yaw -= steer * delta * clampf(vehicle_speed / 34.0, 0.15, 1.0) * 0.75
		var airborne := player.global_position.y > 2.2
		var climb := 0.0
		if vehicle_speed > 26.0:
			climb = clampf((vehicle_speed - 26.0) * 0.16, 0.0, 5.5)
			if Input.is_physical_key_pressed(KEY_SPACE) or joy_vec.y < -0.85:
				climb += 3.0
			if Input.is_physical_key_pressed(KEY_CTRL):
				climb -= 4.0
		if airborne and vehicle_speed < 20.0:
			climb = -6.0  # stall
		var fwd := Basis(Vector3.UP, yaw) * Vector3(0, 0, -1)
		player.velocity = fwd * vehicle_speed + Vector3(0, climb, 0)
		var prev_vy := player.velocity.y
		player.move_and_slide()
		_apply_camera()
		if vehicle_node:
			vehicle_node.global_position = player.global_position + Vector3(0, -1.1, 0)
			vehicle_node.rotation.y = yaw
			vehicle_node.rotation.x = clampf(-climb * 0.03, -0.3, 0.3)
		hud_objective.text = "Plane - %d km/h  alt %dm. W throttle, A/D turn, Space climb. Land slow on a runway." % [
			int(vehicle_speed * 3.6), int(maxf(0.0, player.global_position.y))]
		if player.is_on_floor() and airborne == false and prev_vy < -9.0:
			_crash_plane()
		if player.global_position.y < -4.0:
			_crash_plane()

func _crash_plane() -> void:
	var cost := mini(cash, 250)
	cash -= cost
	vehicle = ""; vehicle_speed = 0.0
	if vehicle_node: vehicle_node.queue_free(); vehicle_node = null
	player.global_position = Vector3(150, 1.2, 478)
	toast("You pranged the plane. Repairs and embarrassment: -$%d. Skyler is not impressed." % cost)
	heat = minf(100.0, heat + 15.0)
	_refresh_all_ui()

# ---------------------------------------------------------------- main loop
func _process(delta: float) -> void:
	var _vps := get_viewport().get_visible_rect().size
	if _vps != _last_vp_size and _vps.x > 10.0:
		_last_vp_size = _vps
		_fit_responsive_panels()
	_refresh_hud_visibility()
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0:
			hud_toast.text = ""
	if not started or paused_game:
		return
	# time
	time_hours += delta * 24.0 / DAY_SECONDS
	if time_hours >= 24.0:
		time_hours -= 24.0
		_new_day()
	_update_sky()
	tick_timer += delta
	if tick_timer >= 1.0:
		tick_timer = 0.0
		_tick_second()
	_update_npcs(delta)
	_update_cops(delta)
	_combat_tick(delta)
	_weather_tick(delta)
	_poll_controller(delta)
	_traffic_tick(delta)
	if ui_settings.get("gyro", false) and started and not _menu_open():
		var g := Input.get_gyroscope()
		yaw += g.y * delta * 0.9
		pitch = clampf(pitch + g.x * delta * 0.7, -1.25, 1.25)
	_update_wildlife(delta)
	_update_interact_scan()
	_update_hud()
	if fps_label and fps_label.visible:
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	for pp in pots:
		if pp.strain != "" and pp.node:
			pp.node.rotation.z = sin(Time.get_ticks_msec() * 0.0016 + float(pp.index) * 1.7) * 0.018
	_animate_craft()
	if minimap: minimap.queue_redraw()
	if compass: compass.queue_redraw()
	if marker:
		marker.visible = has_objective
		if has_objective:
			marker.global_position = objective_pos + Vector3(0, 3.2 + sin(Time.get_ticks_msec() * 0.004) * 0.5, 0)
	# v0.5 audio: ambience beds, weather layer, engine pitch, siren distance
	_audio_tick(delta)
	if cash > _last_cash_seen:
		_sfx("cash", -8.0, rng.randf_range(0.97, 1.05))
	_last_cash_seen = cash
	save_timer -= delta
	if save_timer <= 0.0:
		save_timer = 45.0
		_save_game()

func _new_day() -> void:
	day += 1
	var eq_day := _equip_stats()
	power_bill_due = maxi(0, int(round(float(maxi(int(eq_day.watts), 0)) * 24.0 / 1000.0 * 0.18)))
	if power_bill_due > 0:
		var paid := mini(cash, power_bill_due)
		cash -= paid
		messages.append("Power bill: $%d for %dW of grow equipment%s." % [power_bill_due, int(eq_day.watts), " (paid)" if paid == power_bill_due else " - SHORT, pay up or lights suffer"])
	if int(eq_day.watts) > 3500 and int(owned_equipment.get("breaker_panel", 0)) == 0 and int(owned_equipment.get("generator", 0)) == 0:
		breaker_tripped = true
		toast("BREAKER TRIPPED - equipment load %dW. Reset in Phone > Equipment or buy an upgraded panel/generator." % int(eq_day.watts))
	for b in businesses:
		_restock(b)
		if owned.get(b.id, false):
			legit_pool[b.id] = int(legit_pool.get(b.id, 0)) + int(b.daily_income)
	heat = maxf(0.0, heat - 18.0)
	investigation = maxf(0.0, investigation - 6.0)
	raid_warned = false
	_wildlife_new_day()
	messages.append("Day %d in Palmetto Flats. Stores restocked, fronts earned." % day)
	toast("Day %d. Stores restocked." % day)

func _update_sky() -> void:
	var t := time_hours / 24.0
	var sun_angle := (t - 0.25) * TAU
	sun.rotation_degrees = Vector3(rad_to_deg(-sun_angle) - 90.0, -35, 0)
	var daylight := clampf(sin((time_hours - 6.0) / 12.0 * PI), 0.0, 1.0) if time_hours > 5.5 and time_hours < 19.5 else 0.0
	sun.light_energy = lerpf(0.1, 1.05, daylight)
	sun.light_color = Color(1.0, 0.62, 0.42).lerp(Color(1.0, 0.96, 0.88), daylight)
	sun.shadow_opacity = lerpf(0.25, 0.62, daylight)
	var top_day := Color(0.22, 0.48, 0.85)
	var hor_day := Color(0.74, 0.86, 0.95)
	var top_dusk := Color(0.3, 0.34, 0.62)
	var hor_dusk := Color(0.98, 0.56, 0.34)
	var top_night := Color(0.015, 0.03, 0.09)
	var hor_night := Color(0.07, 0.1, 0.2)
	var top: Color
	var hor: Color
	if daylight > 0.55:
		top = top_day; hor = hor_day
	elif daylight > 0.08:
		var f := (daylight - 0.08) / 0.47
		top = top_dusk.lerp(top_day, f); hor = hor_dusk.lerp(hor_day, f)
	else:
		var f2 := daylight / 0.08
		top = top_night.lerp(top_dusk, f2); hor = hor_night.lerp(hor_dusk, f2)
	if weather in ["Rain", "Thunderstorm", "Fog"]:
		top = top.lerp(Color(0.42, 0.47, 0.53), 0.65)
		hor = hor.lerp(Color(0.62, 0.66, 0.7), 0.65)
		sun.light_energy *= 0.55
	if sky_mat:
		sky_mat.sky_top_color = top
		sky_mat.sky_horizon_color = hor
		sky_mat.ground_horizon_color = hor.darkened(0.12)
	var env_res := world_env.environment
	env_res.fog_light_color = hor
	env_res.ambient_light_energy = lerpf(0.5, 0.62, daylight)
	env_res.glow_intensity = lerpf(0.65, 0.3, daylight)
	mats["lamp"].emission_energy_multiplier = lerpf(2.2, 0.15, daylight)
	mats["window"].emission_energy_multiplier = lerpf(0.55, 0.18, daylight)
	mats["glass"].emission_energy_multiplier = lerpf(0.4, 0.28, daylight)
	mats["headlight"].emission_energy_multiplier = lerpf(2.4, 0.5, daylight)
	if mats.has("cloud"):
		mats["cloud"].albedo_color = Color(1, 1, 1, 0.82).lerp(Color(0.16, 0.18, 0.28, 0.75), 1.0 - daylight)
	for cl in clouds:
		cl.position.x += 0.012
		if cl.position.x > 760.0:
			cl.position.x = -760.0

func _is_curfew() -> bool:
	return time_hours >= 22.0 or time_hours < 6.0

func _tick_second() -> void:
	_wildlife_tick_second()
	_traffic_infractions()
	_tick_plants()
	_tick_batches()
	# orders generation
	order_timer -= 1.0
	if order_timer <= 0.0:
		order_timer = rng.randf_range(35.0, 70.0)
		_maybe_new_order()
	# order deadlines
	for o in orders:
		if o.state == "accepted" and _abs_hours() > o.deadline_abs:
			o.state = "expired"
			reputation = maxi(0, reputation - 2)
			messages.append("%s: you ghosted me. Order cancelled." % o.customer)
			toast("Order from %s expired. Reputation -2." % o.customer)
			_update_objective()
	# dealer auto-sales
	if dealer.recruited and dealer.stock > 0:
		dealer.timer -= 1.0
		if dealer.timer <= 0.0:
			dealer.timer = 40.0
			dealer.stock -= 1
			var price := int(bagged.get(dealer.product, {}).get("price", 40))
			dealer.cash += int(price * 0.7)
			reputation += 0  # dealer sales build cash, not your name
	# washing: pool -> bank at business rate per day
	for bid in wash_pool.keys():
		var amt := int(wash_pool[bid])
		if amt > 0:
			var b := _business_by_id(bid)
			var rate := maxi(1, int(b.wash_rate / 240.0))  # per second slice of daily capacity
			var moved := mini(amt, rate)
			wash_pool[bid] = amt - moved
			bank += moved
	# heat decay / investigation / raid risk
	if wanted == 0:
		heat = maxf(0.0, heat - 0.12)
	if heat > 70.0:
		investigation = minf(100.0, investigation + 0.25)
	if investigation > 80.0 and not raid_warned:
		raid_warned = true
		messages.append("Unknown number: police are building a case. Clean house or move stock. Raid risk high.")
		toast("WARNING: investigation high - raid risk. Sleep, lay low, move stock.")
	if investigation >= 100.0:
		investigation = 40.0
		raid_warned = false
		var lost := 0
		for bch in batches:
			lost += int(bch.qty)
		batches.clear()
		var fine := mini(cash, 400)
		cash -= fine
		toast("RAID! Police seized stored batches (%d units) and fined you $%d." % [lost, fine])
		_refresh_all_ui()
	if mission.get("type", "") == "boat" and player.global_position.distance_to(objective_pos) < 18.0:
		cash += int(mission.pay)
		reputation += 2
		toast("Boat delivery done: +$%d." % int(mission.pay))
		mission = {}
		has_objective = false
		_update_objective(); _refresh_all_ui()
	# faction poaching / robbery events (light-touch)
	if rng.randf() < 0.004:
		_faction_event()

func _abs_hours() -> float:
	return (day - 1) * 24.0 + time_hours

func _faction_event() -> void:
	var ids := factions.keys()
	var fid: String = ids[rng.randi() % ids.size()]
	var f: Dictionary = factions[fid]
	if f.rep < -20 and dealer.recruited and dealer.cash > 100:
		var stolen := int(dealer.cash * 0.5)
		dealer.cash -= stolen
		messages.append("%s robbed Milo. Lost $%d of dealer cash." % [f.name, stolen])
		toast("%s robbed your dealer (-$%d)." % [f.name, stolen])
	elif f.rep < 0:
		var unlocked := customers.filter(func(c: Dictionary) -> bool: return c.unlocked)
		if unlocked.size() > 3:
			var c: Dictionary = unlocked[rng.randi() % unlocked.size()]
			c.unlocked = false
			messages.append("%s poached %s with cheaper product. Win them back with a sample." % [f.name, c.name])
			toast("%s poached customer %s." % [f.name, c.name])

# ---- plant science tick (1s)
func _tick_plants() -> void:
	# weather feeds indoor climate: storms push humidity, heatwave pushes temp
	if weather in ["Rain", "Thunderstorm"]:
		env.humidity = clampf(env.humidity + 0.08, 15, 95)
	if weather == "Heatwave":
		env.temp = clampf(env.temp + 0.02, 12, 38)
	if weather == "Cold Snap":
		env.temp = clampf(env.temp - 0.03, 12, 38)
	for p in pots:
		if p.strain == "":
			continue
		var s: Dictionary = STRAINS[p.strain]
		p.moisture = clampf(p.moisture - 0.55, 0.0, 100.0)
		# nutrient uptake: veg eats N, flower eats P/K
		var flowering: bool = p.growth > 0.55
		if flowering:
			p.p = clampf(p.p - 0.35, 0, 100); p.k = clampf(p.k - 0.3, 0, 100); p.n = clampf(p.n - 0.12, 0, 100)
		else:
			p.n = clampf(p.n - 0.4, 0, 100); p.p = clampf(p.p - 0.1, 0, 100); p.k = clampf(p.k - 0.15, 0, 100)
		# stress scoring vs strain ideals
		var eq := _equip_stats()
		var eff_temp: float = env.temp + float(eq.temp)
		var eff_hum: float = clampf(env.humidity + float(eq.hum), 10.0, 98.0)
		var stress := 0.0
		var notes: Array = []
		if eff_temp < s.temp[0]: stress += (s.temp[0] - eff_temp) * 0.25; notes.append("cold")
		if eff_temp > s.temp[1]: stress += (eff_temp - s.temp[1]) * 0.3; notes.append("heat stress")
		if eff_hum < s.hum[0]: stress += (s.hum[0] - eff_hum) * 0.06; notes.append("dry air")
		if eff_hum > s.hum[1]:
			stress += (eff_hum - s.hum[1]) * 0.08
			notes.append("mould risk" if flowering else "humid")
		if p.moisture < 25.0: stress += (25.0 - p.moisture) * 0.08; notes.append("thirsty")
		if p.moisture > 85.0: stress += (p.moisture - 85.0) * 0.1; notes.append("overwatered/root stress")
		if p.ph < s.ph[0] or p.ph > s.ph[1]: stress += 1.1; notes.append("pH lockout")
		var main_nut: float = p.p if flowering else p.n
		if main_nut < 22.0: stress += 1.2; notes.append("nutrient deficiency (yellowing)")
		if main_nut > 92.0: stress += 1.0; notes.append("nutrient burn")
		# light: veg wants 18h blue-ish, flower wants 12h red-ish
		var ideal_hours := 12.0 if flowering else 18.0
		stress += absf(env.light_hours - ideal_hours) * 0.12
		if (flowering and env.spectrum != "Flower") or (not flowering and env.spectrum != "Veg"):
			stress += 0.7; notes.append("wrong spectrum")
		stress *= (1.25 - float(s.hardy) * 0.6)
		p.notes = notes
		if stress < 0.7:
			p.health = clampf(p.health + 0.5, 0, 100)
		else:
			p.health = clampf(p.health - stress * 0.55, 0, 100)
		var light_factor := float(eq.light)
		var rate := light_factor * clampf(p.health / 100.0, 0.15, 1.15) / float(s.cycle)
		p.growth = clampf(p.growth + rate, 0.0, 1.15)
		if p.growth >= 1.0:
			p.maturity = clampf(p.maturity + 0.006, 0.0, 1.0)  # trichomes clear->cloudy->amber
		p.quality = clampf(p.health * 0.75 + _maturity_quality(p.maturity) * 0.25 + float(eq.quality), 0, 100)
		_update_plant_visual(p)

func _maturity_quality(m: float) -> float:
	# peak at cloudy (0.45-0.7), clear = weak, amber = sleepy/overripe
	if m < 0.3: return 45.0 + m * 100.0
	if m < 0.7: return 100.0
	return maxf(45.0, 100.0 - (m - 0.7) * 160.0)

func _trichome_text(m: float) -> String:
	if m < 0.3: return "clear (too early, weak)"
	if m < 0.7: return "cloudy (peak potency)"
	return "amber (overripe, sleepy)"

func _plant_stage(p: Dictionary) -> String:
	if p.strain == "": return "Empty"
	if p.growth < 0.18: return "Seedling"
	if p.growth < 0.55: return "Vegetative"
	if p.growth < 1.0: return "Flowering"
	return "READY"

func _update_plant_visual(p: Dictionary) -> void:
	var node: Node3D = p.node
	if node == null:
		return
	# rebuild only when something visibly changed (called every science tick)
	var vis_key := "%s|%s|%d|%d|%d" % [p.strain, _plant_stage(p),
		int(p.growth * 14.0), int(p.health / 22.0), int(p.maturity * 4.0)]
	if str(p.get("_vis_key", "")) == vis_key and node.get_child_count() > 0:
		return
	p["_vis_key"] = vis_key
	for child in node.get_children():
		child.queue_free()
	if p.strain == "":
		return
	var s: Dictionary = STRAINS[p.strain]
	var strain_h: float = float({"Palmetto Purple": 0.92, "Sunshine Haze": 1.22, "Swamp Gas": 1.05, "Mango Mirage": 0.85}.get(p.strain, 1.0))
	var g: float = clampf(p.growth, 0.0, 1.1)
	var h: float = (0.22 + g * 1.85) * strain_h
	var thirsty: bool = p.moisture < 28.0
	var droop := 0.5 if thirsty else 0.0
	var leaf_mat := "leaf2"
	if p.health < 38.0:
		leaf_mat = "brown"
	elif p.health < 62.0 or (p.n < 24.0 and g < 0.55):
		leaf_mat = "yellow"
	elif p.strain == "Palmetto Purple":
		if not mats.has("leaf_purple"):
			_mat("leaf_purple", Color(0.42, 0.52, 0.34))
		leaf_mat = "leaf_purple"
	# soil surface + main stem with segments
	cyl(node, Vector3(0, 0.03, 0), Vector3(0.98, 0.1, 0.98), "soil_dark")
	var stem := cyl(node, Vector3(0, h / 2.0, 0), Vector3(0.13 + g * 0.09, h, 0.13 + g * 0.09), "leaf")
	stem.rotation.z = droop * 0.22
	if g < 0.18:
		# seedling: two cotyledons + first true leaves
		for i in range(4):
			var ang := i * TAU / 4.0 + 0.4
			var lf := box(node, Vector3(sin(ang) * 0.24, h + 0.05, cos(ang) * 0.24), Vector3(0.42, 0.05, 0.2), "leaf2")
			lf.rotation.y = -ang
			lf.rotation.z = -0.35
	else:
		# branches with fan leaves (flattened, angled, droop when thirsty)
		var tiers := 3 + int(g * 4.0)
		for t in range(tiers):
			var ty := h * (0.32 + 0.62 * float(t) / float(maxi(tiers - 1, 1)))
			var spread := (0.34 + g * 0.62) * (1.0 - float(t) / float(tiers) * 0.38)
			for i in range(3):
				var ang := float(t) * 1.13 + i * TAU / 3.0
				var dir := Vector3(sin(ang), 0, cos(ang))
				var br := cyl(node, dir * spread * 0.42 + Vector3(0, ty, 0), Vector3(0.07, spread, 0.07), "leaf")
				br.rotation.z = dir.x * 1.05
				br.rotation.x = -dir.z * 1.05
				for k in range(3):
					var lf2 := box(node, dir * (spread * (0.72 + k * 0.2)) + Vector3(0, ty + 0.14 - droop * 0.3 + k * 0.05, 0),
						Vector3(0.54 + g * 0.3, 0.07, 0.34 + g * 0.16), leaf_mat)
					lf2.rotation.y = -ang + float(k - 1) * 0.55
					lf2.rotation.z = -0.28 - droop * 0.75
				# nutrient-burn tips / mould / pest spots as visible marks
				if (p.n > 94.0 or p.p > 94.0) and t == tiers - 1:
					ball(node, dir * spread + Vector3(0, ty + 0.2, 0), Vector3(0.2, 0.12, 0.2), "orange")
				if env.humidity > 72.0 and g > 0.55 and i == 0:
					ball(node, dir * spread * 0.8 + Vector3(0, ty + 0.24, 0), Vector3(0.3, 0.16, 0.3), "grey")
	if g > 0.55:
		# flowering: bud colas in strain colour + pistil hairs + trichome sparkle
		var bud_mat: String = "bud_" + p.strain
		if not mats.has(bud_mat):
			_mat(bud_mat, s.color, 0.12)
		var bud_n := 4 + int(g * 5.0)
		for i in range(bud_n):
			var ang := i * 2.4
			var by := h - 0.12 - float(i) * (h * 0.52 / float(bud_n))
			var brad := 0.12 + float(i) * 0.045
			var bud := cyl(node, Vector3(sin(ang) * brad, by, cos(ang) * brad),
				Vector3(0.34 + g * 0.16, 0.52 + g * 0.3, 0.34 + g * 0.16), bud_mat)
			bud.rotation.z = sin(ang) * 0.24
			bud.rotation.x = -cos(ang) * 0.24
			for k in range(3):
				ball(node, Vector3(sin(ang + k * 2.1) * (brad + 0.16), by + 0.18, cos(ang + k * 2.1) * (brad + 0.16)),
					Vector3(0.09, 0.16, 0.09), "orange" if p.strain == "Mango Mirage" else "white")
			if p.maturity > 0.3:
				var spark_mat := "gold" if p.maturity > 0.7 else "white"
				for k in range(3):
					ball(node, Vector3(sin(ang + k * 1.7) * (brad + 0.2), by + 0.05 + k * 0.14, cos(ang + k * 1.7) * (brad + 0.2)),
						Vector3(0.07, 0.07, 0.07), spark_mat)
	# small pot tag: strain + stage (not giant floating text)
	box(node, Vector3(0.42, 0.22, 0.5), Vector3(0.07, 0.5, 0.07), "white")
	var tag := label3d(node, Vector3(0.42, 0.52, 0.56), "%s\n%s" % [p.strain, _plant_stage(p)],
		52, Color(0.92, 0.98, 0.9), true)
	tag.pixel_size = 0.0026
	tag.visibility_range_end = 16.0

# ---- batches: drying / curing / spoilage
func _tick_batches() -> void:
	var changed := false
	for b in batches:
		match b.state:
			"drying":
				# moisture science: rate from temp/airflow, floor from humidity
				var rate: float = 0.55 + (dry_env.temp - 16.0) * 0.05 + dry_env.airflow * 0.22
				var floor_m := clampf(dry_env.humidity * 0.16, 4.0, 22.0)
				b.moisture = maxf(floor_m, b.moisture - rate)
				if dry_env.temp > 27.0:
					b.quality = clampf(b.quality - 0.35, 0, 100)  # harsh, terpene loss
				if b.moisture <= 13.0:
					b.state = "curing"
					b.timer = 90.0
					toast("%s dried to %d%% moisture. Now curing - quality improves with time." % [b.name, int(b.moisture)])
					changed = true
				if b.moisture > 20.0 and dry_env.humidity > 65.0 and rng.randf() < 0.01:
					b.quality = clampf(b.quality - 12.0, 0, 100)
					toast("Mould warning on %s! Humidity too high while wet." % b.name)
			"curing":
				b.timer -= 1.0
				b.quality = clampf(b.quality + 0.06, 0, 100)
				if b.timer <= 0.0:
					b.state = "cured"
					toast("%s cured and ready to package/mix (quality %s)." % [b.name, _grade(b.quality)])
					changed = true
			"raw":
				b.timer -= 1.0
				if b.timer <= 0.0:
					b.quality = clampf(b.quality - 5.0, 0, 100)
					b.timer = 120.0
					toast("Raw %s is degrading - get it on a drying rack." % b.name)
	if changed:
		_refresh_hotbar()

func _grade(q: float) -> String:
	if q >= 88.0: return "S"
	if q >= 74.0: return "A"
	if q >= 58.0: return "B"
	if q >= 40.0: return "C"
	return "D"

func _move_npc(node: Node3D, target: Vector3, speed: float, delta: float) -> bool:
	var pos := node.global_position
	var to := target - pos
	to.y = 0
	if to.length() < 1.2:
		return true
	# v0.3.3: path around buildings/props/vehicles instead of through them
	var step := _steer_step(pos, to.normalized() * speed * delta, 0.45)
	if step.length() < 0.0001:
		return false  # boxed in this frame; caller timers pick a new target
	node.global_position = pos + step
	node.rotation.y = atan2(step.x, step.z)
	return false

func _update_npcs(delta: float) -> void:
	for c in customers:
		c.wander_t -= delta
		if c.wander_t <= 0.0:
			c.wander_t = rng.randf_range(4, 10)
			c.target = c.home + Vector3(rng.randf_range(-9, 9), 0, rng.randf_range(-2, 9))
		if c.has("target"):
			_move_npc(c.node, c.target, 1.5, delta)
			c.pos = c.node.global_position
	for p in peds:
		if p.get("tourist", false):
			continue
		p.timer = float(p.get("timer", 5.0)) - delta
		if _move_npc(p.node, p.target, 1.9, delta) or p.timer <= 0.0:
			p.timer = rng.randf_range(6, 14)
			var px := float(rng.randi_range(-4, 3) * 100) + 7.0
			p.target = Vector3(px, 0, rng.randf_range(-420, 420))
	for r in rival_dealers:
		r.timer -= delta
		if r.timer <= 0.0:
			r.timer = rng.randf_range(5, 12)
			r.target = r.home + Vector3(rng.randf_range(-35, 35), 0, rng.randf_range(-35, 35))
		if r.has("target"):
			_move_npc(r.node, r.target, 2.0, delta)
	for car in police_cars:
		car.t += delta * car.dir * 13.0
		var x := wrapf(car.t, -430.0, 370.0)
		car.node.global_position = Vector3(x, 0, car.lane)
		car.node.rotation.y = PI / 2.0 if car.dir > 0 else -PI / 2.0
	# district popup
	var d := _district_at(player.global_position)
	if d != district_name and player.global_position.x < 1500.0:
		district_name = d
		hud_district.text = d.to_upper()
		district_timer = 3.0
	if district_timer > 0.0:
		district_timer -= delta
		if district_timer <= 0.0:
			hud_district.text = ""

func _carried_baggies() -> int:
	var n := 0
	for k in bagged.keys():
		n += int(bagged[k].qty)
	return n

func _update_cops(delta: float) -> void:
	var ppos := player.global_position
	var in_interior := ppos.x > 1500.0
	for cop in cops:
		var node: Node3D = cop.node
		var dist := node.global_position.distance_to(ppos)
		match cop.state:
			"patrol":
				var wp: Vector3 = cop.route[cop.wp]
				if _move_npc(node, wp, cop.speed, delta):
					cop.wp = (cop.wp + 1) % cop.route.size()
				if not in_interior and vehicle == "" and dist < (26.0 if cop.k9 else 15.0):
					var suspicious := false
					if _carried_baggies() > 0 and (cop.k9 or _is_curfew() or heat > 35.0 or wanted > 0):
						suspicious = true
					if wanted > 0:
						suspicious = true
					if suspicious and not sneaking:
						cop.state = "approach"
						cop.timer = 14.0
						toast("%s: \"Hey! Hold it right there.\"" % cop.name)
			"approach":
				cop.timer -= delta
				_move_npc(node, ppos, 4.6 if wanted > 0 else 3.6, delta)
				if dist > 42.0 or in_interior:
					cop.state = "patrol"
					if wanted > 0:
						wanted = maxi(0, wanted - 1)
						heat = maxf(0.0, heat - 20.0)
						toast("You lost them. Wanted down.")
				elif dist < 2.6:
					_police_search(cop)
				elif cop.timer <= 0.0 and wanted == 0:
					cop.state = "patrol"
					toast("%s loses interest." % cop.name)
				if dist > 12.0 and dist < 40.0 and player.velocity.length() > 7.5 and wanted == 0 and _carried_baggies() > 0:
					wanted = 1
					heat = minf(100.0, heat + 25.0)
					toast("Running made it worse - WANTED.")

func _police_search(cop: Dictionary) -> void:
	cop.state = "patrol"
	var carried := _carried_baggies()
	if wanted > 0 or carried >= 6:
		_arrest(cop)
	elif carried > 0:
		bagged.clear()
		var fine := mini(cash, 60 + carried * 15)
		cash -= fine
		heat = minf(100.0, heat + 18.0)
		investigation = minf(100.0, investigation + 10.0)
		toast("%s searched you: %d baggies confiscated, $%d fine." % [cop.name, carried, fine])
	else:
		heat = maxf(0.0, heat - 5.0)
		toast("%s searched you. Clean. \"Move along.\"" % cop.name)
	_refresh_all_ui()

func _arrest(cop: Dictionary) -> void:
	bagged.clear()
	var seized := int(cash * (0.5 if upgrades.safe else 1.0))
	cash -= seized
	wanted = 0
	heat = 25.0
	reputation = maxi(0, reputation - 3)
	day += 1
	time_hours = 8.0
	for b in businesses:
		_restock(b)
	player.global_position = START_POS
	yaw = 0.0
	toast("%s arrested you. Woke up next morning: -$%d seized, product gone, rep -3." % [cop.name, seized])
	messages.append("Court notice: charges processed. Stay out of trouble (or don't get caught).")
	_save_game()
	_refresh_all_ui()

# ---------------------------------------------------------------- interaction
func _update_interact_scan() -> void:
	current_interact = {}
	if _menu_open() or vehicle != "":
		if vehicle != "":
			current_interact = {"id": "vehicle_exit", "label": "Step off / park", "pos": player.global_position}
		_update_prompt()
		return
	var ppos := player.global_position
	var best := 1e9
	for it in interactables:
		var d: float = it.pos.distance_to(ppos)
		if d < it.radius and d < best:
			best = d
			current_interact = {"id": it.id, "data": it.data, "pos": it.pos}
	# dynamic NPCs
	for c in customers:
		var d: float = c.node.global_position.distance_to(ppos)
		if d < 3.6 and d < best:
			best = d
			current_interact = {"id": "customer", "data": {"customer": c.name}, "pos": c.node.global_position}
	for p in peds:
		var d: float = p.node.global_position.distance_to(ppos)
		if d < 3.2 and d < best:
			best = d
			current_interact = {"id": "ped", "data": {}, "pos": p.node.global_position}
	if dealer_node:
		var d: float = dealer_node.global_position.distance_to(ppos)
		if d < 3.6 and d < best:
			best = d
			current_interact = {"id": "dealer", "data": {}, "pos": dealer_node.global_position}
	for r in rival_dealers:
		var d: float = r.node.global_position.distance_to(ppos)
		if d < 3.4 and d < best:
			best = d
			current_interact = {"id": "rival", "data": {"faction": r.faction}, "pos": r.node.global_position}
	for a in animals:
		if not a.node.visible:
			continue
		var d: float = a.node.global_position.distance_to(ppos)
		var radius := 4.6 if a.dead else 4.0
		if d < radius and d < best:
			best = d
			current_interact = {"id": "animal", "data": {"animal_id": int(a.id)}, "pos": a.node.global_position}
	for e in stealables:
		if current_vehicle_ent == e:
			continue
		var d2: float = e.node.global_position.distance_to(ppos)
		if d2 < 5.2 and d2 < best:
			best = d2
			current_interact = {"id": "vehicle_ent", "data": {"ent": e}, "pos": e.node.global_position}
	for ped in peds:
		if ped.get("unconscious", 0.0) > 0.0:
			continue
		var pd: float = ped.node.global_position.distance_to(ppos)
		if pd < 2.6 and pd < best and (sneaking or prone):
			best = pd
			current_interact = {"id": "pickpocket", "data": {"name": ped.get("name", "Local"),
				"kind": "tourist" if ped.get("tourist", false) else "local"}, "pos": ped.node.global_position}
	if not parked_vehicle.is_empty() and is_instance_valid(parked_vehicle.node):
		var d3: float = parked_vehicle.node.global_position.distance_to(ppos)
		if d3 < 5.0 and d3 < best:
			best = d3
			current_interact = {"id": "parked", "data": {}, "pos": parked_vehicle.node.global_position}
	hud_prompt.visible = not current_interact.is_empty()
	if not current_interact.is_empty():
		current_interact.label = _interact_label(current_interact)
	_update_prompt()

func _update_prompt() -> void:
	if current_interact.is_empty():
		hud_prompt.text = ""
		if btn_interact and not hud_editing:
			btn_interact.visible = false
	else:
		hud_prompt.text = current_interact.label
		if btn_interact:
			btn_interact.visible = true
			var cb := btn_interact as CircleButton
			cb.caption = current_interact.label
			var iid: String = current_interact.get("id", "")
			cb.icon_kind = "door" if iid in ["door", "exit", "house_door", "hotel_door", "chop_door", "shack_door", "back_door", "house_burglary", "hotel_room_lock"] else ("lock" if iid in ["safe", "lock_point", "gang_stash", "deposit_room", "bank_vault"] else ("talk" if iid in ["counter", "customer", "ped", "dealer", "faction", "rival", "hotel_counter", "chop_counter", "shack_counter"] else "hand"))
			cb.queue_redraw()

func _business_by_id(id: String) -> Dictionary:
	for b in businesses:
		if b.id == id:
			return b
	return {}

func _customer_by_name(n: String) -> Dictionary:
	for c in customers:
		if c.name == n:
			return c
	return {}

func _interact_label(it: Dictionary) -> String:
	match it.id:
		"door":
			var bid: String = it.data.business
			if bid == "motel_room": return "Enter Your Motel Room"
			if bid == "house": return "Enter House" + ("" if owned.get("house", false) else " (For Sale)")
			if bid == "warehouse": return "Enter Warehouse" + ("" if owned.get("warehouse", false) else " (For Sale)")
			var b := _business_by_id(bid)
			if b.is_empty(): return "Enter"
			if b.id == "speakeasy": return "Knock (unmarked door)"
			return "Enter " + b.name + ("" if _is_open(b) or owned.get(b.id, false) else " (closed)")
		"exit": return "Exit to Street"
		"house_door": return "Enter " + it.data.customer + "'s House"
		"counter":
			var b := _business_by_id(it.data.business)
			return "Talk to " + b.keeper
		"customer":
			var c := _customer_by_name(it.data.customer)
			return ("Deliver to " if _has_accepted_order_for(c.name) else "Talk to ") + c.name + ("" if c.unlocked else " (locked - sample?)")
		"ped": return "Chat / Offer Sample"
		"dealer": return "Talk to Milo"
		"rival": return "Rival Dealer (" + factions[it.data.faction].name + ")"
		"faction": return "Negotiate: " + factions[it.data.faction].name
		"pot":
			var p: Dictionary = pots[it.data.index]
			if p.strain == "": return "Empty Pot - Plant"
			return "%s %d%% - Tend" % [p.strain, int(p.growth * 100.0)]
		"tent_env": return "Grow Tent Environment"
		"drying": return "Drying Rack"
		"bench": return "Pack / Mix Bench"
		"craft": return {"kitchen": "Kitchen - Cook", "press": "Press Bench - Oils", "workshop": "Workshop - Legit Goods", "lab": "Lab Bench (Abstract)"}[it.data.station]
		"bed": return "Sleep Until Morning"
		"atm": return "Use ATM"
		"slots": return "Play Slots"
		"blackjack": return "Play Blackjack"
		"gym": return "Train (stamina)"
		"boat": return "Rent / Board Boat"
		"plane": return "Board Tiny Plane"
		"mission_board": return "Mission Board"
		"island_contact": return "Meet Island Contact"
		"vehicle_exit": return "Step Off / Park"
		"animal":
			var a := _animal_by_id(int(it.data.animal_id))
			if a.is_empty(): return "Animal"
			if a.dead: return "Harvest " + SPECIES[a.species].label
			if a.pet: return a.pet_name + " (pet) - commands/feed/train"
			return (a.name if a.name != "" else SPECIES[a.species].label) + " - feed/tame"
		"vehicle_ent":
			var e: Dictionary = it.data.ent
			return ("Carjack " if e.driver else "Steal / drive ") + e.type.capitalize() + " (" + str(e.plate) + ")"
		"parked": return "Remount " + str(parked_vehicle.get("type", "vehicle")).capitalize()
		"campfire": return "Campfire - Cook Meat/Fish"
		"fish_spot": return "Fish Here (" + str(it.data.zone) + ")"
		"hotel_door": return "Enter " + _hotel_by_id(it.data.hotel).name
		"hotel_counter": return "Front Desk - " + _hotel_by_id(it.data.hotel).clerk
		"hotel_bed": return "Hotel Bed - Sleep/Save"
		"hotel_stash": return "Stash Safe"
		"hotel_shower": return "Shower (heat/disguise refresh)"
		"hotel_tv": return "TV - News/Weather"
		"hotel_room_lock": return "Guest Room Door (lockpick?)"
		"chop_door": return "Enter No Questions Auto (Chop Shop)"
		"chop_counter": return "Talk to Salvage Sam"
		"shack_door": return "Enter Gator Gus Airboat Tours"
		"shack_counter": return "Talk to Gator Gus"
		"safe": return str(it.data.title) + " - Crack It"
		"back_door": return "Back Door (lockpick?)"
		"gang_stash": return factions[it.data.faction].name + " Stash (lockpick?)"
		"lock_point": return str(it.data.title) + " (lockpick?)"
		"atm_smash": return "ATM (smash/skim - risky)"
		"house_burglary": return it.data.customer + "'s Back Door (burglary?)"
		"bank_vault": return "Bank Vault / Heist"
		"deposit_room": return "Safe Deposit Boxes"
		"secret": return "Investigate..."
		"map_piece": return "Pick up map piece"
		"swamp_stash": return "Hidden Swamp Camp Stash"
		"pickpocket": return "Pickpocket " + str(it.data.name) + " (sneak)"
		"container": return "Search " + containers[int(it.data.idx)].name
		"eyesore": return "The Eyesore - climb / Gary"
		"holding": return "Holding Chair" + (" (captive: %s)" % captive.name if not captive.is_empty() else "")
	return "Interact"

func _has_accepted_order_for(customer_name: String) -> bool:
	for o in orders:
		if o.state == "accepted" and o.customer == customer_name:
			return true
	return false

func _update_hud() -> void:
	hud_cash.text = "$%d  (bank $%d)" % [cash, bank]
	var hh := int(time_hours)
	var mm := int((time_hours - hh) * 60.0)
	hud_time.text = "Day %d %02d:%02d%s %s | %s" % [day, hh, mm, " CURFEW" if _is_curfew() else "", _rank_name(), weather]
	var heat_stars := mini(5, int(heat / 20.0) + wanted)
	hud_heat.text = "Heat %s %d  Wanted %s  Inv %d%%" % ["\u2605".repeat(heat_stars) + "\u2606".repeat(5 - heat_stars),
		int(heat), "*".repeat(wanted) if wanted > 0 else "-", int(investigation)]
	if ui_settings.colourblind_heat:
		hud_heat.add_theme_color_override("font_color", Color(0.35, 0.65, 1.0) if heat > 60.0 else Color(1, 0.62, 0.1))
	else:
		hud_heat.add_theme_color_override("font_color", Color(1, 0.4, 0.3) if heat > 60.0 else Color(1, 0.75, 0.5))
	if hud_health:
		hud_health.value = health
	if last_cash_ui != -999999 and cash != last_cash_ui:
		_money_floater(cash - last_cash_ui)
	last_cash_ui = cash
	var rank_now := _rank_name()
	if last_rank_ui != "" and rank_now != last_rank_ui:
		_rank_banner(rank_now)
	last_rank_ui = rank_now
	if health < 30.0 and vignette:
		vignette.color.a = 0.16 + 0.12 * sin(Time.get_ticks_msec() * 0.006)
	hud_stamina.max_value = max_stamina
	hud_stamina.value = stamina
	_apply_hud_layout()
	if vehicle == "":
		var obj := objective_text
		if has_objective:
			obj += "  (%dm)" % int(player.global_position.distance_to(objective_pos))
		hud_objective.text = obj

func _rank_name() -> String:
	var r := "Street Rat"
	for rank in RANKS:
		if reputation >= rank[0]:
			r = rank[1]
	return r

func _update_objective() -> void:
	for o in orders:
		if o.state == "accepted":
			var c := _customer_by_name(o.customer)
			objective_pos = c.node.global_position
			has_objective = true
			objective_text = "Deliver %dx %s to %s ($%d)" % [o.qty, o.product, o.customer, o.price]
			return
	if waypoint_active:
		objective_pos = waypoint_pos
		has_objective = true
		objective_text = "Waypoint: " + waypoint_name
		return
	has_objective = false
	if _carried_baggies() > 0:
		objective_text = "Check phone for orders, or sample new customers"
	elif not batches.is_empty():
		objective_text = "Process your batches: dry, cure, package"
	else:
		objective_text = "Grow in the motel room / buy supplies in town"

func _refresh_all_ui() -> void:
	_refresh_hotbar()
	_update_objective()
	if phone_panel and phone_panel.visible:
		_refresh_phone()

func _slot_btn(icon: String, count_text: String, caption: String) -> CircleButton:
	var b := CircleButton.new()
	b.shape = "slot"
	b.icon_kind = icon
	b.count_text = count_text
	b.caption = caption
	b.custom_minimum_size = Vector2(54, 62)
	hotbar_box.add_child(b)
	return b

func _refresh_hotbar() -> void:
	if hotbar_box == null:
		return
	for child in hotbar_box.get_children():
		child.queue_free()
	var b1 := _slot_btn("seed", str(int(seeds.get(selected_seed, 0))), "Seeds")
	b1.pressed.connect(func() -> void:
		var keys := STRAINS.keys()
		selected_seed = keys[(keys.find(selected_seed) + 1) % keys.size()]
		_refresh_hotbar()
		toast("Selected seed: %s (x%d)" % [selected_seed, int(seeds.get(selected_seed, 0))]))
	var b2 := _slot_btn("bag", str(_carried_baggies()), "Bags")
	b2.pressed.connect(func() -> void: _toggle_phone())
	var bfish := _slot_btn("fish", "", "Fish")
	bfish.pressed.connect(func() -> void: _start_fishing("hotbar"))
	var b3 := _slot_btn("eat", str(int(items.get("food", 0)) + int(items.get("cooked_meat", 0))), "Eat")
	b3.pressed.connect(func() -> void:
		if int(items.get("cooked_meat", 0)) > 0:
			_eat_item("cooked_meat")
			_refresh_hotbar()
		elif int(items.get("food", 0)) > 0:
			items.food = int(items.food) - 1
			stamina = max_stamina
			toast("Hot meal. Stamina restored. (Protein + carbs = sustained energy.)")
			_refresh_hotbar()
		else:
			toast("No food. Diner / Gas & Go sells meals; grill meat/fish at campfires."))
	var b4 := _slot_btn("skate", "ON" if skating else "", "Skate")
	b4.active_state = skating
	b4.pressed.connect(func() -> void:
		if int(items.get("skateboard", 0)) > 0:
			skating = not skating
			sneaking = false
			toast("Skateboard " + ("on. Cruise!" if skating else "put away."))
			_refresh_hotbar()
		else:
			toast("Buy a skateboard at Lucky Pawn ($150)."))
	var bthrow := _slot_btn("throw", str(syringe_charges), "Syringe")
	bthrow.pressed.connect(func() -> void: _throwable())
	var b5 := _slot_btn("drop", "", "Drop")
	b5.pressed.connect(func() -> void:
		if _carried_baggies() > 0:
			bagged.clear()
			heat = maxf(0.0, heat - 25.0)
			wanted = 0
			toast("Ditched all baggies. Heat drops fast.")
			_refresh_all_ui()
		else:
			toast("Nothing to drop."))
	if weapon_card:
		weapon_card.queue_redraw()

# ---------------------------------------------------------------- interactions
var last_outside_pos := START_POS
func _do_current_interact() -> void:
	if _menu_open():
		return
	if _try_carry_nearest() and current_interact.get("id", "") in ["", "rival", "customer", "ped"]:
		return
	if current_interact.is_empty():
		return
	var id: String = current_interact.id
	var data: Dictionary = current_interact.get("data", {})
	match id:
		"vehicle_exit": _exit_vehicle()
		"door": _enter_door(data.business)
		"house_door":
			last_outside_pos = player.global_position
			player.global_position = house_interiors[data.customer]
			toast("Inside %s's house. Behave." % data.customer)
		"exit":
			player.global_position = last_outside_pos
			toast("Back on the street.")
		"counter": _counter_menu(_business_by_id(data.business))
		"customer": _customer_menu(_customer_by_name(data.customer))
		"ped": _ped_menu()
		"dealer": _dealer_menu()
		"rival": _rival_menu(data.faction)
		"faction": _faction_menu(data.faction)
		"pot": _pot_menu(pots[data.index])
		"tent_env": _tent_env_menu()
		"drying": _drying_menu()
		"bench": _bench_menu()
		"craft": _craft_menu(data.station, data.room)
		"bed": _sleep()
		"atm": _atm_menu()
		"slots": _slots_menu()
		"blackjack": _blackjack_menu()
		"gym": _gym_menu()
		"boat": _boat_menu()
		"plane": _plane_menu()
		"mission_board": _mission_menu()
		"island_contact": _island_menu()
		"holding": _holding_menu()
		"pickpocket": _pickpocket_menu(str(data.name), str(data.kind))
		"container": _container_menu(int(data.idx))
		"eyesore":
			show_menu("The Palmetto Eyesore", "Gary: 'They restart construction every Monday. Since 2001. Almost done, I can feel it.' Climb wooden stair ramps floor by floor - loot cache on top. Majesty Tower (est. never).",
			[{"text": "Climb (wooden ramps)", "fn": func() -> void: close_menu()},
			{"text": "Photo spot (+reputation)", "fn": func() -> void:
				reputation += 1; toast("Eyesore photo posted. Locals approve."); close_menu()},
			{"text": "Leave Gary to it", "fn": func() -> void: close_menu()}])
			_discover_secret("eyesore", "The Palmetto Eyesore")
		"animal": _animal_menu(_animal_by_id(int(data.animal_id)))
		"vehicle_ent": _vehicle_menu(data.ent)
		"parked":
			var ptype: String = parked_vehicle.type
			var ppos2: Vector3 = parked_vehicle.node.global_position
			if is_instance_valid(parked_vehicle.node): parked_vehicle.node.queue_free()
			parked_vehicle = {}
			_board_watercraft(ptype, ppos2 + Vector3(0, 0.9, 0))
		"campfire": _cook_menu("campfire")
		"fish_spot": _start_fishing("spot")
		"hotel_door":
			var h := _hotel_by_id(data.hotel)
			last_outside_pos = player.global_position
			player.global_position = h.interior
			toast(h.name + " lobby. Desk, corridor, your room corner, amenities.")
		"hotel_counter": _hotel_menu(_hotel_by_id(data.hotel))
		"hotel_bed": _hotel_sleep(_hotel_by_id(data.hotel))
		"hotel_stash": _hotel_stash_menu(_hotel_by_id(data.hotel))
		"hotel_shower":
			heat = maxf(0.0, heat - 16.0)
			disguise_timer = maxf(disguise_timer, 240.0)
			stamina = max_stamina
			toast("Shower: fresh, disguise refreshed, heat -16. Smell like a citizen again.")
		"hotel_tv":
			toast("TV: %s now, %s tomorrow. %s. News: heat %d, investigation %d%%, secrets %d/14." % [weather, forecast, _date_text(), int(heat), int(investigation), secrets_found.size()])
		"hotel_room_lock":
			_start_lockpick({"kind": "hotel_room", "difficulty": 2, "title": "Guest room door"})
		"chop_door":
			last_outside_pos = player.global_position
			player.global_position = chop_interior_pos
			toast("No Questions Auto. Sam's in the back.")
		"chop_counter": _chop_menu()
		"shack_door":
			last_outside_pos = player.global_position
			player.global_position = shack_interior_pos
			toast("Gator Gus Airboat Tours. Smells of swamp and profit.")
		"shack_counter": _watercraft_menu("shack")
		"safe": _safe_menu(str(data.title), int(data.difficulty), str(data.loot))
		"back_door":
			_start_lockpick({"kind": "back_door", "business": data.business, "difficulty": 2, "title": "Back door"})
		"gang_stash":
			_start_lockpick({"kind": "gang_stash", "faction": data.faction, "difficulty": 3, "title": "Gang stash safe"})
		"lock_point":
			_start_lockpick({"kind": str(data.kind), "difficulty": int(data.difficulty), "title": str(data.title)})
		"atm_smash":
			if rng.randf() < 0.55:
				var take := rng.randi_range(150, 500)
				cash += take
				toast("ATM smashed: +$%d. Cameras got your good side." % take)
			else:
				toast("ATM fights back: dye pack + alarm!")
				cash = maxi(0, cash - 60)
			heat = minf(100.0, heat + 28.0); wanted = maxi(wanted, 1)
		"house_burglary":
			if not _is_night():
				toast("Daytime burglary? Occupants awake. Come back at night.")
			else:
				_start_lockpick({"kind": "house_burglary", "difficulty": 2, "title": data.customer + "'s back door"})
		"bank_vault": _bank_heist_menu()
		"deposit_room": _bank_menu()
		"secret": _secret_interact(str(data.id))
		"map_piece":
			map_pieces += 1
			toast("Cartel cache map piece %d/3. %s" % [map_pieces,
				"Complete! Hidden camp in the swamp (marker set)." if map_pieces >= 3 else "Keep hunting: bar, marina, mission board..."])
			if map_pieces >= 3:
				objective_pos = Vector3(366, 1, -398); has_objective = true
				objective_text = "Buried cartel cache: hidden swamp camp"
		"swamp_stash":
			if map_pieces >= 3 and not secrets_found.has("cartel_cache"):
				cash += 2200; items.valuable = int(items.get("valuable", 0)) + 2
				toast("CARTEL CACHE: $2,200 + valuables buried under the camp.")
				_discover_secret("cartel_cache", "Buried Cartel Cache")
			else:
				toast("Hidden camp stash: %s" % _loot_roll("stash"))

func _enter_door(bid: String) -> void:
	if bid == "motel_room":
		last_outside_pos = player.global_position
		player.global_position = room_interiors.motel_room.spawn
		toast("Your motel room. Grow tent, kitchen, benches - home sweet operation.")
		return
	if bid == "house" or bid == "warehouse":
		last_outside_pos = player.global_position
		player.global_position = room_interiors[bid].spawn
		if not owned.get(bid, false):
			toast("Viewing the %s. Buy it at Palmetto Realty. Pots won't work until it's yours." % bid)
		else:
			toast("Your %s." % bid)
		return
	var b := _business_by_id(bid)
	if b.is_empty():
		return
	if b.id == "stripclub" and not owned.get(b.id, false):
		if cash < 20:
			toast("Cover charge is $20. You're short, sugar.")
			return
		cash -= 20
		toast("Cover paid. Velvet Palmetto - keep it classy.")
	if b.id == "speakeasy" and reputation < 5 and not owned.get("speakeasy_known", false):
		toast("A voice through the door: \"Password?\" You don't know it yet. Earn rep / ask around the bar.")
		return
	if not _is_open(b) and not owned.get(b.id, false):
		toast("%s is closed. Hours %02d:00-%02d:00." % [b.name, int(b.open_h) % 24, int(b.close_h) % 24])
		return
	if b.id == "police" and wanted > 0:
		toast("Walking into the police station while wanted? Bold. Arrested on the spot.")
		_arrest({"name": "Desk Sgt. Ruiz"})
		return
	last_outside_pos = player.global_position
	player.global_position = b.interior
	toast(b.name + " - " + b.district)
	_refresh_all_ui()

func _sleep() -> void:
	day += 1
	time_hours = 8.0
	stamina = max_stamina
	health = minf(100.0, health + 40.0)
	heat = maxf(0.0, heat - 22.0)
	wanted = 0
	for b in businesses:
		_restock(b)
		if owned.get(b.id, false):
			legit_pool[b.id] = int(legit_pool.get(b.id, 0)) + int(b.daily_income)
	# plants/batches advance overnight
	for i in range(30):
		_tick_plants()
		_tick_batches()
	_wildlife_new_day()
	_save_game()
	toast("Slept. Day %d, 08:00. Game saved." % day)
	_refresh_all_ui()

func _counter_menu(b: Dictionary) -> void:
	var buttons := []
	var body := "%s - %s. Hours %02d:00-%02d:00. Cash $%d." % [b.name, b.district, int(b.open_h) % 24, int(b.close_h) % 24, cash]
	match b.kind:
		"grow", "grow2", "hardware", "convenience", "pharmacy", "diner", "bar", "stripclub", "athletic", "marina", "hangar", "speakeasy", "casino":
			buttons.append({"text": "Shop - buy supplies", "fn": func() -> void: _shop_menu(b)})
		"pawn":
			buttons.append({"text": "Shop - buy gear", "fn": func() -> void: _shop_menu(b)})
			buttons.append({"text": "Sell valuables ($60 each, have %d)" % int(items.get("valuable", 0)), "fn": func() -> void:
				var n := int(items.get("valuable", 0))
				if n > 0:
					items.valuable = 0
					cash += n * 60
					toast("Sal pays $%d for %d valuables." % [n * 60, n])
				else:
					toast("Nothing to sell.")
				_refresh_all_ui(); _counter_menu(b)})
		"gunstore":
			buttons.append({"text": "Buy weapons / ammo / armour", "fn": func() -> void: _gun_menu(b)})
			buttons.append({"text": "Repair weapons ($40)", "fn": func() -> void:
				if cash >= 40:
					cash -= 40
					for w in weapons.keys(): weapons[w].condition = 100.0
					toast("All weapons cleaned and repaired.")
				else:
					toast("Need $40.")
				_refresh_all_ui(); _counter_menu(b)})
		"realty":
			buttons.append({"text": "Property & business listings", "fn": func() -> void: _realty_menu()})
		"bank":
			buttons.append({"text": "Banking (deposit / withdraw)", "fn": func() -> void: _atm_menu()})
		"laundromat", "carwash":
			if owned.get(b.id, false):
				buttons.append({"text": "Wash cash / collect income", "fn": func() -> void: _front_menu(b)})
			else:
				body += "\nFor sale: $%d. Daily legit $%d, wash capacity $%d/day. Buy at Palmetto Realty." % [b.buy_price, b.daily_income, b.wash_rate]
		"police":
			body += "\nHeat %d, investigation %d%%. Pay a fine to clear heat?" % [int(heat), int(investigation)]
			buttons.append({"text": "Pay fine $150 (heat -40)", "fn": func() -> void:
				if cash >= 150:
					cash -= 150
					heat = maxf(0.0, heat - 40.0)
					toast("Fine paid. Paperwork filed, heat down.")
				else:
					toast("Need $150.")
				_refresh_all_ui(); _counter_menu(b)})
			buttons.append({"text": "Ask about a bribe... (risky)", "fn": func() -> void:
				if cash >= 300:
					cash -= 300
					if rng.randf() < 0.7:
						heat = 0.0; investigation = maxf(0.0, investigation - 40.0)
						toast("Envelope accepted. Heat and investigation wiped.")
					else:
						heat = minf(100.0, heat + 30.0); wanted = maxi(wanted, 1)
						toast("Wrong officer! Bribe backfired - wanted!")
				else:
					toast("Need $300 for that conversation.")
				_refresh_all_ui(); _counter_menu(b)})
		"cardealer":
			buttons.append({"text": "Buy used sedan ($2,500) / drive it", "fn": func() -> void:
				if owned.get("car", false):
					_board_car()
				elif cash + bank >= 2500:
					var fc := mini(cash, 2500); cash -= fc; bank -= (2500 - fc)
					owned.car = true
					toast("Sedan yours. Joystick throttle/steer, Interact to park.")
					_board_car()
				else:
					toast("Need $2,500.")
				_refresh_all_ui()})
			buttons.append({"text": "Motorcycle ($1,600, faster, no trunk)", "fn": func() -> void:
				if owned.get("motorcycle", false):
					_board_car(true)
				elif cash + bank >= 1600:
					var fc2 := mini(cash, 1600); cash -= fc2; bank -= (1600 - fc2)
					owned.motorcycle = true
					_board_car(true)
				else:
					toast("Need $1,600.")
				_refresh_all_ui()})
		"clothing":
			buttons.append({"text": "New outfit / disguise ($120, heat -20, cops slower to recognise)", "fn": func() -> void:
				if cash >= 120:
					cash -= 120; heat = maxf(0.0, heat - 20.0); disguise_timer = 600.0
					toast("Fresh threads. You blend in for a while.")
				else:
					toast("Need $120.")
				_refresh_all_ui(); _counter_menu(b)})
		"barber":
			buttons.append({"text": "Haircut + tattoo ($80, rep +2, heat -10)", "fn": func() -> void:
				if cash >= 80:
					cash -= 80; reputation += 2; heat = maxf(0.0, heat - 10.0)
					toast("Sharp. New look, new rep.")
				else:
					toast("Need $80.")
				_refresh_all_ui(); _counter_menu(b)})
		"courthouse":
			body += "\nCharges/investigation: %d%%. Lawyer, bail and plea options." % int(investigation)
			buttons.append({"text": "Hire lawyer ($500, investigation -35)", "fn": func() -> void:
				if cash >= 500:
					cash -= 500; investigation = maxf(0.0, investigation - 35.0)
					toast("Lawyer files motions. Investigation drops.")
				else:
					toast("Need $500.")
				_refresh_all_ui(); _counter_menu(b)})
			buttons.append({"text": "Plea deal ($250, wanted cleared, heat -30)", "fn": func() -> void:
				if cash >= 250:
					cash -= 250; wanted = 0; heat = maxf(0.0, heat - 30.0)
					toast("Plea accepted. Record noted, streets calmer.")
				else:
					toast("Need $250.")
				_refresh_all_ui(); _counter_menu(b)})
		"townhall":
			buttons.append({"text": "Fund mayoral candidate ($1,000, favour: heat -25, rep +3)", "fn": func() -> void:
				if cash >= 1000:
					cash -= 1000; heat = maxf(0.0, heat - 25.0); reputation += 3
					messages.append("Town Hall: the Mayor appreciates local business. Permits expedited.")
					toast("Candidate funded. Favours banked.")
				else:
					toast("Need $1,000.")
				_refresh_all_ui(); _counter_menu(b)})
			buttons.append({"text": "Business permit ($300, legit income +10% flavour)", "fn": func() -> void:
				if cash >= 300:
					cash -= 300; reputation += 1
					toast("Permit stamped. Legit cover improves.")
				else:
					toast("Need $300.")
				_refresh_all_ui(); _counter_menu(b)})
		"motel_office":
			body += "\n\"Room's yours as long as you pay, Ian. No cooking smells after midnight.\""
			buttons.append({"text": "Pay rent $50 (rep +1, heat -10)", "fn": func() -> void:
				if cash >= 50:
					cash -= 50; reputation += 1; heat = maxf(0.0, heat - 10.0)
					toast("Rent paid. Bà Kim approves.")
				else:
					toast("Need $50.")
				_refresh_all_ui(); _counter_menu(b)})
	if b.kind in ["casino", "stripclub", "pawn", "laundromat", "carwash"] and b.buy_price > 0 and not owned.get(b.id, false):
		body += "\nThis business is for sale ($%d) via Palmetto Realty." % b.buy_price
	if owned.get(b.id, false):
		body += "\nYou own this business. Legit income accrues daily; wash cash here."
		if b.kind not in ["laundromat", "carwash"]:
			buttons.append({"text": "Wash cash / collect income", "fn": func() -> void: _front_menu(b)})
	if b.kind in ["marina", "diner", "pawn"]:
		buttons.append({"text": "Sell fish / meat / hides / trophies", "fn": func() -> void: _sell_wildlife(b)})
	if b.kind == "marina":
		buttons.append({"text": "Airboats / Jetskis / Tours / Races", "fn": func() -> void: _watercraft_menu("marina")})
	if b.kind == "pharmacy":
		buttons.append({"text": "Vet: heal all pets ($60)", "fn": func() -> void:
			if pets.is_empty():
				toast("No pets. Dr. Lin: 'Feed a stray, earn a friend.'")
			elif cash >= 60:
				cash -= 60
				for pet in pets:
					pet.hp = pet.max_hp; pet.unconscious = 0.0; pet.node.rotation.z = 0.0
				toast("Vet visit done. Pets patched, judged, released.")
			else:
				toast("Need $60.")
			_refresh_all_ui(); _counter_menu(b)})
	if b.kind == "bank":
		buttons.append({"text": "Bank services / deposit boxes / HEIST planning", "fn": func() -> void: _bank_menu()})
	if b.kind in ["grow", "grow2", "hardware", "convenience", "pharmacy", "diner", "bar", "pawn", "casino", "marina"]:
		buttons.append({"text": "ROB THIS PLACE (register/safe)", "fn": func() -> void: _robbery_menu(b)})
	buttons.append({"text": "Chat", "fn": func() -> void:
		toast(b.keeper + ": " + _keeper_line(b))
		close_menu()})
	show_menu(b.keeper + " - " + b.name, body, buttons)

func _keeper_line(b: Dictionary) -> String:
	match b.kind:
		"bar": return "\"Back room password? Earn some rep first, then ask me again.\" (Speakeasy behind the bar, rep 5+)"
		"grow": return "\"Light, water, food, pH. Get those right and the plant does the rest.\""
		"grow2": return "\"Bulk prices, early hours. Industrial crowd keeps me busy.\""
		"casino": return "\"Chips at the counter, friend. House always wins - eventually.\""
		"stripclub": return "\"High rollers come out at night. Be nice, tip well, sell discreet.\""
		"athletic": return "\"Train legs, train lungs. Stamina wins chases.\""
		"marina": return "\"River's calm today. Boat rental's cheap, buying's smarter.\""
		"hangar": return "\"Tiny plane, big sky. Missions on the board if you're brave.\""
		"gunstore": return "\"All legal, all registered, all yours. Mind the recoil.\""
		"speakeasy": return "\"Premium customers, rare stock, no police. Keep your voice down.\""
	return "\"Business is business.\""

func _shop_menu(b: Dictionary) -> void:
	var buttons := []
	var mult := float(PRICE_MULT.get(b.kind, 1.0))
	for key in b.stock.keys():
		var stock_n := int(b.stock[key])
		var price := int(round(_item_base_price(key) * mult))
		var k: String = key
		var label := "%s - $%d (stock %d)" % [_item_display_name(k), price, stock_n]
		buttons.append({"text": label, "fn": func() -> void: _buy_item(b, k, 1)})
		if _item_base_price(k) <= 14:
			buttons.append({"text": "  Bulk x5 %s - $%d" % [_item_display_name(k), int(price * 5 * 0.9)],
				"fn": func() -> void: _buy_item(b, k, 5)})
	show_menu(b.name + " - Shop", "Cash $%d. Prices here x%.2f vs base. Stock restocks daily." % [cash, mult], buttons)

func _buy_item(b: Dictionary, key: String, qty: int) -> void:
	var mult := float(PRICE_MULT.get(b.kind, 1.0))
	var unit := int(round(_item_base_price(key) * mult))
	var total := int(unit * qty * (0.9 if qty >= 5 else 1.0))
	if int(b.stock.get(key, 0)) < qty:
		toast("Out of stock.")
		return
	if cash < total:
		toast("Need $%d, you have $%d." % [total, cash])
		return
	cash -= total
	b.stock[key] = int(b.stock[key]) - qty
	if key.begins_with("seed:"):
		var s := key.substr(5)
		seeds[s] = int(seeds.get(s, 0)) + qty
	elif key.begins_with("ing:"):
		var s := key.substr(4)
		ingredients[s] = int(ingredients.get(s, 0)) + qty
	elif EQUIPMENT.has(key):
		owned_equipment[key] = int(owned_equipment.get(key, 0)) + qty
		_refresh_equipment_visuals()
		toast("Delivered + installed: %s. Visible in your %s. Phone > Equipment for specs/power." % [EQUIPMENT[key].name, equip_room.replace("_", " ")])
	else:
		items[key] = int(items.get(key, 0)) + qty
		if key in ["grow_light", "shelf", "safe", "drying_rack"]:
			upgrades[key] = true
		if key == "rod_basic": rod_tier = maxi(rod_tier, 1)
		if key == "rod_pro": rod_tier = maxi(rod_tier, 2)
		if key == "rod_deep": rod_tier = maxi(rod_tier, 3)
		if key == "backpack": backpack_cap = 120.0
		if key == "flipper":
			flipper_owned = true
			toast("Flipper-style gadget acquired. It beeps near secrets...")
	toast("Bought %dx %s for $%d." % [qty, _item_display_name(key), total])
	_refresh_all_ui()
	_shop_menu(b)

func _realty_menu() -> void:
	var listings := [
		["house", "Suburban House (6 pots, kitchen, bed)", 2500],
		["warehouse", "Industrial Warehouse (10 pots, lab bench)", 7500],
	]
	for b in businesses:
		if b.buy_price > 0:
			listings.append([b.id, "%s (legit $%d/day, wash $%d/day)" % [b.name, b.daily_income, b.wash_rate], b.buy_price])
	var buttons := []
	for l in listings:
		var lid: String = l[0]; var lname: String = l[1]; var price: int = l[2]
		var owned_txt := " [OWNED]" if owned.get(lid, false) else ""
		buttons.append({"text": "%s - $%d%s" % [lname, price, owned_txt], "fn": func() -> void:
			if owned.get(lid, false):
				toast("Already yours.")
			elif cash + bank >= price:
				var from_cash := mini(cash, price)
				cash -= from_cash
				bank -= (price - from_cash)
				owned[lid] = true
				reputation += 3
				toast("Bought %s! Rep +3." % lname)
				messages.append("Palmetto Realty: congratulations on %s." % lname)
			else:
				toast("Need $%d (cash+bank $%d)." % [price, cash + bank])
			_refresh_all_ui(); _realty_menu()})
	show_menu("Palmetto Realty - Listings", "Cash $%d, bank $%d. Businesses earn legit income daily and wash cash." % [cash, bank], buttons)

func _atm_menu() -> void:
	var buttons := []
	for amt in [50, 200, 1000]:
		var a: int = amt
		buttons.append({"text": "Deposit $%d cash -> bank" % a, "fn": func() -> void:
			var moved := mini(cash, a)
			cash -= moved; bank += moved
			toast("Deposited $%d. Bank $%d." % [moved, bank])
			_refresh_all_ui(); _atm_menu()})
		buttons.append({"text": "Withdraw $%d bank -> cash" % a, "fn": func() -> void:
			var moved := mini(bank, a)
			bank -= moved; cash += moved
			toast("Withdrew $%d. Cash $%d." % [moved, cash])
			_refresh_all_ui(); _atm_menu()})
	show_menu("Bank / ATM", "Cash $%d - Bank $%d\nBanked money is safe from arrest seizure. Dirty cash washes faster through owned fronts." % [cash, bank], buttons)

func _front_menu(b: Dictionary) -> void:
	var washing := int(wash_pool.get(b.id, 0))
	var legit := int(legit_pool.get(b.id, 0))
	var buttons := []
	for amt in [200, 1000, 5000]:
		var a: int = amt
		buttons.append({"text": "Deposit $%d cash to wash" % a, "fn": func() -> void:
			var moved := mini(cash, a)
			cash -= moved
			wash_pool[b.id] = int(wash_pool.get(b.id, 0)) + moved
			toast("Washing $%d through %s (capacity $%d/day)." % [moved, b.name, b.wash_rate])
			_refresh_all_ui(); _front_menu(b)})
	buttons.append({"text": "Collect legit income ($%d)" % legit, "fn": func() -> void:
		bank += legit
		legit_pool[b.id] = 0
		toast("Collected $%d legit income to bank." % legit)
		_refresh_all_ui(); _front_menu(b)})
	show_menu(b.name + " (Owned)", "Washing pool: $%d -> bank over time (capacity $%d/day).\nLegit income waiting: $%d (earns $%d/day).\nCash $%d, bank $%d." % [washing, b.wash_rate, legit, b.daily_income, cash, bank], buttons)

# ---------------------------------------------------------------- growing / crafting menus
func _pot_menu(p: Dictionary) -> void:
	if p.room != "motel_room" and not owned.get(p.room, false):
		show_menu("Grow Pot", "This property isn't yours yet. Buy it at Palmetto Realty.", [])
		return
	var buttons := []
	if p.strain == "":
		var body := "Empty pot. Planting uses 1 seed + 1 bag of soil (have %d)." % int(items.get("soil", 0))
		for strain in STRAINS.keys():
			var sname: String = strain
			buttons.append({"text": "Plant %s (seeds %d) - %s" % [sname, int(seeds.get(sname, 0)), STRAINS[sname].desc],
				"fn": func() -> void:
					if int(seeds.get(sname, 0)) <= 0:
						toast("No %s seeds. Buy at a grow shop." % sname); return
					if int(items.get("soil", 0)) <= 0:
						toast("No soil. Buy bags at grow/hardware stores."); return
					seeds[sname] = int(seeds[sname]) - 1
					items.soil = int(items.soil) - 1
					p.strain = sname; p.growth = 0.01; p.health = 92.0; p.moisture = 55.0
					p.n = 55.0; p.p = 45.0; p.k = 45.0; p.ph = 6.4; p.maturity = 0.0
					toast("Planted %s. Keep moisture 40-70%%, feed N in veg, P/K in flower." % sname)
					_update_plant_visual(p); _refresh_all_ui(); _pot_menu(p)})
		show_menu("Empty Pot", body, buttons)
		return
	var s: Dictionary = STRAINS[p.strain]
	var stage := "Seedling" if p.growth < 0.25 else ("Vegetative" if p.growth < 0.55 else ("Flowering" if p.growth < 1.0 else "READY"))
	var body := "%s - %s, growth %d%%, health %d%%, quality %s (%d)\nMoisture %d%% (ideal 40-70) - N %d P %d K %d - pH %.1f (ideal %.1f-%.1f)\nRoom: %.0fC (ideal %.0f-%.0f), humidity %d%% (ideal %d-%d), light %dh %s spectrum\nTrichomes: %s\nIssues: %s" % [
		p.strain, stage, int(p.growth * 100), int(p.health), _grade(p.quality), int(p.quality),
		int(p.moisture), int(p.n), int(p.p), int(p.k), p.ph, s.ph[0], s.ph[1],
		env.temp, s.temp[0], s.temp[1], int(env.humidity), int(s.hum[0]), int(s.hum[1]),
		int(env.light_hours), env.spectrum, _trichome_text(p.maturity),
		", ".join(p.get("notes", [])) if p.get("notes", []).size() > 0 else "none - dialled in"]
	buttons.append({"text": "Water (+35% moisture)", "fn": func() -> void:
		p.moisture = clampf(p.moisture + 35.0, 0, 100)
		toast("Watered. Moisture %d%%.%s" % [int(p.moisture), " Careful: overwatering starves roots of oxygen." if p.moisture > 85.0 else ""])
		_pot_menu(p)})
	buttons.append({"text": "Feed Veg N-P-K (nitrogen-heavy, bottles %d)" % int(items.get("nutrients", 0)), "fn": func() -> void: _feed(p, "veg")})
	buttons.append({"text": "Feed Bloom N-P-K (P/K-heavy)", "fn": func() -> void: _feed(p, "bloom")})
	buttons.append({"text": "Adjust pH down -0.3 (kits %d)" % int(items.get("ph_kit", 0)), "fn": func() -> void: _adjust_ph(p, -0.3)})
	buttons.append({"text": "Adjust pH up +0.3", "fn": func() -> void: _adjust_ph(p, 0.3)})
	if p.growth >= 0.85:
		buttons.append({"text": "HARVEST (yield ~%d units, quality %s)" % [int(s.yield * clampf(p.health / 100.0, 0.3, 1.2)), _grade(p.quality)],
			"fn": func() -> void: _harvest(p)})
	buttons.append({"text": "Prune / train (shears %s) - airflow + quality" % ("owned" if int(owned_equipment.get("shears", 0)) > 0 else "buy at grow shop"), "fn": func() -> void:
		if int(owned_equipment.get("shears", 0)) <= 0:
			toast("No shears. Grow/hardware shops sell pruning shears."); return
		p.health = clampf(p.health + 6.0, 0, 100)
		p.quality = clampf(p.quality + 3.0, 0, 100)
		toast("Pruned lower growth: airflow up, mould risk down, energy to colas.")
		_update_plant_visual(p); _pot_menu(p)})
	buttons.append({"text": "Chop / clear pot (lose plant)", "fn": func() -> void:
		p.strain = ""; p.growth = 0.0
		_update_plant_visual(p); toast("Pot cleared."); close_menu()})
	show_menu("Pot - " + p.strain, body, buttons)

func _feed(p: Dictionary, kind: String) -> void:
	if int(items.get("nutrients", 0)) <= 0:
		toast("No nutrient bottles. Grow shops sell them.")
		return
	items.nutrients = int(items.nutrients) - 1
	if kind == "veg":
		p.n = clampf(p.n + 38, 0, 115); p.p = clampf(p.p + 10, 0, 115); p.k = clampf(p.k + 14, 0, 115)
		toast("Veg feed: nitrogen drives leafy growth. Watch for burn over 92.")
	else:
		p.n = clampf(p.n + 8, 0, 115); p.p = clampf(p.p + 36, 0, 115); p.k = clampf(p.k + 32, 0, 115)
		toast("Bloom feed: phosphorus/potassium drive flower density.")
	_pot_menu(p)

func _adjust_ph(p: Dictionary, delta_ph: float) -> void:
	if int(items.get("ph_kit", 0)) <= 0:
		toast("No pH kit. Pharmacy / grow shop.")
		return
	p.ph = clampf(p.ph + delta_ph, 4.5, 8.5)
	toast("Soil pH now %.1f. Outside the band, roots can't uptake nutrients (lockout)." % p.ph)
	_pot_menu(p)

func _harvest(p: Dictionary) -> void:
	var s: Dictionary = STRAINS[p.strain]
	var qty := maxi(1, int(round(float(s.yield) * clampf(p.health / 100.0, 0.3, 1.25) * (1.15 if int(owned_equipment.get("trellis", 0)) > 0 else 1.0) * (1.1 if int(owned_equipment.get("hydro_dwc", 0)) > 0 else 1.0))))
	batches.append({"name": p.strain, "qty": qty, "quality": p.quality, "moisture": 78.0,
		"state": "raw", "timer": 240.0, "effects": [], "value": float(s.base_price), "family": "flower", "shelf": 9999.0})
	toast("Harvested %dx %s (quality %s). Dry it on the rack: target 10-12%% moisture." % [qty, p.strain, _grade(p.quality)])
	p.strain = ""; p.growth = 0.0; p.maturity = 0.0
	_update_plant_visual(p)
	_refresh_all_ui()
	close_menu()

func _tent_env_menu() -> void:
	var buttons := []
	var body := "Grow room environment (shared by all pots here):\nTemp %.0fC - Humidity %d%% - Light %dh/day - Spectrum %s%s\nScience: veg wants 18h blue-leaning light + nitrogen;\nflower wants 12h red-leaning + P/K. High humidity in\nflower = mould. Heat stress stalls growth." % [
		env.temp, int(env.humidity), int(env.light_hours), env.spectrum,
		"\nEquipment: light x%.2f, temp %+.1fC, humidity %+.0f%%, smell blocked %d%%, %dW. Buy gear at grow/hardware shops; manage in Phone > Equipment." % [float(_equip_stats().light), float(_equip_stats().temp), float(_equip_stats().hum), int(float(_equip_stats().smell) * 100.0), int(_equip_stats().watts)]]
	buttons.append({"text": "Temp -2C", "fn": func() -> void: env.temp = clampf(env.temp - 2, 12, 38); _tent_env_menu()})
	buttons.append({"text": "Temp +2C", "fn": func() -> void: env.temp = clampf(env.temp + 2, 12, 38); _tent_env_menu()})
	buttons.append({"text": "Humidity -10%", "fn": func() -> void: env.humidity = clampf(env.humidity - 10, 15, 95); _tent_env_menu()})
	buttons.append({"text": "Humidity +10%", "fn": func() -> void: env.humidity = clampf(env.humidity + 10, 15, 95); _tent_env_menu()})
	buttons.append({"text": "Light hours: 18h (Veg) / 12h (Flower) toggle", "fn": func() -> void:
		env.light_hours = 12.0 if env.light_hours > 14.0 else 18.0
		_tent_env_menu()})
	buttons.append({"text": "Spectrum toggle Veg/Flower", "fn": func() -> void:
		env.spectrum = "Flower" if env.spectrum == "Veg" else "Veg"
		_tent_env_menu()})
	show_menu("Grow Tent Environment", body, buttons)

func _drying_menu() -> void:
	var buttons := []
	var body := "Drying science: fresh flower ~78%% moisture, target 10-12%%.\nToo wet + humid = mould. Too hot/fast = harsh, terpene loss.\nCuring after drying improves quality over ~90s.\nRack settings: %.0fC, humidity %d%%, airflow %s%s" % [
		dry_env.temp, int(dry_env.humidity), ["low", "medium", "high"][dry_env.airflow],
		"" if upgrades.drying_rack else "\n(No proper rack: drying is slower - hardware store sells one.)"]
	for i in range(batches.size()):
		var b: Dictionary = batches[i]
		if b.state == "raw":
			var idx := i
			buttons.append({"text": "Load %dx %s (quality %s) onto rack" % [b.qty, b.name, _grade(b.quality)],
				"fn": func() -> void:
					batches[idx].state = "drying"
					toast("Drying %s. Watch moisture fall to 10-12%%." % batches[idx].name)
					_drying_menu()})
		else:
			body += "\n- %s x%d: %s, moisture %d%%, quality %s" % [b.name, b.qty, b.state, int(b.moisture), _grade(b.quality)]
	buttons.append({"text": "Rack temp -2C", "fn": func() -> void: dry_env.temp = clampf(dry_env.temp - 2, 10, 34); _drying_menu()})
	buttons.append({"text": "Rack temp +2C", "fn": func() -> void: dry_env.temp = clampf(dry_env.temp + 2, 10, 34); _drying_menu()})
	buttons.append({"text": "Rack humidity -10%", "fn": func() -> void: dry_env.humidity = clampf(dry_env.humidity - 10, 20, 90); _drying_menu()})
	buttons.append({"text": "Rack humidity +10%", "fn": func() -> void: dry_env.humidity = clampf(dry_env.humidity + 10, 20, 90); _drying_menu()})
	buttons.append({"text": "Airflow cycle low/med/high", "fn": func() -> void:
		dry_env.airflow = (dry_env.airflow + 1) % 3
		_drying_menu()})
	show_menu("Drying Rack", body, buttons)

func _bench_menu() -> void:
	var buttons := []
	var body := "Package cured product into baggies (packs have 10; you have %d packs = %d baggies), or mix ingredients into cured flower for named blends with real effect science." % [
		int(items.get("baggies", 0)), int(items.get("baggies", 0)) * 10]
	for i in range(batches.size()):
		var b: Dictionary = batches[i]
		if b.state == "cured":
			var idx := i
			buttons.append({"text": "Package %dx %s (quality %s)" % [b.qty, b.name, _grade(b.quality)],
				"fn": func() -> void: _package_batch(idx)})
			for ing in ingredients.keys():
				if int(ingredients[ing]) > 0:
					var ing_name: String = ing
					buttons.append({"text": "Mix %s + %s (%s) x%d" % [b.name, ing_name, INGREDIENTS[ing_name].effect, int(ingredients[ing_name])],
						"fn": func() -> void: _mix_batch(idx, ing_name)})
	if buttons.is_empty():
		body += "\n\nNo cured batches yet. Grow -> harvest -> dry -> cure first."
	show_menu("Pack / Mix Bench", body, buttons)

func _package_batch(idx: int) -> void:
	var b: Dictionary = batches[idx]
	var capacity := int(items.get("baggies", 0)) * 10
	if capacity <= 0:
		toast("No baggies. Gas & Go / grow shops sell packs.")
		return
	var qty := mini(int(b.qty), capacity)
	var packs_used := int(ceil(qty / 10.0))
	items.baggies = int(items.baggies) - packs_used
	_add_bagged(b.name, qty, b.quality, b.value, b.effects, b.get("family", "flower"))
	b.qty = int(b.qty) - qty
	if int(b.qty) <= 0:
		batches.remove_at(idx)
	toast("Packaged %dx %s. Set price in Phone > Products." % [qty, b.name])
	_refresh_all_ui()
	_bench_menu()

func _add_bagged(product: String, qty: int, quality: float, value: float, effects: Array, family: String) -> void:
	if bagged.has(product):
		var old: Dictionary = bagged[product]
		var total := int(old.qty) + qty
		old.quality = (old.quality * int(old.qty) + quality * qty) / total
		old.qty = total
		old.value = value
	else:
		bagged[product] = {"qty": qty, "quality": quality, "price": int(round(value)), "effects": effects.duplicate(),
			"value": value, "family": family}

func _mix_batch(idx: int, ing: String) -> void:
	var b: Dictionary = batches[idx]
	if int(ingredients.get(ing, 0)) <= 0:
		return
	ingredients[ing] = int(ingredients[ing]) - 1
	var info: Dictionary = INGREDIENTS[ing]
	var new_name: String = b.name + " " + ing.split(" ")[0] + " Blend"
	# diminishing returns / nonsense combos: stacking >2 effects hurts quality
	var new_effects: Array = b.effects.duplicate()
	if info.effect not in new_effects:
		new_effects.append(info.effect)
	var quality := float(b.quality)
	var mult := float(info.mult)
	if new_effects.size() > 2:
		quality = clampf(quality - 14.0, 0, 100)
		mult = 1.0
		toast("Too many flavours fighting - quality dropped. Science: palate overload, harsh smoke.")
	batches.append({"name": new_name, "qty": b.qty, "quality": quality, "moisture": b.moisture,
		"state": "cured", "timer": 0.0, "effects": new_effects, "value": float(b.value) * mult,
		"family": "flower", "shelf": 9999.0})
	batches.remove_at(idx)
	toast("Mixed %s (%s). %s" % [new_name, info.effect, info.why])
	_refresh_all_ui()
	_bench_menu()

# Crafting families: kitchen / press oils / workshop legit / lab abstract.
const RECIPES := {
	"kitchen": [
		{"name": "Infused Brownie", "needs": {"flour": 1, "cocoa": 1, "sugar": 1}, "base": 1, "price": 85, "family": "kitchen",
			"science": "Fat carries the infusion; bake 175C. Underbaked = gummy, overbaked = dry/harsh. Dose consistency is quality."},
		{"name": "Citrus Gummies", "needs": {"sugar": 1, "lemon": 1}, "base": 1, "price": 70, "family": "kitchen",
			"science": "Sugar syrup + acid sets the gel; too much heat breaks pectin and they weep."},
		{"name": "Palmetto Lemonade", "needs": {"lemon": 1, "sugar": 1}, "base": 1, "price": 60, "family": "kitchen",
			"science": "Acid/sugar balance; emulsified infusion stays evenly dosed instead of separating."},
		{"name": "Herbal Coffee Blend", "needs": {"coffee": 1}, "base": 1, "price": 65, "family": "kitchen",
			"science": "Caffeine + calming blend = alert but smooth. Fresh grind matters."},
	],
	"press": [
		{"name": "Infused Oil", "needs": {"carrier_oil": 1}, "base": 2, "price": 150, "family": "oils",
			"science": "Low slow heat into carrier fat; too hot degrades potency and flavour."},
		{"name": "Soothing Balm", "needs": {"carrier_oil": 1, "wax": 1}, "base": 1, "price": 95, "family": "oils",
			"science": "Wax sets structure; menthol/lavender-style actives give cooling/calming feel."},
		{"name": "Tincture Drops", "needs": {"carrier_oil": 1}, "base": 1, "price": 120, "family": "oils",
			"science": "Concentration consistency is everything; light/heat degrade stored drops."},
		{"name": "Vape Cartridge", "needs": {"carrier_oil": 1}, "base": 2, "price": 180, "family": "oils",
			"science": "Viscosity vs purity trade-off; overheated oil tastes burnt."},
	],
	"workshop": [
		{"name": "Handmade Soap", "needs": {"soap_base": 1}, "base": 0, "price": 28, "family": "legit",
			"science": "Saponified fats clean via micelles; cure time hardens the bar."},
		{"name": "Beeswax Candle", "needs": {"wax": 1}, "base": 0, "price": 32, "family": "legit",
			"science": "Wick size vs wax melt pool decides clean burn vs tunnelling."},
		{"name": "Coffee Bag (Legit)", "needs": {"coffee": 1}, "base": 0, "price": 24, "family": "legit",
			"science": "Roast freshness; degassing valve keeps aromatics in."},
		{"name": "Lockpick Set (from scrap)", "needs": {"scrap": 2}, "base": 0, "price": 18, "family": "legit",
			"science": "Spring steel bent to shape; tension + pick feedback is the whole game."},
		{"name": "Fishing Bait Tub", "needs": {"bait": 1}, "base": 0, "price": 22, "family": "legit",
			"science": "Scent oils disperse in water; binder stops it washing off the hook."},
	],
	"lab": [
		{"name": "Pressed Tablets (Fictional)", "needs": {"precursor_a": 1, "precursor_b": 1}, "base": 0, "price": 420, "family": "lab",
			"science": "Abstract game process: temperature control and slow cooling raise purity; rushing contaminates the batch."},
		{"name": "Verde Crystal (Fictional)", "needs": {"precursor_a": 2, "precursor_b": 1}, "base": 0, "price": 650, "family": "lab",
			"science": "Abstract crystallisation: slow cooling = larger, purer crystals; fast cooling = cloudy low yield."},
	],
}
var craft_temp := {"kitchen": 175.0, "press": 90.0, "workshop": 60.0, "lab": 120.0}
const CRAFT_IDEAL := {"kitchen": 175.0, "press": 90.0, "workshop": 60.0, "lab": 120.0}

func _craft_menu(station: String, room: String) -> void:
	if room != "motel_room" and not owned.get(room, false):
		show_menu("Crafting", "Buy this property at Palmetto Realty to use its stations.", [])
		return
	if station == "lab" and room != "warehouse":
		show_menu("Lab", "The lab bench lives in the warehouse.", [])
		return
	var titles := {"kitchen": "Kitchen - Edibles & Drinks", "press": "Press Bench - Oils & Concentrates",
		"workshop": "Workshop - Legit Front Goods", "lab": "Lab Bench (Abstract / Fictional)"}
	var body := "Station temperature %.0fC (ideal ~%.0fC). Quality comes from temperature control + ingredient quality.\nCured flower available as base: %d units." % [
		craft_temp[station], CRAFT_IDEAL[station], _cured_units()]
	var buttons := []
	buttons.append({"text": "Temperature -10C", "fn": func() -> void:
		craft_temp[station] = clampf(craft_temp[station] - 10, 20, 260); _craft_menu(station, room)})
	buttons.append({"text": "Temperature +10C", "fn": func() -> void:
		craft_temp[station] = clampf(craft_temp[station] + 10, 20, 260); _craft_menu(station, room)})
	for r in RECIPES[station]:
		var recipe: Dictionary = r
		var needs_txt := []
		for k in recipe.needs.keys():
			needs_txt.append("%s x%d (have %d)" % [ITEMS[k].name, recipe.needs[k], int(items.get(k, 0))])
		if int(recipe.base) > 0:
			needs_txt.append("cured flower x%d" % int(recipe.base))
		buttons.append({"text": "Craft %s ($%d) - %s" % [recipe.name, recipe.price, ", ".join(needs_txt)],
			"fn": func() -> void: _craft(recipe, station, room)})
		body += "\n\n%s: %s" % [recipe.name, recipe.science]
	if station == "kitchen":
		buttons.append({"text": "Grill meat/fish (cooking timing)", "fn": func() -> void: _cook_menu("kitchen")})
	if station == "workshop":
		buttons.append({"text": "Break down junk -> scrap/components", "fn": func() -> void:
			var total := 0
			for jk in ["can", "gear", "screw", "duct_tape", "battery", "circuit"]:
				total += int(items.get(jk, 0))
				items[jk] = 0
			items.scrap = int(items.get("scrap", 0)) + total
			toast("Broke down %d junk -> scrap. Craft lockpicks/lures/traps/pet toys." % total)
			_refresh_all_ui(); _craft_menu(station, room)})
		buttons.append({"text": "Craft fishing lure (2 scrap)", "fn": func() -> void:
			if int(items.get("scrap", 0)) >= 2:
				items.scrap = int(items.scrap) - 2
				items.bait_lure = int(items.get("bait_lure", 0)) + 1
				toast("Crafted shiny lure.")
			_refresh_all_ui(); _craft_menu(station, room)})
	show_menu(titles[station], body, buttons)

func _cured_units() -> int:
	var n := 0
	for b in batches:
		if b.state == "cured":
			n += int(b.qty)
	return n

func _craft(recipe: Dictionary, station: String, room: String) -> void:
	for k in recipe.needs.keys():
		if int(items.get(k, 0)) < int(recipe.needs[k]):
			toast("Missing %s. Check the supply stores." % ITEMS[k].name)
			return
	var base_needed := int(recipe.base)
	var base_quality := 75.0
	if base_needed > 0:
		if _cured_units() < base_needed:
			toast("Need %d units of cured flower as base." % base_needed)
			return
		var remaining := base_needed
		var q_sum := 0.0
		for b in batches:
			if b.state == "cured" and remaining > 0:
				var take := mini(int(b.qty), remaining)
				q_sum += b.quality * take
				b.qty = int(b.qty) - take
				remaining -= take
		base_quality = q_sum / base_needed
		batches = batches.filter(func(b: Dictionary) -> bool: return int(b.qty) > 0)
	for k in recipe.needs.keys():
		items[k] = int(items[k]) - int(recipe.needs[k])
	var temp_err := absf(craft_temp[station] - CRAFT_IDEAL[station])
	var quality := clampf(base_quality - temp_err * 0.55 + rng.randf_range(-4, 4) + minf(_equip_stats().quality, 12.0), 5, 100)
	var yield_n := 4 if recipe.family in ["kitchen", "legit"] else 2
	if _equip_stats().quality >= 8.0:
		yield_n += 1
	if recipe.family == "lab":
		yield_n = 3
		heat = minf(100.0, heat + 12.0)
		investigation = minf(100.0, investigation + 6.0)
	if recipe.name.begins_with("Lockpick Set"):
		items.lockpick = int(items.get("lockpick", 0)) + 3
		toast("Crafted 3 bobby-pin lockpicks from scrap.")
	else:
		_add_bagged(recipe.name, yield_n, quality, float(recipe.price) * (0.6 + quality / 125.0), [], recipe.family)
	toast("Crafted %dx %s (quality %s). %s" % [yield_n, recipe.name, _grade(quality),
		"Temperature was off - quality suffered." if temp_err > 25.0 else "Clean process."])
	if recipe.family == "legit":
		reputation += 1
	_refresh_craft_visuals()
	_refresh_all_ui()
	_craft_menu(station, room)

# ---------------------------------------------------------------- customers & orders
func _maybe_new_order() -> void:
	var unlocked := customers.filter(func(c: Dictionary) -> bool: return c.unlocked)
	if unlocked.is_empty():
		return
	var active := orders.filter(func(o: Dictionary) -> bool: return o.state in ["offered", "accepted"])
	if active.size() >= 4:
		return
	var c: Dictionary = unlocked[rng.randi() % unlocked.size()]
	# product: prefer something player has bagged, else favourite strain
	var product: String = c.fav
	if not bagged.is_empty() and rng.randf() < 0.65:
		var keys := bagged.keys()
		product = keys[rng.randi() % keys.size()]
	var unit_price := 40
	if bagged.has(product):
		unit_price = int(bagged[product].price)
	elif STRAINS.has(product):
		unit_price = int(STRAINS[product].base_price)
	var qty := rng.randi_range(1, 2 + int(c.budget))
	order_seq += 1
	var o := {"id": order_seq, "customer": c.name, "product": product, "qty": qty,
		"price": unit_price * qty, "unit": unit_price, "state": "offered",
		"deadline_abs": _abs_hours() + rng.randf_range(3.0, 7.0)}
	orders.append(o)
	messages.append("%s: need %dx %s, $%d, meet at my place. You good?" % [c.name, qty, product, o.price])
	toast("New text order from %s - check phone." % c.name)

func _customer_menu(c: Dictionary) -> void:
	var buttons := []
	var body := "%s - favourite: %s, budget tier %d. %s" % [c.name, c.fav, c.budget,
		"Unlocked customer." if c.unlocked else "Not a customer yet. A free sample could change that."]
	for o in orders:
		if o.customer == c.name and o.state == "accepted":
			var ord: Dictionary = o
			buttons.append({"text": "Deliver %dx %s for $%d (have %d)" % [ord.qty, ord.product, ord.price, int(bagged.get(ord.product, {}).get("qty", 0))],
				"fn": func() -> void: _deliver_order(ord, c)})
	if not c.unlocked:
		buttons.append({"text": "Offer free sample (1 baggie, any product)", "fn": func() -> void:
			if _carried_baggies() <= 0:
				toast("No baggies to sample with.")
				return
			var keys := bagged.keys()
			var k: String = keys[0]
			bagged[k].qty = int(bagged[k].qty) - 1
			if int(bagged[k].qty) <= 0: bagged.erase(k)
			c.unlocked = true
			reputation += 2
			messages.append("%s: that %s was proper. You're my guy now." % [c.name, k])
			toast("%s unlocked as customer! Rep +2." % c.name)
			_refresh_all_ui(); close_menu()})
	else:
		buttons.append({"text": "Ask if they need anything (may trigger order)", "fn": func() -> void:
			_maybe_new_order()
			close_menu()})
	show_menu(c.name, body, buttons)

func _deliver_order(o: Dictionary, c: Dictionary) -> void:
	var have := int(bagged.get(o.product, {}).get("qty", 0))
	if have < int(o.qty):
		toast("You need %dx %s, carrying %d." % [o.qty, o.product, have])
		return
	bagged[o.product].qty = have - int(o.qty)
	var quality := float(bagged[o.product].quality)
	if int(bagged[o.product].qty) <= 0:
		bagged.erase(o.product)
	o.state = "done"
	cash += int(o.price)
	var late: bool = _abs_hours() > o.deadline_abs - 0.5
	var rep_gain := 2 if quality >= 70.0 else 1
	if late:
		rep_gain = 0
	reputation += rep_gain
	heat = minf(100.0, heat + 4.0)
	# witnessed deal? cop nearby builds investigation
	for cop in cops:
		if cop.node.global_position.distance_to(player.global_position) < 30.0:
			investigation = minf(100.0, investigation + 8.0)
			heat = minf(100.0, heat + 10.0)
			toast("A cop may have seen that deal...")
	# selling in rival territory
	var district := _district_at(player.global_position)
	for fid in factions.keys():
		var f: Dictionary = factions[fid]
		if f.territory.contains(district.split(" ")[0]) or (fid == "crew" and district in ["The Suburbs", "Motel Row"]) or (fid == "bikers" and district in ["Industrial", "River & Docks"]) or (fid == "syndicate" and district in ["Downtown", "Palmetto Airstrip"]):
			if f.rep < 10 and rng.randf() < 0.35:
				f.rep -= 4
				messages.append("%s noticed you selling in their territory. Rep with them fell." % f.name)
	messages.append("%s: pleasure doing business. (+$%d)" % [c.name, o.price])
	toast("Delivered to %s: +$%d, rep +%d." % [c.name, o.price, rep_gain])
	if rng.randf() < 0.18:
		items.valuable = int(items.get("valuable", 0)) + 1
		toast(c.name + " tipped you a pawnable valuable.")
	_refresh_all_ui()
	close_menu()

func _ped_menu() -> void:
	var buttons := []
	buttons.append({"text": "Offer sample (unlock a random locked customer)", "fn": func() -> void:
		if _carried_baggies() <= 0:
			toast("No baggies.")
			return
		var locked := customers.filter(func(c: Dictionary) -> bool: return not c.unlocked)
		if locked.is_empty():
			toast("Everyone in town already buys from you.")
			return
		var keys := bagged.keys()
		var k: String = keys[0]
		bagged[k].qty = int(bagged[k].qty) - 1
		if int(bagged[k].qty) <= 0: bagged.erase(k)
		var c: Dictionary = locked[rng.randi() % locked.size()]
		c.unlocked = true
		reputation += 2
		messages.append("%s: word travels. Sample was quality - text me prices." % c.name)
		toast("Sample worked: %s unlocked! Rep +2." % c.name)
		_refresh_all_ui(); close_menu()})
	buttons.append({"text": "Ask about the town", "fn": func() -> void:
		toast(["\"Casino's downtown, marina's east, airstrip south.\"",
			"\"Bulk Barn in Industrial is cheaper but closes at 14:00.\"",
			"\"Speakeasy? Behind the bar. Need rep and a password.\"",
			"\"Gangs run their corners. Mind whose turf you sell on.\"",
			"\"K9 Rex can smell baggies from down the street.\""][rng.randi() % 5])
		close_menu()})
	show_menu("Local", "A Palmetto Flats local. Samples build your customer list.", buttons)

func _dealer_menu() -> void:
	var buttons := []
	if not dealer.recruited:
		buttons.append({"text": "Recruit Milo as dealer ($400)", "fn": func() -> void:
			if cash < 400:
				toast("Need $400.")
				return
			cash -= 400
			dealer.recruited = true
			messages.append("Milo: I'm in. Hand me product, I move it, you collect. I keep 30%.")
			toast("Milo recruited. Hand him baggies to start auto-selling.")
			_refresh_all_ui(); _dealer_menu()})
		show_menu("Milo", "\"I know everyone in Motel Row. $400 and I sell for you while you build the empire.\"", buttons)
		return
	var body := "Dealer stock: %d units of %s. Cash held: $%d (your cut collected here)." % [
		dealer.stock, dealer.product if dealer.product != "" else "-", dealer.cash]
	for product in bagged.keys():
		var pname: String = product
		buttons.append({"text": "Hand Milo 5x %s (have %d)" % [pname, int(bagged[pname].qty)], "fn": func() -> void:
			var give := mini(5, int(bagged[pname].qty))
			bagged[pname].qty = int(bagged[pname].qty) - give
			if int(bagged[pname].qty) <= 0: bagged.erase(pname)
			dealer.stock = int(dealer.stock) + give
			dealer.product = pname
			dealer.timer = 20.0
			toast("Milo took %dx %s. He sells ~1 per 40s, keeps 30%%." % [give, pname])
			_refresh_all_ui(); _dealer_menu()})
	buttons.append({"text": "Collect dealer cash ($%d)" % int(dealer.cash), "fn": func() -> void:
		cash += int(dealer.cash)
		dealer.cash = 0
		toast("Collected. Cash $%d." % cash)
		_refresh_all_ui(); _dealer_menu()})
	show_menu("Milo - Your Dealer", body, buttons)

func _faction_menu(fid: String) -> void:
	var f: Dictionary = factions[fid]
	var standing := "HOSTILE" if f.rep < -20 else ("Wary" if f.rep < 0 else ("Neutral" if f.rep < 25 else "Allied"))
	var buttons := []
	buttons.append({"text": "Pay tribute $300 (rep +12)", "fn": func() -> void:
		if cash >= 300:
			cash -= 300; f.rep += 12
			toast("%s accepts tribute. Standing improves." % f.name)
		else:
			toast("Need $300.")
		_faction_menu(fid)})
	buttons.append({"text": "Supply deal: give 5 baggies (rep +15)", "fn": func() -> void:
		if _carried_baggies() < 5:
			toast("Need 5 baggies.")
			return
		var remaining := 5
		for k in bagged.keys():
			var take := mini(int(bagged[k].qty), remaining)
			bagged[k].qty = int(bagged[k].qty) - take
			remaining -= take
			if int(bagged[k].qty) <= 0: bagged.erase(k)
			if remaining <= 0: break
		f.rep += 15
		toast("Supply deal done with %s." % f.name)
		_refresh_all_ui(); _faction_menu(fid)})
	buttons.append({"text": "Propose territory split (needs rep 10+)", "fn": func() -> void:
		if f.rep >= 10:
			f.rep += 10
			reputation += 3
			toast("%s agrees: your corners are yours. Rep +3." % f.name)
		else:
			toast("They laugh. Build standing first (tribute/supply).")
		_faction_menu(fid)})
	buttons.append({"text": "Call police attention on them (heat -15, rep -15)", "fn": func() -> void:
		heat = maxf(0.0, heat - 15.0)
		f.rep -= 15
		toast("Anonymous tip sent. Police hassle %s; they know it was you." % f.name)
		_faction_menu(fid)})
	if fid == "syndicate":
		buttons.append({"text": "Ask about international work", "fn": func() -> void:
			toast("Syndicate: \"Plane, island, cargo. Mission board at the airstrip. Don't get caught.\"")
			close_menu()})
	show_menu(f.name, "Territory: %s\nStanding: %s (rep %d)\nRival dealers undercut you here; selling on their turf without standing risks robbery and poaching. Negotiate, outcompete on price/quality, pay - or fight." % [
		f.territory, standing, f.rep], buttons)

func _rival_menu(fid: String) -> void:
	var f: Dictionary = factions[fid]
	var buttons := []
	buttons.append({"text": "Warn them off your corner (rep -5 with %s)" % f.name, "fn": func() -> void:
		f.rep -= 5
		toast("Rival dealer backs off... for now.")
		close_menu()})
	buttons.append({"text": "Buy their stock info ($50: reveals prices)", "fn": func() -> void:
		if cash >= 50:
			cash -= 50
			toast("Rival sells ~$32/unit, quality C. Beat them on quality or price.")
		else:
			toast("Need $50.")
		close_menu()})
	buttons.append({"text": "Night-night syringe (stealth takedown, charges %d)" % syringe_charges, "fn": func() -> void:
		_syringe_takedown("rival", fid)})
	show_menu("Rival Dealer - " + f.name, "Selling cheap product in %s. Your edge: better quality, fair prices, reputation." % f.territory, buttons)


# ---------------------------------------------------------------- interactive map (v0.3.1)
func _clamp_map_center() -> void:
	map_center.x = clampf(map_center.x, -520.0, 560.0)
	map_center.y = clampf(map_center.y, -560.0, 560.0)

func _open_full_map() -> void:
	if not started or _menu_open():
		return
	map_center = Vector2(player.global_position.x, player.global_position.z)
	_open_phone("Map")

func _map_markers() -> Array:
	var out := []
	if map_filters.get("businesses", true) or map_filters.get("properties", true):
		for b in businesses:
			var is_owned: bool = owned.get(b.id, false)
			if is_owned and not map_filters.get("properties", true) and not map_filters.get("businesses", true):
				continue
			if not is_owned and not map_filters.get("businesses", true):
				continue
			out.append({"name": b.name, "kind": "property" if is_owned else "business",
				"pos": Vector2(b.pos.x, b.pos.z), "color": Color(1, 0.85, 0.2), "owned": is_owned,
				"info": "%s - %s\n%s %02d:00-%02d:00, keeper %s%s" % [b.kind, b.district,
					"OPEN" if _is_open(b) else "CLOSED", int(b.open_h) % 24, int(b.close_h) % 24, b.keeper,
					"\nOWNED by you" if is_owned else ("\nFor sale $%d" % int(b.buy_price) if int(b.buy_price) > 0 else "")]})
	if map_filters.get("properties", true):
		for h in hotels:
			var h_owned: bool = owned.get(h.id, false)
			out.append({"name": h.name, "kind": "hotel", "pos": Vector2(h.pos.x, h.pos.z),
				"color": Color(1, 0.45, 0.85), "owned": h_owned,
				"info": "%s - $%d/night, clerk %s%s" % [h.kind, int(h.rate), h.clerk,
					"\nOWNED by you" if h_owned else "\nFor sale $%d" % int(h.buy_price)]})
	if map_filters.get("customers", true):
		for cu in customers:
			if cu.unlocked:
				out.append({"name": cu.name, "kind": "customer", "pos": Vector2(cu.pos.x, cu.pos.z),
					"color": Color(0.4, 1, 0.5), "owned": false,
					"info": "Customer - likes %s, budget ~$%d" % [str(cu.get("fav", "flower")), int(cu.get("budget", 60))]})
	if map_filters.get("vehicles", false):
		for e in stealables:
			if is_instance_valid(e.node):
				out.append({"name": str(e.type).capitalize() + " " + str(e.plate), "kind": "vehicle",
					"pos": Vector2(e.node.global_position.x, e.node.global_position.z),
					"color": Color(0.65, 0.8, 1), "owned": false,
					"info": "%s%s, condition %d%%" % ["Driven by NPC" if e.driver else "Parked", ", premium" if e.get("premium", false) else "", int(e.condition)]})
	if map_filters.get("secrets", true):
		for sp in secret_points:
			if secrets_found.has(sp.id):
				out.append({"name": str(sp.title), "kind": "secret", "pos": Vector2(sp.pos.x, sp.pos.z),
					"color": Color(1, 0.9, 0.4), "owned": false, "info": "Secret found: " + str(sp.hint)})
	if map_filters.get("animals", false):
		for pet in pets:
			if is_instance_valid(pet.node):
				out.append({"name": str(pet.get("pet_name", pet.species)), "kind": "pet",
					"pos": Vector2(pet.node.global_position.x, pet.node.global_position.z),
					"color": Color(0.4, 0.95, 0.9), "owned": true, "info": "Your pet (" + str(pet.species) + ")"})
	return out

func _map_tap(world: Vector2) -> void:
	var best := {}
	var best_d := maxf(22.0, 34.0 / maxf(map_scale, 0.25))
	for m in _map_markers():
		var d: float = (m.pos as Vector2).distance_to(world)
		if d < best_d:
			best_d = d
			best = m
	if best.is_empty():
		best = {"name": "Waypoint", "kind": "ground", "pos": world, "color": Color(1, 0.3, 0.95),
			"owned": false, "info": "Open ground at (%d, %d). Set a waypoint or just look around." % [int(world.x), int(world.y)]}
	map_selected = best
	if phone_panel.visible and phone_tab == "Map":
		call_deferred("_refresh_phone")

func _map_set_waypoint() -> void:
	if map_selected.is_empty():
		toast("Tap the map first, then Set Waypoint.")
		return
	waypoint_active = true
	waypoint_pos = Vector3(map_selected.pos.x, 1.0, map_selected.pos.y)
	waypoint_name = str(map_selected.name)
	_update_objective()
	toast("Waypoint set: %s (%dm). Magenta diamond on minimap/compass." % [waypoint_name,
		int(player.global_position.distance_to(waypoint_pos))])
	_refresh_phone()

func _map_clear_waypoint() -> void:
	waypoint_active = false
	waypoint_name = ""
	_update_objective()
	toast("Waypoint cleared.")
	_refresh_phone()

func _map_taxi() -> void:
	# Fast travel only to property you own, taxi-style: fare + time pass.
	if map_selected.is_empty() or not map_selected.get("owned", false):
		toast("Taxi only runs to property you OWN. Buy a front/hotel first - no teleport cheating.")
		return
	var dest := Vector3(map_selected.pos.x, 1.2, map_selected.pos.y)
	var dist := player.global_position.distance_to(dest)
	var fare := maxi(5, int(round(4.0 + dist * 0.06)))
	if cash < fare:
		toast("Taxi fare $%d - not enough cash." % fare)
		return
	cash -= fare
	time_hours += dist / 1400.0  # ~25 km/h town driving, time really passes
	if time_hours >= 24.0:
		time_hours -= 24.0
		day += 1
	player.global_position = dest + Vector3(6, 0.5, 6)
	vel_y = 0.0
	last_safe_pos = player.global_position
	_close_phone()
	toast("Taxi to %s: -$%d, %dm. Time passes, heat cools a touch." % [map_selected.name, fare, int(dist)])
	heat = maxf(0.0, heat - 4.0)
	_refresh_all_ui()

# ---------------------------------------------------------------- phone
func _refresh_phone() -> void:
	for child in phone_content.get_children():
		child.queue_free()
	phone_title.text = "PHONE - %s   |   Day %d %02d:%02d  %s  |  $%d  |  battery 87%%" % [
		phone_tab, day, int(time_hours), int((time_hours - int(time_hours)) * 60.0), weather, cash]
	match phone_tab:
		"Messages":
			_lbl(phone_content, "Weather: %s now, %s tomorrow. %s. Wind %d km/h.%s" % [
				weather, forecast, _date_text(), int(wind_speed * 3.6),
				" STORM: " + storm_event if storm_event != "" else ""], 20, Color(0.75, 0.9, 1))
			var any_offer := false
			for o in orders:
				if o.state == "offered":
					any_offer = true
					var ord: Dictionary = o
					_lbl(phone_content, "%s: %dx %s for $%d (meet at theirs, deadline ~%dh)" % [
						ord.customer, ord.qty, ord.product, ord.price, maxi(0, int(ord.deadline_abs - _abs_hours()))], 20)
					var row := HBoxContainer.new()
					phone_content.add_child(row)
					var accept := _btn(row, "Accept", 20)
					accept.pressed.connect(func() -> void:
						ord.state = "accepted"
						messages.append("You: on my way, %s." % ord.customer)
						_update_objective(); _refresh_phone())
					var counter := _btn(row, "Counter +20%", 20)
					counter.pressed.connect(func() -> void:
						var chance := 0.45 + reputation * 0.01
						if rng.randf() < chance:
							ord.price = int(ord.price * 1.2)
							ord.state = "accepted"
							messages.append("%s: fine, $%d. Don't be late." % [ord.customer, ord.price])
						else:
							ord.state = "declined"
							reputation = maxi(0, reputation - 1)
							messages.append("%s: too rich for me. Forget it." % ord.customer)
						_update_objective(); _refresh_phone())
					var decline := _btn(row, "Decline", 20)
					decline.pressed.connect(func() -> void:
						ord.state = "declined"
						_refresh_phone())
			if not any_offer:
				_lbl(phone_content, "No pending offers. Accepted orders show on map/minimap.", 20)
			for o in orders:
				if o.state == "accepted":
					_lbl(phone_content, "ACTIVE: %dx %s -> %s ($%d)" % [o.qty, o.product, o.customer, o.price], 20, Color(0.6, 1, 0.7))
			_lbl(phone_content, "--- Inbox ---", 20, Color(0.8, 0.85, 0.8))
			var start_i := maxi(0, messages.size() - 14)
			for i in range(start_i, messages.size()):
				var ml := _lbl(phone_content, messages[i], 19)
				ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		"Map":
			var frow := HBoxContainer.new()
			frow.add_theme_constant_override("separation", 5)
			phone_content.add_child(frow)
			for fname in ["businesses", "customers", "properties", "vehicles", "secrets", "territory", "animals"]:
				var fn: String = fname
				var fb := _btn(frow, ("[x] " if map_filters.get(fn, false) else "[ ] ") + fn.capitalize(), 16)
				fb.custom_minimum_size = Vector2(0, 48)
				fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				fb.pressed.connect(func() -> void:
					map_filters[fn] = not map_filters.get(fn, false)
					_refresh_phone())
			var map := MapControl.new()
			map.game = self
			map.full = true
			map.custom_minimum_size = Vector2(0, 168)  # v0.3.2: fixed 760 min forced phone panel off-screen
			map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			phone_content.add_child(map)
			full_map_control = map
			if map_scale <= 0.0:
				map_center = Vector2(player.global_position.x, player.global_position.z)
			var card := "Tap a marker or open ground. Drag to pan, pinch to zoom. Minimap tap opens this map."
			if not map_selected.is_empty():
				var dist_m := int(player.global_position.distance_to(Vector3(map_selected.pos.x, 0, map_selected.pos.y)))
				card = "%s (%s) - %dm away\n%s" % [map_selected.name, map_selected.kind, dist_m, map_selected.info]
			if waypoint_active:
				card += "\nWaypoint: %s (%dm)" % [waypoint_name, int(player.global_position.distance_to(waypoint_pos))]
			_lbl(phone_content, card, 20, Color(0.9, 0.95, 0.9)).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var arow := HBoxContainer.new()
			arow.add_theme_constant_override("separation", 6)
			phone_content.add_child(arow)
			var wpb := _btn(arow, "Set Waypoint", 21)
			wpb.custom_minimum_size = Vector2(0, 54)
			wpb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			wpb.pressed.connect(_map_set_waypoint)
			var clb := _btn(arow, "Clear Waypoint", 21)
			clb.custom_minimum_size = Vector2(0, 54)
			clb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			clb.pressed.connect(_map_clear_waypoint)
			var txb := _btn(arow, "Taxi (owned only)", 21)
			txb.custom_minimum_size = Vector2(0, 54)
			txb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			txb.pressed.connect(_map_taxi)
			var ctb := _btn(arow, "Centre on Me", 21)
			ctb.custom_minimum_size = Vector2(0, 54)
			ctb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ctb.pressed.connect(func() -> void:
				map_center = Vector2(player.global_position.x, player.global_position.z)
				_refresh_phone())
		"Products":
			_lbl(phone_content, "Bagged stock - set your prices. Too high = fewer orders; quality S/A earns premium.", 20).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if bagged.is_empty():
				_lbl(phone_content, "Nothing bagged yet.", 20)
			for product in bagged.keys():
				var pname: String = product
				var info: Dictionary = bagged[pname]
				_lbl(phone_content, "%s x%d - quality %s, effects %s, price $%d" % [
					pname, info.qty, _grade(info.quality), ", ".join(info.effects) if info.effects.size() > 0 else "-", info.price], 20)
				var row := HBoxContainer.new()
				phone_content.add_child(row)
				var down := _btn(row, "Price -$5", 19)
				down.pressed.connect(func() -> void:
					bagged[pname].price = maxi(5, int(bagged[pname].price) - 5); _refresh_phone())
				var up := _btn(row, "Price +$5", 19)
				up.pressed.connect(func() -> void:
					bagged[pname].price = int(bagged[pname].price) + 5; _refresh_phone())
			_lbl(phone_content, "Batches in process:", 20, Color(0.8, 0.9, 0.8))
			for b in batches:
				_lbl(phone_content, "- %s x%d %s, moisture %d%%, quality %s" % [b.name, b.qty, b.state, int(b.moisture), _grade(b.quality)], 19)
			_lbl(phone_content, "Seeds: %s\nIngredients: %s\nSupplies: %s" % [str(seeds), str(ingredients), str(items)], 18).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		"Money":
			_lbl(phone_content, "Cash $%d - Bank $%d - Chips %d\nRank: %s (rep %d) - Heat %d - Wanted %d - Investigation %d%%\nHealth %d - Armour %d - Weapon: %s" % [
				cash, bank, chips, _rank_name(), reputation, int(heat), wanted, int(investigation),
				int(health), int(armour), current_weapon], 21).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_lbl(phone_content, "Businesses & property:", 21, Color(0.8, 0.9, 0.8))
			var any_owned := false
			for b in businesses:
				if owned.get(b.id, false):
					any_owned = true
					_lbl(phone_content, "- %s: legit $%d/day (waiting $%d), washing $%d (cap $%d/day)" % [
						b.name, b.daily_income, int(legit_pool.get(b.id, 0)), int(wash_pool.get(b.id, 0)), b.wash_rate], 19)
			for pid in ["house", "warehouse"]:
				if owned.get(pid, false):
					any_owned = true
					_lbl(phone_content, "- %s [owned]" % pid.capitalize(), 19)
			if not any_owned:
				_lbl(phone_content, "None yet. Palmetto Realty sells house/warehouse/laundromat/car wash/pawn/casino/club.", 19).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_lbl(phone_content, "Dealer Milo: %s, stock %d, cash held $%d" % [
				"recruited" if dealer.recruited else "not recruited (bar, $400)", dealer.stock, dealer.cash], 19)
			_lbl(phone_content, "Factions:", 21, Color(0.8, 0.9, 0.8))
			for fid in factions.keys():
				var f: Dictionary = factions[fid]
				_lbl(phone_content, "- %s (%s): rep %d" % [f.name, f.territory, f.rep], 19)
			_lbl(phone_content, "Customers unlocked: %d / %d" % [
				customers.filter(func(c: Dictionary) -> bool: return c.unlocked).size(), customers.size()], 19)
		"Equipment":
			_phone_equipment_page()
		"Wildlife":
			_phone_wildlife_page()
		"Skills":
			_phone_skills_page()
		"Secrets":
			_phone_secrets_page()
		"Settings":
			_phone_settings_page()
		"Science":
			var txt := """RECIPE & SCIENCE BOOK (abstract game steps, real underlying science)

GROWING: Light (hours + spectrum: veg 18h blue-leaning, flower 12h red-leaning), soil moisture 40-70% (overwatering starves roots of oxygen), N-P-K (nitrogen = leafy veg growth, phosphorus/potassium = flower density; excess = nutrient burn, shortage = yellowing deficiency), soil pH band per strain (outside = nutrient lockout), temperature/humidity bands (heat stress, dry air, mould risk in humid flower). Genetics set ideals: hardy strains forgive, premium strains pay.

HARVEST: trichome maturity clear -> cloudy (peak) -> amber (sleepy). DRYING: 78% -> 10-12% moisture; hot/fast = harsh terpene loss, wet+humid = mould. CURING improves quality over time.

MIXING: caffeine energises (adenosine blockade), menthol cools (TRPM8), capsaicin rushes (endorphins), lavender/linalool calms, citrus limonene brightens aroma, sugar/fat drives munchies. Stacking >2 effects = palate overload, quality falls.

KITCHEN: bake temperature/time (under = gummy, over = dry), fat carries infusion, acid/sugar balance, freshness.
OILS/PRESS: low slow heat into carrier fat; too hot degrades potency; wax sets balm structure; light/heat degrade storage.
LEGIT GOODS: soap micelles, candle wick/melt-pool, coffee freshness, bait scent dispersion.
LAB (fictional): abstract temperature/cooling-rate variables only - slow cooling = purity, rushing = contamination. No real procedures.

QUALITY: every product carries S/A/B/C/D from inputs + conditions. Quality drives price, satisfaction, reputation."""
			_lbl(phone_content, txt, 19).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

# ---------------------------------------------------------------- venues & vehicles
func _slots_menu() -> void:
	var buttons := []
	buttons.append({"text": "Buy 100 chips ($100)", "fn": func() -> void:
		if cash >= 100: cash -= 100; chips += 100; toast("Chips: %d" % chips)
		else: toast("Need $100.")
		_refresh_all_ui(); _slots_menu()})
	buttons.append({"text": "Cash out chips ($%d)" % chips, "fn": func() -> void:
		cash += chips; chips = 0; toast("Cashed out. Cash $%d." % cash)
		_refresh_all_ui(); _slots_menu()})
	for bet in [10, 50]:
		var bamt: int = bet
		buttons.append({"text": "Spin - bet %d chips" % bamt, "fn": func() -> void:
			if chips < bamt:
				toast("Need %d chips. Buy at the machine." % bamt); return
			chips -= bamt
			var symbols := ["🍒", "🍋", "🔔", "⭐", "💎", "7️⃣"]
			var r := [symbols[rng.randi() % 6], symbols[rng.randi() % 6], symbols[rng.randi() % 6]]
			var win := 0
			if r[0] == r[1] and r[1] == r[2]:
				win = bamt * (50 if r[0] == "💎" else 12)
			elif r[0] == r[1] or r[1] == r[2]:
				win = bamt * 2
			chips += win
			toast("%s %s %s - %s Chips: %d" % [r[0], r[1], r[2], ("WIN %d!" % win) if win > 0 else "no luck.", chips])
			_refresh_all_ui(); _slots_menu()})
	show_menu("Golden Palmetto - Slots", "Chips: %d. Three of a kind pays 12x (diamonds 50x), pair pays 2x." % chips, buttons)

func _blackjack_menu() -> void:
	if blackjack.is_empty():
		var buttons := []
		buttons.append({"text": "Buy 100 chips ($100)", "fn": func() -> void:
			if cash >= 100: cash -= 100; chips += 100
			else: toast("Need $100.")
			_refresh_all_ui(); _blackjack_menu()})
		buttons.append({"text": "Cash out chips ($%d)" % chips, "fn": func() -> void:
			cash += chips; chips = 0; _refresh_all_ui(); _blackjack_menu()})
		for bet in [25, 100]:
			var bamt: int = bet
			buttons.append({"text": "Deal - bet %d chips" % bamt, "fn": func() -> void:
				if chips < bamt:
					toast("Need chips first."); return
				chips -= bamt
				blackjack = {"bet": bamt, "player": [_card(), _card()], "dealer": [_card(), _card()]}
				_blackjack_menu()})
		show_menu("Blackjack", "Chips: %d. Dealer stands on 17. Blackjack pays 3:2." % chips, buttons)
		return
	var pv := _hand_value(blackjack.player)
	var dv := _hand_value(blackjack.dealer)
	var buttons2 := []
	if pv < 21:
		buttons2.append({"text": "Hit", "fn": func() -> void:
			blackjack.player.append(_card())
			if _hand_value(blackjack.player) > 21:
				toast("Bust! Dealer wins.")
				blackjack = {}
			_blackjack_menu()})
		buttons2.append({"text": "Stand", "fn": func() -> void:
			while _hand_value(blackjack.dealer) < 17:
				blackjack.dealer.append(_card())
			var p := _hand_value(blackjack.player)
			var d := _hand_value(blackjack.dealer)
			if d > 21 or p > d:
				var win := int(blackjack.bet * (2.5 if p == 21 else 2.0))
				chips += win
				toast("You win %d chips! (%d vs %d)" % [win, p, d])
			elif p == d:
				chips += int(blackjack.bet)
				toast("Push. Bet returned.")
			else:
				toast("Dealer wins %d vs %d." % [d, p])
			blackjack = {}
			_refresh_all_ui(); _blackjack_menu()})
	else:
		buttons2.append({"text": "Stand on 21", "fn": func() -> void:
			while _hand_value(blackjack.dealer) < 17:
				blackjack.dealer.append(_card())
			var d := _hand_value(blackjack.dealer)
			if d == 21:
				chips += int(blackjack.bet)
				toast("Both 21 - push.")
			else:
				chips += int(blackjack.bet * 2.5)
				toast("Blackjack pays 3:2!")
			blackjack = {}
			_refresh_all_ui(); _blackjack_menu()})
	show_menu("Blackjack", "Your hand: %s = %d\nDealer shows: %s + ?\nBet: %d chips. Chips left: %d" % [
		", ".join(blackjack.player.map(func(c: int) -> String: return str(c))), pv, str(blackjack.dealer[0]), blackjack.bet, chips], buttons2)

func _card() -> int:
	return rng.randi_range(2, 11)

func _hand_value(hand: Array) -> int:
	var total := 0
	var aces := 0
	for c in hand:
		total += int(c)
		if int(c) == 11: aces += 1
	while total > 21 and aces > 0:
		total -= 10
		aces -= 1
	return total

func _gym_menu() -> void:
	var buttons := []
	buttons.append({"text": "Train legs & lungs ($25, stamina +)", "fn": func() -> void:
		if cash < 25:
			toast("Need $25. Membership desk is ruthless.")
			return
		cash -= 25
		gym_level += 1
		max_stamina = 100.0 + gym_level * 12.0
		stamina = max_stamina
		toast("Workout done. Max stamina now %d. Coach Dana nods." % int(max_stamina))
		_refresh_all_ui(); _gym_menu()})
	buttons.append({"text": "Pool recovery ($10, health +30)", "fn": func() -> void:
		if cash >= 10:
			cash -= 10
			health = minf(100.0, health + 30.0)
			toast("Pool laps. Health %d." % int(health))
		else:
			toast("Need $10.")
		_refresh_all_ui(); _gym_menu()})
	show_menu("Palmetto Athletic Club", "Gym level %d, max stamina %d, health %d.\nTraining raises sprint endurance - chases get easier." % [gym_level, int(max_stamina), int(health)], buttons)

func _boat_menu() -> void:
	var buttons := []
	if not boat_owned:
		buttons.append({"text": "Rent boat for the day ($120)", "fn": func() -> void:
			if cash >= 120:
				cash -= 120
				_board_boat()
			else:
				toast("Need $120.")
			_refresh_all_ui()})
		buttons.append({"text": "Buy small boat ($1,800)", "fn": func() -> void:
			if cash + bank >= 1800:
				var fc := mini(cash, 1800); cash -= fc; bank -= (1800 - fc)
				boat_owned = true
				toast("Boat is yours. River deliveries, fishing, style.")
				_board_boat()
			else:
				toast("Need $1,800.")
			_refresh_all_ui()})
	else:
		buttons.append({"text": "Board your boat", "fn": func() -> void: _board_boat()})
	buttons.append({"text": "Fish off the dock (minigame)", "fn": func() -> void:
		_start_fishing("spot")})
	buttons.append({"text": "Airboats / Jetskis / Tours / Charters / Races", "fn": func() -> void:
		_watercraft_menu("marina")})
	show_menu("Palmetto Marina", "Docks on the river. Boat/airboat/jetski, fishing off the boat (Fish hotbar anchored), tours, races. Watch for gators, crocs and sharks.", buttons)

func _board_boat() -> void:
	close_menu()
	vehicle = "boat"
	vehicle_speed = 0.0
	player.global_position = Vector3(408, 0.9, 60)
	yaw = 0.0
	if vehicle_node: vehicle_node.queue_free()
	vehicle_node = _boat_prop(self, player.global_position, "teal")
	toast("On the water. Throttle with joystick/W-S.")

func _plane_menu() -> void:
	var buttons := []
	if not plane_owned:
		buttons.append({"text": "Rent tiny plane ($300/day)", "fn": func() -> void:
			if cash >= 300:
				cash -= 300
				_board_plane()
			else:
				toast("Need $300.")
			_refresh_all_ui()})
		buttons.append({"text": "Buy tiny plane ($9,000)", "fn": func() -> void:
			if cash + bank >= 9000:
				var fc := mini(cash, 9000); cash -= fc; bank -= (9000 - fc)
				plane_owned = true
				toast("The tiny plane is yours. Isla Verde awaits.")
				_board_plane()
			else:
				toast("Need $9,000.")
			_refresh_all_ui()})
	else:
		buttons.append({"text": "Board your plane", "fn": func() -> void: _board_plane()})
	buttons.append({"text": "STEAL this plane (hangar break-in, huge heat if witnessed)", "fn": func() -> void:
		heat = minf(100.0, heat + 45.0)
		wanted = maxi(wanted, 2)
		investigation = minf(100.0, investigation + 25.0)
		messages.append("Tower: unauthorised takeoff from Palmetto Airstrip! Air patrol alerted.")
		toast("PLANE STOLEN! Tower screaming, customs/air patrol risk on cartel route. FLY.")
		_board_plane()
		current_vehicle_ent = {"type": "plane", "stolen": true, "plate": "N-STOLEN", "condition": 90.0, "value": 8000, "tracker": true, "reported": true, "report_t": 0.0, "node": vehicle_node, "gang": "", "premium": true, "driver": false, "locked": false, "ambient": false}
		_refresh_all_ui()})
	show_menu("Tiny Plane", "Take off east-west on the runway: full throttle (joystick up / W) past ~95 km/h, Space/climb to rise, A/D turn, land slow and flat.\nIsla Verde airstrip is far SOUTH (follow compass S, ~1.5km).", buttons)

func _board_plane() -> void:
	close_menu()
	vehicle = "plane"
	vehicle_speed = 0.0
	player.global_position = Vector3(-260, 1.4, 505)
	yaw = -PI / 2.0  # face east (+x): forward = -z rotated... yaw -90deg turns nose east
	if vehicle_node: vehicle_node.queue_free()
	vehicle_node = _plane_prop(self, player.global_position)
	vehicle_node.rotation.y = yaw
	toast("Engine on. Full throttle down the runway, climb at speed.")

func _exit_vehicle() -> void:
	var was := vehicle
	vehicle = ""
	vehicle_speed = 0.0
	vehicle_vel = Vector3.ZERO
	if was in ["boat", "airboat", "jetski"] and vehicle_node:
		# park it where it floats; remount via Interact (stolen entities stay in world)
		if current_vehicle_ent.is_empty():
			parked_vehicle = {"type": was, "node": vehicle_node, "pos": vehicle_node.global_position}
		vehicle_node = null
	elif vehicle_node and current_vehicle_ent.is_empty():
		vehicle_node.queue_free()
		vehicle_node = null
	else:
		vehicle_node = null
	if was == "car" and not current_vehicle_ent.is_empty():
		current_vehicle_ent.node.global_position = player.global_position + Vector3(0, -0.6, 0)
	current_vehicle_ent = {} if was not in ["boat", "airboat", "jetski", "car"] else current_vehicle_ent
	player.global_position.y = maxf(1.2, player.global_position.y)
	toast("Stepped off the %s." % was)
	_update_objective()

func _mission_menu() -> void:
	var buttons := []
	if mission.is_empty():
		buttons.append({"text": "Cartel cargo run: Isla Verde pickup ($1,500, heat risk)", "fn": func() -> void:
			mission = {"type": "pickup", "pay": 1500}
			objective_pos = Vector3(30, 1, 1500)
			has_objective = true
			objective_text = "Fly SOUTH to Isla Verde, meet contact, bring cargo back"
			messages.append("Syndicate: cargo waits on Isla Verde. Fly it back to Palmetto airstrip. Customs patrol the coast.")
			toast("Mission accepted. Board the plane, fly south to Isla Verde.")
			close_menu()})
		buttons.append({"text": "Boat delivery: marina to docks ($350)", "fn": func() -> void:
			mission = {"type": "boat", "pay": 350}
			objective_pos = Vector3(400, 1, -320)
			has_objective = true
			objective_text = "Boat delivery: sail north up the river to the far dock"
			toast("Boat job accepted. Rent/board at marina, sail north.")
			close_menu()})
	elif mission.get("type", "") == "return":
		buttons.append({"text": "Deliver cargo - collect $%d" % int(mission.pay), "fn": func() -> void:
			cash += int(mission.pay)
			reputation += 5
			factions.syndicate.rep += 12
			messages.append("Syndicate: cargo received. Pleasure flying with you.")
			toast("Cartel run complete: +$%d, rep +5." % int(mission.pay))
			mission = {}
			has_objective = false
			_update_objective(); _refresh_all_ui(); close_menu()})
		buttons.append({"text": "Abandon current mission", "fn": func() -> void:
			mission = {}
			has_objective = false
			_update_objective()
			toast("Mission abandoned.")
			close_menu()})
	show_menu("Mission Board", "Fictional cargo work. Abstract missions only.\nCurrent: %s" % (str(mission) if not mission.is_empty() else "none"), buttons)

func _island_menu() -> void:
	var buttons := []
	if mission.get("type", "") == "pickup":
		buttons.append({"text": "Load cargo (abstract crates)", "fn": func() -> void:
			mission.type = "return"
			heat = minf(100.0, heat + 20.0)
			objective_pos = Vector3(228, 1, 481)
			has_objective = true
			objective_text = "Fly cargo back NORTH to Palmetto airstrip mission board"
			toast("Cargo loaded. Heat rising - fly home and land at the airstrip.")
			close_menu()})
	elif mission.get("type", "") == "return":
		buttons.append({"text": "Wrong island, friend - cargo goes to Palmetto", "fn": func() -> void: close_menu()})
	else:
		buttons.append({"text": "Trade: sell valuables ($90 each here)", "fn": func() -> void:
			var n := int(items.get("valuable", 0))
			if n > 0:
				items.valuable = 0
				cash += n * 90
				toast("Island prices! +$%d." % (n * 90))
			else:
				toast("No valuables.")
			_refresh_all_ui(); close_menu()})
	show_menu("Isla Verde Contact", "\"You made it. Palmetto looks small from here, eh?\"", buttons)

# ---------------------------------------------------------------- weapons & combat
var health := 100.0
var armour := 0.0
var current_weapon := "Fists"
var weapons := {"Fists": {"owned": true, "ammo": -1, "mag": -1, "condition": 100.0}}
var attachments := {"sight": false, "suppressor": false, "extmag": false}
var firing := false
var fire_cooldown := 0.0
var reloading := 0.0
var btn_fire: Button
var viewmodel: Node3D
var tracers := []
var syringe_charges := 0
var carrying: Dictionary = {}
var captive: Dictionary = {}
const WEAPON_DEFS := {
	"Fists": {"price": 0, "dmg": 12, "range": 2.4, "rate": 0.45, "mag": -1, "reload": 0.0, "noise": 4, "spread": 0.0, "rank": 0, "auto": false, "pellets": 1},
	"Bat": {"price": 60, "dmg": 26, "range": 2.8, "rate": 0.6, "mag": -1, "reload": 0.0, "noise": 6, "spread": 0.0, "rank": 0, "auto": false, "pellets": 1},
	"Wrench": {"price": 45, "dmg": 20, "range": 2.6, "rate": 0.5, "mag": -1, "reload": 0.0, "noise": 6, "spread": 0.0, "rank": 0, "auto": false, "pellets": 1},
	"Taser": {"price": 350, "dmg": 6, "range": 7.0, "rate": 1.2, "mag": 4, "reload": 2.0, "noise": 8, "spread": 0.01, "rank": 8, "auto": false, "pellets": 1, "nonlethal": true},
	"Pistol": {"price": 450, "dmg": 26, "range": 70.0, "rate": 0.32, "mag": 12, "reload": 1.4, "noise": 55, "spread": 0.018, "rank": 0, "auto": false, "pellets": 1},
	"Revolver": {"price": 650, "dmg": 46, "range": 80.0, "rate": 0.65, "mag": 6, "reload": 2.2, "noise": 65, "spread": 0.012, "rank": 8, "auto": false, "pellets": 1},
	"SMG": {"price": 1100, "dmg": 17, "range": 60.0, "rate": 0.09, "mag": 32, "reload": 1.8, "noise": 58, "spread": 0.045, "rank": 20, "auto": true, "pellets": 1},
	"Shotgun": {"price": 900, "dmg": 13, "range": 34.0, "rate": 0.95, "mag": 6, "reload": 2.6, "noise": 75, "spread": 0.07, "rank": 8, "auto": false, "pellets": 7},
	"Assault Rifle": {"price": 1800, "dmg": 30, "range": 120.0, "rate": 0.12, "mag": 30, "reload": 2.0, "noise": 70, "spread": 0.03, "rank": 40, "auto": true, "pellets": 1},
	"Sniper Rifle": {"price": 2400, "dmg": 110, "range": 260.0, "rate": 1.6, "mag": 5, "reload": 2.8, "noise": 85, "spread": 0.002, "rank": 40, "auto": false, "pellets": 1},
	"Smoke Grenade": {"price": 90, "dmg": 0, "range": 30.0, "rate": 1.0, "mag": 3, "reload": 0.0, "noise": 10, "spread": 0.0, "rank": 8, "auto": false, "pellets": 1, "smoke": true},
}
const AMMO_PRICE := 2

func _gun_menu(b: Dictionary) -> void:
	var buttons := []
	var body := "Cash $%d. Rank %s (rep %d). Armour %d. Syringe charges %d.\nWeapons are hitscan with spread/recoil/noise; suppressor cuts police attention." % [
		cash, _rank_name(), reputation, int(armour), syringe_charges]
	for wname in WEAPON_DEFS.keys():
		var def: Dictionary = WEAPON_DEFS[wname]
		var owned_w := weapons.has(wname)
		var wn: String = wname
		buttons.append({"text": "%s - $%d%s (dmg %d, mag %s, rank rep %d)" % [
			wn, def.price, " [OWNED]" if owned_w else "", def.dmg, str(def.mag), def.rank],
			"fn": func() -> void:
				if weapons.has(wn):
					current_weapon = wn
					_update_viewmodel()
					toast("Equipped %s." % wn)
				elif reputation < int(WEAPON_DEFS[wn].rank):
					toast("Rank gate: need rep %d for %s." % [WEAPON_DEFS[wn].rank, wn])
				elif cash >= int(WEAPON_DEFS[wn].price):
					cash -= int(WEAPON_DEFS[wn].price)
					weapons[wn] = {"owned": true, "ammo": int(WEAPON_DEFS[wn].mag) * 3,
						"mag": int(WEAPON_DEFS[wn].mag), "condition": 100.0}
					current_weapon = wn
					_update_viewmodel()
					toast("Bought %s. FIRE button / mouse click, Reload button / R." % wn)
				else:
					toast("Need $%d." % int(WEAPON_DEFS[wn].price))
				_refresh_all_ui(); _gun_menu(b)})
	buttons.append({"text": "Ammo x50 ($100) for current weapon", "fn": func() -> void:
		if cash >= 100 and weapons.has(current_weapon) and int(WEAPON_DEFS[current_weapon].mag) > 0:
			cash -= 100
			weapons[current_weapon].ammo = int(weapons[current_weapon].ammo) + 50
			toast("Ammo stocked for %s." % current_weapon)
		else:
			toast("Need $100 and a firearm equipped.")
		_refresh_all_ui(); _gun_menu(b)})
	buttons.append({"text": "Body armour vest ($400, armour 100)", "fn": func() -> void:
		if cash >= 400:
			cash -= 400; armour = 100.0; toast("Vest on. Armour absorbs damage first.")
		else:
			toast("Need $400.")
		_refresh_all_ui(); _gun_menu(b)})
	for att in [["sight", "Red-dot sight ($250, less spread)", 250], ["suppressor", "Suppressor ($350, much less noise/heat)", 350], ["extmag", "Extended mag ($200, +50% mag)", 200]]:
		var aid: String = att[0]
		buttons.append({"text": att[1] + (" [OWNED]" if attachments[aid] else ""), "fn": func() -> void:
			if attachments[aid]:
				toast("Already fitted.")
			elif cash >= int(att[2]):
				cash -= int(att[2]); attachments[aid] = true
				toast("Attachment fitted: %s." % aid)
			else:
				toast("Need $%d." % int(att[2]))
			_refresh_all_ui(); _gun_menu(b)})
	buttons.append({"text": "Black-market: Night-night syringe x3 ($600, rep 20+)", "fn": func() -> void:
		if reputation < 20:
			toast("Big Earl shakes his head. \"Come back when you're somebody.\" (rep 20+)")
		elif cash >= 600:
			cash -= 600; syringe_charges += 3
			toast("Fictional sedative syringes: %d charges. Sneak up behind a rival, use from their menu." % syringe_charges)
		else:
			toast("Need $600.")
		_refresh_all_ui(); _gun_menu(b)})
	show_menu("Palmetto Arms & Ammo", body, buttons)

func _update_viewmodel() -> void:
	if viewmodel:
		viewmodel.queue_free()
	viewmodel = Node3D.new()
	viewmodel.position = Vector3(0.34, -0.32, -0.65)
	camera.add_child(viewmodel)
	if current_weapon in ["Fists"]:
		return
	var long_gun := current_weapon in ["Shotgun", "Assault Rifle", "Sniper Rifle", "SMG"]
	box(viewmodel, Vector3(0, 0, -0.18 if long_gun else -0.08), Vector3(0.07, 0.11, 0.62 if long_gun else 0.34), "black")
	box(viewmodel, Vector3(0, -0.1, 0.08), Vector3(0.06, 0.2, 0.09), "brown")
	if attachments.suppressor and current_weapon not in ["Bat", "Wrench", "Taser", "Smoke Grenade"]:
		var sup := cyl(viewmodel, Vector3(0, 0.01, -0.55 if long_gun else -0.34), Vector3(0.09, 0.24, 0.09), "darkgrey")
		sup.rotation.x = PI / 2.0
	if attachments.sight:
		box(viewmodel, Vector3(0, 0.1, -0.15), Vector3(0.05, 0.07, 0.12), "red")
	if current_weapon in ["Bat", "Wrench"]:
		var bat := cyl(viewmodel, Vector3(0, 0.12, -0.2), Vector3(0.09, 0.7, 0.09), "wood")
		bat.rotation.x = 1.1

func _weapon_mag_size(wname: String) -> int:
	var base := int(WEAPON_DEFS[wname].mag)
	if base > 0 and attachments.extmag:
		return int(base * 1.5)
	return base

func _reload_weapon() -> void:
	if not weapons.has(current_weapon):
		return
	var w: Dictionary = weapons[current_weapon]
	var mag_size := _weapon_mag_size(current_weapon)
	if mag_size <= 0 or int(w.mag) >= mag_size or int(w.ammo) <= 0:
		if int(w.ammo) <= 0 and mag_size > 0:
			toast("No reserve ammo. Gun store.")
		return
	reloading = float(WEAPON_DEFS[current_weapon].reload)
	_sfx("reload", -4.0, rng.randf_range(0.95, 1.05))
	toast("Reloading %s..." % current_weapon)

func _fire_weapon() -> void:
	if float(ui_settings.get("aim_assist", 0.5)) > 0.0 and vehicle == "":
		var best_node: Node3D = null
		var best_dist := 45.0
		for a in animals:
			if a.dead or not a.node.visible: continue
			var dd: float = a.node.global_position.distance_to(player.global_position)
			if dd < best_dist:
				best_dist = dd; best_node = a.node
		if best_node:
			var to_t: Vector3 = best_node.global_position - player.global_position
			var diff := wrapf(atan2(-to_t.x, -to_t.z) - yaw, -PI, PI)
			if absf(diff) < 0.22:
				yaw += diff * float(ui_settings.aim_assist) * 0.55
	if not started or _menu_open() or vehicle in ["car", "plane"] or not carrying.is_empty():
		return
	if fire_cooldown > 0.0 or reloading > 0.0:
		return
	var def: Dictionary = WEAPON_DEFS[current_weapon]
	var w: Dictionary = weapons.get(current_weapon, {"mag": -1, "ammo": -1, "condition": 100.0})
	if int(def.mag) > 0:
		if int(w.mag) <= 0:
			toast("Click. Empty - Reload.")
			_sfx("dryfire", -5.0, rng.randf_range(0.96, 1.04))
			fire_cooldown = 0.35
			return
		w.mag = int(w.mag) - 1
	fire_cooldown = float(def.rate)
	_weapon_fire_sfx(current_weapon, bool(attachments.suppressor))
	w.condition = clampf(float(w.condition) - 0.4, 0, 100)
	if float(w.condition) < 15.0 and rng.randf() < 0.25:
		toast("Weapon jammed! Condition low - repair at gun store.")
		_ui_sfx("ui_error", -6.0)
		fire_cooldown = 1.2
		return
	# recoil
	pitch = clampf(pitch + float(def.spread) * 0.55, -1.35, 1.35)
	yaw += rng.randf_range(-1, 1) * float(def.spread) * 0.4
	# noise / heat
	var noise := float(def.noise) * (0.32 if attachments.suppressor else 1.0)
	if noise > 25.0 and player.global_position.x < 1500.0:
		heat = minf(100.0, heat + noise * 0.06)
		for cop in cops:
			if cop.node.global_position.distance_to(player.global_position) < noise:
				cop.state = "approach"
				cop.timer = 16.0
				if wanted == 0:
					wanted = 1
	if def.get("smoke", false):
		heat = maxf(0.0, heat - 30.0)
		wanted = maxi(0, wanted - 1)
		for cop in cops:
			if cop.state == "approach":
				cop.state = "patrol"
		toast("Smoke out! Police lose your trail.")
		_refresh_all_ui()
		return
	# hitscan pellets vs NPC spheres
	var origin := camera.global_position
	var spread_mult := 0.45 if attachments.sight else 1.0
	for pellet in range(int(def.pellets)):
		var dir := -camera.global_transform.basis.z
		dir = (dir + camera.global_transform.basis.x * rng.randf_range(-1, 1) * float(def.spread) * spread_mult
			+ camera.global_transform.basis.y * rng.randf_range(-1, 1) * float(def.spread) * spread_mult).normalized()
		_shoot_ray(origin, dir, def)
	_update_viewmodel_flash()
	_refresh_hotbar()

func _update_viewmodel_flash() -> void:
	if viewmodel == null:
		return
	var flash := box(viewmodel, Vector3(0, 0.02, -0.75), Vector3(0.16, 0.16, 0.16), "gold")
	var tw := create_tween()
	tw.tween_interval(0.05)
	tw.tween_callback(flash.queue_free)

func _shoot_ray(origin: Vector3, dir: Vector3, def: Dictionary) -> void:
	var best_t := float(def.range)
	var best: Dictionary = {}
	var targets := []
	for c in customers: targets.append({"kind": "customer", "ref": c, "node": c.node})
	for p in peds: targets.append({"kind": "ped", "ref": p, "node": p.node})
	for cop in cops: targets.append({"kind": "cop", "ref": cop, "node": cop.node})
	for r in rival_dealers: targets.append({"kind": "rival", "ref": r, "node": r.node})
	for a in animals:
		if not a.dead and a.node.visible:
			targets.append({"kind": "animal", "ref": a, "node": a.node})
	for t in targets:
		var center: Vector3 = t.node.global_position + Vector3(0, 0.75 if t.kind == "animal" else 1.25, 0)
		var to := center - origin
		var proj := to.dot(dir)
		if proj < 0.5 or proj > best_t:
			continue
		var closest := origin + dir * proj
		var hit_r := 0.62
		if t.kind == "animal":
			hit_r = clampf(float(SPECIES[t.ref.species].scale) * 1.15, 0.4, 2.1)
		if closest.distance_to(center) < hit_r:
			best_t = proj
			best = t
	# tracer
	var end := origin + dir * best_t
	var tracer := MeshInstance3D.new()
	_shared_meshes()
	tracer.mesh = _box_mesh
	tracer.material_override = _mat("tracer", Color(1, 0.85, 0.3), 1.5)
	add_child(tracer)
	tracer.global_position = (origin + end) / 2.0
	tracer.scale = Vector3(0.03, 0.03, origin.distance_to(end))
	if origin.distance_to(end) > 0.1:
		tracer.look_at(end, Vector3.UP)
	tracers.append({"node": tracer, "timer": 0.07})
	if best.is_empty():
		return
	if best.kind == "animal":
		_damage_animal(best.ref, float(def.dmg), def.get("nonlethal", false))
	else:
		_damage_npc(best, float(def.dmg), def.get("nonlethal", false))

func _damage_npc(t: Dictionary, dmg: float, nonlethal: bool) -> void:
	var ref: Dictionary = t.ref
	if ref.get("dead", false) or ref.get("unconscious", 0.0) > 0.0:
		return
	ref.hp = float(ref.get("hp", 100.0)) - dmg
	# hit flash: scale punch
	var node: Node3D = t.node
	node.scale = Vector3(1.12, 0.92, 1.12)
	var tw := create_tween()
	tw.tween_property(node, "scale", Vector3.ONE, 0.18)
	toast("Hit! %s HP %d" % [str(ref.get("name", "NPC")), maxi(0, int(ref.hp))])
	heat = minf(100.0, heat + (4.0 if nonlethal else 14.0))
	investigation = minf(100.0, investigation + (2.0 if nonlethal else 7.0))
	if float(ref.hp) <= 0.0:
		if nonlethal or current_weapon in ["Fists", "Bat", "Wrench", "Taser"]:
			ref.unconscious = 90.0
			ref.hp = 35.0
			node.rotation.x = -PI / 2.0
			node.position.y = 0.45
			toast("%s is unconscious (90s). Carry them, stash them, or leave them." % str(ref.get("name", "NPC")))
		else:
			_kill_npc(t)
	elif t.kind == "rival":
		ref.hostile = true
		factions[ref.faction].rep -= 6
	elif t.kind == "cop":
		wanted = maxi(wanted, 2)
		ref.state = "approach"
		ref.timer = 20.0
	elif t.kind in ["customer", "ped"]:
		# flee
		ref.target = ref.node.global_position + Vector3(rng.randf_range(-60, 60), 0, rng.randf_range(-60, 60))
		if t.kind == "customer":
			ref.unlocked = false
			reputation = maxi(0, reputation - 3)
			toast("%s panics and cuts you off. Rep -3." % ref.name)

func _kill_npc(t: Dictionary) -> void:
	var ref: Dictionary = t.ref
	ref.dead = true
	var node: Node3D = t.node
	node.rotation.x = -PI / 2.0
	node.position.y = 0.4
	heat = minf(100.0, heat + 35.0)
	investigation = minf(100.0, investigation + 22.0)
	wanted = maxi(wanted, 2)
	match t.kind:
		"cop":
			wanted = 3
			toast("Officer down. Armed response incoming - RUN or surrender (holster + sneak).")
		"rival":
			factions[ref.faction].rep -= 30
			reputation += 2
			toast("Rival dealer down. %s will retaliate." % factions[ref.faction].name)
		"customer":
			ref.unlocked = false
			reputation = maxi(0, reputation - 8)
			toast("%s is dead. Word travels fast. Rep -8." % ref.name)
		_:
			reputation = maxi(0, reputation - 5)
			toast("Civilian down. Witnesses everywhere. Rep -5.")
	_refresh_all_ui()

func _damage_player(dmg: float, source: String) -> void:
	if armour > 0.0:
		var absorbed := minf(armour, dmg * 0.75)
		armour -= absorbed
		dmg -= absorbed
	health -= dmg
	_flash_vignette()
	_rumble(0.7, 0.6, 0.18)
	toast("%s hits you! Health %d, armour %d." % [source, maxi(0, int(health)), int(armour)])
	if health <= 0.0:
		health = 60.0
		armour = 0.0
		var cost := mini(cash, 300)
		cash -= cost
		bagged.clear()
		wanted = 0
		heat = 30.0
		day += 1
		time_hours = 9.0
		player.global_position = Vector3(-140, 1.2, -40)
		toast("Hospital respawn next day. -$%d, product confiscated/lost." % cost)
		_save_game()
	_refresh_all_ui()

func _combat_tick(delta: float) -> void:
	if fire_cooldown > 0.0:
		fire_cooldown -= delta
	if reloading > 0.0:
		reloading -= delta
		if reloading <= 0.0:
			var w: Dictionary = weapons[current_weapon]
			var need := _weapon_mag_size(current_weapon) - int(w.mag)
			var take := mini(need, int(w.ammo))
			w.mag = int(w.mag) + take
			w.ammo = int(w.ammo) - take
			toast("Reloaded %s (%d/%d)." % [current_weapon, int(w.mag), int(w.ammo)])
			_refresh_hotbar()
	if firing and WEAPON_DEFS[current_weapon].auto:
		_fire_weapon()
	for t in tracers:
		t.timer -= delta
		if t.timer <= 0.0 and is_instance_valid(t.node):
			t.node.queue_free()
	tracers = tracers.filter(func(t: Dictionary) -> bool: return t.timer > 0.0)
	# unconscious timers + carrying
	var all_npcs: Array = []
	all_npcs.append_array(customers); all_npcs.append_array(peds)
	all_npcs.append_array(cops); all_npcs.append_array(rival_dealers)
	for n in all_npcs:
		if n.get("unconscious", 0.0) > 0.0:
			n.unconscious = float(n.unconscious) - delta
			if n.unconscious <= 0.0 and not n.get("dead", false):
				n.node.rotation.x = 0.0
				n.node.position.y = 0.0
				toast("%s woke up!" % str(n.get("name", "Someone")))
				if carrying.get("ref", {}) == n:
					carrying = {}
	if not carrying.is_empty():
		var node: Node3D = carrying.ref.node
		node.global_position = player.global_position + (Basis(Vector3.UP, yaw) * Vector3(0.7, 0.4, -0.7))
	# hostile rivals shoot back
	for r in rival_dealers:
		if r.get("hostile", false) and not r.get("dead", false) and r.get("unconscious", 0.0) <= 0.0:
			var dist: float = r.node.global_position.distance_to(player.global_position)
			if dist < 42.0 and player.global_position.x < 1500.0:
				r.shoot_t = float(r.get("shoot_t", 1.0)) - delta
				_move_npc(r.node, r.node.global_position + Vector3(sin(Time.get_ticks_msec() * 0.001) * 6.0, 0, 0), 2.4, delta)
				if r.shoot_t <= 0.0:
					r.shoot_t = rng.randf_range(0.8, 1.6)
					if rng.randf() < clampf(0.55 - dist * 0.008, 0.12, 0.55):
						_damage_player(rng.randf_range(6, 14), "Rival dealer")
					else:
						toast("Rival shots crack past you!")
	# police armed response at wanted 2+
	if wanted >= 2:
		for cop in cops:
			if cop.state == "approach" and not cop.get("dead", false):
				var dist2: float = cop.node.global_position.distance_to(player.global_position)
				if dist2 < 38.0 and dist2 > 6.0:
					cop.shoot_t = float(cop.get("shoot_t", 1.2)) - delta
					if cop.shoot_t <= 0.0:
						cop.shoot_t = rng.randf_range(1.0, 1.8)
						if sneaking and current_weapon == "Fists":
							wanted = 1
							toast("You surrender - police hold fire, move to arrest.")
						elif rng.randf() < 0.4:
							_damage_player(rng.randf_range(7, 15), cop.name)
						else:
							toast(cop.name + " fires a warning shot!")
	# captive upkeep
	if not captive.is_empty():
		captive.hold_t = float(captive.get("hold_t", 0.0)) + delta
		if captive.hold_t > 600.0 and rng.randf() < delta * 0.01:
			heat = minf(100.0, heat + 5.0)
			toast("Holding %s this long is drawing attention..." % captive.name)

# ---------------------------------------------------------------- capture system (abstract)
func _syringe_takedown(kind: String, fid: String) -> void:
	if syringe_charges <= 0:
		toast("No syringe charges. Black market: gun store (rep 20) or speakeasy.")
		return
	# find nearest rival dealer of faction
	var target: Dictionary = {}
	var best := 1e9
	for r in rival_dealers:
		if r.faction == fid and not r.get("dead", false):
			var d: float = r.node.global_position.distance_to(player.global_position)
			if d < best:
				best = d; target = r
	if target.is_empty() or best > 4.5:
		toast("Get closer, undetected.")
		return
	var stealthy := sneaking or _is_curfew()
	syringe_charges -= 1
	target.unconscious = 240.0
	target.hp = 60.0
	target.node.rotation.x = -PI / 2.0
	target.node.position.y = 0.45
	target.name = factions[fid].name + " Dealer"
	if stealthy:
		toast("Night-night. Rival dealer unconscious (4 min). Interact nearby to carry.")
	else:
		heat = minf(100.0, heat + 30.0)
		investigation = minf(100.0, investigation + 15.0)
		wanted = maxi(wanted, 1)
		toast("Witnesses saw that! Major heat. Body is down - move fast.")
	close_menu()

func _carry_menu() -> void:
	pass

func _holding_menu() -> void:
	var buttons := []
	if captive.is_empty():
		if not carrying.is_empty():
			buttons.append({"text": "Secure %s in the holding chair" % carrying.ref.name, "fn": func() -> void:
				captive = {"name": carrying.ref.name, "faction": carrying.ref.get("faction", ""), "hold_t": 0.0, "ref": carrying.ref}
				carrying.ref.node.global_position = player.global_position + Vector3(1.5, 0, 0)
				carrying = {}
				toast("Captive secured. Negotiate, interrogate, release - or worse.")
				_holding_menu()})
			show_menu("Holding Chair", "You're carrying %s." % carrying.ref.name, buttons)
		else:
			show_menu("Holding Chair", "Empty. Knock out or syringe a rival, carry them here (interact with the body), then decide their fate.", buttons)
		return
	var f: Dictionary = factions.get(captive.faction, {})
	var ransom := 800 + reputation * 12
	buttons.append({"text": "Interrogate (learn stash intel)", "fn": func() -> void:
		reputation += 2
		messages.append("Intel: %s stash rotates through %s. Rival prices ~$32, quality C." % [f.get("name", "Faction"), f.get("territory", "town")])
		toast("Intel gained. Rep +2. Check phone messages.")
		_holding_menu()})
	buttons.append({"text": "Ransom demand $%d via phone" % ransom, "fn": func() -> void:
		var chance := 0.55 + (0.2 if f.get("rep", 0) > 0 else 0.0)
		if rng.randf() < chance:
			cash += ransom
			if not f.is_empty(): f.rep -= 8
			toast("%s pays $%d ransom. Captive released at drop-off." % [f.get("name", "Faction"), ransom])
			_release_captive()
		else:
			if not f.is_empty(): f.rep -= 18
			heat = minf(100.0, heat + 20.0)
			toast("They refuse and threaten retaliation. Heat up, captive still yours.")
		_refresh_all_ui(); _holding_menu()})
	buttons.append({"text": "Release (mercy: faction rep +10, your rep +2)", "fn": func() -> void:
		if not f.is_empty(): f.rep += 10
		reputation += 2
		toast("Released. Word of mercy travels.")
		_release_captive()
		_refresh_all_ui(); close_menu()})
	buttons.append({"text": "Recruit / turn them (dealer stock +10, faction rep -10)", "fn": func() -> void:
		if not dealer.recruited:
			dealer.recruited = true
			toast("They'll work for you now. Dealer recruited.")
		dealer.stock = int(dealer.stock) + 10
		dealer.product = dealer.product if dealer.product != "" else "Palmetto Purple"
		if not f.is_empty(): f.rep -= 10
		_release_captive()
		_refresh_all_ui(); close_menu()})
	buttons.append({"text": "Kill (off-screen; major hostility + investigation)", "fn": func() -> void:
		if not f.is_empty(): f.rep -= 45
		investigation = minf(100.0, investigation + 35.0)
		heat = minf(100.0, heat + 30.0)
		reputation = maxi(0, reputation - 4)
		if captive.has("ref"):
			captive.ref.dead = true
			captive.ref.node.visible = false
		captive = {}
		toast("Done. The town feels colder. Detective Marlowe is asking questions.")
		_refresh_all_ui(); close_menu()})
	show_menu("Captive: " + captive.name, "Faction: %s. Held for %d min. Longer holds raise heat/risk of rescue." % [
		f.get("name", "none"), int(captive.hold_t / 60.0)], buttons)

func _release_captive() -> void:
	if captive.has("ref") and is_instance_valid(captive.ref.node):
		captive.ref.unconscious = 0.0
		captive.ref.node.rotation.x = 0.0
		captive.ref.node.position.y = 0.0
		captive.ref.node.global_position = Vector3(-300, 0, 260)
	captive = {}

# Carry interaction: checked in interact scan via unconscious NPC proximity (menu button on rival/customer)
func _try_carry_nearest() -> bool:
	var all_npcs: Array = []
	all_npcs.append_array(rival_dealers); all_npcs.append_array(customers); all_npcs.append_array(peds)
	for n in all_npcs:
		if n.get("unconscious", 0.0) > 0.0 and n.node.global_position.distance_to(player.global_position) < 3.6:
			if carrying.is_empty():
				carrying = {"ref": n}
				if not n.has("name"): n.name = "Unconscious Local"
				toast("Carrying %s. Slow, no sprint/fire. Take them to a holding chair." % n.name)
			else:
				carrying = {}
				toast("Body set down. Discovery = heat.")
			return true
	return false

# ---------------------------------------------------------------- save / load
func _save_game() -> void:
	if player == null:
		return
	var pot_data := []
	for p in pots:
		pot_data.append({"strain": p.strain, "growth": p.growth, "moisture": p.moisture, "n": p.n, "p": p.p,
			"k": p.k, "ph": p.ph, "health": p.health, "quality": p.quality, "maturity": p.maturity})
	var cust_data := []
	for c in customers:
		cust_data.append({"name": c.name, "unlocked": c.unlocked})
	var stock_data := {}
	for b in businesses:
		stock_data[b.id] = b.stock
	var faction_rep := {}
	for fid in factions.keys():
		faction_rep[fid] = factions[fid].rep
	var data := {
		"cash": cash, "bank": bank, "reputation": reputation, "heat": heat, "wanted": wanted,
		"day": day, "time_hours": time_hours, "stamina": stamina, "max_stamina": max_stamina,
		"seeds": seeds, "ingredients": ingredients, "items": items, "batches": batches,
		"bagged": bagged, "orders": orders, "messages": messages.slice(maxi(0, messages.size() - 30)),
		"owned": owned, "wash_pool": wash_pool, "legit_pool": legit_pool, "dealer": dealer,
		"upgrades": upgrades, "env": env, "dry_env": dry_env, "selected_seed": selected_seed,
		"chips": chips, "gym_level": gym_level, "boat_owned": boat_owned, "plane_owned": plane_owned,
		"health": health, "armour": armour, "current_weapon": current_weapon, "weapons": weapons,
		"attachments": attachments, "syringe_charges": syringe_charges, "investigation": investigation,
		"pots": pot_data, "customers": cust_data, "stock": stock_data, "faction_rep": faction_rep,
		"wildlife": _wildlife_save_data(), "ui_settings": ui_settings, "hud_layout": hud_layout,
		"owned_equipment": owned_equipment, "equip_room": equip_room, "breaker_tripped": breaker_tripped,
		"player_pos": [player.global_position.x, player.global_position.y, player.global_position.z],
		"yaw": yaw, "order_seq": order_seq, "mission": mission,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()
		_save_indicator()

func _load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	cash = int(d.get("cash", cash)); bank = int(d.get("bank", 0))
	_last_cash_seen = cash
	reputation = int(d.get("reputation", 0)); heat = float(d.get("heat", 0.0))
	wanted = int(d.get("wanted", 0)); day = int(d.get("day", 1))
	time_hours = float(d.get("time_hours", 8.0)); stamina = float(d.get("stamina", 100.0))
	max_stamina = float(d.get("max_stamina", 100.0))
	seeds = d.get("seeds", seeds); ingredients = d.get("ingredients", ingredients)
	items = d.get("items", items); batches = d.get("batches", [])
	bagged = d.get("bagged", {}); orders = d.get("orders", [])
	messages = d.get("messages", messages)
	owned = d.get("owned", {}); wash_pool = d.get("wash_pool", {}); legit_pool = d.get("legit_pool", {})
	dealer = d.get("dealer", dealer); upgrades = d.get("upgrades", upgrades)
	env = d.get("env", env); dry_env = d.get("dry_env", dry_env)
	selected_seed = str(d.get("selected_seed", selected_seed))
	chips = int(d.get("chips", 0)); gym_level = int(d.get("gym_level", 0))
	boat_owned = bool(d.get("boat_owned", false)); plane_owned = bool(d.get("plane_owned", false))
	health = float(d.get("health", 100.0)); armour = float(d.get("armour", 0.0))
	current_weapon = str(d.get("current_weapon", "Fists"))
	weapons = d.get("weapons", weapons); attachments = d.get("attachments", attachments)
	syringe_charges = int(d.get("syringe_charges", 0))
	investigation = float(d.get("investigation", 0.0))
	order_seq = int(d.get("order_seq", 0)); mission = d.get("mission", {})
	var pot_data: Array = d.get("pots", [])
	for i in range(mini(pot_data.size(), pots.size())):
		var pd: Dictionary = pot_data[i]
		for k in ["strain", "growth", "moisture", "n", "p", "k", "ph", "health", "quality", "maturity"]:
			if pd.has(k):
				pots[i][k] = pd[k]
		_update_plant_visual(pots[i])
	for cd in d.get("customers", []):
		var c := _customer_by_name(cd.name)
		if not c.is_empty():
			c.unlocked = bool(cd.unlocked)
	var stock_data: Dictionary = d.get("stock", {})
	for b in businesses:
		if stock_data.has(b.id):
			b.stock = stock_data[b.id]
	var faction_rep: Dictionary = d.get("faction_rep", {})
	for fid in faction_rep.keys():
		if factions.has(fid):
			factions[fid].rep = int(faction_rep[fid])
	var pp: Array = d.get("player_pos", [])
	if pp.size() == 3:
		player.global_position = Vector3(float(pp[0]), float(pp[1]), float(pp[2]))
		last_outside_pos = player.global_position
	yaw = float(d.get("yaw", 0.6))
	if d.has("ui_settings"):
		for k in d.ui_settings.keys():
			ui_settings[k] = d.ui_settings[k]
	if d.has("hud_layout"):
		var lay2: Dictionary = d.hud_layout
		for id2 in lay2.keys():
			if hud_layout.has(id2) and lay2[id2] is Array and lay2[id2].size() >= 4:
				hud_layout[id2] = [float(lay2[id2][0]), float(lay2[id2][1]), float(lay2[id2][2]), float(lay2[id2][3])]
	if d.has("owned_equipment"):
		owned_equipment = d.owned_equipment
	equip_room = str(d.get("equip_room", equip_room))
	breaker_tripped = bool(d.get("breaker_tripped", false))
	_refresh_equipment_visuals()
	_apply_ui_settings()
	_wildlife_load_data(d)
	_update_viewmodel()
	print("STANDARD_ISSUE_SAVE_LOADED day=", day, " cash=", cash)

# ---------------------------------------------------------------- headless autotest (dev verification)
func _autotest() -> void:
	print("AUTOTEST_BEGIN")
	_start_game()
	# enter motel, plant, grow fast
	_enter_door("motel_room")
	var p: Dictionary = pots[0]
	seeds["Palmetto Purple"] = 5
	items.soil = 5
	# simulate plant menu action directly
	seeds["Palmetto Purple"] = int(seeds["Palmetto Purple"]) - 1
	items.soil = int(items.soil) - 1
	p.strain = "Palmetto Purple"; p.growth = 0.01; p.health = 95.0; p.moisture = 55.0
	p.n = 70.0; p.p = 60.0; p.k = 60.0; p.ph = 6.4
	for i in range(260):
		if i % 40 == 0:
			p.moisture = 60.0; p.n = 65.0; p.p = 65.0; p.k = 65.0
			env.spectrum = "Flower" if p.growth > 0.55 else "Veg"
			env.light_hours = 12.0 if p.growth > 0.55 else 18.0
		_tick_plants()
	print("AUTOTEST plant growth=", p.growth, " health=", p.health, " quality=", p.quality)
	_harvest(p)
	print("AUTOTEST batches=", batches.size())
	if batches.size() > 0:
		batches[0].state = "drying"
		for i in range(160):
			_tick_batches()
			if batches[0].state == "cured":
				break
		print("AUTOTEST batch state=", batches[0].state, " moisture=", batches[0].moisture)
		items.baggies = 3
		_package_batch(0)
	print("AUTOTEST bagged=", bagged)
	# mixing + crafting
	ingredients["Banana"] = 2
	batches.append({"name": "Sunshine Haze", "qty": 3, "quality": 80.0, "moisture": 11.0, "state": "cured",
		"timer": 0.0, "effects": [], "value": 55.0, "family": "flower", "shelf": 9999.0})
	_mix_batch(batches.size() - 1, "Banana")
	items.flour = 2; items.cocoa = 2; items.sugar = 2
	_craft(RECIPES.kitchen[0], "kitchen", "motel_room")
	print("AUTOTEST after craft bagged keys=", bagged.keys())
	# shop buy
	cash = 1000
	var grow_shop := _business_by_id("grow")
	_buy_item(grow_shop, "soil", 5)
	print("AUTOTEST cash after shop=", cash, " soil=", items.get("soil", 0))
	# order + deliver
	_maybe_new_order()
	for o in orders:
		if o.state == "offered":
			o.state = "accepted"
			if not bagged.has(o.product):
				_add_bagged(o.product, int(o.qty), 80.0, 40.0, [], "flower")
			_deliver_order(o, _customer_by_name(o.customer))
			break
	print("AUTOTEST cash after delivery=", cash, " rep=", reputation)
	# weapons
	weapons["Pistol"] = {"owned": true, "ammo": 36, "mag": 12, "condition": 100.0}
	current_weapon = "Pistol"
	_update_viewmodel()
	player.global_position = Vector3(-260, 1.2, 180)
	yaw = 0.0; pitch = 0.0
	_fire_weapon()
	print("AUTOTEST fired, mag=", weapons.Pistol.mag, " heat=", heat)
	# syringe + carry + holding
	syringe_charges = 2
	sneaking = true
	var rival: Dictionary = rival_dealers[0]
	player.global_position = rival.node.global_position + Vector3(1.5, 0.5, 0)
	_syringe_takedown("rival", rival.faction)
	print("AUTOTEST rival unconscious=", rival.get("unconscious", 0.0))
	_try_carry_nearest()
	print("AUTOTEST carrying=", not carrying.is_empty())
	# casino / gym / front / realty smoke
	chips = 100
	cash = 6000
	_realty_menu()
	close_menu()
	_autotest_wildlife()
	await _autotest_interiors()
	_autotest_sprint()
	await _autotest_traffic_loot()
	# v0.2.1 HUD: layout bounds, preset, editor drag data, layout save/load
	_apply_hud_preset("CoD-style")
	print("AUTOTEST hud inside viewport=", _hud_buttons_inside_viewport(), " buttons=", hud_buttons.size())
	hud_layout.fire = [0.8, 0.7, 1.25, 0.8]
	_apply_hud_layout()
	_save_hud_layout_file()
	hud_layout = _hud_default_layout()
	_load_hud_layout_file()
	print("AUTOTEST hud layout roundtrip fire=", hud_layout.fire, " inside=", _hud_buttons_inside_viewport())
	_apply_hud_preset("Minimal")
	print("AUTOTEST hud minimal inside=", _hud_buttons_inside_viewport(), " labels=", ui_settings.hud_labels)
	_apply_hud_preset("Left-handed")
	print("AUTOTEST hud left-handed inside=", _hud_buttons_inside_viewport(), " joy_x=", hud_layout.joystick[0])
	_apply_hud_preset("CoD-style")
	_open_hud_editor()
	_hud_editor_pick((hud_buttons.fire as Control).position + (hud_buttons.fire as Control).size * 0.5)
	_hud_editor_move(Vector2(900, 480), get_viewport().get_visible_rect().size)
	print("AUTOTEST hud editor selected=", hud_selected, " fire=", hud_layout.fire)
	_close_hud_editor(true)
	_apply_hud_preset("CoD-style")
	print("AUTOTEST_HUD_OK inside=", _hud_buttons_inside_viewport())
	# save/load roundtrip
	_save_game()
	var cash_before := cash
	cash = 1
	_load_game()
	print("AUTOTEST save roundtrip cash ", cash_before, " -> ", cash)
	# phone tabs
	_toggle_phone()
	for t in ["Messages", "Map", "Products", "Money", "Science"]:
		phone_tab = t
		_refresh_phone()
	_toggle_phone()
	_autotest_back_and_map()
	_autotest_responsive()
	_autotest_animal_collision()
	_autotest_equipment()
	_autotest_audio()
	print("AUTOTEST_OK counts=", counts)
	get_tree().quit()


func _autotest_responsive() -> void:
	# v0.3.2: panels inside viewport + start centred at many aspects/UI scales.
	# Simulated visible-rect sizes: stretch=canvas_items/expand, base 1280x720,
	# so visible width = 720*aspect, divided by UI content_scale_factor.
	var aspects := [2400.0/1080.0, 2340.0/1080.0, 1920.0/1080.0, 2560.0/1080.0, 1280.0/720.0]
	var panels := [start_panel, pause_panel, phone_panel, menu_panel]
	for p in panels:
		p.visible = true
	for aspect in aspects:
		for ui_scale in [0.75, 1.0, 1.35]:
			var vp: Vector2 = Vector2(720.0 * aspect, 720.0) / ui_scale
			_fit_responsive_panels(vp)
			for p in panels:
				var r := Rect2(p.position, p.size)
				assert(r.position.x >= 0.0 and r.position.y >= 0.0, "panel off top-left %s %s" % [vp, r])
				assert(r.end.x <= vp.x + 1.0 and r.end.y <= vp.y + 1.0, "panel clipped %s %s" % [vp, r])
			var sc := start_panel.position.x + start_panel.size.x * 0.5
			assert(absf(sc - vp.x * 0.5) <= vp.x * 0.02, "start not centred %s cx=%f" % [vp, sc])
			# v0.3.3 header regression: wide, short, top-left, clear of compass
			var hr := Rect2(hud_status_box.position, hud_status_box.size)
			assert(hr.size.x > 200.0, "header collapsed %s %s" % [vp, hr])
			assert(hr.size.y > 60.0 and hr.size.y < 160.0, "header height insane %s %s" % [vp, hr])
			assert(hr.position.x >= 0.0 and hr.position.y >= 0.0 and hr.end.x <= vp.x * 0.34 + 24.0,
				"header overlaps compass %s %s" % [vp, hr])
			for l in [hud_cash, hud_time, hud_heat]:
				assert(l.autowrap_mode == TextServer.AUTOWRAP_OFF, "header label autowraps")
			assert(hr.size.x - 24.0 > 200.0, "header text column narrow %s" % hr)
	# HUD hidden behind start screen, visible in game
	for p in panels:
		p.visible = false
	_show_start()
	_refresh_hud_visibility()
	assert(not joy_base.visible and not minimap.visible, "HUD bleed-through on start screen")
	start_panel.visible = false
	_start_game()
	_refresh_hud_visibility()
	assert(joy_base.visible and minimap.visible, "HUD missing in game")
	_fit_responsive_panels()
	print("AUTOTEST_RESPONSIVE_OK aspects=5 scales=3 panels=", panels.size(),
		" mins start=", start_panel.get_combined_minimum_size(),
		" phone=", phone_panel.get_combined_minimum_size(),
		" menu=", menu_panel.get_combined_minimum_size(),
		" pause=", pause_panel.get_combined_minimum_size())

func _autotest_animal_collision() -> void:
	# v0.3.3: ground animal steered at the motel building must never enter it.
	# Motel solid box: centre (-330,330), 40x18 footprint.
	_start_game()
	var dog: Dictionary = {}
	for a in animals:
		if a.species == "dog" and not a.pet:
			dog = a
			break
	assert(not dog.is_empty())
	var saved := {"pos": dog.node.global_position, "home": dog.home, "target": dog.target,
		"timer": dog.timer, "bond": dog.bond}
	dog.bond = 90.0  # no fleeing
	dog.home = _free_ground_pos(Vector3(-290, 0, 388), 0.72)
	dog.node.global_position = Vector3(-330, 0, 356)  # south of motel, heading north into it
	dog.target = Vector3(-330, 0, 300)                # straight through the building
	dog.timer = 999.0
	player.global_position = Vector3(-300, 2, 380)
	var entered := false
	var min_z := 999.0
	for i in range(600):  # 10 simulated seconds at 60fps
		_update_wildlife(1.0 / 60.0)
		var p: Vector3 = dog.node.global_position
		min_z = minf(min_z, p.z)
		if absf(p.x + 330.0) < 20.0 and absf(p.z - 330.0) < 9.0:
			entered = true
	assert(not entered, "dog entered motel footprint, pos=%s" % dog.node.global_position)
	assert(_blocked_at(Vector3(-330, 0, 330), 0.7), "motel centre should register blocked")
	assert(not _blocked_at(Vector3(-330, 0, 356), 0.7), "motel forecourt should be free")
	# spawn safety: no ground/hop animal home inside an obstacle
	for a in animals:
		if SPECIES[a.species].move in ["ground", "hop"] and not a.pet:
			assert(not _blocked_at(a.home, 0.5), "animal spawned in building: %s %s" % [a.species, a.home])
	# pet follow through a door: player teleports inside, pet rejoins inside
	dog.pet = true
	dog.pet_name = "Testdog"
	dog.command = "follow"
	if not pets.has(dog):
		pets.append(dog)
	player.global_position = room_interiors.motel_room.spawn
	_update_pet(dog, 0.016, 999.0)
	assert(dog.node.global_position.x > 1500.0, "pet did not follow through door")
	dog.pet = false
	pets.erase(dog)
	# bird above roofline is exempt; swimmer stays in water
	assert(not _blocked_at(Vector3(-330, 20, 330), 0.5, 20.0), "bird over roof blocked")
	assert(_in_water_area(Vector3(420, 0, 0)) and not _in_water_area(Vector3(-330, 0, 356)))
	# restore
	dog.node.global_position = saved.pos
	dog.home = saved.home
	dog.target = saved.target
	dog.timer = saved.timer
	dog.bond = saved.bond
	player.global_position = Vector3(-330, 2, 366)
	print("AUTOTEST_ANIMAL_COLLISION_OK obstacles=", obstacles.size(), " dog_min_z=", snappedf(min_z, 0.1),
		" dog_end=", dog.node.global_position)

func _autotest_back_and_map() -> void:
	# v0.3.1: close button + universal Back stack + interactive map
	_start_game()
	# phone close button (the actual button signal Ian taps)
	_open_phone("Messages")
	assert(phone_panel.visible)
	phone_close_btn.pressed.emit()
	assert(not phone_panel.visible)
	# phone opened from start/pause Settings (started=false) must still close
	started = false
	phone_tab = "Settings"; phone_panel.visible = true; _refresh_phone()
	phone_close_btn.pressed.emit()
	assert(not phone_panel.visible)
	started = true
	# Back: phone app -> phone home -> closed
	_open_phone("Map")
	_handle_back()
	assert(phone_panel.visible and phone_tab == "Messages")
	_handle_back()
	assert(not phone_panel.visible)
	# Back: shop/menu -> closed
	show_menu("Test Shop", "x", [])
	_handle_back()
	assert(not menu_panel.visible)
	# Back: pause -> resume; in-world -> pause; pause -> resume
	paused_game = true; pause_panel.visible = true
	_handle_back()
	assert(not paused_game and not pause_panel.visible)
	_handle_back()
	assert(paused_game and pause_panel.visible)
	_handle_back()
	assert(not paused_game)
	# Back: minigames cancel (lockpick / timing / fishing)
	items.lockpick = 3
	_start_lockpick({"kind": "safe", "difficulty": 1, "title": "Test Safe"})
	assert(lockpick.active)
	_handle_back()
	assert(not lockpick.active and not lock_panel.visible)
	timing.active = true; timing_panel.visible = true
	_handle_back()
	assert(not timing.active and not timing_panel.visible)
	fishing.active = true; fish_panel.visible = true
	_handle_back()
	assert(not fishing.active and not fish_panel.visible)
	# Back: HUD editor discards
	_open_hud_editor()
	assert(hud_editing)
	_handle_back()
	assert(not hud_editing)
	# Back on start screen: confirm-quit menu, Back again dismisses it
	started = false; start_panel.visible = true
	_handle_back()
	assert(menu_panel.visible)
	_handle_back()
	assert(not menu_panel.visible)
	started = true; start_panel.visible = false
	# interactive map: open, pan, zoom, tap marker, waypoint set/clear, back out
	_open_full_map()
	assert(phone_panel.visible and phone_tab == "Map")
	var c0 := map_center
	map_center += Vector2(120, -80); _clamp_map_center()
	assert(map_center != c0)
	var s0 := map_scale
	map_scale = clampf(map_scale * 1.6, 0.25, 6.0)
	assert(map_scale > s0)
	var biz: Dictionary = businesses[0]
	_map_tap(Vector2(biz.pos.x, biz.pos.z))
	assert(not map_selected.is_empty() and map_selected.name == biz.name)
	_map_set_waypoint()
	assert(waypoint_active and waypoint_name == biz.name and has_objective)
	_map_clear_waypoint()
	assert(not waypoint_active)
	_map_tap(Vector2(435, 435))  # river corner, no markers
	assert(map_selected.kind == "ground")
	_handle_back()
	assert(phone_panel.visible and phone_tab == "Messages")
	_handle_back()
	assert(not phone_panel.visible)
	print("AUTOTEST_BACK_MAP_OK close=ok back_stack=ok map=ok")

# ---------------------------------------------------------------- weather & seasons
var weather := "Clear"
var weather_timer := 240.0
var forecast := "Clear"
var wind_speed := 2.0
var rain_particles: GPUParticles3D
var lightning_timer := 0.0
var disguise_timer := 0.0
var storm_event := ""        # "", "hurricane_warning", "hurricane", "tornado"
var storm_timer := 0.0
var funnel: Node3D
var flood_plane: MeshInstance3D
const WEATHERS := ["Clear", "Cloudy", "Rain", "Thunderstorm", "Fog", "Heatwave", "Cold Snap"]

func _season() -> String:
	# Start 1 June (wet/hurricane season), advance through Florida calendar
	var doy := (151 + day - 1) % 365
	if doy >= 152 and doy <= 334:
		return "Wet/Hurricane Season"
	if doy >= 335 or doy <= 59:
		return "Dry Season (cold snaps)"
	return "Dry Season"

func _date_text() -> String:
	var months := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	var doy := (151 + day - 1) % 365
	var month_days := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	var m := 0
	while doy >= month_days[m]:
		doy -= month_days[m]
		m += 1
	return "%s %d (%s)" % [months[m], doy + 1, _season()]

func _ensure_rain() -> void:
	if rain_particles:
		return
	rain_particles = GPUParticles3D.new()
	rain_particles.amount = 700
	rain_particles.lifetime = 0.9
	rain_particles.visibility_aabb = AABB(Vector3(-35, -5, -35), Vector3(70, 45, 70))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.15, -1, 0)
	pm.spread = 4.0
	pm.initial_velocity_min = 22.0
	pm.initial_velocity_max = 30.0
	pm.gravity = Vector3(0, -18, 0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(32, 1, 32)
	rain_particles.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.035, 0.55)
	var qm := StandardMaterial3D.new()
	qm.albedo_color = Color(0.65, 0.8, 1.0, 0.55)
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = qm
	rain_particles.draw_pass_1 = quad
	rain_particles.emitting = false
	add_child(rain_particles)
	# (v0.2: gators/crocs are real animals now - see wildlife section)

func _weather_tick(delta: float) -> void:
	_ensure_rain()
	if disguise_timer > 0.0:
		disguise_timer -= delta
	weather_timer -= delta
	if weather_timer <= 0.0:
		weather_timer = rng.randf_range(180.0, 420.0)
		weather = forecast
		# next forecast weighted by season
		var pool := ["Clear", "Clear", "Cloudy", "Rain", "Fog"]
		if _season().begins_with("Wet"):
			pool = ["Clear", "Cloudy", "Rain", "Rain", "Thunderstorm", "Thunderstorm", "Heatwave"]
		else:
			pool = ["Clear", "Clear", "Clear", "Cloudy", "Cold Snap", "Fog", "Rain"]
		forecast = pool[rng.randi() % pool.size()]
		messages.append("Palmetto Weather: now %s, tomorrow %s. %s" % [weather, forecast, _season()])
		toast("Weather: %s (forecast %s)" % [weather, forecast])
		# rare storm events in hurricane season
		if storm_event == "" and _season().begins_with("Wet") and rng.randf() < 0.10:
			storm_event = "hurricane_warning"
			storm_timer = 300.0
			messages.append("HURRICANE WARNING: Category 2 approaching Palmetto Flats. Stock up, board up, prices rising.")
			toast("HURRICANE WARNING - landfall in ~5 min. Prep now!")
		elif storm_event == "" and weather == "Thunderstorm" and rng.randf() < 0.12:
			storm_event = "tornado"
			storm_timer = 120.0
			_spawn_tornado()
			toast("TORNADO WARNING! Sirens - get indoors!")
	# visuals + effects
	var raining := weather in ["Rain", "Thunderstorm"] or storm_event == "hurricane"
	rain_particles.emitting = raining and player.global_position.x < 1500.0
	rain_particles.global_position = player.global_position + Vector3(0, 26, 0)
	world_env.environment.fog_density = 0.006 if weather == "Fog" else (0.0032 if raining else 0.0016)
	wind_speed = 2.0
	match weather:
		"Rain": wind_speed = 6.0
		"Thunderstorm": wind_speed = 12.0
		"Heatwave": wind_speed = 1.0
	if storm_event == "hurricane":
		wind_speed = 34.0
	# lightning
	if weather == "Thunderstorm" or storm_event == "hurricane":
		lightning_timer -= delta
		if lightning_timer <= 0.0:
			lightning_timer = rng.randf_range(2.5, 8.0)
			world_env.environment.ambient_light_energy = 2.2
			toast("Lightning crackles over Palmetto Flats.")
			if vehicle == "boat" and rng.randf() < 0.25:
				_damage_player(12.0, "Lightning near-miss")
	# gameplay effects (per-second-ish via delta scaling)
	if weather == "Heatwave":
		stamina = maxf(0.0, stamina - delta * 1.6)
	if raining:
		heat = maxf(0.0, heat - delta * 0.35)  # police visibility down
	# storm event progression
	if storm_event != "":
		storm_timer -= delta
		if storm_event == "hurricane_warning" and storm_timer <= 0.0:
			storm_event = "hurricane"
			storm_timer = 240.0
			weather = "Thunderstorm"
			if flood_plane == null:
				flood_plane = box(self, Vector3(0, 0.32, 300), Vector3(900, 0.12, 320), "water")
			flood_plane.visible = true
			messages.append("HURRICANE LANDFALL: flooding south districts, power flickering, businesses closed.")
			toast("HURRICANE LANDFALL! Flooding, outages - shelter or boat.")
		elif storm_event == "hurricane":
			if rng.randf() < delta * 0.02 and player.global_position.x < 1500.0:
				_damage_player(6.0, "Flying debris")
			if storm_timer <= 0.0:
				storm_event = ""
				if flood_plane: flood_plane.visible = false
				weather = "Cloudy"
				messages.append("Hurricane passed. Cleanup jobs around town, supply prices spiking for a day.")
				toast("Storm passed. Cleanup + price surges.")
				cash += 0
		elif storm_event == "tornado":
			if funnel and is_instance_valid(funnel):
				funnel.global_position += Vector3(sin(Time.get_ticks_msec() * 0.0004) * 9.0, 0, 6.0) * delta
				if funnel.global_position.distance_to(player.global_position) < 16.0 and player.global_position.x < 1500.0:
					_damage_player(18.0 * delta * 3.0, "Tornado debris")
			if storm_timer <= 0.0:
				storm_event = ""
				if funnel and is_instance_valid(funnel):
					funnel.queue_free()
				funnel = null
				toast("Tornado dissipated. Damage reports coming in.")

func _spawn_tornado() -> void:
	funnel = Node3D.new()
	funnel.position = Vector3(rng.randf_range(-250, 250), 0, rng.randf_range(-350, -150))
	add_child(funnel)
	for i in range(9):
		var r := 2.5 + i * 2.6
		cyl(funnel, Vector3(sin(i * 1.3) * 1.6, 3.0 + i * 5.2, cos(i * 1.3) * 1.6), Vector3(r, 5.6, r), "grey")
	label3d(funnel, Vector3(0, 52, 0), "TORNADO", 120, Color(1, 0.5, 0.4), true)

func _board_car(motorcycle := false) -> void:
	close_menu()
	vehicle = "car"
	vehicle_speed = 0.0
	player.global_position = Vector3(250, 1.2, 82)
	yaw = 0.0
	if vehicle_node: vehicle_node.queue_free()
	vehicle_node = Node3D.new()
	add_child(vehicle_node)
	if motorcycle:
		box(vehicle_node, Vector3(0, 0.55, 0), Vector3(0.5, 0.7, 2.4), "red")
		ball(vehicle_node, Vector3(0, 0.4, -1.1), Vector3(0.8, 0.8, 0.8), "black")
		ball(vehicle_node, Vector3(0, 0.4, 1.1), Vector3(0.8, 0.8, 0.8), "black")
	else:
		box(vehicle_node, Vector3(0, 0.75, 0), Vector3(2.0, 0.9, 4.6), "blue")
		box(vehicle_node, Vector3(0, 1.45, -0.2), Vector3(1.8, 0.8, 2.4), "glass")
		for sx in [-0.85, 0.85]:
			for sz in [-1.5, 1.5]:
				var wheel := cyl(vehicle_node, Vector3(sx, 0.4, sz), Vector3(0.75, 0.3, 0.75), "black")
				wheel.rotation.z = PI / 2.0
	toast("Driving. Joystick/W-S throttle, A/D steer, Interact to park.")


func _screenshot() -> void:
	_start_game()
	player.global_position = Vector3(-330, 2.0, 366)
	yaw = 0.15
	pitch = -0.08
	await get_tree().create_timer(2.5).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png(OS.get_user_data_dir() + "/screenshot.png")
	print("SCREENSHOT_SAVED ", OS.get_user_data_dir() + "/screenshot.png")
	get_tree().quit()

# ================================================================ v0.2 WILDLIFE / SWAMP / WATERCRAFT / THEFT / HOTELS
# Animals, pets, hunting/cooking, boat fishing, Palmetto Swamp + airboats,
# jetskis, vehicle hijacking/chop shop, hotels & motels. Abstract game
# actions only; comedy tone, minimal gore. Ian's direction Dec 27, 2026.
var animals := []            # dicts, see _spawn_animal
var animal_seq := 0
var pets := []               # references into animals (pet=true)
var fish_cooler := []        # {species, kg, value}
var fish_records := {}       # species -> {count, biggest}
var wild_records := {"caught": 0, "hunted": 0, "tamed": 0, "stolen": 0, "races_won": 0, "stunt_best": 0}
var rod_tier := 0            # 0 none 1 basic 2 pro 3 deep-sea
var bait_kind := "bait"
var fishing := {"active": false, "phase": "", "timer": 0.0, "progress": 0.0, "tension": 0.0, "fish": {}, "zone": "", "from": ""}
var fish_panel: PanelContainer
var fish_label: Label
var fish_bar: ProgressBar
var fish_btn: Button
var bobber: MeshInstance3D
var timing := {"active": false, "kind": "", "value": 0.0, "dir": 1.0, "hits": 0, "need": 3, "target": {}}
var timing_panel: PanelContainer
var timing_label: Label
var timing_bar: ProgressBar
var timing_btn: Button
var airboat_owned := false
var jetski_owned := false
var jetski_tier := 0         # 1 basic 2 sport 3 racing
var water_fuel := 100.0
var airboat_up := {"engine": false, "muffler": false, "cargo": false, "cage": false}
var jetski_up := {"engine": false, "hull": false, "storage": false}
var life_vest := false
var parked_vehicle := {}     # {type, node, pos} after fall-off / step-off on water
var stealables := []         # vehicle entities (parked + ambient driven)
var current_vehicle_ent := {}  # entity being driven if stolen/rented entity
var hotwire_skill := 0
var marine_patrol: Dictionary = {}
var race := {"active": false, "kind": "", "buoys": [], "idx": 0, "time": 0.0, "best": 0.0, "stunt": 0.0, "air_t": 0.0}
var buoy_nodes := []
var hotels := []             # {id,name,pos,kind,rate,weekly,clerk,interior,buy_price,income,wash}
var lodging := {"hotel": "", "nights": 0, "alias": false, "strikes": 0, "stash_cash": 0, "stash_items": {}}
var swamp_water_y := 0.12
var fireflies := []
var guard_warn_t := 0.0
var mud_stuck := 0.0
var vehicle_vel := Vector3.ZERO
var vehicle_air_y := 0.0
var vehicle_air_vel := 0.0
var intro_wildlife_done := false

const PET_NAMES := ["Bay", "Biscuit", "Pickles", "Gatorbait", "Sunshine", "Noodle", "Captain", "Beans", "Mango", "Pepper", "Swampy", "Domino"]
# species: hp, speed, scale, body mat, accent mat, tameable, protected, aggressive dmg,
# move: ground|fly|swim|wall|hop, flee radius, meat/hide/feather/scale/trophy yields, active: day|night|dawn_dusk|always
const SPECIES := {
	"shark": {"label": "Bull Shark", "hp": 220.0, "speed": 6.5, "scale": 1.6, "mat": "grey", "accent": "white", "tame": false, "protected": false, "dmg": 22.0, "move": "swim", "flee": 0.0, "meat": 6, "hide": 1, "feather": 0, "scale_y": 0, "trophy": 1, "active": "always"},
	"gull": {"label": "Seagull", "hp": 18.0, "speed": 9.0, "scale": 0.55, "mat": "white", "accent": "grey", "tame": true, "protected": false, "dmg": 0.0, "move": "fly", "flee": 9.0, "meat": 1, "hide": 0, "feather": 2, "scale_y": 0, "trophy": 0, "active": "day"},
	"pelican": {"label": "Pelican", "hp": 30.0, "speed": 8.0, "scale": 0.9, "mat": "cream", "accent": "orange", "tame": false, "protected": false, "dmg": 0.0, "move": "fly", "flee": 12.0, "meat": 2, "hide": 0, "feather": 3, "scale_y": 0, "trophy": 0, "active": "day"},
	"egret": {"label": "Great Egret", "hp": 24.0, "speed": 7.0, "scale": 0.8, "mat": "white", "accent": "yellow", "tame": false, "protected": true, "dmg": 0.0, "move": "fly", "flee": 14.0, "meat": 1, "hide": 0, "feather": 4, "scale_y": 0, "trophy": 0, "active": "day"},
	"crow": {"label": "Crow", "hp": 16.0, "speed": 10.0, "scale": 0.5, "mat": "black", "accent": "darkgrey", "tame": true, "protected": false, "dmg": 0.0, "move": "fly", "flee": 8.0, "meat": 1, "hide": 0, "feather": 2, "scale_y": 0, "trophy": 0, "active": "day"},
	"owl": {"label": "Barred Owl", "hp": 22.0, "speed": 8.5, "scale": 0.6, "mat": "brown", "accent": "cream", "tame": false, "protected": true, "dmg": 0.0, "move": "fly", "flee": 10.0, "meat": 1, "hide": 0, "feather": 3, "scale_y": 0, "trophy": 0, "active": "night"},
	"anole": {"label": "Anole Lizard", "hp": 6.0, "speed": 3.5, "scale": 0.28, "mat": "leaf2", "accent": "pink", "tame": true, "protected": false, "dmg": 0.0, "move": "wall", "flee": 4.0, "meat": 0, "hide": 0, "feather": 0, "scale_y": 1, "trophy": 0, "active": "day"},
	"iguana": {"label": "Iguana", "hp": 45.0, "speed": 4.5, "scale": 0.8, "mat": "green", "accent": "leaf", "tame": true, "protected": false, "dmg": 3.0, "move": "ground", "flee": 8.0, "meat": 2, "hide": 1, "feather": 0, "scale_y": 2, "trophy": 0, "active": "day"},
	"gecko": {"label": "Gecko", "hp": 5.0, "speed": 3.0, "scale": 0.24, "mat": "cream", "accent": "pink", "tame": true, "protected": false, "dmg": 0.0, "move": "wall", "flee": 3.5, "meat": 0, "hide": 0, "feather": 0, "scale_y": 1, "trophy": 0, "active": "night"},
	"gator": {"label": "Alligator", "hp": 180.0, "speed": 5.5, "scale": 1.25, "mat": "leaf", "accent": "leaf2", "tame": false, "protected": false, "dmg": 18.0, "move": "swim", "flee": 0.0, "meat": 5, "hide": 2, "feather": 0, "scale_y": 2, "trophy": 1, "active": "always"},
	"croc": {"label": "American Crocodile", "hp": 240.0, "speed": 6.5, "scale": 1.45, "mat": "grey", "accent": "darkgrey", "tame": false, "protected": true, "dmg": 26.0, "move": "swim", "flee": 0.0, "meat": 6, "hide": 3, "feather": 0, "scale_y": 3, "trophy": 1, "active": "always"},
	"dog": {"label": "Stray Dog", "hp": 60.0, "speed": 6.0, "scale": 0.85, "mat": "brown", "accent": "cream", "tame": true, "protected": false, "dmg": 5.0, "move": "ground", "flee": 6.0, "meat": 2, "hide": 1, "feather": 0, "scale_y": 0, "trophy": 0, "active": "always"},
	"cat": {"label": "Alley Cat", "hp": 30.0, "speed": 6.5, "scale": 0.55, "mat": "orange", "accent": "cream", "tame": true, "protected": false, "dmg": 2.0, "move": "ground", "flee": 9.0, "meat": 1, "hide": 1, "feather": 0, "scale_y": 0, "trophy": 0, "active": "always"},
	"raccoon": {"label": "Raccoon", "hp": 35.0, "speed": 5.0, "scale": 0.6, "mat": "grey", "accent": "black", "tame": true, "protected": false, "dmg": 4.0, "move": "ground", "flee": 8.0, "meat": 2, "hide": 2, "feather": 0, "scale_y": 0, "trophy": 0, "active": "night"},
	"opossum": {"label": "Opossum", "hp": 28.0, "speed": 3.5, "scale": 0.6, "mat": "grey", "accent": "pink", "tame": false, "protected": false, "dmg": 2.0, "move": "ground", "flee": 7.0, "meat": 2, "hide": 1, "feather": 0, "scale_y": 0, "trophy": 0, "active": "night"},
	"squirrel": {"label": "Squirrel", "hp": 12.0, "speed": 7.0, "scale": 0.4, "mat": "brown", "accent": "cream", "tame": false, "protected": false, "dmg": 0.0, "move": "hop", "flee": 8.0, "meat": 1, "hide": 1, "feather": 0, "scale_y": 0, "trophy": 0, "active": "day"},
	"rabbit": {"label": "Marsh Rabbit", "hp": 16.0, "speed": 8.0, "scale": 0.5, "mat": "brown", "accent": "cream", "tame": true, "protected": false, "dmg": 0.0, "move": "hop", "flee": 11.0, "meat": 2, "hide": 1, "feather": 0, "scale_y": 0, "trophy": 0, "active": "dawn_dusk"},
	"deer": {"label": "White-tailed Deer", "hp": 110.0, "speed": 10.0, "scale": 1.25, "mat": "brown", "accent": "cream", "tame": false, "protected": false, "dmg": 8.0, "move": "ground", "flee": 20.0, "meat": 7, "hide": 2, "feather": 0, "scale_y": 0, "trophy": 1, "active": "dawn_dusk"},
	"panther": {"label": "Florida Panther", "hp": 200.0, "speed": 11.0, "scale": 1.15, "mat": "orange", "accent": "cream", "tame": false, "protected": true, "dmg": 30.0, "move": "ground", "flee": 0.0, "meat": 5, "hide": 3, "feather": 0, "scale_y": 0, "trophy": 1, "active": "dawn_dusk"},
	"frog": {"label": "Bullfrog", "hp": 8.0, "speed": 3.0, "scale": 0.35, "mat": "green", "accent": "yellow", "tame": false, "protected": false, "dmg": 0.0, "move": "hop", "flee": 5.0, "meat": 1, "hide": 0, "feather": 0, "scale_y": 1, "trophy": 0, "active": "always"},
	"cottonmouth": {"label": "Cottonmouth", "hp": 30.0, "speed": 3.2, "scale": 0.7, "mat": "darkgrey", "accent": "brown", "tame": false, "protected": false, "dmg": 14.0, "move": "ground", "flee": 3.0, "meat": 1, "hide": 1, "feather": 0, "scale_y": 2, "trophy": 0, "active": "always"},
	"watersnake": {"label": "Water Snake", "hp": 18.0, "speed": 3.6, "scale": 0.6, "mat": "leaf", "accent": "yellow", "tame": false, "protected": false, "dmg": 0.0, "move": "ground", "flee": 6.0, "meat": 1, "hide": 1, "feather": 0, "scale_y": 2, "trophy": 0, "active": "always"},
	"turtle": {"label": "River Turtle", "hp": 40.0, "speed": 1.2, "scale": 0.7, "mat": "leaf", "accent": "brown", "tame": true, "protected": false, "dmg": 1.0, "move": "ground", "flee": 2.0, "meat": 2, "hide": 1, "feather": 0, "scale_y": 2, "trophy": 0, "active": "day"},
}
# fish: zones, kg range, $/kg, bait pref, time pref (any/dawn/day/dusk/night), rarity weight
const FISH := [
	{"name": "Bluegill", "zones": ["pond", "swamp", "river"], "kg": [0.2, 0.9], "price": 14, "bait": "bait", "time": "day", "w": 10},
	{"name": "Largemouth Bass", "zones": ["pond", "river", "swamp"], "kg": [0.8, 4.5], "price": 22, "bait": "bait_lure", "time": "dawn", "w": 8},
	{"name": "Channel Catfish", "zones": ["river", "swamp", "dock"], "kg": [1.0, 7.0], "price": 16, "bait": "bait", "time": "night", "w": 8},
	{"name": "Mullet", "zones": ["dock", "river", "open"], "kg": [0.5, 2.0], "price": 12, "bait": "bait", "time": "day", "w": 9},
	{"name": "Redfish", "zones": ["dock", "open", "river"], "kg": [1.5, 6.0], "price": 30, "bait": "bait_shrimp", "time": "dusk", "w": 6},
	{"name": "Speckled Trout", "zones": ["open", "dock", "isla"], "kg": [0.7, 3.2], "price": 28, "bait": "bait_shrimp", "time": "dawn", "w": 6},
	{"name": "Snook", "zones": ["dock", "open", "isla"], "kg": [2.0, 8.0], "price": 38, "bait": "bait_live", "time": "night", "w": 4},
	{"name": "Tarpon", "zones": ["open", "isla"], "kg": [8.0, 45.0], "price": 20, "bait": "bait_live", "time": "dawn", "w": 2},
	{"name": "Mahi-Mahi", "zones": ["open", "isla"], "kg": [3.0, 14.0], "price": 34, "bait": "bait_lure", "time": "day", "w": 3},
	{"name": "Gar", "zones": ["swamp"], "kg": [1.0, 5.0], "price": 10, "bait": "bait_live", "time": "any", "w": 6},
	{"name": "Bowfin", "zones": ["swamp", "pond"], "kg": [0.8, 3.5], "price": 11, "bait": "bait", "time": "dusk", "w": 6},
	{"name": "Peacock Bass", "zones": ["pond", "isla"], "kg": [1.0, 4.0], "price": 26, "bait": "bait_lure", "time": "day", "w": 3},
]
func _in_swamp(p: Vector3) -> bool:
	return p.x > 285.0 and p.x < 398.0 and p.z < -165.0 and p.z > -460.0
func _is_night() -> bool:
	return time_hours >= 19.5 or time_hours < 6.0
func _time_band() -> String:
	if time_hours >= 5.5 and time_hours < 8.5: return "dawn"
	if time_hours >= 17.0 and time_hours < 20.0: return "dusk"
	if _is_night(): return "night"
	return "day"
func _species_active(a: Dictionary) -> bool:
	if a.pet: return true
	match SPECIES[a.species].active:
		"day": return not _is_night()
		"night": return _is_night()
		"dawn_dusk": return _time_band() in ["dawn", "dusk"] or _is_night()
	return true

func _build_wildlife() -> void:
	_mat("murk", Color(0.16, 0.32, 0.22), 0.05); _mat("mud", Color(0.32, 0.24, 0.16))
	_mat("moss", Color(0.45, 0.55, 0.4)); _mat("lily", Color(0.2, 0.55, 0.3))
	_mat("firefly", Color(1, 0.95, 0.45), 2.0); _mat("fan", Color(0.25, 0.25, 0.28))
	_mat("neon_pink", Color(1, 0.35, 0.75), 1.2); _mat("neon_teal", Color(0.25, 0.95, 0.9), 1.2)
	_build_swamp()
	_build_hotels()
	_build_chop_and_shack()
	_spawn_all_animals()
	_spawn_stealables()
	_build_wildlife_ui()
	# campfires: park, marina beach, swamp camp, Isla Verde beach
	for cp in [Vector3(230, 0, -240), Vector3(382, 0, 120), Vector3(322, 0, -300), Vector3(-60, 0, 1380), Vector3(-300, 0, 395)]:
		_campfire(cp)
	# fishing spots: dock, pond shore, river bank, swamp bank, Isla shore
	add_interact(Vector3(392, 1, 42), 4.0, "fish_spot", {"zone": "dock"})
	add_interact(Vector3(238, 1, -292), 4.0, "fish_spot", {"zone": "pond"})
	add_interact(Vector3(386, 1, -80), 4.0, "fish_spot", {"zone": "river"})
	add_interact(Vector3(330, 1, -262), 4.0, "fish_spot", {"zone": "swamp"})
	add_interact(Vector3(120, 1, 1360), 5.0, "fish_spot", {"zone": "isla"})
	# jetski wake ramps + race buoys (river course)
	for rp in [Vector3(432, 0.2, -60), Vector3(438, 0.2, 190), Vector3(425, 0.2, 330)]:
		var ramp := box(self, rp, Vector3(7, 0.5, 10), "orange")
		ramp.rotation.x = -0.32
		label3d(self, rp + Vector3(0, 3.4, 0), "WAKE RAMP", 56, Color(1, 0.8, 0.4), true)
	counts["animals"] = animals.size()
	counts["hotels"] = hotels.size()

func _campfire(pos: Vector3) -> void:
	var n := Node3D.new(); n.position = pos; add_child(n)
	for i in range(7):
		var a := i * TAU / 7.0
		ball(n, Vector3(cos(a) * 1.1, 0.25, sin(a) * 1.1), Vector3(0.55, 0.45, 0.55), "grey")
	for i in range(3):
		var log := cyl(n, Vector3(0, 0.3, 0), Vector3(0.32, 1.7, 0.32), "trunk")
		log.rotation.z = PI / 2.0; log.rotation.y = i * 1.05
	var flame := ball(n, Vector3(0, 0.95, 0), Vector3(0.8, 1.3, 0.8), "orange")
	flame.material_override = _mat("flame", Color(1, 0.55, 0.15), 1.6)
	label3d(n, Vector3(0, 2.6, 0), "CAMPFIRE - COOK", 54, Color(1, 0.8, 0.5), true)
	box(n, Vector3(2.2, 0.35, 0), Vector3(2.6, 0.7, 0.8), "wood", true)
	add_interact(pos + Vector3(0, 1, 0), 3.6, "campfire")

func _build_swamp() -> void:
	var w := Node3D.new(); w.name = "PalmettoSwamp"; add_child(w)
	_mark_static(w, 96.0)
	# murky shallow sheet + deeper channels + mud banks (NE river edge, east of park pond)
	box(w, Vector3(342, 0.06, -312), Vector3(116, 0.12, 296), "murk")
	for cz in [-420.0, -350.0, -280.0, -215.0]:
		box(w, Vector3(345, 0.1, cz), Vector3(120, 0.1, 13), "water")
	box(w, Vector3(322, 0.1, -312), Vector3(11, 0.1, 296), "water")
	for i in range(26):
		var mx := rng.randf_range(292, 392); var mz := rng.randf_range(-452, -172)
		cyl(w, Vector3(mx, 0.12, mz), Vector3(rng.randf_range(7, 18), 0.22, rng.randf_range(6, 14)), "mud")
	# cypress trees with knees + Spanish moss
	for i in range(46):
		var tx := rng.randf_range(292, 394); var tz := rng.randf_range(-455, -170)
		var trunk := cyl(w, Vector3(tx, 4.2, tz), Vector3(1.15, 8.4, 1.15), "trunk", true)
		trunk.rotation.z = rng.randf_range(-0.05, 0.05)
		ball(w, Vector3(tx, 9.6, tz), Vector3(6.4, 3.6, 6.4), "leaf")
		ball(w, Vector3(tx + 1.8, 8.4, tz + 1.0), Vector3(4.2, 2.8, 4.2), "moss")
		for k in range(4):
			var a := rng.randf() * TAU
			cyl(w, Vector3(tx + cos(a) * 2.4, 0.55, tz + sin(a) * 2.4), Vector3(0.42, 1.1, 0.42), "trunk")
		for k in range(3):
			box(w, Vector3(tx + rng.randf_range(-2.6, 2.6), 6.6, tz + rng.randf_range(-2.6, 2.6)),
				Vector3(0.35, rng.randf_range(2.4, 4.2), 0.35), "moss")
		counts.trees += 1
	# lily pads, logs, hidden stash camp
	for i in range(60):
		cyl(w, Vector3(rng.randf_range(298, 392), 0.16, rng.randf_range(-450, -175)),
			Vector3(rng.randf_range(1.2, 2.6), 0.08, rng.randf_range(1.2, 2.6)), "lily")
	for i in range(12):
		var log := cyl(w, Vector3(rng.randf_range(300, 390), 0.35, rng.randf_range(-445, -180)),
			Vector3(0.8, rng.randf_range(5, 9), 0.8), "trunk")
		log.rotation.z = PI / 2.0; log.rotation.y = rng.randf() * TAU
	label3d(w, Vector3(300, 11, -185), "PALMETTO SWAMP", 130, Color(0.65, 1, 0.7))
	label3d(w, Vector3(352, 6, -392), "hidden camp ->", 60, Color(1, 0.9, 0.6), true)
	box(w, Vector3(366, 0.8, -398), Vector3(3.4, 1.6, 2.4), "darkgrey", true)
	add_interact(Vector3(366, 1, -395), 3.6, "swamp_stash")
	# fireflies (night points, animated in update)
	for i in range(36):
		var f := ball(w, Vector3(rng.randf_range(295, 392), rng.randf_range(0.8, 3.2), rng.randf_range(-450, -175)),
			Vector3(0.22, 0.22, 0.22), "firefly")
		fireflies.append({"node": f, "home": f.position, "phase": rng.randf() * TAU})

func _hotel_building(id: String, name: String, pos: Vector3, kind: String, rate: int, clerk: String,
		color: String, h: float, buy_price: int, income: int, wash: int) -> void:
	var w := Node3D.new(); w.position = pos; add_child(w)
	box(w, Vector3(0, h / 2.0, 0), Vector3(40, h, 28), color, true)
	box(w, Vector3(0, h + 0.6, 0), Vector3(42, 1.2, 30), "darkgrey")
	for floor_i in range(int(h / 4.0)):
		for i in range(7):
			box(w, Vector3(-16.5 + i * 5.5, 3.0 + floor_i * 4.0, 14.08), Vector3(3.0, 2.6, 0.15),
				"glass" if (i + floor_i) % 3 != 0 else "lamp")
	box(w, Vector3(0, 2.6, 17.5), Vector3(18, 0.5, 7), "darkgrey")
	box(w, Vector3(0, 2.0, 14.15), Vector3(4.4, 4.0, 0.3), "brown")
	var sign := label3d(w, Vector3(0, h + 3.4, 13), name.to_upper(), 125,
		Color(1, 0.55, 0.85) if kind == "motel" else Color(0.6, 0.95, 1))
	sign.pixel_size = 0.021
	if kind != "motel":
		box(w, Vector3(27, 0.3, 8), Vector3(14, 0.6, 18), "water", true)  # pool
		label3d(w, Vector3(27, 3.2, 8), "POOL", 64, Color(0.6, 0.9, 1), true)
	box(w, Vector3(-27, 0.08, 12), Vector3(16, 0.1, 20), "road")  # parking
	add_interact(pos + Vector3(0, 1, 16.5), 4.0, "hotel_door", {"hotel": id})
	# interior: lobby + corridor + your room in one shell
	var o := _interior_origin()
	var r := _room_shell(o, 30.0, 20.0, 5.0, color if color != "white" else "cream",
		"carpet" if kind != "motel" else "floor")
	label3d(r, Vector3(0, 4.3, -9.4), name.to_upper() + " - LOBBY", 86, Color(1, 0.92, 0.55))
	box(r, Vector3(-8, 0.65, -6.5), Vector3(8, 1.3, 1.6), "wood", true)
	var clerk_node := _npc_body(r, Vector3(-8, 0, -8.2), "teal" if kind != "motel" else "yellow", "skin1")
	clerk_node.rotation.y = PI
	label3d(r, Vector3(-8, 2.95, -8.2), clerk, 62, Color.WHITE, true)
	add_interact(o + Vector3(-8, 1, -4.8), 3.6, "hotel_counter", {"hotel": id})
	# corridor doors + guests/tourists (premium customers flavour, sample-able peds)
	for i in range(5):
		box(r, Vector3(-12 + i * 6.0, 1.8, -9.7), Vector3(2.4, 3.6, 0.25), "brown")
		label3d(r, Vector3(-12 + i * 6.0, 3.9, -9.5), str(101 + i), 54, Color(1, 0.9, 0.6))
	for i in range(3):
		var gpos := o + Vector3(rng.randf_range(-10, 12), 0, rng.randf_range(-2, 5))
		var g := _npc_body(self, gpos, ["pink", "orange", "blue"][i], ["skin1", "skin2", "skin3"][i])
		label3d(g, Vector3(0, 2.85, 0), "Tourist", 56, Color(1, 0.9, 0.7), true)
		peds.append({"node": g, "target": gpos, "timer": 9999.0, "name": "Tourist", "tourist": true, "home": gpos})
	# your room corner: bed, stash safe, shower, TV, suite kitchenette
	box(r, Vector3(10.5, 0.5, 6.5), Vector3(3.6, 1.0, 5.6), "blue", true)
	box(r, Vector3(10.5, 1.05, 4.4), Vector3(3.0, 0.35, 1.3), "white")
	label3d(r, Vector3(10.5, 2.2, 6.5), "YOUR ROOM - BED", 58, Color.WHITE, true)
	add_interact(o + Vector3(10.5, 1, 6.5), 3.4, "hotel_bed", {"hotel": id})
	box(r, Vector3(5.5, 0.8, 8.6), Vector3(1.7, 1.6, 1.2), "darkgrey", true)
	label3d(r, Vector3(5.5, 2.1, 8.6), "STASH SAFE", 54, Color(0.8, 1, 0.8), true)
	add_interact(o + Vector3(5.5, 1, 7.4), 3.2, "hotel_stash", {"hotel": id})
	box(r, Vector3(13.6, 1.6, -6.0), Vector3(2.6, 3.2, 3.4), "glass", true)
	label3d(r, Vector3(13.6, 3.7, -6.0), "SHOWER", 54, Color(0.7, 0.95, 1), true)
	add_interact(o + Vector3(12.2, 1, -6.0), 3.2, "hotel_shower", {"hotel": id})
	box(r, Vector3(3, 1.7, 9.7), Vector3(4.4, 2.4, 0.25), "black")
	box(r, Vector3(3, 1.7, 9.55), Vector3(4.0, 2.0, 0.1), "glass")
	add_interact(o + Vector3(3, 1, 8.4), 3.2, "hotel_tv", {"hotel": id})
	if kind != "motel":
		box(r, Vector3(-12.5, 0.6, 7.5), Vector3(4.5, 1.2, 2), "white", true)
		label3d(r, Vector3(-12.5, 1.9, 7.5), "SUITE KITCHENETTE", 52, Color.WHITE, true)
		add_interact(o + Vector3(-12.5, 1, 5.9), 3.2, "craft", {"station": "kitchen", "room": "motel_room"})
		box(r, Vector3(0, 0.55, 2.5), Vector3(7, 1.1, 3), "purple", true)  # lounge/bar sofa
		label3d(r, Vector3(0, 2.0, 2.5), "LOUNGE / BAR", 56, Color(1, 0.8, 0.9), true)
	box(r, Vector3(0, 1.8, 9.7), Vector3(3.0, 3.6, 0.3), "brown")
	label3d(r, Vector3(0, 3.9, 9.3), "EXIT", 70, Color(0.6, 1, 0.6), false, PI)
	add_interact(o + Vector3(0, 1, 8.6), 3.4, "exit", {"business": id})
	hotels.append({"id": id, "name": name, "pos": pos, "kind": kind, "rate": rate,
		"weekly": int(rate * 6), "clerk": clerk, "interior": o + Vector3(0, 1, 7.0),
		"buy_price": buy_price, "income": income, "wash": wash})
	counts.buildings += 1

func _build_hotels() -> void:
	_hotel_building("palms_motel", "Palmetto Palms Motel", Vector3(-385, 0, 235), "motel", 45,
		"Night Clerk Lou", "yellow", 7.0, 8000, 220, 900)
	_hotel_building("grand", "The Palmetto Grand Hotel", Vector3(0, 0, -100), "hotel", 140,
		"Concierge Vivian", "cream", 21.0, 26000, 650, 2600)
	_hotel_building("riverside", "Riverside Palms Resort", Vector3(322, 0, -70), "resort", 190,
		"Host Marina Sol", "teal", 17.0, 34000, 820, 3200)

func _hotel_by_id(id: String) -> Dictionary:
	for h in hotels:
		if h.id == id: return h
	return {}

func _build_chop_and_shack() -> void:
	# Chop shop, industrial SE
	var pos := Vector3(330, 0, 420)
	var w := Node3D.new(); w.position = pos; add_child(w)
	box(w, Vector3(0, 5, 0), Vector3(38, 10, 28), "darkgrey", true)
	box(w, Vector3(0, 10.6, 0), Vector3(40, 1.2, 30), "black")
	box(w, Vector3(0, 3.2, 14.1), Vector3(16, 6.4, 0.3), "grey")
	label3d(w, Vector3(0, 12.6, 13), "NO QUESTIONS AUTO - CHOP SHOP", 105, Color(1, 0.75, 0.45))
	add_interact(pos + Vector3(0, 1, 16.5), 4.2, "chop_door")
	var o := _interior_origin()
	var r := _room_shell(o, 28.0, 20.0, 6.0, "grey")
	label3d(r, Vector3(0, 5.0, -9.4), "NO QUESTIONS AUTO", 90, Color(1, 0.85, 0.55))
	box(r, Vector3(-8, 0.65, -6.5), Vector3(7, 1.3, 1.6), "wood", true)
	var owner := _npc_body(r, Vector3(-8, 0, -8.2), "black", "skin2")
	owner.rotation.y = PI
	label3d(r, Vector3(-8, 2.95, -8.2), "Salvage Sam", 62, Color.WHITE, true)
	add_interact(o + Vector3(-8, 1, -4.8), 3.8, "chop_counter")
	_car(r, Vector3(6, 0, 2), "red", true)
	_car(r, Vector3(11, 0, -4), "blue", false)
	for i in range(5):
		cyl(r, Vector3(-11 + i * 2.0, 0.55, 7.5), Vector3(1.1, 0.55, 1.1), "black").rotation.z = PI / 2.0
	box(r, Vector3(0, 1.8, 9.7), Vector3(3.0, 3.6, 0.3), "brown")
	label3d(r, Vector3(0, 3.9, 9.3), "EXIT", 70, Color(0.6, 1, 0.6), false, PI)
	add_interact(o + Vector3(0, 1, 8.6), 3.4, "exit", {"business": "chop"})
	owned["chop_interior"] = false  # placeholder removed on save-clean below
	owned.erase("chop_interior")
	# stash interior spawn in a var via hotels-like list entry reuse: store in lodging-safe dict
	chop_interior_pos = o + Vector3(0, 1, 7.0)
	counts.buildings += 1
	# Swamp airboat shack/dock at swamp south edge
	var spos := Vector3(318, 0, -178)
	var s := Node3D.new(); s.position = spos; add_child(s)
	box(s, Vector3(0, 2.6, 0), Vector3(18, 5.2, 13), "wood", true)
	box(s, Vector3(0, 5.8, 0), Vector3(20, 1.0, 15), "leaf")
	box(s, Vector3(0, 1.8, 6.6), Vector3(3.0, 3.6, 0.3), "brown")
	label3d(s, Vector3(0, 8.2, 6), "GATOR GUS AIRBOAT TOURS", 105, Color(0.7, 1, 0.75))
	box(s, Vector3(16, 0.5, 2), Vector3(22, 0.5, 4.5), "wood", true)  # dock into swamp channel
	add_interact(spos + Vector3(0, 1, 8.6), 4.0, "shack_door")
	var so := _interior_origin()
	var sr := _room_shell(so, 20.0, 14.0, 4.6, "wood")
	label3d(sr, Vector3(0, 3.9, -6.6), "GATOR GUS AIRBOAT TOURS", 82, Color(0.7, 1, 0.75))
	box(sr, Vector3(0, 0.65, -4.6), Vector3(7, 1.3, 1.6), "wood", true)
	var gus := _npc_body(sr, Vector3(0, 0, -6.0), "green", "skin2", "green")
	gus.rotation.y = PI
	label3d(sr, Vector3(0, 2.95, -6.0), "Gator Gus", 62, Color.WHITE, true)
	add_interact(so + Vector3(0, 1, -3.2), 3.6, "shack_counter")
	label3d(sr, Vector3(-6, 2.6, 3), "Tours $90 - Rentals - Charters", 56, Color(1, 0.92, 0.6), true)
	box(sr, Vector3(0, 1.8, 6.6), Vector3(3.0, 3.6, 0.3), "brown")
	label3d(sr, Vector3(0, 3.9, 6.2), "EXIT", 70, Color(0.6, 1, 0.6))
	add_interact(so + Vector3(0, 1, 5.6), 3.4, "exit", {"business": "shack"})
	shack_interior_pos = so + Vector3(0, 1, 4.6)
	counts.buildings += 1

var chop_interior_pos := Vector3.ZERO
var shack_interior_pos := Vector3.ZERO

func _build_wildlife_ui() -> void:
	# fishing minigame panel (bottom-centre, big tap button)
	fish_panel = _panel(ui, Vector4(0.24, 0.52, 0.76, 0.97), Vector4.ZERO)
	var fv := VBoxContainer.new(); fv.add_theme_constant_override("separation", 8)
	fish_panel.add_child(fv)
	fish_label = _lbl(fv, "Fishing", 24, Color(0.75, 1, 0.9))
	fish_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fish_bar = ProgressBar.new(); fish_bar.min_value = 0; fish_bar.max_value = 100
	fish_bar.custom_minimum_size = Vector2(0, 26); fish_bar.show_percentage = false
	fv.add_child(fish_bar)
	fish_btn = _btn(fv, "CAST", 30); fish_btn.custom_minimum_size = Vector2(0, 78)
	fish_btn.pressed.connect(_fishing_tap)
	var frow := HBoxContainer.new(); fv.add_child(frow)
	var bait_b := _btn(frow, "Bait: Worms", 20); bait_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bait_b.pressed.connect(func() -> void:
		var kinds := ["bait", "bait_shrimp", "bait_lure", "bait_live"]
		bait_kind = kinds[(kinds.find(bait_kind) + 1) % kinds.size()]
		bait_b.text = "Bait: " + str(ITEMS[bait_kind].name) + " (x%d)" % int(items.get(bait_kind, 0))
		_fishing_refresh())
	var cut_b := _btn(frow, "Cut line / Quit", 20); cut_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cut_b.pressed.connect(func() -> void: _fishing_end("Line cut. The fish tells this story bigger every year."))
	fish_panel.visible = false
	# timing minigame panel (hotwire / lockpick / cooking)
	timing_panel = _panel(ui, Vector4(0.24, 0.55, 0.76, 0.95), Vector4.ZERO)
	var tv := VBoxContainer.new(); tv.add_theme_constant_override("separation", 8)
	timing_panel.add_child(tv)
	timing_label = _lbl(tv, "Timing", 24, Color(1, 0.92, 0.65))
	timing_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	timing_bar = ProgressBar.new(); timing_bar.min_value = 0; timing_bar.max_value = 100
	timing_bar.custom_minimum_size = Vector2(0, 30); timing_bar.show_percentage = false
	tv.add_child(timing_bar)
	timing_btn = _btn(tv, "TAP IN THE GREEN (40-60)", 27); timing_btn.custom_minimum_size = Vector2(0, 74)
	timing_btn.pressed.connect(_timing_tap)
	var tquit := _btn(tv, "Give up", 20)
	tquit.pressed.connect(func() -> void: timing.active = false; timing_panel.visible = false)
	timing_panel.visible = false
	# bobber
	_shared_meshes()
	bobber = MeshInstance3D.new(); bobber.mesh = _sphere_mesh
	bobber.material_override = _mat("bobber", Color(1, 0.3, 0.25), 0.6)
	bobber.scale = Vector3(0.35, 0.35, 0.35); bobber.visible = false
	add_child(bobber)

func _animal_model(species: String) -> Dictionary:
	var def: Dictionary = SPECIES[species]
	var n := Node3D.new()
	var s := float(def.scale)
	var parts := {}
	match def.move:
		"fly":
			ball(n, Vector3(0, 0, 0), Vector3(0.55, 0.5, 1.05) * s * 1.6, def.mat)
			ball(n, Vector3(0, 0.22 * s, -0.85 * s), Vector3(0.42, 0.42, 0.42) * s * 1.6, def.mat)
			var beak := box(n, Vector3(0, 0.18 * s, -1.25 * s), Vector3(0.16, 0.14, 0.62) * s * 1.6, def.accent)
			if species == "pelican":
				box(n, Vector3(0, -0.05 * s, -1.15 * s), Vector3(0.34, 0.3, 0.8) * s, "orange")
			var wl := box(n, Vector3(-0.85 * s, 0.18 * s, 0), Vector3(1.5, 0.08, 0.62) * s * 1.6, def.accent)
			var wr := box(n, Vector3(0.85 * s, 0.18 * s, 0), Vector3(1.5, 0.08, 0.62) * s * 1.6, def.accent)
			parts.wing_l = wl; parts.wing_r = wr
			box(n, Vector3(0, 0.05 * s, 0.85 * s), Vector3(0.5, 0.07, 0.6) * s * 1.6, def.accent)
			if species == "egret":
				cyl(n, Vector3(-0.14 * s, -0.75 * s, 0), Vector3(0.09, 1.1, 0.09), "black")
				cyl(n, Vector3(0.14 * s, -0.75 * s, 0), Vector3(0.09, 1.1, 0.09), "black")
			if species == "owl":
				ball(n, Vector3(-0.16 * s, 0.3 * s, -1.12 * s), Vector3(0.16, 0.16, 0.1), "yellow")
				ball(n, Vector3(0.16 * s, 0.3 * s, -1.12 * s), Vector3(0.16, 0.16, 0.1), "yellow")
		"swim":
			if species == "shark":
				ball(n, Vector3(0, -0.25, 0), Vector3(1.15, 1.0, 4.4) * s, def.mat)
				ball(n, Vector3(0, -0.55, -0.4), Vector3(0.95, 0.7, 3.4) * s, "white")
				var fin := box(n, Vector3(0, 0.75 * s, 0.5 * s), Vector3(0.14, 1.15, 0.95) * s, "darkgrey")
				fin.rotation.x = 0.35
				parts.fin = fin
				var tail := box(n, Vector3(0, 0.15, 2.55 * s), Vector3(0.14, 1.5, 0.85) * s, def.mat)
				parts.tail = tail
				box(n, Vector3(-0.95 * s, -0.45, -0.7 * s), Vector3(1.1, 0.12, 0.55) * s, def.mat).rotation.z = 0.4
				box(n, Vector3(0.95 * s, -0.45, -0.7 * s), Vector3(1.1, 0.12, 0.55) * s, def.mat).rotation.z = -0.4
			else:  # gator (broad snout) vs croc (longer, greyer, teeth)
				var snout_len := 1.5 if species == "croc" else 1.0
				var snout_w := 0.62 if species == "croc" else 0.95
				box(n, Vector3(0, 0.28, 0), Vector3(1.15, 0.55, 4.4) * s, def.mat)
				box(n, Vector3(0, 0.34, -2.55 * s), Vector3(snout_w, 0.42, snout_len) * s, def.accent)
				ball(n, Vector3(-0.3 * s, 0.68 * s, -2.15 * s), Vector3(0.24, 0.24, 0.24), "black")
				ball(n, Vector3(0.3 * s, 0.68 * s, -2.15 * s), Vector3(0.24, 0.24, 0.24), "black")
				for i in range(5):
					box(n, Vector3(0, 0.62 * s, (-1.6 + i * 0.85) * s), Vector3(0.5, 0.22, 0.4) * s, def.accent)
				if species == "croc":
					for i in range(4):
						box(n, Vector3((-0.28 + i * 0.19) * s, 0.1, -3.15 * s), Vector3(0.09, 0.22, 0.09), "white")
				var tail2 := box(n, Vector3(0, 0.22, 2.9 * s), Vector3(0.55, 0.35, 1.9) * s, def.mat)
				parts.tail = tail2
				for sx in [-0.72, 0.72]:
					for sz in [-1.5, 1.5]:
						box(n, Vector3(sx * s, 0.12, sz * s), Vector3(0.42, 0.3, 0.62) * s, def.mat)
		"wall":
			ball(n, Vector3(0, 0, 0), Vector3(0.42, 0.3, 1.15) * s * 2.0, def.mat)
			ball(n, Vector3(0, 0.05, -0.75 * s * 1.6), Vector3(0.34, 0.3, 0.42) * s * 2.0, def.mat)
			if species == "anole":
				ball(n, Vector3(0, -0.18, -0.72 * s * 1.6), Vector3(0.3, 0.36, 0.12), "pink")  # dewlap
			var tail3 := box(n, Vector3(0, 0, 0.95 * s * 1.6), Vector3(0.12, 0.1, 1.5) * s * 1.6, def.accent)
			parts.tail = tail3
			for sx in [-0.4, 0.4]:
				for sz in [-0.45, 0.45]:
					box(n, Vector3(sx * s * 1.6, -0.08, sz * s * 1.6), Vector3(0.34, 0.08, 0.12), def.accent)
		_:  # ground / hop quadrupeds, snakes, turtle, frog
			if species in ["cottonmouth", "watersnake"]:
				for i in range(6):
					ball(n, Vector3(sin(i * 1.15) * 0.32 * s, 0.18, (-1.3 + i * 0.52) * s),
						Vector3(0.42, 0.34, 0.62) * s * 1.5, def.mat if i % 2 == 0 else def.accent)
				ball(n, Vector3(0, 0.3, -1.65 * s), Vector3(0.5, 0.36, 0.62) * s * 1.4, def.mat)
				if species == "cottonmouth":
					ball(n, Vector3(0, 0.22, -1.95 * s), Vector3(0.4, 0.24, 0.3), "white")  # cotton mouth
			elif species == "turtle":
				ball(n, Vector3(0, 0.32, 0), Vector3(1.25, 0.62, 1.55) * s * 1.5, def.mat)
				ball(n, Vector3(0, 0.42, 0), Vector3(1.0, 0.5, 1.25) * s * 1.5, def.accent)
				ball(n, Vector3(0, 0.32, -1.05 * s * 1.4), Vector3(0.4, 0.36, 0.44), "leaf2")
				for sx in [-0.62, 0.62]:
					for sz in [-0.62, 0.62]:
						box(n, Vector3(sx * s * 1.4, 0.14, sz * s * 1.4), Vector3(0.4, 0.24, 0.4), "leaf2")
			elif species == "frog":
				ball(n, Vector3(0, 0.3, 0), Vector3(0.85, 0.62, 0.95) * s * 1.8, def.mat)
				ball(n, Vector3(-0.28, 0.72, -0.32), Vector3(0.3, 0.3, 0.3), "yellow")
				ball(n, Vector3(0.28, 0.72, -0.32), Vector3(0.3, 0.3, 0.3), "yellow")
				ball(n, Vector3(0, 0.18, -0.55), Vector3(0.62, 0.4, 0.3), "cream")
			else:
				var body_y := 0.72 * s
				ball(n, Vector3(0, body_y, 0), Vector3(0.78, 0.72, 1.45) * s * 1.35, def.mat)
				ball(n, Vector3(0, body_y + 0.34 * s, -1.02 * s), Vector3(0.58, 0.55, 0.62) * s * 1.35, def.mat)
				box(n, Vector3(0, body_y + 0.18 * s, -1.48 * s), Vector3(0.36, 0.3, 0.5) * s * 1.35, def.accent)
				# ears / antlers / mask / stripes by species
				if species in ["dog", "cat", "panther", "rabbit", "squirrel"]:
					var ear_h := 0.85 if species == "rabbit" else 0.42
					box(n, Vector3(-0.24 * s, body_y + (0.72 + ear_h * 0.4) * s, -0.95 * s), Vector3(0.16, ear_h, 0.1) * s * 1.35, def.accent)
					box(n, Vector3(0.24 * s, body_y + (0.72 + ear_h * 0.4) * s, -0.95 * s), Vector3(0.16, ear_h, 0.1) * s * 1.35, def.accent)
				if species == "raccoon":
					box(n, Vector3(0, body_y + 0.42 * s, -1.3 * s), Vector3(0.62, 0.26, 0.18) * s * 1.35, "black")
				if species == "deer":
					for sx in [-0.3, 0.3]:
						var ant := cyl(n, Vector3(sx * s, body_y + 1.15 * s, -0.95 * s), Vector3(0.09, 0.95, 0.09), "cream")
						ant.rotation.z = sx * 0.9
				if species == "iguana":
					for i in range(5):
						box(n, Vector3(0, body_y + 0.52 * s, (-0.7 + i * 0.38) * s), Vector3(0.1, 0.34, 0.16) * s, "orange")
				for sx in [-0.24, 0.24]:
					ball(n, Vector3(sx * s, body_y + 0.48 * s, -1.32 * s), Vector3(0.13, 0.15, 0.1), "black")
				ball(n, Vector3(0, body_y + 0.2 * s, -1.72 * s), Vector3(0.2, 0.16, 0.14), "black")
				if species in ["dog", "cat", "deer", "rabbit"]:
					box(n, Vector3(0, body_y + 0.02 * s, -0.78 * s), Vector3(0.62, 0.18, 0.3) * s, "red")
				var legs := []
				for sx in [-0.34, 0.34]:
					for sz in [-0.62, 0.62]:
						var leg := box(n, Vector3(sx * s * 1.3, 0.34 * s, sz * s * 1.3),
							Vector3(0.2, 0.72, 0.2) * s * 1.35, def.accent)
						legs.append(leg)
				parts.legs = legs
				var tail_len := 1.5 if species in ["cat", "panther", "squirrel", "raccoon", "opossum"] else 0.8
				var tail4 := box(n, Vector3(0, body_y + 0.25 * s, (0.95 + tail_len * 0.4) * s),
					Vector3(0.2, 0.2, tail_len) * s * 1.35, def.accent)
				tail4.rotation.x = -0.55 if species in ["squirrel", "cat"] else 0.25
				parts.tail = tail4
				if species == "raccoon":
					for i in range(3):
						box(n, Vector3(0, body_y + 0.32 * s, (1.15 + i * 0.4) * s), Vector3(0.26, 0.26, 0.18) * s, "black")
	return {"node": n, "parts": parts}

func _spawn_animal(species: String, home: Vector3, display_name := "") -> Dictionary:
	var def: Dictionary = SPECIES[species]
	if def.move in ["ground", "hop"]:
		home = _free_ground_pos(home, 0.55 * float(def.scale) + 0.25)  # never spawn inside a building
	var built := _animal_model(species)
	var node: Node3D = built.node
	node.position = home
	add_child(node)
	var label := label3d(node, Vector3(0, 1.9 * float(def.scale) + 0.7, 0),
		display_name if display_name != "" else def.label, 50,
		Color(1, 0.85, 0.6) if def.protected else Color(0.85, 1, 0.85), true)
	animal_seq += 1
	var a := {"id": animal_seq, "species": species, "name": display_name, "node": node, "parts": built.parts,
		"home": home, "target": home, "hp": float(def.hp), "max_hp": float(def.hp),
		"state": "wander", "timer": rng.randf_range(1, 5), "phase": rng.randf() * TAU,
		"bond": 0.0, "pet": false, "pet_name": "", "hunger": 80.0, "training": 0, "command": "follow",
		"dead": false, "harvested": false, "respawn_day": 0, "bite_t": 0.0, "label": label,
		"quality": rng.randf_range(55, 95), "fetch_t": 0.0, "unconscious": 0.0, "stuck_t": 0.0}
	animals.append(a)
	return a

func _spawn_all_animals() -> void:
	var R := func(x0: float, x1: float, z0: float, z1: float, y := 0.0) -> Vector3:
		return Vector3(rng.randf_range(x0, x1), y, rng.randf_range(z0, z1))
	# sharks: river mouth south, Isla Verde, open water east
	for p in [Vector3(445, 0.1, 430), Vector3(470, 0.1, -80), Vector3(90, 0.1, 1330), Vector3(-110, 0.1, 1620)]:
		_spawn_animal("shark", p)
	for i in range(10): _spawn_animal("gull", R.call(370, 425, -60, 160, rng.randf_range(4, 11)))
	for i in range(4): _spawn_animal("pelican", R.call(385, 435, -160, 260, rng.randf_range(5, 12)))
	for i in range(3): _spawn_animal("egret", R.call(240, 300, -340, -260, 1.2))
	for i in range(3): _spawn_animal("egret", R.call(300, 385, -420, -200, 1.2))
	for i in range(8): _spawn_animal("crow", R.call(-130, 130, -130, 130, rng.randf_range(5, 13)))
	for i in range(4): _spawn_animal("owl", R.call(180, 360, -430, -190, rng.randf_range(6, 11)))
	for i in range(12):
		var wall_pos: Vector3 = [Vector3(-313, 2.6, 339.6), Vector3(-250, 2.4, 264), Vector3(50, 2.4, 64),
			Vector3(-350, 2.4, 339.6), Vector3(-50, 2.4, 64), Vector3(355, 2.4, 74)][i % 6]
		_spawn_animal("anole", wall_pos + Vector3(rng.randf_range(-6, 6), rng.randf_range(-0.6, 0.9), 0))
	for i in range(6): _spawn_animal("iguana", R.call(210, 375, -420, -180))
	for i in range(8):
		_spawn_animal("gecko", Vector3(rng.randf_range(-4, 3) * 100 + 7.4, 3.4, rng.randf_range(-420, 420)))
	# gators (real now) + crocs dense in swamp, crocs brackish/Isla
	for p in [Vector3(408, 0.12, -140), Vector3(415, 0.12, 180), Vector3(270, 0.15, -285), Vector3(400, 0.12, 330),
			Vector3(340, 0.12, -350), Vector3(322, 0.12, -280), Vector3(368, 0.12, -220)]:
		_spawn_animal("gator", p)
	for p in [Vector3(352, 0.12, -405), Vector3(330, 0.12, -318), Vector3(430, 0.12, 395), Vector3(150, 0.12, 1355)]:
		_spawn_animal("croc", p)
	# furry friends; Bay the Belgian shepherd stray near motel (tasteful nod, optional)
	var bay := _spawn_animal("dog", Vector3(-318, 0, 362), "Bay (Belgian Shepherd?)")
	bay.bond = 35.0
	for i in range(5): _spawn_animal("dog", R.call(-420, 320, -380, 420))
	for i in range(7): _spawn_animal("cat", R.call(-400, 200, -300, 400))
	for i in range(6): _spawn_animal("raccoon", R.call(-400, 380, -430, 420))
	for i in range(4): _spawn_animal("opossum", R.call(180, 385, -440, -180))
	for i in range(8): _spawn_animal("squirrel", R.call(180, 370, -440, -170))
	for i in range(7): _spawn_animal("rabbit", R.call(-420, 370, -440, -160))
	for i in range(6): _spawn_animal("deer", R.call(190, 380, -450, -180))
	_spawn_animal("panther", Vector3(345, 0, -430))
	# swamp extras
	for i in range(8): _spawn_animal("frog", R.call(300, 390, -445, -180, 0.15))
	for i in range(4): _spawn_animal("cottonmouth", R.call(305, 385, -440, -190))
	for i in range(5): _spawn_animal("watersnake", R.call(300, 392, -445, -180))
	for i in range(6):
		_spawn_animal("turtle", Vector3(rng.randf_range(305, 390), 0.55, rng.randf_range(-440, -185)))
	for i in range(2): _spawn_animal("turtle", Vector3(258 + i * 22, 0.4, -288))

func _animal_by_id(id: int) -> Dictionary:
	for a in animals:
		if int(a.id) == id: return a
	return {}

func _update_wildlife(delta: float) -> void:
	for neon in neon_labels:
		if is_instance_valid(neon):
			neon.visible = _is_night() or time_hours > 17.5 or time_hours < 7.5
	if player == null:
		return
	_update_fishing(delta)
	_update_timing(delta)
	_update_lockpick(delta)
	_update_race(delta)
	_update_stealables(delta)
	_update_secrets_proximity(delta)
	var ppos := player.global_position
	var night := _is_night()
	# fireflies + swamp fog + water level by weather/flood
	for f in fireflies:
		f.node.visible = night and ppos.distance_to(f.node.global_position) < 160.0
		if f.node.visible:
			var t := Time.get_ticks_msec() * 0.001 + float(f.phase)
			f.node.global_position = f.home + Vector3(sin(t * 0.9) * 2.2, sin(t * 1.7) * 0.7, cos(t * 0.7) * 2.2)
	swamp_water_y = 0.12 + (0.35 if storm_event == "hurricane" else (0.15 if weather in ["Rain", "Thunderstorm"] else 0.0))
	if _in_swamp(ppos):
		world_env.environment.fog_density = maxf(world_env.environment.fog_density, 0.0075)
	# mud: slow + occasional stuck (wiggle = tap Jump / move)
	if mud_stuck > 0.0:
		mud_stuck -= delta
		if Input.is_physical_key_pressed(KEY_SPACE):
			mud_stuck = maxf(0.0, mud_stuck - delta * 2.5)
		if mud_stuck <= 0.0:
			toast("You wiggle free of the mud. Boots full of swamp.")
	elif vehicle == "" and _in_swamp(ppos) and rng.randf() < delta * 0.012:
		mud_stuck = rng.randf_range(2.5, 5.0)
		toast("STUCK IN MUD! Tap Jump repeatedly / wiggle the stick to free yourself!")
	# guard pet warnings
	guard_warn_t -= delta
	if guard_warn_t <= 0.0:
		for a in animals:
			if a.pet and a.command == "guard" and int(a.training) >= 2 and not a.dead:
				for cop in cops:
					if cop.state == "approach" and cop.node.global_position.distance_to(ppos) < 55.0:
						toast("%s growls low - police closing in!" % a.pet_name)
						guard_warn_t = 18.0
				for r in rival_dealers:
					if r.get("hostile", false) and r.node.global_position.distance_to(ppos) < 45.0:
						toast("%s alerts you - hostile rival nearby!" % a.pet_name)
						guard_warn_t = 18.0
						if int(a.training) >= 3 and rng.randf() < 0.5:
							r.hostile = false
							r.target = r.home
							toast("%s scares the rival off. Good dog/cat/raccoon." % a.pet_name)
	# animals
	for a in animals:
		var node: Node3D = a.node
		var dist := node.global_position.distance_to(ppos)
		var def: Dictionary = SPECIES[a.species]
		# distance culling (pets always visible)
		node.visible = a.pet or dist < (320.0 if def.move == "fly" else 230.0)
		if a.dead:
			continue
		if not node.visible and not a.pet:
			continue
		var active := _species_active(a)
		if not active and not a.pet:
			# roost / sleep at home, mostly still
			if def.move == "fly":
				node.global_position = node.global_position.lerp(a.home + Vector3(0, -2.5, 0), delta * 0.4)
			continue
		a.phase = float(a.phase) + delta * (6.0 if def.move == "fly" else 3.2)
		a.bite_t = maxf(0.0, float(a.bite_t) - delta)
		a.timer = float(a.timer) - delta
		# animation: flap / tail sway / leg shuffle / bob
		var parts: Dictionary = a.parts
		if parts.has("wing_l"):
			var flap := sin(float(a.phase) * 2.4) * 0.75
			parts.wing_l.rotation.z = flap
			parts.wing_r.rotation.z = -flap
		if parts.has("tail"):
			parts.tail.rotation.y = sin(float(a.phase) * 1.6) * 0.45
		if parts.has("legs"):
			var legs: Array = parts.legs
			for i in range(legs.size()):
				legs[i].rotation.x = sin(float(a.phase) * 2.0 + (i % 2) * PI) * 0.5
		if a.unconscious > 0.0:
			a.unconscious = float(a.unconscious) - delta
			continue
		# ---- behaviour target selection
		var speed := float(def.speed)
		var target: Vector3 = a.target
		var player_in_water := ppos.x > 392.0 or _in_swamp(ppos) or ppos.z > 1250.0
		if a.pet:
			_update_pet(a, delta, dist)
			continue
		# predators
		var predator: bool = a.species in ["shark", "gator", "croc", "panther", "cottonmouth"]
		if predator and dist < (46.0 if a.species == "shark" else 26.0) and float(a.hp) > float(a.max_hp) * 0.25:
			var interested := false
			if a.species == "shark":
				interested = player_in_water or vehicle in ["boat", "airboat", "jetski"]
				if vehicle == "jetski" and absf(vehicle_speed) > 10.0:
					interested = true
				if fish_cooler.size() > 3:
					interested = true  # bleeding fish in cooler
			elif a.species in ["gator", "croc"]:
				interested = dist < 20.0 and (player_in_water or vehicle in ["boat", "airboat", "jetski"] or _in_swamp(ppos))
			elif a.species == "panther":
				interested = dist < 34.0
			elif a.species == "cottonmouth":
				interested = dist < 4.5
			if interested:
				target = ppos
				speed *= 1.25
				if dist < (5.2 if a.species in ["shark", "gator", "croc"] else 2.6) and float(a.bite_t) <= 0.0:
					a.bite_t = 2.6
					if vehicle == "jetski" and a.species == "shark" and rng.randf() < 0.45:
						_jetski_fall("A shark bumps the jetski!")
					elif vehicle in ["boat", "airboat", "jetski"]:
						_damage_player(float(def.dmg) * 0.45, def.label + " bite (through the hull!)")
						toast("DEATH ROLL! The %s thrashes the %s!" % [def.label, vehicle])
						vehicle_speed *= 0.4
					else:
						_damage_player(float(def.dmg), def.label)
						if a.species in ["gator", "croc"]:
							toast("DEATH ROLL! Comedy gold, medical bills incoming.")
					# pets can be targeted
					for pet in pets:
						if pet.node.global_position.distance_to(node.global_position) < 6.0 and rng.randf() < 0.4:
							_damage_animal(pet, float(def.dmg) * 0.7, false)
			else:
				target = a.home + Vector3(sin(float(a.phase) * 0.14) * 26.0, 0, cos(float(a.phase) * 0.14) * 26.0)
		elif float(def.flee) > 0.0 and dist < float(def.flee) and a.bond < 60.0:
			# flee player (scatter)
			var away := (node.global_position - ppos)
			away.y = 0
			if away.length() < 0.1: away = Vector3(1, 0, 0)
			target = node.global_position + away.normalized() * 30.0
			if def.move == "fly":
				target.y = rng.randf_range(9, 17)
			speed *= 1.7
			a.timer = 2.0
		elif float(a.timer) <= 0.0:
			a.timer = rng.randf_range(3.0, 9.0)
			var radius := 42.0
			if def.move == "fly": radius = 75.0
			if def.move == "wall": radius = 5.0
			if a.species in ["deer", "panther"]: radius = 65.0
			target = a.home + Vector3(rng.randf_range(-radius, radius), 0, rng.randf_range(-radius, radius))
			if def.move == "fly":
				target.y = rng.randf_range(6, 16) if rng.randf() < 0.75 else rng.randf_range(1.2, 3.0)
			elif def.move == "wall":
				target.y = a.home.y + rng.randf_range(-0.8, 1.2)
				target.z = a.home.z
			elif def.move == "swim":
				target.y = 0.12
			if def.move in ["ground", "hop"]:
				target = _free_ground_pos(target, 0.55 * float(def.scale) + 0.25)
			a.target = target
		# ---- movement (v0.3.3: steer around buildings/props/vehicles/trees;
		# wall lizards climb deliberately, birds fly over roofs, swimmers stay wet)
		var to := target - node.global_position
		if def.move == "ground" or def.move == "hop":
			to.y = 0
		if to.length() > 0.6:
			var step := to.normalized() * speed * delta
			var radius := 0.55 * float(def.scale) + 0.25
			if def.move in ["ground", "hop"]:
				step = _steer_step(node.global_position, step, radius)
			elif def.move == "swim":
				step = _steer_step(node.global_position, step, radius, 0.0, true, a.home)
			elif def.move == "fly" and node.global_position.y < 14.0:
				# below roofline: avoid facades, or climb over them
				var flat_step := _steer_step(node.global_position, Vector3(step.x, 0, step.z),
					radius, node.global_position.y)
				if flat_step.length() < 0.0001:
					step = Vector3(0, speed * delta, 0)  # climb
				else:
					step = Vector3(flat_step.x, step.y, flat_step.z)
			# move == "wall": intentional wall climbing, no steering
			if def.move == "hop":
				var hop_y := absf(sin(float(a.phase) * 2.2)) * delta * 3.2
				node.global_position.y = maxf(0.0, node.global_position.y + hop_y - delta * 2.4)
				step.y = 0
			node.global_position += step
			if def.move in ["ground", "swim"]:
				node.global_position.y = 0.12 if def.move == "swim" else 0.0
			var flat := Vector3(step.x, 0, step.z)
			if flat.length() > 0.001:
				node.rotation.y = lerp_angle(node.rotation.y, atan2(-flat.x, -flat.z), delta * 5.0)
			elif def.move in ["ground", "hop", "swim"]:
				a.timer = minf(float(a.timer), 0.4)  # boxed in: pick a new target soon
		# bobbing for swimmers/flyers
		if def.move == "swim":
			node.position.y = 0.12 + sin(float(a.phase) * 1.3) * 0.08
		if a.species == "opossum" and dist < 5.0 and rng.randf() < delta * 0.5:
			node.rotation.z = PI  # plays dead
			toast("The opossum plays dead. Oscar-worthy.")
		elif a.species == "opossum":
			node.rotation.z = 0.0

func _update_pet(a: Dictionary, delta: float, dist: float) -> void:
	var node: Node3D = a.node
	if a.dead:
		return
	# hunger / health drift handled in tick; here movement + commands
	if float(a.fetch_t) > 0.0:
		a.fetch_t = float(a.fetch_t) - delta
		if float(a.fetch_t) <= 0.0:
			if rng.randf() < 0.55:
				var loot: String = ["valuable", "food", "bait"][rng.randi() % 3]
				items[loot] = int(items.get(loot, 0)) + 1
				toast("%s returns proudly with: %s!" % [a.pet_name, ITEMS[loot].name])
			else:
				toast("%s returns with a stick. A very good stick." % a.pet_name)
			_gain_skill("animals", 2)
	var def: Dictionary = SPECIES[a.species]
	var speed := float(def.speed) * 1.35
	var target := node.global_position
	match a.command:
		"stay":
			return
		"guard":
			target = player.global_position + Vector3(2.2, 0, 2.2)
		_:  # follow
			target = player.global_position + Vector3(-2.4, 0, 2.4)
	if vehicle in ["boat", "airboat", "jetski", "car"]:
		# pets ride along (small pets on jetski, all on boat/airboat/car)
		if vehicle == "jetski" and a.species not in ["cat", "raccoon", "crow", "gull", "anole", "gecko", "rabbit", "turtle"]:
			target = a.home
		else:
			node.global_position = player.global_position + Vector3(1.1, 0.7, 0.8)
			node.rotation.y = yaw
			return
	if player.global_position.x > 1500.0:
		node.global_position = player.global_position + Vector3(2.0, 0, 2.0)
		return
	if dist > 70.0:
		node.global_position = player.global_position + Vector3(3, 0, 3)
		return
	var to := target - node.global_position
	to.y = 0
	if to.length() > 2.6:
		var step := to.normalized() * speed * delta
		if def.move in ["ground", "hop", "swim"]:
			step = _steer_step(node.global_position, step, 0.55 * float(def.scale) + 0.25)
		if step.length() < 0.0001:
			# stuck behind a wall/fence: brief struggle, then rejoin the player
			# beside them (door transitions already teleport pets inside)
			a.stuck_t = float(a.get("stuck_t", 0.0)) + delta
			if float(a.stuck_t) > 2.5:
				a.stuck_t = 0.0
				node.global_position = _free_ground_pos(
					player.global_position + Vector3(2.2, 0, 2.2), 0.7)
		else:
			a.stuck_t = 0.0
			node.global_position += step
			node.rotation.y = lerp_angle(node.rotation.y, atan2(-step.x, -step.z), delta * 6.0)
	node.global_position.y = 0.9 if def.move == "fly" else 0.0
	if def.move == "fly":
		node.global_position.y = 2.2 + sin(float(a.phase) * 2.0) * 0.4

func _wildlife_tick_second() -> void:
	for a in animals:
		if a.pet and not a.dead:
			a.hunger = maxf(0.0, float(a.hunger) - 0.06)
			if float(a.hunger) <= 0.0:
				a.hp = maxf(5.0, float(a.hp) - 0.4)
				if rng.randf() < 0.05:
					toast("%s is hungry! Feed them (interact / phone Wildlife)." % a.pet_name)
			elif float(a.hunger) > 55.0 and float(a.hp) < float(a.max_hp):
				a.hp = minf(float(a.max_hp), float(a.hp) + 0.25)
	# stolen vehicle plate report + recognition
	if not current_vehicle_ent.is_empty() and current_vehicle_ent.get("stolen", false):
		var e: Dictionary = current_vehicle_ent
		if float(e.get("report_t", 0.0)) > 0.0:
			e.report_t = float(e.report_t) - 1.0
			if float(e.report_t) <= 0.0 and not e.get("reported", false):
				e.reported = true
				heat = minf(100.0, heat + 22.0)
				messages.append("Police scanner: stolen %s reported, plate %s. Patrols alerted." % [e.type, e.plate])
				toast("Owner reported the stolen %s (plate %s). Police will recognise it!" % [e.type, e.plate])
		if e.get("tracker", false) and rng.randf() < 0.02:
			heat = minf(100.0, heat + 4.0)
			toast("The premium tracker is pinging your location... chop shop can kill it.")
		for cop in cops:
			if cop.node.global_position.distance_to(player.global_position) < 34.0 and rng.randf() < 0.06:
				wanted = maxi(wanted, 1)
				cop.state = "approach"; cop.timer = 16.0
				toast("%s recognises the stolen %s!" % [cop.name, e.type])
	# marine patrol pursuit on water at high heat / life vest fine
	if vehicle in ["boat", "airboat", "jetski"] and (wanted >= 2 or heat > 65.0):
		if marine_patrol.is_empty():
			var node := _boat_prop(self, player.global_position + Vector3(-40, 0, -40), "cop")
			label3d(node, Vector3(0, 3.4, 0), "MARINE PATROL", 62, Color(0.65, 0.8, 1), true)
			marine_patrol = {"node": node, "timer": 60.0}
			toast("Marine patrol is pursuing you on the water!")
	if not marine_patrol.is_empty():
		marine_patrol.timer = float(marine_patrol.timer) - 1.0
		if vehicle not in ["boat", "airboat", "jetski"] or float(marine_patrol.timer) <= 0.0:
			marine_patrol.node.queue_free()
			marine_patrol = {}
	# robbery silent alarm / bank heist timers
	if float(robbery.get("alarm_t", 0.0)) > 0.0:
		robbery.alarm_t = float(robbery.alarm_t) - 1.0
		if float(robbery.alarm_t) <= 0.0:
			wanted = maxi(wanted, 2)
			heat = minf(100.0, heat + 30.0)
			for cop in cops:
				cop.state = "approach"; cop.timer = 25.0
			toast("Silent alarm tripped - police converging! GO GO GO.")
			robbery.alarm_t = 0.0
	if luck_timer > 0.0: luck_timer -= 1.0
	if hope_timer > 0.0: hope_timer -= 1.0

func _wildlife_new_day() -> void:
	# respawn populations, hotel nights, owned lodging income, heist cooldown
	for a in animals:
		if a.dead and not a.pet and day >= int(a.respawn_day):
			a.dead = false; a.harvested = false
			a.hp = a.max_hp; a.bond = 0.0
			a.node.visible = true
			a.node.rotation = Vector3.ZERO
			a.node.global_position = a.home
	if lodging.hotel != "" and int(lodging.nights) > 0:
		lodging.nights = int(lodging.nights) - 1
		if int(lodging.nights) <= 0:
			messages.append("Hotel: your room nights ran out. Renew at the desk or check out.")
	for h in hotels:
		if owned.get("hotel_" + h.id, false):
			legit_pool[h.id] = int(legit_pool.get(h.id, 0)) + int(h.income)
	if heist_cooldown > 0:
		heist_cooldown -= 1
	# hurricane aftermath debris in swamp (lootable flavour)
	if storm_event == "" and rng.randf() < 0.1:
		messages.append("Swamp report: storm debris washed up near the hidden camp. Worth a look.")

var skills := {"lockpick": 0, "safecrack": 0, "stealth": 0, "driving": 0, "fishing": 0, "animals": 0}
var robbery := {"alarm_t": 0.0, "last_place": ""}
var heist := {"cased": false, "crew": {}, "cameras_off": false, "vault_open": false, "looted": false}
var heist_cooldown := 0
var deposit := {"rented": false, "alias": false, "stash_cash": 0, "fee_day": 0}
var secrets_found := {}
var luck_timer := 0.0
var hope_timer := 0.0
var flipper_owned := false
var secret_points := []  # {id, pos, hint, title}
func _skill_level(name: String) -> int:
	return mini(10, int(sqrt(float(int(skills.get(name, 0))))))
func _gain_skill(name: String, xp: int) -> void:
	var before := _skill_level(name)
	skills[name] = int(skills.get(name, 0)) + xp
	var after := _skill_level(name)
	if after > before:
		toast("SKILL UP: %s level %d! (Phone > Skills)" % [name.capitalize(), after])

func _damage_animal(a: Dictionary, dmg: float, nonlethal: bool) -> void:
	if a.dead:
		return
	var def: Dictionary = SPECIES[a.species]
	if nonlethal:
		a.unconscious = 120.0
		a.node.rotation.z = PI / 2.0
		toast("%s is night-night (2 min). Harvest is off the table while it breathes - tame or leave." % def.label)
		return
	a.hp = float(a.hp) - dmg
	a.node.scale = Vector3(1.1, 0.92, 1.1)
	var tw := create_tween()
	tw.tween_property(a.node, "scale", Vector3.ONE, 0.18)
	if float(a.hp) <= 0.0:
		_kill_animal(a)
	else:
		toast("Hit %s - HP %d. It %s!" % [def.label, int(a.hp),
			"charges" if float(def.dmg) > 8.0 else "bolts"])
		a.target = a.node.global_position + Vector3(rng.randf_range(-40, 40), 6 if def.move == "fly" else 0, rng.randf_range(-40, 40))
		# nearby birds scatter when shot at
		for other in animals:
			if other != a and SPECIES[other.species].move == "fly" and other.node.global_position.distance_to(a.node.global_position) < 45.0:
				other.target = other.node.global_position + Vector3(rng.randf_range(-70, 70), 14, rng.randf_range(-70, 70))

func _kill_animal(a: Dictionary) -> void:
	var def: Dictionary = SPECIES[a.species]
	a.dead = true
	a.respawn_day = day + rng.randi_range(1, 3)
	a.node.rotation.z = PI / 2.0
	a.node.position.y = 0.35
	wild_records.hunted = int(wild_records.hunted) + 1
	_gain_skill("animals", 1)
	var witnessed := false
	for cop in cops:
		if cop.node.global_position.distance_to(player.global_position) < 55.0:
			witnessed = true
	for p in peds:
		if p.node.global_position.distance_to(player.global_position) < 32.0:
			witnessed = true
	var in_town := player.global_position.x < 285.0 and player.global_position.z < 460.0
	if a.pet:
		toast("%s is down! Vet at Sunshine Pharmacy can save them - hurry." % a.pet_name)
		a.dead = false
		a.hp = 1.0
		a.unconscious = 9999.0
		return
	if def.protected and witnessed:
		var fine := mini(cash, 350)
		cash -= fine
		heat = minf(100.0, heat + 35.0)
		wanted = maxi(wanted, 1)
		toast("PROTECTED SPECIES! Witnessed kill of %s - $%d fine, wanted!" % [def.label, fine])
	elif in_town and witnessed:
		heat = minf(100.0, heat + 18.0)
		toast("Hunting in town draws heat. Witnesses everywhere.")
	else:
		toast("%s down. Interact to harvest meat/hide/feathers/scales." % def.label)
	if a.species == "shark":
		toast("TROPHY SHARK! The marina will pay silly money for that jaw.")
	_refresh_all_ui()

func _harvest_animal(a: Dictionary) -> void:
	if not a.dead or a.harvested:
		return
	var def: Dictionary = SPECIES[a.species]
	a.harvested = true
	a.node.visible = false
	var q := float(a.quality) / 100.0
	var got := []
	var yields := {"raw_meat": int(def.meat), "hide": int(def.hide), "feathers": int(def.feather),
		"scales": int(def.scale_y), "trophy": int(def.trophy)}
	for key in yields.keys():
		var n := int(round(float(yields[key]) * (0.6 + q * 0.7)))
		if n > 0:
			items[key] = int(items.get(key, 0)) + n
			got.append("%s x%d" % [ITEMS[key].name, n])
	toast("Harvested %s (quality %s): %s" % [def.label, _grade(float(a.quality)),
		", ".join(got) if got.size() > 0 else "not much usable"])
	close_menu()
	_refresh_all_ui()

func _feed_options() -> Array:
	var opts := []
	for key in ["pet_food", "raw_meat", "cooked_meat", "food", "bait"]:
		if int(items.get(key, 0)) > 0:
			opts.append(key)
	if fish_cooler.size() > 0:
		opts.append("fish")
	return opts

func _consume_feed(key: String) -> bool:
	if key == "fish":
		if fish_cooler.is_empty(): return false
		fish_cooler.remove_at(0)
		return true
	if int(items.get(key, 0)) <= 0:
		return false
	items[key] = int(items[key]) - 1
	return true

func _animal_menu(a: Dictionary) -> void:
	var def: Dictionary = SPECIES[a.species]
	var buttons := []
	if a.dead and not a.harvested:
		buttons.append({"text": "Harvest (meat/hide/feathers/scales/trophy)", "fn": func() -> void: _harvest_animal(a)})
		show_menu(def.label + " (down)", "Quality %s. Protected species + witnesses = fines. Wilderness is quieter." % _grade(float(a.quality)), buttons)
		return
	if a.pet:
		_pet_menu(a)
		return
	var body := "Bond %d%%. %s\nHP %d/%d. %s" % [int(a.bond),
		"Tameable: feed repeatedly to build bond (max 3 pets)." if def.tame else "Not tameable. Admire, hunt, or back away slowly.",
		int(a.hp), int(a.max_hp),
		"PROTECTED SPECIES - witnessed kill = fine + wanted." if def.protected else ""]
	if a.name != "":
		body = a.name + "\n" + body
		if a.name.begins_with("Bay"):
			body += "\nA Belgian shepherd stray, ears like radar, eyes like she's judging your life choices. She'd make a hell of a partner."
		if a.name.begins_with("Prudence"):
			body += "\nA senior silver cat, permanently unimpressed. Feed her for luck."
		if a.name.begins_with("Raccoon King"):
			body += "\nHe wears a bottle-cap crown. He trades shiny things."
	for key in _feed_options():
		var k: String = key
		var label := "Feed: " + ("fresh fish from cooler" if k == "fish" else str(ITEMS[k].name))
		buttons.append({"text": label, "fn": func() -> void:
			if _consume_feed(k):
				var gain := 22.0 if k in ["pet_food", "cooked_meat", "fish"] else 14.0
				a.bond = minf(100.0, float(a.bond) + gain)
				a.hunger = minf(100.0, float(a.hunger) + 30.0)
				_gain_skill("animals", 2)
				toast("%s accepts the offering. Bond %d%%." % [def.label, int(a.bond)])
				if a.name.begins_with("Prudence"):
					luck_timer = 900.0
					_discover_secret("prudence", "Prudence the unimpressed silver cat")
					toast("Prudence allows it. LUCK buff: better fishing/loot for a while.")
				if a.name.begins_with("Raccoon King") and rng.randf() < 0.6:
					var loot: String = ["valuable", "lockpick", "bait_lure"][rng.randi() % 3]
					items[loot] = int(items.get(loot, 0)) + 1
					toast("The Raccoon King trades you: %s!" % ITEMS[loot].name)
					_discover_secret("raccoon_king", "The Raccoon King behind the diner")
				_refresh_all_ui()
				_animal_menu(a)
			else:
				toast("Nothing to feed with. Pet food: pharmacy/convenience. Meat/fish works too.")})
	if def.tame and float(a.bond) >= 100.0:
		if pets.size() >= 3:
			body += "\nYou already have 3 pets. Release one first (phone > Wildlife)."
		else:
			for pname in PET_NAMES:
				var pn: String = pname
				if a.name.begins_with("Bay") and pn != "Bay":
					continue
				buttons.append({"text": "Adopt as pet - name: " + pn, "fn": func() -> void: _adopt_pet(a, pn)})
	if syringe_charges > 0 and a.species not in ["shark", "gator", "croc", "panther"]:
		buttons.append({"text": "Night-night syringe (non-lethal)", "fn": func() -> void:
			syringe_charges -= 1
			_damage_animal(a, 0.0, true)
			close_menu()})
	show_menu((a.name if a.name != "" else def.label), body, buttons)

func _adopt_pet(a: Dictionary, pname: String) -> void:
	a.pet = true
	a.pet_name = pname
	a.command = "follow"
	a.hunger = 85.0
	pets.append(a)
	wild_records.tamed = int(wild_records.tamed) + 1
	a.label.text = pname + " (pet)"
	_gain_skill("animals", 6)
	if pname == "Bay":
		_discover_secret("bay", "Bay the Belgian shepherd")
	toast("%s is your pet now. Commands + training: interact or phone > Wildlife. Max 3 pets." % pname)
	close_menu()
	_refresh_all_ui()

func _pet_menu(a: Dictionary) -> void:
	var def: Dictionary = SPECIES[a.species]
	var buttons := []
	var body := "%s the %s. Bond %d%%, hunger %d%%, HP %d/%d, training level %d/5, command: %s.\nGuard (lvl2) warns of police/rivals. Fetch/Scare unlock at lvl3." % [
		a.pet_name, def.label, int(a.bond), int(a.hunger), int(a.hp), int(a.max_hp), int(a.training), a.command]
	for cmd in ["follow", "stay", "guard"]:
		var c: String = cmd
		buttons.append({"text": "Command: " + c.capitalize() + (" (needs training 2)" if c == "guard" and int(a.training) < 2 else ""),
			"fn": func() -> void:
				if c == "guard" and int(a.training) < 2:
					toast("Train %s to level 2 first." % a.pet_name)
					return
				a.command = c
				toast("%s: %s." % [a.pet_name, c])
				_pet_menu(a)})
	buttons.append({"text": "Train (stamina, +training)", "fn": func() -> void:
		if stamina < 15.0:
			toast("Too tired to train. Eat/rest.")
			return
		stamina -= 15.0
		a.training = mini(5, int(a.training) + 1)
		a.bond = minf(100.0, float(a.bond) + 4.0)
		_gain_skill("animals", 4)
		toast("%s training level %d. %s" % [a.pet_name, int(a.training),
			"Guard unlocked!" if int(a.training) == 2 else ("Fetch/Scare unlocked!" if int(a.training) == 3 else "Good progress.")])
		_refresh_all_ui(); _pet_menu(a)})
	if int(a.training) >= 3:
		buttons.append({"text": "Fetch! (may bring loot)", "fn": func() -> void:
			a.fetch_t = 14.0
			toast("%s dashes off to fetch..." % a.pet_name)
			close_menu()})
		buttons.append({"text": "Scare! (scatter locals/rivals, small heat in town)", "fn": func() -> void:
			for p in peds:
				if p.node.global_position.distance_to(player.global_position) < 30.0:
					p.target = p.node.global_position + Vector3(rng.randf_range(-70, 70), 0, rng.randf_range(-70, 70))
			for r in rival_dealers:
				if r.node.global_position.distance_to(player.global_position) < 30.0:
					r.hostile = false
					r.target = r.home
			if player.global_position.x < 285.0:
				heat = minf(100.0, heat + 4.0)
			toast("%s goes full menace. Area cleared." % a.pet_name)
			close_menu()})
	for key in _feed_options():
		var k: String = key
		buttons.append({"text": "Feed: " + ("fresh fish" if k == "fish" else str(ITEMS[k].name)), "fn": func() -> void:
			if _consume_feed(k):
				a.hunger = minf(100.0, float(a.hunger) + 45.0)
				a.hp = minf(float(a.max_hp), float(a.hp) + 12.0)
				a.bond = minf(100.0, float(a.bond) + 3.0)
				toast("%s fed. Hunger %d%%." % [a.pet_name, int(a.hunger)])
				_refresh_all_ui(); _pet_menu(a)})
	if int(items.get("pet_med", 0)) > 0:
		buttons.append({"text": "Use pet medicine (heal)", "fn": func() -> void:
			items.pet_med = int(items.pet_med) - 1
			a.hp = a.max_hp
			a.unconscious = 0.0
			a.node.rotation.z = 0.0
			toast("%s patched up." % a.pet_name)
			_pet_menu(a)})
	buttons.append({"text": "Release pet (back to the wild)", "fn": func() -> void:
		a.pet = false
		pets.erase(a)
		a.label.text = def.label
		a.home = a.node.global_position
		toast("%s released. They'll remember you. Probably." % a.pet_name)
		close_menu(); _refresh_all_ui()})
	show_menu(a.pet_name + " (pet)", body, buttons)

func _cook_menu(where: String) -> void:
	var buttons := []
	var body := "Raw meat x%d, fish in cooler x%d, cooked meat x%d.\nTiming minigame: tap in the green for perfect sear. Raw meat risks sickness." % [
		int(items.get("raw_meat", 0)), fish_cooler.size(), int(items.get("cooked_meat", 0))]
	if int(items.get("raw_meat", 0)) > 0:
		buttons.append({"text": "Grill raw meat (timing)", "fn": func() -> void:
			_start_timing("cook_meat", {"where": where}, 2)})
	if fish_cooler.size() > 0:
		buttons.append({"text": "Grill fish (timing)", "fn": func() -> void:
			_start_timing("cook_fish", {"where": where}, 2)})
	buttons.append({"text": "Eat cooked meat (health+stamina)", "fn": func() -> void:
		_eat_item("cooked_meat"); _cook_menu(where)})
	buttons.append({"text": "Eat raw meat (risky...)", "fn": func() -> void:
		_eat_item("raw_meat"); _cook_menu(where)})
	show_menu("Cooking - " + where, body, buttons)

func _eat_item(key: String) -> void:
	if int(items.get(key, 0)) <= 0:
		toast("None left.")
		return
	items[key] = int(items[key]) - 1
	match key:
		"cooked_meat":
			health = minf(100.0, health + 35.0)
			stamina = max_stamina
			toast("Perfectly grilled. Health +35, stamina full. Florida fine dining.")
		"raw_meat":
			if rng.randf() < 0.45:
				health = maxf(5.0, health - 18.0)
				stamina = maxf(0.0, stamina - 40.0)
				toast("Raw meat was a mistake. Gut rebellion: health -18.")
			else:
				health = minf(100.0, health + 10.0)
				toast("You survive the raw meat. Caveman points +1.")
	_refresh_all_ui()

func _sell_wildlife(b: Dictionary) -> void:
	# diner buys meat/fish, pawn buys hide/feathers/scales/trophy, marina buys fish/trophy
	var buttons := []
	var total_fish := 0
	for f in fish_cooler:
		total_fish += int(f.value)
	if b.kind in ["marina", "diner"] and fish_cooler.size() > 0:
		buttons.append({"text": "Sell cooler fish x%d ($%d)" % [fish_cooler.size(), total_fish], "fn": func() -> void:
			cash += total_fish
			toast("Sold %d fish for $%d." % [fish_cooler.size(), total_fish])
			fish_cooler.clear()
			_refresh_all_ui(); _counter_menu(b)})
	var prices := {"raw_meat": 9, "cooked_meat": 16, "hide": 24, "feathers": 7, "scales": 13, "trophy": 220}
	for key in prices.keys():
		var k: String = key
		var n := int(items.get(k, 0))
		if n <= 0:
			continue
		if b.kind == "diner" and k not in ["raw_meat", "cooked_meat"]:
			continue
		if b.kind == "marina" and k not in ["trophy", "scales"]:
			continue
		buttons.append({"text": "Sell %s x%d ($%d each)" % [ITEMS[k].name, n, int(prices[k])], "fn": func() -> void:
			cash += n * int(prices[k])
			items[k] = 0
			toast("Sold %s for $%d." % [ITEMS[k].name, n * int(prices[k])])
			_refresh_all_ui(); _counter_menu(b)})
	if buttons.is_empty():
		buttons.append({"text": "Nothing to sell here yet (fish/meat/hides/trophies)", "fn": func() -> void: _counter_menu(b)})
	show_menu(b.name + " - Wildlife & Fish", "Cash $%d. Cooler: %d fish. Diner buys meat/fish, pawn buys hides/feathers/scales/trophies, marina buys fish/trophies." % [cash, fish_cooler.size()], buttons)

func _fish_zone_at(p: Vector3) -> String:
	if p.z > 1200.0: return "isla"
	if _in_swamp(p): return "swamp"
	if p.distance_to(Vector3(270, 0, -300)) < 75.0: return "pond"
	if p.x > 462.0: return "open"
	if p.distance_to(Vector3(398, 0, 60)) < 55.0: return "dock"
	if p.x > 380.0: return "river"
	return ""
func _cooler_capacity() -> int:
	var cap := 16 if int(items.get("cooler", 0)) > 0 else 8
	if jetski_up.storage and vehicle == "jetski":
		cap += 4
	return cap
func _rod_name() -> String:
	return ["No rod", "Basic Rod", "Pro Rod", "Deep-Sea Rod"][rod_tier]

func _start_fishing(from: String) -> void:
	if fishing.active:
		return
	if vehicle == "plane" or vehicle == "car":
		toast("Fishing from a %s? Bold, but no." % vehicle)
		return
	if vehicle in ["boat", "airboat", "jetski"] and absf(vehicle_speed) > 2.5:
		toast("Anchor / slow right down first - you can't fish at speed. (Police chase fishing also frowned upon.)")
		return
	if wanted >= 2:
		toast("Fishing during a police chase? Comedy noted, cast denied.")
		return
	var zone := _fish_zone_at(player.global_position)
	if zone == "" and from == "spot":
		zone = "river"
	if zone == "":
		toast("No water here. Fish from boat/airboat/jetski (anchored), dock, pond, swamp or shore spots.")
		return
	if rod_tier <= 0:
		toast("You need a rod. Marina / hardware sells basic, pro and deep-sea rods.")
		return
	fishing = {"active": true, "phase": "ready", "timer": 0.0, "progress": 0.0, "tension": 0.0,
		"fish": {}, "zone": zone, "from": from}
	close_menu()
	fish_panel.visible = true
	_fishing_refresh()
	if vehicle == "jetski":
		toast("Fishing off a jetski: unstable, undignified, absolutely happening.")
	elif vehicle == "airboat":
		toast("Fishing off the airboat. Fan off, swamp quiet, gators watching.")
	elif vehicle == "boat":
		toast("Fishing off the boat. This is the life.")

func _fishing_refresh() -> void:
	if not fishing.active:
		return
	var phase: String = fishing.phase
	var txt := ""
	match phase:
		"ready":
			txt = "Zone: %s. Rod: %s. Bait: %s (x%d). Cooler %d/%d.\nTap CAST, wait for the bobber dip, tap HOOK fast, then tap REEL in rhythm - keep tension under 100!" % [
				fishing.zone, _rod_name(), ITEMS[bait_kind].name, int(items.get(bait_kind, 0)),
				fish_cooler.size(), _cooler_capacity()]
			fish_btn.text = "CAST"
			fish_bar.value = 0
		"waiting":
			txt = "Bobber out on the %s... waiting. Dawn/dusk and the right bait help. Watch for the dip!" % fishing.zone
			fish_btn.text = "..."
			fish_bar.value = 15
		"bite":
			txt = "BITE! Bobber's under - HOOK IT NOW!"
			fish_btn.text = "HOOK!"
			fish_bar.value = 45
		"reeling":
			var f: Dictionary = fishing.fish
			txt = "Fighting a %s (~%.1fkg)! Tap REEL to gain line, ease off when tension spikes.%s" % [
				f.name, float(f.kg), " SHARK ON THE LINE - fight or cut!" if f.get("shark", false) else ""]
			fish_btn.text = "REEL! (tension %d)" % int(fishing.tension)
			fish_bar.value = fishing.progress
	fish_label.text = txt

func _pick_fish() -> Dictionary:
	var zone: String = fishing.zone
	var band := _time_band()
	var pool := []
	var total_w := 0.0
	for f in FISH:
		if zone not in f.zones:
			continue
		var w := float(f.w)
		if f.bait == bait_kind: w *= 2.2
		if f.time == band: w *= 1.9
		elif f.time != "any": w *= 0.55
		if weather in ["Rain", "Cloudy"]: w *= 1.25
		if weather == "Heatwave": w *= 0.7
		if _season().begins_with("Wet"): w *= 1.15
		if luck_timer > 0.0: w *= 1.2
		pool.append([f, w])
		total_w += w
	if pool.is_empty():
		return {}
	var roll := rng.randf() * total_w
	var chosen: Dictionary = pool[0][0]
	for entry in pool:
		roll -= float(entry[1])
		if roll <= 0.0:
			chosen = entry[0]
			break
	var kg := rng.randf_range(float(chosen.kg[0]), float(chosen.kg[1]))
	kg *= 0.85 + rod_tier * 0.14
	if rng.randf() < 0.06:
		kg *= 1.8  # trophy roll
	var value := int(round(kg * float(chosen.price) * (1.25 if kg > float(chosen.kg[1]) else 1.0)))
	return {"name": chosen.name, "kg": kg, "value": maxi(4, value), "shark": false,
		"fight": clampf(kg * 7.0, 18.0, 95.0)}

func _fishing_tap() -> void:
	if not fishing.active:
		return
	match fishing.phase:
		"ready":
			if int(items.get(bait_kind, 0)) <= 0 and bait_kind != "bait_lure":
				toast("No %s left. Buy bait at marina/hardware, or cut a fish for bait." % ITEMS[bait_kind].name)
				return
			if bait_kind != "bait_lure":
				items[bait_kind] = int(items[bait_kind]) - 1
			fishing.phase = "waiting"
			var wait := rng.randf_range(2.5, 7.0) - rod_tier * 0.5
			if _time_band() in ["dawn", "dusk"]:
				wait *= 0.7
			fishing.timer = maxf(1.2, wait)
			bobber.visible = true
			var fwd := Basis(Vector3.UP, yaw) * Vector3(0, 0, -9)
			bobber.global_position = player.global_position + fwd + Vector3(0, -0.6, 0)
			_fishing_refresh()
		"bite":
			# shark takes the bait occasionally in open/isla water
			if fishing.zone in ["open", "isla"] and rng.randf() < 0.10:
				fishing.fish = {"name": "Bull Shark", "kg": rng.randf_range(25, 70), "value": 420,
					"shark": true, "fight": 98.0}
				toast("SHARK TOOK THE BAIT! Fight it or cut the line!")
			else:
				fishing.fish = _pick_fish()
			if fishing.fish.is_empty():
				_fishing_end("Nothing here but vibes.")
				return
			fishing.phase = "reeling"
			fishing.progress = 12.0
			fishing.tension = 25.0
			_fishing_refresh()
		"reeling":
			fishing.progress = float(fishing.progress) + (7.5 + rod_tier * 1.6)
			fishing.tension = float(fishing.tension) + 13.0 + float(fishing.fish.fight) * 0.10
			if vehicle == "jetski":
				fishing.tension = float(fishing.tension) + 4.0  # unstable platform
			if float(fishing.tension) >= 100.0:
				_fishing_end("SNAP! Line broke under tension. Ease off between reels next time.")
				return
			if float(fishing.progress) >= 100.0:
				_land_fish()
				return
			_fishing_refresh()

func _land_fish() -> void:
	var f: Dictionary = fishing.fish
	if fish_cooler.size() >= _cooler_capacity():
		_fishing_end("Cooler full (%d)! The %s slips back. Sell/cook/eat some fish, buy a bigger cooler." % [_cooler_capacity(), f.name])
		return
	fish_cooler.append({"species": f.name, "kg": float(f.kg), "value": int(f.value)})
	wild_records.caught = int(wild_records.caught) + 1
	_gain_skill("fishing", 3 + (6 if f.get("shark", false) else 0))
	var rec: Dictionary = fish_records.get(f.name, {"count": 0, "biggest": 0.0})
	rec.count = int(rec.count) + 1
	var is_record := float(f.kg) > float(rec.biggest)
	rec.biggest = maxf(float(rec.biggest), float(f.kg))
	fish_records[f.name] = rec
	toast("LANDED: %s %.1fkg, worth $%d.%s Cooler %d/%d." % [f.name, float(f.kg), int(f.value),
		" NEW RECORD!" if is_record else "", fish_cooler.size(), _cooler_capacity()])
	fishing.phase = "ready"
	fishing.progress = 0.0; fishing.tension = 0.0; fishing.fish = {}
	bobber.visible = false
	_refresh_all_ui()
	_fishing_refresh()

func _fishing_end(msg: String) -> void:
	fishing.active = false
	fishing.phase = ""
	fish_panel.visible = false
	bobber.visible = false
	if msg != "":
		toast(msg)

func _update_fishing(delta: float) -> void:
	if not fishing.active:
		return
	if vehicle in ["boat", "airboat", "jetski"] and absf(vehicle_speed) > 3.5:
		_fishing_end("Line ripped out - you moved off at speed!")
		return
	match fishing.phase:
		"waiting":
			fishing.timer = float(fishing.timer) - delta
			bobber.position.y += sin(Time.get_ticks_msec() * 0.004) * delta * 0.35
			if float(fishing.timer) <= 0.0:
				if rng.randf() < 0.18:
					_fishing_end("Nothing biting. Try dawn/dusk, different bait, deeper water.")
				else:
					fishing.phase = "bite"
					fishing.timer = 1.15
					bobber.position.y -= 0.45
					_fishing_refresh()
		"bite":
			fishing.timer = float(fishing.timer) - delta
			if float(fishing.timer) <= 0.0:
				_fishing_end("Too slow - it spat the hook. Tap HOOK the instant the bobber dips.")
		"reeling":
			fishing.tension = maxf(0.0, float(fishing.tension) - delta * (16.0 + rod_tier * 3.0))
			fishing.progress = maxf(0.0, float(fishing.progress) - delta * float(fishing.fish.fight) * 0.055)
			if rng.randf() < delta * 0.35:
				fishing.tension = float(fishing.tension) + rng.randf_range(6, 16)
				fish_label.text = "It surges! Tension spiking - ease off!"
			if float(fishing.tension) >= 100.0:
				_fishing_end("SNAP! The %s wins this round." % fishing.fish.name)
				return
			fish_bar.value = fishing.progress
			fish_btn.text = "REEL! (tension %d)" % int(fishing.tension)

# ---- generic timing minigame (hotwire / cook / vault drill / camera hack)
func _start_timing(kind: String, target: Dictionary, need: int) -> void:
	close_menu()
	timing = {"active": true, "kind": kind, "value": 0.0, "dir": 1.0, "hits": 0, "need": need, "target": target}
	timing_panel.visible = true
	_timing_refresh()
func _timing_refresh() -> void:
	var names := {"hotwire": "HOTWIRE / LOCKPICK IGNITION", "cook_meat": "GRILLING MEAT",
		"cook_fish": "GRILLING FISH", "vault_drill": "VAULT DRILL (abstract)", "camera_hack": "CAMERA LOOP (abstract)",
		"lockpick_door": "LOCKPICKING", "pickpocket": "PICKPOCKET - victim awareness rising"}
	timing_label.text = "%s - tap when the bar is in the GREEN (40-60). Hits %d/%d. Time passes, patrols move..." % [
		names.get(timing.kind, "TIMING"), int(timing.hits), int(timing.need)]
	timing_bar.value = timing.value
func _update_timing(delta: float) -> void:
	if not timing.active:
		return
	var speed := 95.0
	if timing.kind == "hotwire":
		speed = 110.0 - hotwire_skill * 4.0 - _skill_level("lockpick") * 3.0
	timing.value = float(timing.value) + float(timing.dir) * speed * delta
	if float(timing.value) >= 100.0:
		timing.value = 100.0; timing.dir = -1.0
	if float(timing.value) <= 0.0:
		timing.value = 0.0; timing.dir = 1.0
	timing_bar.value = timing.value
func _timing_tap() -> void:
	if not timing.active:
		return
	var v := float(timing.value)
	if v >= 40.0 and v <= 60.0:
		timing.hits = int(timing.hits) + 1
		toast("Clean! %d/%d" % [int(timing.hits), int(timing.need)])
		if int(timing.hits) >= int(timing.need):
			var kind: String = timing.kind
			var target: Dictionary = timing.target
			timing.active = false
			timing_panel.visible = false
			_timing_success(kind, target)
			return
	else:
		toast("Off the mark...")
		if timing.kind == "hotwire" and rng.randf() < 0.30:
			heat = minf(100.0, heat + 8.0)
			toast("Alarm chirp! Someone may have heard that.")
		if timing.kind in ["cook_meat", "cook_fish"]:
			timing.hits = maxi(0, int(timing.hits) - 1)
		if timing.kind == "pickpocket" and rng.randf() < 0.45:
			var tgt: Dictionary = timing.target
			timing.active = false
			timing_panel.visible = false
			_pickpocket_result(tgt, false)
			return
	_timing_refresh()

func _timing_success(kind: String, target: Dictionary) -> void:
	match kind:
		"hotwire":
			hotwire_skill += 1
			_gain_skill("lockpick", 4)
			_steal_vehicle_entity(target.ent, "hotwired")
		"cook_meat":
			if int(items.get("raw_meat", 0)) > 0:
				items.raw_meat = int(items.raw_meat) - 1
				items.cooked_meat = int(items.get("cooked_meat", 0)) + 1
				toast("Perfect sear. Cooked meat ready (hotbar Eat / campfire menu).")
			_cook_menu(str(target.get("where", "campfire")))
		"cook_fish":
			if fish_cooler.size() > 0:
				var f: Dictionary = fish_cooler.pop_back()
				items.cooked_meat = int(items.get("cooked_meat", 0)) + 1
				health = minf(100.0, health + 12.0)
				toast("Grilled %s. Chef's kiss. Health +12, cooked portion stored." % f.species)
			_cook_menu(str(target.get("where", "campfire")))
		"vault_drill":
			heist.vault_open = true
			_gain_skill("safecrack", 10)
			toast("VAULT OPEN (abstract drill step complete). Loot fast - police waves incoming!")
			_bank_vault_menu()
		"camera_hack":
			heist.cameras_off = true
			toast("Cameras looped (abstract). Silent alarm still armed - move.")
			_bank_heist_menu()
		"lockpick_door":
			_lockpick_target_opened(target)
		"pickpocket":
			_pickpocket_result(target, true)
	_refresh_all_ui()

func _airboat_prop(parent: Node, pos: Vector3, mat_name: String) -> Node3D:
	var n := Node3D.new(); n.position = pos; parent.add_child(n)
	box(n, Vector3(0, 0.45, 0), Vector3(3.6, 0.9, 7.6), mat_name)          # flat hull
	box(n, Vector3(0, 0.95, -3.4), Vector3(3.2, 0.5, 1.2), mat_name).rotation.x = -0.35
	box(n, Vector3(0, 1.25, -0.6), Vector3(2.6, 0.35, 1.1), "brown")      # bench seats
	box(n, Vector3(0, 1.75, 0.9), Vector3(2.6, 0.35, 1.1), "brown")
	box(n, Vector3(0, 1.1, 2.6), Vector3(1.6, 1.1, 1.4), "darkgrey")      # engine block
	var cage := cyl(n, Vector3(0, 2.6, 3.1), Vector3(3.5, 0.35, 3.5), "fan")
	cage.rotation.x = PI / 2.0
	for i in range(3):
		var blade := box(n, Vector3(0, 2.6, 3.05), Vector3(0.42, 3.1, 0.12), "grey")
		blade.rotation.z = i * TAU / 3.0
		blade.name = "fan_blade"
	box(n, Vector3(-1.5, 1.8, 3.1), Vector3(0.18, 2.6, 0.18), "fan")
	box(n, Vector3(1.5, 1.8, 3.1), Vector3(0.18, 2.6, 0.18), "fan")
	var lamp := SpotLight3D.new()
	lamp.name = "headlamp"
	lamp.position = Vector3(0, 2.2, -3.6)
	lamp.rotation_degrees = Vector3(-12, 180, 0)
	lamp.spot_range = 55.0
	lamp.light_energy = 0.0
	n.add_child(lamp)
	label3d(n, Vector3(0, 4.9, 0), "AIRBOAT", 58, Color(0.75, 1, 0.8), true)
	return n

func _jetski_prop(parent: Node, pos: Vector3, mat_name: String) -> Node3D:
	var n := Node3D.new(); n.position = pos; parent.add_child(n)
	ball(n, Vector3(0, 0.45, 0), Vector3(1.25, 0.75, 3.1), mat_name)
	box(n, Vector3(0, 0.85, 0.55), Vector3(0.85, 0.4, 1.7), "black")       # seat
	box(n, Vector3(0, 1.0, -0.85), Vector3(0.95, 0.55, 0.8), mat_name)    # nose cowl
	cyl(n, Vector3(0, 1.35, -0.55), Vector3(0.85, 0.14, 0.14), "darkgrey").rotation.z = PI / 2.0
	label3d(n, Vector3(0, 2.5, 0), "JETSKI", 52, Color(0.7, 0.95, 1), true)
	return n

func _board_watercraft(kind: String, spawn: Vector3, ent: Dictionary = {}) -> void:
	close_menu()
	vehicle = kind
	vehicle_speed = 0.0
	current_vehicle_ent = ent
	if spawn != Vector3.ZERO:
		player.global_position = spawn
	if vehicle_node:
		vehicle_node.queue_free()
	match kind:
		"airboat": vehicle_node = _airboat_prop(self, player.global_position, "green")
		"jetski": vehicle_node = _jetski_prop(self, player.global_position, ["red", "blue", "purple"][maxi(0, jetski_tier - 1)])
		_: vehicle_node = _boat_prop(self, player.global_position, "teal")
	vehicle_node.rotation.y = yaw
	var hints := {"boat": "Boat: throttle/steer, Interact at dock to step off, Fish hotbar when anchored.",
		"airboat": "AIRBOAT: loud, slides/drifts, flies over shallow swamp where boats ground. Fish hotbar when stopped.",
		"jetski": "JETSKI: very fast, tight turns, wake ramps = air. Hard turns at speed = swim. Fish hotbar when anchored (unstable)."}
	toast(hints.get(kind, "On the water."))
	_refresh_hotbar()

func _jetski_fall(reason: String) -> void:
	if vehicle != "jetski":
		return
	parked_vehicle = {"type": "jetski", "node": vehicle_node, "pos": player.global_position}
	vehicle = ""
	vehicle_speed = 0.0
	vehicle_node = null
	player.global_position.y = 0.9
	toast(reason + " You're in the drink - swim to the jetski and Interact to remount. Sharks approve.")
	_refresh_hotbar()

func _watercraft_menu(where: String) -> void:
	# marina + swamp shack: boat/airboat/jetski rent-buy-upgrade-race-tour-charter
	var buttons := []
	var body := "Cash $%d. Fuel %d%%. Boat %s, airboat %s, jetski %s (tier %d). Life vest %s.\nAirboat = swamp king (loud). Jetski = speed/stunts. Boat = steady cargo/fishing." % [
		cash, int(water_fuel), "owned" if boat_owned else "no", "owned" if airboat_owned else "no",
		"owned" if jetski_owned else "no", jetski_tier, "worn" if life_vest else "NOT worn (marine patrol fines!)"]
	var spawn := Vector3(408, 0.9, 60) if where == "marina" else Vector3(342, 0.9, -176)
	if where == "shack":
		spawn = Vector3(344, 0.9, -176)
	buttons.append({"text": "Rent AIRBOAT ($160/day)", "fn": func() -> void:
		if cash >= 160:
			cash -= 160; water_fuel = 100.0; yaw = -PI / 2.0
			_board_watercraft("airboat", spawn)
		else: toast("Need $160.")
		_refresh_all_ui()})
	if not airboat_owned:
		buttons.append({"text": "Buy AIRBOAT ($4,200)", "fn": func() -> void:
			if cash + bank >= 4200:
				var fc := mini(cash, 4200); cash -= fc; bank -= (4200 - fc)
				airboat_owned = true; water_fuel = 100.0; yaw = -PI / 2.0
				toast("Airboat yours. The swamp is now a highway.")
				_board_watercraft("airboat", spawn)
			else: toast("Need $4,200.")
			_refresh_all_ui()})
	else:
		buttons.append({"text": "Board your AIRBOAT", "fn": func() -> void:
			yaw = -PI / 2.0; _board_watercraft("airboat", spawn)})
	buttons.append({"text": "Rent JETSKI ($110/day)", "fn": func() -> void:
		if cash >= 110:
			cash -= 110; water_fuel = 100.0
			if jetski_tier == 0: jetski_tier = 1
			_board_watercraft("jetski", Vector3(410, 0.9, 84))
		else: toast("Need $110.")
		_refresh_all_ui()})
	for tier_def in [[1, "Basic Jetski", 1500], [2, "Sport Jetski", 2800], [3, "Racing Jetski", 4600]]:
		var td: Array = tier_def
		if jetski_tier < int(td[0]):
			buttons.append({"text": "Buy %s ($%d)" % [td[1], int(td[2])], "fn": func() -> void:
				if cash + bank >= int(td[2]):
					var fc := mini(cash, int(td[2])); cash -= fc; bank -= (int(td[2]) - fc)
					jetski_owned = true; jetski_tier = int(td[0]); water_fuel = 100.0
					toast("%s yours. Send it responsibly-ish." % td[1])
					_board_watercraft("jetski", Vector3(410, 0.9, 84))
				else: toast("Need $%d." % int(td[2]))
				_refresh_all_ui()})
	if jetski_owned:
		buttons.append({"text": "Board your JETSKI (tier %d)" % jetski_tier, "fn": func() -> void:
			_board_watercraft("jetski", Vector3(410, 0.9, 84))})
	buttons.append({"text": "Refuel watercraft ($40)", "fn": func() -> void:
		if cash >= 40:
			cash -= 40; water_fuel = 100.0; toast("Fuel full.")
		else: toast("Need $40.")
		_watercraft_menu(where)})
	if not life_vest:
		buttons.append({"text": "Buy + wear life vest ($35, avoids marine fines)", "fn": func() -> void:
			if cash >= 35:
				cash -= 35; life_vest = true; toast("Life vest on. Fashionably safe.")
			else: toast("Need $35.")
			_watercraft_menu(where)})
	# upgrades
	var up_defs := [["airboat engine", "airboat_up", "engine", 900], ["airboat muffler (stealth)", "airboat_up", "muffler", 650],
		["airboat cargo rack", "airboat_up", "cargo", 500], ["airboat safety cage", "airboat_up", "cage", 450],
		["jetski engine", "jetski_up", "engine", 800], ["jetski hull (fewer falls)", "jetski_up", "hull", 600],
		["jetski storage box (+cooler)", "jetski_up", "storage", 400]]
	for ud in up_defs:
		var u: Array = ud
		var dict_ref: Dictionary = airboat_up if u[1] == "airboat_up" else jetski_up
		if not dict_ref.get(u[2], false):
			buttons.append({"text": "Upgrade: %s ($%d)" % [u[0], int(u[3])], "fn": func() -> void:
				if cash >= int(u[3]):
					cash -= int(u[3])
					if u[1] == "airboat_up": airboat_up[u[2]] = true
					else: jetski_up[u[2]] = true
					toast("Upgrade fitted: %s." % u[0])
				else: toast("Need $%d." % int(u[3]))
				_refresh_all_ui(); _watercraft_menu(where)})
	# legit jobs + races
	buttons.append({"text": "JOB: Airboat swamp tour (guide tourists, $240)", "fn": func() -> void:
		mission = {"type": "tour", "pay": 240}
		objective_pos = Vector3(350, 1, -330); has_objective = true
		objective_text = "Airboat tour: take tourists deep into Palmetto Swamp (marker), then return to dock/shack"
		toast("Tourists aboard (imagination + tips). Airboat to the swamp marker!")
		close_menu()})
	buttons.append({"text": "JOB: Gator/fishing charter ($320, catch 3 fish or harvest a gator)", "fn": func() -> void:
		mission = {"type": "charter", "pay": 320, "start_fish": fish_cooler.size(), "start_hunted": int(wild_records.hunted)}
		objective_pos = Vector3(345, 1, -300); has_objective = true
		objective_text = "Charter: catch 3 fish or harvest a gator in the swamp, return to marina/shack"
		toast("Charter booked. Clients want stories and dinner.")
		close_menu()})
	buttons.append({"text": "JOB: Jetski thrill rides / tow tube ($180, hit 3 wake ramps fast)", "fn": func() -> void:
		mission = {"type": "thrill", "pay": 180, "ramps": 0}
		toast("Passenger clinging on. Hit wake ramps at speed for tips!")
		close_menu()})
	buttons.append({"text": "RACE: Jetski buoy course (river, entry $50, prize $400)", "fn": func() -> void:
		if cash >= 50:
			cash -= 50
			_start_race("jetski")
		else: toast("Need $50 entry.")
		_refresh_all_ui()})
	buttons.append({"text": "RACE: Airboat swamp channels (entry $50, prize $450)", "fn": func() -> void:
		if cash >= 50:
			cash -= 50
			_start_race("airboat")
		else: toast("Need $50 entry.")
		_refresh_all_ui()})
	buttons.append({"text": "Steal a docked boat/airboat/jetski... (crime)", "fn": func() -> void:
		toast("Pick your target on the docks and Interact with it. Owners/security may object.")
		close_menu()})
	show_menu("Palmetto Marina - Watercraft" if where == "marina" else "Gator Gus - Airboats & Tours", body, buttons)

func _start_race(kind: String) -> void:
	for b in buoy_nodes:
		if is_instance_valid(b): b.queue_free()
	buoy_nodes.clear()
	var pts := []
	if kind == "jetski":
		pts = [Vector3(432, 0.4, 40), Vector3(445, 0.4, -70), Vector3(428, 0.4, -190),
			Vector3(448, 0.4, -320), Vector3(430, 0.4, -120), Vector3(438, 0.4, 60)]
	else:
		pts = [Vector3(345, 0.4, -200), Vector3(322, 0.4, -280), Vector3(368, 0.4, -350),
			Vector3(330, 0.4, -420), Vector3(380, 0.4, -300), Vector3(345, 0.4, -195)]
	for p in pts:
		var buoy := ball(self, p, Vector3(1.5, 1.5, 1.5), "orange")
		label3d(buoy, Vector3(0, 2.2, 0), "BUOY", 52, Color(1, 0.85, 0.5), true)
		buoy_nodes.append(buoy)
	race = {"active": true, "kind": kind, "buoys": pts, "idx": 0, "time": 0.0,
		"best": float(race.get("best", 0.0)), "stunt": 0.0, "air_t": 0.0}
	objective_pos = pts[0]; has_objective = true
	objective_text = "%s race: hit every buoy in order!" % kind.capitalize()
	toast("RACE ON! Board your %s and hit the buoys in order. Near-miss + air time = stunt score." % kind)
	close_menu()

func _update_race(delta: float) -> void:
	if not race.active:
		return
	race.time = float(race.time) + delta
	if vehicle == race.kind:
		if player.global_position.y > 2.0:
			race.air_t = float(race.air_t) + delta
			race.stunt = float(race.stunt) + delta * 25.0
		var pts: Array = race.buoys
		if int(race.idx) < pts.size():
			var target: Vector3 = pts[int(race.idx)]
			objective_pos = target; has_objective = true
			var d := player.global_position.distance_to(target)
			if d < 13.0:
				if d > 6.0:
					race.stunt = float(race.stunt) + 15.0
					toast("Near-miss buoy! Stunt +%d" % int(race.stunt))
				race.idx = int(race.idx) + 1
				if int(race.idx) >= pts.size():
					var prize := 400 if race.kind == "jetski" else 450
					var stunt_bonus := int(minf(200.0, float(race.stunt)))
					cash += prize + stunt_bonus
					wild_records.races_won = int(wild_records.races_won) + 1
					wild_records.stunt_best = maxi(int(wild_records.stunt_best), int(race.stunt))
					_gain_skill("driving", 8)
					toast("RACE WON in %ds! Prize $%d + stunt bonus $%d." % [int(race.time), prize, stunt_bonus])
					race.active = false
					has_objective = false
					for b in buoy_nodes:
						if is_instance_valid(b): b.queue_free()
					buoy_nodes.clear()
					_refresh_all_ui()
				else:
					toast("Buoy %d/%d - next marker!" % [int(race.idx), pts.size()])
	if float(race.time) > 420.0:
		race.active = false
		toast("Race timed out. The buoys win this round.")

# ---- stealable / ambient vehicles
func _vehicle_prop_for(type: String, pos: Vector3, color: String) -> Node3D:
	match type:
		"boat": return _boat_prop(self, pos, color)
		"airboat": return _airboat_prop(self, pos, color)
		"jetski": return _jetski_prop(self, pos, color)
		"motorcycle":
			var n := Node3D.new(); n.position = pos; add_child(n)
			box(n, Vector3(0, 0.55, 0), Vector3(0.5, 0.7, 2.4), color)
			ball(n, Vector3(0, 0.4, -1.1), Vector3(0.8, 0.8, 0.8), "black")
			ball(n, Vector3(0, 0.4, 1.1), Vector3(0.8, 0.8, 0.8), "black")
			return n
		"plane": return _plane_prop(self, pos)
		_:
			var n := Node3D.new(); n.position = pos; add_child(n)
			_car_body(n, color)
			return n

func _spawn_stealables() -> void:
	var colors := ["red", "blue", "yellow", "teal", "purple", "orange", "white"]
	var plates := ["PLM-101", "FLA-882", "SWP-404", "GTR-777", "SUN-202", "BAY-316", "PAL-909", "CRK-555"]
	var parked := [
		["car", Vector3(-296, 0, 352)], ["car", Vector3(56, 0, 82)], ["car", Vector3(-144, 0, -82)],
		["car", Vector3(244, 0, 382)], ["car", Vector3(-356, 0, 82)], ["car", Vector3(156, 0, -182)],
		["motorcycle", Vector3(-44, 0, 268)], ["motorcycle", Vector3(256, 0, 182)],
		["boat", Vector3(414, 0.2, 118)], ["airboat", Vector3(352, 0.2, -168)],
		["jetski", Vector3(412, 0.2, 96)], ["jetski", Vector3(416, 0.2, 132)],
	]
	var idx := 0
	for entry in parked:
		var type: String = entry[0]
		var pos: Vector3 = entry[1]
		var node := _vehicle_prop_for(type, pos, colors[idx % colors.size()])
		var premium := idx in [1, 5]
		var gang := "bikers" if idx == 7 else ("syndicate" if idx == 5 else "")
		stealables.append({"type": type, "node": node, "driver": false, "personality": "surrender",
			"locked": true, "premium": premium, "gang": gang, "plate": plates[idx % plates.size()],
			"stolen": false, "condition": rng.randf_range(55, 100), "tracker": premium,
			"reported": false, "report_t": 0.0, "ambient": false, "speed": 0.0, "lane": 0.0, "dir": 1.0,
			"value": {"car": 2200, "motorcycle": 1300, "boat": 1700, "airboat": 3800, "jetski": 1400, "plane": 8000}[type] * (1.8 if premium else 1.0)})
		idx += 1
	# ambient NPC-driven cars on roads + boats on river
	for i in range(6):
		var lane_x := float(rng.randi_range(-3, 2) * 100) + 3.5
		var node := _vehicle_prop_for("car", Vector3(lane_x, 0, rng.randf_range(-400, 400)), colors[i % colors.size()])
		var driver := _npc_body(node, Vector3(-0.45, 0.75, -0.2), colors[(i + 2) % colors.size()], "skin1")
		driver.scale = Vector3(0.85, 0.8, 0.85)
		stealables.append({"type": "car", "node": node, "driver": true,
			"personality": ["flee", "surrender", "fight", "call"][i % 4], "locked": false,
			"premium": i == 0, "gang": "crew" if i == 3 else "", "plate": plates[(i + 3) % plates.size()],
			"stolen": false, "condition": rng.randf_range(65, 100), "tracker": i == 0,
			"reported": false, "report_t": 0.0, "ambient": true, "speed": rng.randf_range(7, 11),
			"lane": lane_x, "dir": 1.0 if i % 2 == 0 else -1.0, "value": 2400})
	for i in range(2):
		var node := _vehicle_prop_for("boat", Vector3(428 + i * 14, 0.2, -260 + i * 320), colors[(i + 1) % colors.size()])
		_npc_body(node, Vector3(0, 1.2, 0.6), "yellow", "skin2").scale = Vector3(0.85, 0.8, 0.85)
		stealables.append({"type": "boat", "node": node, "driver": true, "personality": ["flee", "call"][i],
			"locked": false, "premium": false, "gang": "", "plate": "BOAT-" + str(i + 7),
			"stolen": false, "condition": 85.0, "tracker": false, "reported": false, "report_t": 0.0,
			"ambient": true, "speed": 5.0, "lane": 428.0 + i * 14.0, "dir": 1.0 if i == 0 else -1.0, "value": 1900})
	# marine patrol placeholder node created on demand in tick

func _update_stealables(delta: float) -> void:
	for e in stealables:
		if not e.ambient or e.stolen or current_vehicle_ent == e:
			continue
		var node: Node3D = e.node
		if node.global_position.distance_to(player.global_position) > 340.0:
			continue
		if e.type == "car":
			pass  # movement in _traffic_tick
		elif false:
			node.global_position.z += float(e.dir) * float(e.speed) * delta
			node.rotation.y = 0.0 if float(e.dir) > 0 else PI
			if node.global_position.z > 445.0: node.global_position.z = -445.0
			if node.global_position.z < -445.0: node.global_position.z = 445.0
		elif e.type == "boat":
			node.global_position.z += float(e.dir) * float(e.speed) * delta
			node.rotation.y = PI if float(e.dir) > 0 else 0.0
			if node.global_position.z > 440.0: e.dir = -1.0
			if node.global_position.z < -440.0: e.dir = 1.0
	# marine patrol chase movement
	if not marine_patrol.is_empty() and is_instance_valid(marine_patrol.node):
		var to: Vector3 = player.global_position - marine_patrol.node.global_position
		to.y = 0
		if to.length() > 9.0:
			marine_patrol.node.global_position += to.normalized() * 13.5 * delta
			marine_patrol.node.rotation.y = atan2(-to.x, -to.z)
		elif vehicle in ["boat", "airboat", "jetski"]:
			if not life_vest and rng.randf() < delta * 0.25:
				var fine := mini(cash, 90)
				cash -= fine
				life_vest = true
				toast("Marine patrol: no life vest - $%d fine and a free vest of shame." % fine)
			if wanted >= 2 and rng.randf() < delta * 0.12:
				toast("Marine patrol boards you!")
				_exit_vehicle()
				_arrest({"name": "Marine Patrol"})
	# mission completions tied to watercraft
	if mission.get("type", "") == "tour" and vehicle == "airboat":
		if player.global_position.distance_to(Vector3(350, 0, -330)) < 30.0 and not mission.get("reached", false):
			mission.reached = true
			objective_pos = Vector3(342, 1, -176)
			objective_text = "Tour: return tourists to the shack/marina dock"
			toast("Tourists thrilled (gator sighted!). Head back to dock.")
		elif mission.get("reached", false) and player.global_position.distance_to(Vector3(342, 0, -176)) < 34.0:
			cash += int(mission.pay); reputation += 2
			toast("Airboat tour complete: +$%d, rep +2. Tips included." % int(mission.pay))
			mission = {}; has_objective = false; _update_objective(); _refresh_all_ui()
	if mission.get("type", "") == "charter":
		var done := fish_cooler.size() >= int(mission.get("start_fish", 0)) + 3 or int(wild_records.hunted) > int(mission.get("start_hunted", 0))
		if done and player.global_position.distance_to(Vector3(395, 0, 60)) < 45.0:
			cash += int(mission.pay); reputation += 2
			toast("Charter complete: +$%d. Clients leave glowing reviews." % int(mission.pay))
			mission = {}; has_objective = false; _update_objective(); _refresh_all_ui()

func _vehicle_menu(e: Dictionary) -> void:
	var buttons := []
	var body := "%s, plate %s, condition %d%%.%s%s%s" % [e.type.capitalize(), e.plate, int(e.condition),
		" PREMIUM (tracker likely)." if e.premium else "",
		" Gang-owned (%s) - retaliation risk." % factions[e.gang].name if e.gang != "" else "",
		" Driver inside!" if e.driver else " Parked" + (" and locked." if e.locked else ".")]
	if e.stolen:
		buttons.append({"text": "Drive it (stolen)", "fn": func() -> void: _drive_entity(e)})
		buttons.append({"text": "Return vehicle / surrender it (heat -25)", "fn": func() -> void:
			e.stolen = false; e.reported = false
			heat = maxf(0.0, heat - 25.0); wanted = maxi(0, wanted - 1)
			toast("Vehicle returned with an apology note. Heat drops.")
			close_menu(); _refresh_all_ui()})
	elif e.driver:
		buttons.append({"text": "CARJACK (%s)" % ("gunpoint" if current_weapon not in ["Fists"] else "drag them out"), "fn": func() -> void:
			_carjack(e)})
		if syringe_charges > 0:
			buttons.append({"text": "Night-night the driver (kidnap path)", "fn": func() -> void:
				syringe_charges -= 1
				var body_node := _npc_body(self, e.node.global_position + Vector3(2.2, 0, 0), "orange", "skin1")
				body_node.rotation.x = -PI / 2.0; body_node.position.y = 0.45
				var victim := {"node": body_node, "name": "Hijacked Driver", "unconscious": 240.0,
					"target": body_node.global_position, "timer": 9999.0, "faction": e.gang}
				peds.append(victim)
				e.driver = false; e.ambient = false
				toast("Driver night-night. Interact with the body to carry them to a holding chair - or just take the %s." % e.type)
				_steal_vehicle_entity(e, "syringe hijack")})
	else:
		buttons.append({"text": "Hotwire / lockpick ignition (timing minigame)", "fn": func() -> void:
			_start_timing("hotwire", {"ent": e}, 3)})
		buttons.append({"text": "Lockpick the door properly (Fallout-style, quieter)", "fn": func() -> void:
			_start_lockpick({"kind": "vehicle", "ent": e, "difficulty": 2 if e.premium else 1,
				"title": e.type.capitalize() + " door lock"})})
		buttons.append({"text": "Smash window (fast, LOUD, alarm)", "fn": func() -> void:
			e.condition = maxf(10.0, float(e.condition) - 18.0)
			heat = minf(100.0, heat + 20.0)
			if rng.randf() < 0.6:
				wanted = maxi(wanted, 1)
			toast("SMASH! Alarm wailing, glass everywhere, dignity gone.")
			_steal_vehicle_entity(e, "smashed in")})
	buttons.append({"text": "Walk away (non-violent option, always available)", "fn": func() -> void: close_menu()})
	show_menu(e.type.capitalize() + " - " + str(e.plate), body, buttons)

func _carjack(e: Dictionary) -> void:
	var personality: String = e.personality
	e.driver = false
	e.ambient = false
	var driver_node := _npc_body(self, e.node.global_position + Vector3(2.4, 0, 0), "pink", "skin2")
	label3d(driver_node, Vector3(0, 2.85, 0), "Driver", 56, Color.WHITE, true)
	var victim := {"node": driver_node, "name": "Carjacked Driver", "target": driver_node.global_position + Vector3(60, 0, 60),
		"timer": 12.0, "unconscious": 0.0}
	peds.append(victim)
	match personality:
		"flee":
			toast("Driver flees screaming. Witnesses! Heat up.")
			heat = minf(100.0, heat + 18.0)
		"surrender":
			toast("Driver surrenders the keys. \"Take it, just don't hurt me.\"")
			heat = minf(100.0, heat + 8.0)
		"fight":
			toast("Driver fights back!")
			_damage_player(rng.randf_range(6, 14), "Driver")
			heat = minf(100.0, heat + 14.0)
		"call":
			toast("Driver is already calling police, describing you AND the plate!")
			heat = minf(100.0, heat + 26.0)
			wanted = maxi(wanted, 1)
	_gain_skill("stealth", 2)
	_steal_vehicle_entity(e, "carjacked")

func _steal_vehicle_entity(e: Dictionary, how: String) -> void:
	e.stolen = true
	e.locked = false
	e.ambient = false
	e.driver = false
	e.report_t = rng.randf_range(90.0, 180.0)
	e.reported = false
	wild_records.stolen = int(wild_records.stolen) + 1
	if e.gang != "":
		factions[e.gang].rep -= 18
		messages.append("%s: you stole our %s. We know. Retaliation coming." % [factions[e.gang].name, e.type])
		toast("Gang vehicle stolen - %s rep -18. Expect payback." % factions[e.gang].name)
	toast("%s %s (%s). Owner reports plate in a few minutes - chop shop (Industrial SE) can repaint/scrub/sell it." % [
		e.type.capitalize(), how, e.plate])
	_drive_entity(e)

func _drive_entity(e: Dictionary) -> void:
	close_menu()
	current_vehicle_ent = e
	var node: Node3D = e.node
	if e.type in ["boat", "airboat", "jetski"]:
		vehicle = e.type
		vehicle_speed = 0.0
		player.global_position = node.global_position + Vector3(0, 0.9, 0)
		if vehicle_node and vehicle_node != node:
			vehicle_node.queue_free()
		vehicle_node = node
		yaw = node.rotation.y
	elif e.type == "plane":
		_board_plane()
		current_vehicle_ent = e
	else:
		vehicle = "car"
		vehicle_speed = 0.0
		player.global_position = node.global_position + Vector3(0, 1.1, 0)
		if vehicle_node and vehicle_node != node:
			vehicle_node.queue_free()
		vehicle_node = node
		yaw = node.rotation.y
		if e.type == "motorcycle":
			owned.motorcycle = owned.get("motorcycle", false)
	toast("Driving %s %s. Interact to park/step off. Fish hotbar works on watercraft." % [
		"stolen" if e.stolen else "your", e.type])
	_refresh_hotbar()

func _chop_menu() -> void:
	var buttons := []
	var e := current_vehicle_ent
	var body := "Salvage Sam: \"No questions, fair prices, cash only.\" Cash $%d.\nCurrent vehicle: %s" % [
		cash, ("%s plate %s, condition %d%%%s%s" % [e.type, e.plate, int(e.condition),
			" STOLEN" if e.stolen else "", " TRACKER" if e.get("tracker", false) else ""]) if not e.is_empty() else "none (drive one in)"]
	if not e.is_empty():
		if e.stolen:
			buttons.append({"text": "Repaint + plate swap + VIN scrub ($400, keep it clean)", "fn": func() -> void:
				if cash >= 400:
					cash -= 400
					e.stolen = false; e.reported = false; e.report_t = 0.0
					e.plate = "PLM-" + str(rng.randi_range(100, 999))
					heat = maxf(0.0, heat - 15.0)
					toast("Fresh paint, fresh plates, scrubbed VIN. Legally-ish yours now.")
				else: toast("Need $400.")
				_refresh_all_ui(); _chop_menu()})
			var sell_price := int(float(e.value) * float(e.condition) / 100.0 * (0.55 if e.reported else 0.75))
			buttons.append({"text": "Sell stolen %s for parts/cash ($%d)" % [e.type, sell_price], "fn": func() -> void:
				cash += sell_price
				if is_instance_valid(e.node): e.node.queue_free()
				stealables.erase(e)
				current_vehicle_ent = {}
				if vehicle_node == e.get("node"): vehicle_node = null
				vehicle = ""
				toast("Sam pays $%d, no questions. It was never here." % sell_price)
				_refresh_all_ui(); _chop_menu()})
		if e.get("tracker", false):
			buttons.append({"text": "Disable premium tracker ($250)", "fn": func() -> void:
				if cash >= 250:
					cash -= 250; e.tracker = false
					toast("Tracker in a bucket of water. Ping that.")
				else: toast("Need $250.")
				_refresh_all_ui(); _chop_menu()})
		buttons.append({"text": "Repair vehicle ($%d)" % int((100.0 - float(e.condition)) * 4.0), "fn": func() -> void:
			var cost := int((100.0 - float(e.condition)) * 4.0)
			if cash >= cost:
				cash -= cost; e.condition = 100.0
				toast("Repaired. Sam even vacuumed the crime out.")
			else: toast("Need $%d." % cost)
			_refresh_all_ui(); _chop_menu()})
		buttons.append({"text": "Store in garage/warehouse (park it safe)", "fn": func() -> void:
			e.node.global_position = Vector3(330, 0, 405)
			toast("Stored at the chop shop garage. Interact with it to drive again.")
			close_menu()})
	buttons.append({"text": "Fence loot: sell valuables/hides/trophies (pawn prices)", "fn": func() -> void:
		var total := int(items.get("valuable", 0)) * 55 + int(items.get("hide", 0)) * 22 + int(items.get("trophy", 0)) * 200
		if total > 0:
			items.valuable = 0; items.hide = 0; items.trophy = 0
			cash += total
			toast("Fenced loot for $%d." % total)
		else:
			toast("Nothing to fence.")
		_refresh_all_ui(); _chop_menu()})
	show_menu("No Questions Auto - Chop Shop", body, buttons)

# ---- hotels
func _hotel_menu(h: Dictionary) -> void:
	var buttons := []
	var mine: bool = lodging.hotel == h.id and int(lodging.nights) > 0
	var owned_h: bool = owned.get("hotel_" + h.id, false)
	var body := "%s (%s). Clerk: %s. Rate $%d/night, $%d/week. Cash $%d.\n%s%s" % [
		h.name, h.kind, h.clerk, int(h.rate), int(h.weekly), cash,
		("Your room: %d nights left%s. Stash cash $%d." % [int(lodging.nights),
			" (alias - lower trace)" if lodging.alias else "", int(lodging.stash_cash)]) if mine else "No room rented here.",
		"\nYOU OWN THIS PLACE. Legit income + washing via phone Money / collect below." if owned_h else ""]
	buttons.append({"text": "Rent 1 night ($%d)" % int(h.rate), "fn": func() -> void: _rent_room(h, 1, false)})
	buttons.append({"text": "Rent 7 nights ($%d, weekly rate)" % int(h.weekly), "fn": func() -> void: _rent_room(h, 7, false)})
	buttons.append({"text": "Rent 1 night under ALIAS (cash, +40%%, lower trace)", "fn": func() -> void: _rent_room(h, 1, true)})
	buttons.append({"text": "Room service (hot meal + drink, $%d)" % (18 if h.kind == "motel" else 45), "fn": func() -> void:
		var cost := 18 if h.kind == "motel" else 45
		if cash >= cost:
			cash -= cost
			items.food = int(items.get("food", 0)) + 1
			items.drink = int(items.get("drink", 0)) + 1
			health = minf(100.0, health + 15.0)
			toast("Room service delivered. Housekeeping judges silently.")
		else: toast("Need $%d." % cost)
		_refresh_all_ui(); _hotel_menu(h)})
	if h.kind != "motel":
		buttons.append({"text": "Pool / bar / gym amenities (stamina+health, rep+1, $30)", "fn": func() -> void:
			if cash >= 30:
				cash -= 30; stamina = max_stamina
				health = minf(100.0, health + 20.0); reputation += 1
				toast("Pool, sauna, tiny umbrella drink. Living the standard.")
			else: toast("Need $30.")
			_refresh_all_ui(); _hotel_menu(h)})
	buttons.append({"text": "Lost & found (ask nicely)", "fn": func() -> void:
		if rng.randf() < 0.5:
			var loot: String = ["valuable", "lockpick", "food"][rng.randi() % 3]
			items[loot] = int(items.get(loot, 0)) + 1
			toast("Clerk slides you an unclaimed %s. Finders keepers." % ITEMS[loot].name)
		else:
			toast("Nothing unclaimed today. Tourists guard their chargers fiercely.")
		_refresh_all_ui(); _hotel_menu(h)})
	buttons.append({"text": "Recruit staff as employee/dealer contact ($300)", "fn": func() -> void:
		if cash >= 300 and not dealer.recruited:
			cash -= 300
			dealer.recruited = true
			toast("A bellhop joins your operation as dealer contact (Milo network).")
		elif dealer.recruited:
			toast("Your dealer network already has hotel eyes.")
		else: toast("Need $300.")
		_refresh_all_ui(); _hotel_menu(h)})
	if not owned_h:
		buttons.append({"text": "BUY this %s as front/business ($%d)" % [h.kind, int(h.buy_price)], "fn": func() -> void:
			if cash + bank >= int(h.buy_price):
				var fc := mini(cash, int(h.buy_price)); cash -= fc; bank -= (int(h.buy_price) - fc)
				owned["hotel_" + h.id] = true
				toast("%s is yours. Legit $%d/day, wash $%d/day. Neon sign included." % [h.name, int(h.income), int(h.wash)])
			else: toast("Need $%d." % int(h.buy_price))
			_refresh_all_ui(); _hotel_menu(h)})
	else:
		buttons.append({"text": "Collect legit income / wash cash here", "fn": func() -> void:
			var legit := int(legit_pool.get(h.id, 0))
			bank += legit; legit_pool[h.id] = 0
			var wash_amt := mini(cash, int(h.wash))
			cash -= wash_amt; bank += int(wash_amt * 0.92)
			toast("Collected $%d legit, washed $%d (8%% fee). Books look beautiful." % [legit, wash_amt])
			_refresh_all_ui(); _hotel_menu(h)})
		buttons.append({"text": "Upgrades: pool/bar/security/neon ($1,200, income+)", "fn": func() -> void:
			if cash >= 1200:
				cash -= 1200; h.income = int(h.income) + 120; h.wash = int(h.wash) + 400
				toast("Upgraded. Guests notice, accountants notice more.")
			else: toast("Need $1,200.")
			_refresh_all_ui(); _hotel_menu(h)})
	buttons.append({"text": "Valet parking (nice cars out front... steal at your risk)", "fn": func() -> void:
		toast("Valet stand: premium cars parked outside. Interact with one to attempt theft - cameras + witnesses.")
		close_menu()})
	show_menu(h.clerk + " - " + h.name, body, buttons)

func _rent_room(h: Dictionary, nights: int, alias: bool) -> void:
	var cost := int(h.rate) * nights if nights < 7 else int(h.weekly)
	if alias:
		cost = int(cost * 1.4)
	if cash < cost:
		toast("Need $%d cash. No card, no trace, no room." % cost)
		return
	cash -= cost
	lodging.hotel = h.id
	lodging.nights = int(lodging.nights) + nights if lodging.hotel == h.id else nights
	lodging.alias = alias
	lodging.strikes = 0
	if alias:
		heat = maxf(0.0, heat - 12.0)
	toast("Room rented at %s: %d night(s)%s. Bed = sleep/save, safe = stash, shower = heat refresh." % [
		h.name, int(lodging.nights), " under alias" if alias else ""])
	_refresh_all_ui()
	_hotel_menu(h)

func _hotel_sleep(h: Dictionary) -> void:
	if lodging.hotel != h.id or int(lodging.nights) <= 0:
		if not owned.get("hotel_" + h.id, false):
			toast("No room rented here. Desk first - or sleep in your motel room.")
			return
	# noisy neighbour / police knock events
	var roll := rng.randf()
	if investigation > 65.0 and roll < 0.35:
		heat = minf(100.0, heat + 15.0)
		toast("POLICE KNOCK at 3am! Investigation is hot - they toss the room, find nothing (stash safe helps).")
	elif roll < 0.18:
		toast("Noisy neighbours, thin walls, a wedding party. Sleep quality: Florida motel.")
	elif roll < 0.30:
		toast("Housekeeping left chocolates and zero judgement.")
	_sleep()
	if lodging.hotel == h.id:
		heat = maxf(0.0, heat - (18.0 if lodging.alias else 10.0))  # hide out: heat decays faster
		toast("Hotel sleep: heat decays faster hiding out. Nights left: %d." % int(lodging.nights))
	_save_game()

func _hotel_stash_menu(h: Dictionary) -> void:
	var buttons := []
	buttons.append({"text": "Stash $200 cash (safe from raids/theft)", "fn": func() -> void:
		var amt := mini(cash, 200)
		cash -= amt; lodging.stash_cash = int(lodging.stash_cash) + amt
		toast("Stashed $%d. Total in safe: $%d." % [amt, int(lodging.stash_cash)])
		_refresh_all_ui(); _hotel_stash_menu(h)})
	buttons.append({"text": "Withdraw stash cash ($%d)" % int(lodging.stash_cash), "fn": func() -> void:
		cash += int(lodging.stash_cash); lodging.stash_cash = 0
		toast("Stash withdrawn. Cash $%d." % cash)
		_refresh_all_ui(); _hotel_stash_menu(h)})
	for key in ["valuable", "raw_meat", "hide", "trophy"]:
		var k: String = key
		if int(items.get(k, 0)) > 0:
			buttons.append({"text": "Stash %s x%d" % [ITEMS[k].name, int(items[k])], "fn": func() -> void:
				lodging.stash_items[k] = int(lodging.stash_items.get(k, 0)) + int(items[k])
				items[k] = 0
				toast("Stashed. Safe from raids.")
				_refresh_all_ui(); _hotel_stash_menu(h)})
		if int(lodging.stash_items.get(k, 0)) > 0:
			buttons.append({"text": "Retrieve %s x%d" % [ITEMS[k].name, int(lodging.stash_items[k])], "fn": func() -> void:
				items[k] = int(items.get(k, 0)) + int(lodging.stash_items[k])
				lodging.stash_items[k] = 0
				toast("Retrieved from stash.")
				_refresh_all_ui(); _hotel_stash_menu(h)})
	show_menu("Stash Safe - " + h.name, "Cash in safe $%d. Items: %s. Raids/theft can't touch this." % [
		int(lodging.stash_cash), str(lodging.stash_items)], buttons)

# ---- Fallout-style lockpicking
var lockpick := {"active": false, "angle": 0.0, "sweet": 0.0, "difficulty": 1, "strain": 0, "target": {}}
var lock_panel: PanelContainer
var lock_label: Label
var lock_bar: ProgressBar
func _build_lockpick_ui() -> void:
	lock_panel = _panel(ui, Vector4(0.22, 0.5, 0.78, 0.97), Vector4.ZERO)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8)
	lock_panel.add_child(v)
	lock_label = _lbl(v, "Lockpicking", 24, Color(1, 0.92, 0.65))
	lock_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lock_bar = ProgressBar.new(); lock_bar.min_value = -90; lock_bar.max_value = 90
	lock_bar.custom_minimum_size = Vector2(0, 30); lock_bar.show_percentage = false
	v.add_child(lock_bar)
	var row := HBoxContainer.new(); v.add_child(row)
	var left := _btn(row, "< ROTATE PICK", 24); left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.custom_minimum_size = Vector2(0, 72)
	left.pressed.connect(func() -> void: lockpick.angle = clampf(float(lockpick.angle) - 7.5, -90, 90); _lockpick_refresh())
	var right := _btn(row, "ROTATE PICK >", 24); right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.custom_minimum_size = Vector2(0, 72)
	right.pressed.connect(func() -> void: lockpick.angle = clampf(float(lockpick.angle) + 7.5, -90, 90); _lockpick_refresh())
	var turn := _btn(v, "TURN TENSION WRENCH", 28); turn.custom_minimum_size = Vector2(0, 78)
	turn.pressed.connect(_lockpick_turn)
	var quit := _btn(v, "Back away", 20)
	quit.pressed.connect(func() -> void: lockpick.active = false; lock_panel.visible = false)
	lock_panel.visible = false

func _lock_tolerance() -> float:
	# novice wide, master narrow; skill widens
	return [26.0, 19.0, 13.0, 8.0][clampi(int(lockpick.difficulty) - 1, 0, 3)] + _skill_level("lockpick") * 1.6
func _start_lockpick(target: Dictionary) -> void:
	if int(items.get("lockpick", 0)) <= 0:
		toast("No bobby pins / lockpicks. Hardware + pawn sell them; craft from scrap at workshop.")
		return
	close_menu()
	lockpick = {"active": true, "angle": 0.0, "sweet": rng.randf_range(-72, 72),
		"difficulty": int(target.get("difficulty", 1)), "strain": 0, "target": target}
	lock_panel.visible = true
	_lockpick_refresh()
func _lockpick_refresh() -> void:
	var diff_names := ["Novice", "Advanced", "Expert", "Master"]
	var dist := absf(float(lockpick.angle) - float(lockpick.sweet))
	var feel := "pick glides... you're close" if dist < _lock_tolerance() * 1.6 else ("pick wobbles - getting warm" if dist < 38.0 else "pick binds hard - cold")
	lock_label.text = "LOCKPICKING: %s (%s lock). Pins x%d, skill lvl %d.\nRotate the pick to find the sweet spot, then TURN. %s.\nStrain %d/3 - forcing it far from the sweet spot snaps pins (noise!). Time passes, patrols approach." % [
		str(lockpick.target.get("title", "Lock")), diff_names[clampi(int(lockpick.difficulty) - 1, 0, 3)],
		int(items.get("lockpick", 0)), _skill_level("lockpick"), feel, int(lockpick.strain)]
	lock_bar.value = lockpick.angle
func _update_lockpick(_delta: float) -> void:
	pass  # patrols/time already tick in main loop while panel is open
func _lockpick_turn() -> void:
	if not lockpick.active:
		return
	var dist := absf(float(lockpick.angle) - float(lockpick.sweet))
	if dist <= _lock_tolerance():
		lockpick.active = false
		lock_panel.visible = false
		_gain_skill("lockpick", 5 + int(lockpick.difficulty) * 3)
		_gain_skill("stealth", 2)
		toast("CLICK. Lock open, clean and quiet.")
		_lockpick_target_opened(lockpick.target)
		return
	lockpick.strain = int(lockpick.strain) + 1
	if dist > 45.0 or int(lockpick.strain) >= 3:
		items.lockpick = maxi(0, int(items.get("lockpick", 0)) - 1)
		lockpick.strain = 0
		heat = minf(100.0, heat + 5.0)
		toast("SNAP! Bobby pin broken (x%d left). Noise carries..." % int(items.get("lockpick", 0)))
		if int(items.get("lockpick", 0)) <= 0:
			lockpick.active = false
			lock_panel.visible = false
			toast("Out of pins. Hardware/pawn, or craft from scrap.")
			return
	else:
		toast("Tension wrench shudders... not there. Strain %d/3." % int(lockpick.strain))
	_lockpick_refresh()

func _loot_roll(table: String) -> String:
	var got := []
	match table:
		"safe_small":
			var cash_amt := rng.randi_range(120, 420)
			cash += cash_amt; got.append("$%d cash" % cash_amt)
			if rng.randf() < 0.5:
				items.valuable = int(items.get("valuable", 0)) + 1; got.append("jewellery (valuable)")
		"safe_big":
			var cash_amt := rng.randi_range(700, 1800)
			cash += cash_amt; got.append("$%d cash" % cash_amt)
			items.valuable = int(items.get("valuable", 0)) + rng.randi_range(1, 3); got.append("jewellery")
			if rng.randf() < 0.4:
				seeds["Mango Mirage"] = int(seeds.get("Mango Mirage", 0)) + 2; got.append("rare Mango Mirage seeds")
		"house":
			var n := rng.randi_range(1, 3)
			items.valuable = int(items.get("valuable", 0)) + n; got.append("%d valuables" % n)
			var cash_amt := rng.randi_range(40, 220); cash += cash_amt; got.append("$%d" % cash_amt)
		"deposit":
			var roll := rng.randf()
			if roll < 0.35:
				var cash_amt := rng.randi_range(300, 1200); cash += cash_amt; got.append("$%d cash" % cash_amt)
			elif roll < 0.55:
				items.valuable = int(items.get("valuable", 0)) + 2; got.append("jewellery + deed")
			elif roll < 0.72:
				seeds["Mango Mirage"] = int(seeds.get("Mango Mirage", 0)) + 3; got.append("rare seeds")
			elif roll < 0.86:
				reputation += 3; got.append("blackmail photos (rep +3, leverage)")
			else:
				items.trophy = int(items.get("trophy", 0)) + 1; got.append("a golden gator tooth (trophy)")
		"stash":
			var cash_amt := rng.randi_range(250, 800); cash += cash_amt; got.append("$%d" % cash_amt)
			items.baggies = int(items.get("baggies", 0)) + 2; got.append("supplies")
			if rng.randf() < 0.5:
				syringe_charges += 1; got.append("night-night syringe charge")
	if luck_timer > 0.0 and rng.randf() < 0.4:
		cash += 120; got.append("+$120 luck bonus")
	return ", ".join(got)

func _lockpick_target_opened(target: Dictionary) -> void:
	if target.get("kind", "") == "container":
		var c: Dictionary = containers[int(target.idx)]
		c.unlocked = true
		c.locked = 0
		_gain_skill("lockpick", 3)
		_container_menu(int(target.idx))
		return
	match str(target.get("kind", "")):
		"vehicle":
			_steal_vehicle_entity(target.ent, "lockpicked")
		"back_door":
			var b := _business_by_id(str(target.business))
			last_outside_pos = player.global_position
			player.global_position = b.interior
			heat = minf(100.0, heat + 6.0)
			toast("In through the back of %s. Quiet... mostly." % b.name)
		"safe":
			_gain_skill("safecrack", 6)
			if rng.randf() < 0.16:
				heat = minf(100.0, heat + 25.0); wanted = maxi(wanted, 1)
				toast("DYE PACK! Pink everywhere, alarm screaming - grab and RUN!")
			toast("Safe cracked: %s" % _loot_roll(str(target.get("loot", "safe_small"))))
		"deposit_box":
			toast("Deposit box picked: %s" % _loot_roll("deposit"))
			heat = minf(100.0, heat + 10.0)
		"hotel_room":
			toast("Guest room loot: %s" % _loot_roll("house"))
			lodging.strikes = int(lodging.strikes) + 1
			if int(lodging.strikes) >= 3:
				toast("Hotel security has your description - eviction risk / heat up!")
				heat = minf(100.0, heat + 20.0)
		"house_burglary":
			if rng.randf() < 0.3:
				heat = minf(100.0, heat + 18.0); wanted = maxi(wanted, 1)
				toast("DOG ALARM! Barking, lights, neighbour on the phone - RUN!")
			toast("Burglary loot: %s" % _loot_roll("house"))
			_gain_skill("stealth", 4)
		"cage", "evidence", "locker", "hangar", "gang_stash":
			toast("Opened: %s" % _loot_roll("stash"))
			if str(target.kind) == "evidence":
				investigation = maxf(0.0, investigation - 25.0)
				heat = maxf(0.0, heat - 20.0)
				toast("Evidence locker raided - your file mysteriously vanishes. Investigation -25.")
			if str(target.kind) == "gang_stash":
				var fid: String = str(target.get("faction", "crew"))
				factions[fid].rep -= 15
				toast("%s stash hit. They will know." % factions[fid].name)
	_refresh_all_ui()

func _safe_menu(title: String, difficulty: int, loot: String) -> void:
	var buttons := []
	buttons.append({"text": "Lockpick it (Fallout-style)", "fn": func() -> void:
		_start_lockpick({"kind": "safe", "difficulty": difficulty, "loot": loot, "title": title})})
	buttons.append({"text": "Combination dial - listen/feel timing (safecrack skill)", "fn": func() -> void:
		_start_timing("lockpick_door", {"kind": "safe", "difficulty": difficulty, "loot": loot, "title": title}, 3)})
	buttons.append({"text": "Smash/pry it (LOUD, alarm, dye risk)", "fn": func() -> void:
		heat = minf(100.0, heat + 30.0); wanted = maxi(wanted, 1)
		toast("CRASH! Alarm, dye, witnesses. Loot: %s" % _loot_roll(loot))
		close_menu(); _refresh_all_ui()})
	show_menu(title, "Difficulty %s. Contents unknown: cash, product, documents, jewellery, maybe a weapon. Alarm/tracker/dye-pack risk." %
		["Novice", "Advanced", "Expert", "Master"][clampi(difficulty - 1, 0, 3)], buttons)

func _robbery_menu(b: Dictionary) -> void:
	var buttons := []
	var masked := disguise_timer > 0.0
	buttons.append({"text": "ROB THE REGISTER (%s)" % ("masked - ID risk low" if masked else "face visible - ID risk HIGH"), "fn": func() -> void:
		var compliance := rng.randf()
		var take := rng.randi_range(180, 650)
		if b.kind in ["casino", "bank"]: take *= 3
		if current_weapon == "Fists" and compliance < 0.45:
			toast("%s laughs at your fists and hits the silent alarm!" % b.keeper)
			robbery.alarm_t = 20.0
			heat = minf(100.0, heat + 20.0)
		else:
			cash += take
			robbery.alarm_t = rng.randf_range(35.0, 60.0)
			robbery.last_place = b.name
			heat = minf(100.0, heat + (14.0 if masked else 30.0))
			if not masked and rng.randf() < 0.5:
				wanted = maxi(wanted, 1)
				investigation = minf(100.0, investigation + 12.0)
			toast("REGISTER EMPTIED: +$%d. Silent alarm ticking (~%ds) - safe or GO?" % [take, int(robbery.alarm_t)])
			messages.append("News: armed robbery at %s. Police seeking %s suspect." % [b.name, "masked" if masked else "unmasked"])
		_gain_skill("stealth", 2)
		_refresh_all_ui(); close_menu()})
	buttons.append({"text": "Demand the safe too (lockpick under pressure)", "fn": func() -> void:
		robbery.alarm_t = minf(float(robbery.get("alarm_t", 45.0)), 45.0) if float(robbery.get("alarm_t", 0.0)) > 0.0 else 45.0
		_safe_menu(b.name + " Safe", 3 if b.kind in ["casino", "bank", "pawn"] else 2, "safe_big")})
	buttons.append({"text": "Case the place (intel: closing, guards, alarm)", "fn": func() -> void:
		toast("Intel: %s closes %02d:00, keeper %s, silent alarm ~45s, cameras %s. Mask/disguise cuts ID. Stage a getaway vehicle outside." % [
			b.name, int(b.close_h) % 24, b.keeper, "yes" if b.kind in ["bank", "casino"] else "grainy"])
		_gain_skill("stealth", 3)
		close_menu()})
	show_menu("Robbery - " + b.name, "Clerk compliance, silent alarm, witness phones. Heat scales with take + violence. Fence loot at pawn/chop shop. Mask = disguise (clothing store).", buttons)

# ---- bank heist + deposit boxes
func _bank_menu() -> void:
	var buttons := []
	buttons.append({"text": "Legit banking (deposit/withdraw)", "fn": func() -> void: _atm_menu()})
	buttons.append({"text": "Loan $2,000 (repay $2,400 from bank over time, rep check)", "fn": func() -> void:
		if reputation >= 10:
			bank += 2000
			messages.append("First Palmetto Bank: loan approved. $2,400 repayment scheduled.")
			toast("Loan approved: +$2,000 banked. The bank always collects, eventually.")
		else:
			toast("Loan denied. Build reputation (10+) first.")
		_refresh_all_ui(); _bank_menu()})
	if not deposit.rented:
		buttons.append({"text": "Rent YOUR safe deposit box ($150, alias +$80)", "fn": func() -> void:
			if cash >= 150:
				cash -= 150; deposit.rented = true
				toast("Deposit box rented. Stash cash here - safe from raids/theft.")
			else: toast("Need $150.")
			_refresh_all_ui(); _bank_menu()})
	else:
		buttons.append({"text": "Your deposit box: stash $200 / withdraw $%d" % int(deposit.stash_cash), "fn": func() -> void:
			if int(deposit.stash_cash) > 0 and cash < 200:
				cash += int(deposit.stash_cash); deposit.stash_cash = 0
				toast("Withdrawn from deposit box.")
			else:
				var amt := mini(cash, 200)
				cash -= amt; deposit.stash_cash = int(deposit.stash_cash) + amt
				toast("Stashed $%d in deposit box (total $%d)." % [amt, int(deposit.stash_cash)])
			_refresh_all_ui(); _bank_menu()})
	buttons.append({"text": "HEIST: case the bank / plan the job", "fn": func() -> void: _bank_heist_menu()})
	show_menu("First Palmetto Bank", "Lobby, tellers, cameras, guards, vault, deposit box room, manager office. Legit services + a very illegal option.", buttons)

func _bank_heist_menu() -> void:
	var buttons := []
	var body := "Cooldown: %d day(s). Cased: %s. Crew: %s. Cameras: %s. Vault: %s.\nEscape routes: swamp/airboat, plane, stolen car staged outside. Hostages: optional, non-graphic, heat++." % [
		heist_cooldown, "yes" if heist.cased else "no", str(heist.crew.keys()),
		"looped" if heist.cameras_off else "LIVE", "OPEN" if heist.vault_open else "sealed"]
	if heist_cooldown > 0:
		body += "\nBank is on high alert after the last job. Wait %d day(s)." % heist_cooldown
	buttons.append({"text": "Case the bank (intel run)", "fn": func() -> void:
		heist.cased = true
		_gain_skill("stealth", 4)
		toast("Cased: vault timer, guard shifts, camera blind spots, deposit room layout. Crew up.")
		_bank_heist_menu()})
	for role in [["driver", "Milo (driver)", 500], ["lookout", "Bar lookout", 350], ["hacker", "Speakeasy hacker", 600]]:
		var r: Array = role
		if not heist.crew.has(r[0]):
			buttons.append({"text": "Recruit %s ($%d)" % [r[1], int(r[2])], "fn": func() -> void:
				if cash >= int(r[2]):
					cash -= int(r[2]); heist.crew[r[0]] = true
					toast("%s recruited for the bank job." % r[1])
				else: toast("Need $%d." % int(r[2]))
				_refresh_all_ui(); _bank_heist_menu()})
	if heist.cased and not heist.cameras_off:
		buttons.append({"text": "Disable cameras/alarm (abstract hack timing)", "fn": func() -> void:
			_start_timing("camera_hack", {}, 3 if heist.crew.has("hacker") else 4)})
	if heist.cased and heist_cooldown <= 0:
		buttons.append({"text": "START HEIST (vault drill - abstract timing)", "fn": func() -> void:
			robbery.alarm_t = 150.0 if heist.cameras_off else 75.0
			if heist.crew.has("lookout"):
				robbery.alarm_t = float(robbery.alarm_t) + 45.0
			wanted = maxi(wanted, 2)
			heat = minf(100.0, heat + 35.0)
			messages.append("NEWS: bank heist in progress at First Palmetto Bank!")
			toast("HEIST ON! Alarm clock ticking (%ds). Drill the vault (abstract step)." % int(robbery.alarm_t))
			_start_timing("vault_drill", {}, 4)})
	buttons.append({"text": "Pick OTHER deposit boxes (Expert lock, stealth/heist)", "fn": func() -> void:
		_start_lockpick({"kind": "deposit_box", "difficulty": 3, "title": "Safe deposit box"})})
	show_menu("Bank Heist Planning", body, buttons)

func _bank_vault_menu() -> void:
	var buttons := []
	buttons.append({"text": "Loot vault cash + gold", "fn": func() -> void:
		var take := rng.randi_range(4000, 9000)
		if heist.crew.size() > 0:
			take = int(take * (1.0 - 0.12 * heist.crew.size()))
		cash += take
		items.trophy = int(items.get("trophy", 0)) + 2
		heist.looted = true
		heist_cooldown = 5
		wanted = 3
		heat = 100.0
		investigation = minf(100.0, investigation + 30.0)
		messages.append("NEWS: First Palmetto Bank vault emptied! Manhunt underway. Escape via swamp/airboat/plane advised.")
		objective_pos = Vector3(345, 1, -260); has_objective = true
		objective_text = "ESCAPE: swamp/airboat/plane - lose the police waves!"
		toast("VAULT LOOTED: +$%d + gold. WANTED 3 - RUN. Crew cuts already split." % take)
		heist = {"cased": false, "crew": {}, "cameras_off": false, "vault_open": false, "looted": false}
		_refresh_all_ui(); close_menu()})
	buttons.append({"text": "Grab deposit boxes on the way out (lockpick)", "fn": func() -> void:
		_start_lockpick({"kind": "deposit_box", "difficulty": 3, "title": "Deposit box (heist)"})})
	show_menu("VAULT OPEN", "Cash, gold, documents. Police waves converging. Loot and escape - swamp, airboat or plane.", buttons)

# ---- Easter eggs / secrets
func _discover_secret(id: String, title: String) -> void:
	if secrets_found.has(id):
		return
	secrets_found[id] = title
	reputation += 1
	toast("SECRET FOUND: %s (%d/14). Logged in phone > Secrets. Rep +1." % [title, secrets_found.size()])
	messages.append("Secret discovered: " + title)
func _update_secrets_proximity(_delta: float) -> void:
	if not flipper_owned:
		return
	for s in secret_points:
		if secrets_found.has(s.id):
			continue
		var d: float = s.pos.distance_to(player.global_position)
		if d < 45.0 and rng.randf() < _delta * (1.6 - d / 45.0):
			toast("Flipper gadget beeps... secret nearby (%dm). %s" % [int(d), s.hint])
			break

func _build_secrets_and_locks() -> void:
	_build_lockpick_ui()
	# safes in businesses (interior props + interacts), gang HQ safe, hotel office safes
	for b in businesses:
		if b.kind in ["pawn", "casino", "bank", "diner", "bar", "marina", "gunstore"]:
			var spos: Vector3 = b.interior + Vector3(7.5, -0.2, -10.5)
			box(self, spos, Vector3(1.8, 1.9, 1.4), "darkgrey", true)
			cyl(self, spos + Vector3(0, 0.2, 0.78), Vector3(0.55, 0.18, 0.55), "gold").rotation.x = PI / 2.0
			label3d(self, spos + Vector3(0, 1.7, 0), "SAFE", 52, Color(1, 0.9, 0.55), true)
			var diff := 3 if b.kind in ["casino", "bank"] else 2
			add_interact(spos + Vector3(0, 0.6, 1.6), 3.2, "safe", {"title": b.name + " Safe", "difficulty": diff,
				"loot": "safe_big" if diff >= 3 else "safe_small"})
		# back doors (lockpick entry)
		if b.id != "speakeasy":
			add_interact(b.pos + Vector3(0, 1, -15.5), 3.4, "back_door", {"business": b.id})
	for h in hotels:
		var spos2: Vector3 = h.interior + Vector3(-12.5, -0.2, -12.5)
		box(self, spos2, Vector3(1.8, 1.9, 1.4), "darkgrey", true)
		label3d(self, spos2 + Vector3(0, 1.7, 0), "OFFICE SAFE", 50, Color(1, 0.9, 0.55), true)
		add_interact(spos2 + Vector3(0, 0.6, 1.6), 3.2, "safe", {"title": h.name + " Office Safe",
			"difficulty": 2, "loot": "safe_big"})
		add_interact(h.interior + Vector3(-6, 0, -13.2), 3.4, "hotel_room_lock", {"hotel": h.id})
	# gang stash safes at faction HQs
	for fid in factions.keys():
		var fpos: Vector3 = factions[fid].pos + Vector3(6, 0, -6)
		box(self, fpos + Vector3(0, 0.8, 0), Vector3(1.8, 1.7, 1.4), "black", true)
		label3d(self, fpos + Vector3(0, 2.4, 0), factions[fid].name + " STASH", 52, Color(1, 0.7, 0.6), true)
		add_interact(fpos + Vector3(0, 1, 1.6), 3.4, "gang_stash", {"faction": fid})
	# warehouse cage, police evidence, marina lockers, hangar side door, ATM smash
	var wh := _business_by_id("hangar")
	add_interact(Vector3(350, 1, 238), 4.0, "lock_point", {"kind": "cage", "difficulty": 2, "title": "Warehouse cage"})
	var police_b := _business_by_id("police")
	add_interact(police_b.interior + Vector3(7.5, 0, -10.5), 3.4, "lock_point",
		{"kind": "evidence", "difficulty": 3, "title": "Police evidence locker"})
	var marina_b := _business_by_id("marina")
	add_interact(marina_b.interior + Vector3(-7.5, 0, -10.5), 3.4, "lock_point",
		{"kind": "locker", "difficulty": 1, "title": "Marina lockers"})
	add_interact(Vector3(228, 1, 452), 4.0, "lock_point", {"kind": "hangar", "difficulty": 2, "title": "Hangar side door"})
	add_interact(Vector3(-50, 1, -128), 3.4, "atm_smash")
	# house burglary back doors (customer houses, night)
	for i in range(mini(8, customers.size())):
		var c: Dictionary = customers[i]
		add_interact(c.home + Vector3(0, 1, -18), 3.6, "house_burglary", {"customer": c.name})
	# bank vault + deposit room props/interacts inside bank interior
	var bank_b := _business_by_id("bank")
	var vpos: Vector3 = bank_b.interior + Vector3(0, 0, -12.8)
	box(self, vpos + Vector3(0, 2.2, 0), Vector3(7, 4.6, 1.0), "darkgrey", true)
	cyl(self, vpos + Vector3(0, 2.2, 0.7), Vector3(2.6, 0.4, 2.6), "gold").rotation.x = PI / 2.0
	label3d(self, vpos + Vector3(0, 5.4, 0), "VAULT", 84, Color(1, 0.9, 0.5), true)
	add_interact(vpos + Vector3(0, 1, 2.2), 4.0, "bank_vault")
	add_interact(bank_b.interior + Vector3(-7.5, 0, -10.5), 3.6, "deposit_room")
	label3d(self, bank_b.interior + Vector3(-7.5, 3.2, -12.5), "SAFE DEPOSIT BOXES", 56, Color(0.8, 0.95, 1), true)
	# ---------- Easter eggs (14)
	secret_points = [
		{"id": "golden_gator", "pos": Vector3(372, 1, -430), "hint": "Something golden glints deep in the swamp...", "title": "Golden Gator Statue"},
		{"id": "sunken_chest", "pos": Vector3(150, 1, 1310), "hint": "Bubbles off Isla Verde. Sharks guard old money.", "title": "Sunken Treasure Chest"},
		{"id": "ufo", "pos": Vector3(392, 1, 452), "hint": "Industrial fringe, night lights that aren't streetlights.", "title": "UFO Crash Site"},
		{"id": "ghost_airboat", "pos": Vector3(340, 1, -360), "hint": "In swamp fog, a fan spins with no driver...", "title": "Ghost Airboat"},
		{"id": "raccoon_king", "pos": Vector3(50, 0, 34), "hint": "Behind the diner, royalty holds court.", "title": "The Raccoon King"},
		{"id": "cartel_cache", "pos": Vector3(366, 1, -398), "hint": "Map pieces point to a hidden swamp camp.", "title": "Buried Cartel Cache"},
		{"id": "speakeasy_room", "pos": Vector3.ZERO, "hint": "The Back Room has a back-er room.", "title": "Speakeasy Second Room"},
		{"id": "sniper_nest", "pos": Vector3(24, 1, 24), "hint": "Downtown rooftop, ladder in the alley.", "title": "Rooftop Sniper Nest"},
		{"id": "underwater_cave", "pos": Vector3(452, 1, -240), "hint": "Riverbank cave mouth, dive at the marker.", "title": "Underwater Cave"},
		{"id": "theme_park", "pos": Vector3(-420, 1, 520), "hint": "Airstrip edge: Palmetto Kingdom never opened.", "title": "Abandoned Theme-Park Sign"},
		{"id": "bay", "pos": Vector3(-318, 0, 362), "hint": "A Belgian shepherd stray near the motel.", "title": "Bay the Belgian Shepherd"},
		{"id": "prudence", "pos": Vector3(-295, 0, 344), "hint": "Silver cat at the motel office. Unimpressed.", "title": "Prudence the Silver Cat"},
		{"id": "dossier", "pos": Vector3.ZERO, "hint": "Town Hall keeps a briefing dossier...", "title": "Aegis Briefing Dossier"},
		{"id": "daisy", "pos": Vector3(205, 0, -205), "hint": "In the park ash circle, one daisy. Hope.", "title": "Daisy in the Ash"},
	]
	# golden gator statue
	var gg := Node3D.new(); gg.position = Vector3(372, 0.2, -430); add_child(gg)
	box(gg, Vector3(0, 0.5, 0), Vector3(1.3, 0.8, 5.2), "gold")
	box(gg, Vector3(0, 0.6, -3.2), Vector3(1.0, 0.6, 1.6), "gold")
	label3d(gg, Vector3(0, 2.4, 0), "GOLDEN GATOR", 60, Color(1, 0.9, 0.4), true)
	add_interact(Vector3(372, 1, -427), 4.0, "secret", {"id": "golden_gator"})
	# sunken chest Isla
	box(self, Vector3(150, 0.4, 1310), Vector3(3, 1.6, 2.2), "brown", true)
	box(self, Vector3(150, 1.5, 1310), Vector3(3.2, 0.7, 2.4), "gold")
	add_interact(Vector3(150, 1, 1314), 5.0, "secret", {"id": "sunken_chest"})
	# UFO industrial fringe
	var ufo := Node3D.new(); ufo.position = Vector3(392, 0.6, 452); ufo.rotation.z = 0.28; add_child(ufo)
	cyl(ufo, Vector3(0, 0.8, 0), Vector3(11, 1.6, 11), "grey")
	ball(ufo, Vector3(0, 2.0, 0), Vector3(4.5, 2.4, 4.5), "glass")
	for i in range(6):
		var a := i * TAU / 6.0
		ball(ufo, Vector3(cos(a) * 4.6, 0.5, sin(a) * 4.6), Vector3(0.7, 0.7, 0.7), "neon_teal")
	label3d(ufo, Vector3(0, 5.2, 0), "???", 80, Color(0.6, 1, 0.9), true)
	add_interact(Vector3(392, 1, 446), 5.0, "secret", {"id": "ufo"})
	# ghost airboat (fog/night)
	var ghost := _airboat_prop(self, Vector3(340, 0.3, -360), "white")
	ghost.name = "GhostAirboat"
	add_interact(Vector3(340, 1, -354), 5.0, "secret", {"id": "ghost_airboat"})
	# raccoon king + Prudence as special animals
	var king := _spawn_animal("raccoon", Vector3(50, 0, 34), "Raccoon King")
	king.bond = 50.0
	ball(king.node, Vector3(0, 1.35, -0.55), Vector3(0.42, 0.3, 0.42), "gold")
	var prudence := _spawn_animal("cat", Vector3(-295, 0, 344), "Prudence (silver, unimpressed)")
	prudence.bond = 20.0
	# cartel map pieces
	for mp in [Vector3(-44, 1, 238), Vector3(355, 1, 74), Vector3(228, 1, 481)]:
		ball(self, mp, Vector3(0.4, 0.4, 0.4), "gold")
		add_interact(mp, 3.4, "map_piece")
	# speakeasy second room + dossier (interior interacts)
	var speak_b := _business_by_id("speakeasy")
	add_interact(speak_b.interior + Vector3(7.5, 0, -10.5), 3.6, "secret", {"id": "speakeasy_room"})
	var hall_b := _business_by_id("townhall")
	add_interact(hall_b.interior + Vector3(7.5, 0, -10.5), 3.6, "secret", {"id": "dossier"})
	# rooftop sniper nest ladder + cave + theme park sign + daisy
	label3d(self, Vector3(24, 4, 24), "LADDER ^", 60, Color(1, 0.9, 0.6), true)
	add_interact(Vector3(24, 1, 24), 3.6, "secret", {"id": "sniper_nest"})
	box(self, Vector3(452, 1.2, -240), Vector3(8, 3.4, 3), "darkgrey", true)
	label3d(self, Vector3(452, 4.6, -240), "CAVE MOUTH", 60, Color(0.7, 0.9, 1), true)
	add_interact(Vector3(446, 1, -240), 4.5, "secret", {"id": "underwater_cave"})
	label3d(self, Vector3(-420, 12, 520), "PALMETTO KINGDOM\n(never opened)", 120, Color(1, 0.6, 0.85))
	box(self, Vector3(-420, 4, 522), Vector3(1.2, 9, 1.2), "wood", true)
	add_interact(Vector3(-420, 1, 516), 4.5, "secret", {"id": "theme_park"})
	cyl(self, Vector3(205, 0.1, -205), Vector3(7, 0.18, 7), "darkgrey")
	ball(self, Vector3(205, 0.85, -205), Vector3(0.55, 0.55, 0.55), "white")
	ball(self, Vector3(205, 0.95, -205), Vector3(0.3, 0.3, 0.3), "yellow")
	cyl(self, Vector3(205, 0.4, -205), Vector3(0.09, 0.8, 0.09), "leaf2")
	add_interact(Vector3(205, 1, -202), 3.8, "secret", {"id": "daisy"})

var map_pieces := 0
func _secret_interact(id: String) -> void:
	match id:
		"golden_gator":
			if not secrets_found.has(id):
				cash += 500; items.trophy = int(items.get("trophy", 0)) + 1
				toast("Golden gator statue! A tooth pries loose (trophy) + $500 in offerings.")
			_discover_secret(id, "Golden Gator Statue")
		"sunken_chest":
			if not secrets_found.has(id):
				cash += 1500; items.valuable = int(items.get("valuable", 0)) + 3
				toast("Sunken chest: $1,500 + jewellery. The shark guard lets you live. This time.")
			_discover_secret(id, "Sunken Treasure Chest")
		"ufo":
			if not secrets_found.has(id):
				items.valuable = int(items.get("valuable", 0)) + 2
				reputation += 2
				toast("UFO crash site. Something hums. You pocket glowing scrap (valuables). Nobody will believe you.")
			_discover_secret(id, "UFO Crash Site")
		"ghost_airboat":
			if weather == "Fog" or _is_night():
				if not secrets_found.has(id):
					cash += 300
					toast("Ghost airboat drifts past, fan spinning, no driver. A wet $300 sits on the seat.")
				_discover_secret(id, "Ghost Airboat")
			else:
				toast("An old airboat hull. Come back in fog or at night...")
		"speakeasy_room":
			if not secrets_found.has(id):
				cash += 600; syringe_charges += 1
				toast("Second secret room: premium stash, $600, a syringe charge, and a note: 'Whisper was here.'")
			_discover_secret(id, "Speakeasy Second Room")
		"sniper_nest":
			if not secrets_found.has(id):
				weapons["Sniper Rifle"] = {"owned": true, "ammo": 20, "mag": 5, "condition": 100.0}
				current_weapon = "Sniper Rifle"
				_update_viewmodel()
				toast("Rooftop nest: a rare Sniper Rifle, left by someone patient. It's yours now.")
			_discover_secret(id, "Rooftop Sniper Nest")
			player.global_position = Vector3(24, 19, 24)
			toast("You climb to the rooftop. Palmetto Flats spreads out below. Jump down carefully (or don't).")
		"underwater_cave":
			if not secrets_found.has(id):
				cash += 800; items.scales = int(items.get("scales", 0)) + 4
				toast("Underwater cave: smuggler cache $800 + rare scales. Eels judge you.")
			_discover_secret(id, "Underwater Cave")
		"theme_park":
			if not secrets_found.has(id):
				reputation += 2
				toast("PALMETTO KINGDOM - 'Opening 1987!' A faded mascot gator waves forever. Rep +2 for pilgrimage.")
			_discover_secret(id, "Abandoned Theme-Park Sign")
		"dossier":
			if not secrets_found.has(id):
				reputation += 3
				investigation = maxf(0.0, investigation - 15.0)
				toast("Aegis briefing dossier: 'Director Silver Fox - eyes on, standards up.' Investigation -15, rep +3.")
				items.valuable = int(items.get("valuable", 0)) + 1
				toast("Also: Director Silver Fox suit in the dossier locker (valuable / wear with pride).")
			_discover_secret(id, "Aegis Briefing Dossier")
		"daisy":
			hope_timer = 1200.0
			stamina = max_stamina
			health = minf(100.0, health + 25.0)
			toast("One daisy in the ash. Hope. Stamina restored, health +25, hope buff active.")
			_discover_secret(id, "Daisy in the Ash")
	_refresh_all_ui()

# ---- phone pages (Wildlife / Skills / Secrets)
func _phone_wildlife_page() -> void:
	_lbl(phone_content, "WILDLIFE & FISHING - animals %d, pets %d/3, cooler %d/%d fish, rod %s" % [
		animals.size(), pets.size(), fish_cooler.size(), _cooler_capacity(), _rod_name()], 21, Color(0.65, 1, 0.75)).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl(phone_content, "Records: caught %d, hunted %d, tamed %d, vehicles stolen %d, races won %d, best stunt %d" % [
		int(wild_records.caught), int(wild_records.hunted), int(wild_records.tamed),
		int(wild_records.stolen), int(wild_records.races_won), int(wild_records.stunt_best)], 19).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if pets.is_empty():
		_lbl(phone_content, "No pets yet. Feed a dog/cat/raccoon/iguana/crow/gull repeatedly (interact) to build bond to 100%, then adopt. Bay the shepherd waits near the motel.", 19).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for a in pets:
		var pet: Dictionary = a
		_lbl(phone_content, "- %s (%s): bond %d%% hunger %d%% HP %d training %d/5 cmd %s" % [
			pet.pet_name, SPECIES[pet.species].label, int(pet.bond), int(pet.hunger), int(pet.hp),
			int(pet.training), pet.command], 20)
		var row := HBoxContainer.new(); phone_content.add_child(row)
		for cmd in ["follow", "stay", "guard"]:
			var c: String = cmd
			var b := _btn(row, c.capitalize(), 18)
			b.pressed.connect(func() -> void:
				if c == "guard" and int(pet.training) < 2:
					toast("Train %s to level 2 for guard." % pet.pet_name)
				else:
					pet.command = c
					toast("%s: %s" % [pet.pet_name, c])
				_refresh_phone())
		var feed_b := _btn(row, "Feed", 18)
		feed_b.pressed.connect(func() -> void:
			var opts := _feed_options()
			if opts.size() > 0 and _consume_feed(opts[0]):
				pet.hunger = minf(100.0, float(pet.hunger) + 45.0)
				toast("%s fed." % pet.pet_name)
			else:
				toast("No pet food/meat/fish. Pharmacy/convenience sells pet food.")
			_refresh_phone())
	_lbl(phone_content, "Cooler:", 20, Color(0.8, 0.95, 1))
	if fish_cooler.is_empty():
		_lbl(phone_content, "Empty. Fish off boat/airboat/jetski (anchored, Fish hotbar), dock, pond, swamp, Isla.", 19).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for f in fish_cooler:
		_lbl(phone_content, "- %s %.1fkg ($%d)" % [f.species, float(f.kg), int(f.value)], 19)
	_lbl(phone_content, "Trophy records:", 20, Color(1, 0.9, 0.6))
	for species_name in fish_records.keys():
		var rec: Dictionary = fish_records[species_name]
		_lbl(phone_content, "- %s: x%d, biggest %.1fkg" % [species_name, int(rec.count), float(rec.biggest)], 19)
	_lbl(phone_content, "Sell fish/meat at diner/marina, hides/feathers/scales/trophies at pawn. Cook at campfires/kitchen. Protected: panther, croc, egret, owl.", 18).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _phone_skills_page() -> void:
	_lbl(phone_content, "SKILLS (level by use)", 22, Color(0.65, 1, 0.75))
	for name in ["lockpick", "safecrack", "stealth", "driving", "fishing", "animals"]:
		_lbl(phone_content, "- %s: level %d (xp %d)%s" % [name.capitalize(), _skill_level(name),
			int(skills.get(name, 0)),
			" - hotwire skill %d" % hotwire_skill if name == "lockpick" else ""], 20)
	_lbl(phone_content, "LODGING: %s" % (("%s, %d nights left%s, stash $%d" % [
		_hotel_by_id(lodging.hotel).name, int(lodging.nights),
		" (alias)" if lodging.alias else "", int(lodging.stash_cash)]) if lodging.hotel != "" else
		"Sunset Motel room (starting base). Hotels: Palmetto Palms Motel (Motel Row), Palmetto Grand (Downtown), Riverside Palms Resort (waterfront)."), 19).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl(phone_content, "VEHICLES: boat %s, airboat %s, jetski %s tier %d, fuel %d%%, life vest %s.\nInsurance/registration: absolutely not. Chop shop scrubs plates; Sam asks no questions." % [
		"owned" if boat_owned else "-", "owned" if airboat_owned else "-",
		"owned" if jetski_owned else "-", jetski_tier, int(water_fuel),
		"worn" if life_vest else "NOT worn"], 19).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl(phone_content, "Deposit box: %s (stash $%d). Bank heist cooldown %d day(s)." % [
		"rented" if deposit.rented else "not rented", int(deposit.stash_cash), heist_cooldown], 19)

func _phone_secrets_page() -> void:
	_lbl(phone_content, "SECRETS FOUND %d/14" % secrets_found.size(), 22, Color(1, 0.9, 0.55))
	for s in secret_points:
		if secrets_found.has(s.id):
			_lbl(phone_content, "[FOUND] %s" % s.title, 20, Color(0.65, 1, 0.75))
		else:
			_lbl(phone_content, "[?] Hint: %s" % s.hint, 19).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl(phone_content, "Cartel cache map pieces: %d/3. Flipper gadget (pawn shop): %s - beeps near secrets." % [
		map_pieces, "owned" if flipper_owned else "not owned"], 19).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

# ---- save / load / reset helpers
func _wildlife_save_data() -> Dictionary:
	var pet_data := []
	for a in pets:
		pet_data.append({"species": a.species, "pet_name": a.pet_name, "bond": a.bond,
			"hunger": a.hunger, "training": a.training, "command": a.command, "hp": a.hp})
	return {"pets": pet_data, "fish_cooler": fish_cooler, "fish_records": fish_records,
		"wild_records": wild_records, "rod_tier": rod_tier, "bait_kind": bait_kind,
		"airboat_owned": airboat_owned, "jetski_owned": jetski_owned, "jetski_tier": jetski_tier,
		"water_fuel": water_fuel, "airboat_up": airboat_up, "jetski_up": jetski_up,
		"life_vest": life_vest, "hotwire_skill": hotwire_skill, "skills": skills,
		"lodging": lodging, "deposit": deposit, "secrets_found": secrets_found,
		"map_pieces": map_pieces, "flipper_owned": flipper_owned, "heist_cooldown": heist_cooldown}
func _wildlife_load_data(d: Dictionary) -> void:
	var w: Dictionary = d.get("wildlife", {})
	if w.is_empty():
		return  # v0.1 save: defaults stand, graceful
	fish_cooler = w.get("fish_cooler", [])
	fish_records = w.get("fish_records", {})
	wild_records = w.get("wild_records", wild_records)
	rod_tier = int(w.get("rod_tier", 0))
	bait_kind = str(w.get("bait_kind", "bait"))
	airboat_owned = bool(w.get("airboat_owned", false))
	jetski_owned = bool(w.get("jetski_owned", false))
	jetski_tier = int(w.get("jetski_tier", 0))
	water_fuel = float(w.get("water_fuel", 100.0))
	airboat_up = w.get("airboat_up", airboat_up)
	jetski_up = w.get("jetski_up", jetski_up)
	life_vest = bool(w.get("life_vest", false))
	hotwire_skill = int(w.get("hotwire_skill", 0))
	skills = w.get("skills", skills)
	lodging = w.get("lodging", lodging)
	deposit = w.get("deposit", deposit)
	secrets_found = w.get("secrets_found", {})
	map_pieces = int(w.get("map_pieces", 0))
	flipper_owned = bool(w.get("flipper_owned", false))
	heist_cooldown = int(w.get("heist_cooldown", 0))
	# restore pets onto matching wild animals near player
	for pd in w.get("pets", []):
		for a in animals:
			if a.species == pd.species and not a.pet and not a.dead:
				a.pet = true
				a.pet_name = str(pd.pet_name)
				a.bond = float(pd.get("bond", 100.0))
				a.hunger = float(pd.get("hunger", 80.0))
				a.training = int(pd.get("training", 0))
				a.command = str(pd.get("command", "follow"))
				a.hp = float(pd.get("hp", a.max_hp))
				a.label.text = a.pet_name + " (pet)"
				a.node.global_position = player.global_position + Vector3(3, 0, 3)
				pets.append(a)
				break
func _wildlife_reset() -> void:
	for a in animals:
		a.pet = false; a.dead = false; a.harvested = false
		a.hp = a.max_hp; a.bond = 35.0 if a.name.begins_with("Bay") else 0.0
		a.node.visible = true; a.node.rotation = Vector3.ZERO
		a.node.global_position = a.home
		a.label.text = a.name if a.name != "" else SPECIES[a.species].label
	pets.clear()
	fish_cooler.clear(); fish_records.clear()
	wild_records = {"caught": 0, "hunted": 0, "tamed": 0, "stolen": 0, "races_won": 0, "stunt_best": 0}
	rod_tier = 0; bait_kind = "bait"
	airboat_owned = false; jetski_owned = false; jetski_tier = 0; water_fuel = 100.0
	airboat_up = {"engine": false, "muffler": false, "cargo": false, "cage": false}
	jetski_up = {"engine": false, "hull": false, "storage": false}
	life_vest = false; hotwire_skill = 0
	skills = {"lockpick": 0, "safecrack": 0, "stealth": 0, "driving": 0, "fishing": 0, "animals": 0}
	lodging = {"hotel": "", "nights": 0, "alias": false, "strikes": 0, "stash_cash": 0, "stash_items": {}}
	deposit = {"rented": false, "alias": false, "stash_cash": 0, "fee_day": 0}
	secrets_found.clear(); map_pieces = 0; flipper_owned = false; heist_cooldown = 0
	heist = {"cased": false, "crew": {}, "cameras_off": false, "vault_open": false, "looted": false}
	for e in stealables:
		e.stolen = false; e.reported = false; e.driver = e.ambient
	current_vehicle_ent = {}
	parked_vehicle = {}

func _press_menu_button(substr: String) -> bool:
	for child in menu_box.get_children():
		if child is Button and substr in child.text:
			child.pressed.emit()
			return true
	return false

func _autotest_wildlife() -> void:
	print("AUTOTEST_WILDLIFE_BEGIN animals=", animals.size(), " hotels=", hotels.size(), " stealables=", stealables.size())
	cash = 20000
	items.pet_food = 10; items.lockpick = 10; items.bait = 10; items.cooler = 1
	# species presence
	var species_seen := {}
	for a in animals:
		species_seen[a.species] = int(species_seen.get(a.species, 0)) + 1
	print("AUTOTEST species=", species_seen)
	# tame Bay: feed to 100, adopt, train, guard
	var bay: Dictionary = {}
	for a in animals:
		if a.name.begins_with("Bay"):
			bay = a
	player.global_position = bay.node.global_position + Vector3(2, 0, 0)
	for i in range(4):
		_animal_menu(bay)
		_press_menu_button("Feed: Pet Food")
	print("AUTOTEST bay bond=", bay.bond)
	_animal_menu(bay)
	_press_menu_button("Adopt as pet")
	print("AUTOTEST pets=", pets.size(), " bay pet=", bay.pet)
	stamina = 100.0
	_pet_menu(bay)
	_press_menu_button("Train")
	_press_menu_button("Train")
	_pet_menu(bay)
	_press_menu_button("Command: Guard")
	print("AUTOTEST bay training=", bay.training, " command=", bay.command)
	# hunt / harvest / cook / eat
	var rabbit: Dictionary = {}
	for a in animals:
		if a.species == "rabbit":
			rabbit = a; break
	_damage_animal(rabbit, 999.0, false)
	_harvest_animal(rabbit)
	print("AUTOTEST raw_meat=", items.get("raw_meat", 0), " hide=", items.get("hide", 0))
	if int(items.get("raw_meat", 0)) == 0:
		items.raw_meat = 2
	_start_timing("cook_meat", {"where": "campfire"}, 2)
	timing.value = 50.0; _timing_tap(); timing.value = 50.0; _timing_tap()
	print("AUTOTEST cooked_meat=", items.get("cooked_meat", 0))
	health = 50.0
	_eat_item("cooked_meat")
	print("AUTOTEST health after eat=", health)
	# fishing off boat
	rod_tier = 2
	_board_watercraft("boat", Vector3(430, 0.9, 60))
	_start_fishing("boat")
	_fishing_tap()  # cast
	fishing.phase = "bite"; fishing.timer = 1.0
	_fishing_tap()  # hook
	for i in range(30):
		if fishing.phase != "reeling":
			break
		fishing.tension = 10.0
		_fishing_tap()
	print("AUTOTEST cooler after boat fishing=", fish_cooler.size(), " records=", fish_records)
	_fishing_end("")
	# sell fish at marina
	var marina_b := _business_by_id("marina")
	_sell_wildlife(marina_b)
	var cash_before_sell := cash
	_press_menu_button("Sell cooler fish")
	print("AUTOTEST fish sold cash delta=", cash - cash_before_sell, " cooler=", fish_cooler.size())
	# airboat rent/board/drive in swamp + fishing from airboat
	_watercraft_menu("shack")
	_press_menu_button("Rent AIRBOAT")
	print("AUTOTEST vehicle after airboat rent=", vehicle)
	player.global_position = Vector3(345, 0.9, -260)
	vehicle_speed = 8.0
	joy_vec = Vector2(0, -1)
	_vehicle_physics(0.5)
	joy_vec = Vector2.ZERO
	vehicle_speed = 0.0
	print("AUTOTEST airboat swamp pos=", player.global_position, " in_swamp=", _in_swamp(player.global_position))
	_start_fishing("airboat")
	_fishing_tap()
	fishing.phase = "bite"; fishing.timer = 1.0
	_fishing_tap()
	for i in range(30):
		if fishing.phase != "reeling": break
		fishing.tension = 10.0
		_fishing_tap()
	print("AUTOTEST cooler after airboat fishing=", fish_cooler.size())
	_fishing_end("")
	# jetski rent/drive/fall/remount/race
	_watercraft_menu("marina")
	_press_menu_button("Rent JETSKI")
	print("AUTOTEST vehicle jetski=", vehicle)
	vehicle_speed = 15.0
	joy_vec = Vector2(0, -1)
	_vehicle_physics(0.4)
	joy_vec = Vector2.ZERO
	_jetski_fall("Autotest fall.")
	print("AUTOTEST after fall vehicle='", vehicle, "' parked=", parked_vehicle.get("type", ""))
	if not parked_vehicle.is_empty():
		_board_watercraft("jetski", parked_vehicle.pos)
		parked_vehicle = {}
	print("AUTOTEST remounted vehicle=", vehicle)
	_start_race("jetski")
	print("AUTOTEST race active=", race.active, " buoys=", race.buoys.size())
	race.active = false
	_exit_vehicle()
	# hijack: hotwire parked car, carjack ambient, chop repaint, stolen boat
	var parked_car: Dictionary = {}
	var ambient_car: Dictionary = {}
	var dock_boat: Dictionary = {}
	for e in stealables:
		if e.type == "car" and not e.driver and parked_car.is_empty(): parked_car = e
		if e.type == "car" and e.driver and ambient_car.is_empty(): ambient_car = e
		if e.type == "boat" and not e.driver and dock_boat.is_empty(): dock_boat = e
	player.global_position = parked_car.node.global_position + Vector3(2, 1, 0)
	_start_timing("hotwire", {"ent": parked_car}, 3)
	for i in range(3):
		timing.value = 50.0; _timing_tap()
	print("AUTOTEST hotwired stolen=", parked_car.stolen, " vehicle=", vehicle)
	_chop_menu()
	_press_menu_button("Repaint")
	print("AUTOTEST after chop repaint stolen=", parked_car.stolen, " plate=", parked_car.plate)
	_exit_vehicle()
	_carjack(ambient_car)
	print("AUTOTEST carjacked stolen=", ambient_car.stolen, " vehicle=", vehicle)
	_exit_vehicle()
	_steal_vehicle_entity(dock_boat, "autotest")
	print("AUTOTEST stolen boat vehicle=", vehicle, " stolen=", dock_boat.stolen)
	_exit_vehicle()
	# hotels: rent, stash, sleep, alias
	var grand := _hotel_by_id("grand")
	_rent_room(grand, 2, false)
	print("AUTOTEST lodging=", lodging.hotel, " nights=", lodging.nights)
	_hotel_stash_menu(grand)
	_press_menu_button("Stash $200")
	print("AUTOTEST stash_cash=", lodging.stash_cash)
	var day_before := day
	_hotel_sleep(grand)
	print("AUTOTEST hotel sleep day ", day_before, "->", day, " nights=", lodging.nights)
	_rent_room(grand, 1, true)
	print("AUTOTEST alias rental=", lodging.alias, " nights=", lodging.nights)
	close_menu()
	# lockpick success + break, safe, robbery, deposit, secret
	items.lockpick = 5
	_start_lockpick({"kind": "safe", "difficulty": 1, "loot": "safe_small", "title": "Autotest Safe"})
	lockpick.angle = lockpick.sweet
	var cash_before_safe := cash
	_lockpick_turn()
	print("AUTOTEST lockpick safe cash delta=", cash - cash_before_safe, " active=", lockpick.active)
	_start_lockpick({"kind": "deposit_box", "difficulty": 3, "title": "Autotest Box"})
	lockpick.angle = clampf(float(lockpick.sweet) + 80.0, -90, 90)
	var pins_before := int(items.lockpick)
	_lockpick_turn(); _lockpick_turn(); _lockpick_turn()
	print("AUTOTEST lockpick break pins ", pins_before, "->", int(items.lockpick))
	lockpick.active = false; lock_panel.visible = false
	var diner_b := _business_by_id("diner")
	disguise_timer = 300.0
	_robbery_menu(diner_b)
	var cash_before_rob := cash
	_press_menu_button("ROB THE REGISTER")
	print("AUTOTEST robbery cash delta=", cash - cash_before_rob, " alarm_t=", robbery.alarm_t)
	robbery.alarm_t = 0.0
	_bank_menu()
	_press_menu_button("Rent YOUR safe deposit")
	_bank_menu()
	_press_menu_button("Your deposit box")
	print("AUTOTEST deposit rented=", deposit.rented, " stash=", deposit.stash_cash)
	_lockpick_target_opened({"kind": "deposit_box", "difficulty": 3, "title": "Autotest Box 2"})
	_secret_interact("daisy")
	print("AUTOTEST secrets=", secrets_found.keys(), " hope=", hope_timer > 0.0)
	# save/load with pets
	_save_game()
	bay.pet = false
	pets.clear()
	_load_game()
	print("AUTOTEST pets after save/load=", pets.size())
	print("AUTOTEST_WILDLIFE_OK animals=", animals.size(), " species=", species_seen.size(),
		" pets=", pets.size(), " cooler=", fish_cooler.size(), " secrets=", secrets_found.size())

func _screenshot_wildlife(mode: String) -> void:
	_start_game()
	heat = 0.0
	investigation = 0.0
	for pet in pets:
		pet.pet = false
		if pet.get("node"):
			pet.node.visible = false
			pet.node.global_position = Vector3(0, -50, 0)
	pets.clear()
	if hud_district:
		hud_district.visible = false
	match mode:
		"start":
			_show_start()
		"hud":
			player.global_position = Vector3(345, 2.0, -240)
			yaw = 2.6; pitch = -0.05
			toast("Palmetto Swamp - gators, egrets, airboat country.")
		"phone":
			phone_tab = "Wildlife"
			phone_panel.visible = true
			_refresh_phone()
		"phone_home":
			phone_tab = "Messages"
			phone_panel.visible = true
			_refresh_phone()
		"shop":
			_counter_menu(_business_by_id("marina"))
		"map", "map_interactive":
			phone_tab = "Map"
			phone_panel.visible = true
			map_center = Vector2(businesses[0].pos.x, businesses[0].pos.z)
			map_scale = 1.15
			_refresh_phone()
			_map_tap(Vector2(businesses[0].pos.x, businesses[0].pos.z))
			waypoint_active = true
			waypoint_pos = businesses[0].pos
			waypoint_name = businesses[0].name
			_refresh_phone()
		"settings", "settings_audio":
			phone_tab = "Settings"
			phone_panel.visible = true
			phone_panel.move_to_front()
			_refresh_phone()
			await get_tree().process_frame
			await get_tree().process_frame
			if mode == "settings_audio" and phone_audio_anchor and phone_scroll:
				phone_scroll.scroll_vertical = maxi(0, int(phone_audio_anchor.position.y) - 12)
		"phone_close":
			phone_tab = "Messages"
			phone_panel.visible = true
			phone_panel.move_to_front()
			_refresh_phone()
		"lockpick":
			items.lockpick = 5
			_start_lockpick({"kind": "safe", "difficulty": 2, "loot": "safe_big", "title": "Casino Cage Safe"})
		"fishing":
			rod_tier = 2; items.bait = 5
			_board_watercraft("airboat", Vector3(345, 0.9, -260))
			yaw = 2.8
			_start_fishing("airboat")
			_fishing_tap()
		"animals":
			player.global_position = Vector3(330, 2.2, -300)
			yaw = 2.9; pitch = -0.08
			time_hours = 10.0
		"signs_day":
			player.global_position = Vector3(-38, 2.0, 92)
			yaw = 0.25; pitch = 0.06; time_hours = 11.0
		"signs_night":
			player.global_position = Vector3(130, 2.2, 84)
			yaw = -0.38; pitch = 0.03; time_hours = 21.5
		"controls":
			player.global_position = Vector3(-330, 2.0, 366)
			yaw = 0.15; pitch = -0.05
		"interstate":
			player.global_position = Vector3(-40, 13.0, 400)
			yaw = -1.2; pitch = -0.06; time_hours = 17.5
		"eyesore":
			player.global_position = Vector3(245, 3.0, 420)
			yaw = -0.7; pitch = 0.18; time_hours = 18.5
		"hud_editor":
			player.global_position = Vector3(-330, 2.0, 366)
			yaw = 0.15; pitch = -0.05
			weapons["Pistol"] = {"owned": true, "ammo": 36, "mag": 12, "condition": 100.0}
			current_weapon = "Pistol"
			_refresh_hotbar()
			_open_hud_editor()
		"weapon":
			player.global_position = Vector3(-38, 2.0, 92)
			yaw = 0.25; pitch = 0.0; time_hours = 11.0
			weapons["Assault Rifle"] = {"owned": true, "ammo": 120, "mag": 30, "condition": 100.0}
			current_weapon = "Assault Rifle"
			_update_viewmodel()
			_refresh_hotbar()
		"hud_town":
			player.global_position = Vector3(-38, 2.0, 92)
			yaw = 0.25; pitch = 0.02; time_hours = 11.0
			weapons["Pistol"] = {"owned": true, "ammo": 36, "mag": 12, "condition": 100.0}
			current_weapon = "Pistol"
			_refresh_hotbar()
		"grow_tent", "motel_room":
			_demo_plants("motel_room")
			owned_equipment["light_led"] = 1
			owned_equipment["exhaust_filter"] = 1
			owned_equipment["co2_tank"] = 1
			_refresh_equipment_visuals()
			var o1: Vector3 = room_interiors["motel_room"].origin
			player.global_position = o1 + Vector3(-0.8, 0.7, 4.8)
			yaw = 0.5; pitch = -0.15; time_hours = 11.0
		"kitchen", "oils", "legit":
			_demo_plants("motel_room")
			var om: Vector3 = room_interiors["motel_room"].origin
			if mode == "kitchen":
				player.global_position = om + Vector3(-2.0, 0.8, 5.2)
				yaw = 1.57
			elif mode == "oils":
				player.global_position = om + Vector3(3.0, 0.8, 5.8)
				yaw = -0.84
			else:
				player.global_position = om + Vector3(0.5, 0.8, 0.8)
				yaw = PI
			pitch = -0.3; time_hours = 11.0
		"lab":
			_demo_plants("warehouse")
			equip_room = "warehouse"
			owned_equipment["fume_hood"] = 1
			owned_equipment["tablet_press"] = 1
			_refresh_equipment_visuals()
			var ow: Vector3 = room_interiors["warehouse"].origin
			player.global_position = ow + Vector3(0.4, 0.8, -2.6)
			yaw = 0.0
			pitch = -0.28; time_hours = 11.0
		"warehouse_rows":
			_demo_plants("warehouse")
			owned_equipment["light_pro"] = 1
			equip_room = "warehouse"
			_refresh_equipment_visuals()
			var o2: Vector3 = room_interiors["warehouse"].origin
			player.global_position = o2 + Vector3(-6.5, 0.9, 5.2)
			yaw = 0.28; pitch = -0.18; time_hours = 11.0
		"equipment_shop":
			_counter_menu(_business_by_id("grow"))
			_press_menu_button("Shop - buy supplies")
		"motel_ext":
			player.global_position = Vector3(-316, 2.4, 364)
			yaw = 0.42; pitch = -0.03; time_hours = 11.0
		"animal_nav", "hud_header":
			# v0.3.3: dog steering around the motel + fixed HUD header
			time_hours = 11.0
			for a in animals:
				if a.species == "dog" and not a.pet:
					a.bond = 90.0
					a.home = Vector3(-330, 0, 368)
					a.node.global_position = Vector3(-344, 0, 352)
					a.target = Vector3(-316, 0, 352)
					a.timer = 999.0
					break
			for a in animals:
				if a.species == "cat" and not a.pet:
					a.bond = 90.0
					a.home = Vector3(-330, 0, 368)
					a.node.global_position = Vector3(-336, 0, 347)
					a.target = Vector3(-320, 0, 347)
					a.timer = 999.0
					break
			player.global_position = Vector3(-330, 2.2, 372)
			yaw = 0.0; pitch = -0.06
			_update_hud()
		"vehicle":
			_car(self, Vector3(-330, 0, 352), "red", false)
			_car(self, Vector3(-339, 0, 352), "teal", false)
			player.global_position = Vector3(-324, 2.1, 362)
			yaw = 0.55; pitch = -0.13; time_hours = 11.0
		"downtown_day":
			player.global_position = Vector3(-38, 2.0, 92)
			yaw = 0.25; pitch = 0.02; time_hours = 11.0
		"hotel":
			player.global_position = Vector3(0, 2.0, -62)
			yaw = 3.14; pitch = 0.02
		_:
			player.global_position = Vector3(-330, 2.0, 366)
			yaw = 0.15; pitch = -0.08
	player.set_physics_process(false)
	vel_y = 0.0
	await get_tree().create_timer(2.2).timeout
	var img := get_viewport().get_texture().get_image()
	var path := OS.get_user_data_dir() + "/screenshot-" + mode + ".png"
	img.save_png(path)
	print("SCREENSHOT_SAVED ", path, " size=", img.get_size())
	get_tree().quit()

# ================================================================ v0.2 UI OVERHAUL
# Florida-noir / tycoon: dark glass panels, sunset-gold accent, teal secondary.
var ui_settings := {"scale": 1.0, "opacity": 0.92, "left_handed": false, "colourblind_heat": false, "text_size": 1.12, "look_sens": 2.6, "deadzone": 0.18, "invert_y": false, "gyro": false, "aim_assist": 0.5, "auto_sprint": false, "ads_toggle": true, "hud_labels": true, "hud_preset": "CoD-style", "gfx_preset": "Balanced", "fov": 60.0, "fps_counter": false, "frame_cap": 0, "vol_master": 0.9, "vol_sfx": 0.85, "vol_ambient": 0.6, "mute": false}
var hud_health: ProgressBar
var vignette: ColorRect
var floater_label: Label
var save_label: Label
var banner_label: Label
var last_cash_ui := -999999
var last_rank_ui := ""
var action_box: VBoxContainer
const UI_ACCENT := Color(1.0, 0.72, 0.25)
const UI_TEAL := Color(0.25, 0.9, 0.82)
const UI_PANEL := Color(0.045, 0.09, 0.11, 0.92)
const UI_CARD := Color(0.09, 0.16, 0.19, 0.94)

func _style(bg: Color, border: Color, radius: int, border_w := 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 16; sb.content_margin_right = 16
	sb.content_margin_top = 12; sb.content_margin_bottom = 12
	return sb

func _build_feedback_ui() -> void:
	vignette = ColorRect.new()
	vignette.color = Color(0.85, 0.08, 0.05, 0.0)
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(vignette)
	floater_label = _lbl(ui, "", 30, Color(0.55, 1, 0.6))
	floater_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	floater_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	floater_label.anchor_left = 0.06; floater_label.anchor_right = 0.4
	floater_label.offset_top = 118
	save_label = _lbl(ui, "SAVED", 18, UI_TEAL)
	save_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	save_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	save_label.anchor_left = 1; save_label.anchor_right = 1
	save_label.offset_left = -120; save_label.offset_right = -18
	save_label.offset_top = 200
	save_label.modulate.a = 0.0
	banner_label = _lbl(ui, "", 42, UI_ACCENT)
	banner_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_label.anchor_left = 0.15; banner_label.anchor_right = 0.85
	banner_label.offset_top = 168
	banner_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	banner_label.clip_text = true
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_label.modulate.a = 0.0
	fps_label = _lbl(ui, "", 20, Color(0.7, 1, 0.8))
	fps_label.anchor_left = 1; fps_label.anchor_right = 1
	fps_label.offset_left = -170; fps_label.offset_right = -18
	fps_label.offset_top = 238
	fps_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_label.visible = false
	_apply_ui_settings()

func _flash_vignette(strength := 0.42) -> void:
	if vignette == null:
		return
	vignette.color.a = strength
	var tw := create_tween()
	tw.tween_property(vignette, "color:a", 0.0, 0.7)

func _money_floater(delta_cash: int) -> void:
	if floater_label == null or delta_cash == 0:
		return
	floater_label.text = ("+$%d" if delta_cash > 0 else "-$%d") % absi(delta_cash)
	floater_label.add_theme_color_override("font_color",
		Color(0.55, 1, 0.6) if delta_cash > 0 else Color(1, 0.55, 0.45))
	floater_label.modulate.a = 1.0
	floater_label.offset_top = 118
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(floater_label, "offset_top", 82.0, 1.1)
	tw.tween_property(floater_label, "modulate:a", 0.0, 1.1)

func _rank_banner(rank_name: String) -> void:
	if banner_label == null:
		return
	banner_label.text = "RANK UP: " + rank_name.to_upper()
	banner_label.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(banner_label, "modulate:a", 0.0, 0.8)

func _save_indicator() -> void:
	if save_label == null:
		return
	save_label.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.2)
	tw.tween_property(save_label, "modulate:a", 0.0, 0.6)

var fps_label: Label
func _apply_graphics() -> void:
	var preset := str(ui_settings.get("gfx_preset", "Balanced"))
	var vp := get_viewport()
	match preset:
		"Performance":
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.scaling_3d_scale = 0.75
			if sun: sun.directional_shadow_max_distance = 90.0
			if world_env: world_env.environment.glow_enabled = false
		"High":
			vp.msaa_3d = Viewport.MSAA_4X
			vp.scaling_3d_scale = 1.0
			if sun: sun.directional_shadow_max_distance = 260.0
			if world_env: world_env.environment.glow_enabled = true
		_:
			vp.msaa_3d = Viewport.MSAA_2X
			vp.scaling_3d_scale = 0.9
			if sun: sun.directional_shadow_max_distance = 180.0
			if world_env: world_env.environment.glow_enabled = true
	Engine.max_fps = int(ui_settings.get("frame_cap", 0))
	if camera:
		camera.fov = float(ui_settings.get("fov", 60.0))
	if fps_label:
		fps_label.visible = bool(ui_settings.get("fps_counter", false))

func _apply_ui_settings() -> void:
	get_window().content_scale_factor = float(ui_settings.scale)
	_apply_graphics()
	if hotbar_box:
		hotbar_box.modulate.a = float(ui_settings.opacity)
	_apply_hud_layout()

# ================================================================ v0.2.1 HUD PRESET EDITOR
var hud_buttons := {}
var hud_layout := {}
var hud_editing := false
var hud_selected := "fire"
var weapon_card: Control
var hud_editor_panel: PanelContainer
var hud_editor_overlay: Control
var hud_editor_title: Label
var hud_scale_slider: HSlider
var hud_opacity_slider: HSlider
var _hud_drag_id := ""
var _hud_drag_off := Vector2.ZERO
var _hud_pinch := {}
const HUD_LAYOUT_PATH := "user://standard_issue_hud.json"

func _apply_hud_layout() -> void:
	if hud_layout.is_empty():
		hud_layout = _hud_default_layout()
	var vp := get_viewport().get_visible_rect().size
	if vp.x < 10.0:
		vp = Vector2(1280, 720)
	var unit := vp.y / 720.0
	var labels_on: bool = ui_settings.get("hud_labels", true)
	for id in hud_layout.keys():
		var e: Array = hud_layout[id]
		var d := _hud_base_size(id) * float(e[2]) * unit
		var center := Vector2(float(e[0]) * vp.x, float(e[1]) * vp.y)
		center.x = clampf(center.x, d * 0.5 + 4.0, vp.x - d * 0.5 - 4.0)
		center.y = clampf(center.y, d * 0.5 + 4.0, vp.y - d * 0.5 - 4.0)
		var ctl: Control = null
		if id == "joystick":
			ctl = joy_base
		elif hud_buttons.has(id):
			ctl = hud_buttons[id]
		if ctl == null:
			continue
		ctl.set_anchors_preset(Control.PRESET_TOP_LEFT)
		ctl.position = center - Vector2(d, d) * 0.5
		ctl.size = Vector2(d, d)
		ctl.modulate.a = clampf(float(e[3]) * float(ui_settings.get("opacity", 0.92)), 0.15, 1.0)
		if ctl is CircleButton:
			var cb := ctl as CircleButton
			cb.show_caption = labels_on and id in ["interact", "phone"]
			if id == "sprint":
				cb.active_state = sprint_lock
			if id == "crouch":
				cb.active_state = sneaking
			if id == "prone":
				cb.active_state = prone
			if id == "ads":
				cb.active_state = ads_active
			cb.queue_redraw()
	if joy_base:
		joy_base.queue_redraw()
	if weapon_card:
		weapon_card.queue_redraw()

func _save_hud_layout_file() -> void:
	var f := FileAccess.open(HUD_LAYOUT_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"layout": hud_layout, "preset": ui_settings.get("hud_preset", "CoD-style"),
			"labels": ui_settings.get("hud_labels", true),
			"vol_master": float(ui_settings.get("vol_master", 0.9)),
			"vol_sfx": float(ui_settings.get("vol_sfx", 0.85)),
			"vol_ambient": float(ui_settings.get("vol_ambient", 0.6)),
			"mute": bool(ui_settings.get("mute", false))}))
		f.close()

func _load_hud_layout_file() -> void:
	if not FileAccess.file_exists(HUD_LAYOUT_PATH):
		return
	var f := FileAccess.open(HUD_LAYOUT_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var lay: Dictionary = parsed.get("layout", {})
	for id in lay.keys():
		if hud_layout.has(id) and lay[id] is Array and lay[id].size() >= 4:
			hud_layout[id] = [float(lay[id][0]), float(lay[id][1]), float(lay[id][2]), float(lay[id][3])]
	ui_settings.hud_preset = str(parsed.get("preset", "CoD-style"))
	ui_settings.hud_labels = bool(parsed.get("labels", true))
	ui_settings.vol_master = clampf(float(parsed.get("vol_master", 0.9)), 0.0, 1.0)
	ui_settings.vol_sfx = clampf(float(parsed.get("vol_sfx", 0.85)), 0.0, 1.0)
	ui_settings.vol_ambient = clampf(float(parsed.get("vol_ambient", 0.6)), 0.0, 1.0)
	ui_settings.mute = bool(parsed.get("mute", false))

func _apply_hud_preset(preset: String) -> void:
	ui_settings.hud_preset = preset
	hud_layout = _hud_default_layout()
	match preset:
		"Minimal":
			for id in hud_layout.keys():
				hud_layout[id][2] = 0.78
				hud_layout[id][3] = 0.6
			hud_layout.fire[2] = 0.92
			ui_settings.hud_labels = false
		"Left-handed":
			for id in hud_layout.keys():
				hud_layout[id][0] = 1.0 - float(hud_layout[id][0])
			ui_settings.left_handed = true
		"Default", "CoD-style":
			ui_settings.left_handed = false
			ui_settings.hud_labels = true
	_apply_hud_layout()
	_save_hud_layout_file()
	if hud_editor_title:
		_refresh_hud_editor()

func _build_hud_editor() -> void:
	hud_editor_overlay = Control.new()
	hud_editor_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_editor_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	hud_editor_overlay.visible = false
	hud_editor_overlay.gui_input.connect(_hud_editor_input)
	ui.add_child(hud_editor_overlay)
	hud_editor_panel = _panel(ui, Vector4(0.27, 0.02, 0.73, 0.02), Vector4(0, 0, 0, 252))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	hud_editor_panel.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	v.add_child(top)
	var exitb := _btn(top, "EXIT", 20)
	exitb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exitb.pressed.connect(func() -> void: _close_hud_editor(false))
	var doneb := _btn(top, "DONE", 20)
	doneb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	doneb.pressed.connect(func() -> void: _close_hud_editor(true))
	hud_editor_title = _lbl(v, "HUD PRESET — CoD-style", 22, UI_ACCENT)
	hud_editor_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var presets := HBoxContainer.new()
	presets.add_theme_constant_override("separation", 6)
	v.add_child(presets)
	for p in ["Default", "CoD-style", "Minimal", "Left-handed"]:
		var pn: String = p
		var pb := _btn(presets, pn, 16)
		pb.custom_minimum_size = Vector2(0, 46)
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.pressed.connect(func() -> void: _apply_hud_preset(pn))
	_lbl(v, "Drag any button. Pinch or slide to resize the selected one.", 16, Color(0.85, 0.9, 0.85)).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var srow := HBoxContainer.new(); v.add_child(srow)
	_lbl(srow, "Size", 17)
	hud_scale_slider = HSlider.new()
	hud_scale_slider.min_value = 0.55; hud_scale_slider.max_value = 1.6; hud_scale_slider.step = 0.02
	hud_scale_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_scale_slider.custom_minimum_size.y = 40
	srow.add_child(hud_scale_slider)
	hud_scale_slider.value_changed.connect(func(val: float) -> void:
		if hud_layout.has(hud_selected):
			hud_layout[hud_selected][2] = val
			_apply_hud_layout())
	var orow := HBoxContainer.new(); v.add_child(orow)
	_lbl(orow, "Opacity", 17)
	hud_opacity_slider = HSlider.new()
	hud_opacity_slider.min_value = 0.25; hud_opacity_slider.max_value = 1.0; hud_opacity_slider.step = 0.02
	hud_opacity_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_opacity_slider.custom_minimum_size.y = 40
	orow.add_child(hud_opacity_slider)
	hud_opacity_slider.value_changed.connect(func(val: float) -> void:
		if hud_layout.has(hud_selected):
			hud_layout[hud_selected][3] = val
			_apply_hud_layout())
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 6)
	v.add_child(brow)
	var labb := _btn(brow, "Labels: ON", 16)
	labb.name = "HudLabelsBtn"
	labb.custom_minimum_size = Vector2(0, 46)
	labb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	labb.pressed.connect(func() -> void:
		ui_settings.hud_labels = not ui_settings.get("hud_labels", true)
		_apply_hud_layout(); _refresh_hud_editor())
	var resetb := _btn(brow, "Reset layout", 16)
	resetb.custom_minimum_size = Vector2(0, 46)
	resetb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resetb.pressed.connect(func() -> void: _apply_hud_preset(str(ui_settings.get("hud_preset", "CoD-style"))))
	hud_editor_panel.visible = false

func _open_hud_editor() -> void:
	hud_editing = true
	phone_panel.visible = false
	pause_panel.visible = false
	if btn_interact:
		btn_interact.visible = true
	hud_editor_overlay.visible = true
	hud_editor_panel.visible = true
	_refresh_hud_editor()
	toast("HUD editor: drag buttons, pinch/slider resizes selected.")

func _close_hud_editor(save_it: bool) -> void:
	hud_editing = false
	hud_editor_overlay.visible = false
	hud_editor_panel.visible = false
	if save_it:
		_save_hud_layout_file()
		_save_game()
		toast("HUD layout saved.")
	else:
		hud_layout = _hud_default_layout()
		_load_hud_layout_file()
		_apply_hud_layout()
	_update_prompt()

func _refresh_hud_editor() -> void:
	if hud_editor_title == null:
		return
	hud_editor_title.text = "HUD PRESET — %s  ·  selected: %s" % [str(ui_settings.get("hud_preset", "CoD-style")), hud_selected]
	if hud_layout.has(hud_selected):
		hud_scale_slider.set_value_no_signal(float(hud_layout[hud_selected][2]))
		hud_opacity_slider.set_value_no_signal(float(hud_layout[hud_selected][3]))
	var labb := hud_editor_panel.find_child("HudLabelsBtn", true, false) as Button
	if labb:
		labb.text = "Labels: " + ("ON" if ui_settings.get("hud_labels", true) else "OFF")

func _hud_editor_input(event: InputEvent) -> void:
	var vp := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_hud_pinch[t.index] = t.position
			if _hud_pinch.size() == 1:
				_hud_editor_pick(t.position)
		else:
			_hud_pinch.erase(t.index)
			if _hud_pinch.is_empty():
				_hud_drag_id = ""
		hud_editor_overlay.accept_event()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		var before := _hud_pinch.duplicate()
		_hud_pinch[d.index] = d.position
		if _hud_pinch.size() >= 2 and before.size() >= 2:
			var pts := before.values()
			var pts2 := _hud_pinch.values()
			var dist0: float = (pts[0] as Vector2).distance_to(pts[1])
			var dist1: float = (pts2[0] as Vector2).distance_to(pts2[1])
			if dist0 > 8.0 and hud_layout.has(hud_selected):
				hud_layout[hud_selected][2] = clampf(float(hud_layout[hud_selected][2]) * dist1 / dist0, 0.55, 1.6)
				_apply_hud_layout(); _refresh_hud_editor()
		elif _hud_drag_id != "":
			_hud_editor_move(d.position, vp)
		hud_editor_overlay.accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == -2:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_hud_editor_pick(mb.position)
			else:
				_hud_drag_id = ""
			hud_editor_overlay.accept_event()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.device == -2:
			return
		if _hud_drag_id != "" and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_hud_editor_move(mm.position, vp)
			hud_editor_overlay.accept_event()

func _hud_editor_pick(pos: Vector2) -> void:
	var best := ""
	var best_d := 1e9
	for id in hud_layout.keys():
		var ctl: Control = joy_base if id == "joystick" else hud_buttons.get(id)
		if ctl == null or not ctl.visible:
			continue
		var center := ctl.position + ctl.size * 0.5
		var dist := pos.distance_to(center)
		if dist < ctl.size.x * 0.62 and dist < best_d:
			best_d = dist
			best = id
			_hud_drag_off = center - pos
	if best != "":
		hud_selected = best
		_hud_drag_id = best
		_refresh_hud_editor()

func _hud_editor_move(pos: Vector2, vp: Vector2) -> void:
	if not hud_layout.has(_hud_drag_id):
		return
	var center := pos + _hud_drag_off
	hud_layout[_hud_drag_id][0] = clampf(center.x / vp.x, 0.02, 0.98)
	hud_layout[_hud_drag_id][1] = clampf(center.y / vp.y, 0.03, 0.97)
	_apply_hud_layout()

func _hud_buttons_inside_viewport() -> bool:
	var vp := get_viewport().get_visible_rect().size
	for id in hud_buttons.keys():
		var ctl: Control = hud_buttons[id]
		if ctl.position.x < -0.5 or ctl.position.y < -0.5:
			return false
		if ctl.position.x + ctl.size.x > vp.x + 0.5 or ctl.position.y + ctl.size.y > vp.y + 0.5:
			return false
	if joy_base.position.x < -0.5 or joy_base.position.y + joy_base.size.y > vp.y + 0.5:
		return false
	return true

func _phone_settings_page() -> void:
	_lbl(phone_content, "SETTINGS - UI & ACCESSIBILITY", 22, UI_ACCENT)
	var hudb := _btn(phone_content, "HUD PRESET EDITOR - drag / resize / opacity", 21)
	hudb.pressed.connect(func() -> void: _open_hud_editor())
	_lbl(phone_content, "HUD preset: %s (Default / CoD-style / Minimal / Left-handed in editor)" % str(ui_settings.get("hud_preset", "CoD-style")), 19)
	var labb2 := _btn(phone_content, "Button labels (Interact/Phone): " + ("ON" if ui_settings.get("hud_labels", true) else "OFF"), 20)
	labb2.pressed.connect(func() -> void:
		ui_settings.hud_labels = not ui_settings.get("hud_labels", true)
		_apply_hud_layout(); _save_hud_layout_file(); _refresh_phone())
	_lbl(phone_content, "UI scale: %.2f (applies immediately)" % float(ui_settings.scale), 20)
	var row := HBoxContainer.new(); phone_content.add_child(row)
	for step in [-0.1, 0.1]:
		var st: float = step
		var b := _btn(row, "Scale " + ("-" if st < 0 else "+"), 20)
		b.pressed.connect(func() -> void:
			ui_settings.scale = clampf(float(ui_settings.scale) + st, 0.75, 1.35)
			_apply_ui_settings(); _refresh_phone())
	_lbl(phone_content, "Button opacity: %d%%" % int(float(ui_settings.opacity) * 100), 20)
	var row2 := HBoxContainer.new(); phone_content.add_child(row2)
	for step2 in [-0.1, 0.1]:
		var st2: float = step2
		var b2 := _btn(row2, "Opacity " + ("-" if st2 < 0 else "+"), 20)
		b2.pressed.connect(func() -> void:
			ui_settings.opacity = clampf(float(ui_settings.opacity) + st2, 0.35, 1.0)
			_apply_ui_settings(); _refresh_phone())
	var lh := _btn(phone_content, "Left-handed layout: " + ("ON" if ui_settings.left_handed else "OFF"), 20)
	lh.pressed.connect(func() -> void:
		_apply_hud_preset("Default" if ui_settings.left_handed else "Left-handed")
		_refresh_phone())
	var cb := _btn(phone_content, "Colourblind-safe heat (blue/orange + stars): " + ("ON" if ui_settings.colourblind_heat else "OFF"), 20)
	cb.pressed.connect(func() -> void:
		ui_settings.colourblind_heat = not ui_settings.colourblind_heat
		_refresh_phone(); _update_hud())
	phone_audio_anchor = _lbl(phone_content, "AUDIO (v0.5 - every sound is synthesised at runtime)", 22, UI_ACCENT)
	for spec in [["vol_master", "Master volume", "Master"], ["vol_sfx", "Sound effects", "SFX"], ["vol_ambient", "Ambience", "Ambient"]]:
		var akey: String = spec[0]
		var alabel: String = spec[2]
		_lbl(phone_content, "%s: %d%%" % [spec[1], int(round(float(ui_settings.get(akey, 0.8)) * 100.0))], 20)
		var arow := HBoxContainer.new(); phone_content.add_child(arow)
		for astep in [-0.1, 0.1]:
			var ast: float = astep
			var ab := _btn(arow, alabel + " " + ("-" if ast < 0 else "+"), 20)
			ab.pressed.connect(func() -> void:
				ui_settings[akey] = clampf(float(ui_settings.get(akey, 0.8)) + ast, 0.0, 1.0)
				_apply_audio_settings(); _save_hud_layout_file(); _refresh_phone())
	var muteb := _btn(phone_content, "Mute all audio: " + ("ON" if ui_settings.get("mute", false) else "OFF"), 20)
	muteb.pressed.connect(func() -> void:
		ui_settings.mute = not ui_settings.get("mute", false)
		_apply_audio_settings(); _save_hud_layout_file(); _refresh_phone())
	var testb := _btn(phone_content, "TEST SOUND (gunshot + pickup + click)", 20)
	testb.pressed.connect(func() -> void:
		_sfx("shot_pistol", 0.0, 1.0)
		_sfx("pickup", -2.0, 1.0)
		_ui_sfx("ui_tick", -2.0))
	_lbl(phone_content, "Three buses under Master: SFX (weapons, footsteps, engines, sirens), UI (menus, phone), Ambient (birds, crickets, swamp, rain, thunder). Volumes save with the HUD layout.", 18).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl(phone_content, "GRAPHICS (v0.3 overhaul)", 22, UI_ACCENT)
	var gfxb := _btn(phone_content, "Quality preset: " + str(ui_settings.get("gfx_preset", "Balanced")) + " (tap to cycle)", 20)
	gfxb.pressed.connect(func() -> void:
		var order := ["Performance", "Balanced", "High"]
		var cur := order.find(str(ui_settings.get("gfx_preset", "Balanced")))
		ui_settings.gfx_preset = order[(cur + 1) % 3]
		_apply_graphics(); _refresh_phone())
	_lbl(phone_content, "Performance: no MSAA, 75% render scale, short shadows. Balanced: 2x MSAA, 90%% scale. High: 4x MSAA, full scale, long shadows + glow.", 18).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl(phone_content, "Camera FOV: %d deg vertical (60 default - wider = more edge skew on ultrawide)" % int(float(ui_settings.get("fov", 60.0))), 20)
	var fov_row := HBoxContainer.new(); phone_content.add_child(fov_row)
	for step3 in [-4.0, 4.0]:
		var st3: float = step3
		var fb := _btn(fov_row, "FOV " + ("-" if st3 < 0 else "+"), 20)
		fb.pressed.connect(func() -> void:
			ui_settings.fov = clampf(float(ui_settings.get("fov", 60.0)) + st3, 48.0, 78.0)
			_apply_graphics(); _refresh_phone())
	var fpsb := _btn(phone_content, "FPS counter: " + ("ON" if ui_settings.get("fps_counter", false) else "OFF"), 20)
	fpsb.pressed.connect(func() -> void:
		ui_settings.fps_counter = not ui_settings.get("fps_counter", false)
		_apply_graphics(); _refresh_phone())
	var capb := _btn(phone_content, "Frame cap: " + ("unlimited" if int(ui_settings.get("frame_cap", 0)) == 0 else str(int(ui_settings.frame_cap)) + " fps"), 20)
	capb.pressed.connect(func() -> void:
		var caps := [0, 30, 60, 90, 120]
		var cur2 := caps.find(int(ui_settings.get("frame_cap", 0)))
		ui_settings.frame_cap = caps[(cur2 + 1) % caps.size()]
		_apply_graphics(); _refresh_phone())
	_lbl(phone_content, "CONTROLS (CoD-style + controller)", 22, UI_ACCENT)
	for opt in [["look_sens", "Look sensitivity", 0.4], ["deadzone", "Stick deadzone", 0.04], ["aim_assist", "Aim assist", 0.15]]:
		var key: String = opt[0]
		_lbl(phone_content, "%s: %.2f" % [opt[1], float(ui_settings.get(key, 0.0))], 20)
		var r := HBoxContainer.new(); phone_content.add_child(r)
		for step in [-float(opt[2]), float(opt[2])]:
			var st: float = step
			var bb := _btn(r, "-" if st < 0 else "+", 22)
			bb.pressed.connect(func() -> void:
				ui_settings[key] = clampf(float(ui_settings.get(key, 0.0)) + st, 0.0, 5.0)
				_refresh_phone())
	for toggle in [["invert_y", "Invert Y"], ["gyro", "Gyroscope aim"], ["auto_sprint", "Auto-sprint"], ["ads_toggle", "ADS tap-toggle (off = hold)"]]:
		var tkey: String = toggle[0]
		var tb := _btn(phone_content, "%s: %s" % [toggle[1], "ON" if ui_settings.get(tkey, false) else "OFF"], 20)
		tb.pressed.connect(func() -> void:
			ui_settings[tkey] = not ui_settings.get(tkey, false)
			_refresh_phone())
	_lbl(phone_content, "Controller: " + (pad_name + _pad_glyphs() if pad_connected else "none connected - pair Bluetooth/USB pad, hot-plug works. A jump, X interact/reload, B crouch/slide, Y swap, LB throw, RB melee, LT ADS, RT fire, d-pad phone/fish/wheel, sticks move/look, click stick sprint."), 19).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl(phone_content, "Controls: left stick move (edge=sprint), drag right look, round Interact button does labelled action, Fish slot casts off boat/airboat/jetski/dock, weapon hotbar opens wheel, Phone apps above. Desktop: WASD+mouse, E, Space, Shift, Ctrl sneak, Tab phone, Q weapon, R reload, Esc pause.", 18).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _weapon_wheel() -> void:
	var buttons := []
	for wname in weapons.keys():
		var wn: String = wname
		var w: Dictionary = weapons[wn]
		buttons.append({"text": "%s%s  ammo %s  condition %d%%" % [
			">> " if wn == current_weapon else "", wn,
			"inf" if int(w.get("ammo", -1)) < 0 else "%d/%d" % [int(w.get("mag", 0)), int(w.get("ammo", 0))],
			int(w.get("condition", 100.0))],
			"fn": func() -> void:
				current_weapon = wn
				_update_viewmodel()
				_refresh_hotbar()
				toast("Weapon: %s" % wn)
				close_menu()})
	show_menu("Weapon Wheel", "Tap a weapon. FIRE button shoots, Reload tops up. Hunting animals + combat share this arsenal.", buttons)

func _how_to_play() -> void:
	show_menu("How to Play - Standard Issue v0.3.1",
		"GROW -> dry/cure -> package/mix/craft -> sell -> reinvest. Watch heat, curfew 22:00, sleep to save.\n\nWILDLIFE: feed strays to tame pets (Bay the shepherd at the motel), hunt/harvest/cook at campfires, protected species cost fines.\nFISHING: Fish hotbar off boat/airboat/jetski (anchored) or dock/pond/swamp spots. Cast, hook the dip, reel in rhythm.\nSWAMP + AIRBOAT: Palmetto Swamp NE, Gator Gus shack + marina rent/buy airboats and jetskis, tours/charters/races.\nCRIME: carjack/hotwire/lockpick vehicles, chop shop scrubs plates, rob registers/safes, bank heist + deposit boxes.\nHOTELS: Palms Motel, Palmetto Grand, Riverside Resort - rent, stash, shower, sleep, buy as fronts.\nLOCKPICKING: rotate pick to sweet spot, turn tension, don't snap pins. Secrets hide everywhere (phone > Secrets).",
		[{"text": "Got it - back", "fn": func() -> void: close_menu()}])

# ================================================================ P0 PLAYTEST FIXES
# Ian v0.1 playtest: portrait launch, fall-through interiors, tiny text,
# CoD Mobile controls, controller support.
var ads_active := false
var prone := false
var sprint_lock := false
var slide_timer := 0.0
var last_safe_pos := Vector3(-330, 1, 366)
var last_player_pos := Vector3.ZERO
var pad_connected := false
var pad_name := ""
var pad_prev := {}
var layout_edit := false

func _pad_glyphs() -> String:
	if not pad_connected:
		return ""
	var n := pad_name.to_lower()
	if "playstation" in n or "dualshock" in n or "dualsense" in n or "sony" in n:
		return " [PS pad: Cross jump, Square reload/interact, Circle crouch, Triangle swap, L2 ADS, R2 fire]"
	return " [Xbox pad: A jump, X reload/interact, B crouch, Y swap, LT ADS, RT fire]"

func _setup_controller() -> void:
	# Menu/phone/minigame navigation actions (d-pad + left stick + A/B)
	var nav := {"ui_accept": [JOY_BUTTON_A], "ui_cancel": [JOY_BUTTON_B],
		"ui_up": [JOY_BUTTON_DPAD_UP], "ui_down": [JOY_BUTTON_DPAD_DOWN],
		"ui_left": [JOY_BUTTON_DPAD_LEFT], "ui_right": [JOY_BUTTON_DPAD_RIGHT]}
	for action in nav.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for btn in nav[action]:
			var ev := InputEventJoypadButton.new()
			ev.button_index = btn
			InputMap.action_add_event(action, ev)
	Input.joy_connection_changed.connect(func(device: int, connected: bool) -> void:
		pad_connected = connected
		pad_name = Input.get_joy_name(device) if connected else ""
		toast(("Controller connected: " + pad_name + _pad_glyphs()) if connected else "Controller disconnected - touch controls active."))
	var pads := Input.get_connected_joypads()
	if pads.size() > 0:
		pad_connected = true
		pad_name = Input.get_joy_name(pads[0])

func _pad_pressed(btn: int) -> bool:
	var now := Input.is_joy_button_pressed(0, btn)
	var was: bool = pad_prev.get(btn, false)
	pad_prev[btn] = now
	return now and not was

func _rumble(weak := 0.5, strong := 0.35, dur := 0.12) -> void:
	if pad_connected:
		Input.start_joy_vibration(0, weak, strong, dur)

func _poll_controller(delta: float) -> void:
	if not pad_connected or not started:
		return
	var dz := float(ui_settings.get("deadzone", 0.18))
	var lx := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	var ly := Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
	if Vector2(lx, ly).length() > dz and vehicle == "":
		joy_vec = Vector2(lx, ly)
		if Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_STICK):
			sprint_lock = true
	elif joy_vec.length() > 0.01 and Input.get_connected_joypads().size() > 0 and _touch_joy_idle():
		pass  # touch joystick owns joy_vec when pad stick centred
	var rx := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	var ry := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if Vector2(rx, ry).length() > dz and not _menu_open():
		var sens := float(ui_settings.get("look_sens", 2.6)) * (0.55 if ads_active else 1.0)
		yaw -= rx * sens * delta
		pitch = clampf(pitch - ry * sens * delta * (-1.0 if ui_settings.get("invert_y", false) else 1.0), -1.25, 1.25)
	# triggers: LT ADS, RT fire
	ads_active = Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) > 0.35 or ads_active and _ads_touch_held
	if Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.35 and not _menu_open():
		firing = true
		_fire_weapon()
		_rumble(0.45, 0.3, 0.08)
	elif not _fire_touch_held:
		firing = false
	if _menu_open() or fishing.active or timing.active or lockpick.active:
		# minigames on pad: A = tap/tension/hook, LB/RB rotate pick
		if _pad_pressed(JOY_BUTTON_A):
			if fishing.active: _fishing_tap()
			elif timing.active: _timing_tap()
			elif lockpick.active: _lockpick_turn()
		if lockpick.active:
			if Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER):
				lockpick.angle = clampf(float(lockpick.angle) - 55.0 * delta, -90, 90); _lockpick_refresh()
			if Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER):
				lockpick.angle = clampf(float(lockpick.angle) + 55.0 * delta, -90, 90); _lockpick_refresh()
		# B/Circle = Back, handled centrally in _input/_handle_back
		if phone_panel.visible and phone_tab == "Map":
			var pan := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
			if pan.length() > dz:
				map_center += pan * 420.0 * delta / maxf(map_scale, 0.25)
				_clamp_map_center()
				if full_map_control: full_map_control.queue_redraw()
			if Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER):
				map_scale = clampf(map_scale * (1.0 - delta * 1.6), 0.25, 6.0)
				if full_map_control: full_map_control.queue_redraw()
			if Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER):
				map_scale = clampf(map_scale * (1.0 + delta * 1.6), 0.25, 6.0)
				if full_map_control: full_map_control.queue_redraw()
			if _pad_pressed(JOY_BUTTON_A):
				_map_tap(map_center)
		return
	if _pad_pressed(JOY_BUTTON_A): _jump()
	if _pad_pressed(JOY_BUTTON_X):
		if current_interact.is_empty(): _reload_weapon()
		else: _do_current_interact()
	if _pad_pressed(JOY_BUTTON_B): _toggle_crouch()
	if _pad_pressed(JOY_BUTTON_Y): _cycle_weapon()
	if _pad_pressed(JOY_BUTTON_RIGHT_SHOULDER): _melee()
	if _pad_pressed(JOY_BUTTON_LEFT_SHOULDER): _throwable()
	if _pad_pressed(JOY_BUTTON_DPAD_UP): _toggle_phone()
	if _pad_pressed(JOY_BUTTON_DPAD_DOWN): _start_fishing("hotbar")
	if _pad_pressed(JOY_BUTTON_DPAD_LEFT) or _pad_pressed(JOY_BUTTON_DPAD_RIGHT): _weapon_wheel()
	if _pad_pressed(JOY_BUTTON_START): _toggle_pause()
	if _pad_pressed(JOY_BUTTON_BACK): _toggle_phone()

var _touch_joy_idle_flag := true
var _ads_touch_held := false
var _fire_touch_held := false
func _touch_joy_idle() -> bool:
	return _touch_joy_idle_flag

func _cycle_weapon() -> void:
	var names := weapons.keys()
	if names.is_empty():
		return
	var i := names.find(current_weapon)
	current_weapon = names[(i + 1) % names.size()]
	_update_viewmodel(); _refresh_hotbar()
	toast("Weapon: " + current_weapon)

func _melee() -> void:
	var prev := current_weapon
	if weapons.has("Bat"):
		current_weapon = "Bat"
		_fire_weapon()
		current_weapon = prev
		_update_viewmodel()
	else:
		current_weapon = "Fists"
		_fire_weapon()
		current_weapon = prev
		_update_viewmodel()

func _throwable() -> void:
	if weapons.has("Smoke Grenade"):
		var prev := current_weapon
		current_weapon = "Smoke Grenade"
		_fire_weapon()
		current_weapon = prev
		_update_viewmodel()
	else:
		toast("No throwable. Smoke grenades at Palmetto Arms (rank-gated).")

func _toggle_crouch() -> void:
	if prone:
		prone = false
		sneaking = true
	elif sneaking:
		sneaking = false
	else:
		# slide if sprinting (CoD muscle memory), else crouch
		if joy_vec.length() > 0.85 or sprint_lock:
			slide_timer = 0.55
			sneaking = true
			toast("Slide!")
		else:
			sneaking = true
	if btn_sneak:
		btn_sneak.text = "Prone" if prone else ("Crouching" if sneaking else "Crouch")

func _toggle_prone() -> void:
	prone = not prone
	if prone:
		sneaking = false
	if btn_sneak:
		btn_sneak.text = "Prone" if prone else "Crouch"

func _autotest_interiors() -> void:
	# Regression: every enterable interior must hold the player on its floor.
	# Root cause of v0.1 fall-through: colliders placed at local coords.
	_start_game()
	var spots: Array = []
	for b in businesses:
		spots.append([b.name, b.interior])
	spots.append(["motel room", room_interiors.motel_room.spawn])
	spots.append(["house", room_interiors.house.spawn])
	spots.append(["warehouse", room_interiors.warehouse.spawn])
	for h in hotels:
		spots.append([h.name, h.interior])
	spots.append(["chop shop", chop_interior_pos])
	spots.append(["airboat shack", shack_interior_pos])
	var fails := 0
	for spot in spots:
		player.global_position = spot[1]
		player.velocity = Vector3.ZERO
		vel_y = 0.0
		for i in range(40):
			await get_tree().physics_frame
		var y := player.global_position.y
		var ok := y > -1.5 and y < 3.0
		if not ok:
			fails += 1
			print("AUTOTEST_INTERIOR_FAIL ", spot[0], " y=", y)
	print("AUTOTEST_INTERIORS checked=", spots.size(), " fails=", fails)
	# controller mapping simulation (no physical pad here - honest limit)
	_setup_controller()
	_cycle_weapon()
	_toggle_crouch(); _toggle_crouch()
	_toggle_prone(); _toggle_prone()
	ads_active = true; ads_active = false
	print("AUTOTEST_CONTROLS_OK pad_connected=", pad_connected, " weapon=", current_weapon)
	player.global_position = START_POS
	player.velocity = Vector3.ZERO
	vel_y = 0.0

# ---- signage: designed boards, brand colours, procedural mascot icons ----
var BRANDS := {
	"grow": ["leaf", "green", "Light. Water. Science."], "grow2": ["leaf", "orange", "Bulk prices, barn manners"],
	"hardware": ["wrench", "orange", "Tools, feed & fix-its"], "convenience": ["gator", "red", "Hoagies, gas & gatorade-ish"],
	"pharmacy": ["pill", "teal", "Sunshine Rx - feel better"], "pawn": ["pawn", "gold", "We buy gold & regrets"],
	"laundromat": ["bubbles", "teal", "Suds, spin, repeat"], "carwash": ["bubbles", "blue", "Shine in 5 minutes"],
	"diner": ["burger", "pink", "Waffles all day, hon"], "bar": ["anchor", "brown", "Cold drinks, warm lies"],
	"realty": ["house", "blue", "Homes with character"], "bank": ["palm", "grey", "Your money, palm-shaded"],
	"casino": ["dice", "purple", "Luck lives here"], "stripclub": ["moon", "pink", "Velvet nights, tasteful neon"],
	"athletic": ["sun", "teal", "Sweat now, brag later"], "marina": ["anchor", "blue", "Boats, bait & tall tales"],
	"hangar": ["plane", "grey", "Tiny planes, big sky"], "police": ["shield", "cop", "To protect & serve (mostly)"],
	"motel_office": ["bed", "yellow", "Vacancy - probably"], "gunstore": ["target", "darkgrey", "Arms, ammo & advice"],
	"cardealer": ["car", "orange", "No credit? No problem-ish"], "clothing": ["shirt", "pink", "Threads with past lives"],
	"barber": ["scissors", "purple", "Sharp cuts, sharper ink"], "courthouse": ["columns", "cream", "Justice, Florida style"],
	"townhall": ["columns", "white", "Est. whenever"], "speakeasy": ["moon", "purple", ""],
}
var neon_labels: Array = []

func _sign_icon(parent: Node, icon: String, pos: Vector3, mat_name: String) -> void:
	match icon:
		"sun": ball(parent, pos, Vector3(1.5, 1.5, 0.4), "gold")
		"moon": ball(parent, pos, Vector3(1.3, 1.3, 0.4), "pink")
		"leaf":
			var l := ball(parent, pos, Vector3(0.8, 1.7, 0.35), "green"); l.rotation.z = 0.6
		"gator":
			box(parent, pos, Vector3(2.6, 0.8, 0.4), "green")
			box(parent, pos + Vector3(1.7, -0.1, 0), Vector3(1.4, 0.45, 0.4), "green")
			ball(parent, pos + Vector3(0.9, 0.55, 0), Vector3(0.35, 0.35, 0.4), "white")
			ball(parent, pos + Vector3(0.9, 0.55, 0.1), Vector3(0.16, 0.16, 0.2), "black")
		"fish":
			var f := ball(parent, pos, Vector3(2.0, 0.9, 0.35), "blue")
			var t := box(parent, pos + Vector3(-1.3, 0, 0), Vector3(0.8, 1.1, 0.3), "blue"); t.rotation.z = 0.7
		"anchor":
			box(parent, pos, Vector3(0.35, 2.2, 0.35), mat_name)
			box(parent, pos + Vector3(0, 0.7, 0), Vector3(1.5, 0.3, 0.35), mat_name)
			box(parent, pos + Vector3(0, -0.95, 0), Vector3(1.9, 0.35, 0.35), mat_name)
		"pill":
			var p := ball(parent, pos, Vector3(1.9, 0.85, 0.4), "white"); p.rotation.z = -0.6
			var p2 := ball(parent, pos + Vector3(0.45, 0.32, 0.05), Vector3(0.95, 0.8, 0.4), "red"); p2.rotation.z = -0.6
		"pawn":
			for i in range(3):
				ball(parent, pos + Vector3((i - 1) * 0.95, 0.45 - (0.75 if i == 1 else 0.0), 0), Vector3(0.85, 0.85, 0.4), "gold")
		"dice":
			box(parent, pos, Vector3(1.6, 1.6, 0.45), "white")
			for dx in [-0.4, 0.4]:
				for dy in [-0.4, 0.4]:
					ball(parent, pos + Vector3(dx, dy, 0.28), Vector3(0.28, 0.28, 0.15), "black")
		"burger":
			ball(parent, pos + Vector3(0, 0.45, 0), Vector3(2.0, 0.8, 0.45), "gold")
			box(parent, pos, Vector3(2.1, 0.35, 0.45), "brown")
			ball(parent, pos + Vector3(0, -0.5, 0), Vector3(2.0, 0.6, 0.45), "gold")
		"bubbles":
			for i in range(5):
				ball(parent, pos + Vector3(sin(i * 2.2) * 0.9, cos(i * 1.7) * 0.7, 0), Vector3(0.65, 0.65, 0.3), "glass")
		"wrench":
			var wr := box(parent, pos, Vector3(0.45, 2.3, 0.35), "grey"); wr.rotation.z = 0.6
			ball(parent, pos + Vector3(-0.65, 0.95, 0), Vector3(0.8, 0.8, 0.35), "grey")
		"palm":
			var tr := cyl(parent, pos + Vector3(0, -0.5, 0), Vector3(0.35, 1.8, 0.35), "brown"); tr.rotation.z = 0.25
			for i in range(5):
				var lf := box(parent, pos + Vector3(sin(i * 1.26) * 0.95, 0.75, 0), Vector3(1.7, 0.16, 0.3), "green")
				lf.rotation.z = sin(i * 1.26) * 0.8
		"plane":
			box(parent, pos, Vector3(2.6, 0.55, 0.4), "white")
			box(parent, pos + Vector3(-0.2, 0, 0), Vector3(0.7, 1.9, 0.3), "red")
		"car":
			box(parent, pos + Vector3(0, -0.3, 0), Vector3(2.6, 0.75, 0.45), mat_name)
			box(parent, pos + Vector3(-0.2, 0.35, 0), Vector3(1.5, 0.65, 0.45), "glass")
			ball(parent, pos + Vector3(-0.85, -0.75, 0.1), Vector3(0.55, 0.55, 0.3), "black")
			ball(parent, pos + Vector3(0.85, -0.75, 0.1), Vector3(0.55, 0.55, 0.3), "black")
		"bed":
			box(parent, pos + Vector3(0, -0.5, 0), Vector3(2.6, 0.5, 0.45), "white")
			box(parent, pos + Vector3(-1.05, 0.05, 0), Vector3(0.4, 1.3, 0.45), "brown")
			box(parent, pos + Vector3(-0.55, -0.1, 0.05), Vector3(0.9, 0.4, 0.45), "pink")
		"house":
			box(parent, pos + Vector3(0, -0.45, 0), Vector3(1.9, 1.3, 0.45), "white")
			var rf := box(parent, pos + Vector3(0, 0.55, 0), Vector3(2.4, 0.35, 0.5), "brick"); rf.rotation.z = 0.0
		"shield":
			ball(parent, pos, Vector3(1.5, 1.9, 0.4), "gold")
			ball(parent, pos + Vector3(0, 0, 0.12), Vector3(1.05, 1.45, 0.3), "cop")
		"target":
			ball(parent, pos, Vector3(1.9, 1.9, 0.35), "red")
			ball(parent, pos + Vector3(0, 0, 0.12), Vector3(1.25, 1.25, 0.3), "white")
			ball(parent, pos + Vector3(0, 0, 0.22), Vector3(0.6, 0.6, 0.25), "red")
		"shirt":
			box(parent, pos, Vector3(1.5, 1.8, 0.4), mat_name)
			box(parent, pos + Vector3(-1.0, 0.55, 0), Vector3(0.7, 0.9, 0.4), mat_name)
			box(parent, pos + Vector3(1.0, 0.55, 0), Vector3(0.7, 0.9, 0.4), mat_name)
		"scissors":
			var s1 := box(parent, pos, Vector3(0.22, 2.2, 0.3), "grey"); s1.rotation.z = 0.45
			var s2 := box(parent, pos, Vector3(0.22, 2.2, 0.3), "grey"); s2.rotation.z = -0.45
		"columns":
			for i in range(3):
				box(parent, pos + Vector3((i - 1) * 0.85, -0.25, 0), Vector3(0.4, 1.9, 0.4), "white")
			box(parent, pos + Vector3(0, 0.95, 0), Vector3(2.7, 0.4, 0.45), "cream")
		_:
			ball(parent, pos, Vector3(1.4, 1.4, 0.4), mat_name)

func _sign_board(w: Node, b: Dictionary, h: float, bd: float) -> void:
	var brand: Array = BRANDS.get(b.kind, ["sun", b.color, "Palmetto Flats original"])
	var front_z: float = b.pos.z + bd / 2.0
	var cy := h + 1.55
	# shaped board: main panel + arched top + brand trim (no giant floating text)
	box(w, Vector3(b.pos.x, cy, front_z + 0.35), Vector3(21, 3.1, 0.55), "darkgrey")
	box(w, Vector3(b.pos.x, cy + 1.75, front_z + 0.35), Vector3(13, 0.9, 0.55), brand[1])
	box(w, Vector3(b.pos.x, cy - 1.68, front_z + 0.4), Vector3(21.4, 0.35, 0.6), brand[1])
	box(w, Vector3(b.pos.x - 10.6, cy, front_z + 0.4), Vector3(0.35, 3.2, 0.6), brand[1])
	box(w, Vector3(b.pos.x + 10.6, cy, front_z + 0.4), Vector3(0.35, 3.2, 0.6), brand[1])
	# pole sign variant for roadside kinds
	if b.kind in ["convenience", "casino", "stripclub", "marina", "cardealer"]:
		cyl(w, Vector3(b.pos.x + 15, 5.5, front_z + 6), Vector3(0.45, 11, 0.45), "grey")
		box(w, Vector3(b.pos.x + 15, 11.6, front_z + 6), Vector3(8.5, 3.4, 0.6), brand[1])
		_sign_icon(w, brand[0], Vector3(b.pos.x + 12.6, 11.6, front_z + 6.45), brand[1])
		var pl := label3d(w, Vector3(b.pos.x + 16.6, 11.6, front_z + 6.5), b.name.to_upper(), 52, Color.WHITE)
		pl.pixel_size = 0.0058
	_sign_icon(w, brand[0], Vector3(b.pos.x - 8.2, cy + 0.25, front_z + 0.85), brand[1])
	var name_l := label3d(w, Vector3(b.pos.x + 1.6, cy + 0.62, front_z + 0.85), b.name.to_upper(), 62, Color(1, 0.95, 0.8))
	name_l.pixel_size = 0.0105
	var tag := label3d(w, Vector3(b.pos.x + 1.6, cy - 0.85, front_z + 0.85), str(brand[2]), 40, Color(0.75, 0.95, 0.9))
	tag.pixel_size = 0.0058
	# OPEN neon + hours plaque + window posters + striped awning
	var neon := label3d(w, Vector3(b.pos.x + 7.6, 3.6, front_z + 0.35), "OPEN", 46, Color(0.4, 1, 0.75))
	neon.pixel_size = 0.0052
	neon_labels.append(neon)
	var plaque := label3d(w, Vector3(b.pos.x - 7.8, 3.4, front_z + 0.3),
		"%02d:00-%02d:00" % [int(b.open_h) % 24, int(b.close_h) % 24], 38, Color(0.9, 0.9, 0.85))
	plaque.pixel_size = 0.0042
	for i in range(4):
		box(w, Vector3(b.pos.x - 9 + i * 6.0, 2.45, front_z + 0.22), Vector3(2.2, 2.9, 0.12),
			["pink", "gold", "teal", "red"][(i + int(b.pos.x)) % 4])
	for i in range(7):
		box(w, Vector3(b.pos.x - 12 + i * 4.0, 4.35, front_z + 1.7), Vector3(3.9, 0.28, 3.6),
			brand[1] if i % 2 == 0 else "white")

func _build_extra_storefronts() -> void:
	# Florida-parody set dressing: clearly fictional, no real trademarks/logos.
	var w := Node3D.new(); w.name = "ParodyStorefronts"; add_child(w)
	_mark_static(w, 96.0)
	var defs := [
		["Dollar Admiral", "Salute the savings", "sun", "gold", Vector3(-150, 0, 250)],
		["Gator-ee's Travel Plaza", "Jerky, bathrooms, beaver-free", "gator", "green", Vector3(150, 0, 250)],
		["Cracker Shack", "Porch rockers & gravy", "house", "brown", Vector3(-150, 0, -250)],
		["Flamingo Fresh Market", "Subs worth the line", "sun", "pink", Vector3(50, 0, 150)],
		["SwampTrac", "Gas, snacks, swamp prices", "gator", "teal", Vector3(-250, 0, 150)],
		["7 Palms", "Open 25 hours", "palm", "orange", Vector3(250, 0, -150)],
		["Gator Glaze Donuts", "Glazed & confused", "burger", "pink", Vector3(-50, 0, 150)],
		["Smokey Palmetto BBQ", "Low, slow, local", "sun", "red", Vector3(150, 0, -250)],
		["Checkered Gator Burgers", "Drive-thru diplomacy", "burger", "red", Vector3(-250, 0, -150)],
		["Palmetto Flats Tacos", "Meta tacos, real salsa", "sun", "orange", Vector3(50, 0, -250)],
	]
	for d in defs:
		var pos: Vector3 = d[4]
		box(w, pos + Vector3(0, 3.25, 0), Vector3(30, 6.5, 24), "cream", true)
		box(w, pos + Vector3(0, 7.0, 0), Vector3(32, 1, 26), "darkgrey")
		for i in range(4):
			box(w, pos + Vector3(-10.5 + i * 7.0, 2.6, 12.1), Vector3(3.6, 3.0, 0.15), "glass")
		box(w, pos + Vector3(0, 1.8, 12.15), Vector3(3.0, 3.6, 0.3), "brown")
		var fake := {"name": d[0], "kind": "diner", "pos": pos, "color": d[3], "open_h": 7, "close_h": 22}
		# reuse board with custom brand via temporary override
		var saved: Array = BRANDS["diner"]
		BRANDS["diner"] = [d[2], d[3], d[1]]
		_sign_board(w, fake, 6.5, 24.0)
		BRANDS["diner"] = saved
		counts.buildings += 1

# ---- sprint / stamina ----
var exhausted := false
var stamina_regen_delay := 0.0
var bob_phase := 0.0
var sprinting_now := false

func _autotest_sprint() -> void:
	close_menu()
	phone_panel.visible = false
	start_panel.visible = false
	stamina = max_stamina
	exhausted = false
	joy_vec = Vector2(0, -1)
	started = true
	for i in range(120):
		_physics_process(1.0 / 60.0)
	var drained := stamina < max_stamina - 5.0
	stamina = 5.0
	for i in range(30):
		_physics_process(1.0 / 60.0)
	var blocked := exhausted
	joy_vec = Vector2.ZERO
	stamina_regen_delay = 0.0
	for i in range(240):
		_physics_process(1.0 / 60.0)
	print("AUTOTEST_SPRINT_DEBUG menu=", _menu_open(), " vehicle=", vehicle, " started=", started, " paused=", paused_game, " sprinting=", sprinting_now, " joy=", joy_vec, " stamina=", stamina)
	print("AUTOTEST_SPRINT drained=", drained, " exhausted_blocks=", blocked,
		" regen_stamina=", snappedf(stamina, 0.1), " max=", max_stamina)
	stamina = max_stamina
	exhausted = false

# ================================================================ TRAFFIC / LOOT / PICKPOCKET / I-404
var traffic_lights: Array = []
var containers: Array = []
var tickets: Array = []
var backpack_cap := 60.0
var eyesore_top := Vector3(285, 34, 385)
var interstate_traffic: Array = []
const VEHICLE_SPEEDS := {"car": 24.0, "motorcycle": 30.0, "scooter": 17.0, "golfcart": 11.0,
	"mower": 6.0, "forklift": 8.0, "tractor": 10.0, "bus": 19.0, "van": 21.0,
	"ambulance": 27.0, "firetruck": 22.0, "icecream": 15.0, "sweeper": 9.0,
	"excavator": 7.0, "armoured": 20.0, "towtruck": 21.0, "heli": 34.0}
const ITEM_WEIGHTS := {"scrap": 0.6, "duct_tape": 0.3, "battery": 0.8, "circuit": 0.4,
	"gear": 0.7, "screw": 0.1, "can": 0.2, "jewellery": 0.2, "stolen_phone": 0.3,
	"wallet": 0.2, "food": 0.5, "drink": 0.5, "soil": 3.0, "pot": 1.5, "lockpick": 0.05}

func _inventory_weight() -> float:
	var w := 0.0
	for k in items.keys():
		w += float(ITEM_WEIGHTS.get(k, 0.4)) * int(items[k])
	for f in fish_cooler:
		w += float(f.kg)
	return w

func _add_vehicle_ent(type: String, pos: Vector3, color: String, driver: bool, ambient: bool, speed: float, lane: float, dir: float) -> Dictionary:
	var node := _vehicle_prop_for(type, pos, color)
	if driver:
		_npc_body(node, Vector3(-0.45, 0.85, -0.2), color, "skin1").scale = Vector3(0.85, 0.8, 0.85)
	var e := {"type": type, "node": node, "driver": driver,
		"personality": ["flee", "surrender", "call", "fight"][rng.randi() % 4],
		"locked": not driver, "premium": type in ["ambulance", "armoured", "heli"],
		"gang": "", "plate": "FL-" + str(rng.randi_range(100, 999)),
		"stolen": false, "condition": rng.randf_range(60, 100), "tracker": type == "armoured",
		"reported": false, "report_t": 0.0, "ambient": ambient, "speed": speed,
		"lane": lane, "dir": dir, "value": int(900 + float(VEHICLE_SPEEDS.get(type, 18.0)) * 90.0)}
	stealables.append(e)
	return e

func _build_traffic_and_loot() -> void:
	var w := Node3D.new(); w.name = "Traffic"; add_child(w)
	# --- everything with an engine is drivable (parked, stealable) ---
	var parked_extra := [
		["golfcart", Vector3(-236, 0, -228), "white"], ["golfcart", Vector3(316, 0, -58), "teal"],
		["mower", Vector3(-268, 0, -262), "red"], ["forklift", Vector3(338, 0, 238), "orange"],
		["tractor", Vector3(-392, 0, -392), "green"], ["bus", Vector3(-86, 0, 116), "yellow"],
		["van", Vector3(66, 0, 82), "white"], ["ambulance", Vector3(-166, 0, -66), "white"],
		["firetruck", Vector3(166, 0, -166), "red"], ["icecream", Vector3(282, 0, -282), "pink"],
		["sweeper", Vector3(-66, 0, -116), "orange"], ["excavator", Vector3(302, 0, 402), "yellow"],
		["scooter", Vector3(-36, 0, 66), "pink"], ["armoured", Vector3(-66, 0, -136), "grey"],
		["towtruck", Vector3(316, 0, 406), "orange"], ["heli", Vector3(-178, 0, -78), "cop"],
	]
	for entry in parked_extra:
		_add_vehicle_ent(entry[0], entry[1], entry[2], false, false, 0.0, entry[1].x, 1.0)
	# --- NPC traffic: lanes, types by district, water + interstate ---
	var colors := ["red", "blue", "yellow", "teal", "purple", "orange", "white", "pink"]
	for i in range(8):
		var lane_x := float((i % 5 - 2) * 100) + 3.5
		_add_vehicle_ent(["car", "car", "van", "motorcycle", "scooter", "car", "golfcart", "bus"][i],
			Vector3(lane_x, 0, rng.randf_range(-420, 420)), colors[i], true, true,
			rng.randf_range(6, 11), lane_x, 1.0 if i % 2 == 0 else -1.0)
	for i in range(3):
		_add_vehicle_ent(["jetski", "airboat", "boat"][i], Vector3(424 + i * 12, 0.2, -200 + i * 180),
			colors[i + 2], true, true, 6.0, 424.0 + i * 12.0, 1.0 if i % 2 == 0 else -1.0)
	# police patrol car driving (not just on foot)
	_add_vehicle_ent("car", Vector3(103.5, 0, -300), "cop", true, true, 9.0, 103.5, 1.0)
	_build_traffic_lights(w)
	_build_road_signs(w)
	_build_interstate(w)
	_build_eyesore(w)
	_build_containers(w)
	print("TRAFFIC_READY stealables=", stealables.size(), " lights=", traffic_lights.size(),
		" containers=", containers.size(), " interstate=", interstate_traffic.size())

func _build_traffic_lights(w: Node) -> void:
	var spots := [Vector2(0, 0), Vector2(100, 0), Vector2(-100, 0), Vector2(0, 100),
		Vector2(0, -100), Vector2(200, 100), Vector2(-200, -100), Vector2(100, -200)]
	for i in range(spots.size()):
		var p: Vector2 = spots[i]
		var pole := cyl(w, Vector3(p.x + 9, 3.4, p.y + 9), Vector3(0.35, 6.8, 0.35), "darkgrey")
		box(w, Vector3(p.x + 4.5, 6.9, p.y + 9), Vector3(9, 0.3, 0.3), "darkgrey")
		box(w, Vector3(p.x + 1.5, 5.9, p.y + 9), Vector3(0.9, 2.4, 0.7), "black")
		var lamps := {}
		for j in range(3):
			var lamp := ball(w, Vector3(p.x + 1.5, 6.65 - j * 0.75, p.y + 9.42),
				Vector3(0.55, 0.55, 0.25), ["red", "gold", "green"][j])
			lamps[["red", "yellow", "green"][j]] = lamp
		var walk := label3d(w, Vector3(p.x + 9, 3.2, p.y + 9.5), "WALK", 40, Color(0.5, 1, 0.7))
		walk.pixel_size = 0.006
		# crosswalk stripes
		for s_i in range(5):
			box(w, Vector3(p.x - 6 + s_i * 3.0, 0.04, p.y + 11), Vector3(1.8, 0.06, 4.5), "white")
			box(w, Vector3(p.x - 6 + s_i * 3.0, 0.04, p.y - 11), Vector3(1.8, 0.06, 4.5), "white")
		traffic_lights.append({"pos": Vector3(p.x, 0, p.y), "lamps": lamps, "walk": walk,
			"phase": float(i % 3) * 4.0, "state": "green"})
	# street name signs
	for entry in [["Palmetto Ave", 12, 12], ["Gator Blvd", 112, 12], ["Motel Row", -318, 318],
			["Swamp Rd", 292, -168], ["Marina Way", 352, 44]]:
		cyl(w, Vector3(entry[1], 1.8, entry[2]), Vector3(0.18, 3.6, 0.18), "grey")
		box(w, Vector3(entry[1], 3.7, entry[2]), Vector3(6.5, 0.95, 0.18), "green")
		var sl := label3d(w, Vector3(entry[1], 3.7, entry[2] + 0.16), entry[0], 44, Color.WHITE)
		sl.pixel_size = 0.0065

func _road_sign(w: Node, pos: Vector3, text: String, board_mat: String, text_color := Color.WHITE) -> void:
	cyl(w, pos + Vector3(0, 1.7, 0), Vector3(0.16, 3.4, 0.16), "grey")
	box(w, pos + Vector3(0, 3.8, 0), Vector3(4.6, 2.0, 0.18), board_mat)
	var l := label3d(w, pos + Vector3(0, 3.8, 0.16), text, 42, text_color)
	l.pixel_size = 0.0062

func _build_road_signs(w: Node) -> void:
	_road_sign(w, Vector3(14, 0, -14), "STOP", "red")
	_road_sign(w, Vector3(-114, 0, 14), "STOP", "red")
	_road_sign(w, Vector3(14, 0, 114), "YIELD", "white", Color(0.8, 0.1, 0.1))
	_road_sign(w, Vector3(24, 0, 60), "SPEED\n35", "white", Color(0.1, 0.1, 0.1))
	_road_sign(w, Vector3(-176, 0, -60), "SPEED\n25", "white", Color(0.1, 0.1, 0.1))
	_road_sign(w, Vector3(-140, 0, -190), "SCHOOL\nZONE 15", "gold", Color(0.1, 0.1, 0.1))
	_road_sign(w, Vector3(300, 0, -150), "GATOR\nXING", "gold", Color(0.1, 0.3, 0.1))
	_road_sign(w, Vector3(330, 0, 430), "HURRICANE\nEVAC ROUTE ->", "blue")
	_road_sign(w, Vector3(392, 0, 30), "NO WAKE\nIDLE SPEED", "white", Color(0.1, 0.2, 0.5))
	_road_sign(w, Vector3(210, 0, 452), "Airstrip ->\nIsla Verde ferry", "green")
	_road_sign(w, Vector3(-420, 0, 430), "Welcome to\nPALMETTO FLATS", "teal")
	_road_sign(w, Vector3(60, 0, -60), "NO PARKING\nTOW ZONE", "white", Color(0.8, 0.1, 0.1))
	# construction cones + barriers (forever, Florida)
	for i in range(8):
		var cone := cyl(w, Vector3(180 + i * 7.0, 0.55, 415), Vector3(0.85, 1.1, 0.85), "orange")
		box(w, Vector3(180 + i * 7.0, 0.62, 415), Vector3(0.95, 0.22, 0.95), "white")
	box(w, Vector3(205, 1.0, 412), Vector3(16, 1.4, 0.5), "orange")
	# windsock at airstrip
	cyl(w, Vector3(196, 4, 470), Vector3(0.2, 8, 0.2), "grey")
	var sock := cyl(w, Vector3(198.2, 7.8, 470), Vector3(0.9, 3.6, 0.9), "orange")
	sock.rotation.z = PI / 2.2
	# parking meters downtown
	for i in range(6):
		cyl(w, Vector3(-40 + i * 16.0, 0.8, 24), Vector3(0.16, 1.6, 0.16), "grey")
		box(w, Vector3(-40 + i * 16.0, 1.85, 24), Vector3(0.55, 0.8, 0.4), "blue")

func _build_interstate(w: Node) -> void:
	# I-404 Palmetto Expressway: elevated deck along south edge, ramps, signs, billboards
	box(w, Vector3(0, 9.0, 432), Vector3(920, 1.2, 30), "road", true)
	box(w, Vector3(0, 9.75, 418.5), Vector3(920, 0.9, 0.8), "pavement")
	box(w, Vector3(0, 9.75, 445.5), Vector3(920, 0.9, 0.8), "pavement")
	for i in range(13):
		var x := -420.0 + i * 70.0
		box(w, Vector3(x, 4.4, 424), Vector3(3, 8.8, 3), "pavement", true)
		box(w, Vector3(x, 4.4, 440), Vector3(3, 8.8, 3), "pavement", true)
		box(w, Vector3(x + 35, 9.68, 432), Vector3(9, 0.08, 0.7), "gold")
	# ramps down to town at x=-200 and x=200
	for rx in [-200.0, 200.0]:
		for i in range(9):
			box(w, Vector3(rx, 8.6 - i * 1.05, 414 - i * 7.0), Vector3(13, 0.9, 8), "road", true)
		_road_sign(w, Vector3(rx + 10, 0, 352), "I-404\nON RAMP", "green")
	for entry in [["EXIT 1 Motel Row", -260], ["EXIT 2 Downtown", -60],
			["EXIT 3 Marina", 140], ["EXIT 4 Airstrip / Isla Verde Cswy", 320]]:
		box(w, Vector3(entry[1], 13.6, 419), Vector3(24, 4.2, 0.5), "green")
		var l := label3d(w, Vector3(entry[1], 13.6, 419.4), entry[0], 52, Color.WHITE)
		l.pixel_size = 0.0075
	# billboards: fictional Florida ads
	for entry in [["HURT IN A SWAMP?\nCall Palmetto Law", -330, "gold"],
			["GATOR WORLD\nExit 3 - real-ish gators", -120, "green"],
			["FLORIDA OJ\n100% sunshine-ish", 80, "orange"],
			["THE EYESORE\nComing soon since 2001", 300, "pink"]]:
		cyl(w, Vector3(entry[1], 7, 452), Vector3(0.5, 14, 0.5), "grey")
		box(w, Vector3(entry[1], 15.5, 452), Vector3(30, 8, 0.7), entry[2])
		var bl := label3d(w, Vector3(entry[1], 15.5, 452.5), entry[0], 56, Color(0.08, 0.1, 0.1))
		bl.pixel_size = 0.008
	# toll gantry + rest stop
	box(w, Vector3(0, 14.5, 432), Vector3(1.2, 9, 32), "grey")
	box(w, Vector3(0, 18.6, 432), Vector3(10, 2.2, 30), "blue")
	var tl := label3d(w, Vector3(0, 18.6, 447.4), "TOLL $2 - SunSwamp", 48, Color.WHITE)
	tl.pixel_size = 0.007
	box(w, Vector3(-390, 3, 392), Vector3(34, 6, 20), "cream", true)
	_sign_board(w, {"name": "I-404 Rest Stop", "kind": "convenience", "pos": Vector3(-390, 0, 392),
		"color": "teal", "open_h": 0, "close_h": 24}, 6.0, 20.0)
	# high-speed interstate traffic (NPC trucks/cars on deck)
	var colors := ["white", "red", "blue", "orange", "teal"]
	for i in range(7):
		var lane_z := 424.0 if i % 2 == 0 else 440.0
		var e := _add_vehicle_ent("van" if i % 3 == 0 else "car",
			Vector3(rng.randf_range(-430, 430), 9.6, lane_z), colors[i % colors.size()],
			true, true, rng.randf_range(17, 23), lane_z, 1.0 if i % 2 == 0 else -1.0)
		e.interstate = true
		interstate_traffic.append(e)
	# state trooper on the deck
	var trooper := _add_vehicle_ent("car", Vector3(60, 9.6, 424), "cop", true, true, 18.0, 424.0, 1.0)
	trooper.interstate = true
	interstate_traffic.append(trooper)

func _build_eyesore(w: Node) -> void:
	# The Palmetto Eyesore: perpetually unfinished tower by I-404.
	var base := Vector3(285, 0, 385)
	for floor_i in range(9):
		var y := floor_i * 3.8
		box(w, base + Vector3(0, y + 0.25, 0), Vector3(30, 0.5, 26), "pavement", true)
		for cx in [-13.5, 13.5]:
			for cz in [-11.5, 11.5]:
				box(w, base + Vector3(cx, y + 2.1, cz), Vector3(1.6, 3.8, 1.6), "grey", true)
		if floor_i < 3:
			box(w, base + Vector3(0, y + 2.1, -12.8), Vector3(30, 3.8, 0.5), "cream", true)
	# climbable stair ramps between floors (parkour route to roof)
	for floor_i in range(8):
		for i in range(6):
			box(w, base + Vector3(-11 + i * 4.4, floor_i * 3.8 + 0.6 + i * 0.63, 9.5),
				Vector3(5, 0.45, 4.5), "wood", true)
	eyesore_top = base + Vector3(0, 9 * 3.8 + 1.2, 0)
	# crane + scaffolding + banner
	cyl(w, base + Vector3(20, 22, 0), Vector3(0.8, 44, 0.8), "gold")
	box(w, base + Vector3(8, 43.5, 0), Vector3(30, 0.8, 0.8), "gold")
	cyl(w, base + Vector3(-4, 38, 0), Vector3(0.12, 10, 0.12), "darkgrey")
	box(w, base + Vector3(-4, 32.5, 0), Vector3(4, 1, 4), "grey")
	box(w, base + Vector3(0, 26, 13.4), Vector3(26, 5, 0.4), "pink")
	var banner := label3d(w, base + Vector3(0, 26, 13.75),
		"PALMETTO MAJESTY TOWER\nCOMING SOON since 2001", 54, Color(0.15, 0.1, 0.2))
	banner.pixel_size = 0.008
	var sign_l := label3d(w, base + Vector3(0, 6, 16), "THE EYESORE\n(est. never)", 56, Color(1, 0.85, 0.5))
	sign_l.pixel_size = 0.0075
	add_interact(base + Vector3(0, 1, 15), 5.0, "eyesore", {})
	secret_points.append({"id": "eyesore", "pos": base + Vector3(0, 2, 14),
		"hint": "The unfinished tower by I-404. Climb it."})
	# conspiracy NPC
	var npc := _npc_body(w, base + Vector3(6, 0, 16), "purple", "skin2")
	label3d(npc, Vector3(0, 2.9, 0), "Gary (Eyesore truther)", 48, Color.WHITE, true)
	peds.append({"node": npc, "home": base + Vector3(6, 0, 16), "target": base + Vector3(6, 0, 16),
		"speed": 0.0, "name": "Gary", "tourist": true, "hp": 100.0, "unconscious": 0.0})

func _build_containers(w: Node) -> void:
	var defs := []
	# town containers: dumpsters, crates, mailboxes, vending, wrecked car, camps
	for i in range(10):
		defs.append(["Dumpster", Vector3(rng.randf_range(-380, 380), 0.8, rng.randf_range(-380, 380)), "darkgrey", "trash", 0])
	for i in range(8):
		defs.append(["Crate", Vector3(rng.randf_range(-380, 380), 0.6, rng.randf_range(-380, 380)), "wood", "junk", 0])
	defs.append(["Mailbox", Vector3(-60, 0.9, 66), "blue", "mail", 0])
	defs.append(["Vending Machine", Vector3(66, 1.1, 36), "red", "food", 1])
	defs.append(["Wrecked Car Trunk", Vector3(388, 0.7, 402), "brown", "car", 1])
	defs.append(["Abandoned Camp Cache", Vector3(366, 0.6, -392), "wood", "camp", 0])
	defs.append(["Gator Nest", Vector3(352, 0.5, -330), "green", "nest", 0])
	defs.append(["Hollow Log", Vector3(262, 0.6, -318), "brown", "nest", 0])
	defs.append(["Sunken Crate", Vector3(446, 0.4, -60), "wood", "sunken", 0])
	defs.append(["Tackle Box", Vector3(392, 0.6, 72), "teal", "tackle", 0])
	defs.append(["Ammo Box", Vector3(238, 0.6, 166), "darkgrey", "ammo", 2])
	defs.append(["Lost Luggage", Vector3(6, 0.6, -84), "purple", "hotel", 1])
	defs.append(["Rest Stop Vending", Vector3(-382, 1.1, 404), "teal", "food", 1])
	defs.append(["Eyesore Loot Cache", eyesore_top + Vector3(8, -0.4, 6), "gold", "rare", 2])
	# interior containers per business (dressers/desks/lockers/cupboards)
	for b in businesses:
		if b.interior == Vector3.ZERO:
			continue
		defs.append([b.name + " Desk", b.interior + Vector3(6.5, -0.4, -4.5), "wood", "desk", 1])
		defs.append([b.name + " Locker", b.interior + Vector3(-6.5, -0.4, 4.5), "grey", "locker", 2])
	for d in defs:
		var pos: Vector3 = d[1]
		box(w, pos, Vector3(2.2, 1.5, 1.5), d[2])
		containers.append({"name": d[0], "pos": pos + Vector3(0, 0.4, 0), "table": d[3],
			"locked": int(d[4]), "searched_day": -99, "loot": []})
		add_interact(pos + Vector3(0, 0.4, 0), 3.2, "container", {"idx": containers.size() - 1})

func _container_loot(c: Dictionary) -> Array:
	if not c.loot.is_empty():
		return c.loot
	var loot := []
	var tables := {
		"trash": [["can", 3], ["scrap", 2], ["food", 1]],
		"junk": [["scrap", 2], ["screw", 4], ["duct_tape", 1], ["gear", 1]],
		"mail": [["wallet", 1], ["can", 1]],
		"food": [["food", 2], ["drink", 2], ["can", 2]],
		"car": [["scrap", 3], ["battery", 1], ["circuit", 1], ["lockpick", 2]],
		"camp": [["food", 2], ["bait", 2], ["scrap", 2]],
		"nest": [["valuable", 1], ["feathers", 3]],
		"sunken": [["jewellery", 1], ["valuable", 2], ["circuit", 1]],
		"tackle": [["bait_lure", 1], ["bait", 3], ["scrap", 1]],
		"ammo": [["scrap", 2], ["gear", 2], ["battery", 1]],
		"hotel": [["jewellery", 1], ["stolen_phone", 1], ["food", 1]],
		"rare": [["valuable", 3], ["jewellery", 2], ["circuit", 2]],
		"desk": [["wallet", 1], ["screw", 2], ["can", 1]],
		"locker": [["stolen_phone", 1], ["jewellery", 1], ["scrap", 2]],
	}
	var table: Array = tables.get(c.table, tables.junk)
	for entry in table:
		if rng.randf() < 0.85:
			loot.append({"item": entry[0], "qty": int(entry[1])})
	if rng.randf() < 0.5:
		loot.append({"item": "cash", "qty": rng.randi_range(5, 90)})
	if rng.randf() < 0.12 + (0.1 if luck_timer > 0.0 else 0.0):
		loot.append({"item": "valuable", "qty": 1})
	c.loot = loot
	return loot

func _container_menu(idx: int) -> void:
	var c: Dictionary = containers[idx]
	if day - int(c.searched_day) < 3 and c.loot.is_empty():
		toast(c.name + ": searched, empty. (Restocks in a few days.)")
		return
	if int(c.locked) > 0 and not c.get("unlocked", false):
		show_menu(c.name + " (locked)", "Difficulty %s. Pick it, or walk away." %
			["", "Novice", "Advanced", "Expert"][int(c.locked)],
			[{"text": "Lockpick it", "fn": func() -> void:
				_start_lockpick({"kind": "container", "idx": idx,
					"difficulty": int(c.locked), "title": c.name})},
			{"text": "Walk away", "fn": func() -> void: close_menu()}])
		return
	var loot := _container_loot(c)
	var buttons := []
	for entry in loot:
		var e: Dictionary = entry
		var label := ("Cash $%d" % int(e.qty)) if e.item == "cash" else \
			"%s x%d (%.1f kg)" % [ITEMS.get(e.item, {"name": e.item}).name, int(e.qty),
				float(ITEM_WEIGHTS.get(e.item, 0.4)) * int(e.qty)]
		buttons.append({"text": "Take " + label, "fn": func() -> void:
			_take_loot(c, e)
			_container_menu(idx)})
	buttons.append({"text": "TAKE ALL (weight %.1f/%.0f kg)" % [_inventory_weight(), backpack_cap],
		"fn": func() -> void:
			for e in loot.duplicate():
				_take_loot(c, e)
			c.searched_day = day
			_container_menu(idx)})
	buttons.append({"text": "Close", "fn": func() -> void: close_menu()})
	# theft witness check
	var witnessed := false
	for cop in cops:
		if cop.node.global_position.distance_to(player.global_position) < 26.0:
			witnessed = true
	if witnessed and c.table in ["desk", "locker", "hotel"]:
		heat = minf(100.0, heat + 10.0)
		toast("Witnessed looting owned property! Heat rising.")
	show_menu("Search: " + c.name, "Fallout-style quick loot. Searched state persists; respawns after days.", buttons)

func _take_loot(c: Dictionary, e: Dictionary) -> void:
	if e.item == "cash":
		cash += int(e.qty)
		toast("Looted $%d cash." % int(e.qty))
	else:
		var wgt := float(ITEM_WEIGHTS.get(e.item, 0.4)) * int(e.qty)
		if _inventory_weight() + wgt > backpack_cap:
			toast("OVERENCUMBERED - backpack full (%.1f/%.0f kg). Stash/sell junk, buy bigger backpack at hardware." %
				[_inventory_weight(), backpack_cap])
			return
		items[e.item] = int(items.get(e.item, 0)) + int(e.qty)
		toast("Looted %s x%d." % [ITEMS.get(e.item, {"name": e.item}).name, int(e.qty)])
	c.loot.erase(e)
	if c.loot.is_empty():
		c.searched_day = day
	_gain_skill("stealth", 1)
	_refresh_all_ui()

func _pickpocket_menu(victim_name: String, victim_kind: String) -> void:
	var buttons := []
	buttons.append({"text": "Pickpocket (timing needle - keep it green)", "fn": func() -> void:
		_start_timing("pickpocket", {"victim": victim_name, "kind": victim_kind}, 2)})
	buttons.append({"text": "Plant product on them (frame for police)", "fn": func() -> void:
		if bagged.is_empty():
			toast("No product to plant.")
		else:
			var k: String = bagged.keys()[0]
			bagged[k].qty = int(bagged[k].qty) - 1
			if int(bagged[k].qty) <= 0: bagged.erase(k)
			heat = maxf(0.0, heat - 12.0)
			investigation = maxf(0.0, investigation - 10.0)
			messages.append("Police found product on %s. Investigation redirected." % victim_name)
			toast("Planted. %s takes the heat. Cold, Director." % victim_name)
			_gain_skill("stealth", 4)
		close_menu(); _refresh_all_ui()})
	buttons.append({"text": "Plant $50 gift (reputation)", "fn": func() -> void:
		if cash >= 50:
			cash -= 50; reputation += 2
			toast("Reverse pickpocket: %s finds $50. Reputation +2." % victim_name)
		close_menu(); _refresh_all_ui()})
	buttons.append({"text": "Walk away", "fn": func() -> void: close_menu()})
	show_menu("Behind " + victim_name, "%s. Awareness rises if they turn/move. Crowds + disguise help; police/gang very risky, drunks/tourists easy money." % victim_kind, buttons)

func _pickpocket_result(data: Dictionary, success: bool) -> void:
	if success:
		var rich: bool = data.kind in ["tourist", "high roller", "casino"]
		var take := rng.randi_range(60, 240) if rich else rng.randi_range(12, 80)
		cash += take
		var extra: String = ["wallet", "jewellery", "stolen_phone", "lockpick"][rng.randi() % 4]
		items[extra] = int(items.get(extra, 0)) + 1
		toast("Pickpocketed %s: $%d + %s. Fence jewellery/phones at pawn." %
			[data.victim, take, ITEMS.get(extra, {"name": extra}).name])
		_gain_skill("stealth", 5)
	else:
		heat = minf(100.0, heat + (30.0 if data.kind in ["police", "gang"] else 16.0))
		wanted = maxi(wanted, 1)
		toast("CAUGHT pickpocketing %s! Confrontation, witnesses, police called." % data.victim)
	_refresh_all_ui()

func _traffic_tick(delta: float) -> void:
	# light cycles: green 9s, yellow 2.5s, red 9s (offset per intersection)
	var t := Time.get_ticks_msec() / 1000.0
	for light in traffic_lights:
		var cycle := fmod(t + float(light.phase), 20.5)
		var state := "green" if cycle < 9.0 else ("yellow" if cycle < 11.5 else "red")
		light.state = state
		if weather == "Hurricane" :
			state = "dark"
		for k in light.lamps.keys():
			var lamp: MeshInstance3D = light.lamps[k]
			lamp.visible = state == k or state == "dark" and false
		light.walk.text = "WALK" if state == "red" else "DON'T WALK"
	# ambient traffic obeys lights, brakes for player, honks (Florida drivers)
	for e in stealables:
		if not e.ambient or e.stolen or current_vehicle_ent == e:
			continue
		var node: Node3D = e.node
		if node.global_position.distance_to(player.global_position) > 360.0:
			continue
		var spd := float(e.speed)
		# red light stop (town traffic)
		if not e.get("interstate", false) and e.type not in ["boat", "airboat", "jetski"]:
			for light in traffic_lights:
				var lp: Vector3 = light.pos
				if absf(node.global_position.x - lp.x) < 16.0 and \
						absf(node.global_position.z - lp.z) < 26.0 and light.state == "red":
					spd = 0.0
		# brake + honk if player in front
		var ahead: Vector3 = node.global_position + Vector3(0, 0, float(e.dir) * 9.0) \
			if not e.get("interstate", false) else node.global_position + Vector3(float(e.dir) * 11.0, 0, 0)
		if ahead.distance_to(player.global_position) < 7.0:
			spd = 0.0
			if rng.randf() < delta * 0.4:
				toast("HONK! Florida driver expresses feelings.")
		if e.get("interstate", false):
			node.global_position.x += float(e.dir) * spd * delta
			node.rotation.y = -PI / 2.0 if float(e.dir) > 0 else PI / 2.0
			if node.global_position.x > 455.0: node.global_position.x = -455.0
			if node.global_position.x < -455.0: node.global_position.x = 455.0
		elif e.type in ["boat", "airboat", "jetski"]:
			node.global_position.z += float(e.dir) * spd * delta
			node.rotation.y = PI if float(e.dir) > 0 else 0.0
			if node.global_position.z > 440.0: e.dir = -1.0
			if node.global_position.z < -440.0: e.dir = 1.0
		else:
			node.global_position.z += float(e.dir) * spd * delta
			node.rotation.y = 0.0 if float(e.dir) > 0 else PI
			if node.global_position.z > 445.0: node.global_position.z = -445.0
			if node.global_position.z < -445.0: node.global_position.z = 445.0

func _traffic_infractions() -> void:
	if vehicle != "car" or absf(vehicle_speed) < 3.0:
		return
	var limit := 15.0 if _district_at(player.global_position) == "Downtown" else 22.0
	if absf(vehicle_speed) > limit + 9.0 and rng.randf() < 0.25:
		_record_ticket("Speeding", 120)
	for light in traffic_lights:
		if light.state == "red" and player.global_position.distance_to(light.pos) < 15.0 \
				and absf(vehicle_speed) > 8.0 and rng.randf() < 0.5:
			_record_ticket("Ran red light", 180)
			break

func _record_ticket(what: String, fine: int) -> void:
	tickets.append({"what": what, "fine": fine, "day": day})
	heat = minf(100.0, heat + 8.0)
	messages.append("Ticket: %s - $%d fine mailed. Record in phone Skills." % [what, fine])
	toast("TICKET: %s ($%d). Police enforce traffic here." % [what, fine])

func _autotest_traffic_loot() -> void:
	# traffic moves + stops at red
	var mover: Dictionary = {}
	for e in stealables:
		if e.ambient and e.type == "car" and not e.get("interstate", false):
			mover = e; break
	var z0: float = mover.node.global_position.z
	mover.node.global_position = Vector3(3.5, 0, 300)
	for i in range(60):
		_traffic_tick(1.0 / 60.0)
	var moved := absf(mover.node.global_position.z - 300.0) > 1.0
	# drive 3 classes incl golf cart + forklift
	var drove := []
	for want in ["golfcart", "forklift", "mower"]:
		for e in stealables:
			if e.type == want:
				_drive_entity(e)
				drove.append(vehicle + ":" + want)
				_exit_vehicle()
				break
	# pickpocket success + caught + plant
	var cash0 := cash
	_pickpocket_result({"victim": "Tourist", "kind": "tourist"}, true)
	var pp_ok := cash > cash0
	_pickpocket_result({"victim": "Cop", "kind": "police"}, false)
	var caught_ok := wanted >= 1
	wanted = 0
	# loot container take-all + locked + weight
	var c: Dictionary = containers[0]
	c.locked = 0; c.loot = []; c.searched_day = -99
	_container_loot(c)
	for e in c.loot.duplicate():
		_take_loot(c, e)
	var loot_ok: bool = c.loot.is_empty()
	var locked_c: Dictionary = containers[1]
	locked_c.locked = 2
	_container_menu(1)
	var locked_ok := menu_panel.visible
	close_menu()
	# scrap breakdown/craft via workshop recipe exists + weight limit
	items.scrap = int(items.get("scrap", 0)) + 4
	var heavy := {"item": "soil", "qty": 99}
	var cap_c: Dictionary = containers[2]
	cap_c.loot = [heavy]
	_take_loot(cap_c, heavy)
	var weight_ok: bool = cap_c.loot.size() == 1  # refused, still in container
	# traffic light cycle + infraction
	traffic_lights[0].state = "red"
	var before_tickets := tickets.size()
	vehicle = "car"; vehicle_speed = 14.0
	player.global_position = traffic_lights[0].pos + Vector3(0, 1, 5)
	for i in range(10):
		_traffic_infractions()
	var ticket_ok := tickets.size() > before_tickets
	vehicle = ""; vehicle_speed = 0.0
	# interstate + eyesore reachable
	player.global_position = eyesore_top
	player.velocity = Vector3.ZERO; vel_y = 0.0
	for i in range(40):
		await get_tree().physics_frame
	var eyesore_ok := player.global_position.y > 25.0
	print("AUTOTEST_TRAFFIC moved=", moved, " drove=", drove, " interstate=", interstate_traffic.size(),
		" lights=", traffic_lights.size(), " ticket=", ticket_ok)
	print("AUTOTEST_LOOT pickpocket=", pp_ok, " caught=", caught_ok, " loot=", loot_ok,
		" locked=", locked_ok, " weight_limit=", weight_ok, " containers=", containers.size())
	print("AUTOTEST_EYESORE top_reachable=", eyesore_ok, " y=", snappedf(player.global_position.y, 0.1))
	player.global_position = START_POS
	player.velocity = Vector3.ZERO; vel_y = 0.0

# ================================================================ v0.3 VISIBLE PLANTS + EQUIPMENT
# Ian: "you should be able to see the plants and use a variety of
# equipment and buy". Plants are real 3D models per stage/strain/health;
# equipment is buyable, placed visibly in the grow room, and feeds the
# science model (light/temp/humidity/smell/power). Abstract steps only.
const EQUIPMENT := {
	"light_cfl": {"name": "CFL Bulb Rig", "price": 60, "cat": "Lights", "watts": 85, "light": 1.08, "temp": 0.6, "desc": "Cheap starter light. Low intensity, low heat, veg-leaning spectrum."},
	"light_led": {"name": "LED Panel 240W", "price": 320, "cat": "Lights", "watts": 240, "light": 1.3, "temp": 1.0, "desc": "Full-spectrum panel. Strong PAR, modest heat - the workhorse."},
	"light_hps": {"name": "HPS Lamp 600W", "price": 420, "cat": "Lights", "watts": 600, "light": 1.42, "temp": 3.2, "desc": "Flower-heavy spectrum, huge intensity, serious heat to manage."},
	"light_pro": {"name": "Full-Spectrum Pro Bar", "price": 950, "cat": "Lights", "watts": 480, "light": 1.55, "temp": 1.4, "quality": 4.0, "desc": "Tunable spectrum bars. Best photons per watt, quality bonus."},
	"tent_small": {"name": "Small Grow Tent", "price": 180, "cat": "Tents/Rooms", "watts": 0, "smell": 0.15, "desc": "Reflective walls, contained smell, stable climate."},
	"tent_large": {"name": "Large Grow Tent", "price": 520, "cat": "Tents/Rooms", "watts": 0, "smell": 0.25, "quality": 2.0, "desc": "Room to train plants wide. Better light bounce, less smell leak."},
	"room_buildout": {"name": "Grow Room Buildout", "price": 2400, "cat": "Tents/Rooms", "watts": 120, "smell": 0.4, "quality": 5.0, "desc": "Sealed, insulated, washable. Pro climate stability."},
	"greenhouse": {"name": "Backyard Greenhouse", "price": 1600, "cat": "Tents/Rooms", "watts": 0, "light": 1.18, "smell": -0.1, "desc": "Free Florida sun. Visible from the street though - smell carries."},
	"fan_osc": {"name": "Oscillating Fan", "price": 45, "cat": "Climate", "watts": 45, "temp": -0.8, "quality": 1.5, "desc": "Air movement strengthens stems, breaks up mould-friendly still air."},
	"exhaust_filter": {"name": "Inline Exhaust + Carbon Filter", "price": 260, "cat": "Climate", "watts": 90, "temp": -1.6, "hum": -6.0, "smell": 0.65, "desc": "Scrubs smell, dumps heat/humidity. The heat-management buy."},
	"ac_unit": {"name": "Portable AC Unit", "price": 480, "cat": "Climate", "watts": 900, "temp": -4.5, "hum": -8.0, "desc": "Holds temp band in a Florida summer. Power hungry."},
	"heater": {"name": "Space Heater", "price": 90, "cat": "Climate", "watts": 700, "temp": 3.5, "desc": "Cold-snap insurance for seedlings."},
	"humidifier": {"name": "Humidifier", "price": 75, "cat": "Climate", "watts": 60, "hum": 12.0, "desc": "Seedlings/veg love 55-65% RH."},
	"dehumidifier": {"name": "Dehumidifier", "price": 210, "cat": "Climate", "watts": 320, "hum": -16.0, "quality": 2.0, "desc": "Flower mould defence. Keeps buds safe at 40-50% RH."},
	"co2_tank": {"name": "CO2 Tank + Regulator", "price": 380, "cat": "Climate", "watts": 15, "light": 1.12, "quality": 3.0, "desc": "Enriched CO2 lets plants use stronger light. Sealed rooms only."},
	"watering_can": {"name": "Watering Can", "price": 18, "cat": "Water/Feed", "watts": 0, "desc": "Hand watering. Slow, honest, free to run."},
	"drip_kit": {"name": "Drip Irrigation Kit", "price": 190, "cat": "Water/Feed", "watts": 35, "quality": 2.0, "desc": "Steady moisture, no feast/famine watering swings."},
	"hydro_dwc": {"name": "Hydroponic DWC Buckets", "price": 450, "cat": "Water/Feed", "watts": 120, "light": 1.15, "quality": 3.0, "desc": "Roots in oxygenated nutrient water. Fast, unforgiving of pH drift."},
	"reservoir": {"name": "Reservoir + Pump", "price": 240, "cat": "Water/Feed", "watts": 80, "quality": 1.5, "desc": "Big stable feed tank, fewer swings, easier pH control."},
	"ph_meter": {"name": "pH/EC Meter", "price": 85, "cat": "Water/Feed", "watts": 0, "quality": 2.5, "desc": "Measure, don't guess. Precise pH/EC = no lockout surprises."},
	"nutrient_line": {"name": "Pro Nutrient Line (Grow/Bloom/Boost)", "price": 130, "cat": "Water/Feed", "watts": 0, "quality": 3.0, "desc": "Stage-matched N-P-K plus boosters."},
	"soil_premium": {"name": "Premium Soil + Coco + Perlite", "price": 55, "cat": "Water/Feed", "watts": 0, "quality": 2.0, "desc": "Drainage + aeration: roots breathe, moisture buffers."},
	"pots_large": {"name": "Large Fabric Pots (set)", "price": 65, "cat": "Pots/Tools", "watts": 0, "quality": 1.5, "desc": "Air-pruned roots, bigger root mass, bigger plants."},
	"trellis": {"name": "Trellis Net + Plant Ties", "price": 40, "cat": "Pots/Tools", "watts": 0, "quality": 2.0, "desc": "Flat canopy = even light = even buds."},
	"shears": {"name": "Pruning Shears", "price": 25, "cat": "Pots/Tools", "watts": 0, "desc": "Clean cuts, training, harvest trim."},
	"loupe": {"name": "Microscope Loupe", "price": 70, "cat": "Pots/Tools", "watts": 0, "quality": 2.0, "desc": "Read trichomes properly: clear/cloudy/amber."},
	"trim_machine": {"name": "Trim Bin + Machine", "price": 340, "cat": "Harvest/Process", "watts": 150, "quality": 2.0, "desc": "Faster, cleaner trim. Kief catcher in the bin."},
	"curing_jars": {"name": "Curing Jars (case)", "price": 60, "cat": "Harvest/Process", "watts": 0, "quality": 2.5, "desc": "Airtight cure: moisture equalises, flavour develops."},
	"vac_sealer": {"name": "Vacuum Sealer", "price": 150, "cat": "Harvest/Process", "watts": 110, "smell": 0.2, "desc": "Smell-proof storage and transport."},
	"scales_pro": {"name": "Precision Scales", "price": 95, "cat": "Harvest/Process", "watts": 0, "quality": 1.5, "desc": "Honest weights. Customers notice."},
	"label_printer": {"name": "Label Printer", "price": 120, "cat": "Harvest/Process", "watts": 20, "quality": 1.5, "desc": "Strain/date/quality labels. Brand standard."},
	"stove_pro": {"name": "Pro Stove/Oven", "price": 520, "cat": "Kitchen", "watts": 1800, "quality": 3.0, "desc": "Even bake temps for the kitchen line."},
	"mixer_pro": {"name": "Stand Mixer + Infuser", "price": 300, "cat": "Kitchen", "watts": 450, "quality": 3.0, "desc": "Consistent dose, consistent batches."},
	"press_pro": {"name": "Hydraulic Press (oils)", "price": 680, "cat": "Oils", "watts": 600, "quality": 4.0, "desc": "Temperature/pressure control for oils and concentrates."},
	"lab_bench_pro": {"name": "Lab Bench Tier 2 (abstract)", "price": 1500, "cat": "Lab", "watts": 800, "quality": 5.0, "desc": "Fictional abstract bench. Better purity/yield in-game."},
	"generator": {"name": "Generator", "price": 850, "cat": "Power", "watts": 0, "desc": "Outages/hurricanes don't kill the crop. Loud though."},
	"solar": {"name": "Solar Panels + Battery", "price": 2200, "cat": "Power", "watts": -900, "desc": "Offsets power bill, quiet backup. Florida sun pays rent."},
	"breaker_panel": {"name": "Upgraded Breaker Panel", "price": 400, "cat": "Power", "watts": 0, "desc": "Stops breaker trips under heavy equipment load."},
	"candy_thermometer": {"name": "Candy Thermometer", "price": 45, "cat": "Kitchen", "watts": 0, "quality": 1.6, "desc": "Exact sugar temps: gummies set right every time."},
	"gummy_depositor": {"name": "Gummy Depositor", "price": 520, "cat": "Kitchen", "watts": 350, "quality": 3.2, "desc": "Fills moulds fast and even: +yield, consistent dose."},
	"bottling_line": {"name": "Bottling Line", "price": 950, "cat": "Kitchen", "watts": 500, "quality": 2.4000000000000004, "desc": "Drinks bottled, capped, labelled in one pass."},
	"fridge_freezer": {"name": "Fridge / Freezer", "price": 480, "cat": "Kitchen", "watts": 220, "quality": 1.6, "desc": "Cold storage: edibles stay fresh far longer."},
	"hand_press": {"name": "Hand Press", "price": 180, "cat": "Oils", "watts": 0, "quality": 1.6, "desc": "Slow squeeze, honest oil. Entry press."},
	"rosin_plates": {"name": "Rosin Plates", "price": 640, "cat": "Oils", "watts": 800, "quality": 4.0, "desc": "Heat + pressure plates: cleaner concentrate."},
	"filtration_kit": {"name": "Filtration Kit", "price": 260, "cat": "Oils", "watts": 60, "quality": 3.2, "desc": "Polishes oils and drops: purity up."},
	"cartridge_filler": {"name": "Cartridge Filler", "price": 560, "cat": "Oils", "watts": 240, "quality": 2.4000000000000004, "desc": "Fills carts without the mess or waste."},
	"storage_safe": {"name": "Light-Proof Storage Safe", "price": 390, "cat": "Oils", "watts": 0, "quality": 1.6, "desc": "Dark + cool: oils stop degrading on the shelf."},
	"fume_hood": {"name": "Fume Hood", "price": 820, "cat": "Lab", "watts": 420, "quality": 2.4000000000000004, "desc": "Safer bench, less smell, fewer questions."},
	"precision_scales": {"name": "Precision Scales", "price": 210, "cat": "Lab", "watts": 20, "quality": 3.2, "desc": "Dose accuracy: purity and consistency up."},
	"tablet_press": {"name": "Tablet Press", "price": 1150, "cat": "Lab", "watts": 650, "quality": 3.2, "desc": "Stamps uniform tablets (abstract process)."},
	"blister_sealer": {"name": "Blister Pack Sealer", "price": 470, "cat": "Lab", "watts": 380, "quality": 1.6, "desc": "Sealed packs: longer shelf life, pro look."},
	"soap_cutter": {"name": "Soap Cutter", "price": 130, "cat": "Legit Goods", "watts": 0, "quality": 1.6, "desc": "Clean bars, even cure, better display."},
	"candle_melter": {"name": "Candle Melter", "price": 240, "cat": "Legit Goods", "watts": 600, "quality": 2.4000000000000004, "desc": "Wax at pour temp all day: no sinkholes."},
	"coffee_roaster": {"name": "Coffee Roaster", "price": 690, "cat": "Legit Goods", "watts": 1200, "quality": 4.0, "desc": "Fresh roast profiles: cafe-grade bags."},
	"grinder": {"name": "Burr Grinder", "price": 190, "cat": "Legit Goods", "watts": 180, "quality": 2.4000000000000004, "desc": "Even grind for coffee and kitchen work."},
	"display_shelves": {"name": "Display Shelves", "price": 320, "cat": "Legit Goods", "watts": 40, "quality": 1.6, "desc": "Front-shop display: legit goods sell faster."}
,
}
var owned_equipment := {"light_cfl": 1, "fan_osc": 1, "watering_can": 1, "shears": 1}
var equip_room := "motel_room"
var equip_nodes := {}
var breaker_tripped := false
var power_bill_due := 0

func _equip_stats() -> Dictionary:
	var st := {"light": 1.0, "temp": 0.0, "hum": 0.0, "smell": 0.0, "quality": 0.0, "watts": 0}
	for id in owned_equipment.keys():
		if not EQUIPMENT.has(id):
			continue
		var e: Dictionary = EQUIPMENT[id]
		var n := int(owned_equipment[id])
		if e.has("light"): st.light = float(st.light) * pow(float(e.light), float(mini(n, 2)))
		st.temp = float(st.temp) + float(e.get("temp", 0.0)) * float(mini(n, 2))
		st.hum = float(st.hum) + float(e.get("hum", 0.0)) * float(mini(n, 2))
		st.smell = clampf(float(st.smell) + float(e.get("smell", 0.0)) * float(n), -0.3, 0.92)
		st.quality = float(st.quality) + float(e.get("quality", 0.0)) * float(mini(n, 2))
		st.watts = int(st.watts) + int(e.get("watts", 0)) * n
	if upgrades.get("grow_light", false):
		st.light = float(st.light) * 1.18
		st.watts = int(st.watts) + 240
	if breaker_tripped:
		st.light = float(st.light) * 0.45
	return st

func _equip_model(id: String) -> Node3D:
	var n := Node3D.new()
	var e: Dictionary = EQUIPMENT[id]
	match str(e.cat):
		"Lights":
			var bar_mat := "led_purple" if id == "light_pro" else "growlight"
			box(n, Vector3(0, 0, 0), Vector3(3.4, 0.22, 1.5), "darkgrey")
			box(n, Vector3(0, -0.16, 0), Vector3(3.2, 0.12, 1.3), bar_mat)
			for sx in [-1.45, 1.45]:
				cyl(n, Vector3(sx, 0.55, 0), Vector3(0.07, 0.9, 0.07), "chrome")
			var glow := OmniLight3D.new()
			glow.position = Vector3(0, -0.7, 0)
			glow.omni_range = 9.0
			glow.light_energy = 0.85
			glow.light_color = Color(1.0, 0.82, 0.95) if id == "light_pro" else Color(1.0, 0.94, 0.82)
			n.add_child(glow)
		"Climate":
			if id == "fan_osc":
				cyl(n, Vector3(0, 0.75, 0), Vector3(0.16, 1.5, 0.16), "darkgrey")
				var cage := cyl(n, Vector3(0, 1.85, 0), Vector3(1.25, 0.4, 1.25), "grey")
				cage.rotation.x = PI / 2.0
				ball(n, Vector3(0, 1.85, 0.24), Vector3(0.42, 0.42, 0.3), "chrome")
			elif id == "exhaust_filter":
				var duct := cyl(n, Vector3(0, 0, 0), Vector3(0.85, 3.6, 0.85), "chrome")
				duct.rotation.z = PI / 2.0
				cyl(n, Vector3(2.2, 0, 0), Vector3(1.05, 1.5, 1.05), "darkgrey").rotation.z = PI / 2.0
			elif id == "co2_tank":
				cyl(n, Vector3(0, 0.85, 0), Vector3(0.72, 1.7, 0.72), "green")
				cyl(n, Vector3(0, 1.85, 0), Vector3(0.3, 0.35, 0.3), "chrome")
				ball(n, Vector3(0.28, 1.95, 0.2), Vector3(0.3, 0.3, 0.14), "white")
			else:
				box(n, Vector3(0, 0.85, 0), Vector3(1.7, 1.7, 1.15), "white")
				for i in range(4):
					box(n, Vector3(0, 0.45 + i * 0.3, 0.6), Vector3(1.4, 0.13, 0.08), "darkgrey")
				box(n, Vector3(0.55, 1.45, 0.6), Vector3(0.55, 0.3, 0.08), "glass")
		"Water/Feed":
			if id in ["hydro_dwc", "reservoir"]:
				cyl(n, Vector3(0, 0.55, 0), Vector3(1.5, 1.1, 1.5), "blue" if id == "hydro_dwc" else "darkgrey")
				cyl(n, Vector3(0, 1.16, 0), Vector3(1.35, 0.14, 1.35), "water")
				box(n, Vector3(0.95, 0.4, 0.5), Vector3(0.55, 0.8, 0.55), "grey")
			elif id == "drip_kit":
				cyl(n, Vector3(0, 0.7, 0), Vector3(1.2, 1.4, 1.2), "teal")
				for i in range(4):
					var tube := cyl(n, Vector3(-1.6 + i * 1.05, 0.25, 0.9), Vector3(0.09, 2.2, 0.09), "black")
					tube.rotation.x = PI / 2.0
			else:
				box(n, Vector3(0, 0.5, 0), Vector3(1.25, 1.0, 0.95), "teal")
				cyl(n, Vector3(0.85, 0.72, 0), Vector3(0.16, 1.15, 0.16), "chrome").rotation.z = 0.8
		"Tents/Rooms":
			box(n, Vector3(0, 2.0, -1.9), Vector3(5.4, 4.0, 0.18), "tent_fabric")
			box(n, Vector3(-2.65, 2.0, 0), Vector3(0.18, 4.0, 3.9), "tent_fabric")
			box(n, Vector3(2.65, 2.0, 0), Vector3(0.18, 4.0, 3.9), "tent_fabric")
			box(n, Vector3(0, 4.05, 0), Vector3(5.4, 0.2, 3.9), "tent_fabric")
			box(n, Vector3(0, 2.0, 1.92), Vector3(5.4, 4.0, 0.1), "glass")
		"Power":
			if id == "solar":
				for i in range(3):
					var panel := box(n, Vector3(-2.2 + i * 2.2, 0.7, 0), Vector3(2.0, 0.14, 2.8), "blue")
					panel.rotation.x = -0.42
					box(n, Vector3(-2.2 + i * 2.2, 0.25, 0.7), Vector3(0.18, 0.7, 0.18), "chrome")
			elif id == "generator":
				box(n, Vector3(0, 0.65, 0), Vector3(2.2, 1.3, 1.4), "red")
				box(n, Vector3(0, 1.05, 0.72), Vector3(1.6, 0.55, 0.1), "black")
				cyl(n, Vector3(0.8, 1.55, -0.4), Vector3(0.22, 0.7, 0.22), "darkgrey")
			else:
				box(n, Vector3(0, 1.3, 0), Vector3(1.15, 2.2, 0.4), "grey")
				for i in range(6):
					box(n, Vector3(-0.28 + float(i % 2) * 0.56, 0.75 + float(i / 2) * 0.5, 0.24), Vector3(0.4, 0.3, 0.1), "black")
		_:
			box(n, Vector3(0, 0.55, 0), Vector3(1.6, 1.1, 1.15), "grey")
			box(n, Vector3(0, 1.18, 0), Vector3(1.75, 0.16, 1.3), "wood")
			cyl(n, Vector3(-0.45, 1.5, 0), Vector3(0.42, 0.5, 0.42), "glass")
			box(n, Vector3(0.45, 1.42, 0.2), Vector3(0.7, 0.32, 0.6), "chrome")
	return n

func _build_equipment_visuals(r: Node, room_id: String, big: bool) -> void:
	var spots := {
		"light_cfl": Vector3(-5.5, 3.55, -3.2), "light_led": Vector3(-5.5, 3.6, -3.2),
		"light_hps": Vector3(-5.5, 3.65, -3.2), "light_pro": Vector3(-5.5, 3.7, -3.2),
		"fan_osc": Vector3(-9.2, 0, 0.8), "exhaust_filter": Vector3(-5.5, 4.35, -5.6),
		"ac_unit": Vector3(8.8, 0, -5.8), "heater": Vector3(9.0, 0, -1.9),
		"humidifier": Vector3(-9.0, 0, -5.6), "dehumidifier": Vector3(-3.5, 0, 6.0),
		"co2_tank": Vector3(-9.3, 0, -3.4), "drip_kit": Vector3(-2.2, 0, -5.9),
		"hydro_dwc": Vector3(-1.2, 0, -5.9), "reservoir": Vector3(0.6, 0, -5.9),
		"generator": Vector3(9.0, 0, -2.5), "breaker_panel": Vector3(9.55, 0.4, 0.5),
		"tent_small": Vector3(-5.5, 0, -3.2), "tent_large": Vector3(-5.5, 0, -3.2),
		"room_buildout": Vector3(-5.5, 0, -3.2),
	}
	if big:
		for k in spots.keys():
			spots[k] = spots[k] * Vector3(1.55, 1.0, 1.35)
	equip_nodes[room_id] = {}
	for id in EQUIPMENT.keys():
		if id in ["greenhouse", "solar"]:
			continue
		var node := _equip_model(id)
		node.position = spots.get(id, Vector3(6.5, 1.28, 0.5))
		r.add_child(node)
		equip_nodes[room_id][id] = node
	_refresh_equipment_visuals()

func _refresh_equipment_visuals() -> void:
	for room_id in equip_nodes.keys():
		for id in equip_nodes[room_id].keys():
			var node: Node3D = equip_nodes[room_id][id]
			node.visible = int(owned_equipment.get(id, 0)) > 0 and (room_id == equip_room or id in ["generator", "breaker_panel"])
	# outdoor greenhouse + solar built once in world, toggled here
	if has_meta("greenhouse_node"):
		(get_meta("greenhouse_node") as Node3D).visible = int(owned_equipment.get("greenhouse", 0)) > 0
	if has_meta("solar_node"):
		(get_meta("solar_node") as Node3D).visible = int(owned_equipment.get("solar", 0)) > 0

func _build_outdoor_equipment() -> void:
	var gh := Node3D.new()
	gh.position = Vector3(-218, 0, -252)
	add_child(gh)
	for sx in [-5.0, 5.0]:
		for sz in [-4.0, 4.0]:
			cyl(gh, Vector3(sx, 1.6, sz), Vector3(0.24, 3.2, 0.24), "chrome", true)
	box(gh, Vector3(0, 1.7, -4.05), Vector3(10.4, 3.4, 0.14), "glass")
	box(gh, Vector3(-5.05, 1.7, 0), Vector3(0.14, 3.4, 8.2), "glass")
	box(gh, Vector3(5.05, 1.7, 0), Vector3(0.14, 3.4, 8.2), "glass")
	var roof_l := box(gh, Vector3(-2.6, 4.15, 0), Vector3(5.9, 0.14, 8.6), "glass")
	roof_l.rotation.z = 0.42
	var roof_r := box(gh, Vector3(2.6, 4.15, 0), Vector3(5.9, 0.14, 8.6), "glass")
	roof_r.rotation.z = -0.42
	for i in range(6):
		cyl(gh, Vector3(-3.8 + float(i % 3) * 3.8, 0.5, -2.2 + float(i / 3) * 4.4), Vector3(1.15, 1.0, 1.15), "brown", true)
		ball(gh, Vector3(-3.8 + float(i % 3) * 3.8, 1.75, -2.2 + float(i / 3) * 4.4), Vector3(1.7, 1.9, 1.7), "leaf2")
	label3d(gh, Vector3(0, 5.6, 4.3), "GREENHOUSE", 72, Color(0.75, 1, 0.8))
	set_meta("greenhouse_node", gh)
	var solar := _equip_model("solar")
	solar.position = Vector3(-330, 7.55, 330)
	add_child(solar)
	set_meta("solar_node", solar)
	_refresh_equipment_visuals()

func _phone_equipment_page() -> void:
	var st := _equip_stats()
	_lbl(phone_content, "EQUIPMENT - gear placed in: %s" % equip_room.replace("_", " "), 22, UI_ACCENT)
	_lbl(phone_content, "Power draw %dW (bill ~$%d/day) - light x%.2f - temp %+.1fC - humidity %+.0f%% - smell blocked %d%% - quality +%d%s" % [
		int(st.watts), power_bill_due, float(st.light), float(st.temp), float(st.hum),
		int(float(st.smell) * 100.0), int(st.quality),
		" - BREAKER TRIPPED" if breaker_tripped else ""], 19).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for room_id in ["motel_room", "house", "warehouse"]:
		var rid: String = room_id
		var mv := _btn(phone_content, "Move gear to " + rid.replace("_", " "), 19)
		mv.pressed.connect(func() -> void:
			equip_room = rid
			_refresh_equipment_visuals()
			toast("Equipment moved to " + rid.replace("_", " ") + ".")
			_refresh_phone())
	if breaker_tripped:
		var fix := _btn(phone_content, "Reset breaker (or buy upgraded panel)", 20)
		fix.pressed.connect(func() -> void:
			breaker_tripped = false
			toast("Breaker reset. Lights back to full.")
			_refresh_phone())
	_lbl(phone_content, "--- Owned gear by family (sell = 50% back) ---", 20)
	for cat_name in ["Lights", "Tents/Rooms", "Climate", "Water/Feed", "Pots/Tools", "Harvest/Process", "Kitchen", "Oils", "Lab", "Legit Goods", "Power"]:
		var cat_ids: Array = []
		for id in owned_equipment.keys():
			if int(owned_equipment[id]) > 0 and EQUIPMENT.has(id) and str(EQUIPMENT[id].cat) == cat_name:
				cat_ids.append(id)
		if cat_ids.is_empty():
			continue
		_lbl(phone_content, "- %s -" % cat_name, 20, UI_ACCENT)
		for id in cat_ids:
			var e: Dictionary = EQUIPMENT[id]
			var eid: String = id
			_lbl(phone_content, "%s x%d %dW - %s" % [e.name, int(owned_equipment[id]), int(e.watts), e.desc], 18).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var sell := _btn(phone_content, "  Sell one %s (+$%d)" % [e.name, int(e.price) / 2], 18)
			sell.pressed.connect(func() -> void:
				owned_equipment[eid] = int(owned_equipment[eid]) - 1
				cash += int(EQUIPMENT[eid].price) / 2
				_refresh_equipment_visuals(); _refresh_all_ui(); _refresh_phone())
	_lbl(phone_content, "Buy more at Palmetto Grow Supply, Bulk Barn and Flats Hardware - lights, climate, hydro, harvest and power gear with specs in the shop list.", 18).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART



func _demo_plants(room_id: String) -> void:
	var strains := ["Palmetto Purple", "Sunshine Haze", "Swamp Gas", "Mango Mirage"]
	var idx := 0
	for pi in pot_rooms.get(room_id, []):
		var p: Dictionary = pots[pi]
		p.strain = strains[idx % 4]
		p.growth = [0.12, 0.42, 0.78, 1.02][idx % 4]
		p.maturity = 0.55 if p.growth > 0.95 else 0.1
		p.health = 92.0
		p.moisture = 58.0
		p["_vis_key"] = ""
		_update_plant_visual(p)
		idx += 1

func _autotest_equipment() -> void:
	cash = 5000
	var shop := _business_by_id("grow")
	shop.stock["light_led"] = 3
	shop.stock["fan_osc"] = 3
	var before := _equip_stats()
	_buy_item(shop, "light_led", 1)
	_buy_item(shop, "fan_osc", 1)
	close_menu()
	var after := _equip_stats()
	print("AUTOTEST equipment light ", before.light, " -> ", after.light, " watts=", after.watts, " owned=", owned_equipment.get("light_led", 0))
	# visible plant stages
	var p: Dictionary = pots[0]
	p.strain = "Palmetto Purple"; p.health = 95.0; p.moisture = 58.0
	for g in [0.1, 0.42, 0.8, 1.02]:
		p.growth = g
		p.maturity = 0.55 if g > 0.95 else 0.05
		p["_vis_key"] = ""
		_update_plant_visual(p)
		print("AUTOTEST plant stage=", _plant_stage(p), " children=", p.node.get_child_count())
	_harvest(p)
	print("AUTOTEST_EQUIPMENT_OK light_up=", float(after.light) > float(before.light), " batches=", batches.size())
	# one equipment item per craft family + craft + visible stock
	var fam_gear := {"kitchen": "gummy_depositor", "oils": "rosin_plates", "lab": "tablet_press", "legit": "coffee_roaster"}
	for fam in fam_gear.keys():
		var gid: String = fam_gear[fam]
		shop.stock[gid] = 2
		cash = 9000
		var before_n := int(owned_equipment.get(gid, 0))
		_buy_item(shop, gid, 1)
		close_menu()
		assert(int(owned_equipment.get(gid, 0)) == before_n + 1)
	items["flour"] = 9
	items["lemon"] = 9
	items["coffee"] = 9
	items["cocoa"] = 9
	items["sugar"] = 9
	items["butter"] = 9
	items["carrier_oil"] = 9
	items["wax"] = 9
	items["soap_base"] = 9
	items["precursor_a"] = 9
	items["precursor_b"] = 9
	batches.append({"strain": "Swamp Gas", "qty": 30, "quality": 82.0, "state": "cured"})
	var bagged_before := bagged.size()
	for station in ["kitchen", "press", "lab", "workshop"]:
		if RECIPES.has(station) and not RECIPES[station].is_empty():
			_craft(RECIPES[station][0], station, "motel_room")
	_refresh_craft_visuals()
	var visible_stock := 0
	for fam in craft_stock_nodes.motel_room.keys():
		for nd in craft_stock_nodes.motel_room[fam]:
			if nd.visible:
				visible_stock += 1
	print("AUTOTEST_CRAFTFAMILIES_OK bagged=%d->%d visible_stock=%d anim=%d" % [bagged_before, bagged.size(), visible_stock, craft_anim.size()])
	assert(craft_anim.size() > 8)

# ================================================================ v0.3 VISIBLE CRAFTING (all families)
# Ian: "same for other craftable items". Every station shows its work:
# trays browning, press dripping, flasks bubbling, soap curing, jars filling.
var craft_anim := []        # {node, kind, base_y, phase}
var craft_stock_nodes := {} # room -> {family: [nodes]} finished-goods shelves

func _jar(parent: Node, pos: Vector3, fill_mat: String, fill_h := 0.34) -> void:
	cyl(parent, pos + Vector3(0, 0.3, 0), Vector3(0.5, 0.6, 0.5), "glass")
	cyl(parent, pos + Vector3(0, 0.12 + fill_h / 2.0, 0), Vector3(0.42, fill_h, 0.42), fill_mat)
	cyl(parent, pos + Vector3(0, 0.66, 0), Vector3(0.54, 0.12, 0.54), "gold")

func _build_craft_visuals(r: Node, room_id: String, big: bool) -> void:
	var dry_x := 6.5 if not big else 10.0
	craft_stock_nodes[room_id] = {"kitchen": [], "oils": [], "lab": [], "legit": [], "flower": []}
	# --- KITCHEN station dressing (west-south counter): trays, bowls, moulds, pitchers, ingredients
	var k := Node3D.new()
	k.position = Vector3(-6.8 if not big else -11.0, 1.28, 5.4 if not big else 3.6)
	k.rotation.y = PI if not big else PI / 2.0
	r.add_child(k)
	for i in range(2):
		box(k, Vector3(-1.5 + i * 1.7, 0.1, 0.35), Vector3(1.45, 0.14, 1.05), "chrome")
		for bx in range(3):
			for bz in range(2):
				box(k, Vector3(-1.95 + i * 1.7 + bx * 0.45, 0.26, 0.12 + bz * 0.46), Vector3(0.38, 0.2, 0.38),
					"brown" if i == 0 else "orange")
	var bowl := cyl(k, Vector3(0.4, 0.28, -0.45), Vector3(0.95, 0.5, 0.95), "teal")
	cyl(k, Vector3(0.4, 0.55, -0.45), Vector3(0.82, 0.12, 0.82), "cream")
	craft_anim.append({"node": bowl, "kind": "stir", "base_y": 0.28, "phase": 0.0})
	for i in range(4):
		box(k, Vector3(1.55, 0.12, -0.75 + i * 0.42), Vector3(0.85, 0.16, 0.34), "pink")
		for gi in range(4):
			ball(k, Vector3(1.28 + gi * 0.19, 0.26, -0.75 + i * 0.42), Vector3(0.15, 0.15, 0.15),
				["red", "orange", "green", "purple"][gi])
	cyl(k, Vector3(-2.15, 0.42, -0.55), Vector3(0.62, 0.85, 0.62), "glass")
	cyl(k, Vector3(-2.15, 0.38, -0.55), Vector3(0.54, 0.66, 0.54), "yellow")
	ball(k, Vector3(-2.15, 0.92, -0.55), Vector3(0.34, 0.18, 0.34), "yellow")
	for i in range(4):
		_jar(k, Vector3(-0.9 + i * 0.62, 0.0, -0.82), ["white", "cream", "brown", "orange"][i], 0.3)
	# --- OILS / PRESS station (east bench): press, drip jar, infuser, tins, droppers, cartridges
	var o := Node3D.new()
	o.position = Vector3(dry_x, 1.28, 2.6 if not big else 4.4)
	r.add_child(o)
	box(o, Vector3(-1.5, 0.55, -0.4), Vector3(1.15, 1.1, 1.0), "darkgrey")
	var ram := box(o, Vector3(-1.5, 0.32, 0.35), Vector3(0.85, 0.5, 0.75), "chrome")
	craft_anim.append({"node": ram, "kind": "press", "base_y": 0.32, "phase": 1.0})
	box(o, Vector3(-1.5, 0.06, 0.35), Vector3(0.95, 0.12, 0.85), "gold")
	_jar(o, Vector3(-0.55, 0.0, 0.55), "gold", 0.42)
	var drip := ball(o, Vector3(-0.95, 0.55, 0.5), Vector3(0.13, 0.24, 0.13), "gold")
	craft_anim.append({"node": drip, "kind": "drip", "base_y": 0.55, "phase": 0.0})
	cyl(o, Vector3(0.45, 0.42, -0.5), Vector3(0.95, 0.85, 0.95), "chrome")
	cyl(o, Vector3(0.45, 0.9, -0.5), Vector3(0.82, 0.12, 0.82), "green")
	for i in range(4):
		cyl(o, Vector3(1.35 + float(i % 2) * 0.55, 0.16, -0.55 + float(i / 2) * 0.55), Vector3(0.44, 0.3, 0.44), "teal")
		cyl(o, Vector3(1.35 + float(i % 2) * 0.55, 0.36, -0.55 + float(i / 2) * 0.55), Vector3(0.46, 0.1, 0.46), "gold")
	for i in range(5):
		cyl(o, Vector3(0.9 + i * 0.34, 0.3, 0.68), Vector3(0.2, 0.6, 0.2), "glass")
		cyl(o, Vector3(0.9 + i * 0.34, 0.68, 0.68), Vector3(0.13, 0.2, 0.13), "black")
	# --- MIXING bench (east-mid): bowls + ingredient jars + named strain jars
	var m := Node3D.new()
	m.position = Vector3(dry_x, 1.28, 0.5)
	r.add_child(m)
	cyl(m, Vector3(-1.3, 0.26, 0.2), Vector3(1.05, 0.5, 1.05), "purple")
	cyl(m, Vector3(-1.3, 0.52, 0.2), Vector3(0.9, 0.14, 0.9), "green")
	for i in range(6):
		_jar(m, Vector3(-0.2 + i * 0.58, 0.0, -0.62),
			["yellow", "orange", "pink", "teal", "red", "cream"][i], 0.36)
	for i in range(3):
		_jar(m, Vector3(0.5 + i * 0.72, 0.0, 0.62), ["purple", "yellow", "green"][i], 0.44)
	box(m, Vector3(-2.15, 0.3, 0.55), Vector3(0.75, 0.6, 0.55), "chrome")
	# --- LEGIT GOODS workshop (south bench): soap moulds, candles, coffee, bait tubs
	var l := Node3D.new()
	l.position = Vector3(0.5, 1.28, 5.1)
	l.rotation.y = PI
	r.add_child(l)
	for i in range(3):
		box(l, Vector3(-1.9 + i * 0.85, 0.16, 0.45), Vector3(0.72, 0.32, 0.95), "wood")
		box(l, Vector3(-1.9 + i * 0.85, 0.36, 0.45), Vector3(0.6, 0.14, 0.82), ["pink", "teal", "cream"][i])
	for i in range(4):
		cyl(l, Vector3(0.75 + i * 0.52, 0.3, 0.5), Vector3(0.4, 0.6, 0.4), "glass")
		cyl(l, Vector3(0.75 + i * 0.52, 0.3, 0.5), Vector3(0.34, 0.48, 0.34), ["orange", "pink", "yellow", "purple"][i])
		cyl(l, Vector3(0.75 + i * 0.52, 0.68, 0.5), Vector3(0.05, 0.22, 0.05), "black")
		var flame := ball(l, Vector3(0.75 + i * 0.52, 0.86, 0.5), Vector3(0.11, 0.2, 0.11), "gold")
		craft_anim.append({"node": flame, "kind": "flame", "base_y": 0.86, "phase": float(i)})
	cyl(l, Vector3(-1.6, 0.55, -0.55), Vector3(0.95, 1.1, 0.95), "red")
	cyl(l, Vector3(-1.6, 1.18, -0.55), Vector3(0.7, 0.22, 0.7), "brown")
	for i in range(3):
		box(l, Vector3(-0.35 + i * 0.62, 0.42, -0.6), Vector3(0.52, 0.85, 0.4), "brown")
		box(l, Vector3(-0.35 + i * 0.62, 0.55, -0.38), Vector3(0.4, 0.45, 0.06), "cream")
	cyl(l, Vector3(1.95, 0.4, -0.55), Vector3(0.85, 0.8, 0.85), "blue")
	cyl(l, Vector3(1.95, 0.84, -0.55), Vector3(0.72, 0.12, 0.72), "brown")
	# --- LAB bench dressing (warehouse north bench; abstract fictional kit)
	if big:
		var lab := Node3D.new()
		lab.position = Vector3(0, 1.28, -7.8)
		r.add_child(lab)
		for i in range(4):
			var flask := ball(lab, Vector3(-1.9 + i * 0.85, 0.38, -0.35), Vector3(0.36, 0.44, 0.36), "glass")
			var liquid := ball(lab, Vector3(-1.9 + i * 0.85, 0.28, -0.35), Vector3(0.28, 0.26, 0.28),
				["teal", "pink", "purple", "green"][i])
			craft_anim.append({"node": liquid, "kind": "bubble", "base_y": 0.28, "phase": float(i) * 1.3})
			cyl(lab, Vector3(-1.9 + i * 0.85, 0.95, -0.35), Vector3(0.2, 0.55, 0.2), "glass")
		box(lab, Vector3(1.15, 0.12, 0.45), Vector3(1.7, 0.14, 1.0), "chrome")
		for i in range(8):
			ball(lab, Vector3(0.55 + float(i % 4) * 0.4, 0.3, 0.25 + float(i / 4) * 0.42),
				Vector3(0.17, 0.2, 0.17), "white")
		box(lab, Vector3(2.25, 0.62, -0.4), Vector3(0.95, 1.25, 0.95), "grey")
		var stamp := box(lab, Vector3(2.25, 0.32, 0.55), Vector3(0.7, 0.45, 0.7), "chrome")
		craft_anim.append({"node": stamp, "kind": "press", "base_y": 0.32, "phase": 2.0})
		for i in range(6):
			cyl(lab, Vector3(1.75 + float(i % 3) * 0.5, 0.14, 0.62 + float(i / 3) * 0.001), Vector3(0.34, 0.2, 0.34), "white")
	# --- finished-goods stock shelves (fill as you craft/package)
	var shelf_pos := Vector3(3.4, 0, -6.35) if not big else Vector3(6.5, 0, -9.35)
	_shelf_row(r, shelf_pos, 0.0, ["cream", "gold", "teal", "pink"])
	var fam_mats := {"kitchen": "orange", "oils": "gold", "lab": "purple", "legit": "teal", "flower": "green"}
	var fam_list := ["kitchen", "oils", "lab", "legit", "flower"]
	for fi in range(fam_list.size()):
		for i in range(4):
			var item := Node3D.new()
			item.position = shelf_pos + Vector3(-2.4 + fi * 1.2, 1.55, 0.55)
			item.visible = false
			r.add_child(item)
			_jar(item, Vector3(float(i % 2) * 0.55 - 0.27, float(i / 2) * 0.72, 0), fam_mats[fam_list[fi]], 0.4)
			craft_stock_nodes[room_id][fam_list[fi]].append(item)
	var stock_tag := label3d(r, shelf_pos + Vector3(0, 2.85, 0.6), "FINISHED GOODS", 54, Color(1, 0.92, 0.7), true)
	stock_tag.pixel_size = 0.003
	_refresh_craft_visuals()

func _refresh_craft_visuals() -> void:
	var counts_fam := {"kitchen": 0, "oils": 0, "lab": 0, "legit": 0, "flower": 0}
	for product in bagged.keys():
		var fam: String = str(bagged[product].get("family", "flower"))
		if counts_fam.has(fam):
			counts_fam[fam] = int(counts_fam[fam]) + int(bagged[product].qty)
	for room_id in craft_stock_nodes.keys():
		for fam in craft_stock_nodes[room_id].keys():
			var nodes: Array = craft_stock_nodes[room_id][fam]
			for i in range(nodes.size()):
				nodes[i].visible = int(counts_fam.get(fam, 0)) > i * 3

func _animate_craft() -> void:
	var t := Time.get_ticks_msec() * 0.001
	for a in craft_anim:
		var node: Node3D = a.node
		if not is_instance_valid(node):
			continue
		if not a.has("base_scale"):
			a["base_scale"] = node.scale
		var bs: Vector3 = a.base_scale
		match str(a.kind):
			"press":
				node.position.y = float(a.base_y) + absf(sin(t * 1.7 + float(a.phase))) * 0.34
			"drip":
				node.position.y = float(a.base_y) - fmod(t * 0.55 + float(a.phase), 0.5)
				node.scale = bs * (0.8 + fmod(t * 0.55, 0.5))
			"bubble":
				var sc := 1.0 + sin(t * 3.1 + float(a.phase)) * 0.09
				node.scale = Vector3(bs.x * sc, bs.y * (1.0 + sin(t * 4.3 + float(a.phase)) * 0.13), bs.z * sc)
			"flame":
				node.scale = Vector3(bs.x * (1.0 + sin(t * 9.0 + float(a.phase) * 2.0) * 0.22),
					bs.y * (1.0 + sin(t * 11.0 + float(a.phase)) * 0.3), bs.z)
			"stir":
				node.rotation.y = t * 1.4

# ================================================================ v0.4 STATIC GEOMETRY BATCHING
# Mobile problem: the town is built from ~27,700 separate MeshInstance3D
# nodes. Each one is its own draw call, which is what actually kills frame
# rate on a phone - not vertex count (1.4M verts is fine, 27k draw calls
# is not). Every static builder now registers its container here, and after
# the world is fully built we merge those meshes per material, per spatial
# chunk, into a handful of large meshes. Chunks keep frustum culling working.
# Anything that moves or is toggled at runtime is excluded by instance id.
var static_roots: Array = []        # [{node, cell}]
var _batch_arr_cache := {}

func _mark_static(n: Node, cell := 96.0) -> void:
	if n == null:
		return
	static_roots.append({"node": n, "cell": cell})

func _dynamic_node_ids() -> Dictionary:
	var ids := {}
	var add := func(n) -> void:
		if n != null and is_instance_valid(n) and n is Node:
			ids[(n as Node).get_instance_id()] = true
	for p in pots:
		add.call(p.get("node"))
		add.call(p.get("plant_node"))
	for a in craft_anim:
		add.call(a.get("node"))
	for room in craft_stock_nodes.values():
		if room is Dictionary:
			for arr in room.values():
				if arr is Array:
					for n in arr:
						add.call(n)
	for room in equip_nodes.values():
		if room is Dictionary:
			for n in room.values():
				add.call(n)
	for a in animals:
		add.call(a.get("node"))
	for p in peds:
		add.call(p.get("node"))
	for c in cops:
		add.call(c.get("node"))
	for c in customers:
		add.call(c.get("node"))
	for s in stealables:
		add.call(s.get("node"))
	for b in buoy_nodes:
		add.call(b)
	for c in clouds:
		add.call(c)
	for f in fireflies:
		add.call(f.get("node"))
	if parked_vehicle is Dictionary:
		add.call(parked_vehicle.get("node"))
	add.call(player)
	add.call(head)
	add.call(camera)
	add.call(marker)
	add.call(flood_plane)
	add.call(bobber)
	add.call(viewmodel)
	if has_meta("greenhouse_node"):
		add.call(get_meta("greenhouse_node"))
	if has_meta("solar_node"):
		add.call(get_meta("solar_node"))
	return ids

func _collect_batch(n: Node, dyn: Dictionary, groups: Dictionary, cell: float) -> void:
	if dyn.has(n.get_instance_id()):
		return
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.get_child_count() == 0 and mi.mesh != null and mi.material_override != null \
				and mi.is_visible_in_tree() and not mi.is_queued_for_deletion():
			var gt := mi.global_transform
			var cx := floori(gt.origin.x / cell)
			var cz := floori(gt.origin.z / cell)
			var shadow := 1 if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else 0
			var key := "%d|%d|%d|%d" % [mi.material_override.get_instance_id(), cx, cz, shadow]
			if not groups.has(key):
				groups[key] = {"mat": mi.material_override, "shadow": shadow, "items": []}
			groups[key].items.append(mi)
			return
	for c in n.get_children():
		_collect_batch(c, dyn, groups, cell)

func _surface_arrays_cached(mesh: Mesh, s: int) -> Array:
	var key := "%d|%d" % [mesh.get_instance_id(), s]
	if _batch_arr_cache.has(key):
		return _batch_arr_cache[key]
	var a := mesh.surface_get_arrays(s)
	_batch_arr_cache[key] = a
	return a

func _merge_items(items: Array) -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for mi in items:
		if not is_instance_valid(mi):
			continue
		var gt: Transform3D = mi.global_transform
		var nxf := Transform3D(gt.basis.orthonormalized(), Vector3.ZERO)
		var mesh: Mesh = mi.mesh
		for s in mesh.get_surface_count():
			var a := _surface_arrays_cached(mesh, s)
			if a.size() == 0:
				return null
			var v = a[Mesh.ARRAY_VERTEX]
			var nn = a[Mesh.ARRAY_NORMAL]
			var uv = a[Mesh.ARRAY_TEX_UV]
			var ind = a[Mesh.ARRAY_INDEX]
			if v == null or nn == null or uv == null or ind == null:
				return null
			var base := verts.size()
			verts.append_array(gt * v)
			norms.append_array(nxf * nn)
			uvs.append_array(uv)
			for i in ind.size():
				idx.append(base + int(ind[i]))
	if verts.is_empty() or idx.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m

func _batch_static_geometry() -> void:
	var t0 := Time.get_ticks_msec()
	var dyn := _dynamic_node_ids()
	var groups := {}
	for entry in static_roots:
		var root = entry.node
		if root == null or not is_instance_valid(root):
			continue
		_collect_batch(root, dyn, groups, float(entry.cell))
	var batched := Node3D.new()
	batched.name = "StaticBatched"
	add_child(batched)
	var merged := 0
	var built := 0
	var skipped := 0
	for key in groups.keys():
		var g: Dictionary = groups[key]
		var items: Array = g.items
		var am := _merge_items(items)
		if am == null:
			skipped += items.size()
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.material_override = g.mat
		mi.cast_shadow = g.shadow
		batched.add_child(mi)
		built += 1
		merged += items.size()
		for it in items:
			var par: Node = (it as Node).get_parent()
			if par != null:
				par.remove_child(it)
			it.queue_free()
	_batch_arr_cache.clear()
	print("BATCH_OK merged=", merged, " meshes=", built, " skipped=", skipped,
		" ms=", Time.get_ticks_msec() - t0)

# ================================================================ v0.5 PROCEDURAL AUDIO
# No sample files, no licences: every sound is synthesised into an
# AudioStreamWAV at load time from oscillators and filtered noise. Three
# buses under Master (SFX / UI / Ambient) so the settings menu can balance
# them independently. One-shot effects come from a small round-robin player
# pool; ambience, engine and siren are dedicated looping players.
const AUDIO_RATE := 22050
const AMB_RATE := 11025

var sfx_bank := {}
var sfx_pool: Array = []
var sfx_cursor := 0
var amb_player: AudioStreamPlayer
var amb_weather: AudioStreamPlayer
var engine_player: AudioStreamPlayer
var siren_player: AudioStreamPlayer
var audio_ready := false
var _ambient_current := ""
var _thunder_timer := 8.0
var _step_accum := 0.0
var _last_cash_seen := 0
var _siren_gain := -60.0

func _setup_audio() -> void:
	if audio_ready:
		return
	var t0 := Time.get_ticks_msec()
	for bus_name in ["SFX", "UI", "Ambient"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")
	_build_sfx_bank()
	for i in range(10):
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		sfx_pool.append(p)
	amb_player = AudioStreamPlayer.new()
	amb_player.bus = "Ambient"
	amb_player.volume_db = -12.0
	add_child(amb_player)
	amb_weather = AudioStreamPlayer.new()
	amb_weather.bus = "Ambient"
	amb_weather.volume_db = -14.0
	add_child(amb_weather)
	engine_player = AudioStreamPlayer.new()
	engine_player.bus = "SFX"
	engine_player.volume_db = -12.0
	add_child(engine_player)
	siren_player = AudioStreamPlayer.new()
	siren_player.bus = "SFX"
	siren_player.volume_db = -60.0
	add_child(siren_player)
	audio_ready = true
	_last_cash_seen = cash
	_apply_audio_settings()
	print("AUDIO_OK sounds=", sfx_bank.size(), " ms=", Time.get_ticks_msec() - t0)
	if "--dumpaudio" in OS.get_cmdline_user_args():
		_dump_audio_bank()

func _dump_audio_bank() -> void:
	# Dev tool: `-- --dumpaudio` writes every synthesised stream to user://audio
	# so the waveforms can be inspected without an audio device (CI, headless).
	var dir := "user://audio"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	for k in sfx_bank.keys():
		var st = sfx_bank[k]
		if st is AudioStreamWAV:
			st.save_to_wav(ProjectSettings.globalize_path(dir + "/" + str(k) + ".wav"))
	print("AUDIO_DUMP dir=", ProjectSettings.globalize_path(dir), " count=", sfx_bank.size())

func _apply_audio_settings() -> void:
	if not audio_ready:
		return
	var muted := bool(ui_settings.get("mute", false))
	AudioServer.set_bus_mute(0, muted)
	AudioServer.set_bus_volume_db(0, _vol_db(float(ui_settings.get("vol_master", 0.9))))
	for bus_name in ["SFX", "UI"]:
		var idx := AudioServer.get_bus_index(bus_name)
		if idx >= 0:
			AudioServer.set_bus_volume_db(idx, _vol_db(float(ui_settings.get("vol_sfx", 0.85))))
	var aidx := AudioServer.get_bus_index("Ambient")
	if aidx >= 0:
		AudioServer.set_bus_volume_db(aidx, _vol_db(float(ui_settings.get("vol_ambient", 0.6))))

func _vol_db(v: float) -> float:
	if v <= 0.001:
		return -80.0
	return linear_to_db(clampf(v, 0.0, 1.0))

func _sfx(name: String, vol_db := 0.0, pitch := 1.0, bus := "SFX") -> void:
	if not audio_ready or bool(ui_settings.get("mute", false)):
		return
	var st = sfx_bank.get(name, null)
	if st == null or sfx_pool.is_empty():
		return
	var p: AudioStreamPlayer = sfx_pool[sfx_cursor]
	sfx_cursor = (sfx_cursor + 1) % sfx_pool.size()
	p.stream = st
	p.bus = bus
	p.volume_db = vol_db
	p.pitch_scale = clampf(pitch * rng.randf_range(0.97, 1.03), 0.5, 2.2)
	p.play()

func _ui_sfx(name: String, vol_db := -4.0) -> void:
	_sfx(name, vol_db, 1.0, "UI")

# ---------------------------------------------------------------- synthesis
func _abuf(dur: float, rate := AUDIO_RATE) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(maxf(dur, 0.01) * float(rate)))
	b.fill(0.0)
	return b

func _tone(b: PackedFloat32Array, rate: int, start_s: float, dur: float,
		f0: float, f1: float, amp: float, wave := 0, decay := 0.0) -> void:
	var i0 := int(start_s * float(rate))
	var n := int(dur * float(rate))
	if n <= 0:
		return
	var phase := 0.0
	var inv := 1.0 / maxf(dur, 0.0001)
	for i in n:
		var idx := i0 + i
		if idx >= b.size():
			break
		var t := float(i) / float(rate)
		var f := lerpf(f0, f1, float(i) * inv)
		phase += TAU * f / float(rate)
		var s := 0.0
		match wave:
			0:
				s = sin(phase)
			1:
				s = 1.0 if sin(phase) >= 0.0 else -1.0
			2:
				s = fmod(phase, TAU) / PI - 1.0
			_:
				s = absf(fmod(phase, TAU) / PI - 1.0) * 2.0 - 1.0
		b[idx] = b[idx] + s * amp * exp(-t * decay)

func _noise(b: PackedFloat32Array, rate: int, start_s: float, dur: float,
		amp: float, decay: float, cutoff: float) -> void:
	var i0 := int(start_s * float(rate))
	var n := int(dur * float(rate))
	if n <= 0:
		return
	var y := 0.0
	var a := clampf(cutoff, 0.002, 1.0)
	for i in n:
		var idx := i0 + i
		if idx >= b.size():
			break
		var t := float(i) / float(rate)
		y += a * (rng.randf_range(-1.0, 1.0) - y)
		b[idx] = b[idx] + y * amp * exp(-t * decay)

func _norm(b: PackedFloat32Array, peak := 0.85) -> PackedFloat32Array:
	# Also blocks DC: saw/square bursts that start mid-cycle leave a constant
	# offset which wastes headroom and thumps on the phone speaker. Peak is
	# re-measured around the mean so the scaled signal cannot clip.
	var n := b.size()
	if n == 0:
		return b
	var mx := 0.0
	var mn := 0.0
	var sum := 0.0
	for i in n:
		var v := b[i]
		sum += v
		mx = maxf(mx, v)
		mn = minf(mn, v)
	var mean := sum / float(n)
	var span := maxf(mx - mean, mean - mn)
	if span > 0.0001:
		var k := peak / span
		for i in n:
			b[i] = (b[i] - mean) * k
	else:
		for i in n:
			b[i] = 0.0
	return b

func _fade_edges(b: PackedFloat32Array, rate: int, secs := 0.05) -> PackedFloat32Array:
	var n := int(secs * float(rate))
	var total := b.size()
	if n <= 1 or n * 2 >= total:
		return b
	for i in n:
		var k := float(i) / float(n)
		b[i] = b[i] * k
		b[total - 1 - i] = b[total - 1 - i] * k
	return b

func _wav(b: PackedFloat32Array, rate: int, loop := false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(b.size() * 2)
	for i in b.size():
		bytes.encode_s16(i * 2, int(clampf(b[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = b.size()
	return w

func _build_sfx_bank() -> void:
	var r := AUDIO_RATE
	# ---- interface
	var b := _abuf(0.06, r)
	_tone(b, r, 0.0, 0.05, 1250.0, 1150.0, 0.55, 0, 55.0)
	_noise(b, r, 0.0, 0.012, 0.25, 180.0, 0.9)
	sfx_bank["ui_click"] = _wav(_norm(b, 0.5), r)

	b = _abuf(0.10, r)
	_tone(b, r, 0.0, 0.09, 620.0, 430.0, 0.6, 0, 34.0)
	sfx_bank["ui_back"] = _wav(_norm(b, 0.45), r)

	b = _abuf(0.13, r)
	_tone(b, r, 0.0, 0.11, 470.0, 900.0, 0.6, 0, 26.0)
	sfx_bank["ui_open"] = _wav(_norm(b, 0.45), r)

	b = _abuf(0.13, r)
	_tone(b, r, 0.0, 0.11, 900.0, 460.0, 0.6, 0, 26.0)
	sfx_bank["ui_close"] = _wav(_norm(b, 0.45), r)

	b = _abuf(0.22, r)
	_tone(b, r, 0.0, 0.20, 235.0, 205.0, 0.5, 1, 12.0)
	_tone(b, r, 0.02, 0.18, 155.0, 148.0, 0.3, 1, 14.0)
	sfx_bank["ui_error"] = _wav(_norm(b, 0.5), r)

	b = _abuf(0.16, r)
	_tone(b, r, 0.0, 0.13, 900.0, 1350.0, 0.45, 0, 30.0)
	sfx_bank["ui_tick"] = _wav(_norm(b, 0.42), r)

	# ---- weapons
	b = _abuf(0.30, r)
	_noise(b, r, 0.0, 0.20, 0.9, 26.0, 0.55)
	_tone(b, r, 0.0, 0.16, 120.0, 55.0, 0.8, 0, 22.0)
	sfx_bank["shot_pistol"] = _wav(_norm(b, 0.8), r)

	b = _abuf(0.34, r)
	_noise(b, r, 0.0, 0.22, 0.9, 22.0, 0.78)
	_tone(b, r, 0.0, 0.18, 105.0, 45.0, 0.85, 0, 20.0)
	sfx_bank["shot_rifle"] = _wav(_norm(b, 0.85), r)

	b = _abuf(0.46, r)
	_noise(b, r, 0.0, 0.34, 0.95, 14.0, 0.42)
	_tone(b, r, 0.0, 0.26, 92.0, 38.0, 0.9, 0, 15.0)
	sfx_bank["shot_shotgun"] = _wav(_norm(b, 0.9), r)

	b = _abuf(0.09, r)
	_tone(b, r, 0.0, 0.02, 2100.0, 1800.0, 0.6, 1, 120.0)
	_noise(b, r, 0.0, 0.02, 0.4, 150.0, 0.9)
	sfx_bank["dryfire"] = _wav(_norm(b, 0.45), r)

	b = _abuf(0.44, r)
	for t0 in [0.0, 0.16, 0.27]:
		_noise(b, r, float(t0), 0.035, 0.5, 90.0, 0.7)
		_tone(b, r, float(t0), 0.03, 900.0, 700.0, 0.35, 1, 90.0)
	sfx_bank["reload"] = _wav(_norm(b, 0.55), r)

	b = _abuf(0.26, r)
	_noise(b, r, 0.0, 0.24, 0.7, 7.0, 0.16)
	sfx_bank["melee"] = _wav(_norm(b, 0.55), r)

	b = _abuf(0.30, r)
	_noise(b, r, 0.0, 0.26, 0.5, 9.0, 0.45)
	for i in range(9):
		_tone(b, r, 0.02 + float(i) * 0.028, 0.02, 1800.0 + float(i) * 90.0, 1500.0, 0.28, 1, 90.0)
	sfx_bank["zap"] = _wav(_norm(b, 0.6), r)

	b = _abuf(0.24, r)
	_noise(b, r, 0.0, 0.22, 0.5, 9.0, 0.2)
	_tone(b, r, 0.0, 0.14, 320.0, 180.0, 0.2, 0, 14.0)
	sfx_bank["throw"] = _wav(_norm(b, 0.45), r)

	b = _abuf(0.22, r)
	_tone(b, r, 0.0, 0.18, 130.0, 70.0, 0.9, 0, 26.0)
	_noise(b, r, 0.0, 0.06, 0.6, 60.0, 0.5)
	sfx_bank["hit"] = _wav(_norm(b, 0.75), r)

	# ---- movement
	b = _abuf(0.10, r)
	_noise(b, r, 0.0, 0.08, 0.5, 55.0, 0.22)
	sfx_bank["step_grass"] = _wav(_norm(b, 0.30), r)

	b = _abuf(0.10, r)
	_noise(b, r, 0.0, 0.05, 0.6, 90.0, 0.65)
	_tone(b, r, 0.0, 0.03, 1100.0, 900.0, 0.2, 1, 140.0)
	sfx_bank["step_hard"] = _wav(_norm(b, 0.28), r)

	b = _abuf(0.20, r)
	_noise(b, r, 0.0, 0.18, 0.6, 16.0, 0.30)
	sfx_bank["step_water"] = _wav(_norm(b, 0.34), r)

	b = _abuf(0.18, r)
	_noise(b, r, 0.0, 0.10, 0.35, 40.0, 0.25)
	sfx_bank["jump"] = _wav(_norm(b, 0.35), r)

	# ---- economy / progress
	b = _abuf(0.42, r)
	_tone(b, r, 0.0, 0.18, 1560.0, 1500.0, 0.5, 0, 16.0)
	_tone(b, r, 0.0, 0.16, 2340.0, 2300.0, 0.25, 0, 18.0)
	_tone(b, r, 0.10, 0.20, 1980.0, 1900.0, 0.45, 0, 14.0)
	_tone(b, r, 0.10, 0.18, 2970.0, 2900.0, 0.2, 0, 16.0)
	sfx_bank["cash"] = _wav(_norm(b, 0.55), r)

	b = _abuf(0.14, r)
	_tone(b, r, 0.0, 0.12, 620.0, 1320.0, 0.5, 0, 22.0)
	sfx_bank["pickup"] = _wav(_norm(b, 0.45), r)

	b = _abuf(0.55, r)
	var chime := PackedFloat32Array([660.0, 880.0, 1320.0])
	for i in range(3):
		_tone(b, r, float(i) * 0.10, 0.16, chime[i], chime[i], 0.5, 0, 14.0)
	sfx_bank["success"] = _wav(_norm(b, 0.6), r)

	b = _abuf(0.45, r)
	_tone(b, r, 0.0, 0.18, 420.0, 380.0, 0.5, 3, 10.0)
	_tone(b, r, 0.14, 0.24, 300.0, 190.0, 0.5, 3, 8.0)
	sfx_bank["fail"] = _wav(_norm(b, 0.55), r)

	b = _abuf(0.78, r)
	var fanfare := PackedFloat32Array([523.0, 659.0, 784.0, 1046.0])
	for i in range(4):
		_tone(b, r, float(i) * 0.09, 0.22, fanfare[i], fanfare[i], 0.45, 0, 9.0)
	sfx_bank["level_up"] = _wav(_norm(b, 0.65), r)

	b = _abuf(0.70, r)
	for i in range(4):
		var f3: float = 880.0 if i % 2 == 0 else 620.0
		_tone(b, r, float(i) * 0.16, 0.14, f3, f3, 0.4, 1, 6.0)
	sfx_bank["alarm"] = _wav(_norm(b, 0.6), r)

	# ---- doors, water, weather
	b = _abuf(0.40, r)
	_noise(b, r, 0.0, 0.30, 0.5, 9.0, 0.10)
	_tone(b, r, 0.0, 0.28, 190.0, 150.0, 0.35, 2, 8.0)
	sfx_bank["door"] = _wav(_norm(b, 0.5), r)

	b = _abuf(0.30, r)
	_noise(b, r, 0.0, 0.26, 0.6, 11.0, 0.35)
	_tone(b, r, 0.02, 0.18, 420.0, 780.0, 0.25, 0, 16.0)
	sfx_bank["water"] = _wav(_norm(b, 0.45), r)

	b = _abuf(2.8, r)
	_noise(b, r, 0.0, 2.6, 0.9, 1.6, 0.05)
	_tone(b, r, 0.0, 1.2, 55.0, 32.0, 0.5, 0, 2.2)
	sfx_bank["thunder"] = _wav(_norm(b, 0.8), r)

	# ---- loops: engine, siren, ambience
	var er := AUDIO_RATE
	b = _abuf(1.0, er)
	_tone(b, er, 0.0, 1.0, 55.0, 55.0, 0.55, 2, 0.0)
	_tone(b, er, 0.0, 1.0, 110.0, 110.0, 0.28, 2, 0.0)
	_tone(b, er, 0.0, 1.0, 165.0, 165.0, 0.14, 2, 0.0)
	_noise(b, er, 0.0, 1.0, 0.10, 0.0, 0.08)
	sfx_bank["engine"] = _wav(_norm(b, 0.6), er, true)

	b = _abuf(2.0, er)
	var ph := 0.0
	for i in b.size():
		var t := float(i) / float(er)
		var f := 820.0 + 260.0 * sin(TAU * t / 2.0)
		ph += TAU * f / float(er)
		b[i] = (sin(ph) * 0.6 + sin(ph * 2.0) * 0.15) * (0.75 + 0.25 * sin(TAU * t / 2.0))
	sfx_bank["siren"] = _wav(_norm(b, 0.6), er, true)

	var ar := AMB_RATE
	b = _abuf(6.0, ar)
	for i in range(14):
		var t0 := rng.randf_range(0.1, 5.4)
		var f0 := rng.randf_range(2200.0, 3600.0)
		var dur := rng.randf_range(0.05, 0.12)
		for k in range(2):
			_tone(b, ar, t0 + float(k) * 0.09, dur, f0, f0 * rng.randf_range(1.05, 1.3), 0.16, 0, 40.0)
	sfx_bank["amb_birds"] = _wav(_fade_edges(_norm(b, 0.45), ar, 0.05), ar, true)

	b = _abuf(6.0, ar)
	for i in range(16):
		var t1 := 0.2 + float(i) * 0.48
		for k in range(3):
			_tone(b, ar, t1 + float(k) * 0.035, 0.02, 4300.0, 4200.0, 0.18, 0, 120.0)
	sfx_bank["amb_crickets"] = _wav(_fade_edges(_norm(b, 0.35), ar, 0.05), ar, true)

	b = _abuf(6.0, ar)
	_noise(b, ar, 0.0, 6.0, 0.55, 0.0, 0.30)
	_noise(b, ar, 0.0, 6.0, 0.25, 0.0, 0.08)
	sfx_bank["amb_rain"] = _wav(_fade_edges(_norm(b, 0.5), ar, 0.06), ar, true)

	b = _abuf(6.0, ar)
	_noise(b, ar, 0.0, 6.0, 0.5, 0.0, 0.035)
	for i in range(5):
		var t2 := rng.randf_range(0.3, 5.2)
		_tone(b, ar, t2, 0.5, rng.randf_range(120.0, 190.0), rng.randf_range(90.0, 140.0), 0.12, 0, 3.0)
	sfx_bank["amb_swamp"] = _wav(_fade_edges(_norm(b, 0.4), ar, 0.06), ar, true)

# ---------------------------------------------------------------- runtime mix
func _play_footstep() -> void:
	var p := player.global_position
	var snd := "step_grass"
	if _in_water_area(p) or _in_swamp(p):
		snd = "step_water"
	elif p.x > 1500.0 or skating:
		snd = "step_hard"
	var vol := -14.0
	if sneaking or prone:
		vol = -22.0
	elif sprinting_now:
		vol = -10.0
	_sfx(snd, vol, rng.randf_range(0.92, 1.08))

func _audio_tick(delta: float) -> void:
	if not audio_ready or player == null:
		return
	# ambient bed: birds by day, crickets at night, swamp frogs in the marsh
	var want := "amb_crickets" if _is_night() else "amb_birds"
	if _in_swamp(player.global_position):
		want = "amb_swamp"
	if _ambient_current != want:
		_ambient_current = want
		var st = sfx_bank.get(want, null)
		if st != null:
			amb_player.stream = st
			amb_player.play()
	# weather layer
	var wet: bool = weather in ["Rain", "Thunderstorm"]
	if wet and not amb_weather.playing:
		var rs = sfx_bank.get("amb_rain", null)
		if rs != null:
			amb_weather.stream = rs
			amb_weather.play()
	elif not wet and amb_weather.playing:
		amb_weather.stop()
	if weather == "Thunderstorm":
		_thunder_timer -= delta
		if _thunder_timer <= 0.0:
			_thunder_timer = rng.randf_range(7.0, 18.0)
			_sfx("thunder", -3.0, rng.randf_range(0.85, 1.1))
	# engine loop follows vehicle speed
	if vehicle != "":
		if not engine_player.playing:
			var es = sfx_bank.get("engine", null)
			if es != null:
				engine_player.stream = es
				engine_player.play()
		engine_player.pitch_scale = clampf(0.78 + absf(vehicle_speed) * 0.035, 0.7, 2.0)
	elif engine_player.playing:
		engine_player.stop()
	# police siren fades in with the nearest cruiser
	var siren_gain := -60.0
	if wanted > 0:
		var nearest := 9999.0
		for c in cops:
			if c.has("node") and is_instance_valid(c.node):
				nearest = minf(nearest, (c.node as Node3D).global_position.distance_to(player.global_position))
		if nearest < 140.0:
			siren_gain = linear_to_db(clampf(1.0 - nearest / 140.0, 0.03, 1.0)) - 10.0
	if siren_gain > -59.0:
		if not siren_player.playing:
			var ss = sfx_bank.get("siren", null)
			if ss != null:
				siren_player.stream = ss
				siren_player.play()
		_siren_gain = lerpf(_siren_gain, siren_gain, clampf(delta * 4.0, 0.0, 1.0))
		siren_player.volume_db = _siren_gain
	elif siren_player.playing:
		_siren_gain = lerpf(_siren_gain, -60.0, clampf(delta * 4.0, 0.0, 1.0))
		siren_player.volume_db = _siren_gain
		if _siren_gain < -58.0:
			siren_player.stop()

func _weapon_sound_key(wn: String) -> String:
	# v0.5: one place that maps the arsenal onto the synthesised bank. The
	# autotest asserts every weapon name resolves to a key that exists.
	match wn:
		"Fists", "Bat", "Wrench":
			return "melee"
		"Taser":
			return "zap"
		"Smoke Grenade":
			return "throw"
		"Shotgun":
			return "shot_shotgun"
		"SMG", "Assault Rifle", "Sniper Rifle":
			return "shot_rifle"
		_:
			return "shot_pistol"

func _weapon_fire_sfx(wn: String, suppressed: bool) -> void:
	var key := _weapon_sound_key(wn)
	var vol := -7.0 if suppressed else 0.0
	match key:
		"melee":
			vol = -2.0
		"zap":
			vol = -3.0
		"throw":
			vol = -4.0
	_sfx(key, vol, rng.randf_range(0.93, 1.07))

func _autotest_audio() -> void:
	# v0.5: buses exist, mute/volume reach AudioServer, every weapon name maps
	# to a real sound, and a one-shot lands on a pool player. CI runs the dummy
	# driver (no sound device), so this is the regression net for the wiring.
	assert(audio_ready)
	var buses: bool = AudioServer.get_bus_index("SFX") > 0 and AudioServer.get_bus_index("UI") > 0 \
		and AudioServer.get_bus_index("Ambient") > 0
	ui_settings.mute = true
	_apply_audio_settings()
	var muted: bool = AudioServer.is_bus_mute(0)
	ui_settings.mute = false
	_apply_audio_settings()
	var unmuted: bool = not AudioServer.is_bus_mute(0)
	# 0.5 linear on Master must land near -6 dB
	ui_settings.vol_master = 0.5
	_apply_audio_settings()
	var master_db: float = AudioServer.get_bus_volume_db(0)
	ui_settings.vol_master = 0.9
	_apply_audio_settings()
	var sfx_db: float = AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX"))
	# every weapon in the game must resolve to a stream that exists
	var missing: Array = []
	for wn in WEAPON_DEFS.keys():
		if not sfx_bank.has(_weapon_sound_key(str(wn))):
			missing.append("%s->%s" % [wn, _weapon_sound_key(str(wn))])
	for k in ["ui_click", "ui_back", "ui_open", "ui_close", "ui_error", "ui_tick", "dryfire",
			"reload", "step_grass", "step_hard", "step_water", "jump", "cash", "pickup",
			"success", "fail", "level_up", "alarm", "door", "water", "thunder", "hit",
			"engine", "siren", "amb_birds", "amb_crickets", "amb_rain", "amb_swamp"]:
		if not sfx_bank.has(k):
			missing.append(k)
	# a one-shot must actually reach a player
	_sfx("ui_click", -4.0)
	var played := false
	for p in sfx_pool:
		if p.playing:
			played = true
			break
	print("AUTOTEST_AUDIO_OK buses=%s muted=%s unmuted=%s played=%s sounds=%d missing=%s master_db=%.1f sfx_db=%.1f driver=%s" % [
		str(buses), str(muted), str(unmuted), str(played), sfx_bank.size(), str(missing),
		master_db, sfx_db, AudioServer.get_driver_name()])
	assert(buses and muted and unmuted and played)
	assert(absf(master_db - (-6.02)) < 0.2)
	assert(missing.is_empty())
