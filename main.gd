extends Node3D
# Real native 3D prototype. The UI remains responsive independently of simulation.
const LENGTH = 105.0
const WIDTH = 68.0
const XI = [Vector2(-49,0),Vector2(-33,-25),Vector2(-36,-9),Vector2(-36,9),Vector2(-33,25),Vector2(-13,-17),Vector2(-17,0),Vector2(-13,17),Vector2(-2,-24),Vector2(-3,0),Vector2(-2,24)]
const Athlete = preload("res://Athlete.gd")
const HOME_NAMES = ["Lasse Rieß","Matthias Zimmermann","Tim Oberdorf","Dominique Heintz","Erik Wekesser","Andreas Müller","Jorrit Hendrix","Philipp Förster","Lukas Eixler","Fabian Schleusener","Jordi Paulina"]
const HOME_NUMBERS = [1,25,15,3,7,6,8,10,11,24,27]
const AWAY_NAMES = ["Manuel Neuer","Konrad Laimer","Dayot Upamecano","Jonathan Tah","Alphonso Davies","Joshua Kimmich","Aleksandar Pavlović","Jamal Musiala","Michael Olise","Harry Kane","Luis Díaz"]
const AWAY_NUMBERS = [1,27,2,4,19,6,45,10,17,9,14]
const BENCH = ["Louis Lord","Steven van der Sloot","Yassine Bouchama","Jomaine Consbruch","Eric Hottmann"]
const BENCH_NUMBERS = [22,2,5,14,9]
var reserve_numbers: Array = []
var intro_remaining := 0.0
var intro_button: Button
var camera_button: Button
var camera_mode := 0
var players: Array[Dictionary] = []
var camera: Camera3D
var ball: MeshInstance3D
var ball_pos := Vector2.ZERO
var ball_vel := Vector2.ZERO
var ball_owner := -1
var chosen := 9
var focus := 9
var focused_name := "Mein Profi"
var mode := "team"
var game := false
var paused := false
var finished := false
var focus_out := false
var decision := false
var elapsed := 0.0
var sim_speed := 1
var score := Vector2i.ZERO
var lock := 0.0
var changes := 0
var auto_sub := false
var touch_move := Vector2.ZERO
var held := {}
var look_at_point := Vector3.ZERO
var menu: Control
var hud: Control
var touch_layer: Control
var buttons: Control
var score_text: Label
var clock_text: Label
var mode_text: Label
var active_text: Label
var message_text: Label
var pause_button: Button
var watch_button: Button
var take_button: Button
var resume_button: Button
var speed_button: Button
var sub_button: Button
var switch_button: Button
var decision_panel: PanelContainer
var sub_panel: PanelContainer
var out_select: OptionButton
var in_select: OptionButton
var name_input: LineEdit
var message_time := 0.0
var auto_camera := true
var tick_count := 0
var test_mode := false
var mats := {}
var reserves: Array = BENCH.duplicate()
var main_font : SystemFont
func mat(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if mats.has(key):
		return mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.84
	mats[key] = m
	return m

func box(parent: Node3D, s: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = s
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat(color)
	n.position = pos
	parent.add_child(n)
	return n

func cylinder(parent: Node3D, top: float, bottom: float, length: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = length
	mesh.radial_segments = 8
	mesh.rings = 1
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat(color)
	n.position = pos
	parent.add_child(n)
	return n

func sphere(parent: Node3D, radius: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2
	mesh.radial_segments = 12
	mesh.rings = 6
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat(color)
	n.position = pos
	parent.add_child(n)
	return n

func _ready() -> void:
	build_world()
	build_ui()
	reset_match("team", "Mein Profi")
	game = false
	menu.show()
	hud.hide()
	test_mode = "--smoke-test" in OS.get_cmdline_user_args()
	if test_mode:
		run_smoke.call_deferred()

func build_world() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#283a50")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e8f4ff")
	env.ambient_light_energy = 0.64
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -28, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 145
	add_child(sun)
	box(self,Vector3(128,0.2,89),Vector3(0,-0.21,0),Color("#203733"))
	for i in range(10):
		box(self,Vector3(10.5,0.1,68),Vector3(-47.25+i*10.5,-0.06,0),Color("#287345") if i%2==0 else Color("#347f48"))
	var white := Color("#eef4dd")
	line(Vector2(-52.5,-34),Vector2(52.5,-34),white)
	line(Vector2(-52.5,34),Vector2(52.5,34),white)
	line(Vector2(-52.5,-34),Vector2(-52.5,34),white)
	line(Vector2(52.5,-34),Vector2(52.5,34),white)
	line(Vector2(0,-34),Vector2(0,34),white)
	for i in range(48):
		var a := TAU*float(i)/48
		var b := TAU*float(i+1)/48
		line(Vector2(cos(a),sin(a))*9.15,Vector2(cos(b),sin(b))*9.15,white)
	for sign in [-1,1]:
		var goal_x: float = 52.5*sign
		for area in [Vector2(16.5,20.15),Vector2(5.5,9.16)]:
			var x: float = goal_x-area.x*sign
			line(Vector2(x,-area.y),Vector2(x,area.y),white)
			line(Vector2(goal_x,-area.y),Vector2(x,-area.y),white)
			line(Vector2(goal_x,area.y),Vector2(x,area.y),white)
		for z in [-3.66,3.66]:
			box(self,Vector3(.17,2.44,.17),Vector3(goal_x,1.22,z),white)
		box(self,Vector3(.17,.17,7.5),Vector3(goal_x,2.44,0),white)
		for j in range(9):
			box(self,Vector3(.035,2.4,.035),Vector3(goal_x+sign*2,1.2,-3.6+j*.9),Color("#caddd6"))
		for j in range(5):
			box(self,Vector3(.035,.035,7.3),Vector3(goal_x+sign*2,.15+j*.5,0),Color("#caddd6"))
	# stadium stands, low-poly to keep mobile performance reasonable
	for side in [-1,1]:
		for tier in range(5):
			box(self,Vector3(118,1.4,2.8),Vector3(0,.7+tier*1.35,side*(40+tier*2.7)),Color("#233e53") if tier%2 else Color("#587485"))
		for i in range(18):
			box(self,Vector3(5.7,.8,.2),Vector3(-54+i*6.35,.55,side*36.2),Color("#c0df63") if i%3==0 else Color("#203044"))
		for tier in range(3):
			box(self,Vector3(2.4,1.3,68),Vector3(side*(59+tier*2.3),.65+tier*1.2,0),Color("#40566a"))
		for x in [-57,57]:
			box(self,Vector3(.5,11,.5),Vector3(x,5.5,side*38),Color("#adbac1"))
			box(self,Vector3(3.2,1.2,.65),Vector3(x,11.3,side*38),Color("#f1f0ce"))
	build_crowd()
	camera = Camera3D.new()
	camera.fov = 52
	camera.position = Vector3(4,51,70)
	add_child(camera)
	camera.look_at(Vector3.ZERO)
	camera.current = true
	for side in range(2):
		for i in range(11):
			var p := make_player(side,i)
			players.append(p)
	ball = sphere(self,.16,Vector3(0,.17,0),Color("#f5f2e7"))
	for j in range(5):
		var angle := TAU*j/5
		sphere(ball,.045,Vector3(cos(angle)*.142, .05,sin(angle)*.142),Color("#172332"))

func line(a: Vector2,b: Vector2,color: Color) -> void:
	var d := b-a
	var n := box(self,Vector3(d.length(),.018,.12),Vector3((a.x+b.x)/2,.01,(a.y+b.y)/2),color)
	n.rotation.y = -d.angle()

func build_crowd() -> void:
	var mesh := SphereMesh.new()
	mesh.radius=.5
	mesh.height=1.0
	mesh.radial_segments=6
	mesh.rings=4
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=mesh
	mm.instance_count=2*5*116*2
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.roughness=1.0
	var crowd:=MultiMeshInstance3D.new()
	crowd.multimesh=mm
	crowd.material_override=m
	crowd.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(crowd)
	var rng:=RandomNumberGenerator.new()
	rng.seed=1234
	var n:=0
	var colors: Array[Color]=[Color("#d63446"),Color("#e6e5d7"),Color("#385775"),Color("#273743"),Color("#a38166")]
	for side in [-1,1]:
		for tier in range(5):
			for row in range(2):
				for j in range(116):
					var pos:=Vector3(-57.5+j+ rng.randf_range(-.13,.13),1.68+tier*1.35+row*.12,side*(39.5+tier*2.7+row*.8))
					mm.set_instance_transform(n,Transform3D(Basis.from_scale(Vector3(.51,.89,.53)),pos))
					mm.set_instance_color(n,colors[rng.randi_range(0,colors.size()-1)])
					n+=1
		box(self,Vector3(120,.35,5),Vector3(0,9.0,side*52),Color("#a0adb1"))
		box(self,Vector3(120,1.15,.2),Vector3(0,7.8,side*53),Color("#172937"))
		for j in range(8):
			box(self,Vector3(.32,8.0,.32),Vector3(-56+j*16,4.0,side*53),Color("#60737e"))
	# tunnel behind the side line, entrance distinct from the pitch
	box(self,Vector3(5.2,3.0,3.2),Vector3(0,1.5,-39.0),Color("#142532"))
	box(self,Vector3(5.4,.15,3.4),Vector3(0,3.03,-39.0),Color("#d0d5d4"))

func make_player(side: int, index: int) -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	var rig := Athlete.build(root,side,index)
	var tag := Label3D.new()
	tag.font_size = 30
	tag.pixel_size = .012
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.outline_size = 8
	tag.position.y = 2.12
	root.add_child(tag)
	var marker:=MeshInstance3D.new()
	var torus:=TorusMesh.new()
	torus.inner_radius=.40
	torus.outer_radius=.49
	torus.rings=24
	torus.ring_segments=8
	marker.mesh=torus
	marker.material_override=mat(Color("#d9ff76"))
	marker.position.y=.045
	root.add_child(marker)
	marker.hide()
	rig.merge({"node":root,"tag":tag,"marker":marker,"side":side,"slot":index,"pos":Vector2.ZERO,"home":Vector2.ZERO,"name":"","number":index+1,"energy":100.0,"phase":0.0,"motion":0.0,"kick_time":0.0},true)
	return rig

func make_button(parent: Control, title: String, rect: Rect2, cb: Callable) -> Button:
	var b := Button.new()
	b.text = title
	b.position = rect.position
	b.size = rect.size
	b.custom_minimum_size = rect.size
	b.add_theme_font_size_override("font_size",22)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func label(parent: Control,title: String,rect: Rect2,size: int=24) -> Label:
	var l := Label.new()
	l.text = title
	l.position = rect.position
	l.size = rect.size
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",Color("#f4f8f2"))
	parent.add_child(l)
	return l

func panel(parent: Control, rect: Rect2, color: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.position = rect.position
	p.size = rect.size
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left=14
	style.corner_radius_top_right=14
	style.corner_radius_bottom_left=14
	style.corner_radius_bottom_right=14
	p.add_theme_stylebox_override("panel",style)
	parent.add_child(p)
	return p

func build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	menu = Control.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(menu)
	var bg := ColorRect.new()
	bg.color = Color(0.035,.075,.105,.94)
	bg.size=Vector2(1280,720)
	menu.add_child(bg)
	label(menu,"WORLD FOOTBALL",Rect2(380,98,560,65),45)
	label(menu,"CAREER  /  NATIVE 3D",Rect2(380,157,560,50),25)
	label(menu,"Dein Name (Einzelspielermodus)",Rect2(380,231,600,36),21)
	name_input=LineEdit.new()
	name_input.text="Mein Profi"
	name_input.max_length=28
	name_input.position=Vector2(380,270)
	name_input.size=Vector2(520,52)
	name_input.add_theme_font_size_override("font_size",23)
	menu.add_child(name_input)
	make_button(menu,"Mannschaft selbst spielen",Rect2(380,340,520,62),func(): launch("team"))
	make_button(menu,"Nur meinen Spieler steuern",Rect2(380,416,520,62),func(): launch("player"))
	make_button(menu,"Live zuschauen",Rect2(380,492,520,62),func(): launch("watch"))
	label(menu,"Fortuna – Bayern · 3D-Test · Vollbild F11",Rect2(380,582,600,40),18)
	hud=Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	var top := ColorRect.new()
	top.color=Color(0.035,.075,.105,.94)
	top.size=Vector2(1280,100)
	top.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.add_child(top)
	score_text=label(hud,"FORTUNA  0 : 0  BAYERN",Rect2(28,12,660,38),29)
	clock_text=label(hud,"0. Min.",Rect2(30,57,150,30),19)
	mode_text=label(hud,"Teamsteuerung",Rect2(190,57,250,30),19)
	active_text=label(hud,"",Rect2(500,57,480,30),19)
	camera_button=make_button(hud,"Kamera",Rect2(874,14,130,64),cycle_camera)
	intro_button=make_button(hud,"Einlauf überspringen",Rect2(490,560,300,58),skip_intro)
	pause_button=make_button(hud,"Pause",Rect2(1014,14,124,64),toggle_pause)
	make_button(hud,"Menü",Rect2(1148,14,112,64),go_menu)
	message_text=label(hud,"",Rect2(440,107,700,34),22)
	message_text.mouse_filter=Control.MOUSE_FILTER_IGNORE
	touch_layer=Control.new()
	touch_layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.add_child(touch_layer)
	for entry in [[Vector2(0,-1),Vector2(110,510),"▲"],[Vector2(-1,0),Vector2(28,590),"◀"],[Vector2(0,1),Vector2(110,590),"▼"],[Vector2(1,0),Vector2(192,590),"▶"]]:
		var v: Vector2=entry[0]
		var b:=make_button(touch_layer,entry[2],Rect2(entry[1],Vector2(76,76)),func(): pass)
		b.button_down.connect(func(): held[v]=true)
		b.button_up.connect(func(): held.erase(v))
	make_button(touch_layer,"Pass",Rect2(935,588,140,75),act_pass)
	make_button(touch_layer,"Schuss",Rect2(1090,588,160,75),act_shoot)
	switch_button=make_button(touch_layer,"Wechsel",Rect2(935,505,140,68),act_switch)
	make_button(touch_layer,"Zweikampf",Rect2(1090,505,160,68),act_tackle)
	buttons=Control.new()
	buttons.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.add_child(buttons)
	watch_button=make_button(buttons,"Zuschauen",Rect2(302,650,160,54),func(): change_mode("watch"))
	resume_button=make_button(buttons,"Weiterspielen",Rect2(302,650,160,54),resume_control)
	take_button=make_button(buttons,"Team übernehmen",Rect2(475,650,208,54),func(): change_mode("team"))
	speed_button=make_button(buttons,"Tempo 1×",Rect2(704,650,145,54),cycle_speed)
	sub_button=make_button(buttons,"Auswechslung",Rect2(475,586,208,54),open_sub)
	decision_panel=panel(hud,Rect2(340,215,600,260),Color("#172b3b"))
	var decision_ui:=Control.new()
	decision_ui.custom_minimum_size=Vector2(600,260)
	decision_panel.add_child(decision_ui)
	label(decision_ui,"Dein Spieler ist ausgewechselt",Rect2(28,18,550,48),27)
	label(decision_ui,"Wie möchtest du weitermachen?",Rect2(28,66,550,34),22)
	make_button(decision_ui,"Live weitersimulieren",Rect2(28,113,544,56),func(): after_sub("watch"))
	make_button(decision_ui,"Mannschaft übernehmen",Rect2(28,181,544,56),func(): after_sub("team"))
	sub_panel=panel(hud,Rect2(340,200,600,300),Color("#172b3b"))
	var sub_ui:=Control.new()
	sub_ui.custom_minimum_size=Vector2(600,300)
	sub_panel.add_child(sub_ui)
	label(sub_ui,"Auswechslung",Rect2(28,14,530,43),29)
	out_select=OptionButton.new()
	out_select.position=Vector2(28,65)
	out_select.size=Vector2(544,48)
	out_select.add_theme_font_size_override("font_size",21)
	sub_ui.add_child(out_select)
	in_select=OptionButton.new()
	in_select.position=Vector2(28,123)
	in_select.size=Vector2(544,48)
	in_select.add_theme_font_size_override("font_size",21)
	sub_ui.add_child(in_select)
	make_button(sub_ui,"Wechsel durchführen",Rect2(28,188,544,55),manual_sub)
	make_button(sub_ui,"Abbrechen",Rect2(28,249,544,44),cancel_sub)
	decision_panel.hide()
	sub_panel.hide()

func launch(new_mode: String) -> void:
	var player_name := name_input.text.strip_edges()
	reset_match(new_mode, player_name if not player_name.is_empty() else "Mein Profi")
	menu.hide()
	hud.show()
	game=true
	intro_remaining=6.0
	walkout(0.0)
	intro_button.show()
	refresh_ui()

func reset_match(new_mode: String, player_name: String) -> void:
	mode=new_mode
	player_session=new_mode=="player"
	focused_name=player_name
	focus=9
	chosen=9
	focus_out=false
	decision=false
	paused=false
	finished=false
	elapsed=0.0
	sim_speed=1
	score=Vector2i.ZERO
	changes=0
	auto_sub=false
	reserves=BENCH.duplicate()
	reserve_numbers=BENCH_NUMBERS.duplicate()
	intro_remaining=0.0
	for i in range(players.size()):
		var p := players[i]
		var side: int = p.side
		var slot: int = p.slot
		p.home=XI[slot] if side==0 else Vector2(-XI[slot].x,XI[slot].y)
		p.pos=p.home
		p.name=HOME_NAMES[slot] if side==0 else AWAY_NAMES[slot]
		if i==focus and player_session:
			p.name=focused_name
		p.number=HOME_NUMBERS[slot] if side==0 else AWAY_NUMBERS[slot]
		p.shirt_number.text=str(p.number)
		p.kick_time=0.0
		p.motion=0.0
		Athlete.pose(p,1.0,0.0)
		p.energy=100.0
		p.phase=0.0
		p.tag.text=str(p.number)+" "+p.name
		p.node.position=Vector3(p.pos.x,0,p.pos.y)
		p.body.rotation.y=PI/2 if side==0 else -PI/2
	kickoff(0)
	if is_instance_valid(decision_panel):
		decision_panel.hide()
		sub_panel.hide()
		refresh_ui()

func go_menu() -> void:
	game=false
	paused=false
	decision=false
	held.clear()
	fingers.clear()
	hud.hide()
	menu.show()

func human_index() -> int:
	if not game or mode=="watch" or decision or intro_remaining>0:
		return -1
	if mode=="player":
		return focus if not focus_out else -1
	return chosen

func refresh_ui() -> void:
	score_text.text="FORTUNA   %d : %d   BAYERN" % [score.x,score.y]
	clock_text.text="%d. Min." % mini(90,int(elapsed/2))
	mode_text.text="LIVE-SIMULATION" if mode=="watch" else ("EINZELSPIELER" if mode=="player" else "TEAMSTEUERUNG")
	var h:=human_index()
	active_text.text="Aktiv: "+str(players[h].name) if h>=0 else ("Dein Spieler: auf der Bank" if focus_out else "KI spielt weiter")
	pause_button.text="Weiter" if paused else "Pause"
	pause_button.disabled=decision or finished
	touch_layer.visible=mode!="watch" and not paused and not decision and intro_remaining<=0
	switch_button.disabled=mode!="team"
	watch_button.visible=mode!="watch" and not decision
	resume_button.visible=mode=="watch" and not focus_out and not decision
	take_button.visible=mode=="watch" and focus_out and not decision
	speed_button.visible=mode=="watch" and not decision
	speed_button.text="Tempo %d×" % sim_speed
	sub_button.disabled=changes>=5 or decision
	buttons.visible=not decision and intro_remaining<=0
	intro_button.visible=intro_remaining>0
	for i in range(players.size()):
		players[i].marker.visible=i==h or (i==focus and mode=="watch" and not focus_out and player_session)

var player_session := false
func toggle_pause() -> void:
	if not game or decision or finished or sub_panel.visible:
		return
	paused=not paused
	held.clear()
	fingers.clear()
	refresh_ui()

func change_mode(new_mode: String) -> void:
	if not game or decision:
		return
	if new_mode=="team" and player_session and not focus_out:
		return
	if new_mode=="player" and focus_out:
		return
	mode=new_mode
	sim_speed=1
	if new_mode=="team":
		chosen=nearest(0,ball_pos)
	held.clear()
	fingers.clear()
	refresh_ui()

func resume_control() -> void:
	change_mode("player" if player_session else "team")

func cycle_speed() -> void:
	if mode=="watch":
		sim_speed=2 if sim_speed==1 else (4 if sim_speed==2 else 1)
		refresh_ui()

func say(msg: String) -> void:
	message_text.text=msg
	message_time=2.3

func kickoff(side: int) -> void:
	for p in players:
		p.pos=p.home
		p.node.position=Vector3(p.pos.x,0,p.pos.y)
	ball_owner=side*11+9
	ball_pos=players[ball_owner].pos
	ball_vel=Vector2.ZERO
	lock=.65
	if mode=="team":
		chosen=9 if side==0 else nearest(0,ball_pos)
	say("Anstoß")

func nearest(side: int,target: Vector2,except: int=-1,exclude_keeper: bool=false) -> int:
	var best := -1
	var d := INF
	for i in range(players.size()):
		var p := players[i]
		if p.side!=side or i==except or (exclude_keeper and p.slot==0):
			continue
		var dd: float=p.pos.distance_squared_to(target)
		if dd<d:
			d=dd
			best=i
	return best

func pass_target(i: int) -> int:
	var p:=players[i]
	var best:=-1
	var value:=INF
	var dir:=1.0 if p.side==0 else -1.0
	for j in range(players.size()):
		var q:=players[j]
		if i==j or q.side!=p.side or q.slot==0:
			continue
		var dist: float=p.pos.distance_to(q.pos)
		if dist<3 or dist>43:
			continue
		var v: float=dist-(q.pos.x-p.pos.x)*dir*.65
		if v<value:
			value=v
			best=j
	return best

func kick(i: int,target: Vector2,speed: float) -> void:
	players[i].kick_time=.30
	ball_pos=players[i].pos
	ball_vel=(target-ball_pos).normalized()*speed
	ball_owner=-1
	lock=.14

func pass_from(i: int, target: int=-1) -> void:
	if target<0:
		target=pass_target(i)
	if target<0:
		return
	kick(i,players[target].pos,23.0)
	if mode=="team" and i==human_index():
		chosen=target

func shoot_from(i: int) -> void:
	var target:=Vector2(56 if players[i].side==0 else -56,randf_range(-3.1,3.1))
	kick(i,target,33)
	say("Schuss!")

func act_pass() -> void:
	var h:=human_index()
	if paused or h<0:
		return
	if ball_owner==h:
		pass_from(h)
	elif mode=="player" and ball_owner>=0 and players[ball_owner].side==0:
		pass_from(ball_owner,h)
		say("Pass angefordert")

func act_shoot() -> void:
	var h:=human_index()
	if not paused and h>=0 and ball_owner==h:
		shoot_from(h)

func act_switch() -> void:
	if not paused and mode=="team":
		chosen=nearest(0,ball_pos,chosen)
		refresh_ui()

func act_tackle() -> void:
	var h:=human_index()
	if paused or h<0:
		return
	if ball_owner>=0 and players[ball_owner].side==1 and players[h].pos.distance_to(players[ball_owner].pos)<2.7:
		ball_owner=h
		lock=.5
	elif ball_owner<0 and players[h].pos.distance_to(ball_pos)<2.7:
		ball_owner=h
		lock=.5

func open_sub() -> void:
	if changes>=5 or decision:
		return
	paused=true
	held.clear()
	fingers.clear()
	out_select.clear()
	in_select.clear()
	for i in range(11):
		out_select.add_item(str(players[i].name),i)
		if i==focus and player_session and not focus_out:
			out_select.select(i)
	for i in range(reserves.size()):
		in_select.add_item(reserves[i],i)
	sub_panel.show()
	refresh_ui()

func cancel_sub() -> void:
	sub_panel.hide()
	paused=false
	refresh_ui()

func manual_sub() -> void:
	if out_select.selected<0 or in_select.selected<0:
		return
	sub_panel.hide()
	substitute(out_select.selected,in_select.selected)
	if not decision:
		paused=false
	refresh_ui()

func substitute(index: int, reserve: int) -> void:
	if changes>=5 or reserve<0 or reserve>=reserves.size():
		return
	var old: String=players[index].name
	players[index].name=reserves[reserve]
	players[index].number=reserve_numbers[reserve]
	players[index].shirt_number.text=str(players[index].number)
	reserve_numbers.remove_at(reserve)
	reserves.remove_at(reserve)
	players[index].energy=100.0
	players[index].tag.text=str(players[index].number)+" "+str(players[index].name)
	changes+=1
	say("Wechsel: "+old+" → "+str(players[index].name))
	if index==focus and player_session and not focus_out:
		focus_out=true
		decision=true
		paused=true
		mode="watch"
		decision_panel.show()
		held.clear()
		fingers.clear()
	refresh_ui()

func after_sub(new_mode: String) -> void:
	if not decision:
		return
	decision=false
	decision_panel.hide()
	paused=false
	change_mode(new_mode)

# Multi-touch finger ownership, independent of UI pause.
var fingers := {}
func in_rect(p: Vector2,r: Rect2) -> bool:
	return r.has_point(p)

func direction_at(p: Vector2) -> Vector2:
	var d:=p-Vector2(148,603)
	if d.length()<115:
		return d.normalized() if d.length()>10 else Vector2.ZERO
	return Vector2.ZERO

func toggle_fullscreen() -> void:
	if DisplayServer.get_name()=="headless": return
	var old:=DisplayServer.window_get_mode()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if old==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)

func cycle_camera() -> void:
	camera_mode=(camera_mode+1)%3
	camera_button.text=["TV","Nah","Taktik"][camera_mode]

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode==KEY_F11:
		toggle_fullscreen()
		get_viewport().set_input_as_handled()
		return
	if not game:
		return
	if intro_remaining>0:
		if e is InputEventKey and e.pressed and e.physical_keycode==KEY_ENTER: skip_intro()
		return
	if e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_A: act_pass()
			JOY_BUTTON_B: act_shoot()
			JOY_BUTTON_X: act_tackle()
			JOY_BUTTON_Y: act_switch()
			JOY_BUTTON_START: toggle_pause()
	if e is InputEventScreenTouch and mode!="watch" and not paused:
		var t:=e as InputEventScreenTouch
		if t.pressed and in_rect(t.position,Rect2(20,495,255,190)):
			fingers[t.index]=direction_at(t.position)
			get_viewport().set_input_as_handled()
		elif t.pressed and t.index>0:
			if in_rect(t.position,Rect2(935,588,140,75)): act_pass()
			elif in_rect(t.position,Rect2(1090,588,160,75)): act_shoot()
			elif in_rect(t.position,Rect2(935,505,140,68)): act_switch()
			elif in_rect(t.position,Rect2(1090,505,160,68)): act_tackle()
			get_viewport().set_input_as_handled()
		elif not t.pressed and fingers.has(t.index):
			fingers.erase(t.index)
			get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag and fingers.has(e.index):
		fingers[e.index]=direction_at(e.position)
		get_viewport().set_input_as_handled()
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE: toggle_pause()
			KEY_F2: cycle_camera()
			KEY_Q: act_switch()
			KEY_E: act_pass()
			KEY_X: act_shoot()
			KEY_SPACE: act_tackle()

func move_player(i: int,target: Vector2,speed: float,dt: float) -> void:
	var p:=players[i]
	var d: Vector2=target-p.pos
	if d.length()<.10:
		return
	var step:=minf(d.length(),speed*dt)
	p.pos+=d.normalized()*step
	p.pos=Vector2(clampf(p.pos.x,-51.8,51.8),clampf(p.pos.y,-33.5,33.5))
	p.node.position=Vector3(p.pos.x,0,p.pos.y)
	p.body.rotation.y=atan2(d.x,d.y)
	p.phase+=step*5.7
	p.motion=speed
	p.energy=maxf(20,p.energy-step*.018)

func sim_step(dt: float) -> void:
	elapsed+=dt
	for p in players: p.motion=0.0
	lock=maxf(0,lock-dt)
	var h:=human_index()
	var dir:=Vector2.ZERO
	for v in held:
		dir+=v
	for v in fingers.values():
		dir+=v
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): dir.y-=1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): dir.y+=1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): dir.x-=1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): dir.x+=1
	for id in Input.get_connected_joypads():
		var v:=Vector2(Input.get_joy_axis(id,JOY_AXIS_LEFT_X),Input.get_joy_axis(id,JOY_AXIS_LEFT_Y))
		if v.length()>.2: dir+=v
	if h>=0 and dir.length()>.05:
		move_player(h,players[h].pos+dir.normalized()*20,8.0,dt)
	var target: Vector2=players[ball_owner].pos if ball_owner>=0 else ball_pos
	var n0:=nearest(0,target,h,true)
	var n1:=nearest(1,target,h,true)
	for i in range(players.size()):
		if i==h: continue
		var p:=players[i]
		var side_dir:=1.0 if p.side==0 else -1.0
		if p.slot==0:
			if ball_owner==i and lock<=0:
				pass_from(i)
			else:
				move_player(i,Vector2(-50*side_dir,clampf(target.y,-3.3,3.3)),5.2,dt)
			continue
		if ball_owner==i:
			if absf(52.5*side_dir-p.pos.x)<26 and randf()<dt*1.6:
				shoot_from(i)
			elif lock<=0 and randf()<dt*.55:
				pass_from(i)
			else:
				move_player(i,Vector2(50*side_dir,p.home.y*.30),6.4,dt)
		elif (i==n0 or i==n1) and (ball_owner<0 or players[ball_owner].side!=p.side):
			move_player(i,target,6.8,dt)
		else:
			move_player(i,p.home+Vector2(target.x*.27,target.y*.15),4.3,dt)
	if ball_owner>=0:
		ball_pos=players[ball_owner].pos
		if lock<=0:
			var rival:=nearest(1-players[ball_owner].side,ball_pos)
			if rival>=0 and players[rival].pos.distance_to(ball_pos)<1.25 and randf()<dt*1.7:
				ball_owner=rival
				lock=.55
				if mode=="team" and players[rival].side==0:
					chosen=rival
	else:
		ball_pos+=ball_vel*dt
		ball_vel*=pow(.85,dt)
		if absf(ball_pos.y)>34:
			ball_pos.y=clampf(ball_pos.y,-34,34)
			ball_vel.y*=-.75
		if absf(ball_pos.x)>52.5:
			if absf(ball_pos.y)<3.66:
				if ball_pos.x>0: score.x+=1
				else: score.y+=1
				kickoff(1 if ball_pos.x>0 else 0)
				say("TOR!")
			else:
				ball_pos.x=clampf(ball_pos.x,-52.5,52.5)
				ball_vel.x*=-.55
		if lock<=0 and ball_owner<0:
			var a:=nearest(0,ball_pos)
			var b:=nearest(1,ball_pos)
			var c:=a if players[a].pos.distance_squared_to(ball_pos)<players[b].pos.distance_squared_to(ball_pos) else b
			if players[c].pos.distance_to(ball_pos)<1.2:
				ball_owner=c
				lock=.4
				ball_vel=Vector2.ZERO
				if mode=="team" and players[c].side==0:
					chosen=c
	if player_session and not auto_sub and elapsed>=120 and not focus_out:
		auto_sub=true
		substitute(focus,0)
	if elapsed>=180:
		finished=true
		paused=true
		say("Abpfiff · %d : %d" % [score.x,score.y])
		refresh_ui()

