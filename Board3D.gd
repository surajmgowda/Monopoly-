class_name Board3D
extends Node3D

signal tile_clicked(space_idx: int)
signal dice_tray_swiped()

const BOARD_HALF := 6.6
const CORNER_SIZE := 1.65
const TILE_W := 1.1
const TILE_D := 1.65
const BOARD_Y := 0.0

var env_node: WorldEnvironment
var sun_light: DirectionalLight3D
var cam_pivot: Node3D
var camera: Camera3D

var board_root: Node3D
var diorama_root: Node3D
var tokens_root: Node3D
var buildings_root: Node3D
var dice_root: Node3D

var tile_positions: Array[Vector3] = []
var tile_rotations: Array[float] = []
var owner_bars: Dictionary = {}       # space_idx -> MeshInstance3D
var building_nodes: Dictionary = {}   # space_idx -> Node3D
var token_nodes: Dictionary = {}      # player_id -> Node3D
var animated_props: Array[Dictionary] = []

# Dice 3D objects
var die_1: MeshInstance3D
var die_2: MeshInstance3D
var die_speed: MeshInstance3D
var dice_rolling: bool = false
var dice_timer: float = 0.0
var dice_target_rot1: Vector3 = Vector3.ZERO
var dice_target_rot2: Vector3 = Vector3.ZERO

# Camera state
var cam_preset: int = 0 # 0=Isometric, 1=Low Dramatic, 2=Top-Down
var cam_yaw: float = 0.62
var cam_pitch: float = -0.78
var cam_dist: float = 16.5
var target_yaw: float = 0.62
var target_pitch: float = -0.78
var target_dist: float = 16.5
var target_focus: Vector3 = Vector3.ZERO
var lobby_orbit: bool = true

# Touch/Mouse gesture tracking
var _dragging: bool = false
var _drag_start: Vector2 = Vector2.ZERO
var _drag_total: float = 0.0

func _ready() -> void:
	_setup_lighting_and_camera()
	_setup_table()
	board_root = Node3D.new()
	add_child(board_root)
	diorama_root = Node3D.new()
	add_child(diorama_root)
	tokens_root = Node3D.new()
	add_child(tokens_root)
	buildings_root = Node3D.new()
	add_child(buildings_root)
	dice_root = Node3D.new()
	add_child(dice_root)
	_compute_tile_layout()
	_build_dice("kintsugi_gold")

func _setup_lighting_and_camera() -> void:
	env_node = WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#122620")
	sky_mat.sky_horizon_color = Color("#2F5A4E")
	sky_mat.ground_bottom_color = Color("#0A1210")
	sky_mat.ground_horizon_color = Color("#1E332C")
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.08
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.18
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env_node.environment = env
	add_child(env_node)

	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-50, 38, 0)
	sun_light.light_color = Color("#FFF4DB")
	sun_light.light_energy = 1.65
	sun_light.shadow_enabled = true
	sun_light.shadow_blur = 1.5
	add_child(sun_light)

	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-28, -142, 0)
	rim.light_color = Color("#A7F3D0")
	rim.light_energy = 0.42
	add_child(rim)

	cam_pivot = Node3D.new()
	add_child(cam_pivot)
	camera = Camera3D.new()
	camera.fov = 42.0
	camera.near = 0.2
	camera.far = 120.0
	cam_pivot.add_child(camera)
	_apply_camera_transform(1.0)

