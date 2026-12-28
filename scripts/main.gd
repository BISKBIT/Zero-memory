extends Control
const Stage = preload("stage.gd")
const Story = preload("dialogue.gd")
const Save = preload("save.gd")
const serif = preload("res://fonts/NotoSerif-Regular.ttf")
const plain = preload("res://fonts/NotoSans-Regular.ttf")
const bold = preload("res://fonts/NotoSans-Bold.ttf")
const paper = Color("efece3")
const dim = Color("b4b6b5")
const red = Color("e7826b")
const objects = ["Снимок","Телефон","Ключ","Плёнка"]
const details = ["На обороте карандашом выведено\n\n«Не верь человеку за дверью».\n\nУ обоих мужчин на левом рукаве одинаковая белая нитка.","Гнездо пустое. В углу экрана вместо уровня сигнала крошечный циферблат. Винтики на крышке залиты лаком.","На бирке шестёрка. Если перевернуть, будет девятка. На бородке ключа застряла зелёная краска.","У склейки края срезаны под углом. На обороте ленты две метки восковым карандашом. Между ними — тишина."]
var world = Stage.new()
var story = Story.new()
var db = Save.new()
var profile = {"volume":80,"speed":34,"ends":[],"gallery":[]}
var panel
var w
var h
var x
var span
var mode = "home"
var popup = ""
var body
var elapsed = 0.0
var cursor
var hint
var page = 0
var index = 0
var parent_view = ""
var flip = false
var message = ""
var timer = 0.0
var last_input = -1.0

var last_area = Rect2i()
var check_in = 0.0

func _ready():
	if OS.get_name() in ["iOS","Android"]:
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)
		last_area = DisplayServer.get_display_safe_area()
	add_child(world)
	world.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	profile.merge(db.read("profile"),true)
	volume(profile.volume)
	resized.connect(draw_screen)
	draw_screen()

func volume(v):
	profile.volume = v
	AudioServer.set_bus_volume_db(0,linear_to_db(max(.00001,v/100.0)))

func _notification(what):
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if popup: close()
		elif mode == "play": open("Пауза")
		else: get_tree().quit()

func _process(d):
	timer += d
	check_in -= d
	if check_in <= 0 and OS.get_name() in ["iOS","Android"]:
		check_in = .3
		var r = DisplayServer.get_display_safe_area()
		if r != last_area:
			last_area = r
			draw_screen()
	if is_instance_valid(body):
		elapsed += d
		body.visible_characters = -1 if profile.speed >= 85 else int(elapsed*profile.speed)
		cursor.modulate.a = .65+.35*sin(timer*4)
		cursor.visible = body.visible_characters < 0 or body.visible_characters >= body.text.length()

func _unhandled_key_input(ev):
	if ev.is_pressed() and not ev.is_echo():
		if ev.keycode == KEY_ESCAPE: _notification(NOTIFICATION_WM_GO_BACK_REQUEST)
		if ev.keycode in [KEY_ENTER,KEY_SPACE] and mode=="play" and not popup: next()

func put(node,a,b,c,d):
	panel.add_child(node)
	node.position = Vector2(a,b)
	node.size = Vector2(c,d)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node

func rect(a,b,c,d,color):
	var n = put(ColorRect.new(),a,b,c,d)
	n.color = color
	return n

func label(t,a,b,c,d,fs=26,f=plain,color=paper,align=0):
	var n = put(Label.new(),a,b,c,d)
	n.add_theme_font_override("font",f)
	n.add_theme_font_size_override("font_size",fs)
	n.add_theme_color_override("font_color",color)
	n.horizontal_alignment = align
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.text = t
	return n

func button(t,a,b,c,d,cb,fs=23,style=0):
	var n = put(Button.new(),a,b,c,d)
	n.mouse_filter = Control.MOUSE_FILTER_STOP
	n.focus_mode = Control.FOCUS_NONE
	n.text = t
	n.add_theme_font_override("font",serif if style==2 else plain)
	n.add_theme_font_size_override("font_size",fs)
	n.add_theme_color_override("font_color",paper)
	n.add_theme_color_override("font_hover_color",Color.WHITE)
	n.add_theme_color_override("font_pressed_color",red)
	if style==2: n.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for key in ["normal","hover","pressed","disabled"]:
		var bg = StyleBoxFlat.new()
		bg.bg_color = Color("11161ae6") if style==1 else Color.TRANSPARENT
		if t and key in ["hover","pressed"]: bg.bg_color = Color("5e3934bb")
		bg.border_width_left = 3 if style else 0
		bg.border_color = red if key=="hover" or style==1 else Color("ffffff30")
		bg.content_margin_left = 18 if style==2 else 4
		n.add_theme_stylebox_override(key,bg)
	n.pressed.connect(cb)
	return n

