extends RefCounted

# Six individually drawn cels per strip. The cue starts on the first frame.
const CUTS = {"door":["hinges",3.5],"screen":["snow",3.6],"passing":["train",4.4]}
var texture
var key = ""
var age = 0.0
var length = 0.0
var frame = 0

func play(name):
	key = name
	texture = load("res://art/"+name+".png")
	length = CUTS[name][1]
	age = 0
	frame = 0
	return CUTS[name][0]

func tick(delta):
	if not texture: return
	age += delta
	if age >= length:
		texture = null
		return
	frame = mini(5,int(age/length*7.0))

func draw(canvas):
	if not texture: return
	var box = canvas.size
	var dim = Vector2(551,457)
	dim *= minf(box.y/dim.y,box.x/dim.x)
	var area = Rect2((box-dim)*.5,dim)
	var fade = smoothstep(0,.15,age)*smoothstep(0,.33,length-age)
	canvas.draw_rect(Rect2(Vector2.ZERO,box),Color(0,0,0,fade))
	for i in range(frame,mini(6,frame+2)):
		var mix_value = 1.0 if i==frame else smoothstep(.7,1.,fmod(age/length*7,1))
		var from = Rect2(Vector2((i%2)*561+5,floori(i/2.0)*467+5),Vector2(551,457))
		canvas.draw_texture_rect_region(texture,area,from,Color(1,1,1,fade*mix_value))
	if key=="screen": static_lines(canvas,area,age,fade)

static func static_lines(canvas,area,t,a):
	for i in range(0,int(area.size.y),5):
		var pulse = .07+.05*sin(i*51+floor(t*19))
		canvas.draw_rect(Rect2(area.position+Vector2(0,i),Vector2(area.size.x,1.8)),Color(0,0,0,a*pulse*2))
	var line = fposmod(t*.79,1.0)*area.size.y
	canvas.draw_rect(Rect2(area.position+Vector2(0,line),Vector2(area.size.x,4)),Color(1,1,1,.13*a))
	for i in 45:
		var step = floor(t*17)*13.41+i*71
		var point = area.position+area.size*Vector2(.46+.45*sin(step),.49+.49*cos(step*1.03))
		canvas.draw_rect(Rect2(point,Vector2(area.size.x*.07,1.3)),Color(1,1,1,.25*a))
