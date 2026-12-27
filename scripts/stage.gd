extends Control
const cover = preload("res://art/cover.png")
const places = preload("res://art/places.png")
const extra = preload("res://art/extra.png")
const people = preload("res://art/faces.png")
const items = preload("res://art/items.png")
const titles = ["Квартира № 6","Третий этаж","Шоссе Радистов","Просека","Радиоузел","Аппаратная","Последний рейс","Пешеходный мост","Дикторская"]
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

func _ready():
	mouse_filter = MOUSE_FILTER_IGNORE
	for n in ["wind","score","wood","steps","buzz"]:
		var a = AudioStreamPlayer.new()
		a.stream = load("res://sound/"+n+".ogg")
		add_child(a)
		tracks[n] = a
		if n in ["wind","score"]:
			a.volume_db = -40
			a.stream.loop = true
			a.play()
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

func show_scene(id, who=-1, silent=false, sound=""):
	quiet = silent
	if loc != id:
		prev = loc
		loc = int(id)
		blend = 0
		age = 0
	if face != who:
		old_face = face
		face = int(who)
		emotion = 0
	if sound in tracks:
		tracks[sound].volume_db = {"steps":29,"wood":13,"buzz":11}[sound]
		tracks[sound].play()

func _process(d):
	clock += d
	age += d
	blend = minf(1,blend+d*1.35)
	emotion = minf(1,emotion+d*2.7)
	offset = offset.lerp((get_local_mouse_position()/size-Vector2(.5,.5)).limit_length(.7),minf(d*2,1))
	tracks.wind.volume_db = move_toward(tracks.wind.volume_db,-75 if quiet else (10 if loc in [2,3,4,7] else 0),d*40)
	tracks.score.volume_db = move_toward(tracks.score.volume_db,-75 if quiet else (-7 if loc == -1 else -14),d*40)
	queue_redraw()

static func tile(id,is_face=false):
	var img = AtlasTexture.new()
	img.atlas = people if is_face else items
	img.region = Rect2(int(id)%2*627+4,floori(id/2.0)*627+4,619,619)
	img.filter_clip = true
	return img

func backdrop(id,alpha):
	var tex = cover if id < 0 else (places if id < 6 else extra)
	var src = Rect2(Vector2.ZERO,tex.get_size())
	if id in range(6): src = Rect2(id%2*627+4,floori(id/2.0)*418+5,619,408)
	if id>=6: src = Rect2(4,[4,518,1028][id-6],1016,498)
	var dim = src.size*maxf(size.x/src.size.x,size.y/src.size.y)*(1.032+.045*(1-exp(-age/15.0)))
	var p = (size-dim)*.5+Vector2(7*sin(clock*.085),4*cos(clock*.12))-offset*12
	var light = .97+.024*sin(clock*1.76)
	if id in [0,1,5,8]: light -= .16*pow(maxf(0,sin(clock*2.4)),22)*absf(sin(clock*29))
	draw_texture_rect_region(tex,Rect2(p,dim),src,Color(light*.96,light*.98,light,alpha))

func actor(id,a):
	if id<0 or a<=0: return
	var side = size.y*.67
	var p = Vector2(size.x*.71-side*.5,size.y*.11+3*sin(clock*1.4))+offset*9
	var src = tile(id,true).region
	# Feather the graphite into the dark room without changing the lithograph.
	for i in range(-9,10):
		var dx = 0.0 if i==0 else .355+.016*(abs(i)-.5)
		var width = .71 if i==0 else .016
		var left = .5+sign(i)*dx-width/2
		var opacity = 1.0-smoothstep(0,10,abs(i))
		var region = Rect2(src.position+Vector2(left*619,0),Vector2(width*619,619))
		draw_texture_rect_region(people,Rect2(p+Vector2(side*left,0),Vector2(side*width+.4,side)),region,Color(1,1,1,a*opacity))

func _draw():
	if blend<1: backdrop(prev,1)
	backdrop(loc,smoothstep(0,1,blend))
	var w = size.x
	var h = size.y
	if loc in [-1,2,3,4,7]:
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
	actor(old_face,1-emotion)
	actor(face,emotion)
	if loc == -1: draw_texture_rect(portrait,Rect2(0,0,w*.68,h),false)
	draw_texture_rect(shade,Rect2(0,h,w,-h*.26),false,Color(1,1,1,.87))
	draw_texture_rect(shade,Rect2(0,h*.48,w,h*.46),false)
	draw_rect(Rect2(0,h*.94,w,h*.061),Color("050709fa"))

func _exit_tree():
	for a in tracks.values():
		a.stop()
		a.stream = null
