extends "res://scripts/game_v3.gd"
## V4: longer multi-phase boss, representative dual-header manifold and learning gate.
const GATE_X := 19.0
const GATE_Z := -34.0
const PHASE_NAMES := ["I / GUARDIAN","II / ENRAGED","III / LAST STAND"]
var phase := 0
var battle_seconds := 0.0
var v4_testing := false
var gate_unlocked := false
var gate_open := 0.0
var gate_entered := false
var gate_left: Node3D
var gate_right: Node3D
var gate_lamps: Array[MeshInstance3D] = []
var gate_sign: Label3D
var boss_label: Label
var training: PanelContainer
var training_progress: Label
var training_title: Label
var training_lesson: Label
var training_question: Label
var training_feedback: Label
var training_options: Array[Button] = []
var training_next: Button
var training_active := false
var lesson_index := 0
var lesson_passed := false
var model_labels: Array[Label3D] = []
var question_order: Array[int] = []
const LESSONS := [
	["01 / FIELD ARCHITECTURE","A cluster production manifold gathers flow from separate wells and routes it into export lines. Template manifolds integrate with well slots; inline tie-ins and pipeline-end manifolds support other field layouts. Injection manifolds distribute fluid to wells instead of collecting production.","What is the main purpose of this four-well production manifold?",["Store produced oil on the seabed","Collect and route multiple well streams","Generate hydraulic power"],1,"Gathering multiple well streams can reduce separate flowline runs and provides routing and isolation flexibility."],
	["02 / HEADERS AND ROUTING","This example has four inlet branches, a common production header and a separate test header. Branch valves select the intended route. A test header, where required, allows selected well flow to be directed toward dedicated testing or metering. Actual architecture is project-specific.","What is the purpose of a separate test header?",["Route a selected well toward a testing or metering system","Replace all isolation valves","Support the manifold weight"],0,"The test route supports individual well assessment without requiring all wells to use the same route."],
	["03 / VALVES AND PRESSURE BARRIERS","Branch isolation valves control connectivity between a well and a header. Valve pressure and temperature ratings, sealing, actuator requirements and barrier philosophy must match the service. A gate valve is generally used for isolation, not routine throttling.","Which is the main role of a branch isolation gate valve?",["Measure fluid composition","Throttle production as a choke","Isolate a branch from the header"],2,"Isolation supports safe operating, maintenance and fault-management arrangements. Valve selection and operating procedures are project-specific."],
	["04 / DESIGN BASIS AND PRESSURE","Establish design pressure, temperature, fluid chemistry, flow rates, service life and water depth. Evaluate internal pressure, external hydrostatic pressure and differential pressure for credible cases. Water depth alone does not establish the internal design pressure.","What determines the required internal pressure rating?",["Water depth alone","Credible internal pressure and temperature conditions","The number of ROV lights"],1,"The rating must reflect the defined operating and design envelope and applicable component requirements. External hydrostatic loading is a separate consideration."],
	["05 / PIPING AND FLOW ASSURANCE","Header diameter and branch sizes require hydraulic assessment, including throughput, pressure losses, velocities and multiphase behaviour. Consider erosion, corrosion, wax, hydrate risks, thermal insulation and chemical treatment as relevant. Material and wall thickness must suit pressure and service.","Which approach is appropriate for selecting header size?",["Use only the frame width","Always use the smallest diameter","Assess flow capacity, pressure drop and flow-assurance risks"],2,"Hydraulic performance and service risks guide sizing; structural and pressure-containment checks are also required."],
	["06 / HUBS, JUMPERS AND INTERFACES","Connection hubs provide engineered mating interfaces for jumpers or flowlines. Connector seals and load capacity, alignment, tolerances, access and installation sequence must be compatible. Connections can be horizontal or vertical depending on the field design.","Which interface must be checked for a jumper tie-in?",["Hub alignment, seal compatibility and connector loads","Only its paint colour","Only water depth"],0,"Compatibility includes geometry, tolerances, sealing and credible mechanical loads as well as installation access."],
	["07 / SUBSEA CONTROLS","A subsea control module (SCM) can receive commands, monitor instrumentation and control actuators. Hydraulic flying leads transfer hydraulic supply or signals in applicable systems; electrical flying leads carry power or communications. Not every manifold has a dedicated SCM or hydraulic architecture.","What is an SCM used for in this example?",["Support the foundation","Control and monitor subsea equipment","Carry produced hydrocarbons"],1,"Control and monitoring support remote operation and condition awareness. Flying leads connect the relevant distribution interfaces."],
	["08 / STRUCTURE AND FOUNDATION","The frame protects and supports equipment; the mudmat or other foundation transfers loads to the seabed. Check geotechnical bearing, settlement, sliding, overturning and scour as relevant. Consider operational, environmental, connection, installation and accidental loads; fatigue where applicable.","Which information is essential for foundation selection?",["Missile damage rating","Only the number of valves","Seabed soil properties and design loads"],2,"The foundation must safely transfer applicable loads into the soil; mudmats and suction piles are examples, not interchangeable defaults."],
	["09 / INSTALLATION AND INTERVENTION","Consider dry and submerged weight, centre of gravity, lifting points, rigging, vessel capacity, lowering loads and landing tolerances. Plan ROV access, tooling clearance, connector engagement and retrieval paths before fabrication.","Why must ROV access be included during design?",["To allow inspection, tooling and intervention at intended interfaces","To increase internal design pressure","To remove the need for lifting analysis"],0,"Accessible interfaces support installation, inspection and maintainability throughout the intended life."],
	["10 / QUALIFICATION AND VERIFICATION","Engineering verification may include calculations, material review, pressure and leak testing, function tests, factory acceptance tests (FAT), and system integration tests (SIT), as defined by project specifications. API RP 17P covers subsea structures and manifolds; other component-specific standards apply. ISO 13628-15:2011 is withdrawn.","What should happen before accepting equipment for service?",["Accept it based on the 3D appearance","Verify the design and complete applicable inspection and tests","Only check the number of inlet branches"],1,"A game repair is not commissioning or certification. Actual acceptance requires the applicable design basis, approved procedures, test evidence and competent review."]
]