func picture(tex,a,b,c,d):
	var n = put(TextureRect.new(),a,b,c,d)
	n.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	n.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	n.texture = tex
	return n

func open(t):
	popup = t
	page = 0
	message = ""
	draw_screen()

func close():
	if popup=="Улика":
		open(parent_view)
	elif popup=="Кадр": open("Галерея")
	elif popup=="Настройки" and mode=="play": open("Пауза")
	else: open("")

func home():
	mode = "home"
	open("")

func start():
	elapsed = 0
	story.start(not profile.ends.is_empty())
	mode = "play"
	open("")
	record()

func save(slot):
	story.state.date = Time.get_datetime_string_from_system(false,true).substr(0,16)
	return db.write(slot,story.state)

func resume(slot):
	var data = db.read(slot)
	if data.has("pc"):
		story.restore(data)
		mode = "play"
		open("")
		record()

func record():
	elapsed = 0
	if not save("auto"): push_warning("Ошибка автосохранения")
	var s = story.state
	if s.ending and s.ending not in profile.ends: profile.ends.append(s.ending)
	if s.scene not in profile.gallery:
		profile.gallery.append(s.scene)
		db.write("profile",profile)
	if s.ending: db.write("profile",profile)

func next():
	if timer-last_input<.14 or story.state.question or story.state.ending: return
	last_input = timer
	if is_instance_valid(body) and not cursor.visible:
		elapsed = 999
		return
	story.advance()
	record()
	draw_screen()

func select(i):
	if timer-last_input<.18: return
	last_input = timer
	story.choose(i)
	record()
	draw_screen()

func draw_screen():
	if not is_node_ready(): return
	if is_instance_valid(panel):
		remove_child(panel)
		panel.queue_free()
	body = null
	panel = Control.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Keep touch hit testing and rendering in the same transformed Control.
	var available = Rect2(Vector2.ZERO,size)
	var screen = Vector2(DisplayServer.window_get_size())
	if last_area.has_area() and screen.x>screen.y and last_area.size.x>last_area.size.y:
		var ratio = size / screen
		var safe = available.intersection(Rect2(Vector2(last_area.position)*ratio,Vector2(last_area.size)*ratio))
		if safe.size.x>size.x*.7 and safe.size.y>size.y*.7: available = safe
	var factor = minf(1.0, minf(available.size.x/1280.0,available.size.y/720.0))
	if factor <= 0: return
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.position = available.position
	panel.size = available.size/factor
	panel.scale = Vector2.ONE*factor
	w = panel.size.x
	h = panel.size.y
	span = min(w-140,1360)
	x = (w-span)/2
	if mode=="home":
		world.show_scene(-1)
		menu()
	else:
		var s = story.state
		world.lamp = "wire" in s.flags
		world.cold = "river" in s.flags
		world.show_scene(s.scene,s.face,s.mute,story.cue)
		story.cue = ""
		game(s)
	if popup:
		button("",0,0,w,h,func(): pass)
		rect(0,0,w,h,Color("070a0df7"))
		overlay()

func menu():
	var y = h*.5-315
	rect(x,y+18,36,3,red)
	label("З И М А     /     2 0 0 7",x+55,y,450,38,19,bold,dim)
	label("НУЛЕВАЯ\nПАМЯТЬ",x-3,y+50,690,206,80,serif)
	var buttons = ["Новая игра","Продолжить","Настройки","Галерея","Титры"]
	for i in 5:
		var cb = [start,resume.bind("auto"),open.bind("Настройки"),open.bind("Галерея"),open.bind("Титры")][i]
		var n = button(buttons[i],x,y+282+63*i,378,56,cb,29,2)
		if i==1 and not db.read("auto").has("pc"):
			n.disabled = true
			n.modulate.a = .46
		if not popup:
			n.modulate.a *= .01
			create_tween().tween_property(n,"modulate:a",.46 if n.disabled else 1.0,.38).set_delay(.07*i)
	label("ГЛАВА  I     /     КОНТРОЛЬНАЯ ЗАПИСЬ",w-x-540,h-78,540,48,18,bold,dim,2)

