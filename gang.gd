@tool
extends Node3D

const Kit = preload("res://bentuk.gd")
const I = Kit.INK
const S = Kit.STEEL
const A = Kit.GOLD
const C = Kit.MINT
const P = Kit.PINK
const W = Kit.IVORY
const ASPAL = preload("res://material/Aspal.tres")
const BATA = preload("res://material/Bata.tres")
const BETON = preload("res://material/Beton.tres")
const LOGAM = preload("res://material/Logam.tres")
var k = Kit.new()
var detail = preload("res://detail_gang.gd").new()


@export_group("Permukaan bercahaya")
## Warna permukaan dan huruf. Warna sorot diatur terpisah pada node Lampu.
@export_color_no_alpha var cyan := Color("25ddff"):
	set(value):
		cyan = value
		update_palette()
## Warna permukaan dan huruf. Warna sorot diatur terpisah pada node Lampu.
@export_color_no_alpha var magenta := Color("ff39bb"):
	set(value):
		magenta = value
		update_palette()
## Warna permukaan dan huruf. Warna sorot diatur terpisah pada node Lampu.
@export_color_no_alpha var hangat := Color("ffad56"):
	set(value):
		hangat = value
		update_palette()
## Pengali emisi gang, tanpa mengubah energi lampu atau warna kurir.
@export_range(0.0, 2.0, 0.01) var emisi := 0.85:
	set(value):
		emisi = value
		update_palette()

func update_palette():
	if not is_instance_valid(k):
		return
	var colors = {C:cyan, P:magenta, A:hangat}
	for mat in k.materials.values():
		if mat.emission_enabled:
			var hue = mat.get_meta("hue")
			mat.albedo_color = colors.get(hue,Color(hue))
			mat.emission = mat.albedo_color
			mat.emission_energy_multiplier = mat.get_meta("energy") * emisi
	for label in k.find_children("*","Label3D",true,false):
		var hue = label.get_meta("hue")
		label.modulate = colors.get(hue,Color(hue))

func _ready():
	add_child(k)
	detail.name = "Detail"
	add_child(detail)
	street()
	for s in [-1,1]:
		k.solid(s*2.25,5,0,0.5,10,30)
		for j in 6:
			var g = k.group(Vector3(s*2,0,12.5-5*j),-s*PI/2)
			shop(g,j+(6 if s>0 else 0))
		if s > 0:
			gate(k.group(Vector3(0,0,15),PI),s)
	junction()
	cart(k.group(Vector3(1.15,0,8.85),-0.16))
	signboard(-1,8.45,"KOPI",C)
	signboard(1,5.2,"CUCI",P)
	signboard(-1,0.2,"RADIO",A)
	signboard(1,-4.9,"BUKU",C)
	signboard(-1,-9.8,"MIE",P)
	for z in [8,1,-6,-12]:
		wires(z)
	detail.build()
	update_palette()

func street():
	k.solid(0,-0.15,0,4,0.3,30)
	k.box(0,-0.19,0,4.2,0.3,30,I)
	k.box(0,-0.05,0,3.19,0.1,30,S,0,0.011).material_override = ASPAL
	for j in 30:
		for s in [-1,1]:
			k.box(s*1.8,-0.04,14.5-j,0.4,0.09,0.99,S).material_override = BETON
			k.box(s*1.52,0.002,14.5-j,0.025,0.005,0.89,"e6ad47")
			if j%5==2:
				for n in 9:
					k.box(s*1.76,0.005,14.18-j+n*0.08,0.22,0.006,0.039,I)
	for z in [6,-4,-10]:
		for s in [-1,1]:
			for j in 2:
				k.box(s*0.14,0.003,z+j*0.23,0.32,0.004,0.05,"d7be7e").rotation.y = -s*0.48

