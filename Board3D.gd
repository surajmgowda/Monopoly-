class_name Board3D
extends Node3D

signal tile_clicked(tile_idx: int)
signal dice_finished(d1: int, d2: int, speed_face: String)

const BOARD_HALF: float = 7.6
const CORNER_SIZE: float = 2.05
const TILE_W: float = 1.2333
const TILE_D: float = 2.05

var cam: Camera3D
var sun: DirectionalLight3D
var env_node: WorldEnvironment
var world_root: Node3D
var board_root: Node3D
var city_root: Node3D
var living_root: Node3D
var home_pedestal: Node3D
var tokens_root: Node3D
var buildings_root: Node3D
var flags_root: Node3D
var dice_root: Node3D

var tile_positions: Array[Vector3] = []
var tile_rotations: Array[float] = []
var tile_nodes: Array[Node3D] = []
var token_nodes: Array[Node3D] = []
var house_nodes: Dictionary = {}
var flag_nodes: Dictionary = {}

# Animated living world elements
var ferris_wheel: Node3D
var blimp_node: Node3D
var balloon_node: Node3D
var train_cars: Array[Node3D] = []
var highway_cars: Array[Node3D] = []
var cloud_nodes: Array[Node3D] = []
var water_mat: ShaderMaterial
var anim_t: float = 0.0

# Dice state
var die1_node: Node3D
var die2_node: Node3D
var speed_die_node: Node3D
var dice_rolling: bool = false
var dice_timer: float = 0.0
var dice_target_v1: int = 1
var dice_target_v2: int = 1
var dice_target_speed: String = ""
var use_speed_die: bool = false

# Camera modes: "home", "preview", "intro", "overview", "follow"
var cam_mode: String = "home"
var cam_pos_target: Vector3 = Vector3(0.0, 18.0, 12.0)
var cam_look_target: Vector3 = Vector3.ZERO
var cam_current_look: Vector3 = Vector3.ZERO
var intro_t: float = 0.0
var follow_target: Node3D = null

var current_theme_idx: int = 0
var current_location: String = "India"

func _ready() -> void:
	_setup_lighting_and_camera()
	world_root = Node3D.new()
	add_child(world_root)
	board_root = Node3D.new()
	world_root.add_child(board_root)
	city_root = Node3D.new()
	world_root.add_child(city_root)
	living_root = Node3D.new()
	world_root.add_child(living_root)
	buildings_root = Node3D.new()
	world_root.add_child(buildings_root)
	flags_root = Node3D.new()
	world_root.add_child(flags_root)
	tokens_root = Node3D.new()
	world_root.add_child(tokens_root)
	dice_root = Node3D.new()
	world_root.add_child(dice_root)
	home_pedestal = Node3D.new()
	add_child(home_pedestal)

	_compute_tile_layout()
	build_world(0, "India")
	build_home_pedestal(0, 0)
	set_camera_mode("home")

func _setup_lighting_and_camera() -> void:
	cam = Camera3D.new()
	cam.fov = 40.0
	cam.near = 0.1
	cam.far = 160.0
	add_child(cam)

	sun = DirectionalLight3D.new()
	sun.light_energy = 0.85
	sun.light_color = Color("FFF5E4")
	sun.rotation_degrees = Vector3(-56.0, 28.0, 0.0)
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.shadow_blur = 1.25
	add_child(sun)

	var fill_light = DirectionalLight3D.new()
	fill_light.light_energy = 0.22
	fill_light.light_color = Color("A6CBE8")
	fill_light.rotation_degrees = Vector3(-38.0, -145.0, 0.0)
	add_child(fill_light)

	env_node = WorldEnvironment.new()
	var env = Environment.new()
	var sky = Sky.new()
	var hdri_tex: Texture2D = ProceduralArt.get_pbr_tex("sky_sunny.hdr")
	if hdri_tex != null:
		var pano = PanoramaSkyMaterial.new()
		pano.panorama = hdri_tex
		pano.energy_multiplier = 0.42
		sky.sky_material = pano
	else:
		var sky_mat = ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = Color("4A8FD6")
		sky_mat.sky_horizon_color = Color("A8D0EC")
		sky_mat.ground_bottom_color = Color("528B3C")
		sky_mat.ground_horizon_color = Color("86B874")
		sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.36
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.84
	env.glow_enabled = false
	env_node.environment = env
	add_child(env_node)

func _compute_tile_layout() -> void:
	tile_positions.clear()
	tile_rotations.clear()
	var edge: float = BOARD_HALF - TILE_D * 0.5
	for i in range(40):
		var pos: Vector3 = Vector3.ZERO
		var rot_y: float = 0.0
		if i == 0:
			pos = Vector3(edge, 0.0, edge)
			rot_y = 0.0
		elif i < 10:
			var step: float = float(i)
			pos = Vector3(BOARD_HALF - CORNER_SIZE - (step - 0.5) * TILE_W, 0.0, edge)
			rot_y = 0.0
		elif i == 10:
			pos = Vector3(-edge, 0.0, edge)
			rot_y = 0.0
		elif i < 20:
			var step: float = float(i - 10)
			pos = Vector3(-edge, 0.0, BOARD_HALF - CORNER_SIZE - (step - 0.5) * TILE_W)
			rot_y = -PI * 0.5
		elif i == 20:
			pos = Vector3(-edge, 0.0, -edge)
			rot_y = PI
		elif i < 30:
			var step: float = float(i - 20)
			pos = Vector3(-BOARD_HALF + CORNER_SIZE + (step - 0.5) * TILE_W, 0.0, -edge)
			rot_y = PI
		elif i == 30:
			pos = Vector3(edge, 0.0, -edge)
			rot_y = PI * 0.5
		else:
			var step: float = float(i - 30)
			pos = Vector3(edge, 0.0, -BOARD_HALF + CORNER_SIZE + (step - 0.5) * TILE_W)
			rot_y = PI * 0.5
		tile_positions.append(pos)
		tile_rotations.append(rot_y)

func _clear_node(n: Node) -> void:
	for ch in n.get_children():
		ch.queue_free()

func _make_mat(col: Color, rough: float = 0.45, metal: float = 0.0, tex: Texture2D = null) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if tex != null:
		m.albedo_texture = tex
	return m

func _make_pbr_mat(col: Color, rough: float, metal: float, pbr_prefix: String, uv_scale: float = 1.0, fallback_tex: Texture2D = null) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	var diff_t: Texture2D = ProceduralArt.get_pbr_tex(pbr_prefix + "_diff.jpg")
	if diff_t != null:
		m.albedo_texture = diff_t
		var nor_t: Texture2D = ProceduralArt.get_pbr_tex(pbr_prefix + "_nor.jpg")
		if nor_t != null:
			m.normal_enabled = true
			m.normal_texture = nor_t
			m.normal_scale = 0.85
		var rgh_t: Texture2D = ProceduralArt.get_pbr_tex(pbr_prefix + "_rough.jpg")
		if rgh_t != null:
			m.roughness_texture = rgh_t
		m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	elif fallback_tex != null:
		m.albedo_texture = fallback_tex
	return m