func game(s):
	var y = h-244
	button("",0,0,w,h,next)
	rect(0,0,w,81,Color("06090bb8"))
	rect(x,80,span,1,Color("ffffff2b"))
	if s.item>=0 and not s.question:
		picture(Stage.tile(s.item),w*.5-192,72,384,384)
		button("Осмотреть",w*.5-104,386,208,60,inspect.bind(s.item,""),23,1)
	rect(0,y,w,244,Color("06090be6"))
	rect(x,y,span,1,Color("ffffff55"))
	label(Stage.titles[int(s.scene)]+"    /    "+s.time,x,12,415,56,22,bold)
	for i in 4:
		var name = ["Дневник","Телефон","История","Меню"][i]
		button(name,w-x-576+144*i,10,144,62,open.bind(name if i<3 else "Пауза"),22)
	if s.ending:
		rect(0,0,w,h,Color("07090cc9"))
		label("К О Н Е Ц    Г Л А В Ы    I",x,h*.5-180,span,56,24,bold,red,1)
		label(s.ending,x,h*.5-116,span,125,58,serif,paper,1)
		label("Исходы   %d  /  4"%profile.ends.size(),x,h*.5+22,span,48,23,plain,dim,1)
		button("В главное меню",w*.5-166,h*.5+112,332,70,home,26,1)
		return
	if s.question:
		rect(0,80,w,h-80,Color("07090cc9"))
		var top = (h-story.options.size()*84)*.5+70
		label(s.line,x,top-135,span,110,29,serif,paper,1)
		for j in story.options.size():
			button(story.options[j][0],x+88,top+84*j,span-176,72,select.bind(j),26,1)
		return
	rect(x,y,66,3,red)
	label(s.speaker if s.speaker else "•   •   •",x,y+12,440,44,23,bold,red)
	if story.event: label(story.event+"   +",w-x-380,y+10,380,46,20,plain,dim,2)
	body = label(s.line,x,y+64,span-45,160,29,serif)
	body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	body.visible_characters = 0
	cursor = label("›",w-x-32,h-82,34,60,42,serif,red,1)

func inspect(i,origin):
	parent_view = origin
	index = int(i)
	flip = false
	open("Улика")

func slide(t,v,y,cb):
	label(t,x+100,y,350,68,26)
	var n = put(HSlider.new(),x+480,y,span-595,68)
	n.mouse_filter = MOUSE_FILTER_STOP
	n.min_value = 10 if y>h*.5 else 0
	n.max_value = 85 if y>h*.5 else 100
	n.value = v
	n.value_changed.connect(func(value):
		cb.call(value)
		db.write("profile",profile))

