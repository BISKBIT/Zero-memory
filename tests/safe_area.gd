extends SceneTree
# Geometry recorded on iPhone 16 Pro. Send physical screen coordinates through
# Godot's touch input path, without using button references or their callbacks.
var game
var failures = 0

func _initialize():
	call_deferred("run")

func require(ok, label):
	print(label, " ", "OK" if ok else "FAILED")
	if not ok: failures += 1

func tap(x, y, expected_on_press = ""):
	for down in [true, false]:
		var touch = InputEventScreenTouch.new()
		touch.index = 0
		touch.pressed = down
		touch.position = Vector2(root.size) * Vector2(x, y)
		Input.parse_input_event(touch)
		await process_frame
		if down and expected_on_press:
			await process_frame
			require(game.popup==expected_on_press,"header press before release")
	await create_timer(.35).timeout

func run():
	root.size = Vector2i(2622,1206)
	game = load("res://main.tscn").instantiate()
	game.db.folder = "user://insets_test_"
	root.add_child(game)
	await process_frame
	game.last_area = Rect2i(186,0,2250,1143)
	game.draw_screen()
	await create_timer(.9).timeout
	print("window ", DisplayServer.window_get_size()," viewport ",game.size," content ",game.panel.size," offset ",game.panel.position)
	require(DisplayServer.window_get_size()==root.size,"physical resolution")
	await tap(.21,.47)
	require(game.mode=="play","new game")
	game.draw_screen()
	await process_frame
	await tap(.67,.063,"Телефон")
	require(game.popup=="Телефон","phone")
	await tap(.855,.094)
	require(game.popup=="","back")
	await tap(.866,.063,"Пауза")
	require(game.popup=="Пауза","pause")
	game.queue_free()
	await create_timer(.8).timeout
	quit(1 if failures else 0)
