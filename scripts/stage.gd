extends Control
const cover = preload("res://art/cover.png")
const places = preload("res://art/places.png")
const extra = preload("res://art/extra.png")
const people = preload("res://art/faces.png")
const items = preload("res://art/items.png")
const Cinema = preload("cinema.gd")
var film = Cinema.new()
var chapter = 1
var face_age = 0.0
var clicker = AudioStreamPlayer.new()
var actors = {}
const titles = ["Квартира № 6","Третий этаж","Шоссе Радистов","Просека","Радиоузел","Аппаратная","Последний рейс","Пешеходный мост","Дикторская","Приёмный покой","Слуховой кабинет","Зал ожидания","Второй путь","Камера хранения","Телестудия"]
var loc = -1
var prev = -1
var face = -1
var old_face = -1
var blend = 1.0
var emotion = 1.0
var clock = 0.0
var age = 0.0
var offset = Vector2.ZERO
var tracks = {}
var quiet = false
var lamp = false
var cold = false
var shade = GradientTexture2D.new()
var mist = GradientTexture2D.new()
var portrait = GradientTexture2D.new()
var flake = []
var layers = []

func _ready():
	mouse_filter = MOUSE_FILTER_IGNORE
	var ink = Shader.new()
	ink.code = """
shader_type canvas_item;
uniform sampler2D sheet : source_color, filter_linear;
uniform vec2 cell;
void fragment() {
	vec2 uv = mix(vec2(.006),vec2(.994),UV);
	vec3 col = texture(sheet,(cell+uv)/vec2(3.0,2.0)).rgb;
	float side = min(UV.x,1.0-UV.x);
	float rim = smoothstep(0.0,0.19,side) * smoothstep(0.0,0.11,UV.y);
	float mask = mix(smoothstep(.02,.16,col.r),1.,smoothstep(.0,.32,side)*smoothstep(.0,.35,UV.y));
	float base = 1.-smoothstep(.61,.95,UV.y);
	COLOR *= vec4(col,rim*mask*base);
}"""
	for i in 2:
		var layer = ColorRect.new()
		layer.mouse_filter = MOUSE_FILTER_IGNORE
		layer.material = ShaderMaterial.new()
		layer.material.shader = ink
		layer.material.set_shader_parameter("sheet",people)
		add_child(layer)
		layers.append(layer)
	add_child(clicker)
	clicker.stream = preload("res://sound/locker.ogg")
	clicker.volume_db = -12
	for n in ["wind","score","wood","steps","buzz","hinges","snow","locker","night","train"]:
		var a = AudioStreamPlayer.new()
		a.stream = load("res://sound/"+n+(".wav" if n=="snow" else ".ogg"))
		add_child(a)
		tracks[n] = a
		if n in ["wind","score","night"]:
			a.volume_db = -40
			a.stream.loop = true
			if n!="night": a.play()
	for i in 145:
		flake.append(Vector3(randf(),randf(),randf()))
	shade.gradient = Gradient.new()
	shade.gradient.colors = [Color("01030600"),Color("050709fa")]
	shade.fill_from = Vector2(0,0)
	shade.fill_to = Vector2(0,1)
	mist.gradient = Gradient.new()
	mist.gradient.colors = [Color("d4deea32"),Color("a7a7a700")]
	mist.fill = GradientTexture2D.FILL_RADIAL
	mist.fill_from = Vector2(.5,.5)
	mist.fill_to = Vector2(.5,0)
	portrait.gradient = Gradient.new()
	portrait.gradient.colors = [Color("040505fa"),Color("04050500")]
	portrait.fill_from = Vector2(0,0)
	portrait.fill_to = Vector2(1,0)

func click():
	clicker.play()
	get_tree().create_timer(.12).timeout.connect(clicker.stop)

func playing():
	return film.texture!=null

func show_scene(id, who=-1, silent=false, sound="",book=1):
	chapter = int(book)
	if id==-1:
		film.texture = null
		for fx in ["train","snow","hinges","locker"]: tracks[fx].stop()
	if chapter==2 and not tracks.night.playing: tracks.night.play()
	if sound in Cinema.CUTS: sound = film.play(sound)
	quiet = silent
	if loc != id:
		prev = loc
		loc = int(id)
		blend = 0
		age = 0
	if face != who:
		face_age = 0
		old_face = face
		face = int(who)
		emotion = 0
	if sound in tracks:
		tracks[sound].volume_db = {"steps":29,"wood":13,"buzz":11,"hinges":0,"snow":-10,"train":0,"locker":-5}[sound]
		tracks[sound].play()

func _process(d):
	clock += d
	age += d
	face_age += d
	film.tick(d)
	blend = minf(1,blend+d*1.35)
	emotion = minf(1,emotion+d*2.7)
	offset = offset.lerp((get_local_mouse_position()/size-Vector2(.5,.5)).limit_length(.7),minf(d*2,1))
	tracks.wind.volume_db = move_toward(tracks.wind.volume_db,-75 if quiet else (10 if loc in [2,3,4,7,12] else 0),d*40)
	tracks.score.volume_db = move_toward(tracks.score.volume_db,-75 if quiet or chapter==2 else (-7 if loc == -1 else -14),d*40)
	tracks.night.volume_db = move_toward(tracks.night.volume_db,-75 if quiet or chapter!=2 else 6,d*45)
	if chapter!=2 and tracks.night.volume_db<=-72: tracks.night.stop()
	actor(layers[0],old_face,1-emotion)
	actor(layers[1],face,emotion)
	queue_redraw()