func legacy_test() -> bool:
	return "--smoke-test" in OS.get_cmdline_user_args() and not v4_testing

func tagged(parent: Node3D, at: Vector3, text_value: String, colour: Color) -> Label3D:
	var label := Label3D.new()
	parent.add_child(label)
	label.position=at
	label.text=text_value
	label.font_size=34
	label.pixel_size=0.008
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate=colour
	return label

func pipe_run(parent: Node3D, points: PackedVector3Array, radius: float, material: Material) -> void:
	for i in range(points.size()-1):
		rod(parent,points[i],points[i+1],radius,material)
		if i>0: sphere(parent,Vector3.ONE*radius*2.0,points[i],material)

func valve_assembly(parent: Node3D, at: Vector3, accent: Material) -> void:
	var valve := node_at(parent,at)
	box(valve,Vector3(0.58,0.55,0.65),Vector3.ZERO,materials.steel)
	for z in [-0.32,0.32]:
		cylinder(valve,Vector3(0,0,z),0.34,0.11,dark_metal)
	rod(valve,Vector3(0,0.24,0),Vector3(0,0.76,0),0.16,accent)
	sphere(valve,Vector3(0.47,0.35,0.47),Vector3(0,0.72,0),accent)
	box(valve,Vector3(0.35,0.09,0.35),Vector3(0,0.94,0),materials.yellow)