func build_world(theme_idx: int, location_name: String) -> void:
	current_theme_idx = clampi(theme_idx, 0, WorldMaps.THEMES.size() - 1)
	current_location = location_name
	var theme: Dictionary = WorldMaps.THEMES[current_theme_idx]
	_clear_node(board_root)
	_clear_node(city_root)
	_clear_node(living_root)
	_clear_node(buildings_root)
	_clear_node(flags_root)
	tile_nodes.clear()
	house_nodes.clear()
	flag_nodes.clear()
	train_cars.clear()
	highway_cars.clear()
	cloud_nodes.clear()

	# Update sky mood for theme
	if env_node != null and env_node.environment != null and env_node.environment.sky != null:
		var sm: ProceduralSkyMaterial = env_node.environment.sky.sky_material as ProceduralSkyMaterial
		if sm != null:
			sm.sky_top_color = theme["sky"]
			sm.sky_horizon_color = theme["sky"].lightened(0.32)
			sm.ground_bottom_color = theme["grass"]

	_build_wooden_board_and_tiles(theme, location_name)
	_build_center_city(theme)
	_build_surrounding_living_world(theme)

func _build_wooden_board_and_tiles(theme: Dictionary, location_name: String) -> void:
	var wood_tex: ImageTexture = ProceduralArt.make_wood_texture(theme["frame"])
	var wood_mat: StandardMaterial3D = _make_pbr_mat(Color("5A3A24"), 0.48, 0.04, "walnut", 3.5, wood_tex)

	# Carved thick walnut board frame
	var frame_mesh = MeshInstance3D.new()
	var fb = BoxMesh.new()
	fb.size = Vector3(BOARD_HALF * 2.0 + 1.15, 0.72, BOARD_HALF * 2.0 + 1.15)
	frame_mesh.mesh = fb
	frame_mesh.material_override = wood_mat
	frame_mesh.position = Vector3(0.0, -0.38, 0.0)
	board_root.add_child(frame_mesh)

	# Inner recessed green felt/plaza base
	var center_slab = MeshInstance3D.new()
	var csb = BoxMesh.new()
	csb.size = Vector3((BOARD_HALF - TILE_D) * 2.0 + 0.1, 0.14, (BOARD_HALF - TILE_D) * 2.0 + 0.1)
	center_slab.mesh = csb
	var plaza_tex: ImageTexture = ProceduralArt.make_city_plaza_texture()
	center_slab.material_override = _make_mat(Color.WHITE, 0.78, 0.0, plaza_tex)
	center_slab.position = Vector3(0.0, -0.02, 0.0)
	board_root.add_child(center_slab)

	# 40 crisp textured mint-green tiles
	var spaces: Array = WorldMaps.build_board_spaces(location_name)
	for i in range(40):
		var s: Dictionary = spaces[i]
		var is_corner: bool = (i % 10 == 0)
		var tw: float = CORNER_SIZE if is_corner else TILE_W
		var td: float = CORNER_SIZE if is_corner else TILE_D
		var t_node = MeshInstance3D.new()
		var pm = PlaneMesh.new()
		pm.size = Vector2(tw, td)
		t_node.mesh = pm
		var tex: ImageTexture = ProceduralArt.make_tile_texture(s, theme["board"])
		var tmat = StandardMaterial3D.new()
		tmat.albedo_texture = tex
		tmat.roughness = 0.78
		tmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		t_node.material_override = tmat
		t_node.position = tile_positions[i] + Vector3(0.0, 0.02, 0.0)
		t_node.rotation.y = tile_rotations[i]
		board_root.add_child(t_node)
		tile_nodes.append(t_node)

