extends SceneTree
# Rebuild with Godot --headless --script res://scripts/grid24/BakeLandscape.gd
const OUT := "res://assets/songting24/"
var rng := RandomNumberGenerator.new()
var st := SurfaceTool.new()
var noise := FastNoiseLite.new()
var model := Node3D.new()

func rnd(a: float, b: float) -> float:
	return rng.randf_range(a,b)

func tri(a: Vector3,b: Vector3,c: Vector3,col: Color) -> void:
	var normal := (c-a).cross(b-a).normalized()
	if normal.length_squared()<0.1: return
	st.set_normal(normal)
	st.set_color(col.srgb_to_linear())
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color) -> void:
	tri(a,b,c,col)
	tri(c,d,a,col)

func finish(label: String) -> void:
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.92
	mesh.surface_set_material(0,mat)
	var group := MeshInstance3D.new()
	group.name = label
	group.mesh = mesh
	model.add_child(group)
	group.owner = model
	st.clear()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func lump(p: Vector3,r: Vector3,color: Color,n:=7) -> void:
	var rot := rnd(0,TAU)
	var top := p+Vector3(rnd(-0.26,0.26),1,rnd(-0.26,0.26))*r
	var bottom := p-Vector3.UP*r.y
	var lo: Array[Vector3]=[]
	var hi: Array[Vector3]=[]
	for i in n:
		var a := rot+TAU*i/n
		var v := Vector3(cos(a),0,sin(a))
		lo.append(p+r*(v*rnd(0.81,1.13)+Vector3.DOWN*rnd(0.08,0.38)))
		hi.append(p+r*(v*rnd(0.55,0.94)+Vector3.UP*rnd(0.32,0.71)))
	for i in n:
		var j := (i+1)%n
		tri(hi[i],hi[j],top,color.lightened(rnd(0.0,0.08)))
		quad(lo[i],lo[j],hi[j],hi[i],color.darkened(rnd(0,0.14)))
		tri(lo[j],lo[i],bottom,color.darkened(0.24))

func box(p: Vector3,s: Vector3,col: Color) -> void:
	var x := Vector3.RIGHT*s.x*0.5
	var z := Vector3.BACK*s.z*0.5
	var y := Vector3.UP*s.y*0.5
	var ring := [p-x-z,p+x-z,p+x+z,p-x+z]
	quad(ring[0]+y,ring[1]+y,ring[2]+y,ring[3]+y,col)
	for i in 4:
		quad(ring[i]-y,ring[(i+1)%4]-y,ring[(i+1)%4]+y,ring[i]+y,col.darkened(0.15))

func bank(x: float) -> float:
	return 92.3+1.9*sin(x*0.078)+1.25*cos(x*0.162)

func ground(x: float,z: float) -> Vector3:
	var edge := maxf(absf(x),absf(z))
	var h := smoothstep(84.0,97.0,edge)*(0.85+noise.get_noise_2d(x,z)*1.7)
	if z>84:
		h = lerpf(h,-1.6,1-smoothstep(3.3,5.5,absf(z-bank(x))))
	return Vector3(x,h,z)

func meadow_tint(p: Vector3) -> Color:
	if p.y < -0.16:
		return Color("9b9e62").srgb_to_linear()
	var broad := noise.get_noise_2d(p.x, p.z)
	var fine := noise.get_noise_2d(p.x * 3.7, p.z * 3.7)
	var t := clampf(0.49 + broad * 0.70 + fine * 0.14, 0.0, 1.0)
	return Color("518e53").lerp(Color("b1c65c"), t).srgb_to_linear()

func meadow_face(a: Vector3, b: Vector3, c: Vector3) -> void:
	st.set_normal((c-a).cross(b-a).normalized())
	for point in [a,b,c]:
		st.set_color(meadow_tint(point))
		st.add_vertex(point)

