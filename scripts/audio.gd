extends Node

var music := AudioStreamPlayer.new()
var fx := AudioStreamPlayer.new()
var transition: Tween
var quiet := false
var desired := ""
var gain := 1.0
var rate := 0.5

func setup(rules: Dictionary):
	add_child(music)
	add_child(fx)
	gain = rules["music gain"]
	rate = rules["music fade rate"]
	fx.stream = preload("res://content/FX/click.wav")
	fx.volume_linear = rules["sfx gain"]
	fx.max_polyphony = 4
	music.finished.connect(func(): music.play())

func theme_song(track: String):
	if quiet or track == desired:
		return
	desired = track
	if transition:
		transition.kill()
	transition = create_tween()
	if music.playing:
		transition.tween_property(music, "volume_linear", 0.0, music.volume_linear / rate)
	transition.tween_callback(func():
		music.stream = load("res://content/Music/" + track + ".mp3")
		music.volume_linear = 0
		music.play())
	transition.tween_property(music, "volume_linear", gain, gain / rate)