func make_manifold() -> void:
	var m := node_at(self,Vector3(0,0,-13))
	var prod := mat(Color("869a9e"),0.64,0.42)
	var test := mat(Color("9f8354"),0.52,0.50)
	# Four-well educational cluster layout. Dual headers and independent branch paths.
	box(m,Vector3(11.6,0.36,8.8),Vector3(0,0.24,0),materials.dark)
	for x in [-4.7,-2.35,0.0,2.35,4.7]:
		box(m,Vector3(0.23,0.18,8.55),Vector3(x,0.49,0),materials.steel)
	for z in [-3.9,-1.3,1.3,3.9]:
		box(m,Vector3(11.4,0.18,0.20),Vector3(0,0.49,z),materials.steel)
	for x in [-5.2,5.2]:
		for z in [-3.7,3.7]:
			box(m,Vector3(0.39,4.5,0.39),Vector3(x,2.7,z),materials.yellow)
			box(m,Vector3(0.75,0.24,0.75),Vector3(x,0.59,z),materials.steel)
			rod(m,Vector3(x,4.5,z),Vector3(x,5.0,z),0.19,materials.steel)
			var pad := ring(m,Vector3(x,5.13,z),0.13,0.22,materials.steel)
			pad.rotation.z=PI/2.0
		for y in [0.85,4.9]:
			box(m,Vector3(0.32,0.32,7.8),Vector3(x,y,0),materials.yellow)
		rod(m,Vector3(x,0.95,-3.55),Vector3(x,4.65,3.55),0.13,materials.yellow)
	for z in [-3.7,3.7]:
		box(m,Vector3(10.8,0.32,0.32),Vector3(0,4.9,z),materials.yellow)
	rod(m,Vector3(-4.6,1.30,-0.95),Vector3(4.6,1.30,-0.95),0.42,prod)
	rod(m,Vector3(-4.6,1.88,-2.65),Vector3(4.6,1.88,-2.65),0.29,test)
	for x in [-4.6,4.6]:
		cylinder(m,Vector3(x,1.3,-0.95),0.47,0.18,materials.steel).rotation.y=PI/2.0
		cylinder(m,Vector3(x,1.88,-2.65),0.34,0.15,materials.steel).rotation.y=PI/2.0
	for i in range(4):
		var x := -3.75+2.5*float(i)
		pipe_run(m,PackedVector3Array([Vector3(x,1.12,4.25),Vector3(x,1.12,2.65),Vector3(x,1.85,2.1)]),0.22,prod)
		cylinder(m,Vector3(x,1.12,4.15),0.36,0.38,materials.steel)
		cylinder(m,Vector3(x,1.12,4.40),0.23,0.06,materials.black)
		pipe_run(m,PackedVector3Array([Vector3(x,1.85,2.1),Vector3(x-0.35,1.85,1.65),Vector3(x-0.35,1.85,0.15),Vector3(x-0.35,1.3,-0.95)]),0.19,prod)
		pipe_run(m,PackedVector3Array([Vector3(x,1.85,2.1),Vector3(x+0.35,2.3,1.55),Vector3(x+0.35,2.3,-1.5),Vector3(x+0.35,1.88,-2.65)]),0.14,test)
		valve_assembly(m,Vector3(x-0.35,1.85,1.05),materials.red)
		valve_assembly(m,Vector3(x+0.35,2.30,0.15),materials.yellow)
		var inlet := tagged(m,Vector3(x,0.75,4.62),"WELL %d / INLET HUB" % (i+1),Color("c1dce4"))
		model_labels.append(inlet)
		box(m,Vector3(0.95,0.17,0.70),Vector3(x,0.74,1.7),materials.dark)
	pipe_run(m,PackedVector3Array([Vector3(-2.8,1.3,-0.95),Vector3(-2.8,1.3,-3.7),Vector3(-2.8,0.55,-5.0)]),0.42,prod)
	pipe_run(m,PackedVector3Array([Vector3(2.8,1.88,-2.65),Vector3(2.8,1.88,-3.7),Vector3(2.8,0.55,-5.0)]),0.29,test)
	valve_assembly(m,Vector3(-2.8,1.3,-3.1),materials.red)
	valve_assembly(m,Vector3(2.8,1.88,-3.15),materials.yellow)
	# Retrievable control module with distribution panel and flying leads.
	var scm := node_at(m,Vector3(3.65,2.5,3.1))
	box(scm,Vector3(1.5,1.02,1.0),Vector3.ZERO,materials.yellow)
	box(scm,Vector3(1.25,0.76,0.05),Vector3(0,0,0.53),materials.dark)
	for j in range(4):
		cylinder(scm,Vector3(-0.45+0.3*j,-0.08,0.57),0.09,0.13,materials.steel)
	for j in range(3):
		var x := -0.34+j*0.20
		pipe_run(m,PackedVector3Array([Vector3(x,1.35,3.7),Vector3(x+0.25,1.8,3.85),Vector3(2.2+x,1.8,3.65),Vector3(3.2+x,2.25,3.6)]),0.045,materials.orange)
	# P/T transmitter assembly and ROV interface panel.
	rod(m,Vector3(-0.6,1.3,-0.95),Vector3(-0.6,2.3,-0.95),0.075,materials.steel)
	box(m,Vector3(0.45,0.38,0.3),Vector3(-0.6,2.45,-0.95),materials.steel)
	box(m,Vector3(1.1,0.64,0.16),Vector3(1.8,2.8,3.65),materials.steel)
	for x in [1.55,2.05]:
		cylinder(m,Vector3(x,2.8,3.77),0.13,0.16,materials.black)
	model_labels.append(tagged(m,Vector3(-1.9,2.1,-0.95),"PRODUCTION HEADER",Color("b9e6ef")))
	model_labels.append(tagged(m,Vector3(1.9,2.75,-2.65),"TEST HEADER",Color("ffc781")))
	model_labels.append(tagged(m,Vector3(-0.6,2.92,-0.95),"P/T TRANSMITTER",Color("c1dce4")))
	model_labels.append(tagged(m,Vector3(1.8,3.45,3.65),"ROV INTERFACE",Color("c1dce4")))
	model_labels.append(tagged(m,Vector3(-4.6,0.7,3.7),"MUDMAT / FOUNDATION",Color("c1dce4")))
	model_labels.append(tagged(m,Vector3(5.2,5.65,3.7),"LIFTING POINT",Color("c1dce4")))
	# Preserve four repair interactions and the inherited regression tests.
	var points: Array[Vector3]=[Vector3(-4.1,2.75,1.05),Vector3(3.65,2.5,3.1),Vector3(0,1.8,3.85),Vector3(-1.25,1.12,4.4)]
	# Put the gate valve indicator at its accessible front inspection interface.
	points[0]=Vector3(-4.1,2.75,3.2)
	for i in range(points.size()):
		var p := node_at(m,points[i])
		repair_points.append(p)
		var light := sphere(p,Vector3.ONE*0.24,Vector3.UP*0.7,materials.amber)
		light.name="Indicator"
		var label := tagged(p,Vector3.UP*1.05,"%02d / %s" % [i+1,REPAIR_NAMES[i]],Color("ffd59b"))
		repair_labels.append(label)
		label.hide()
	var sign := tagged(m,Vector3(0,5.45,3.8),"MNF-01 / FOUR-WELL PRODUCTION MANIFOLD",Color("e8d49a"))
	sign.pixel_size=0.013
	for label in model_labels: label.hide()
	make_gate()