func _setup_table() -> void:
	var table := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(38.0, 0.8, 38.0)
	table.mesh = box
	table.position = Vector3(0, -0.58, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#1E1815")
	mat.roughness = 0.65
	mat.metallic = 0.08
	table.material_override = mat
	add_child(table)

func _compute_tile_layout() -> void:
	tile_positions.resize(40)
	tile_rotations.resize(40)
	var edge := 5.775
	# Bottom row: 0 (GO, bottom-right) -> 10 (Jail, bottom-left)
	tile_positions[0] = Vector3(edge, 0.02, edge)
	tile_rotations[0] = 0.0
	for i in range(1, 10):
		var x := edge - CORNER_SIZE * 0.5 - TILE_W * 0.5 - float(i - 1) * TILE_W
		tile_positions[i] = Vector3(x, 0.02, edge)
		tile_rotations[i] = 0.0
	# Left column: 10 (bottom-left) -> 20 (Free Parking, top-left)
	tile_positions[10] = Vector3(-edge, 0.02, edge)
	tile_rotations[10] = -PI * 0.5
	for i in range(11, 20):
		var z := edge - CORNER_SIZE * 0.5 - TILE_W * 0.5 - float(i - 11) * TILE_W
		tile_positions[i] = Vector3(-edge, 0.02, z)
		tile_rotations[i] = -PI * 0.5
	# Top row: 20 (top-left) -> 30 (Go To Jail, top-right)
	tile_positions[20] = Vector3(-edge, 0.02, -edge)
	tile_rotations[20] = PI
	for i in range(21, 30):
		var x := -edge + CORNER_SIZE * 0.5 + TILE_W * 0.5 + float(i - 21) * TILE_W
		tile_positions[i] = Vector3(x, 0.02, -edge)
		tile_rotations[i] = PI
	# Right column: 30 (top-right) -> 39 (Boardwalk, above GO)
	tile_positions[30] = Vector3(edge, 0.02, -edge)
	tile_rotations[30] = PI * 0.5
	for i in range(31, 40):
		var z := -edge + CORNER_SIZE * 0.5 + TILE_W * 0.5 + float(i - 31) * TILE_W
		tile_positions[i] = Vector3(edge, 0.02, z)
		tile_rotations[i] = PI * 0.5

func load_world_map(map_id: String, spaces: Array[Dictionary]) -> void:
	for c in board_root.get_children():
		c.queue_free()
	for c in diorama_root.get_children():
		c.queue_free()
	for c in buildings_root.get_children():
		c.queue_free()
	owner_bars.clear()
	building_nodes.clear()
	animated_props.clear()

	var m := WorldMaps.get_map(map_id)
	var board_col: Color = m["board_color"]
	var cur: String = m["currency"]

	# Update sky & sun mood to match world map
	var sky_mat: ProceduralSkyMaterial = env_node.environment.sky.sky_material
	sky_mat.sky_top_color = m["sky_top"]
	sky_mat.sky_horizon_color = m["sky_horizon"]
	sun_light.light_color = m["sun_color"]

	# Outer luxury wooden/gold-trimmed board bezel
	var frame := _make_box(Vector3(13.6, 0.32, 13.6), Color("#132A20"), 0.35, 0.15)
	frame.position = Vector3(0, -0.17, 0)
	board_root.add_child(frame)

	var gold_trim := _make_box(Vector3(13.32, 0.34, 13.32), Color("#D4AF37"), 0.22, 0.78)
	gold_trim.position = Vector3(0, -0.165, 0)
	board_root.add_child(gold_trim)

	# Matte Hasbro board base surface
	var base := _make_box(Vector3(13.18, 0.35, 13.18), board_col, 0.82, 0.02)
	base.position = Vector3(0, -0.16, 0)
	board_root.add_child(base)

	# Build 40 individual crisp tiles
	for i in range(40):
		var sp := spaces[i]
		var is_corner := (i % 10 == 0)
		var tile := Node3D.new()
		tile.position = tile_positions[i]
		tile.rotation.y = tile_rotations[i]
		board_root.add_child(tile)

		var w := CORNER_SIZE - 0.04 if is_corner else TILE_W - 0.04
		var d := CORNER_SIZE - 0.04 if is_corner else TILE_D - 0.04
		var tile_mesh := _make_box(Vector3(w, 0.03, d), board_col.lightened(0.06), 0.78, 0.0)
		tile.add_child(tile_mesh)

		# Subtle dark hairline border
		var border := _make_box(Vector3(w + 0.03, 0.024, d + 0.03), Color("#1F3329"), 0.9, 0.0)
		tile.add_child(border)

		# Colored Pantone band for properties
		if sp["type"] == "property":
			var band := _make_box(Vector3(w - 0.02, 0.036, 0.34), sp["color"], 0.35, 0.08)
			band.position = Vector3(0, 0.005, -d * 0.5 + 0.19)
			tile.add_child(band)
		elif sp["type"] == "railroad":
			var rband := _make_box(Vector3(w - 0.02, 0.036, 0.24), Color("#1E293B"), 0.35, 0.35)
			rband.position = Vector3(0, 0.005, -d * 0.5 + 0.14)
			tile.add_child(rband)
		elif sp["type"] == "utility":
			var uband := _make_box(Vector3(w - 0.02, 0.036, 0.24), Color("#0284C7"), 0.35, 0.25)
			uband.position = Vector3(0, 0.005, -d * 0.5 + 0.14)
			tile.add_child(uband)
		elif sp["type"] == "chance":
			var cband := _make_box(Vector3(w - 0.02, 0.036, 0.22), Color("#EA580C"), 0.4, 0.1)
			cband.position = Vector3(0, 0.005, -d * 0.5 + 0.13)
			tile.add_child(cband)
		elif sp["type"] == "chest":
			var chband := _make_box(Vector3(w - 0.02, 0.036, 0.22), Color("#2563EB"), 0.4, 0.1)
			chband.position = Vector3(0, 0.005, -d * 0.5 + 0.13)
			tile.add_child(chband)
		elif is_corner:
			var c_col := Color("#DC2626") if i == 0 else (Color("#F59E0B") if i == 10 else (Color("#16A34A") if i == 20 else Color("#1E3A8A")))
			var cstrip := _make_box(Vector3(w - 0.06, 0.036, 0.24), c_col, 0.4, 0.1)
			cstrip.position = Vector3(0, 0.005, -d * 0.5 + 0.16)
			tile.add_child(cstrip)

		# Crisp Label3D street name & price
		var lbl := Label3D.new()
		lbl.text = _short_name(sp["name"], 14)
		lbl.font_size = 24 if is_corner else 17
		lbl.pixel_size = 0.0052
		lbl.modulate = Color("#0F172A")
		lbl.outline_size = 0
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		lbl.width = 240.0 if is_corner else 185.0
		lbl.rotation_degrees = Vector3(-90, 0, 0)
		lbl.position = Vector3(0, 0.026, 0.06 if not is_corner else 0.0)
		tile.add_child(lbl)

		if sp.has("price") or sp.has("amount"):
			var p_lbl := Label3D.new()
			var val: int = sp.get("price", sp.get("amount", 0))
			p_lbl.text = "%s%d" % [cur, val]
			p_lbl.font_size = 18
			p_lbl.pixel_size = 0.005
			p_lbl.modulate = Color("#0F5132")
			p_lbl.outline_size = 0
			p_lbl.rotation_degrees = Vector3(-90, 0, 0)
			p_lbl.position = Vector3(0, 0.026, d * 0.5 - 0.22)
			tile.add_child(p_lbl)

		# Ownership ribbon bar (hidden until owned)
		if sp["type"] in ["property", "railroad", "utility"]:
			var obar := _make_box(Vector3(w - 0.08, 0.05, 0.12), Color("#FFFFFF"), 0.25, 0.2)
			obar.position = Vector3(0, 0.012, d * 0.5 - 0.08)
			obar.visible = false
			tile.add_child(obar)
			owner_bars[i] = obar

	# Build unique 3D centerpiece diorama for this world map
	_build_diorama(m["diorama"])

func _short_name(s: String, max_len: int) -> String:
	if s.length() <= max_len:
		return s
	return s.substr(0, max_len - 1) + "."

# ---------------------------------------------------------------------------
# 12 Unique Animated 3D Centerpiece Dioramas
# ---------------------------------------------------------------------------
func _build_diorama(theme: String) -> void:
	# Elevated diorama plinth inside the 40-space perimeter
	var plinth := _make_box(Vector3(9.35, 0.22, 9.35), Color("#264638"), 0.72, 0.05)
	plinth.position = Vector3(0, 0.08, 0)
	diorama_root.add_child(plinth)

	# Perimeter miniature railway/road loop around the diorama
	var road := _make_box(Vector3(8.9, 0.24, 8.9), Color("#334155"), 0.85, 0.05)
	road.position = Vector3(0, 0.085, 0)
	diorama_root.add_child(road)

	var inner_ground_col := Color("#3F7A4C")
	if theme in ["dubai", "cairo"]:
		inner_ground_col = Color("#D6B67C")
	elif theme in ["sydney", "mumbai"]:
		inner_ground_col = Color("#2C788E")
	elif theme == "seoul":
		inner_ground_col = Color("#1E293B")
	elif theme == "tokyo":
		inner_ground_col = Color("#4B7F5A")

	var inner := _make_box(Vector3(8.0, 0.26, 8.0), inner_ground_col, 0.75, 0.05)
	inner.position = Vector3(0, 0.09, 0)
	diorama_root.add_child(inner)

	# Animated perimeter vehicle (train / bus / taxi / ferry)
	var mover := Node3D.new()
	diorama_root.add_child(mover)
	var car_col := Color("#DC2626")
	if theme == "new_york":
		car_col = Color("#FACC15")
	elif theme == "tokyo":
		car_col = Color("#F8FAFC")
	elif theme == "sydney":
		car_col = Color("#10B981")
	var car_body := _make_box(Vector3(0.55, 0.26, 0.28), car_col, 0.25, 0.25)
	car_body.position = Vector3(0, 0.34, 0)
	mover.add_child(car_body)
	animated_props.append({"type": "perimeter_loop", "node": mover, "t": 0.0, "speed": 0.42, "radius": 4.22})

	# Theme-specific centerpiece architecture
	if theme == "paris":
		_diorama_paris()
	elif theme == "london":
		_diorama_london()
	elif theme == "tokyo":
		_diorama_tokyo()
	elif theme == "mumbai":
		_diorama_mumbai()
	elif theme == "new_york":
		_diorama_new_york()
	elif theme == "rome":
		_diorama_rome()
	elif theme == "seoul":
		_diorama_seoul()
	elif theme == "sydney":
		_diorama_sydney()
	elif theme == "dubai":
		_diorama_dubai()
	elif theme == "cairo":
		_diorama_cairo()
	elif theme == "world_tour":
		_diorama_world_tour()
	else:
		_diorama_atlantic_city()

func _diorama_atlantic_city() -> void:
	# Art Deco Boardwalk & Spinning Ferris Wheel
	var wheel_base := _make_box(Vector3(2.2, 0.3, 1.4), Color("#8B5A2B"), 0.8, 0.0)
	wheel_base.position = Vector3(0, 0.3, 0)
	diorama_root.add_child(wheel_base)
	var wheel := Node3D.new()
	wheel.position = Vector3(0, 1.85, 0)
	diorama_root.add_child(wheel)
	var rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.1
	torus.outer_radius = 1.28
	rim.mesh = torus
	rim.rotation_degrees = Vector3(90, 0, 0)
	rim.material_override = _mat(Color("#F59E0B"), 0.25, 0.65)
	wheel.add_child(rim)
	for k in range(8):
		var a := float(k) * TAU / 8.0
		var pod := _make_box(Vector3(0.24, 0.24, 0.24), WorldMaps.GROUP_COLORS[k], 0.3, 0.1)
		pod.position = Vector3(cos(a) * 1.18, sin(a) * 1.18, 0)
		wheel.add_child(pod)
	animated_props.append({"type": "spin_z", "node": wheel, "speed": 0.6})
	_scatter_city_blocks(Color("#E2E8F0"), Color("#3B82F6"), 10)

func _diorama_paris() -> void:
	# Tapered Eiffel Tower with glowing golden beacon
	var col := Color("#785A3A")
	var t1 := _make_box(Vector3(1.5, 0.9, 1.5), col, 0.45, 0.55)
	t1.position = Vector3(0, 0.65, 0)
	diorama_root.add_child(t1)
	var t2 := _make_box(Vector3(0.95, 1.1, 0.95), col, 0.42, 0.58)
	t2.position = Vector3(0, 1.6, 0)
	diorama_root.add_child(t2)
	var t3 := _make_cyl(0.08, 0.42, 1.7, col, 0.35, 0.65)
	t3.position = Vector3(0, 2.95, 0)
	diorama_root.add_child(t3)
	var beacon := _make_sphere(0.16, Color("#FDE047"), 0.1, 0.2, true)
	beacon.position = Vector3(0, 3.85, 0)
	diorama_root.add_child(beacon)
	animated_props.append({"type": "pulse", "node": beacon, "t": 0.0})
	_scatter_city_blocks(Color("#EFE6D5"), Color("#475569"), 10)

func _diorama_london() -> void:
	# Big Ben Clock Tower with illuminated clock faces
	var tower := _make_box(Vector3(1.05, 2.8, 1.05), Color("#B89F7A"), 0.6, 0.15)
	tower.position = Vector3(0, 1.6, 0)
	diorama_root.add_child(tower)
	var dial := _make_box(Vector3(1.12, 0.55, 1.12), Color("#FEF3C7"), 0.2, 0.1, true)
	dial.position = Vector3(0, 2.65, 0)
	diorama_root.add_child(dial)
	var spire := _make_cyl(0.04, 0.62, 1.1, Color("#334155"), 0.4, 0.5)
	spire.position = Vector3(0, 3.55, 0)
	diorama_root.add_child(spire)
	_scatter_city_blocks(Color("#7C3F36"), Color("#334155"), 10)

func _diorama_tokyo() -> void:
	# 4-Tier Crimson Pagoda + Sakura Trees
	for tier in range(4):
		var s := 1.45 - float(tier) * 0.24
		var y := 0.55 + float(tier) * 0.62
		var body := _make_box(Vector3(s * 0.68, 0.46, s * 0.68), Color("#991B1B"), 0.45, 0.1)
		body.position = Vector3(0, y, 0)
		diorama_root.add_child(body)
		var roof := _make_box(Vector3(s, 0.14, s), Color("#1E293B"), 0.4, 0.2)
		roof.position = Vector3(0, y + 0.28, 0)
		diorama_root.add_child(roof)
	var finial := _make_cyl(0.04, 0.08, 0.7, Color("#F59E0B"), 0.2, 0.8)
	finial.position = Vector3(0, 3.25, 0)
	diorama_root.add_child(finial)
	# Floating pink Sakura canopies
	for pos in [Vector3(-2.3, 0.9, -2.1), Vector3(2.4, 0.95, -1.9), Vector3(-2.1, 0.85, 2.3), Vector3(2.2, 0.9, 2.1)]:
		var trunk := _make_cyl(0.09, 0.12, 0.8, Color("#5C4033"), 0.85, 0.0)
		trunk.position = Vector3(pos.x, 0.55, pos.z)
		diorama_root.add_child(trunk)
		var blossom := _make_sphere(0.62, Color("#F9A8D4"), 0.6, 0.05)
		blossom.position = pos + Vector3(0, 0.25, 0)
		diorama_root.add_child(blossom)
		animated_props.append({"type": "bob", "node": blossom, "base_y": blossom.position.y, "t": pos.x})

func _diorama_mumbai() -> void:
	# Gateway of India Arch + Taj Palace Dome + Coastal Sea
	var left_p := _make_box(Vector3(0.55, 1.75, 0.85), Color("#C69C6D"), 0.65, 0.08)
	left_p.position = Vector3(-0.75, 1.05, 0.4)
	diorama_root.add_child(left_p)
	var right_p := _make_box(Vector3(0.55, 1.75, 0.85), Color("#C69C6D"), 0.65, 0.08)
	right_p.position = Vector3(0.75, 1.05, 0.4)
	diorama_root.add_child(right_p)
	var top_arch := _make_box(Vector3(2.15, 0.6, 0.9), Color("#D4AF7A"), 0.58, 0.12)
	top_arch.position = Vector3(0, 2.1, 0.4)
	diorama_root.add_child(top_arch)
	var dome := _make_sphere(0.55, Color("#B91C1C"), 0.35, 0.25)
	dome.position = Vector3(0, 2.55, -1.5)
	diorama_root.add_child(dome)
	var palace := _make_box(Vector3(2.8, 1.35, 1.1), Color("#F3E5D0"), 0.55, 0.1)
	palace.position = Vector3(0, 0.88, -1.5)
	diorama_root.add_child(palace)
	_scatter_city_blocks(Color("#E5D5C0"), Color("#D97706"), 6)

func _diorama_new_york() -> void:
	# Stepped Empire State Tower + Central Park
	var b1 := _make_box(Vector3(1.5, 1.2, 1.3), Color("#94A3B8"), 0.35, 0.5)
	b1.position = Vector3(0, 0.8, 0)
	diorama_root.add_child(b1)
	var b2 := _make_box(Vector3(1.0, 1.5, 0.9), Color("#CBD5E1"), 0.3, 0.6)
	b2.position = Vector3(0, 2.1, 0)
	diorama_root.add_child(b2)
	var spire := _make_cyl(0.05, 0.18, 1.3, Color("#F8FAFC"), 0.2, 0.8, true)
	spire.position = Vector3(0, 3.45, 0)
	diorama_root.add_child(spire)
	_scatter_city_blocks(Color("#64748B"), Color("#38BDF8"), 12)

func _diorama_rome() -> void:
	# Circular Tiered Colosseum + Cypress Trees
	var ring1 := MeshInstance3D.new()
	var t1 := TorusMesh.new()
	t1.inner_radius = 1.25
	t1.outer_radius = 1.75
	ring1.mesh = t1
	ring1.position = Vector3(0, 0.65, 0)
	ring1.material_override = _mat(Color("#D6C3A5"), 0.72, 0.05)
	diorama_root.add_child(ring1)
	var ring2 := MeshInstance3D.new()
	var t2 := TorusMesh.new()
	t2.inner_radius = 1.28
	t2.outer_radius = 1.72
	ring2.mesh = t2
	ring2.position = Vector3(0, 1.15, 0)
	ring2.material_override = _mat(Color("#E5D5BA"), 0.68, 0.05)
	diorama_root.add_child(ring2)
	for pos in [Vector3(-2.5, 0.9, -2.2), Vector3(2.5, 0.9, -2.2), Vector3(-2.4, 0.9, 2.3), Vector3(2.4, 0.9, 2.3)]:
		var cyp := _make_cyl(0.06, 0.26, 1.35, Color("#14532D"), 0.85, 0.0)
		cyp.position = pos
		diorama_root.add_child(cyp)

func _diorama_seoul() -> void:
	# N Seoul Tower with glowing neon observation deck
	var hill := _make_cyl(1.4, 2.2, 0.55, Color("#1E3A2F"), 0.8, 0.0)
	hill.position = Vector3(0, 0.45, 0)
	diorama_root.add_child(hill)
	var shaft := _make_cyl(0.18, 0.24, 2.2, Color("#E2E8F0"), 0.3, 0.5)
	shaft.position = Vector3(0, 1.8, 0)
	diorama_root.add_child(shaft)
	var pod := _make_cyl(0.65, 0.55, 0.48, Color("#38BDF8"), 0.15, 0.4, true)
	pod.position = Vector3(0, 2.65, 0)
	diorama_root.add_child(pod)
	animated_props.append({"type": "spin_y", "node": pod, "speed": 0.9})
	_scatter_city_blocks(Color("#1E293B"), Color("#EC4899"), 10)

func _diorama_sydney() -> void:
	# Sculpted White Opera House Sails on Harbour
	var base := _make_box(Vector3(3.4, 0.32, 2.2), Color("#E2E8F0"), 0.5, 0.1)
	base.position = Vector3(0, 0.35, 0)
	diorama_root.add_child(base)
	for idx in range(3):
		var sail := _make_cyl(0.05, 0.72 - idx * 0.1, 1.6 - idx * 0.25, Color("#F8FAFC"), 0.22, 0.12)
		sail.position = Vector3(-0.9 + idx * 0.9, 1.15 - idx * 0.1, 0)
		sail.rotation_degrees = Vector3(0, 0, -18)
		diorama_root.add_child(sail)
	_scatter_city_blocks(Color("#CBD5E1"), Color("#0EA5E9"), 6)

func _diorama_dubai() -> void:
	# Stepped Burj Spire + Glowing Fountain Ring
	for step in range(5):
		var w := 1.25 - step * 0.22
		var h := 0.72
		var seg := _make_cyl(w * 0.45, w * 0.52, h, Color("#E2E8F0"), 0.14, 0.85)
		seg.position = Vector3(0, 0.55 + step * 0.68, 0)
		diorama_root.add_child(seg)
	var tip := _make_cyl(0.02, 0.08, 1.0, Color("#FDE68A"), 0.1, 0.9, true)
	tip.position = Vector3(0, 4.1, 0)
	diorama_root.add_child(tip)
	var pool := _make_cyl(1.8, 1.8, 0.1, Color("#0EA5E9"), 0.1, 0.3, true)
	pool.position = Vector3(0, 0.26, 0)
	diorama_root.add_child(pool)
	_scatter_city_blocks(Color("#CBD5E1"), Color("#F59E0B"), 8)

func _diorama_cairo() -> void:
	# Three Golden Great Pyramids
	var p1 := _make_cyl(0.02, 1.7, 1.95, Color("#D4A359"), 0.78, 0.08)
	p1.mesh.radial_segments = 4
	p1.position = Vector3(0, 1.15, -0.3)
	p1.rotation_degrees = Vector3(0, 45, 0)
	diorama_root.add_child(p1)
	var p2 := _make_cyl(0.02, 1.15, 1.35, Color("#C6934B"), 0.78, 0.08)
	p2.mesh.radial_segments = 4
	p2.position = Vector3(-1.85, 0.85, 1.2)
	p2.rotation_degrees = Vector3(0, 45, 0)
	diorama_root.add_child(p2)
	var p3 := _make_cyl(0.02, 0.85, 0.95, Color("#DFB46E"), 0.78, 0.08)
	p3.mesh.radial_segments = 4
	p3.position = Vector3(1.75, 0.68, 1.35)
	p3.rotation_degrees = Vector3(0, 45, 0)
	diorama_root.add_child(p3)

func _diorama_world_tour() -> void:
	# Rotating Golden Globe Monument + Mini World Wonders
	var ped := _make_cyl(0.8, 1.1, 0.7, Color("#0F5132"), 0.3, 0.3)
	ped.position = Vector3(0, 0.55, 0)
	diorama_root.add_child(ped)
	var globe_pivot := Node3D.new()
	globe_pivot.position = Vector3(0, 1.95, 0)
	diorama_root.add_child(globe_pivot)
	var globe := _make_sphere(1.05, Color("#0EA5E9"), 0.25, 0.35)
	globe_pivot.add_child(globe)
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 1.25
	t.outer_radius = 1.36
	ring.mesh = t
	ring.rotation_degrees = Vector3(68, 0, 18)
	ring.material_override = _mat(Color("#F59E0B"), 0.16, 0.88)
	globe_pivot.add_child(ring)
	animated_props.append({"type": "spin_y", "node": globe_pivot, "speed": 0.55})
	_scatter_city_blocks(Color("#E2E8F0"), Color("#F59E0B"), 8)

func _scatter_city_blocks(wall_col: Color, accent_col: Color, count: int) -> void:
	var slots := [
		Vector3(-2.8, 0, -2.6), Vector3(2.8, 0, -2.6), Vector3(-2.8, 0, 2.6), Vector3(2.8, 0, 2.6),
		Vector3(-2.9, 0, 0.0), Vector3(2.9, 0, 0.0), Vector3(0.0, 0, -2.9), Vector3(0.0, 0, 2.9),
		Vector3(-1.8, 0, -2.7), Vector3(1.8, 0, -2.7), Vector3(-1.8, 0, 2.7), Vector3(1.8, 0, 2.7),
	]
	for i in range(mini(count, slots.size())):
		var h := 0.65 + float((i * 37) % 10) * 0.11
		var b := _make_box(Vector3(0.68, h, 0.68), wall_col, 0.52, 0.18)
		b.position = Vector3(slots[i].x, 0.22 + h * 0.5, slots[i].z)
		diorama_root.add_child(b)
		var cap := _make_box(Vector3(0.72, 0.1, 0.72), accent_col, 0.35, 0.25)
		cap.position = Vector3(slots[i].x, 0.22 + h + 0.05, slots[i].z)
		diorama_root.add_child(cap)

# ---------------------------------------------------------------------------
# 15 Multi-Part Sculpted 3D Miniature Tokens
# ---------------------------------------------------------------------------
func spawn_tokens(players: Array[Dictionary]) -> void:
	for c in tokens_root.get_children():
		c.queue_free()
	token_nodes.clear()
	for p in players:
		var node := _build_token_node(p["token"], p["color"])
		tokens_root.add_child(node)
		token_nodes[p["id"]] = node
		place_token_instant(p["id"], p["pos"], players.size())

func _build_token_node(token_id: String, player_color: Color) -> Node3D:
	var root := Node3D.new()
	var t_info := WorldMaps.TOKENS[0]
	for t in WorldMaps.TOKENS:
		if t["id"] == token_id:
			t_info = t
			break
	var metal: Color = t_info["metal"]
	var rough: float = t_info["rough"]

	# Colored base ring so players can instantly tell whose token is whose
	var base := _make_cyl(0.28, 0.31, 0.07, player_color, 0.3, 0.35)
	base.position = Vector3(0, 0.04, 0)
	root.add_child(base)

	if token_id == "top_hat":
		var brim := _make_cyl(0.27, 0.27, 0.05, metal, rough, 0.85)
		brim.position = Vector3(0, 0.11, 0)
		root.add_child(brim)
		var crown := _make_cyl(0.18, 0.16, 0.34, metal, rough, 0.85)
		crown.position = Vector3(0, 0.29, 0)
		root.add_child(crown)
	elif token_id == "race_car":
		var body := _make_box(Vector3(0.24, 0.14, 0.48), metal, rough, 0.88)
		body.position = Vector3(0, 0.18, 0)
		root.add_child(body)
		var cab := _make_box(Vector3(0.18, 0.12, 0.22), metal, rough, 0.88)
		cab.position = Vector3(0, 0.29, -0.04)
		root.add_child(cab)
	elif token_id == "battleship":
		var hull := _make_box(Vector3(0.2, 0.14, 0.54), metal, rough, 0.82)
		hull.position = Vector3(0, 0.16, 0)
		root.add_child(hull)
		var bridge := _make_box(Vector3(0.14, 0.22, 0.18), metal, rough, 0.82)
		bridge.position = Vector3(0, 0.30, -0.02)
		root.add_child(bridge)
	elif token_id == "crown":
		var ring := _make_cyl(0.22, 0.18, 0.24, metal, rough, 0.92)
		ring.position = Vector3(0, 0.22, 0)
		root.add_child(ring)
		var gem := _make_sphere(0.1, Color("#DC2626"), 0.12, 0.3)
		gem.position = Vector3(0, 0.36, 0)
		root.add_child(gem)
	elif token_id == "jetliner":
		var fuse := _make_cyl(0.08, 0.09, 0.5, metal, rough, 0.88)
		fuse.rotation_degrees = Vector3(90, 0, 0)
		fuse.position = Vector3(0, 0.24, 0)
		root.add_child(fuse)
		var wings := _make_box(Vector3(0.52, 0.04, 0.16), metal, rough, 0.88)
		wings.position = Vector3(0, 0.24, 0.02)
		root.add_child(wings)
	elif token_id == "globe":
		var g := _make_sphere(0.21, metal, rough, 0.92)
		g.position = Vector3(0, 0.29, 0)
		root.add_child(g)
	elif token_id == "pagoda" or token_id == "eiffel":
		var sp := _make_cyl(0.04, 0.22, 0.48, metal, rough, 0.86)
		sp.position = Vector3(0, 0.32, 0)
		root.add_child(sp)
	else:
		# Sculpted figurine silhouette (Scottie, Boot, Thimble, Iron, Wheelbarrow, Anchor, Elephant)
		var torso := _make_box(Vector3(0.22, 0.22, 0.34), metal, rough, 0.86)
		torso.position = Vector3(0, 0.21, 0)
		root.add_child(torso)
		var head := _make_sphere(0.12, metal, rough, 0.86)
		head.position = Vector3(0, 0.34, 0.12)
		root.add_child(head)
	return root

func _slot_offset(pid: int) -> Vector3:
	var offsets := [
		Vector3(-0.26, 0, -0.22), Vector3(0.26, 0, -0.22),
		Vector3(-0.26, 0, 0.22), Vector3(0.26, 0, 0.22),
		Vector3(0.0, 0, -0.32), Vector3(0.0, 0, 0.32),
	]
	return offsets[pid % offsets.size()]

func place_token_instant(pid: int, space_idx: int, _total_players: int = 4) -> void:
	if not token_nodes.has(pid):
		return
	var node: Node3D = token_nodes[pid]
	node.position = tile_positions[space_idx] + _slot_offset(pid) + Vector3(0, 0.03, 0)

func animate_token_hops(pid: int, from_idx: int, to_idx: int, on_done: Callable) -> void:
	if not token_nodes.has(pid):
		on_done.call()
		return
	var node: Node3D = token_nodes[pid]
	var steps := (to_idx - from_idx + 40) % 40
	if steps == 0:
		place_token_instant(pid, to_idx)
		on_done.call()
		return
	if steps > 15:
		# Teleport arc (e.g. Go to Jail or Advance card)
		var dest := tile_positions[to_idx] + _slot_offset(pid) + Vector3(0, 0.03, 0)
		var tw := create_tween()
		tw.tween_property(node, "position", dest + Vector3(0, 1.8, 0), 0.22).set_ease(Tween.EASE_OUT)
		tw.tween_property(node, "position", dest, 0.22).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			AudioSFX.play("token_hop", 15)
			on_done.call()
		)
		return
	var tw := create_tween()
	var cur := from_idx
	for _s in range(steps):
		cur = (cur + 1) % 40
		var dest := tile_positions[cur] + _slot_offset(pid) + Vector3(0, 0.03, 0)
		var mid := (node.position + dest) * 0.5 + Vector3(0, 0.55, 0)
		tw.tween_property(node, "position", mid, 0.08).set_ease(Tween.EASE_OUT)
		tw.tween_property(node, "position", dest, 0.08).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): AudioSFX.play("token_hop", 8))
	tw.tween_callback(on_done)