func _build_center_city(theme: Dictionary) -> void:
	var pal: Array = theme["city_palette"]
	var roof_dark: StandardMaterial3D = _make_mat(Color("454E58"), 0.65)
	var roof_light: StandardMaterial3D = _make_mat(Color("B8C4D0"), 0.55)
	var glass_mat: StandardMaterial3D = _make_mat(Color("244A68"), 0.25, 0.18)
	var emerald_glass: StandardMaterial3D = _make_mat(Color("1E9E6E"), 0.28, 0.15)
	var trunk_m: StandardMaterial3D = _make_mat(Color("5A3E2B"), 0.85)
	var leaf_m1: StandardMaterial3D = _make_mat(Color("3E7B2C"), 0.75)
	var leaf_m2: StandardMaterial3D = _make_mat(Color("529438"), 0.75)

	# Central park fountain + lush miniature park trees
	var fnt = MeshInstance3D.new()
	var fc = CylinderMesh.new()
	fc.top_radius = 0.42
	fc.bottom_radius = 0.48
	fc.height = 0.16
	fnt.mesh = fc
	fnt.material_override = _make_mat(Color("2E8EB0"), 0.30, 0.05)
	fnt.position = Vector3(0.0, 0.12, 0.0)
	city_root.add_child(fnt)

	var park_trees: Array = [
		[-1.05, -0.95], [1.05, -0.95], [-1.05, 0.95], [1.05, 0.95],
		[-0.55, -1.15], [0.65, 1.12], [-1.18, 0.15], [1.18, -0.15]
	]
	for pt in park_trees:
		var cr = MeshInstance3D.new()
		var sp = SphereMesh.new()
		sp.radius = 0.28
		cr.mesh = sp
		cr.material_override = leaf_m1 if (float(pt[0]) < 0.0) else leaf_m2
		cr.position = Vector3(float(pt[0]), 0.34, float(pt[1]))
		city_root.add_child(cr)

	# 26 dense, varied Marmalade-style architectural buildings filling the inner board!
	# Format: [x, z, w, h, d, style_type, color_hex]
	# style_type: 0=stepped skyscraper, 1=cylindrical glass tower, 2=twin red silos, 3=helipad tower, 4=blue dome hall, 5=terrace shop
	var bld_specs: Array = [
		# Top-left quadrant: Coral Helipad + Twin Red Industrial Towers + Stepped Highrises
		[-3.6, -3.5, 1.25, 2.3, 1.25, 3, "D94B38"],
		[-1.9, -3.5, 1.30, 2.6, 1.15, 2, "C83E32"],
		[-0.1, -3.5, 1.25, 2.9, 1.20, 0, "C4B299"],
		[1.8, -3.6, 1.20, 2.4, 1.15, 5, "D6C048"],
		[3.5, -3.5, 1.25, 2.8, 1.25, 1, "2CA578"],
		# Upper-mid row
		[-3.7, -1.8, 1.15, 2.1, 1.20, 5, "E07E28"],
		[-1.9, -1.7, 1.35, 3.6, 1.35, 0, "8494A4"],
		[-0.1, -1.8, 1.25, 3.2, 1.25, 0, "C9B48C"],
		[1.9, -1.7, 1.25, 3.4, 1.25, 1, "22A06B"],
		[3.6, -1.8, 1.15, 2.9, 1.15, 1, "1E8A8A"],
		# Mid-left & mid-right avenues
		[-3.7, -0.1, 1.15, 2.0, 1.20, 5, "D98A32"],
		[-2.0, 0.1, 1.25, 2.7, 1.25, 0, "929EA8"],
		[2.0, -0.1, 1.15, 2.5, 1.15, 1, "B8C6D0"],
		[3.6, 0.1, 1.15, 2.6, 1.15, 1, "209866"],
		# Lower-mid row
		[-3.6, 1.8, 1.15, 1.6, 1.15, 5, "D83E88"],
		[-2.0, 1.8, 1.10, 1.9, 1.10, 0, "748C9E"],
		[1.9, 1.8, 1.20, 2.1, 1.20, 3, "8C96A0"],
		[3.5, 1.9, 1.25, 1.8, 1.25, 4, "2878C8"],
		# Bottom row
		[-3.5, 3.5, 1.25, 1.5, 1.15, 5, "6AA4C8"],
		[-1.8, 3.5, 1.20, 1.7, 1.15, 5, "58B4A0"],
		[-0.1, 3.5, 1.25, 1.9, 1.15, 0, "A89A82"],
		[1.7, 3.5, 1.20, 1.7, 1.15, 5, "C46A48"],
		[3.5, 3.5, 1.20, 1.6, 1.20, 5, "3288C8"],
	]

	for sp in bld_specs:
		var bx: float = float(sp[0])
		var bz: float = float(sp[1])
		var bw: float = float(sp[2])
		var bh: float = float(sp[3])
		var bd: float = float(sp[4])
		var stype: int = int(sp[5])
		var col: Color = Color(str(sp[6]))

		if stype == 1:
			# Sleek cylindrical emerald/glass skyscraper
			var cyl = MeshInstance3D.new()
			var cm = CylinderMesh.new()
			cm.top_radius = bw * 0.46
			cm.bottom_radius = bw * 0.50
			cm.height = bh
			cyl.mesh = cm
			cyl.material_override = _make_mat(col, 0.30, 0.16)
			cyl.position = Vector3(bx, bh * 0.5 + 0.05, bz)
			city_root.add_child(cyl)
			var crown = MeshInstance3D.new()
			var crm = CylinderMesh.new()
			crm.top_radius = bw * 0.28
			crm.bottom_radius = bw * 0.38
			crm.height = 0.34
			crown.mesh = crm
			crown.material_override = roof_light
			crown.position = Vector3(bx, bh + 0.20, bz)
			city_root.add_child(crown)
		elif stype == 2:
			# Twin cylindrical red towers (iconic top-left landmark in reference!)
			for ox in [-0.30, 0.30]:
				var t1 = MeshInstance3D.new()
				var tm = CylinderMesh.new()
				tm.top_radius = 0.28
				tm.bottom_radius = 0.32
				tm.height = bh
				t1.mesh = tm
				t1.material_override = _make_mat(Color("5A6C7C"), 0.42, 0.12)
				t1.position = Vector3(bx + ox, bh * 0.5 + 0.05, bz)
				city_root.add_child(t1)
				var cap = MeshInstance3D.new()
				var cp = CylinderMesh.new()
				cp.top_radius = 0.32
				cp.bottom_radius = 0.32
				cp.height = 0.22
				cap.mesh = cp
				cap.material_override = _make_mat(col, 0.38, 0.08)
				cap.position = Vector3(bx + ox, bh + 0.14, bz)
				city_root.add_child(cap)
		else:
			# Main architectural tower body
			var b = MeshInstance3D.new()
			var bm = BoxMesh.new()
			bm.size = Vector3(bw, bh, bd)
			b.mesh = bm
			b.material_override = _make_mat(col, 0.46, 0.08)
			b.position = Vector3(bx, bh * 0.5 + 0.05, bz)
			city_root.add_child(b)

			# Dark tinted glass window strips
			var win_rows: int = maxi(2, int(bh * 1.5))
			for wr in range(win_rows):
				var wy: float = 0.38 + float(wr) * (bh - 0.50) / float(win_rows)
				var wb = MeshInstance3D.new()
				var wm = BoxMesh.new()
				wm.size = Vector3(bw + 0.03, 0.13, bd + 0.03)
				wb.mesh = wm
				wb.material_override = glass_mat
				wb.position = Vector3(bx, wy, bz)
				city_root.add_child(wb)

			# Stepped architectural roof + mechanical unit
			var rcap = MeshInstance3D.new()
			var rcm = BoxMesh.new()
			rcm.size = Vector3(bw * 0.78, 0.16, bd * 0.78)
			rcap.mesh = rcm
			rcap.material_override = roof_dark
			rcap.position = Vector3(bx, bh + 0.12, bz)
			city_root.add_child(rcap)

			if stype == 3:
				# Crisp Helipad with white ring & H
				var pad = MeshInstance3D.new()
				var pc = CylinderMesh.new()
				pc.top_radius = 0.40
				pc.bottom_radius = 0.40
				pc.height = 0.06
				pad.mesh = pc
				pad.material_override = _make_mat(Color("D8342C"), 0.42)
				pad.position = Vector3(bx, bh + 0.22, bz)
				city_root.add_child(pad)
				var hbar = MeshInstance3D.new()
				var hbm = BoxMesh.new()
				hbm.size = Vector3(0.28, 0.07, 0.08)
				hbar.mesh = hbm
				hbar.material_override = _make_mat(Color("F2F6FA"), 0.35)
				hbar.position = Vector3(bx, bh + 0.24, bz)
				city_root.add_child(hbar)
			elif stype == 4:
				# Iconic Blue Dome Hall
				var dome = MeshInstance3D.new()
				var ds = SphereMesh.new()
				ds.radius = 0.48
				ds.height = 0.74
				dome.mesh = ds
				dome.material_override = _make_mat(Color("1B72C8"), 0.30, 0.18)
				dome.position = Vector3(bx, bh + 0.22, bz)
				city_root.add_child(dome)

	# Animated Ferris Wheel
	var fw_base = Node3D.new()
	fw_base.position = Vector3(-2.7, 0.06, 2.5)
	city_root.add_child(fw_base)
	ferris_wheel = Node3D.new()
	ferris_wheel.position = Vector3(0.0, 1.15, 0.0)
	fw_base.add_child(ferris_wheel)
	var ring = MeshInstance3D.new()
	var tm = TorusMesh.new()
	tm.inner_radius = 0.62
	tm.outer_radius = 0.72
	ring.mesh = tm
	ring.rotation_degrees.x = 90.0
	ring.material_override = _make_mat(Color("D83C74"), 0.35, 0.15)
	ferris_wheel.add_child(ring)
	for g in range(8):
		var ang: float = float(g) * TAU / 8.0
		var pod = MeshInstance3D.new()
		var pm = SphereMesh.new()
		pm.radius = 0.11
		pod.mesh = pm
		pod.material_override = _make_mat(pal[g % pal.size()], 0.35)
		pod.position = Vector3(cos(ang) * 0.67, sin(ang) * 0.67, 0.0)
		ferris_wheel.add_child(pod)

