extends SceneTree

func _initialize() -> void:
	_check.call_deferred()

func _check() -> void:
	var mix := preload("res://scripts/audio_mix.gd").new()
	root.add_child(mix)
	var original := AudioStreamPlayer.new()
	mix.add_child(original)
	mix.setup(original)
	var settings := ConfigFile.new()
	for channel: StringName in mix.CHANNELS:
		assert(AudioServer.get_bus_index(channel) >= 0)
	settings.set_value("game", "music", false)
	mix.configure(settings, false, false)
	assert(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")))
	var entrance := preload("res://assets/audio/music/music-forest-entrance.ogg")
	var trial := preload("res://assets/audio/music/music-trial-courage.mp3")
	mix.track(entrance, -9)
	mix._process(4)
	var first := mix.active
	mix.track(trial, -17, 2.25)
	mix._process(2)
	assert(is_equal_approx(mix.gains[first], 0.5))
	mix.track(entrance, -9)
	assert(mix.active == first)
	mix.configure(settings, false, true)
	mix._process(2)
	assert(mix.decks[first].stream_paused and is_equal_approx(mix.gains[first], 0.5))
	mix.configure(settings, false, false)
	mix._process(2)
	assert(mix.gains[first] == 1)
	mix.accent(preload("res://assets/audio/sfx/progression/ability-unlock.wav"))
	assert(mix.cues[0].playing)
	mix.clear_events()
	assert(not mix.cues[0].playing)
	mix.stop_all()
	mix.queue_free()
	await create_timer(0.15).timeout
	print("Audio mix checks passed")
	quit()