# ---------------------------------------------------------------------------
# Ownership Bars & 3D Gabled Green Houses / Red Hotels
# ---------------------------------------------------------------------------
func sync_ownership_and_buildings(rules: GameRules) -> void:
	for idx in owner_bars.keys():
		var bar: MeshInstance3D = owner_bars[idx]
		if rules.ownership.has(idx):
			var pid: int = rules.ownership[idx]
			var col: Color = rules.players[pid]["color"]
			if rules.mortgaged.get(idx, false):
				col = col.darkened(0.6)
			bar.material_override = _mat(col, 0.3, 0.25)
			bar.visible = true
		else:
			bar.visible = false

	# Rebuild buildings cleanly
	for c in buildings_root.get_children():
		c.queue_free()
	building_nodes.clear()
	for idx in rules.houses.keys():
		var h: int = rules.houses[idx]
		if h <= 0:
			continue
		var holder := Node3D.new()
		holder.position = tile_positions[idx]
		holder.rotation.y = tile_rotations[idx]
		buildings_root.add_child(holder)
		if h == 5:
			var hotel := _make_gabled_building(Vector3(0.42, 0.34, 0.28), Color("#DC2626"))
			hotel.position = Vector3(0, 0.04, -TILE_D * 0.5 + 0.19)
			holder.add_child(hotel)
		else:
			for k in range(h):
				var hx := -0.33 + float(k) * 0.22
				var house := _make_gabled_building(Vector3(0.18, 0.20, 0.18), Color("#16A34A"))
				house.position = Vector3(hx, 0.04, -TILE_D * 0.5 + 0.19)
				holder.add_child(house)
		building_nodes[idx] = holder