func shop(g,j):
	var hue = [A,C,P,A,C,P,P,A,P,C,C,A][j]
	var wall = ["485264","245061","603951","374058"][j%4]
	var title = ["BENGKEL","KOPI BRAGA","SERVIS • 24","RADIO","WARUNG","BAKMI","APOTEK","DAPUR EMA","LAUNDRY","STUDIO","BUKU BEKAS","CILOK"][j]
	var h = 10 + j%3*2
	g.box(0,h/2.0,-0.26,5,h,0.52,wall).material_override = BATA if j%3!=2 else BETON
	g.box(0,0.4,0,4.97,0.8,0.1,I).material_override = BETON
	g.solid(0,1.32,0.09,4.98,2.64,0.18)
	# Door with transom, kick plate, handle and number.
	g.box(-1.3,1.19,0.055,1.25,2.38,0.14,I)
	g.box(-1.3,1.13,0.12,1.04,2.21,0.06,S)
	g.box(-1.3,1.57,0.151,0.82,1.13,0.04,I)
	g.words(-1.3,1.56,0.177,"%02d" % (j+1),0.24,hue)
	g.box(-1.3,2.26,0.14,1,0.04,0.05,hue,2)
	g.box(-0.91,0.92,0.19,0.035,0.28,0.07,W)
	for n in 4:
		g.box(-1.3,0.28+n*0.065,0.155,0.75,0.028,0.025,I)
	g.box(0.72,1.36,0.06,2.34,1.58,0.15,I)
	if j%3==0:
		rolling_door(g, floori(j / 3.0))
	else:
		for n in 4:
			if j == 5:
				g.box(-0.09+n*0.54,1.36,0.13,0.5,1.38,0.05,"783f60",0.10)
			else:
				g.box(-0.09+n*0.54,1.36,0.13,0.5,1.38,0.05,hue,0.58)
		if j == 5:
			g.box(0.72,1.36,0.175,1.46,0.41,0.028,"372739")
			g.words(0.72,1.38,0.196,"MIE KOCOK",0.19,"f9dbb4")
			g.words(0.72,0.79,0.17,"DAPUR  •  BRAGA",0.095,"e8c7bf")
		for n in 7:
			g.box(0.72,2.01-n*0.077,0.165,2.2,0.037,0.04,wall)
		g.box(0.72,1,0.16,2.19,0.048,0.04,I)
	g.box(0.72,2.39,0.08,2.35,0.39,0.16,I)
	g.words(0.72,2.39,0.17,title,0.23)
	# Projecting striped awning.
	var depth = 0.72 if j%2 else 0.52
	g.solid(0,2.83,depth/2,3.97,0.28,depth)
	g.box(0,2.86,depth/2,3.98,0.14,depth,I).rotation.x = 0.16
	for n in 14:
		g.box(-1.82+n*0.28,2.76,depth,0.28,0.17,0.065,wall if n%2 else S)
	g.box(0,2.69,depth,3.87,0.022,0.07,hue,3)
	for x in [2.12,2.31]:
		g.tube(Vector3(x,0,0.1),Vector3(x,9,0.1),0.062,"935c47" if x<2.2 else S).material_override = LOGAM
		for y in [0.4,2,3.6,5,7]:
			g.box(x,y,0.1,0.17,0.08,0.18,I)
	for y in [4.6,7.6]:
		g.box(0,y-1.05,0.12,4,0.2,0.32,S)
		for n in 6:
			var x = -1.55+n*0.62
			g.box(x,y,0.02,0.61,1.92,0.1,I)
			g.box(x,y,0.08,0.5,1.73,0.055,W if (n+j)%5<2 else I,0.51)
			g.box(x,y+0.46,0.12,0.56,0.055,0.04,wall)
	# Outdoor AC and grille.
	g.solid(-1,3.38,0.32,1.1,0.58,0.48)
	g.solid(0,3.55,0.12,4,0.2,0.32)
	g.box(-1,3.38,0.32,1.1,0.58,0.42,"858799")
	for n in 7:
		g.box(-1,3.18+n*0.063,0.53,0.93,0.032,0.04,I)
	detail.shop(g,j)