func overlay():
	var s = story.state
	label(popup,x,34,720,75,43,serif)
	button("Назад    ×",w-x-184,34,184,70,close,26,1)
	rect(x,125,span,1,Color("ffffff48"))
	match popup:
		"Настройки":
			slide("Громкость",profile.volume,h*.5-115,volume)
			slide("Скорость текста",profile.speed,h*.5+20,func(v): profile.speed = v)
			label("Крайнее правое положение показывает реплику целиком.",x+100,h*.5+124,span-200,80,22,plain,dim)
			if mode=="home": button("Загрузить сохранение",x+100,h-110,385,68,open.bind("Загрузить"),24,1)
		"Титры":
			label("НУЛЕВАЯ ПАМЯТЬ\n\nГлава I   ·   Контрольная запись\n\nСценарий, постановка и код   /   Codex\nИллюстрации   /   OpenAI Image Generation\nЗвук и музыка   /   Sound\nДвижок   /   Godot 4    •    Шрифты   /   Noto, SIL OFL",x,145,span,h-200,26,serif,paper,1)
		"Пауза":
			for i in 5:
				var t = ["Вернуться","Сохранить","Загрузить","Настройки","Главное меню"][i]
				button(t,w*.5-255,h*.5-155+i*84,510,70,[close,open.bind(t),open.bind(t),open.bind(t),home][i],26,1)
		"Сохранить","Загрузить":
			for i in 3:
				var slot = "save"+str(i)
				var data = db.read(slot)
				var title = "Свободно"
				if data: title = Stage.titles[int(data.scene)]+"     /     "+data.time+"     ·     "+data.date
				var n = button("0"+str(i+1)+"       "+title,x+62,184+i*108,span-124,88,slot_click.bind(slot),25,1)
				n.disabled = popup=="Загрузить" and not data
			label(message,x,517,span,76,25,plain,red,1)
		"Галерея":
			var tw = (span-32)/3
			var th = (h-200)/3
			for i in 9:
				var a = x+(i%3)*(tw+16)
				var b = 148+floori(i/3.0)*(th+12)
				if i in profile.gallery:
					picture(landscape(i),a,b,tw,th)
					button("",a,b,tw,th,view.bind(i))
				else: label("—",a,b,tw,th,32,plain,dim,1)
		"Кадр":
			picture(landscape(index),x,140,span,h-216)
			label(Stage.titles[index],x,h-73,span,55,24,serif,paper,1)
		"Улика":
			label(objects[index],x+532,175,span-540,64,34,serif,red)
			if not flip: picture(Stage.tile(index),x,159,480,480)
			else:
				rect(x,159,480,480,Color("d9d4c2"))
				label("Не верь человеку\nза дверью",x+25,230,430,330,35,serif,Color("232326"),1)
			label(details[index],x+532,236,span-538,300,26,serif)
			if index==0: button("Перевернуть",x+532,555,280,65,func(): flip = not flip; draw_screen(),23,1)
		"Телефон":
			for i in s.objects:
				button(objects[int(i)],x,163+84*i,275,68,inspect.bind(i,"Телефон"),24,1)
			rect(x+326,155,span-326,h-274,Color("b1b8a4"))
			var ink = Color("18201d")
			label("НЕТ SIM     /     ВХОДЯЩИЕ",x+363,172,span-396,48,23,bold,ink)
			var msgs = s.sms.duplicate()
			if "hidden" in s.flags:
				msgs.push_front("16:40   /   ПЕРВАЯ. ЕСЛИ ПРОСНУЛСЯ РАНЬШЕ НЕГО, УЙДИ ИЗ КВАРТИРЫ. ДАЙ ЕМУ ВЫБРАТЬ.")
			elif msgs.size()>=3:
				button("0   ·   Память",x,510,275,68,unlock,23,1)
			if message: label(message,x,575,315,38,17,plain,red)
			if msgs.size()>0:
				label(msgs[msgs.size()-1-page],x+363,225,span-400,h-366,28,plain,ink)
				pager(msgs.size())
			else: label("Пусто",x+364,266,300,64,26,plain,ink)
		"История","Дневник":
			var data = s.log if popup=="История" else s.notes
			if not data: label("Пока нет записей",x,160,span,65,24,plain,dim)
			var rows = 3
			for j in rows:
				var i = data.size()-1-page*rows-j
				if i<0: break
				var y = 140+j*148
				label("%02d"%(i+1),x,y,70,126,22,bold,red)
				label(data[i],x+76,y,span-85,126,23,serif)
			pager(ceili(data.size()/3.0))

func unlock():
	var s = story.state
	if s.sms.size()<5:
		message = "Закрыто до пятого сигнала"
	else:
		s.flags.hidden = true
		s.notes.append("Скрытая подсказка. В квартире должен был проснуться кто-то ещё. Время совпало с автопуском.")
		message = "Подсказка в дневнике"
		page = s.sms.size()
		save("auto")
	draw_screen()

func slot_click(slot):
	if popup=="Загрузить": resume(slot)
	else:
		message = "Записано" if save(slot) else "Не удалось записать"
		draw_screen()

func pager(count):
	if count<2: return
	if page>0: button("‹    Новее",x,h-100,215,68,turn.bind(-1),23,1)
	label("%d   /   %d"%[page+1,count],x,h-100,span,68,22,plain,dim,1)
	if page<count-1: button("Раньше    ›",w-x-215,h-100,215,68,turn.bind(1),23,1)

func turn(d):
	page += d
	draw_screen()

func view(i):
	index = i
	open("Кадр")

func landscape(i):
	var n = AtlasTexture.new()
	n.atlas = Stage.places if i<6 else Stage.extra
	n.region = Rect2(i%2*627+4,floori(i/2.0)*418+5,619,408) if i<6 else Rect2(4,[4,518,1028][i-6],1016,498)
	return n