func _make_gabled_building(sz: Vector3, col: Color) -> Node3D:
	var n := Node3D.new()
	var body := _make_box(sz, col, 0.32, 0.12)
	body.position = Vector3(0, sz.y * 0.5, 0)
	n.add_child(body)
	var roof := _make_cyl(0.02, sz.x * 0.72, sz.y * 0.55, col.darkened(0.15), 0.35, 0.1)
	roof.mesh.radial_segments = 4
	roof.rotation_degrees = Vector3(0, 45, 0)
	roof.position = Vector3(0, sz.y + sz.y * 0.25, 0)
	n.add_child(roof)
	return n

# ---------------------------------------------------------------------------
# 15 PBR Dice Skins & 3D Tumble Roll
# ---------------------------------------------------------------------------
func _build_dice(skin_id: String) -> void:
	for c in dice_root.get_children():
		c.queue_free()
	var skin := WorldMaps.DICE_SKINS[0]
	for s in WorldMaps.DICE_SKINS:
		if s["id"] == skin_id:
			skin = s
			break
	var mat := _make_dice_material(skin)
	var bmesh := BoxMesh.new()
	bmesh.size = Vector3(0.62, 0.62, 0.62)

	die_1 = MeshInstance3D.new()
	die_1.mesh = bmesh
	die_1.material_override = mat
	die_1.position = Vector3(-0.65, 0.72, 2.35)
	dice_root.add_child(die_1)

	die_2 = MeshInstance3D.new()
	die_2.mesh = bmesh
	die_2.material_override = mat
	die_2.position = Vector3(0.65, 0.72, 2.35)
	dice_root.add_child(die_2)

	die_speed = MeshInstance3D.new()
	die_speed.mesh = bmesh
	die_speed.material_override = _mat(Color("#F59E0B"), 0.2, 0.45)
	die_speed.position = Vector3(0.0, 0.72, 3.15)
	die_speed.visible = false
	dice_root.add_child(die_speed)

