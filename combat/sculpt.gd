extends RefCounted

# Flat-shaded, vertex-coloured geometry. Each moving joint is a single mesh,
# even when it contains several dozen different shapes and colours.
var vertices:=PackedVector3Array()
var normals:=PackedVector3Array()
var colours:=PackedColorArray()
static var lit:StandardMaterial3D
static var light:StandardMaterial3D

func tri(a:Vector3,b:Vector3,c:Vector3,tint:Color):
	var normal:Vector3=(c-a).cross(b-a).normalized()
	if normal.length_squared()<.2: return
	for pt in [a,b,c]:
		vertices.append(pt)
		colours.append(tint)
		normals.append(normal)

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color):
	tri(a,b,c,tint)
	tri(a,c,d,tint)

func join(a:Vector3,b:Vector3,r1:float,r2:float,hue:Color,sides:int=7,ratio:float=1.0):
	var direction:Vector3=(b-a).normalized()
	if direction.length_squared()<.1: return
	var normal:Vector3=Vector3.RIGHT if absf(direction.x)<.95 else Vector3.FORWARD
	var u:=direction.cross(normal).normalized()
	var v:=u.cross(direction)
	var last:=v
	for i in range(1,sides+1):
		var angle:float=TAU*i/sides
		var point:=v*cos(angle)+u*sin(angle)*ratio
		var a1:=a+last*r1
		var a2:=a+point*r1
		var b1:=b+last*r2
		var b2:=b+point*r2
		quad(a1,b1,b2,a2,hue)
		if r1>0: tri(a,a1,a2,hue)
		if r2>0: tri(b,b2,b1,hue)
		last=point

func gem(c:Vector3,r:Vector3,hue:Color,n:int=7):
	var up:=Vector3.UP*r.y
	join(c-up,c,0,r.x,hue,n,r.z/r.x)
	join(c,c+up,r.x,0,hue,n,r.z/r.x)

# Smooth, high-density ellipsoid. The angular armour and gems keep crisp edges.
func surface_point(c:Vector3,r:Vector3,latitude:float,longitude:float)->Vector3:
	return c+Vector3(r.x*cos(latitude)*cos(longitude),r.y*sin(latitude),r.z*cos(latitude)*sin(longitude))

func curved_tri(a:Vector3,b:Vector3,d:Vector3,c:Vector3,r:Vector3,hue:Color):
	if (b-a).cross(d-a).length_squared()<.0000000001: return
	var face:Vector3=(d-a).cross(b-a)
	if face.dot((a+b+d)/3.0-c)<0:
		var swap=b
		b=d
		d=swap
	for p in [a,b,d]:
		var delta:Vector3=p-c
		vertices.append(p)
		normals.append(Vector3(delta.x/(r.x*r.x),delta.y/(r.y*r.y),delta.z/(r.z*r.z)).normalized())
		colours.append(hue)

func body(c:Vector3,r:Vector3,hue:Color,n:int=8):
	var rings:int=maxi(10,n+2)
	var segments:int=maxi(24,n*3)
	for j in range(rings):
		var low:float=-PI/2+PI*j/rings
		var high:float=-PI/2+PI*(j+1)/rings
		for i in range(segments):
			var a:float=TAU*i/segments
			var b:float=TAU*(i+1)/segments
			var p=surface_point(c,r,low,a)
			var q=surface_point(c,r,low,b)
			var u=surface_point(c,r,high,a)
			var v=surface_point(c,r,high,b)
			curved_tri(p,u,v,c,r,hue)
			curved_tri(p,v,q,c,r,hue)

func finish(parent:Node3D,unlit:bool=false)->MeshInstance3D:
	if not lit:
		lit=StandardMaterial3D.new()
		lit.vertex_color_use_as_albedo=true
		lit.cull_mode=BaseMaterial3D.CULL_DISABLED
		lit.roughness=.86
		light=lit.duplicate()
		light.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var arrays:Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colours
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var part:=MeshInstance3D.new()
	part.mesh=mesh
	part.material_override=light if unlit else lit
	parent.add_child(part)
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if unlit else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return part