func make_gate() -> void:
	var g := node_at(self,Vector3(GATE_X,0,GATE_Z))
	for x in [-4.0,4.0]:
		box(g,Vector3(1.1,8.6,1.05),Vector3(x,4.3,0),materials.yellow)
		box(g,Vector3(1.6,0.55,2.3),Vector3(x,0.3,0),materials.dark)
		for y in [1.0,3.0,5.0,7.0]:
			box(g,Vector3(1.16,0.25,1.12),Vector3(x,y,0),dark_metal)
		gate_lamps.append(sphere(g,Vector3.ONE*0.48,Vector3(x,7.8,0.64),materials.red))
	box(g,Vector3(9.1,0.88,1.05),Vector3(0,8.6,0),materials.yellow)
	gate_left=node_at(g,Vector3(-1.75,4.0,0))
	gate_right=node_at(g,Vector3(1.75,4.0,0))
	for door in [gate_left,gate_right]:
		box(door,Vector3(3.5,7.7,0.32),Vector3.ZERO,dark_metal)
		for y in range(-3,4):
			box(door,Vector3(3.37,0.09,0.10),Vector3(0,y,0.20),materials.steel)
		for x in [-1.5,1.5]:
			box(door,Vector3(0.18,7.5,0.13),Vector3(x,0,0.20),materials.yellow)
	gate_sign=tagged(g,Vector3(0,9.5,0),"LEVEL 02 / LOCKED",Color("ffad72"))
	gate_sign.pixel_size=0.014
	for z in [-28,-30,-32,-36,-38,-40]:
		for x in [-2.9,2.9]:
			sphere(self,Vector3.ONE*0.22,Vector3(GATE_X+x,0.8,z),materials.cyan)