func _build_surrounding_living_world(theme: Dictionary) -> void:
	# Wide lush deep meadow ground
	var ground = MeshInstance3D.new()
	var gm = PlaneMesh.new()
	gm.size = Vector2(96.0, 96.0)
	ground.mesh = gm
	ground.material_override = _make_pbr_mat(Color("6FA442"), 0.88, 0.0, "grass", 14.0)
	ground.position = Vector3(0.0, -0.74, 0.0)
	living_root.add_child(ground)

	# Patchwork farmland fields on the left (just like reference 46947.jpg!)
	var field_cols: Array[Color] = [Color("5C9436"), Color("78AC44"), Color("4E822C"), Color("86B652"), Color("649A3E")]
	var field_rects: Array = [
		[-18.5, -9.5, 9.5, 7.2, 0], [-18.5, -1.8, 9.5, 7.2, 1],
		[-18.5, 5.8, 9.5, 7.0, 2], [-18.5, 13.0, 9.5, 6.5, 3],
		[-13.5, -15.5, 8.0, 6.0, 4], [-13.5, 15.2, 8.0, 6.0, 1],
	]
	for fr in field_rects:
		var fl = MeshInstance3D.new()
		var fm = BoxMesh.new()
		fm.size = Vector3(float(fr[2]), 0.06, float(fr[3]))
		fl.mesh = fm
		fl.material_override = _make_mat(field_cols[int(fr[4])], 0.86)
		fl.position = Vector3(float(fr[0]), -0.71, float(fr[1]))
		living_root.add_child(fl)

	# Golden sandy beach + rich turquoise-teal animated ocean on the right (NO whiteout!)
	var beach = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = Vector3(7.2, 0.14, 58.0)
	beach.mesh = bm
	beach.material_override = _make_pbr_mat(Color("DBC592"), 0.86, 0.0, "sand", 6.0)
	beach.position = Vector3(13.6, -0.70, 0.0)
	living_root.add_child(beach)

	var ocean = MeshInstance3D.new()
	var om = PlaneMesh.new()
	om.size = Vector2(30.0, 76.0)
	ocean.mesh = om
	water_mat = ShaderMaterial.new()
	var sh = Shader.new()
	sh.code = """
shader_type spatial;
render_mode specular_disabled;
uniform vec3 shallow_col : source_color = vec3(0.28, 0.66, 0.68);
uniform vec3 deep_col : source_color = vec3(0.14, 0.44, 0.54);
void fragment() {
	float w1 = sin(UV.y * 22.0 + TIME * 1.8) * 0.018;
	float w2 = cos(UV.y * 36.0 - TIME * 1.3) * 0.010;
	float shore = UV.x + w1 + w2;
	float foam1 = smoothstep(0.085, 0.025, shore);
	float foam2 = smoothstep(0.145, 0.125, shore) * smoothstep(0.095, 0.115, shore);
	vec3 col = mix(shallow_col, deep_col, clamp(shore * 1.6, 0.0, 1.0));
	ALBEDO = mix(col, vec3(0.84, 0.92, 0.94), clamp(foam1 * 0.78 + foam2 * 0.45, 0.0, 0.85));
	ROUGHNESS = 0.72;
	METALLIC = 0.0;
}
"""
	water_mat.shader = sh
	ocean.material_override = water_mat
	ocean.position = Vector3(26.2, -0.60, 0.0)
	living_root.add_child(ocean)

	# Multi-lane charcoal highways on LEFT and RIGHT coasts with moving cars
	var hw_tex: ImageTexture = ProceduralArt.make_highway_texture()
	var hw_mat: StandardMaterial3D = _make_mat(Color("C8CED4"), 0.84, 0.0, hw_tex)
	hw_mat.uv1_scale = Vector3(1.0, 14.0, 1.0)
	for hx in [-11.5, 11.2]:
		var hw = MeshInstance3D.new()
		var hlm = BoxMesh.new()
		hlm.size = Vector3(1.85 if hx < 0.0 else 1.25, 0.10, 50.0)
		hw.mesh = hlm
		hw.material_override = hw_mat
		hw.position = Vector3(hx, -0.67, 0.0)
		living_root.add_child(hw)

	# Diagonal highway ramp on upper-left
	var ramp = MeshInstance3D.new()
	var rmp = BoxMesh.new()
	rmp.size = Vector3(1.4, 0.11, 14.0)
	ramp.mesh = rmp
	ramp.material_override = hw_mat
	ramp.position = Vector3(-13.8, -0.66, -7.0)
	ramp.rotation_degrees.y = 22.0
	living_root.add_child(ramp)

	var car_cols: Array[Color] = [Color("D8322C"), Color("1E78C8"), Color("E6B828"), Color("E8EEF2"), Color("38923E")]
	for c in range(6):
		var car = MeshInstance3D.new()
		var cm = BoxMesh.new()
		cm.size = Vector3(0.36, 0.20, 0.68)
		car.mesh = cm
		car.material_override = _make_mat(car_cols[c % car_cols.size()], 0.32, 0.15)
		car.position = Vector3(-11.0 if (c % 2 == 0) else -12.0, -0.50, -18.0 + float(c) * 6.5)
		living_root.add_child(car)
		highway_cars.append(car)

	# Detailed perimeter railway track with wooden ties & silver rails + miniature train
	var rail_tex: ImageTexture = ProceduralArt.make_rail_track_texture()
	var rail_mat: StandardMaterial3D = _make_mat(Color.WHITE, 0.82, 0.08, rail_tex)
	rail_mat.uv1_scale = Vector3(1.0, 16.0, 1.0)
	for side in range(4):
		var rail = MeshInstance3D.new()
		var rm = BoxMesh.new()
		if side % 2 == 0:
			rm.size = Vector3(BOARD_HALF * 2.0 + 2.8, 0.08, 0.68)
			rail.position = Vector3(0.0, -0.67, (BOARD_HALF + 1.18) * (1.0 if side == 0 else -1.0))
			rail.rotation_degrees.y = 90.0
			rm.size = Vector3(0.68, 0.08, BOARD_HALF * 2.0 + 2.8)
		else:
			rm.size = Vector3(0.68, 0.08, BOARD_HALF * 2.0 + 2.8)
			rail.position = Vector3((BOARD_HALF + 1.18) * (1.0 if side == 1 else -1.0), -0.67, 0.0)
		rail.mesh = rm
		rail.material_override = rail_mat
		living_root.add_child(rail)

	for tc in range(4):
		var tcar = MeshInstance3D.new()
		var tcm = BoxMesh.new()
		tcm.size = Vector3(0.46, 0.36, 0.86)
		tcar.mesh = tcm
		tcar.material_override = _make_mat(Color("1658A8") if tc == 0 else Color("C8342C"), 0.34, 0.16)
		living_root.add_child(tcar)
		train_cars.append(tcar)

	# Dense forest-green tree clusters around farmland & coast (matching reference!)
	var trunk_mat: StandardMaterial3D = _make_mat(Color("5A3E2B"), 0.88)
	var leaf_cols: Array[Color] = [Color("3B6E24"), Color("4B842E"), Color("5C9638"), Color("2E5C1C")]
	var tree_pts: Array = [
		[-14.2, -10.0], [-13.4, -8.5], [-14.8, -6.2], [-13.6, -3.5], [-14.6, 3.8], [-13.8, 6.2], [-14.2, 9.8],
		[-9.6, -11.4], [-8.2, -11.8], [-3.2, -11.6], [4.2, -11.5], [9.8, -10.8], [10.4, -9.2],
		[9.6, -6.4], [10.3, -4.0], [9.8, -1.8], [10.2, 3.2], [9.5, 5.8], [10.4, 8.2],
		[-9.5, 11.4], [-3.0, 11.8], [5.2, 11.5], [9.8, 10.6]
	]
	for ti in range(tree_pts.size()):
		var tp: Array = tree_pts[ti]
		var tr = Node3D.new()
		tr.position = Vector3(float(tp[0]), -0.72, float(tp[1]))
		var trunk = MeshInstance3D.new()
		var cy = CylinderMesh.new()
		cy.top_radius = 0.10
		cy.bottom_radius = 0.15
		cy.height = 0.55
		trunk.mesh = cy
		trunk.material_override = trunk_mat
		trunk.position.y = 0.28
		tr.add_child(trunk)
		var crown = MeshInstance3D.new()
		var sp = SphereMesh.new()
		sp.radius = 0.44 + float(ti % 3) * 0.08
		crown.mesh = sp
		crown.material_override = _make_mat(leaf_cols[ti % leaf_cols.size()], 0.78)
		crown.position.y = 0.78
		tr.add_child(crown)
		living_root.add_child(tr)

	# Colorful striped Hot Air Balloon on upper-left (properly scaled!)
	balloon_node = Node3D.new()
	balloon_node.position = Vector3(-13.8, 3.8, -4.6)
	var env_sp = MeshInstance3D.new()
	var bsp = SphereMesh.new()
	bsp.radius = 0.92
	bsp.height = 2.0
	env_sp.mesh = bsp
	env_sp.material_override = _make_mat(Color("E85888"), 0.42)
	balloon_node.add_child(env_sp)
	var band = MeshInstance3D.new()
	var btor = TorusMesh.new()
	btor.inner_radius = 0.76
	btor.outer_radius = 0.94
	band.mesh = btor
	band.material_override = _make_mat(Color("F2C844"), 0.38)
	balloon_node.add_child(band)
	var basket = MeshInstance3D.new()
	var bbx = BoxMesh.new()
	bbx.size = Vector3(0.32, 0.26, 0.32)
	basket.mesh = bbx
	basket.material_override = _make_mat(Color("7A5A46"), 0.80)
	basket.position.y = -1.32
	balloon_node.add_child(basket)
	living_root.add_child(balloon_node)

	# Sleek miniature Red MONOPOLY Blimp (properly scaled so it never blocks UI!)
	blimp_node = Node3D.new()
	var hull = MeshInstance3D.new()
	var hsp = SphereMesh.new()
	hsp.radius = 0.36
	hsp.height = 1.45
	hull.mesh = hsp
	hull.rotation_degrees.z = 90.0
	hull.material_override = _make_mat(Color("D8242C"), 0.36, 0.12)
	blimp_node.add_child(hull)
	var fin = MeshInstance3D.new()
	var fm = BoxMesh.new()
	fm.size = Vector3(0.32, 0.56, 0.05)
	fin.mesh = fm
	fin.position = Vector3(-0.62, 0.0, 0.0)
	fin.material_override = _make_mat(Color("EEF2F6"), 0.38)
	blimp_node.add_child(fin)
	living_root.add_child(blimp_node)

	# Soft translucent drifting clouds
	var cloud_mat = StandardMaterial3D.new()
	cloud_mat.albedo_color = Color(0.96, 0.98, 1.0, 0.78)
	cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloud_mat.roughness = 0.95
	var c_pts: Array = [[-14.5, 5.2, 6.5], [13.2, 5.6, -4.5], [12.8, 5.4, 2.2]]
	for cp in c_pts:
		var cl = Node3D.new()
		cl.position = Vector3(float(cp[0]), float(cp[1]), float(cp[2]))
		for k in range(3):
			var puff = MeshInstance3D.new()
			var psp = SphereMesh.new()
			psp.radius = 0.75 if k == 1 else 0.55
			puff.mesh = psp
			puff.material_override = cloud_mat
			puff.position = Vector3((float(k) - 1.0) * 0.65, 0.0, float(k % 2) * 0.25)
			cl.add_child(puff)
		living_root.add_child(cl)
		cloud_nodes.append(cl)