func set_dice_skin(skin_id: String) -> void:
	_build_dice(skin_id)

func _make_dice_material(skin: Dictionary) -> StandardMaterial3D:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var base: Color = skin["base"]
	var pip: Color = skin["pip"]
	img.fill(base)
	# Kintsugi gold veins if enabled
	if bool(skin.get("kintsugi", false)):
		for i in range(128):
			var x := int(64.0 + sin(float(i) * 0.08) * 28.0)
			for dx in range(-1, 2):
				img.set_pixel(clampi(x + dx, 0, 127), i, pip)
	# Classic 5-pip cluster texture for crisp dice readability
	for c in [Vector2i(36, 36), Vector2i(92, 36), Vector2i(64, 64), Vector2i(36, 92), Vector2i(92, 92)]:
		for y in range(-10, 11):
			for x in range(-10, 11):
				if x * x + y * y <= 95:
					img.set_pixel(c.x + x, c.y + y, pip)
	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.metallic = float(skin["metal"])
	mat.roughness = float(skin["rough"])
	mat.clearcoat_enabled = true
	mat.clearcoat = 0.75
	return mat

func roll_dice_visual(d1: int, d2: int, speed_face: String, on_done: Callable) -> void:
	AudioSFX.play("dice_roll", 28)
	die_speed.visible = (speed_face != "")
	dice_rolling = true
	dice_timer = 0.58
	dice_target_rot1 = Vector3(float(d1) * 1.57, float(d2) * 0.78, 0.0)
	dice_target_rot2 = Vector3(float(d2) * 1.57, float(d1) * 0.78, 0.0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(die_1, "position:y", 1.95, 0.22).set_ease(Tween.EASE_OUT)
	tw.tween_property(die_2, "position:y", 2.15, 0.22).set_ease(Tween.EASE_OUT)
	tw.chain().set_parallel(true)
	tw.tween_property(die_1, "position:y", 0.72, 0.28).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(die_2, "position:y", 0.72, 0.28).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func():
		dice_rolling = false
		die_1.rotation = dice_target_rot1
		die_2.rotation = dice_target_rot2
		on_done.call()
	)