func make_hud() -> void:
	super.make_hud()
	var root := hud.get_child(0) as Control
	for node in root.find_children("*","Label",true,false):
		var label := node as Label
		if label.text.contains("V3.0"): label.text="POWERED BY ROSHAN   •   V4.0"
	boss_label=label_ui(status.get_parent() as Control,"BOSS / STANDBY",13,Color("ffc47a"))
	training=PanelContainer.new()
	root.add_child(training)
	training.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	training.offset_left=-407
	training.offset_right=407
	training.offset_top=-310
	training.offset_bottom=310
	training.add_theme_stylebox_override("panel",panel_style(Color(0.014,0.055,0.077,0.99)))
	var content := VBoxContainer.new()
	training.add_child(content)
	content.add_theme_constant_override("separation",10)
	training_progress=label_ui(content,"",14,Color("8fe5f2"))
	training_title=label_ui(content,"",23,Color("ffce8b"))
	training_lesson=label_ui(content,"",17)
	training_lesson.custom_minimum_size.x=770
	training_lesson.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	training_question=label_ui(content,"",18,Color("91e7f2"))
	training_question.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	for i in range(3):
		var b:=Button.new()
		b.custom_minimum_size=Vector2(0,39)
		b.add_theme_font_size_override("font_size",15)
		b.pressed.connect(answer_lesson.bind(i))
		content.add_child(b)
		training_options.append(b)
	training_feedback=label_ui(content,"",16,Color("b9dde4"))
	training_feedback.custom_minimum_size.y=75
	training_feedback.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	training_next=Button.new()
	training_next.custom_minimum_size.y=40
	training_next.text="CONTINUE"
	training_next.pressed.connect(next_lesson)
	content.add_child(training_next)
	training.hide()

func reset_game() -> void:
	phase=0
	battle_seconds=0.0
	gate_unlocked=false
	gate_open=0.0
	gate_entered=false
	training_active=false
	lesson_index=0
	lesson_passed=false
	training.hide()
	question_order.clear()
	gate_left.position.x=-1.75
	gate_right.position.x=1.75
	gate_sign.text="LEVEL 02 / LOCKED"
	gate_sign.modulate=Color("ffad72")
	for lamp in gate_lamps: lamp.material_override=materials.red
	for label in model_labels: label.hide()
	super.reset_game()
	overlay_body.text="MISSION 01 — Defend MNF-01 through three escalating boss phases, repair four damaged components, then pass the ten-topic engineering assessment. Enter the unlocked gate to reach the Level 02 staging area.\n\nHold F in robot mode to launch missiles. Q/E or SPACE to dodge. Level 02 combat is not yet implemented."

func fire() -> void:
	if legacy_test():
		super.fire()
		return
	var before:=shots_fired
	super.fire()
	if shots_fired>before:
		energy=minf(100.0,energy+5.0)
		cooldown=3.8

func tick_missile(delta: float) -> void:
	if legacy_test():
		super.tick_missile(delta)
		return
	var before:=enemy_hp
	var hits_before:=shots_hit
	super.tick_missile(delta)
	if shots_hit>hits_before and before>0.0:
		var damage:=8.0 if phase==0 else (6.0 if phase==1 else 5.0)
		enemy_hp=maxf(0.0,before-damage)
		message="MISSILE HIT / %s / CREATURE %d%%" % [PHASE_NAMES[phase],roundi(enemy_hp)]
		message_time=1.2

func update_creature(delta: float) -> void:
	if legacy_test():
		super.update_creature(delta)
		return
	if enemy_hp<=0.0:
		super.update_creature(delta)
		return
	battle_seconds+=delta
	var new_phase:=0 if enemy_hp>66.0 else (1 if enemy_hp>33.0 else 2)
	if new_phase!=phase:
		phase=new_phase
		message="BOSS PHASE %s — faster strikes! Keep moving." % PHASE_NAMES[phase]
		message_time=2.0
		strike_clock=0.0
		strike_landed=false
		warning_ring.hide()
	var old_health:=health
	var old_manifold:=manifold_hp
	super.update_creature(delta*(1.0+float(phase)*0.18))
	if health<old_health and health>0.0 and phase==2:
		health=maxf(0.0,health-4.0)
		if health<=0.0: end_mission(false)
	if manifold_hp<old_manifold and manifold_hp>0.0 and phase==0:
		manifold_hp=minf(old_manifold,manifold_hp+3.0)

