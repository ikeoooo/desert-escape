extends SceneTree
## シーン (.tscn) を作る道具。コードで組み立てていた部屋・HUD・プレイヤー・木箱・拾う物を、エディタで開いて直せるファイルにする。
## 使い方 (プロジェクトのルートで):
##   godot_console --headless --path . --script tools/build_scenes.gd -- parts   # room / hud / player / crate / pickup
##   godot_console --headless --path . --script tools/build_scenes.gd -- campfire # campfire.tscn (焚火。main には手で足してある)
##   godot_console --headless --path . --script tools/build_scenes.gd -- main    # main (上の 5 つを並べる。main.gd が先に直っていること)
## 一度作ったあとは、エディタで直してよい。このスクリプトを再実行すると、手で直した内容は上書きされる (見た目を直したあとは実行しない)。

const OUT := "res://scenes/"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var what: String = args[0] if args.size() > 0 else "parts"
	if what == "parts":
		_room()
		_hud()
		_player()
		_crate()
		_pickup()
	elif what == "campfire":
		_campfire()
	else:
		_main()
	quit(0)


# ---------------------------------------------------------------- 部品
func node(type: String, node_name: String, parent: Node, root: Node) -> Node:
	var n: Node = ClassDB.instantiate(type)
	n.name = node_name
	parent.add_child(n)
	n.owner = root
	return n


func save(root: Node, file: String) -> void:
	var ps := PackedScene.new()
	var err := ps.pack(root)
	if err != OK:
		push_error("pack に失敗: " + file)
		return
	err = ResourceSaver.save(ps, OUT + file)
	print("BUILD|%s|%s" % [file, "OK" if err == OK else "error %d" % err])
	root.free()


func instance_of(path: String, node_name: String, parent: Node, root: Node) -> Node:
	var inst: Node = (load(path) as PackedScene).instantiate()
	inst.name = node_name
	parent.add_child(inst)
	inst.owner = root   # 子孫には owner を付けない (付けると、元のシーンの中身まで保存してしまう)
	return inst


func full_rect(c: Control) -> void:
	c.anchor_left = 0.0
	c.anchor_top = 0.0
	c.anchor_right = 1.0
	c.anchor_bottom = 1.0
	c.offset_left = 0.0
	c.offset_top = 0.0
	c.offset_right = 0.0
	c.offset_bottom = 0.0


func center_anchor(c: Control) -> void:
	c.anchor_left = 0.5
	c.anchor_top = 0.5
	c.anchor_right = 0.5
	c.anchor_bottom = 0.5
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.grow_vertical = Control.GROW_DIRECTION_BOTH


func label(parent: Node, root: Node, node_name: String, text: String, size: int) -> Label:
	var l := node("Label", node_name, parent, root) as Label
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	return l


func box_body(parent: Node, root: Node, node_name: String, size: Vector3, pos: Vector3, color: Color) -> void:
	var body := node("StaticBody3D", node_name, parent, root) as StaticBody3D
	body.position = pos
	var cs := node("CollisionShape3D", "CollisionShape3D", body, root) as CollisionShape3D
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	var mi := node("MeshInstance3D", "Mesh", body, root) as MeshInstance3D
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material = mat
	mi.mesh = mesh


# ---------------------------------------------------------------- 各シーン
func _room() -> void:
	var root := Node3D.new()
	root.name = "Room"
	var size := 12.0
	var h := 3.0
	var t := 0.4
	var half := size * 0.5
	var long_side := size + 2.0 * t
	var off := half + t * 0.5
	box_body(root, root, "Floor", Vector3(size + 2.0, 0.2, size + 2.0), Vector3(0.0, -0.1, 0.0), Color.html("#8c8068"))
	box_body(root, root, "Wall_N", Vector3(long_side, h, t), Vector3(0.0, h * 0.5, -off), Color.html("#c9cfd6"))
	box_body(root, root, "Wall_S", Vector3(long_side, h, t), Vector3(0.0, h * 0.5, off), Color.html("#d9c9b8"))
	box_body(root, root, "Wall_E", Vector3(t, h, long_side), Vector3(off, h * 0.5, 0.0), Color.html("#b8d4c0"))
	box_body(root, root, "Wall_W", Vector3(t, h, long_side), Vector3(-off, h * 0.5, 0.0), Color.html("#cfb8d4"))
	save(root, "room.tscn")