func build_home_pedestal(token_idx: int, dice_idx: int) -> void:
	_clear_node(home_pedestal)
	home_pedestal.position = Vector3(0.0, 5.2, 0.0)
	# Floating 3D GO tile pedestal matching 47147.mp4 Home Screen!
	var base = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = Vector3(3.1, 0.28, 3.1)
	base.mesh = bm
	base.material_override = _make_mat(Color("222830"), 0.35, 0.25)
	home_pedestal.add_child(base)

	var go_top = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = Vector2(2.85, 2.85)
	go_top.mesh = pm
	var go_tex: ImageTexture = ProceduralArt.make_tile_texture({"idx": 0, "type": "go", "name": "GO"}, Color("D2EBD7"))
	var gm = StandardMaterial3D.new()
	gm.albedo_texture = go_tex
	gm.roughness = 0.45
	go_top.material_override = gm
	go_top.position.y = 0.15
	home_pedestal.add_child(go_top)

	var tok: Node3D = create_token_mesh(token_idx)
	tok.position = Vector3(-0.52, 0.18, 0.10)
	tok.scale = Vector3(1.55, 1.55, 1.55)
	home_pedestal.add_child(tok)

	var d_mesh: Node3D = create_die_mesh(dice_idx, 5)
	d_mesh.position = Vector3(0.68, 0.72, 0.15)
	d_mesh.scale = Vector3(0.85, 0.85, 0.85)
	d_mesh.rotation_degrees = Vector3(18.0, -28.0, 12.0)
	home_pedestal.add_child(d_mesh)

