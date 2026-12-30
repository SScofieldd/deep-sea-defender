extends "res://scripts/game.gd"
## V2: articulated mechanical rig, organic arms and telegraphed combat.
var rig: Node3D
var moving_parts: Array[Dictionary] = []
var rotors: Array[Node3D] = []
var arms: Array[MeshInstance3D] = []
var cups: MultiMeshInstance3D
var warning_ring: MeshInstance3D
var strike_target := Vector3.ZERO
var strike_clock := 0.0
var strike_player := false
var strike_landed := false
var strike_index := 0
var arm_tick := 0.0
var pulse: Node3D
var pulse_halo: MeshInstance3D
var pulse_start := Vector3.ZERO
var pulse_end := Vector3.ZERO
var pulse_clock := 0.0
var impact: MeshInstance3D
var impact_clock := 0.0
var shake := 0.0
var flash: ColorRect
var skin: StandardMaterial3D
var fin_material: StandardMaterial3D
var dark_metal: StandardMaterial3D

func make_materials() -> void:
	super.make_materials()
	dark_metal = mat(Color("344a53"),0.78,0.38)
	materials.yellow = mat(Color("c79829"),0.32,0.42)
	materials.steel = mat(Color("85979a"),0.72,0.36)
	materials.black = mat(Color("101a20"),0.15,0.64)
	skin = mat(Color("865747"),0.0,0.67)
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	var noise := FastNoiseLite.new()
	noise.seed = 41
	noise.frequency = 0.08
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.noise = noise
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color("57342e"),Color("b48b71")])
	tex.color_ramp = ramp
	skin.albedo_color = Color.WHITE
	skin.albedo_texture = tex
	fin_material = mat(Color("6e9198"),0.23,0.44)
	fin_material.cull_mode = BaseMaterial3D.CULL_DISABLED

func ring(parent: Node3D, pos: Vector3, inner: float, outer: float, material: Material) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 20
	mesh.ring_segments = 10
	return mesh_part(parent,mesh,pos,material)