func _hud() -> void:
	var root := CanvasLayer.new()
	root.name = "Hud"
	var items := label(root, root, "ItemsLabel", "ITEMS 0/0", 32)
	items.offset_left = 24.0
	items.offset_top = 16.0
	var cross := label(root, root, "Crosshair", "+", 32)
	center_anchor(cross)
	var prompt := label(root, root, "PromptLabel", "PRESS E", 48)
	center_anchor(prompt)
	prompt.offset_top = 120.0
	prompt.offset_bottom = 120.0
	prompt.visible = false
	var panel := node("Control", "ClearPanel", root, root) as Control
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full_rect(panel)
	panel.visible = false
	var dim := node("ColorRect", "Dim", panel, root) as ColorRect
	dim.color = Color(0.0, 0.0, 0.0, 0.5)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full_rect(dim)
	var box := node("VBoxContainer", "Box", panel, root) as VBoxContainer
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full_rect(box)
	var clear := label(box, root, "ClearLabel", "CLEAR", 96)
	clear.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var time := label(box, root, "TimeLabel", "TIME 0.0 s", 48)
	time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hint := label(box, root, "RestartHint", "PRESS R TO RESTART", 28)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	save(root, "hud.tscn")


func _player() -> void:
	var root := CharacterBody3D.new()
	root.name = "Player"
	root.set_script(load("res://scripts/player.gd"))
	root.add_to_group("player", true)
	var cs := node("CollisionShape3D", "CollisionShape3D", root, root) as CollisionShape3D
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.8
	cs.shape = shape
	cs.position = Vector3(0.0, 0.9, 0.0)
	var head := node("Node3D", "Head", root, root) as Node3D
	head.position = Vector3(0.0, 1.6, 0.0)
	var cam := node("Camera3D", "Camera3D", head, root) as Camera3D
	cam.fov = 75.0
	cam.near = 0.05
	cam.current = true
	var hand := node("Node3D", "SwordHand", cam, root) as Node3D
	hand.set_script(load("res://scripts/sword_hand.gd"))
	hand.position = Vector3(0.32, -0.30, -0.55)
	hand.rotation_degrees = Vector3(55.0, -10.0, 0.0)   # 構えた姿勢 (sword_hand.gd の rest_pitch_deg / rest_yaw_deg と同じ)
	hand.visible = false
	instance_of("res://assets/items/sword.glb", "Model", hand, root)
	save(root, "player.tscn")


func _crate() -> void:
	var root := Node3D.new()
	root.name = "Crate"
	root.set_script(load("res://scripts/crate.gd"))
	root.add_to_group("crate", true)
	var model := instance_of("res://assets/items/crate.glb", "Model", root, root) as Node3D
	# 見える部分の底面の中心が、箱の原点に来るようにずらす (以前は実行時に計算していた)
	var aabb := {}
	collect_aabb(model, Transform3D.IDENTITY, aabb)
	if aabb.has("aabb"):
		var b: AABB = aabb["aabb"] as AABB
		model.position -= Vector3(b.position.x + b.size.x * 0.5, b.position.y, b.position.z + b.size.z * 0.5)
		print("BUILD|crate model shift=%s" % str(-Vector3(b.position.x + b.size.x * 0.5, b.position.y, b.position.z + b.size.z * 0.5)))
	save(root, "crate.tscn")


func _pickup() -> void:
	var root := Node3D.new()
	root.name = "Pickup"
	root.set_script(load("res://scripts/pickup.gd"))
	root.add_to_group("pickup", true)
	node("Node3D", "Visual", root, root)   # 見た目 (GLB) は、種類ごとにゲームが入れる
	save(root, "pickup.tscn")


func _main() -> void:
	var root := Node3D.new()
	root.name = "Main"
	root.set_script(load("res://scripts/main.gd"))
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.html("#1a1f26")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.html("#ffffff")
	env.ambient_light_energy = 0.6
	var we := node("WorldEnvironment", "WorldEnvironment", root, root) as WorldEnvironment
	we.environment = env
	var sun := node("DirectionalLight3D", "Sun", root, root) as DirectionalLight3D
	sun.rotation_degrees = Vector3(-55.0, -30.0, 0.0)
	sun.light_energy = 1.0
	sun.shadow_enabled = false
	instance_of(OUT + "room.tscn", "Room", root, root)
	node("Node3D", "Crates", root, root)
	node("Node3D", "Pickups", root, root)
	node("Node3D", "Debris", root, root)
	var player := instance_of(OUT + "player.tscn", "Player", root, root)
	player.unique_name_in_owner = true
	instance_of(OUT + "hud.tscn", "Hud", root, root)
	save(root, "main.tscn")