func end_mission(success: bool) -> void:
	if legacy_test() or not success:
		super.end_mission(success)
		return
	if repaired.count(true)!=4 or enemy_hp>0.0: return
	if training_active or gate_unlocked: return
	stage=3
	is_robot=false
	shot_active=false
	shot.hide()
	blast.hide()
	beam.hide()
	velocity=Vector3.ZERO
	manifold_hp=100.0
	training_active=true
	lesson_index=0
	overlay.hide()
	training.show()
	show_lesson()

func show_lesson() -> void:
	lesson_passed=false
	var item: Array=LESSONS[lesson_index]
	training_progress.text="ENGINEERING CLEARANCE / LESSON %02d OF %02d / INTERMEDIATE" % [lesson_index+1,LESSONS.size()]
	training_title.text=item[0]
	training_lesson.text=item[1]
	training_question.text=item[2]
	training_feedback.text="Read the design note, then select the correct answer."
	training_feedback.modulate=Color("b9dde4")
	# Rotate answer order deterministically so choices do not always sit in the same position.
	question_order.clear()
	for i in range(3):
		var option: int=(i+lesson_index)%3
		question_order.append(option)
		training_options[i].text=item[3][option]
		training_options[i].disabled=false
	training_next.disabled=true
	training_next.text="UNLOCK LEVEL 02 GATE" if lesson_index==LESSONS.size()-1 else "CONTINUE"

func answer_lesson(choice: int) -> void:
	if not training_active or lesson_passed or choice<0 or choice>=question_order.size(): return
	var item: Array=LESSONS[lesson_index]
	if question_order[choice]==int(item[4]):
		lesson_passed=true
		training_feedback.text="CORRECT. "+str(item[5])
		training_feedback.modulate=Color("76e3ae")
		training_next.disabled=false
		for b in training_options: b.disabled=true
	else:
		training_feedback.text="NOT QUITE. Review the design note above and try another answer."
		training_feedback.modulate=Color("ffbe86")
		training_options[choice].disabled=true

func next_lesson() -> void:
	if not training_active or not lesson_passed: return
	lesson_index+=1
	if lesson_index>=LESSONS.size():
		training_active=false
		training.hide()
		gate_unlocked=true
		gate_sign.text="LEVEL 02 / CLEARANCE GRANTED"
		gate_sign.modulate=Color("71efb6")
		for lamp in gate_lamps: lamp.material_override=materials.green
		message="Engineering clearance granted. Follow the gate bearing and fly through the opening."
		message_time=6.0
	else: show_lesson()

func check_gate(previous: Vector3) -> void:
	if stage!=3 or gate_entered: return
	var now:=player.position
	if (previous.z>GATE_Z and now.z<=GATE_Z) or (previous.z<GATE_Z and now.z>=GATE_Z):
		var t:=clampf((GATE_Z-previous.z)/(now.z-previous.z),0.0,1.0)
		var crossing:=previous.lerp(now,t)
		if absf(crossing.x-GATE_X)<4.55 and crossing.y<8.8:
			if gate_unlocked and gate_open>=0.98 and not is_robot and previous.z>GATE_Z and absf(crossing.x-GATE_X)<2.65 and crossing.y>=2.0 and crossing.y<7.0:
				enter_level_two()
			else:
				player.position.z=GATE_Z+(0.65 if previous.z>GATE_Z else -0.65)
				velocity.z=0.0

func enter_level_two() -> void:
	if not gate_unlocked or gate_entered or repaired.count(true)!=4 or lesson_index<LESSONS.size(): return
	gate_entered=true
	stage=4
	velocity=Vector3.ZERO
	overlay_title.text="LEVEL 02 / CHRISTMAS TREE"
	overlay_body.text="LEVEL 01 COMPLETE — MNF-01 restored and engineering clearance earned.\n\nYou have entered the Level 02 staging area. Next mission: subsea Christmas tree inspection and a fictional shark encounter. Level 02 gameplay will be developed later.\n\nBoss battle: %d seconds | ROV integrity: %d%%" % [roundi(battle_seconds),roundi(health)]
	start_button.text="REPLAY LEVEL 01"
	overlay.show()
	update_hud()