func rolling_door(g, index: int):
	var names := ["BUBUT CIKAPUNDUNG", "GELOMBANG BRAGA", "RACIK PRIANGAN", "RUPA CIBADAK"]
	var colors := ["789794", "ac8067", "9b9a67", "8290a9"]
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://material/pintu_lipat.gdshader")
	paint.set_shader_parameter("logam", preload("res://textures/rusty_metal_06_Diffuse.jpg"))
	paint.set_shader_parameter("cat", Color(colors[index]))
	for n in 16:
		var slat = g.box(0.72,0.69+n*0.089,0.14,2.18,0.086,0.06,S)
		slat.material_override = paint
		slat.set_layer_mask_value(3, true)
	g.words(0.72,1.39,0.18,names[index],0.157)
	# Local z=0 is the brick face. The plate and arm overlap at each joint.
	g.box(0.72,2.17,0.012,0.14,0.072,0.044,I,0,0.008)
	g.box(0.72,2.17,0.106,0.074,0.038,0.182,S,0,0.008)
	g.box(0.72,2.17,0.19,0.20,0.054,0.096,I,0,0.01)
	g.box(0.72,2.144,0.196,0.158,0.014,0.064,"ffdb9e",1.5,0.005)
	var lamp := SpotLight3D.new()
	g.add_child(lamp)
	lamp.position = Vector3(0.72,2.13,0.23)
	lamp.rotation.x = deg_to_rad(-82)
	lamp.light_color = Color("ffdaaa")
	lamp.light_energy = 1.25
	lamp.spot_range = 1.85
	lamp.spot_angle = 51
	lamp.light_specular = 0.18
	lamp.light_volumetric_fog_energy = 0
	lamp.light_cull_mask = 4

func signboard(s,z,caption,hue):
	var g = k.group(Vector3(s*1.19,3.55,z))
	g.solid(0,0,0,0.68,2.1,0.22)
	g.box(0,0,0,0.68,2.1,0.22,I,0,0.1)
	for y in [-0.66,0.66]:
		g.box(s*0.51,y,0,0.6,0.09,0.1,S)
	for a in [0,PI]:
		var face = g.group(Vector3.ZERO,float(a))
		face.box(0,0,0.11,0.6,2,0.05,hue,3)
		face.box(0,0,0.14,0.54,1.94,0.04,I)
		var gap = 1.72/caption.length()
		for n in caption.length():
			face.words(0,0.86-(n+0.5)*gap,0.17,caption[n],minf(0.47,gap*1.08),hue)

func wires(z):
	for line in 3:
		var prev = Vector3.ZERO
		for n in 13:
			var t = n/12.0
			var p = Vector3(t*4-2,4.1+line*0.8-sin(t*PI)*0.44,z+t*(line-1)*1.6)
			if n>0:
				k.tube(prev,p,0.017,I)
			if line==0 and n in [3,6,9]:
				k.pill(p.x,p.y-0.18,p.z,0.093,0.3,A,4)
				for dy in [0.04,0.32]:
					k.box(p.x,p.y-dy,p.z,0.15,0.065,0.15,I)
			prev = p

func junction():
	var g = k.group(Vector3(0,0,-15))
	g.name = "SimpangCikapundung"
	# Overlap both side walls so diagonal movement cannot slip past the curb.
	g.solid(0,3,-0.2,5,6,0.4)
	g.box(0,-0.12,-4.5,78,0.22,9,"283344").material_override = ASPAL
	g.box(0,0.01,-10.1,78,0.22,2.2,"576477").material_override = BETON
	for x in range(-32,33,5):
		g.box(x,0.002,-4.5,2.3,0.015,0.09,"d7b76d")
	for i in 9:
		g.box(1.9,0.004,-0.65-i*0.93,1.65,0.014,0.36,"c1bca9")
	for x in [-1.55,1.55]:
		g.pill(x,0.41,0.16,0.09,0.82,S)
		g.box(x,0.65,0.16,0.16,0.065,0.16,A,0.6)
	city_blocks(g)
	shelter(g)
	for x in [-4.0,5.2]:
		var z := -8.85 if x < 0 else -2.8
		g.box(x,2.3,z,0.10,4.6,0.11,"506172")
		g.box(x,0.25,z,0.22,0.5,0.22,S)
		g.box(x,4.58,z+0.46,0.09,0.10,1.02,S)
		g.box(x,4.54,z+1.04,0.58,0.12,0.56,I)
		g.box(x,4.47,z+1.04,0.47,0.035,0.42,W,3.1)
		junction_light(g,Vector3(x,4.42,z+1.04),"ffcf99",6.8,7.5)
	var probe := ReflectionProbe.new()
	probe.size = Vector3(25,8,10)
	probe.box_projection = true
	probe.position = Vector3(0,2.5,-5.25)
	probe.origin_offset = Vector3(0,-1.55,0)
	probe.cull_mask = 1
	probe.intensity = 0.88
	g.add_child(probe)
	var mist := FogVolume.new()
	mist.size = Vector3(84,38,55)
	var fog := ShaderMaterial.new()
	fog.shader = preload("res://material/kabut_simpang.gdshader")
	mist.material = fog
	g.add_child(mist)
	mist.position = Vector3(0,13,-28.5)