## 衝突用の物体を除いた、見える Mesh 全体の範囲を求める (main.gd の _collect_aabb と同じ)
func collect_aabb(n: Node, parent_xf: Transform3D, result: Dictionary) -> void:
	if n is CollisionObject3D:
		return
	var xf: Transform3D = parent_xf
	var n3 := n as Node3D
	if n3 != null:
		xf = parent_xf * n3.transform
	var mi := n as MeshInstance3D
	if mi != null and mi.mesh != null:
		var box: AABB = xf * mi.mesh.get_aabb()
		if result.has("aabb"):
			result["aabb"] = (result["aabb"] as AABB).merge(box)
		else:
			result["aabb"] = box
	for c in n.get_children():
		collect_aabb(c, xf, result)


## 焚火: 本体 (GLB)・炎 (GLB)・石の輪の衝突・暖かい光・地面の光・火の粉・煙
func _campfire() -> void:
	var root := Node3D.new()
	root.name = "Campfire"
	root.set_script(load("res://scripts/campfire.gd"))
	root.add_to_group("campfire", true)
	instance_of("res://assets/items/campfire_base.glb", "Base", root, root)
	# 炎: GPUParticles3D の立体の粒 (低ポリの炎の舌)。外側 (オレンジ〜赤) と芯 (黄〜白)
	_flame_system(root, "Flame", 64, 1.1, 0.20, 0.8, 1.3, 0.085, 0.30,
		[Color(1.0, 0.68, 0.18, 0.60), Color(1.0, 0.40, 0.08, 0.60), Color(0.82, 0.14, 0.03, 0.40), Color(0.30, 0.03, 0.0, 0.0)])
	_flame_system(root, "FlameCore", 30, 0.85, 0.10, 0.6, 1.0, 0.055, 0.22,
		[Color(1.0, 0.92, 0.55, 0.75), Color(1.0, 0.72, 0.22, 0.65), Color(1.0, 0.45, 0.10, 0.4), Color(0.6, 0.12, 0.02, 0.0)])
	# 衝突: 石の輪の外側 (半径 0.55 m の円柱)
	var body := node("StaticBody3D", "Collision", root, root) as StaticBody3D
	var cs := node("CollisionShape3D", "Shape", body, root) as CollisionShape3D
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.55
	cyl.height = 0.5
	cs.shape = cyl
	cs.position = Vector3(0.0, 0.25, 0.0)
	# 暖かい光 (影なし。やわらかく、広く)
	var light := node("OmniLight3D", "Light", root, root) as OmniLight3D
	light.position = Vector3(0.0, 0.6, 0.0)
	light.light_color = Color.html("#ffa24a")
	light.light_energy = 1.6
	light.omni_range = 6.5
	light.shadow_enabled = false
	# 地面の光
	var glow := node("MeshInstance3D", "Glow", root, root) as MeshInstance3D
	var gq := QuadMesh.new()
	gq.size = Vector2(3.4, 3.4)
	glow.mesh = gq
	glow.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	glow.position = Vector3(0.0, 0.03, 0.0)
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/fire_glow.gdshader")
	glow.material_override = gm
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 火の粉: 小さな光の粒がゆっくり上る
	var embers := node("GPUParticles3D", "Embers", root, root) as GPUParticles3D
	embers.position = Vector3(0.0, 0.3, 0.0)
	embers.amount = 28
	embers.lifetime = 3.2
	embers.preprocess = 3.2
	embers.visibility_aabb = AABB(Vector3(-1.5, -0.5, -1.5), Vector3(3.0, 4.0, 3.0))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.14
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 28.0
	pm.initial_velocity_min = 0.35
	pm.initial_velocity_max = 0.9
	pm.gravity = Vector3(0.0, 0.12, 0.0)
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 1.6
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(1.0, 0.78, 0.35, 1.0), Color(1.0, 0.42, 0.1, 0.85), Color(0.35, 0.06, 0.0, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 1.0))
	sc.add_point(Vector2(1.0, 0.25))
	var sct := CurveTexture.new()
	sct.curve = sc
	pm.scale_curve = sct
	embers.process_material = pm
	var eq := QuadMesh.new()
	eq.size = Vector2(0.04, 0.04)
	var em := StandardMaterial3D.new()
	em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	em.vertex_color_use_as_albedo = true
	em.albedo_texture = _soft_dot()
	em.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	em.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	em.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	eq.material = em
	embers.draw_pass_1 = eq
	# 煙: 薄い灰色がゆっくり上って広がり、消える
	var smoke := node("GPUParticles3D", "Smoke", root, root) as GPUParticles3D
	smoke.position = Vector3(0.0, 0.7, 0.0)
	smoke.amount = 7
	smoke.lifetime = 5.0
	smoke.preprocess = 5.0
	smoke.visibility_aabb = AABB(Vector3(-2.0, -0.5, -2.0), Vector3(4.0, 5.0, 4.0))
	var sp := ParticleProcessMaterial.new()
	sp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	sp.emission_sphere_radius = 0.1
	sp.direction = Vector3(0.0, 1.0, 0.0)
	sp.spread = 14.0
	sp.initial_velocity_min = 0.18
	sp.initial_velocity_max = 0.32
	sp.gravity = Vector3(0.0, 0.04, 0.0)
	sp.scale_min = 0.8
	sp.scale_max = 1.3
	var sg := Gradient.new()
	sg.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	sg.colors = PackedColorArray([Color(0.55, 0.55, 0.58, 0.0), Color(0.55, 0.55, 0.58, 0.13), Color(0.62, 0.62, 0.65, 0.0)])
	var sgt := GradientTexture1D.new()
	sgt.gradient = sg
	sp.color_ramp = sgt
	var ss := Curve.new()
	ss.add_point(Vector2(0.0, 0.5))
	ss.add_point(Vector2(1.0, 1.7))
	var sst := CurveTexture.new()
	sst.curve = ss
	sp.scale_curve = sst
	smoke.process_material = sp
	var sq := QuadMesh.new()
	sq.size = Vector2(0.5, 0.5)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.vertex_color_use_as_albedo = true
	sm.albedo_texture = _soft_dot()
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sq.material = sm
	smoke.draw_pass_1 = sq
	save(root, "campfire.tscn")


