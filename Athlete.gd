extends RefCounted
# Original articulated 3D athlete geometry. Generic human designs, not scans of named players.
static var cache := {}
static func material(c: Color) -> StandardMaterial3D:
	var k := c.to_html()
	if not cache.has(k):
		var m:=StandardMaterial3D.new()
		m.albedo_color=c
		m.roughness=.82
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		cache[k]=m
	return cache[k]

static func attach(parent:Node3D, mesh:Mesh, pos:Vector3, scale_v:Vector3, c:Color) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=mesh
	n.material_override=material(c)
	n.position=pos
	n.scale=scale_v
	parent.add_child(n)
	return n

static func oval(parent:Node3D,pos:Vector3, size:Vector3,c:Color) -> MeshInstance3D:
	if not cache.has("oval"):
		var m:=SphereMesh.new()
		m.radius=.5
		m.height=1.0
		m.radial_segments=16
		m.rings=10
		cache.oval=m
	return attach(parent,cache.oval,pos,size,c)

# Elliptical sections: height, half-width, half-depth, forward offset.
static func shell(parent:Node3D, key:String, sections:Array, pos:Vector3,c:Color) -> MeshInstance3D:
	if not cache.has(key):
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var count:=16
		for i in range(sections.size()-1):
			for j in range(count):
				for v in [[i,j],[i,j+1],[i+1,j],[i,j+1],[i+1,j+1],[i+1,j]]:
					var s:Array=sections[v[0]]
					var a:float=TAU*float(v[1])/count
					var lo:Array=sections[maxi(v[0]-1,0)]
					var hi:Array=sections[mini(v[0]+1,sections.size()-1)]
					var tangent:=Vector3(-sin(a)*s[1],0,cos(a)*s[2])
					var vertical:=Vector3(cos(a)*(hi[1]-lo[1]),hi[0]-lo[0],sin(a)*(hi[2]-lo[2])+hi[3]-lo[3])
					st.set_normal(vertical.cross(tangent).normalized())
					st.add_vertex(Vector3(cos(a)*s[1],s[0],sin(a)*s[2]+s[3]))
		cache[key]=st.commit()
	return attach(parent,cache[key],pos,Vector3.ONE,c)

static func joint(parent:Node3D,pos:Vector3) -> Node3D:
	var n:=Node3D.new()
	n.position=pos
	parent.add_child(n)
	return n