func skip_intro() -> void:
	intro_remaining=0.0
	kickoff(0)
	intro_button.hide()
	refresh_ui()

func walkout(dt:float) -> void:
	intro_remaining=maxf(0,intro_remaining-dt)
	var progress:=1.0-intro_remaining/6.0
	for i in range(players.size()):
		var p:=players[i]
		var start:=Vector2(-1.3 if p.side==0 else 1.3,-38.5-p.slot*.95)
		var stage:=Vector2(-2.2 if p.side==0 else 2.2,-28.0+p.slot*2.1)
		var t:=clampf(progress*1.7,0,1)
		var from:Vector2=start if progress<.59 else stage
		var goal:Vector2=stage if progress<.59 else p.home
		if progress>=.59: t=clampf((progress-.59)/.41,0,1)
		var next:=from.lerp(goal,t)
		var d:Vector2=next-p.pos
		p.pos=next
		p.node.position=Vector3(next.x,0,next.y)
		if d.length()>.02: p.body.rotation.y=atan2(d.x,d.y)
		p.phase+=dt*8
		Athlete.pose(p,dt,3.0)
	camera.fov=52
	camera.position=Vector3(9,3.4,-20).lerp(Vector3(0,17,25),maxf(0, (progress-.5)*2))
	camera.look_at(Vector3(0,1.0,-29+progress*20))
	message_text.text="Die Mannschaften laufen ein"
	if intro_remaining<=0: skip_intro()