func build_ground() -> void:
	for i in range(-100,100):
		for j in range(-100,100):
			var a := ground(i,j)
			var b := ground(i+1,j)
			var c := ground(i+1,j+1)
			var d := ground(i,j+1)
			meadow_face(a,b,c)
			meadow_face(c,d,a)
	finish("Meadow")
	for side in 4:
		for i in range(-100,100):
			var a := Vector3(i,0,-100).rotated(Vector3.UP,side*PI/2)
			var b := Vector3(i+1,0,-100).rotated(Vector3.UP,side*PI/2)
			a=ground(a.x,a.z)
			b=ground(b.x,b.z)
			quad(a,b,Vector3(b.x,-3,b.z),Vector3(a.x,-3,a.z),Color("756d4c"))
			quad(Vector3(a.x,-3,a.z),Vector3(b.x,-3,b.z),Vector3(b.x,-4,b.z),Vector3(a.x,-4,a.z),Color("494739"))
	finish("Earth")
	for x in range(-100,100):
		var a := Vector3(x,-0.48,bank(x))
		var b := Vector3(x+1,-0.48,bank(x+1))
		var w := Vector3.BACK*5.1
		quad(a-w,b-w,b+w,a+w,Color("489b95"))
		for k in 2:
			var p := a+Vector3(0,0.03,rnd(-3.6,3.6))
			tri(p,p+Vector3(rnd(0.3,2.1),0,0.08),p+Vector3.BACK*0.14,Color("a7d8ba"))
	finish("SouthCreek")
	for x in [-54,42]:
		var center := Vector3(x,0,bank(x))
		for i in range(-8,9):
			var p := center+Vector3(0,1.5-0.019*i*i,i*0.84)
			box(p,Vector3(4.0,0.52,0.86),Color("c5b99b"))
			for side in [-1,1]:
				var rail := p+Vector3(1.87*side,0.82,0)
				box(rail,Vector3(0.22,0.22,0.86),Color("9b4630"))
				if i%2==0:
					box(rail,Vector3(0.26,1.25,0.26),Color("873827"))
					box(rail+Vector3.UP*0.67,Vector3(0.35,0.15,0.35),Color("dfa945"))
			if absi(i)==4: box(p-Vector3.UP*1.4,Vector3(3.8,2.8,0.8),Color("827d68"))
	finish("VermilionBridges")

func wood(p: Vector3,s: float,col: Color) -> void:
	box(p+Vector3.UP*s*0.42,Vector3(0.11,0.95,0.11)*s,Color("694729"))
	for k in 4:
		var a := k*2.09
		var off := Vector3(cos(a)*0.30,rnd(0.49,0.68),sin(a)*0.30) if k<3 else Vector3(0,0.81,0)
		lump(p+off*s,Vector3(0.51,0.25,0.50)*s,col.lightened(0.04*k),7)

func border() -> void:
	for i in 58:
		var x := rnd(-94,94)
		var z := rnd(-95,-91)
		if i%2:
			z = x
			x = rnd(-95,-91)
		var high := 1.8 + smoothstep(146,188,-x-z)*rnd(4,9)
		lump(Vector3(x,0,z),Vector3(rnd(3,6),high,rnd(3,6)),Color("83877d").lerp(Color("b5ac8e"),rnd(0,0.7)))
	finish("JadeRidge")
	var palette := ["14503d","176047","29734a","619243","9eb94f","eda633","d55c25"]
	for i in 405:
		var x := rnd(-96,96)
		var z := rnd(87.7,96.6)*(1 if i%2 else -1)
		if i%3:
			var temp := z
			z = x
			x = temp
		if z>84: continue
		var p := ground(x,z)
		var s := minf(rnd(2.2,7.8), (maxf(absf(x),absf(z))-84.0)*1.13)
		var idx := clampi(int(2.8+noise.get_noise_2d(x*1.35,z*1.35)*6+rnd(-1,1)),0,6)
		if idx > 3:
			s *= 0.78
		wood(p,s,Color(palette[idx]))
	finish("Grove")
	for i in 1150:
		var x := rnd(-98,98)
		var z := rnd(85.5,98)*(1 if i%2 else -1)
		if i%3:
			var temp := z
			z = x
			x = temp
		if z>84 and (absf(z-bank(x))<4.4 or absf(x+54)<3 or absf(x-42)<3): continue
		var p := ground(x,z)
		var s := minf(rnd(0.55,2.6),maxf(absf(x),absf(z))-84.1)
		if i%4==0:
			lump(p,Vector3(0.95,0.73,0.88)*s,Color("989783"),6)
		else:
			lump(p,Vector3(0.9,0.63,0.8)*s,Color("659339").lerp(Color("a4b039"),rnd(0,1)),5)
			if i%2==0:
				for j in 5:
					lump(p+Vector3(rnd(-0.4,0.4),0.53,rnd(-0.4,0.4))*s,Vector3.ONE*0.15,Color("ffe19d"),4)
	finish("Garden")

func _initialize() -> void:
	rng.seed=24091409
	noise.seed=1409
	noise.frequency=0.038
	noise.fractal_octaves=3
	model.name="Songting24"
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	build_ground()
	border()
	DirAccess.make_dir_recursive_absolute(OUT)
	var scene := PackedScene.new()
	scene.pack(model)
	var err := ResourceSaver.save(scene,OUT+"Landscape24.scn",ResourceSaver.FLAG_COMPRESS)
	print("Saved ",model.get_child_count()," mesh groups: ",err)
	model.free()
	quit(err)
