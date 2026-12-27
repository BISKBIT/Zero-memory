extends SceneTree
const Story = preload("res://scripts/dialogue.gd")
const Store = preload("res://scripts/save.gd")
var novel = Story.new()
var results = {}
var lo = 99999
var hi = 0
var count = 0
var maxheight = 0
var errors = 0
var font = preload("res://fonts/NotoSerif-Regular.ttf")
var checked = {}
func _initialize():
	call_deferred("run")

func verify(ok, msg):
	if not ok:
		printerr(msg)
		errors += 1

func walk():
	var s = novel.state
	while not s.question and not s.ending:
		if s.line not in checked:
			checked[s.line] = true
			var height = font.get_multiline_string_size(s.line,0,1095,29).y
			maxheight = max(height,maxheight)
			verify(height<=164,"overflow %d %s"%[height,s.line])
		if s.pc >= novel.lines.size():
			verify(false,"unexpected end")
			return
		novel.advance()
	if s.ending:
		results[s.ending] = results.get(s.ending,0)+1
		var nw = " ".join(s.log).split(" ",false).size()
		lo = min(lo,nw)
		hi = max(hi,nw)
		count += 1
		return
	var before = s.duplicate(true)
	var n = novel.options.size()
	verify(n>=2,"missing choices")
	for i in n:
		novel.restore(before.duplicate(true))
		novel.choose(i)
		walk()

func run():
	for repeat in [false,true]:
		novel.start(repeat)
		walk()
	verify(results.size()==4,"4 endings required")
	print(results," paths ",count," words ",lo,"..",hi," height ",maxheight)
	var db = Store.new()
	db.folder="user://test-"
	novel.start(false)
	while not novel.state.question: novel.advance()
	verify(db.write("manual",novel.state),"save failed")
	var second = Story.new()
	second.restore(db.read("manual"))
	verify(second.options==novel.options,"restoring options")
	novel.choose(1)
	second.choose(1)
	verify(novel.state.line==second.state.line and novel.state.log==second.state.log,"save mismatch")
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.db.folder="user://test-"
	main.start()
	main.elapsed = 999
	for view in ["Дневник","Телефон","Пауза","Сохранить","Загрузить","История","Настройки","Галерея","Титры"]:
		main.open(view)
		await process_frame
		main.close()
	main.save("save1")
	main.home()
	main.resume("save1")
	verify(main.mode=="play" and main.story.state.line.begins_with("Капля"),"UI load failed")
	main.queue_free()
	await process_frame
	await create_timer(.2).timeout
	print("FAILURES ",errors)
	quit(1 if errors else 0)