func create_token_mesh(token_idx: int) -> Node3D:
	var spec: Dictionary = WorldMaps.TOKENS[clampi(token_idx, 0, WorldMaps.TOKENS.size() - 1)]
	var root = Node3D.new()
	var m1: StandardMaterial3D = _make_mat(spec["primary"], float(spec["rough"]), float(spec["metallic"]))
	var m2: StandardMaterial3D = _make_mat(spec["accent"], float(spec["rough"]) * 0.8, minf(1.0, float(spec["metallic"]) + 0.15))

	# Sleek beveled base plinth
	var plinth = MeshInstance3D.new()
	var pc = CylinderMesh.new()
	pc.top_radius = 0.34
	pc.bottom_radius = 0.40
	pc.height = 0.10
	plinth.mesh = pc
	plinth.material_override = m2
	plinth.position.y = 0.05
	root.add_child(plinth)

	var tid: String = str(spec["id"])
	var glb_path: String = "res://assets/models/" + tid + ".glb"
	if ResourceLoader.exists(glb_path):
		var glb_res = load(glb_path)
		if glb_res is PackedScene:
			var inst: Node = glb_res.instantiate()
			if inst is Node3D:
				var m3d: Node3D = inst
				m3d.position = Vector3(0.0, 0.10, 0.0)
				m3d.scale = Vector3(0.76, 0.76, 0.76)
				root.add_child(m3d)
				return root
	if tid == "snail":
		var body = MeshInstance3D.new()
		var bm = CapsuleMesh.new()
		bm.radius = 0.18
		bm.height = 0.62
		body.mesh = bm
		body.rotation_degrees.z = 90.0
		body.position = Vector3(0.0, 0.22, 0.0)
		body.material_override = m1
		root.add_child(body)
		var shell = MeshInstance3D.new()
		var sm = SphereMesh.new()
		sm.radius = 0.28
		shell.mesh = sm
		shell.position = Vector3(-0.08, 0.42, 0.0)
		shell.material_override = m2
		root.add_child(shell)
	elif tid == "pagoda":
		for lv in range(3):
			var tier = MeshInstance3D.new()
			var tm = CylinderMesh.new()
			tm.top_radius = 0.14 - float(lv) * 0.025
			tm.bottom_radius = 0.30 - float(lv) * 0.05
			tm.height = 0.24
			tier.mesh = tm
			tier.position.y = 0.22 + float(lv) * 0.24
			tier.material_override = m1 if lv % 2 == 0 else m2
			root.add_child(tier)
	elif tid == "goblet":
		var stem = MeshInstance3D.new()
		var st = CylinderMesh.new()
		st.top_radius = 0.08
		st.bottom_radius = 0.22
		st.height = 0.35
		stem.mesh = st
		stem.position.y = 0.25
		stem.material_override = m2
		root.add_child(stem)
		var cup = MeshInstance3D.new()
		var cp = CylinderMesh.new()
		cp.top_radius = 0.28
		cp.bottom_radius = 0.14
		cp.height = 0.38
		cup.mesh = cp
		cup.position.y = 0.58
		cup.material_override = m1
		root.add_child(cup)
	elif tid == "car":
		var ch = MeshInstance3D.new()
		var cb = BoxMesh.new()
		cb.size = Vector3(0.68, 0.22, 0.36)
		ch.mesh = cb
		ch.position.y = 0.24
		ch.material_override = m1
		root.add_child(ch)
		var cab = MeshInstance3D.new()
		var cabm = SphereMesh.new()
		cabm.radius = 0.18
		cab.mesh = cabm
		cab.position = Vector3(-0.06, 0.38, 0.0)
		cab.material_override = m2
		root.add_child(cab)
	else:
		# Expressive sculpted figurine silhouette (body + head + accent crest)
		var torso = MeshInstance3D.new()
		var tm = CapsuleMesh.new()
		tm.radius = 0.22
		tm.height = 0.54
		torso.mesh = tm
		torso.position.y = 0.38
		torso.material_override = m1
		root.add_child(torso)
		var head = MeshInstance3D.new()
		var hm = SphereMesh.new()
		hm.radius = 0.20
		head.mesh = hm
		head.position.y = 0.72
		head.material_override = m1
		root.add_child(head)
		var crest = MeshInstance3D.new()
		var crm = TorusMesh.new()
		crm.inner_radius = 0.12
		crm.outer_radius = 0.20
		crest.mesh = crm
		crest.position.y = 0.55
		crest.material_override = m2
		root.add_child(crest)
	return root

func create_die_mesh(skin_idx: int, top_val: int = 6) -> Node3D:
	var skin: Dictionary = WorldMaps.DICE_SKINS[clampi(skin_idx, 0, WorldMaps.DICE_SKINS.size() - 1)]
	var root = Node3D.new()
	var body_mat: StandardMaterial3D = _make_mat(skin["body"].lerp(skin["rim"], 0.22), float(skin["rough"]), float(skin["metallic"]))
	var loaded_glb: bool = false
	if ResourceLoader.exists("res://assets/models/die_rounded.glb"):
		var dres = load("res://assets/models/die_rounded.glb")
		if dres is PackedScene:
			var dinst: Node = dres.instantiate()
			if dinst is Node3D:
				for ch in dinst.get_children():
					if ch is MeshInstance3D:
						ch.material_override = body_mat
				root.add_child(dinst)
				loaded_glb = true
	if not loaded_glb:
		var core = MeshInstance3D.new()
		var bm = BoxMesh.new()
		bm.size = Vector3(1.12, 1.12, 1.12)
		core.mesh = bm
		core.material_override = body_mat
		root.add_child(core)

	# 6 inset ornate faces flush on the rounded die faces
	var face_defs: Array = [
		[Vector3(0, 0.562, 0), Vector3(0, 0, 0), top_val],
		[Vector3(0, -0.562, 0), Vector3(180, 0, 0), 7 - top_val],
		[Vector3(0, 0, 0.562), Vector3(90, 0, 0), (top_val % 6) + 1],
		[Vector3(0, 0, -0.562), Vector3(-90, 0, 0), ((top_val + 2) % 6) + 1],
		[Vector3(0.562, 0, 0), Vector3(0, 0, -90), ((top_val + 3) % 6) + 1],
		[Vector3(-0.562, 0, 0), Vector3(0, 0, 90), ((top_val + 4) % 6) + 1],
	]
	for fd in face_defs:
		var f = MeshInstance3D.new()
		var pm = PlaneMesh.new()
		pm.size = Vector2(0.88, 0.88)
		f.mesh = pm
		var fmat = StandardMaterial3D.new()
		fmat.albedo_texture = ProceduralArt.make_dice_face_texture(int(fd[2]), skin)
		fmat.roughness = float(skin["rough"])
		fmat.metallic = float(skin["metallic"]) * 0.45
		fmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		f.material_override = fmat
		f.position = fd[0]
		f.rotation_degrees = fd[1]
		root.add_child(f)
	return root