static func build(root:Node3D,side:int,slot:int) -> Dictionary:
	var body:=joint(root,Vector3.ZERO)
	var jersey:=Color("#bc2438") if side==0 else Color("#e8e2d5")
	var shorts:=Color("#ece8e0") if side==0 else Color("#253e72")
	var trim:=Color("#f7d8c6") if side==0 else Color("#d22c42")
	if slot==0:
		jersey=Color("#178c85") if side==0 else Color("#eebc3a")
		shorts=jersey.darkened(.28)
	var skin:Color=[Color("#dca781"),Color("#925a3e"),Color("#c18967"),Color("#ebc6a9"),Color("#70472f")][(slot+side*2)%5]
	var hair:Color=[Color("#392c24"),Color("#201d20"),Color("#61432c"),Color("#221b19")][(slot+side)%4]
	var boot:=Color("#242a2c") if slot%3==0 else Color("#e9e9e4")
	shell(body,"shirt",[[.89,.12,.08,0],[.94,.165,.105,0],[1.10,.16,.11,0],[1.24,.185,.115,.008],[1.37,.225,.115,.005],[1.43,.20,.09,0],[1.48,.105,.065,0],[1.49,.065,.060,0]],Vector3.ZERO,jersey)
	shell(body,"pelvis",[[.79,.105,.075,0],[.83,.17,.10,0],[.93,.171,.105,0],[.96,.14,.085,0]],Vector3.ZERO,shorts)
	shell(body,"collar",[[1.443,.092,.073,0],[1.465,.09,.07,0],[1.482,.069,.061,0]],Vector3.ZERO,trim)
	oval(body,Vector3(0,1.48,0),Vector3(.108,.17,.112),skin)
	var head:=joint(body,Vector3(0,1.61,0))
	shell(head,"head",[[-.094,.018,.025,.026],[-.074,.052,.045,.02],[-.034,.073,.065,.008],[.018,.082,.078,0],[.066,.080,.075,-.006],[.101,.061,.061,-.008],[.115,.027,.03,-.01],[.119,.002,.002,-.01]],Vector3.ZERO,skin)
	shell(head,"hair",[[.038,.079,.075,-.015],[.065,.085,.081,-.009],[.092,.075,.075,-.006],[.116,.054,.054,-.009],[.127,.003,.003,-.008]],Vector3.ZERO,hair)
	for s in [-1,1]:
		oval(head,Vector3(s*.078,-.01,-.001),Vector3(.027,.051,.035),skin)
		oval(head,Vector3(s*.035,.015,.069),Vector3(.028,.013,.012),Color("#e9e4d9"))
		oval(head,Vector3(s*.035,.015,.075),Vector3(.010,.012,.008),Color("#302b28"))
		oval(head,Vector3(s*.035,.032,.069),Vector3(.037,.008,.012),hair)
	oval(head,Vector3(0,-.005,.081),Vector3(.027,.043,.033),skin.lightened(.035))
	oval(head,Vector3(0,-.052,.065),Vector3(.043,.008,.012),skin.darkened(.34))
	var legs:Array[Node3D]=[]
	var knees:Array[Node3D]=[]
	var arms:Array[Node3D]=[]
	var elbows:Array[Node3D]=[]
	for s in [-1,1]:
		var hip:=joint(body,Vector3(s*.093,.865,0))
		legs.append(hip)
		shell(hip,"shortleg",[[-.25,.071,.074,0],[-.21,.082,.083,0],[-.08,.100,.102,0],[.035,.10,.10,0]],Vector3.ZERO,shorts)
		shell(hip,"thigh",[[-.40,.058,.051,0],[-.32,.066,.059,0],[-.21,.078,.073,0]],Vector3.ZERO,skin)
		var knee:=joint(hip,Vector3(0,-.39,0))
		knees.append(knee)
		oval(knee,Vector3.ZERO,Vector3(.12,.134,.119),skin)
		shell(knee,"calf",[[-.35,.037,.045,0],[-.28,.043,.051,0],[-.15,.064,.066,-.009],[-.061,.059,.059,-.004],[.012,.052,.049,0]],Vector3.ZERO,jersey)
		shell(knee,"socktrim",[[-.075,.064,.064,0],[-.05,.062,.060,0]],Vector3.ZERO,trim)
		oval(knee,Vector3(0,-.365,.044),Vector3(.11,.083,.237),boot)
		oval(knee,Vector3(0,-.401,.048),Vector3(.115,.023,.24),Color("#1a2829"))
		var shoulder:=joint(body,Vector3(s*.218,1.367,0))
		shoulder.rotation.z=s*.16
		arms.append(shoulder)
		shell(shoulder,"sleeve",[[-.19,.065,.069,0],[-.15,.078,.08,0],[-.05,.091,.092,0],[.04,.064,.066,0]],Vector3.ZERO,jersey)
		shell(shoulder,"sleeveband",[[-.19,.066,.07,0],[-.163,.075,.077,0]],Vector3.ZERO,trim)
		shell(shoulder,"upperarm",[[-.30,.047,.046,0],[-.22,.056,.055,0],[-.18,.065,.06,0]],Vector3.ZERO,skin)
		var elbow:=joint(shoulder,Vector3(0,-.29,0))
		elbows.append(elbow)
		shell(elbow,"forearm",[[-.22,.032,.032,0],[-.16,.038,.038,0],[-.052,.053,.048,0],[.02,.051,.048,0]],Vector3.ZERO,skin)
		oval(elbow,Vector3(0,-.25,.008),Vector3(.072,.11,.050),skin)
	var shirt_number:=Label3D.new()
	shirt_number.font_size=64
	shirt_number.pixel_size=.0028
	shirt_number.outline_size=0
	shirt_number.modulate=Color.WHITE if side==0 else Color("#1b2940")
	shirt_number.position=Vector3(0,1.235,-.119)
	shirt_number.rotation.y=PI
	body.add_child(shirt_number)
	return {"body":body,"legs":legs,"knees":knees,"arms":arms,"elbows":elbows,"shirt_number":shirt_number}

static func pose(p:Dictionary,dt:float,speed:float,kicking:bool=false) -> void:
	var a:float=clampf(speed/6.0,0.0,1.0)
	var blend:float=minf(1,dt*15.0)
	for i in range(2):
		var wave:float=sin(p.phase+PI*i)
		p.legs[i].rotation.x=lerpf(p.legs[i].rotation.x,wave*.75*a,blend)
		p.knees[i].rotation.x=lerpf(p.knees[i].rotation.x,maxf(0,-wave)*1.12*a,blend)
		p.arms[i].rotation.x=lerpf(p.arms[i].rotation.x,-wave*.64*a,blend)
		p.elbows[i].rotation.x=lerpf(p.elbows[i].rotation.x,-.14-.8*a,blend)
	if kicking:
		p.legs[1].rotation.x=-.85*sin(clampf(p.kick_time/.3,0,1)*PI)
		p.knees[1].rotation.x=.12
	p.body.position.y=absf(sin(p.phase))*.045*a