## 丸くやわらかい点の画像 (中心が白で、外へ消える)。粒を四角でなく丸く見せる
func _soft_dot() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t


## 炎の粒の発生源: 低ポリの炎の舌 (5 角の円錐) が、根元の円盤から上り、中心へ寄りながら先が細くなって消える。立体なので、どの向きから見ても厚みがある。
func _flame_system(root: Node3D, nm: String, amount: int, life: float, ring_r: float, vmin: float, vmax: float, rad: float, hgt: float, colors: Array) -> GPUParticles3D:
	var ps := node("GPUParticles3D", nm, root, root) as GPUParticles3D
	ps.position = Vector3(0.0, 0.16, 0.0)
	ps.amount = amount
	ps.lifetime = life
	ps.preprocess = life
	ps.visibility_aabb = AABB(Vector3(-1.0, -0.3, -1.0), Vector3(2.0, 3.0, 2.0))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3(0.0, 1.0, 0.0)
	pm.emission_ring_radius = ring_r
	pm.emission_ring_inner_radius = 0.0
	pm.emission_ring_height = 0.02
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 10.0
	pm.initial_velocity_min = vmin
	pm.initial_velocity_max = vmax
	pm.gravity = Vector3(0.0, 0.6, 0.0)          # 浮力 (上へ)
	pm.radial_accel_min = -0.7                   # 中心へ寄せる (上へ行くほど細くなる)
	pm.radial_accel_max = -0.4
	pm.damping_min = 0.1
	pm.damping_max = 0.3
	pm.turbulence_enabled = true                 # ゆらゆら揺れる
	pm.turbulence_noise_strength = 0.45
	pm.turbulence_noise_scale = 1.8
	pm.particle_flag_align_y = true              # 舌の先が進む向き (上) を向く
	pm.scale_min = 0.8
	pm.scale_max = 1.3
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	g.colors = PackedColorArray(colors)
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 0.7))
	sc.add_point(Vector2(0.25, 1.0))
	sc.add_point(Vector2(1.0, 0.05))
	var sct := CurveTexture.new()
	sct.curve = sc
	pm.scale_curve = sct
	ps.process_material = pm
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = rad
	cm.height = hgt
	cm.radial_segments = 5
	cm.rings = 1
	cm.cap_top = false
	cm.cap_bottom = false
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cm.material = mat
	ps.draw_pass_1 = cm
	return ps