func spawn_player_tokens(players: Array) -> void:
	_clear_node(tokens_root)
	token_nodes.clear()
	for p in players:
		var tn: Node3D = create_token_mesh(int(p["token_idx"]))
		tn.position = get_token_slot_pos(int(p["pos"]), int(p["idx"]))
		tokens_root.add_child(tn)
		token_nodes.append(tn)

func get_token_slot_pos(tile_idx: int, player_idx: int) -> Vector3:
	var base: Vector3 = tile_positions[clampi(tile_idx, 0, 39)]
	var offsets: Array[Vector3] = [
		Vector3(-0.34, 0.04, -0.28),
		Vector3(0.34, 0.04, -0.28),
		Vector3(-0.34, 0.04, 0.28),
		Vector3(0.34, 0.04, 0.28),
	]
	return base + offsets[player_idx % 4]

func animate_token_move(player_idx: int, from_idx: int, to_idx: int, on_done: Callable) -> void:
	if player_idx < 0 or player_idx >= token_nodes.size():
		on_done.call()
		return
	var tn: Node3D = token_nodes[player_idx]
	follow_target = tn
	set_camera_mode("follow")
	var steps: int = (to_idx - from_idx + 40) % 40
	if steps == 0:
		on_done.call()
		return
	var tw = create_tween()
	for s in range(1, steps + 1):
		var idx: int = (from_idx + s) % 40
		var dst: Vector3 = get_token_slot_pos(idx, player_idx)
		var mid: Vector3 = (tn.position if s == 1 else get_token_slot_pos((from_idx + s - 1) % 40, player_idx)).lerp(dst, 0.5) + Vector3(0.0, 0.72, 0.0)
		tw.tween_property(tn, "position", mid, 0.085).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func(): AudioSFX.play_sfx("hop", 8))
		tw.tween_property(tn, "position", dst, 0.085).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(on_done)

func snap_token(player_idx: int, tile_idx: int) -> void:
	if player_idx >= 0 and player_idx < token_nodes.size():
		token_nodes[player_idx].position = get_token_slot_pos(tile_idx, player_idx)

func set_tile_owner_flag(tile_idx: int, owner_idx: int) -> void:
	if flag_nodes.has(tile_idx) and is_instance_valid(flag_nodes[tile_idx]):
		flag_nodes[tile_idx].queue_free()
		flag_nodes.erase(tile_idx)
	if owner_idx < 0:
		return
	# Vivid Marmalade colored pennant ribbon sticking out along outer edge of owned tile
	var fl = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = Vector3(0.95, 0.08, 0.62)
	fl.mesh = bm
	fl.material_override = _make_mat(WorldMaps.PLAYER_COLORS[owner_idx % 4], 0.25)
	var base: Vector3 = tile_positions[tile_idx]
	var rot_y: float = tile_rotations[tile_idx]
	var out_dir: Vector3 = Vector3(sin(rot_y), 0.0, cos(rot_y))
	fl.position = base + out_dir * (TILE_D * 0.5 + 0.34) + Vector3(0.0, 0.06, 0.0)
	fl.rotation.y = rot_y
	flags_root.add_child(fl)
	flag_nodes[tile_idx] = fl

func update_tile_buildings(tile_idx: int, house_count: int, quick_hotels: bool) -> void:
	if house_nodes.has(tile_idx) and is_instance_valid(house_nodes[tile_idx]):
		house_nodes[tile_idx].queue_free()
		house_nodes.erase(tile_idx)
	if house_count <= 0:
		return
	var holder = Node3D.new()
	var base: Vector3 = tile_positions[tile_idx]
	var rot_y: float = tile_rotations[tile_idx]
	var in_dir: Vector3 = Vector3(-sin(rot_y), 0.0, -cos(rot_y))
	holder.position = base + in_dir * (TILE_D * 0.36) + Vector3(0.0, 0.04, 0.0)
	holder.rotation.y = rot_y
	var hotel_lvl: int = 4 if quick_hotels else 5
	if house_count >= hotel_lvl:
		var hot = MeshInstance3D.new()
		var hm = BoxMesh.new()
		hm.size = Vector3(0.56, 0.44, 0.36)
		hot.mesh = hm
		hot.material_override = _make_mat(Color("E51C24"), 0.22, 0.1)
		hot.position.y = 0.22
		holder.add_child(hot)
	else:
		var gmat: StandardMaterial3D = _make_mat(Color("1EA44B"), 0.28)
		var start_x: float = -float(house_count - 1) * 0.14
		for h in range(house_count):
			var hs = MeshInstance3D.new()
			var bm = BoxMesh.new()
			bm.size = Vector3(0.22, 0.26, 0.22)
			hs.mesh = bm
			hs.material_override = gmat
			hs.position = Vector3(start_x + float(h) * 0.28, 0.13, 0.0)
			holder.add_child(hs)
	buildings_root.add_child(holder)
	house_nodes[tile_idx] = holder

func roll_3d_dice(skin_idx: int, d1: int, d2: int, speed_enabled: bool = false, speed_face: String = "") -> void:
	_clear_node(dice_root)
	dice_target_v1 = d1
	dice_target_v2 = d2
	use_speed_die = speed_enabled
	dice_target_speed = speed_face
	die1_node = create_die_mesh(skin_idx, d1)
	die2_node = create_die_mesh(skin_idx, d2)
	die1_node.position = Vector3(-1.1, 7.6, 1.5)
	die2_node.position = Vector3(1.1, 7.6, 1.5)
	dice_root.add_child(die1_node)
	dice_root.add_child(die2_node)
	if speed_enabled:
		speed_die_node = create_die_mesh(5, 3) # Red speed die
		speed_die_node.position = Vector3(0.0, 8.2, -0.4)
		dice_root.add_child(speed_die_node)
	else:
		speed_die_node = null
	dice_rolling = true
	dice_timer = 0.0
	set_camera_mode("overview")
	AudioSFX.play_sfx("dice", 25)

func clear_dice() -> void:
	_clear_node(dice_root)
	dice_rolling = false

func set_camera_mode(mode: String) -> void:
	cam_mode = mode
	home_pedestal.visible = (mode == "home")
	if mode == "home":
		cam_pos_target = Vector3(0.0, 7.2, 6.4)
		cam_look_target = Vector3(0.0, 5.4, 0.0)
	elif mode == "preview":
		cam_pos_target = Vector3(13.8, 12.2, 13.8)
		cam_look_target = Vector3(-1.2, 0.4, 0.0)
	elif mode == "intro":
		intro_t = 0.0
	elif mode == "overview":
		cam_pos_target = Vector3(0.0, 23.2, 6.2)
		cam_look_target = Vector3(0.0, 0.0, 0.4)

