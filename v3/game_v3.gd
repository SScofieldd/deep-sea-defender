extends "res://scripts/game_v2.gd"
## V3 — fictional arcade missile combat and underwater VFX.
const SHOT_COST := 20.0
const HIT_DAMAGE := 27.0
const SHOT_RANGE := 24.0
var launchers: Array[Node3D] = []
var doors: Array[Node3D] = []
var nozzles: Array[Node3D] = []
var shot: Node3D
var exhaust_core: MeshInstance3D
var exhaust_outer: MeshInstance3D
var exhaust_light: OmniLight3D
var shot_active := false
var shot_origin := Vector3.ZERO
var shot_goal := Vector3.ZERO
var shot_time := 0.0
var shot_duration := 1.0
var next_side := 0
var trail_clock := 0.0
var trail_nodes: Array[MeshInstance3D] = []
var trail_life: Array[float] = []
var trail_cursor := 0
var blast: Node3D
var blast_core: MeshInstance3D
var blast_shell: MeshInstance3D
var blast_ring: MeshInstance3D
var blast_light: OmniLight3D
var blast_life := 0.0
var blast_bubbles: Array[MeshInstance3D] = []
var blast_dirs: Array[Vector3] = []
var blast_clouds: Array[MeshInstance3D] = []
var launch_sound: AudioStreamPlayer
var blast_sound: AudioStreamPlayer
var fire_mat: StandardMaterial3D
var hot_mat: StandardMaterial3D
var bubble_mat: StandardMaterial3D
var cloud_mat: StandardMaterial3D
var shock_mat: StandardMaterial3D
var combat_label: Label
var v3_test := false
var shots_fired := 0
var shots_hit := 0

func make_materials() -> void:
	super.make_materials()
	hot_mat = mat(Color("fff1a8"),0.0,0.5,4.0)
	fire_mat = mat(Color(1.0,0.28,0.035,0.62),0.0,0.5,2.8)
	fire_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fire_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bubble_mat = mat(Color(0.59,0.86,0.92,0.27),0.0,0.16,0.09)
	bubble_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloud_mat = mat(Color(0.48,0.60,0.62,0.12),0.0,1.0,0.0)
	cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shock_mat = mat(Color(0.71,0.91,1.0,0.35),0.0,0.6,0.5)
	shock_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shock_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func make_player() -> void:
	super.make_player()
	# Armoured fictional launch pods are part of the transforming rig.
	for side in [-1.0,1.0]:
		var pod := assembly(Vector3(side*1.10,0.63,0.50),Vector3(side*1.42,1.10,-0.28),Vector3.ZERO,0.36)
		box(pod,Vector3(0.49,0.47,0.96),Vector3.ZERO,dark_metal)
		for x in [-0.23,0.23]:
			box(pod,Vector3(0.065,0.48,0.93),Vector3(x,0,0),materials.yellow)
		for y in [-0.13,0.13]:
			var face := ring(pod,Vector3(0,y,-0.49),0.085,0.13,materials.steel)
			face.rotation.x = PI/2.0
			cylinder(pod,Vector3(0,y,-0.50),0.080,0.04,materials.black)
		var door := node_at(pod,Vector3(0,0.25,-0.47))
		box(door,Vector3(0.46,0.49,0.07),Vector3(0,-0.23,0),materials.yellow)
		box(door,Vector3(0.36,0.045,0.083),Vector3(0,-0.38,0),materials.black)
		doors.append(door)
		launchers.append(pod)
		nozzles.append(node_at(pod,Vector3(0,0,-0.67)))
	shot = node_at(self,Vector3.ZERO)
	cylinder(shot,Vector3.ZERO,0.13,0.88,materials.steel)
	sphere(shot,Vector3(0.255,0.255,0.43),Vector3(0,0,-0.39),materials.yellow)
	for z in [-0.25,0.25]:
		var band := ring(shot,Vector3(0,0,z),0.115,0.148,dark_metal)
		band.rotation.x = PI/2.0
	for i in range(4):
		var wing := node_at(shot,Vector3(0,0,0.30))
		wing.rotation.z = TAU*float(i)/4.0
		box(wing,Vector3(0.045,0.22,0.32),Vector3(0,0.19,0),materials.yellow)
	exhaust_outer = sphere(shot,Vector3(0.42,0.42,1.05),Vector3(0,0,0.83),fire_mat)
	exhaust_core = sphere(shot,Vector3(0.18,0.18,0.75),Vector3(0,0,0.65),hot_mat)
	exhaust_light = OmniLight3D.new()
	shot.add_child(exhaust_light)
	exhaust_light.position = Vector3(0,0,0.65)
	exhaust_light.light_color = Color("ff9b38")
	exhaust_light.light_energy = 2.4
	exhaust_light.omni_range = 4.5
	shot.hide()
	for i in range(36):
		var b := sphere(self,Vector3.ONE,Vector3.ZERO,bubble_mat if i%3!=0 else cloud_mat)
		b.hide()
		trail_nodes.append(b)
		trail_life.append(0.0)
	blast = node_at(self,Vector3.ZERO)
	blast_core = sphere(blast,Vector3.ONE,Vector3.ZERO,hot_mat)
	blast_shell = sphere(blast,Vector3.ONE,Vector3.ZERO,fire_mat)
	blast_ring = ring(blast,Vector3.ZERO,0.88,1.0,shock_mat)
	blast_light = OmniLight3D.new()
	blast.add_child(blast_light)
	blast_light.light_color = Color("ffac52")
	blast_light.omni_range = 13.0
	blast_light.light_energy = 0.0
	for i in range(14):
		var angle := float(i)*2.399963
		var dir := Vector3(cos(angle),sin(float(i)*1.7)*0.75,sin(angle)).normalized()
		blast_dirs.append(dir)
		blast_bubbles.append(sphere(blast,Vector3.ONE,Vector3.ZERO,bubble_mat))
		if i%2==0:
			blast_clouds.append(sphere(blast,Vector3.ONE,Vector3.ZERO,cloud_mat))
	blast.hide()