# ---------------------------------------------------------------------------
# Camera Controls & Direct Touch / Swipe Input
# ---------------------------------------------------------------------------
func cycle_camera_preset() -> String:
	cam_preset = (cam_preset + 1) % 3
	if cam_preset == 0:
		target_pitch = -0.78
		target_dist = 16.5
		return "Isometric"
	elif cam_preset == 1:
		target_pitch = -0.48
		target_dist = 13.8
		return "Tabletop"
	else:
		target_pitch = -1.36
		target_dist = 18.2
		return "Overhead"

func _process(delta: float) -> void:
	if lobby_orbit:
		target_yaw += delta * 0.16
	cam_yaw = lerpf(cam_yaw, target_yaw, minf(delta * 6.0, 1.0))
	cam_pitch = lerpf(cam_pitch, target_pitch, minf(delta * 6.0, 1.0))
	cam_dist = lerpf(cam_dist, target_dist, minf(delta * 6.0, 1.0))
	_apply_camera_transform(delta)

	if dice_rolling:
		die_1.rotate_x(delta * 14.0)
		die_1.rotate_y(delta * 11.0)
		die_2.rotate_x(-delta * 13.0)
		die_2.rotate_z(delta * 12.0)

	# Animate living 3D diorama pieces
	for item in animated_props:
		var t: String = item["type"]
		var node: Node3D = item["node"]
		if not is_instance_valid(node):
			continue
		if t == "spin_y":
			node.rotate_y(delta * float(item["speed"]))
		elif t == "spin_z":
			node.rotate_z(delta * float(item["speed"]))
		elif t == "bob":
			item["t"] = float(item["t"]) + delta * 1.8
			node.position.y = float(item["base_y"]) + sin(float(item["t"])) * 0.08
		elif t == "pulse":
			item["t"] = float(item["t"]) + delta * 3.0
			var sc := 1.0 + sin(float(item["t"])) * 0.18
			node.scale = Vector3(sc, sc, sc)
		elif t == "perimeter_loop":
			item["t"] = fmod(float(item["t"]) + delta * float(item["speed"]), 4.0)
			var u: float = item["t"]
			var r: float = item["radius"]
			if u < 1.0:
				node.position = Vector3(lerpf(-r, r, u), 0, r)
				node.rotation.y = 0.0
			elif u < 2.0:
				node.position = Vector3(r, 0, lerpf(r, -r, u - 1.0))
				node.rotation.y = PI * 0.5
			elif u < 3.0:
				node.position = Vector3(lerpf(r, -r, u - 2.0), 0, -r)
				node.rotation.y = PI
			else:
				node.position = Vector3(-r, 0, lerpf(-r, r, u - 3.0))
				node.rotation.y = -PI * 0.5