func _process(dt: float) -> void:
	if not game:
		return
	if intro_remaining>0:
		if not paused: walkout(dt)
		return
	if not paused:
		for i in range(sim_speed if mode=="watch" else 1):
			if not paused: sim_step(minf(dt,.05))
		for p in players:
			p.kick_time=maxf(0,p.kick_time-dt)
			Athlete.pose(p,dt,p.motion,p.kick_time>0)
		message_time=maxf(0,message_time-dt)
		if message_time==0: message_text.text=""
	var rendered_ball:=ball_pos
	if ball_owner>=0:
		var facing:float=players[ball_owner].body.rotation.y
		rendered_ball+=Vector2(sin(facing),cos(facing))*.50
	ball.position=Vector3(rendered_ball.x,.17,rendered_ball.y)
	ball.rotate_x(dt*ball_vel.length()*.1)
	var target:=Vector3(clampf(ball_pos.x*.76,-43,43),0,clampf(ball_pos.y*.5,-15,15))
	var offset:=Vector3(0,25,35)
	camera.fov=48
	if camera_mode==1:
		var h:=human_index()
		var follow:Vector2=players[h].pos if h>=0 else ball_pos
		target=Vector3(follow.x,1.0,follow.y)
		offset=Vector3(0,5.8,9.0)
		camera.fov=59
	elif camera_mode==2:
		target=Vector3.ZERO
		offset=Vector3(0,75,35)
		camera.fov=60
	look_at_point=look_at_point.lerp(target,minf(1,dt*4.5))
	camera.position=look_at_point+offset
	camera.look_at(look_at_point)
	for i in range(players.size()):
		players[i].tag.visible=camera_mode==1 or i==human_index() or i==ball_owner
	tick_count+=1
	if tick_count%10==0: refresh_ui()

func run_smoke() -> void:
	launch("team")
	assert(players[9].name=="Fabian Schleusener" and players[20].name=="Harry Kane")
	assert(players[0].knees.size()==2)
	assert(intro_remaining>0)
	walkout(.1)
	skip_intro()
	launch("player")
	skip_intro()
	assert(players.size()==22)
	assert(human_index()==9)
	ball_owner=9
	act_pass()
	act_switch()
	assert(human_index()==9)
	toggle_pause()
	assert(paused)
	toggle_pause()
	assert(not paused)
	substitute(9,0)
	assert(decision and focus_out and paused)
	after_sub("watch")
	assert(mode=="watch" and not paused and human_index()==-1)
	change_mode("team")
	assert(mode=="team" and not paused and human_index()>=0)
	for i in range(300):
		sim_step(.033)
	assert(elapsed>0)
	var h:=human_index()
	var old:Vector2=players[h].pos
	held[Vector2(1,0)]=true
	sim_step(.10)
	held.clear()
	assert(players[h].pos.distance_to(old)>.1)
	assert(players[9].number==22)
	print("NATIVE_SMOKE_PASS: 22 players, pause, single player, substitution, watch and team takeover")
	get_tree().quit()