func _process(delta: float) -> void:
	anim_t += delta
	# Living diorama animations
	if ferris_wheel != null:
		ferris_wheel.rotation.z = anim_t * 0.45
	if blimp_node != null:
		var ba: float = anim_t * 0.18
		blimp_node.position = Vector3(cos(ba) * 11.5, 6.2 + sin(anim_t * 0.8) * 0.35, sin(ba) * 11.5)
		blimp_node.rotation.y = -ba + PI * 0.5
	if balloon_node != null:
		balloon_node.position.y = 4.6 + sin(anim_t * 1.1) * 0.55
		balloon_node.rotation.y = anim_t * 0.25
	if home_pedestal != null and home_pedestal.visible:
		home_pedestal.rotation.y = sin(anim_t * 0.65) * 0.38
		home_pedestal.position.y = 5.2 + sin(anim_t * 1.4) * 0.14

	# Animated highway cars
	for idx in range(highway_cars.size()):
		var car: Node3D = highway_cars[idx]
		var dir: float = 1.0 if (idx % 2 == 0) else -1.0
		car.position.z += dir * delta * 3.8
		if car.position.z > 21.0:
			car.position.z = -21.0
		elif car.position.z < -21.0:
			car.position.z = 21.0

	# Animated perimeter train
	var perim: float = (BOARD_HALF + 1.25) * 2.0
	for idx in range(train_cars.size()):
		var d: float = fmod(anim_t * 2.6 - float(idx) * 1.08 + perim * 4.0, perim * 4.0)
		var r: float = BOARD_HALF + 1.25
		var p: Vector3 = Vector3.ZERO
		var ry: float = 0.0
		if d < perim:
			p = Vector3(-r + d, -0.42, r)
			ry = PI * 0.5
		elif d < perim * 2.0:
			p = Vector3(r, -0.42, r - (d - perim))
			ry = 0.0
		elif d < perim * 3.0:
			p = Vector3(r - (d - perim * 2.0), -0.42, -r)
			ry = -PI * 0.5
		else:
			p = Vector3(-r, -0.42, -r + (d - perim * 3.0))
			ry = PI
		train_cars[idx].position = p
		train_cars[idx].rotation.y = ry

	# Drifting clouds
	for idx in range(cloud_nodes.size()):
		cloud_nodes[idx].position.z += delta * 0.35
		if cloud_nodes[idx].position.z > 14.0:
			cloud_nodes[idx].position.z = -14.0

	# 3D Dice tumble & settle animation
	if dice_rolling:
		dice_timer += delta
		var p: float = clampf(dice_timer / 0.85, 0.0, 1.0)
		var bounce: float = abs(sin(p * PI * 2.5)) * (1.0 - p) * 2.4
		var y_h: float = lerpf(7.6, 5.2, p) + bounce
		if die1_node != null:
			die1_node.position = Vector3(lerpf(-2.4, -1.05, p), y_h, lerpf(3.2, 0.8, p))
			die1_node.rotation = Vector3((1.0 - p) * 11.0, (1.0 - p) * 8.0, 0.0)
		if die2_node != null:
			die2_node.position = Vector3(lerpf(2.4, 1.05, p), y_h, lerpf(3.2, 0.8, p))
			die2_node.rotation = Vector3((1.0 - p) * -9.0, (1.0 - p) * 10.0, 0.0)
		if speed_die_node != null:
			speed_die_node.position = Vector3(0.0, y_h + 0.1, lerpf(4.0, -0.8, p))
			speed_die_node.rotation = Vector3((1.0 - p) * 12.0, (1.0 - p) * -7.0, 0.0)
		if dice_timer >= 1.05:
			dice_rolling = false
			dice_finished.emit(dice_target_v1, dice_target_v2, dice_target_speed)

	# Smooth camera controller
	if cam_mode == "intro":
		intro_t += delta * 0.42
		var ang: float = lerpf(0.6, TAU + 0.45, clampf(intro_t, 0.0, 1.0))
		var rad: float = lerpf(16.5, 9.2, clampf(intro_t, 0.0, 1.0))
		cam_pos_target = Vector3(cos(ang) * rad, lerpf(13.5, 6.2, clampf(intro_t, 0.0, 1.0)), sin(ang) * rad)
		cam_look_target = Vector3(0.0, 0.8, 0.0).lerp(tile_positions[0], clampf((intro_t - 0.65) * 3.0, 0.0, 1.0))
	elif cam_mode == "follow" and follow_target != null and is_instance_valid(follow_target):
		var fp: Vector3 = follow_target.position
		var dir_out: Vector3 = fp.normalized() if fp.length() > 0.1 else Vector3(0.0, 0.0, 1.0)
		cam_pos_target = fp + dir_out * 4.8 + Vector3(0.0, 6.8, 0.0)
		cam_look_target = fp + Vector3(0.0, 0.35, 0.0)

	cam.position = cam.position.lerp(cam_pos_target, clampf(delta * 5.2, 0.0, 1.0))
	cam_current_look = cam_current_look.lerp(cam_look_target, clampf(delta * 6.5, 0.0, 1.0))
	cam.look_at(cam_current_look, Vector3.UP)

func pick_tile_at_screen_pos(screen_pos: Vector2) -> int:
	if cam == null:
		return -1
	var ro: Vector3 = cam.project_ray_origin(screen_pos)
	var rd: Vector3 = cam.project_ray_normal(screen_pos)
	if abs(rd.y) < 0.001:
		return -1
	var t: float = -ro.y / rd.y
	if t <= 0.0:
		return -1
	var hit: Vector3 = ro + rd * t
	var best_idx: int = -1
	var best_d: float = 1.45
	for i in range(40):
		var d: float = Vector2(hit.x - tile_positions[i].x, hit.z - tile_positions[i].z).length()
		if d < best_d:
			best_d = d
			best_idx = i
	return best_idx

func project_tile_to_screen(tile_idx: int) -> Vector2:
	if cam == null or tile_idx < 0 or tile_idx >= tile_positions.size():
		return Vector2(-999.0, -999.0)
	var world_pt: Vector3 = tile_positions[tile_idx] + Vector3(0.0, 0.35, 0.0)
	if cam.is_position_behind(world_pt):
		return Vector2(-999.0, -999.0)
	return cam.unproject_position(world_pt)

func show_ready_dice(skin_idx: int) -> void:
	clear_dice()
	var d1: Node3D = create_die_mesh(skin_idx, 1)
	d1.position = Vector3(-1.15, 3.9, 1.05)
	d1.rotation_degrees = Vector3(24.0, -20.0, 14.0)
	d1.scale = Vector3(1.38, 1.38, 1.38)
	dice_root.add_child(d1)
	var d2: Node3D = create_die_mesh(skin_idx, 3)
	d2.position = Vector3(1.15, 3.9, 1.05)
	d2.rotation_degrees = Vector3(-18.0, 26.0, -12.0)
	d2.scale = Vector3(1.38, 1.38, 1.38)
	dice_root.add_child(d2)