func junction_light(g, pos: Vector3, color_hex: String, energy: float, reach: float):
	var source := OmniLight3D.new()
	source.light_color = Color(color_hex)
	source.light_energy = energy
	source.omni_range = reach
	source.light_volumetric_fog_energy = 0.0
	source.position = pos
	g.add_child(source)

func shelter(g):
	# Raised waiting platform with cantilever roof, windbreak and bench.
	g.box(0,0.17,-10.53,6.7,0.18,2.42,"718193")
	g.box(0,0.24,-9.37,6.48,0.05,0.10,"d1ad67")
	g.box(0,2.70,-10.44,6.9,0.19,2.65,"516879")
	g.box(0,2.73,-9.14,6.9,0.35,0.12,"193342")
	g.box(0,2.57,-9.13,6.61,0.028,0.15,C,1.5)
	g.words(0,2.76,-9.064,"HALTE BRAGA",0.29,W)
	g.words(2.68,2.76,-9.064,"07",0.24,A)
	for x in [-2.94,0,2.94]:
		g.box(x,1.46,-11.44,0.11,2.5,0.12,"98a3ab")
		g.box(x,2.53,-10.55,0.085,0.12,1.88,S)
	for x in [-1.48,1.48]:
		g.box(x,1.47,-11.52,2.82,1.89,0.06,"324650")
		g.box(x,2.55,-10.34,1.64,0.045,0.20,W,2.8)
	for x in [-1.9,-0.1]:
		g.box(x,0.46,-10.78,0.12,0.42,0.48,S)
	g.box(-1.0,0.69,-10.78,3.18,0.11,0.54,"aa7859")
	g.box(-1.0,0.95,-10.98,3.18,0.26,0.07,"997054")
	g.box(1.78,1.46,-11.4,1.04,1.57,0.07,I)
	g.box(1.78,1.46,-11.34,0.94,1.46,0.035,"bdd6c7",0.42)
	g.words(1.78,1.94,-11.30,"RUTE  07",0.14,I)
	g.box(1.51,1.4,-11.30,0.036,0.67,0.014,"9c593d")
	for n in 3:
		g.box(1.51,1.08+n*0.32,-11.28,0.09,0.09,0.018,I)
		g.box(1.83,1.08+n*0.32,-11.28,0.41,0.026,0.018,S)
	junction_light(g,Vector3(-0.4,2.39,-10.46),"ffe0b2",3.4,5.5)
	junction_light(g,Vector3(2.35,2.48,-9.42),"8de6de",1.4,4.2)

func city_blocks(g):
	var facade := ShaderMaterial.new()
	facade.shader = preload("res://material/fasad_jauh.gdshader")
	var blocks_by_style := [[], [], [], []]
	for row in 3:
		for i in range(-5,6):
			var style := posmod(i+2*row,4)
			var height := 4.0+row*6.0+posmod(i*7+row*5,9)
			var x := i*7.4 + (3.6 if row==1 else 0.0)
			var z := -15.0-row*14-posmod(i*3,4)
			var width := 5.4+posmod(i,3)*0.6
			var dims := Vector3(width,height,5.5)
			blocks_by_style[style].append(Transform3D(Basis.from_scale(dims),Vector3(x,height/2,z)))
			var levels := 1 + int(style == 2)
			for level in levels:
				var roof_height := 0.52 + style*0.58
				width *= 0.72
				var roof_pos := Vector3(x+0.24*level,height+roof_height/2,z)
				var roof_scale := Vector3(width,roof_height,4.6-level)
				blocks_by_style[style].append(Transform3D(Basis.from_scale(roof_scale),roof_pos))
				height += roof_height
			if style == 2 or style == 3:
				g.tube(Vector3(x,height,z),Vector3(x,height+2.0,z),0.055,S)
				g.pill(x,height+2.0,z,0.085,0.17,"ff7654",1.8)
			elif row == 0:
				g.box(x,height-0.10,z,width+0.22,0.12,4.76,S)
	for style in blocks_by_style.size():
		city_blocks_batch(g,facade,blocks_by_style[style],style)
	# Sign faces sit just in front of their individual building facades.
	billboard(g,Vector3(-7.4,4.35,-13.12),6.0,"PASAR CIKAPUNDUNG",C)
	billboard(g,Vector3(7.4,7.55,-15.12),6.3,"SUARA PARAHYANGAN",P)
	billboard(g,Vector3(3.6,13.8,-26.08),6.35,"RADIO TANGKUBAN",A)

