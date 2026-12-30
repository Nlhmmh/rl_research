extends Node
## One persistent mix per game root. Scene-local effects stay with their owners.
const CHANNELS := {&"Master": "master", &"Music": "volume", &"Ambience": "ambience",
	&"Sound Effects": "effects", &"Dialogue": "dialogue", &"UI": "effects"}
const CROSSFADE := 4.0
var decks: Array[AudioStreamPlayer] = []
var cues: Array[AudioStreamPlayer] = []
var gains: Array[float] = []
var active := -1
var paused := false
var suspended := false
var ducked := false
var ambience := 1.0
var duck := 1.0
var emphasis := 0.0
var ending := 1.0
var result_cue: AudioStreamPlayer
var exit_seconds := 0.0
var enabled := false
var waiting_for_gesture := false

func setup(original: AudioStreamPlayer) -> void:
	enabled = true
	waiting_for_gesture = OS.has_feature("web")
	original.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	original.bus = &"Music"
	decks.append(original)
	gains.append(0.0)
	for i in 2:
		var deck := AudioStreamPlayer.new()
		deck.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		deck.bus = &"Music"
		add_child(deck)
		decks.append(deck)
		gains.append(0.0)
		var cue := AudioStreamPlayer.new()
		cue.bus = &"Sound Effects"
		add_child(cue)
		cues.append(cue)

func configure(settings: ConfigFile, background: bool, freeze: bool) -> void:
	if not enabled:
		return
	suspended = background
	paused = freeze or background or waiting_for_gesture
	for channel: StringName in CHANNELS:
		var index := AudioServer.get_bus_index(channel)
		var level := clampf(settings.get_value("game", CHANNELS[channel], 1.0), 0, 1)
		if channel == &"Ambience":
			ambience = level
			level *= duck
		AudioServer.set_bus_volume_linear(index, level)
		AudioServer.set_bus_mute(index, level == 0 or (channel == &"Master" and background)
			or (channel == &"Music" and not settings.get_value("game", "music", true)))
	for deck in decks:
		deck.stream_paused = paused
	for cue in cues:
		cue.stream_paused = background or (freeze and cue != result_cue)

func track(stream: AudioStream, trim_db: float, tail := 0.0, repeat := false) -> void:
	if not enabled:
		return
	var slot := gains.find(gains.min())
	for i in decks.size():
		if not repeat and decks[i].stream == stream and decks[i].playing:
			active = i
			return
		if not decks[i].playing:
			slot = i
	if slot == active:
		slot = (active + 1) % decks.size()
	var deck := decks[slot]
	gains[slot] = 0.0
	deck.stream = stream
	deck.set_meta("trim", trim_db)
	deck.set_meta("tail", tail)
	deck.volume_linear = 0
	deck.play()
	deck.stream_paused = paused
	active = slot

func accent(stream: AudioStream, db := -8.0, result := false) -> void:
	if not enabled or suspended:
		return
	for cue in cues:
		if not cue.playing:
			if result:
				result_cue = cue
			cue.stream = stream
			cue.volume_db = db
			cue.play()
			cue.stream_paused = paused and not result
			emphasis = maxf(emphasis, stream.get_length())
			return

func stop_all() -> void:
	clear_events()
	for deck in decks:
		deck.stop()
	active = -1

func clear_events() -> void:
	# A finished cinematic must not regain full volume when leaving its result screen.
	if exit_seconds > 0:
		for i in decks.size():
			decks[i].stop()
			gains[i] = 0
		active = -1
	for cue in cues:
		cue.stop()
	result_cue = null
	emphasis = 0
	ducked = false
	exit_seconds = 0
	ending = 1

func _process(delta: float) -> void:
	if paused or active < 0:
		return
	var current := decks[active]
	# Overlap baked tails and encoder padding before the native loop fallback.
	var tail: float = current.get_meta("tail")
	if current.get_playback_position() >= current.stream.get_length() - CROSSFADE - tail:
		track(current.stream, current.get_meta("trim"), tail, true)
	emphasis = maxf(0, emphasis - delta)
	var previous := duck
	var target := 0.44 if ducked else (0.68 if emphasis > 0 else 1.0)
	duck = move_toward(duck, target, delta * 1.4)
	if duck != previous:
		AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(&"Ambience"), ambience * duck)
	if exit_seconds > 0:
		ending = move_toward(ending, 0, delta / exit_seconds)
	for i in decks.size():
		var deck := decks[i]
		if not deck.playing:
			continue
		gains[i] = move_toward(gains[i], 1.0 if i == active else 0.0, delta / CROSSFADE)
		deck.volume_linear = db_to_linear(deck.get_meta("trim")) * gains[i] * duck * ending
		if gains[i] == 0 and i != active:
			deck.stop()