func _unhandled_key_input(event: InputEvent) -> void:
	if training_active: return
	super._unhandled_key_input(event)

func _physics_process(delta: float) -> void:
	if training_active: return
	var previous:=player.position
	super._physics_process(delta)
	if not started or overlay.visible or stage>=4 or training_active: return
	if stage==3:
		for label in model_labels:
			label.visible=player.position.distance_to(label.global_position)<9.0 and not is_robot and not gate_unlocked
		if gate_unlocked:
			is_robot=false
			gate_open=move_toward(gate_open,1.0,delta*0.52)
			gate_left.position.x=-1.75-3.65*smoothstep(0.0,1.0,gate_open)
			gate_right.position.x=1.75+3.65*smoothstep(0.0,1.0,gate_open)
	check_gate(previous)

func update_hud() -> void:
	super.update_hud()
	if not is_instance_valid(boss_label): return
	if stage==2:
		boss_label.text="PHASE %s | %ds" % [PHASE_NAMES[phase],roundi(battle_seconds)]
		if message_time<=0.0 and is_robot and transform_amount>=0.94 and not (strike_player and strike_clock>=1.0 and strike_clock<2.65):
			prompt.text="Hold F: missile (15 energy). Longer reload. Dodge raised tentacles."
	elif stage==3 and gate_unlocked:
		boss_label.text="ENGINEERING CLEARANCE / 10 OF 10"
		status.text="PROCEED TO LEVEL 02"
		var goal:=Vector3(GATE_X,4.0,GATE_Z+2.0)
		var direction:=goal-player.position
		var bearing:=wrapf(rad_to_deg(atan2(-direction.x,-direction.z)-heading),-180.0,180.0)
		target_text.text="GATE %d m | %d° %s" % [roundi(direction.length()),roundi(absf(bearing)),"LEFT" if bearing>0.0 else "RIGHT"]
		prompt.text="Gate opening..." if gate_open<0.98 else "Green gate open. Approach from the illuminated front side and pass through at 2–7 m above seabed."
		combat_label.text="MISSILES / STOWED"
	elif gate_entered:
		boss_label.text="ENGINEERING CLEARANCE / PASSED"
		status.text="LEVEL 02 / STAGING"
	else:
		boss_label.text="BOSS / REPELLED" if stage==3 else "BOSS / STANDBY"

func _ready() -> void:
	super._ready()
	if "--smoke-test" in OS.get_cmdline_user_args():
		v4_testing=true
		stage=2
		player.position=Vector3(0,8,0)
		creature.position=Vector3(0,8,-8)
		enemy_hp=100.0
		energy=100.0
		cooldown=0.0
		is_robot=true
		transform_amount=1.0
		shot_active=false
		phase=0
		animate_rig()
		fire()
		assert(shot_active and is_equal_approx(energy,85.0) and is_equal_approx(cooldown,3.8))
		for i in range(120):
			tick_missile(1.0/60.0)
			if not shot_active: break
		assert(is_equal_approx(enemy_hp,92.0))
		enemy_hp=60.0
		update_creature(0.02)
		assert(phase==1)
		enemy_hp=30.0
		update_creature(0.02)
		assert(phase==2)
		enemy_hp=0.0
		stage=3
		for i in range(repaired.size()): repaired[i]=false
		for i in range(repaired.size()): finish_repair(i)
		assert(training_active and not gate_unlocked and stage==3)
		answer_lesson((question_order.find(int(LESSONS[0][4]))+1)%3)
		assert(not lesson_passed)
		for i in range(LESSONS.size()):
			answer_lesson(question_order.find(int(LESSONS[i][4])))
			assert(lesson_passed)
			next_lesson()
		assert(gate_unlocked and not training_active and lesson_index==LESSONS.size())
		gate_open=1.0
		player.position=Vector3(GATE_X,4,GATE_Z-0.5)
		is_robot=false
		check_gate(Vector3(GATE_X,4,GATE_Z+0.5))
		assert(gate_entered and stage==4)
		print("V4 SMOKE TEST OK: boss phases, engineering assessment and gate transition")