static func tile(id,is_face=false):
	var img = AtlasTexture.new()
	img.atlas = people if is_face else items
	img.region = Rect2(int(id)%2*627+4,floori(id/2.0)*627+4,619,619)
	if id>=4 and not is_face:
		img.atlas = preload("res://art/evidence.png")
		img.region = Rect2(int(id)%2*630+6,floori((id-4)/2.0)*623+6,617,610)
	img.filter_clip = true
	return img

static func location(id):
	var tex = AtlasTexture.new()
	if id<0:
		tex.atlas = cover
		tex.region = Rect2(Vector2.ZERO,cover.get_size())
	elif id<6:
		tex.atlas = places
		tex.region = Rect2(id%2*627+4,floori(id/2.0)*418+5,619,408)
	else:
		tex.atlas = extra if id<9 else (preload("res://art/night.png") if id<12 else preload("res://art/rail.png"))
		tex.region = Rect2(6,[7,520,1031][id%3],1012,494)
	tex.filter_clip = true
	return tex

var cache = {}
func backdrop(id,alpha):
	if not id in cache: cache[id] = location(id)
	var tex = cache[id].atlas
	var src = cache[id].region
	var dim = src.size*maxf(size.x/src.size.x,size.y/src.size.y)*(1.032+.045*(1-exp(-age/15.0)))
	var p = (size-dim)*.5+Vector2(7*sin(clock*.085),4*cos(clock*.12))-offset*12
	var light = .97+.024*sin(clock*1.76)
	if id in [0,1,5,8,9,10,13,14]: light -= .16*pow(maxf(0,sin(clock*2.4)),22)*absf(sin(clock*29))
	draw_texture_rect_region(tex,Rect2(p,dim),src,Color(light*.96,light*.98,light,alpha))

	if id==10:
		Cinema.static_lines(self,Rect2(p+dim*Vector2(.378,.29),dim*Vector2(.258,.414)),clock,alpha)

func actor(layer,id,a):
	layer.visible = id>=0 and a>0 and not playing()
	if not layer.visible: return
	var side = size.y*.735
	layer.position = Vector2(size.x*.71-side*.5,size.y*.045+3*sin(clock*1.4))+offset*9
	layer.size = Vector2.ONE*side
	layer.modulate.a = a
	var person = floori(id/2.0)
	if not person in actors: actors[person] = load("res://art/"+["vera","lev","dasha"][person]+".png")
	var phase = fposmod(face_age,6.6)
	var cel = 0
	if id%2==1:
		cel = 3 if face_age<.17 else (4 if face_age<.48 or phase>5.85 else 5)
	else:
		if phase>=2.2 and phase<2.53: cel = [1,2,2,1][mini(3,int((phase-2.2)*12))]
		elif phase>4.5 and phase<5.7: cel = 3
	var breath = sin(clock*1.65)
	layer.position.y -= 2*breath
	layer.size.y += 3*breath
	if layer.get_meta("person",-1)!=person:
		layer.material.set_shader_parameter("sheet",actors[person])
		layer.set_meta("person",person)
	layer.material.set_shader_parameter("cell",Vector2(cel%3,floori(cel/3.0)))

func _draw():
	if blend<1: backdrop(prev,1)
	backdrop(loc,smoothstep(0,1,blend))
	var w = size.x
	var h = size.y
	if loc in [-1,2,3,4,7,12]:
		for i in 3:
			draw_texture_rect(mist,Rect2(w*(sin(clock*.09+i*2)*.7-.35),h*(.2+.11*i),w*1.6,h*.5),false)
		for f in flake:
			var p = Vector2(fposmod(f.x*w+clock*(12+f.z*22)+14*sin(clock+f.y*65),w),fposmod(f.y*h+clock*(20+f.z*72),h))
			if loc != -1 or p.x>w*.54:
				draw_circle(p,0.65+1.6*f.z,Color(1,1,1,.23+f.z*.48),true,-1,true)
	else:
		draw_texture_rect(portrait,Rect2(-w*.26+sin(clock*.24)*90,0,w*.85,h),false,Color(1,1,1,.62))
	if lamp and loc in [4,5]: draw_circle(Vector2(w*.48,h*.34),4,Color(.95,.25,.13,.65+.34*sin(clock*3)))
	if cold and loc in [1,7]: draw_rect(Rect2(Vector2.ZERO,size),Color(.25,.39,.5,.18))
	if loc == -1: draw_texture_rect(portrait,Rect2(0,0,w*.68,h),false)
	draw_texture_rect(shade,Rect2(0,h,w,-h*.26),false,Color(1,1,1,.87))
	draw_texture_rect(shade,Rect2(0,h*.48,w,h*.46),false)
	draw_rect(Rect2(0,h*.94,w,h*.061),Color("050709fa"))

	film.draw(self)

func _exit_tree():
	for a in tracks.values():
		a.stop()
		a.stream = null
