extends SceneTree
const Story = preload("res://scripts/dialogue.gd")
const Store = preload("res://scripts/save.gd")
const font = preload("res://fonts/NotoSerif-Regular.ttf")
var novel = Story.new()
var errors = 0
var paths = 0
var max_height = 0
var spoken = {}
var counts = {}
var minima = 100000
var maxima = 0
var stack = 0
var tests = {}
var legacy = FileAccess.get_file_as_string("res://story/legacy.story").split("\n",false)
func verify(ok, reason):
	if not ok:
		if errors < 8: printerr(reason)
		errors += 1

func _initialize():
	call_deferred("run")

func explore(words):
	var s = novel.state
	while not s.question and not s.ending:
		if s.line not in spoken:
			spoken[s.line] = s.line.split(" ",false).size()
			var height = font.get_multiline_string_size(s.line,0,1095,29).y
			max_height = max(max_height,height)
			verify(height<=155,"text overflow: "+s.line)
		words += spoken[s.line]
		if s.pc >= novel.lines.size():
			verify(false,"end missing")
			return
		novel.advance()
	if s.ending:
		paths += 1
		minima = min(minima,words)
		maxima = max(maxima,words)
		counts[s.ending] = counts.get(s.ending,0)+1
		return
	var before = novel.snapshot().duplicate(true)
	var n = novel.options.size()
	verify(n>=2,"not enough choices")
	for i in n:
		verify(novel.restore(before.duplicate(true)),"missing id")
		var opt = novel.options[i]
		var key = before.at+"->"+opt[2]
		tests[key] = true
		verify(novel.jump.has(opt[2]),"missing label "+opt[2])
		novel.choose(i)
		explore(words)

func first(route):
	novel.start(true)
	for pick in [0,0,0,0,0,route]:
		while not novel.state.question:
			novel.advance()
		novel.choose(pick)
	while not novel.state.ending: novel.advance()
	return novel.state.duplicate(true)

func run():
	var db = Store.new()
	db.folder="user://upgrade_test_"
	var originals = []
	for i in 4:
		var old = first(i)
		old.erase("chapter")
		originals.append(old)
		verify(old.ending==Story.ROUTES[i],"bad transition")
		var slot = ["auto","save0","save1","save2"][i]
		db.write(slot,old)
	verify(novel.ids==Array(legacy),"legacy order")
	# Migrate every possible old position, including the final instruction.
	for i in legacy.size():
		var data = {"pc":i,"question":false,"log":[]}
		data.at = legacy[i]
		data.erase("pc")
		verify(novel.restore(data) and novel.state.pc==i,legacy[i])
	var old_profile = {"ends":Story.ROUTES,"volume":40,"speed":25,"gallery":[0,1,2,3,4,5,6,7,8]}
	db.write("profile",old_profile)
	var game = load("res://main.tscn").instantiate()
	game.db = db
	root.add_child(game)
	await process_frame
	db.migrate()
	verify(game.profile.ends.size()==4 and game.profile.gallery.size()==9 and game.profile.volume==40,"lost profile")
	for i in 4:
		var slot = ["auto","save0","save1","save2"][i]
		var migrated = db.read(slot)
		verify(not migrated.has("pc") and migrated.at==legacy[originals[i].pc],"bad migration")
		verify(db.read(slot+".v1").ending==originals[i].ending,"no backup")
		verify(migrated.notes==originals[i].notes,"lost journal")
		game.resume(slot)
		game.second(Story.ROUTES[i])
		verify(game.story.chapter==2 and game.story.state.origin==Story.ROUTES[i],"wrong chapter")
		var code = game.story.snapshot()
		verify(game.story.restore(code) and not game.story.snapshot().has("pc"),"bad new saves")
		game.home()
		game.open("Выбор главы")
		await process_frame
	game.second(Story.ROUTES[0])
	var n = game.story
	for i in 600:
		if n.state.question:
			if n.options[0][2]=="opened": break
			n.choose(0)
		else: n.advance()
	verify(n.state.question and n.options[0][2]=="opened","missing lock")
	game.check_lock()
	game.check_lock()
	verify(n.state.get("misses")==2,"second hint")
	n.state.digits = [2,6,4]
	game.save("save2")
	game.resume("save2")
	game.last_input = -1
	game.check_lock()
	verify("dial" in n.state.flags and not n.state.question,"restored lock")
	verify(0 in game.profile.gallery and 4 in n.state.objects,"restored IDs")
	game.queue_free()
	await process_frame
	for i in 4:
		for replay in [false,true]:
			var data = originals[i].duplicate(true) if replay else {"ending":Story.ROUTES[i]}
			if replay:
				data.flags.hidden = true
				data.flags.draft = true
				data.flags.watch = true
				data.flags.ticket = true
				data.lev = 3
			verify(novel.follow(data,replay),"origin rejected")
			explore(0)
	verify(counts.size()==4,"unreachable finale")
	for raw in novel.lines:
		if raw.begins_with("?"):
			var dest = raw.split("|")[2]
			verify(tests.keys().any(func(k): return k.ends_with("->"+dest)),dest)
	print("II: ",paths," paths, ",tests.size()," edges, words ",minima,"..",maxima,", height ",max_height,", outcomes ",counts)
	print("legacy positions: ",legacy.size()," failures ",errors)
	quit(1 if errors else 0)