func make_audio() -> void:
	super.make_audio()
	launch_sound = AudioStreamPlayer.new()
	launch_sound.stream = make_effect_sound(false)
	add_child(launch_sound)
	blast_sound = AudioStreamPlayer.new()
	blast_sound.stream = make_effect_sound(true)
	add_child(blast_sound)

func make_effect_sound(explosion: bool) -> AudioStreamWAV:
	var rate := 22050
	var seconds := 1.15 if explosion else 0.52
	var count := int(rate*seconds)
	var data := PackedByteArray()
	data.resize(count*2)
	var random := RandomNumberGenerator.new()
	random.seed = 3901 if explosion else 883
	var filtered := 0.0
	for i in range(count):
		var t := float(i)/float(rate)
		filtered = lerpf(filtered,random.randf_range(-1.0,1.0),0.06 if explosion else 0.19)
		var fade := exp(-t*(5.6 if explosion else 7.0))
		var ramp := minf(1.0,t*120.0)
		var tone := sin(TAU*(49.0*t+8.0*sin(t*5.0))) if explosion else sin(TAU*(114.0*t-36.0*t*t))
		var sample := clampf((filtered*1.35+tone*0.31)*fade*ramp,-0.95,0.95)
		data.encode_s16(i*2,int(sample*32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	return stream

func sfx(s: AudioStreamPlayer) -> void:
	if is_instance_valid(s) and audio.volume_db>-50.0:
		s.volume_db = -10.0
		s.play()

func make_hud() -> void:
	super.make_hud()
	var root := hud.get_child(0) as Control
	for node in root.find_children("*","Label",true,false):
		var l := node as Label
		if l.text.contains("V2.0"): l.text = "POWERED BY ROSHAN   •   V3.0"
		if l.text.contains("F pulse"): l.text = l.text.replace("F pulse","F missile")
	combat_label = label_ui(target_text.get_parent() as Control,"MISSILE SYSTEM: STOWED",13,Color("ffc47a"))

func animate_rig() -> void:
	super.animate_rig()
	for i in range(doors.size()):
		var open_amount := smoothstep(0.71,1.0,transform_amount)
		doors[i].rotation.x = -open_amount*1.7
		if shot_active and i==1-next_side:
			launchers[i].position.z += sin(clampf(shot_time*7.0,0.0,1.0)*PI)*0.14

func reset_game() -> void:
	shot_active=false
	shot_time=0.0
	blast_life=0.0
	trail_clock=0.0
	trail_cursor=0
	next_side=0
	shots_fired=0
	shots_hit=0
	shot.hide()
	blast.hide()
	for i in range(trail_nodes.size()):
		trail_nodes[i].hide()
		trail_life[i]=0.0
	super.reset_game()
	overlay_body.text = "MISSION 01 — Defend the manifold at 320 m. Transform with T, wait for the mechanical launch pods to open and hold F to launch fictional missiles. Evade the creature's tentacle strikes. Return to ROV mode to repair the four components.\n\nV3: missile combat, underwater blast effects and impact audio."

func fire() -> void:
	# Keep inherited regression tests for the original pulse implementation.
	if "--smoke-test" in OS.get_cmdline_user_args() and not v3_test:
		super.fire()
		return
	if not is_robot or transform_amount<0.94 or cooldown>0.0 or shot_active or enemy_hp<=0.0: return
	if energy<SHOT_COST:
		message="Missile system charging — evade while energy recovers."
		message_time=0.8
		return
	if player.position.distance_to(creature.position)>SHOT_RANGE:
		message="Creature outside missile range — approach within 24 m."
		message_time=0.8
		return
	shot_origin = nozzles[next_side].global_position
	shot_goal = creature.position+Vector3.UP*0.65
	shot_duration = clampf(shot_origin.distance_to(shot_goal)/22.0,0.35,1.15)
	shot_time = 0.0
	shot_active=true
	energy-=SHOT_COST
	cooldown=1.05
	shots_fired+=1
	next_side=1-next_side
	trail_clock=0.0
	shot.position=shot_origin
	if shot_origin.distance_to(shot_goal)>0.05: shot.look_at(shot_goal,Vector3.UP)
	shot.show()
	sfx(launch_sound)

func emit_trail() -> void:
	var index := trail_cursor%trail_nodes.size()
	trail_cursor+=1
	var b := trail_nodes[index]
	b.position=shot.to_global(Vector3(0,0,0.96))
	b.scale=Vector3.ONE*0.18
	b.show()
	trail_life[index]=1.15

func tick_missile(delta: float) -> void:
	if not shot_active: return
	shot_time+=delta
	var t := clampf(shot_time/shot_duration,0.0,1.0)
	var next := shot_origin.lerp(shot_goal,t)+Vector3.UP*sin(PI*t)*0.65
	var travel := next-shot.position
	if travel.length()>0.0001 and absf(travel.normalized().dot(Vector3.UP))<0.999:
		shot.look_at(next,Vector3.UP)
	shot.position=next
	exhaust_outer.scale=Vector3(0.38,0.38,0.95+sin(shot_time*38.0)*0.18)
	exhaust_core.scale=Vector3(0.18,0.18,0.72+sin(shot_time*49.0)*0.10)
	exhaust_light.light_energy=2.2+sin(shot_time*43.0)*0.7
	trail_clock+=delta
	if trail_clock>=0.045:
		trail_clock=0.0
		emit_trail()
	if t>=1.0:
		shot_active=false
		shot.hide()
		begin_blast(shot_goal)
		# Gameplay-only proximity check; damage is applied on arrival, never at launch.
		if enemy_hp>0.0 and shot_goal.distance_to(creature.position+Vector3.UP*0.65)<3.0:
			enemy_hp=maxf(0.0,enemy_hp-HIT_DAMAGE)
			shots_hit+=1
			message="MISSILE HIT — creature integrity %d%%" % roundi(enemy_hp)
		else:
			message="Missile missed — creature moved."
		message_time=1.4

func begin_blast(where: Vector3) -> void:
	blast.position=where
	blast_life=1.25
	blast.show()
	blast_light.light_energy=6.0
	blast_core.scale=Vector3.ONE*0.3
	blast_shell.scale=Vector3.ONE*0.5
	blast_ring.scale=Vector3.ONE*0.3
	sfx(blast_sound)

func tick_effects(delta: float) -> void:
	for i in range(trail_nodes.size()):
		if trail_life[i]<=0.0: continue
		trail_life[i]=maxf(0.0,trail_life[i]-delta)
		var b := trail_nodes[i]
		b.position.y+=delta*0.8
		b.scale=Vector3.ONE*(0.18+(1.15-trail_life[i])*0.42)*minf(1.0,trail_life[i]*5.0)
		b.visible=trail_life[i]>0.0
	if blast_life<=0.0: return
	blast_life=maxf(0.0,blast_life-delta)
	var age := 1.25-blast_life
	var flash_fade := maxf(0.0,1.0-age/0.25)
	blast_core.visible=flash_fade>0.0
	blast_shell.visible=age<0.46
	blast_core.scale=Vector3.ONE*(0.35+age*11.0)*maxf(0.01,flash_fade)
	blast_shell.scale=Vector3.ONE*(0.7+age*8.0)*maxf(0.01,1.0-age/0.46)
	blast_ring.visible=age<0.65
	blast_ring.scale=Vector3.ONE*(0.35+age*7.5)
	blast_light.light_energy=6.0*flash_fade
	for i in range(blast_bubbles.size()):
		var b := blast_bubbles[i]
		b.position=blast_dirs[i]*(0.25+age*2.9)+Vector3.UP*age*0.8
		b.scale=Vector3.ONE*(0.22+age*0.48)*minf(1.0,blast_life*4.0)
	for i in range(blast_clouds.size()):
		var cloud := blast_clouds[i]
		cloud.position=blast_dirs[i*2]*(0.30+age*1.9)+Vector3.UP*age*0.35
		cloud.scale=Vector3.ONE*(0.55+age*1.9)*minf(1.0,blast_life*3.0)
	if blast_life<=0.0: blast.hide()

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not started or overlay.visible or stage>=4: return
	tick_missile(delta)
	tick_effects(delta)
	if blast_life>0.92:
		var strength := clampf(1.0-player.position.distance_to(blast.position)/30.0,0.0,1.0)
		camera.position+=Vector3(sin(elapsed*86.0),cos(elapsed*71.0),0)*strength*(blast_life-0.92)*0.6
	# V1's inherited mission message is corrected for V3.
	if message.contains("hold F within"): message="MNF-01 under attack. Transform with T, hold F to launch missiles within 24 m."

func update_hud() -> void:
	super.update_hud()
	if not is_instance_valid(combat_label): return
	var state := "STOWED"
	if is_robot:
		if transform_amount<0.94: state="DEPLOYING"
		elif shot_active: state="MISSILE IN FLIGHT"
		elif energy<SHOT_COST: state="CHARGING"
		elif cooldown>0.0: state="RELOADING"
		else: state="READY"
	combat_label.text="MISSILES: %s  |  HITS %d/%d" % [state,shots_hit,shots_fired]
	if stage==2:
		target_text.text="CREATURE %d m  |  MISSILE RANGE 24 m" % roundi(player.position.distance_to(creature.position))
		if message_time<=0.0:
			if strike_player and strike_clock>=1.0 and strike_clock<2.65:
				prompt.text="SLAM INCOMING — Q/E strafe or SPACE ascend!"
			elif not is_robot: prompt.text="T: transform and deploy launch pods. Dodge tentacle strikes."
			elif transform_amount<0.94: prompt.text="MECHANICAL TRANSFORMATION — %d%%" % roundi(transform_amount*100.0)
			else: prompt.text="Hold F: missiles. Energy cost 20%. Watch the raised tentacle."

func end_mission(success: bool) -> void:
	super.end_mission(success)
	shot_active=false
	shot.hide()
	blast.hide()
	if not success:
		overlay_body.text="ROV or manifold integrity reached zero. Dodge tentacle strikes, use missiles and draw the creature away from MNF-01."

func _ready() -> void:
	super._ready()
	if "--smoke-test" in OS.get_cmdline_user_args():
		v3_test=true
		stage=2
		player.position=Vector3(0,8,0)
		player.rotation=Vector3.ZERO
		creature.position=Vector3(0,8,-8)
		enemy_hp=100.0
		energy=100.0
		cooldown=0.0
		is_robot=true
		transform_amount=1.0
		animate_rig()
		assert(launchers.size()==2)
		assert(doors.size()==2)
		fire()
		assert(shot_active and shot.visible)
		assert(is_equal_approx(enemy_hp,100.0))
		assert(is_equal_approx(energy,80.0))
		for i in range(120):
			tick_missile(1.0/60.0)
			tick_effects(1.0/60.0)
			if not shot_active: break
		assert(not shot_active and not shot.visible)
		assert(is_equal_approx(enemy_hp,73.0))
		assert(blast.visible and shots_hit==1)
		cooldown=0.0
		fire()
		assert(shot_active)
		creature.position+=Vector3(9,0,0)
		for i in range(120):
			tick_missile(1.0/60.0)
			if not shot_active: break
		assert(is_equal_approx(enemy_hp,73.0) and shots_hit==1 and shots_fired==2)
		print("V3 SMOKE TEST OK: missile flight, hit, miss, energy and blast")