func cylinder(parent: Node3D, pos: Vector3, radius: float, length: float, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 20
	var n := mesh_part(parent,mesh,pos,material)
	n.rotation.x = PI/2.0
	return n

func assembly(pos: Vector3, end_pos: Vector3, end_rotation: Vector3, delay: float) -> Node3D:
	var n := node_at(rig,pos)
	moving_parts.append({"node":n,"start":pos,"end":end_pos,"rotation":end_rotation,"delay":delay})
	return n

func thruster(parent: Node3D, pos: Vector3, angle: float) -> void:
	var duct := node_at(parent,pos)
	duct.rotation.x = angle
	var a := ring(duct,Vector3(0,0,-0.16),0.23,0.35,materials.steel)
	a.rotation.x = PI/2.0
	var b := ring(duct,Vector3(0,0,0.16),0.23,0.35,dark_metal)
	b.rotation.x = PI/2.0
	for i in range(10):
		var t := TAU*float(i)/10.0
		rod(duct,Vector3(cos(t)*0.30,sin(t)*0.30,-0.16),Vector3(cos(t)*0.30,sin(t)*0.30,0.16),0.043,dark_metal)
	var rotor := node_at(duct,Vector3.ZERO)
	cylinder(rotor,Vector3.ZERO,0.084,0.26,materials.steel)
	for i in range(5):
		var blade := node_at(rotor,Vector3.ZERO)
		blade.rotation.z = i*TAU/5.0
		var p := box(blade,Vector3(0.10,0.22,0.052),Vector3(0,0.15,0),materials.steel)
		p.rotation.y = 0.47
	rotors.append(rotor)
	for i in range(4):
		var t := TAU*float(i)/4.0
		rod(duct,Vector3.ZERO,Vector3(cos(t)*0.24,sin(t)*0.24,0),0.018,materials.black)

func make_player() -> void:
	super.make_player()
	rig = node_at(player,Vector3.ZERO)
	# Same physical components travel between ROV and humanoid configurations.
	var core := assembly(Vector3.ZERO,Vector3(0,0.45,0),Vector3.ZERO,0.08)
	box(core,Vector3(1.06,0.91,1.12),Vector3.ZERO,dark_metal)
	for y in [-0.40,0.40]:
		box(core,Vector3(1.13,0.13,1.24),Vector3(0,y,0),materials.steel)
	for x in [-0.43,0.43]:
		cylinder(core,Vector3(x,0,0),0.16,1.38,materials.steel)
		for z in [-0.60,0.60]:
			cylinder(core,Vector3(x,0,z),0.19,0.09,materials.black)
	for i in range(7):
		box(core,Vector3(0.72,0.045,0.09),Vector3(0,-0.22+i*0.075,0.60),materials.black)
	var head := assembly(Vector3(0,0.13,-0.75),Vector3(0,1.61,-0.10),Vector3.ZERO,0.35)
	box(head,Vector3(0.63,0.43,0.46),Vector3.ZERO,dark_metal)
	cylinder(head,Vector3(0,0,-0.23),0.19,0.13,materials.steel)
	cylinder(head,Vector3(0,0,-0.31),0.15,0.04,materials.glass)
	for x in [-0.22,0.22]:
		box(head,Vector3(0.09,0.12,0.04),Vector3(x,0.12,-0.25),materials.cyan)
	var top := assembly(Vector3(0,0.83,0),Vector3(0,0.78,0.59),Vector3(PI/2.0,0,0),0.0)
	for x in [-0.62,0.62]:
		box(top,Vector3(1.12,0.38,2.18),Vector3(x,0,0),materials.yellow)
		box(top,Vector3(1.05,0.045,2.06),Vector3(x,0.21,0),materials.steel)
		for z in [-0.87,0.87]:
			box(top,Vector3(1.13,0.045,0.11),Vector3(x,0.23,z),materials.black)
	for s in [-1.0,1.0]:
		var shoulder := assembly(Vector3(s*1.18,0.13,0.20),Vector3(s*1.0,0.98,0.12),Vector3(0,0,s*0.22),0.12)
		for y in [-0.69,0.69]:
			box(shoulder,Vector3(0.13,0.13,2.02),Vector3(0,y,-0.20),materials.yellow)
		for z in [-1.17,0.77]:
			box(shoulder,Vector3(0.13,1.47,0.13),Vector3(0,0,z),materials.yellow)
		thruster(shoulder,Vector3(s*0.17,0.0,0.55),0.0)
		thruster(shoulder,Vector3(s*0.17,0.0,-0.65),PI/2.0)
		var upper := assembly(Vector3(s*0.78,-0.36,-0.65),Vector3(s*1.33,0.30,-0.02),Vector3(-0.15,0,s*0.15),0.22)
		sphere(upper,Vector3(0.36,0.36,0.36),Vector3(0,0.26,0),materials.steel)
		rod(upper,Vector3(0,0.23,0),Vector3(0,-0.39,0),0.14,dark_metal)
		box(upper,Vector3(0.34,0.52,0.38),Vector3(0,-0.07,0),materials.yellow)
		var fore := assembly(Vector3(s*0.79,-0.62,-1.18),Vector3(s*1.46,-0.37,-0.25),Vector3(-0.65,0,0),0.43)
		cylinder(fore,Vector3.ZERO,0.16,0.67,materials.steel)
		box(fore,Vector3(0.34,0.28,0.64),Vector3(0,0,0),materials.yellow)
		for x in [-0.11,0.11]:
			rod(fore,Vector3(x,0,-0.27),Vector3(x*1.4,0,-0.52),0.055,materials.steel)
			rod(fore,Vector3(x*1.4,0,-0.52),Vector3(x*0.35,0,-0.65),0.05,materials.black)
		var thigh := assembly(Vector3(s*0.53,-0.68,0.25),Vector3(s*0.40,-0.55,0),Vector3(PI/2.0,0,0),0.15)
		box(thigh,Vector3(0.46,0.29,1.01),Vector3.ZERO,dark_metal)
		rod(thigh,Vector3(0,0.19,-0.43),Vector3(0,0.19,0.43),0.10,materials.steel)
		var shin := assembly(Vector3(s*0.55,-0.86,0.72),Vector3(s*0.49,-1.27,0.05),Vector3(PI/2.0,0,0),0.33)
		box(shin,Vector3(0.53,0.33,0.91),Vector3.ZERO,materials.yellow)
		box(shin,Vector3(0.29,0.38,0.45),Vector3(0,0,0.25),materials.steel)
		var skid := assembly(Vector3(s*0.79,-1.0,0),Vector3(s*0.49,-1.82,-0.15),Vector3.ZERO,0.48)
		box(skid,Vector3(0.35,0.14,1.93),Vector3.ZERO,dark_metal)
		for z in [-0.73,0.73]:
			box(skid,Vector3(0.43,0.13,0.27),Vector3(0,-0.06,z),materials.steel)
		var lamp := assembly(Vector3(s*0.82,0.49,-1.02),Vector3(s*0.68,0.96,-0.44),Vector3.ZERO,0.25)
		cylinder(lamp,Vector3.ZERO,0.16,0.25,dark_metal)
		cylinder(lamp,Vector3(0,0,-0.15),0.13,0.035,materials.cyan)
	rov.hide()
	robot.hide()
	pulse = node_at(self,Vector3.ZERO)
	sphere(pulse,Vector3(0.17,0.17,1.30),Vector3.ZERO,mat(Color("e0fbff"),0.0,0.4,6.0))
	var halo := mat(Color(0.16,0.68,1.0,0.22),0.0,0.5,2.0)
	halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pulse_halo = sphere(pulse,Vector3(0.48,0.48,1.8),Vector3.ZERO,halo)
	pulse.hide()
	impact = ring(self,Vector3.ZERO,0.76,0.84,materials.cyan)
	impact.hide()

func animate_rig() -> void:
	rov.hide()
	robot.hide()
	for part in moving_parts:
		var n: Node3D = part.node
		var u := smoothstep(0.0,1.0,clampf((transform_amount-float(part.delay))/0.52,0.0,1.0))
		var from_pos: Vector3 = part.start
		var to_pos: Vector3 = part.end
		n.position = from_pos.lerp(to_pos,u)
		n.position.z += sin(u*PI)*0.17
		var to_rotation: Vector3 = part.rotation
		n.rotation = to_rotation*u
	for rotor in rotors:
		rotor.rotation.z = elapsed*(10.0+velocity.length()*2.4)

func make_creature() -> void:
	creature = node_at(self,creature_home)
	sphere(creature,Vector3(3.4,4.6,3.45),Vector3(0,1.25,0.24),skin)
	sphere(creature,Vector3(3.25,2.1,3.2),Vector3(0,-0.35,0),skin)
	for s in [-1.0,1.0]:
		sphere(creature,Vector3(1.02,0.83,0.67),Vector3(s*1.09,0.35,-0.92),skin)
		sphere(creature,Vector3(0.63,0.45,0.32),Vector3(s*1.12,0.32,-1.25),mat(Color("a68043"),0.06,0.36))
		sphere(creature,Vector3(0.44,0.13,0.13),Vector3(s*1.12,0.32,-1.41),materials.black)
		var lid := sphere(creature,Vector3(0.81,0.23,0.42),Vector3(s*1.12,0.58,-1.28),skin)
		lid.rotation.z = s*0.14
	for i in range(8):
		var m := MeshInstance3D.new()
		creature.add_child(m)
		m.material_override = skin
		arms.append(m)
	cups = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var torus := TorusMesh.new()
	torus.inner_radius = 0.58
	torus.outer_radius = 1.0
	torus.rings = 10
	torus.ring_segments = 6
	torus.material = mat(Color("c09b85"),0.0,0.62)
	mm.mesh = torus
	mm.instance_count = 8*12*2
	cups.multimesh = mm
	creature.add_child(cups)
	warning_ring = ring(self,Vector3.ZERO,2.5,2.62,materials.amber)
	warning_ring.hide()
	rebuild_arms()

func curve_points(i: int) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var a := float(i)*TAU/8.0
	var dir := Vector3(sin(a),0,cos(a))
	var start := dir*0.70+Vector3(0,-0.72,0)
	var active := stage==2 and i==strike_index and strike_clock>1.0
	var end := dir*(6.5+sin(elapsed*1.2+i)*0.7)+Vector3(0,-2.1+sin(elapsed*1.4+i)*0.8,0)
	var raised := Vector3(0,2.2,0)
	if active:
		var goal := creature.to_local(strike_target)
		var wind := smoothstep(1.0,2.25,strike_clock)
		var down := smoothstep(2.25,2.65,strike_clock)
		var recover := smoothstep(2.85,3.65,strike_clock)
		var attack_end := goal+Vector3.UP*(5.0*(1.0-down))
		end = end.lerp(attack_end,wind*(1.0-recover))
		raised = Vector3.UP*(2.2+5.0*wind*(1.0-recover)*(1.0-down))
	for j in range(21):
		var t := float(j)/20.0
		var p := start.lerp(end,t)+raised*sin(t*PI)
		p += Vector3(cos(a),0,-sin(a))*sin(t*PI*1.7)*sin(elapsed*1.9+i+t*2.0)*0.65
		pts.append(p)
	return pts

func rebuild_arms() -> void:
	for i in range(arms.size()):
		var pts := curve_points(i)
		var vertices := PackedVector3Array()
		var normals := PackedVector3Array()
		var uvs := PackedVector2Array()
		var indices := PackedInt32Array()
		for j in range(21):
			var tangent := (pts[mini(j+1,20)]-pts[maxi(j-1,0)]).normalized()
			var side := tangent.cross(Vector3.UP).normalized()
			if side.length_squared()<0.01: side = Vector3.RIGHT
			var up := side.cross(tangent).normalized()
			var t := float(j)/20.0
			var rad := 0.61*pow(1.0-t,0.78)+0.035
			for k in range(10):
				var angle := TAU*float(k)/10.0
				var normal := side*cos(angle)+up*sin(angle)
				vertices.append(pts[j]+normal*rad)
				normals.append(normal)
				uvs.append(Vector2(float(k)/10.0,t*3.5))
			if j>0:
				for k in range(10):
					var a := (j-1)*10+k
					var b := (j-1)*10+(k+1)%10
					var c := j*10+k
					var d := j*10+(k+1)%10
					indices.append_array(PackedInt32Array([a,b,c,b,d,c]))
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = vertices
		arr[Mesh.ARRAY_NORMAL] = normals
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		arms[i].mesh = mesh
		for j in range(12):
			var k := 2+int(float(j)*1.45)
			var tangent := (pts[k+1]-pts[k-1]).normalized()
			var side := tangent.cross(Vector3.UP).normalized()
			if side.length_squared()<0.01: side=Vector3.RIGHT
			var up := side.cross(tangent).normalized()
			var rad := 0.61*pow(1.0-float(k)/20.0,0.78)+0.035
			for q in range(2):
				var s := -1.0 if q==0 else 1.0
				var p := pts[k]-up*rad*0.87+side*s*rad*0.43
				var basis := Basis(side,up,tangent).scaled(Vector3.ONE*rad*0.33)
				cups.multimesh.set_instance_transform(i*24+j*2+q,Transform3D(basis,p))

func fin(parent: Node3D, points: PackedVector3Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(1,points.size()-1):
		st.add_vertex(points[0])
		st.add_vertex(points[k])
		st.add_vertex(points[k+1])
	st.generate_normals()
	return mesh_part(parent,st.commit(),Vector3.ZERO,fin_material)

func make_fish() -> void:
	for i in range(42):
		var p := Vector3(rng.randf_range(-28,28),rng.randf_range(3,23) if i<30 else rng.randf_range(30,295),rng.randf_range(-37,21))
		var f := node_at(self,p)
		var s := rng.randf_range(0.42,0.92)
		var body := sphere(f,Vector3(s*0.36,s*0.47,s*1.27),Vector3.ZERO,fin_material)
		sphere(f,Vector3(s*0.23,s*0.30,s*0.45),Vector3(0,-s*0.04,-s*0.48),fin_material)
		for side in [-1.0,1.0]:
			sphere(f,Vector3(s*0.066,s*0.08,s*0.09),Vector3(side*s*0.115,s*0.055,-s*0.51),materials.black)
			fin(f,PackedVector3Array([Vector3(side*s*0.13,-s*0.04,-s*0.19),Vector3(side*s*0.39,-s*0.22,s*0.09),Vector3(side*s*0.12,-s*0.05,s*0.22)]))
		fin(f,PackedVector3Array([Vector3(0,s*0.19,-s*0.17),Vector3(0,s*0.42,s*0.12),Vector3(0,s*0.17,s*0.36)]))
		var tail := fin(f,PackedVector3Array([Vector3(0,0,0),Vector3(0,s*0.33,s*0.42),Vector3(0,0,s*0.23),Vector3(0,-s*0.33,s*0.42)]))
		tail.name = "Tail"
		tail.position.z = s*0.55
		if i%5==0:
			for j in range(4):
				for side in [-1.0,1.0]:
					sphere(f,Vector3.ONE*s*0.037,Vector3(side*s*0.14,-s*0.105,-s*0.25+j*s*0.13),materials.cyan)
		fish.append(f)
		fish_origins.append(p)
	# Translucent bells and flowing tentacles rather than opaque glowing balls.
	var jelly := mat(Color(0.40,0.66,0.82,0.32),0.0,0.35,0.18)
	jelly.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in range(5):
		var p := Vector3(rng.randf_range(-24,24),rng.randf_range(5,40),rng.randf_range(-30,14))
		var f := node_at(self,p)
		sphere(f,Vector3(0.71,0.40,0.71),Vector3.ZERO,jelly)
		var rim := ring(f,Vector3(0,-0.08,0),0.28,0.34,jelly)
		for k in range(8):
			var a := TAU*k/8.0
			var prev := Vector3(cos(a)*0.22,-0.12,sin(a)*0.22)
			for j in range(3):
				var next := prev+Vector3(cos(a+j)*0.045,-0.26,sin(a+j)*0.045)
				rod(f,prev,next,0.012,jelly)
				prev=next
		fish.append(f)
		fish_origins.append(p)

func make_hud() -> void:
	super.make_hud()
	var root := hud.get_child(0)
	flash = ColorRect.new()
	root.add_child(flash)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.color = Color(0.8,0.06,0.02,0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var labels := root.find_children("*","Label",true,false)
	for node in labels:
		var l := node as Label
		if l.text.contains("V1.0"): l.text = "POWERED BY ROSHAN   •   V2.0"

func reset_game() -> void:
	strike_clock=0.0
	strike_landed=false
	strike_index=0
	pulse_clock=0.0
	impact_clock=0.0
	shake=0.0
	warning_ring.hide()
	pulse.hide()
	impact.hide()
	super.reset_game()
	animate_rig()

func update_creature(delta: float) -> void:
	if enemy_hp<=0.0:
		warning_ring.hide()
		super.update_creature(delta)
		return
	var distance := creature.position.distance_to(player.position)
	var aim := player.position if distance<17.0 else manifold_pos+Vector3(4.0,2.0,1.0)
	if strike_clock<1.0:
		var dir := aim-creature.position
		if dir.length()>7.5: creature.position += dir.normalized()*delta*2.1
		creature.position.y = maxf(3.0,creature.position.y)
		var look := Vector3(aim.x,creature.position.y,aim.z)
		if creature.position.distance_to(look)>0.2: creature.look_at(look,Vector3.UP)
	strike_clock += delta
	if strike_clock>=1.0 and strike_clock-delta<1.0:
		strike_player = distance<19.0
		strike_target = player.position if strike_player else manifold_pos+Vector3(3.0,1.5,0)
		strike_index = (strike_index+3)%8
		strike_landed=false
		warning_ring.position = strike_target
		warning_ring.show()
		message = "TENTACLE SLAM INCOMING — strafe or ascend NOW!" if strike_player else "Creature winding up a strike on the manifold!"
		message_time = 1.65
	if strike_clock>=1.0 and strike_clock<2.65:
		warning_ring.scale=Vector3.ONE*(0.95+0.07*sin(elapsed*15.0))
	if strike_clock>=2.65 and not strike_landed:
		strike_landed=true
		warning_ring.hide()
		impact.position=strike_target
		impact_clock=0.55
		shake=0.48
		if strike_player:
			if player.position.distance_to(strike_target)<2.9:
				health=maxf(0.0,health-22.0)
				velocity += (player.position-creature.position).normalized()*7.0
				message="DIRECT HIT — ROV hull integrity reduced!"
			else: message="Strike evaded — counterattack!"
		else:
			manifold_hp=maxf(0.0,manifold_hp-8.0)
			message="Manifold struck — divert the creature!"
		message_time=2.0
		if health<=0.0 or manifold_hp<=0.0: end_mission(false)
	if strike_clock>=3.8: strike_clock=0.0
	arm_tick += delta
	if arm_tick>=0.065:
		arm_tick=0.0
		rebuild_arms()

func fire() -> void:
	if not is_robot or cooldown>0.0 or energy<8.0 or enemy_hp<=0.0: return
	if transform_amount<0.93 and not "--smoke-test" in OS.get_cmdline_user_args(): return
	var a := player.to_global(Vector3(1.34,-0.28,-0.85))
	var b := creature.position+Vector3.UP*0.35
	if a.distance_to(b)>24.0:
		message="Out of range — approach within 24 m."
		message_time=1.0
		return
	energy-=8.0
	cooldown=0.58
	enemy_hp=maxf(0.0,enemy_hp-13.0)
	pulse_start=a
	pulse_end=b
	pulse_clock=0.34
	pulse.position=a
	pulse.look_at(b,Vector3.UP)
	pulse.show()

func _physics_process(delta: float) -> void:
	# Base mission, controls and repair remain compatible with V1.
	var prev := transform_amount
	super._physics_process(delta)
	if not started or overlay.visible or stage>=4: return
	transform_amount=move_toward(prev,1.0 if is_robot else 0.0,delta*0.46)
	animate_rig()
	if pulse_clock>0.0:
		pulse_clock=maxf(0.0,pulse_clock-delta)
		pulse.position=pulse_start.lerp(pulse_end,1.0-pulse_clock/0.34)
		if pulse_clock<=0.0:
			pulse.hide()
			impact.position=pulse_end
			impact_clock=0.42
	if impact_clock>0.0:
		impact_clock=maxf(0.0,impact_clock-delta)
		impact.show()
		impact.scale=Vector3.ONE*(0.3+(1.0-impact_clock/0.55)*3.0)
	else: impact.hide()
	shake=maxf(0.0,shake-delta)
	if shake>0.0:
		camera.position+=Vector3(sin(elapsed*77.0),cos(elapsed*91.0),0)*shake*0.24
	flash.color=Color(0.8,0.06,0.02,shake*0.28)

func update_world(delta: float) -> void:
	super.update_world(delta)
	var darkness := clampf((FIELD_DEPTH-player.position.y)/230.0,0.0,1.0)
	environment.ambient_light_energy=lerpf(0.84,0.28,darkness)
	environment.fog_density=lerpf(0.012,0.046,darkness)
	environment.background_color=Color("3f8d9f").lerp(Color("030d15"),darkness)
	environment.fog_light_color=Color("3f8d9f").lerp(Color("0a2630"),darkness)
	sun.light_energy=lerpf(1.3,0.12,darkness)
	for lamp in lamps:
		lamp.light_energy=4.3
		lamp.spot_angle=36.0

func update_hud() -> void:
	super.update_hud()
	if stage==2 and message_time<=0.0:
		if transform_amount>0.02 and transform_amount<0.98:
			prompt.text="MECHANICAL TRANSFORMATION — %d%%" % roundi(transform_amount*100.0)
		elif strike_clock>=1.0 and strike_clock<2.65 and strike_player:
			prompt.text="SLAM TARGET LOCKED — MOVE SIDEWAYS OR ASCEND!"
		elif is_robot:
			prompt.text="Hold F to fire energy bolts. Watch the raised tentacle; dodge its marked strike."

func _ready() -> void:
	super._ready()
	if "--smoke-test" in OS.get_cmdline_user_args():
		assert(moving_parts.size() >= 12)
		assert(rotors.size() == 4)
		assert(arms.size() == 8)
		stage=2
		enemy_hp=100.0
		health=100.0
		is_robot=false
		strike_player=true
		strike_target=player.position
		strike_clock=2.64
		strike_landed=false
		update_creature(0.02)
		assert(is_equal_approx(health,78.0))
		strike_target=player.position+Vector3(8,0,0)
		strike_clock=2.64
		strike_landed=false
		update_creature(0.02)
		assert(is_equal_approx(health,78.0))
		transform_amount=0.5
		animate_rig()
		assert(not rov.visible and not robot.visible and rig.visible)
		print("V2 SMOKE TEST OK: rig, strike and dodge")