func city_blocks_batch(g, facade: ShaderMaterial, transforms: Array, style: int):
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = BoxMesh.new()
	batch.instance_count = transforms.size()
	for i in transforms.size():
		batch.set_instance_transform(i,transforms[i])
	var body := MultiMeshInstance3D.new()
	body.multimesh = batch
	body.material_override = facade
	body.set_instance_shader_parameter("gaya",float(style))
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(body)

func billboard(g, pos: Vector3, width: float, title: String, hue: String):
	var sign_group = g.group(pos)
	sign_group.box(0,0,0,width,1.34,0.20,I)
	sign_group.box(0,-0.55,0.11,width-0.18,0.09,0.04,hue,2.8)
	sign_group.box(-width*0.48,0,0.11,0.08,1.12,0.04,hue,2.1)
	sign_group.words(0,0.05,0.12,title,0.48,hue)

func gate(g,s):
	g.solid(0,2,-0.2,4,4,0.4)
	g.box(0,2,-0.22,4.2,4,0.4,I)
	for n in 2:
		g.box(n*1.4-0.7,1.4,-0.02,1.38,2.78,0.08,S).material_override = LOGAM
		g.box(n*3-1.5,1.4,0.04,0.058,2.78,0.08,C,4)
	g.words(0,3.36,0.04,"BRAGA" if s<0 else "BANDUNG",0.59)
	g.words(0,1.53,0.04,"07   /   BDG",0.24,C)
	for n in 5:
		var x = (n-2)*2.3
		var h = [14,10,19,13,17][n]
		g.box(x,h*0.5,-7,2.1,h,4,I)
		g.box(x,h,-7,1.44,0.38,3,P,3)
		for y in range(5,h):
			g.box(x,y,-4.99,1.68,0.13,0.05,C if n%2 else "998cff",1.6)

func cart(g):
	g.solid(0,1.02,0,1.12,2.04,1.78)
	g.box(0,0.61,0,0.94,0.58,1.56,"bf3422")
	g.box(0,0.33,0,0.99,0.1,1.6,I)
	g.box(0,0.96,0,1.08,0.12,1.72,"aca9a2")
	for s in [-1,1]:
		var wheel = g.group(Vector3(s*0.49,0.31,0))
		for pair in [[0.31,I],[0.24,S],[0.19,I],[0.06,A]]:
			var r = pair[0]
			wheel.pill(s*(0.31-r)*0.28,0,0,r,2*r,pair[1]).scale.x = 0.19
		for t in [-1,1]:
			g.box(s*0.44,1.37,t*0.73,0.048,0.78,0.048,W)
			g.box(s*0.39,0.2,t*0.68,0.05,0.4,0.05,I)
	g.box(0,1.82,0,1.13,0.32,1.8,"9c241e",0.4)
	g.box(0,2,0,1.18,0.07,1.85,A,2)
	g.box(0,1.65,0,1.1,0.038,1.76,W,3)
	g.words(0,1.82,0.91,"BATAGOR",0.19)
	g.words(-0.574,1.82,0,"BATAGOR  •  EMA",0.185).rotation.y = -PI/2
	g.words(0,0.62,0.792,"ASLI BANDUNG",0.109)
	g.box(0,0.47,0.79,0.78,0.025,0.022,A,1)
	g.box(0,1.06,0.42,0.72,0.08,0.48,I)
	for i in 5:
		for j in 3:
			g.box(i*0.125-0.25,1.15,j*0.13+0.29,0.12,0.105,0.116,"efac43").rotation.y = i+j
	g.pill(0,1.13,-0.37,0.28,0.56,S).scale.y = 0.57
	g.pill(0,1.26,-0.37,0.29,0.58,"c2c5cb").scale.y = 0.22
	g.pill(0,1.34,-0.37,0.045,0.09,I)
	for i in 2:
		g.pill(0.31-i*0.14,1.15,0.08,0.06,0.27,P if i else A)
	g.shadow(1.55,2.3)