func _apply_camera_transform(_delta: float) -> void:
	cam_pivot.position = target_focus
	cam_pivot.rotation = Vector3(cam_pitch, cam_yaw, 0.0)
	camera.position = Vector3(0, 0, cam_dist)

func _unhandled_input(event: InputEvent) -> void:
	if lobby_orbit:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			target_dist = clampf(target_dist - 1.0, 9.5, 22.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			target_dist = clampf(target_dist + 1.0, 9.5, 22.0)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_dragging = true
				_drag_start = event.position
				_drag_total = 0.0
			else:
				_dragging = false
				if _drag_total < 18.0:
					_handle_board_tap(event.position)
				elif _drag_total > 75.0 and _is_center_screen(_drag_start):
					dice_tray_swiped.emit()
	elif event is InputEventMouseMotion and _dragging:
		_drag_total += event.relative.length()
		target_yaw -= event.relative.x * 0.005
		target_pitch = clampf(target_pitch - event.relative.y * 0.004, -1.42, -0.38)

func _is_center_screen(pos: Vector2) -> bool:
	var vp := get_viewport().get_visible_rect().size
	var nx := pos.x / maxf(vp.x, 1.0)
	var ny := pos.y / maxf(vp.y, 1.0)
	return nx > 0.25 and nx < 0.75 and ny > 0.25 and ny < 0.85

func _handle_board_tap(screen_pos: Vector2) -> void:
	var from := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.001:
		return
	var t := -from.y / dir.y
	if t <= 0.0:
		return
	var hit := from + dir * t
	# Tap inside center diorama -> direct dice roll trigger
	if absf(hit.x) < 4.5 and absf(hit.z) < 4.5:
		dice_tray_swiped.emit()
		return
	# Find nearest board tile
	var best_idx := -1
	var best_d := 1.45
	for i in range(40):
		var d := hit.distance_to(tile_positions[i])
		if d < best_d:
			best_d = d
			best_idx = i
	if best_idx >= 0:
		tile_clicked.emit(best_idx)

# ---- Primitive PBR Helpers ----
func _mat(col: Color, rough: float, metal: float, emissive: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emissive:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 1.4
	return m

func _make_box(sz: Vector3, col: Color, rough: float, metal: float, emissive: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = sz
	mi.mesh = mesh
	mi.material_override = _mat(col, rough, metal, emissive)
	return mi

func _make_cyl(top_r: float, bot_r: float, h: float, col: Color, rough: float, metal: float, emissive: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_r
	mesh.bottom_radius = bot_r
	mesh.height = h
	mi.mesh = mesh
	mi.material_override = _mat(col, rough, metal, emissive)
	return mi

func _make_sphere(r: float, col: Color, rough: float, metal: float, emissive: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mi.mesh = mesh
	mi.material_override = _mat(col, rough, metal, emissive)
	return mi
