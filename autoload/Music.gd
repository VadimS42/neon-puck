## Music.gd (autoload "Music")
##
## Background music, drop-in like the art: a track plays if a file exists at
## res://audio/music/<track>.ogg (.mp3 and .wav work too); otherwise nothing
## plays. Tracks: "lounge" (menus, roster, shop, dialogue), "match" (on the
## table), "scene" (reward scenes). Switching crossfades. Credits are in
## data/credits.txt.
##
## Soundtrack setting (GameState.soundtrack): "synthwave" swaps "lounge" and
## "match" for the original retrowave tracks made by tools/make_synthwave.py
## (menu_synth, match_synth); "classic" plays the older tracks.
extends Node

const DIR := "res://audio/music/"
const FADE := 1.0
const VOLUME_DB := -10.0

var enabled := true
var current := ""
var _players: Array[AudioStreamPlayer] = []
var _active := 0


var _bass := 0.0
## Wall-clock second the current file started (for beat()).
var _t0 := 0.0
var _bass_avg := 0.0
var _spec: AudioEffectSpectrumAnalyzerInstance


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# A bus of its own, with a small spectrum analyser for the classic tracks.
	AudioServer.add_bus()
	var bi := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bi, "Music")
	AudioServer.set_bus_send(bi, "Master")
	var an := AudioEffectSpectrumAnalyzer.new()
	an.fft_size = AudioEffectSpectrumAnalyzer.FFT_SIZE_512
	an.buffer_length = 0.1
	AudioServer.add_bus_effect(bi, an)
	_spec = AudioServer.get_bus_effect_instance(bi, 0) as AudioEffectSpectrumAnalyzerInstance
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = -80.0
		p.bus = "Music"
		add_child(p)
		_players.append(p)


## 0..1, peaking on each beat of the music and falling off between beats.
## 0 while the music is off. Cheap enough to call every frame.
func beat() -> float:
	var p := _players[_active]
	if not enabled or not p.playing:
		return 0.0
	if BPM.has(_playing):
		# A steady clock from when the track started, pulled back into step
		# with the player whenever it reports a position (some browsers
		# report it in coarse chunks, or late).
		var now := Time.get_ticks_msec() / 1000.0
		var rep := p.get_playback_position() + AudioServer.get_time_since_last_mix()
		var est := now - _t0
		var ln := p.stream.get_length() if p.stream else 0.0
		if ln > 0.0:
			est = fposmod(est, ln)
		if rep > 0.25 and absf(rep - est) > 0.12 and absf(rep - est) < ln - 0.12:
			_t0 = now - rep
			est = rep
		var pos := est - AudioServer.get_output_latency()
		var ph := fposmod(pos * float(BPM[_playing]) / 60.0, 1.0)
		var big := 1.0 if fposmod(floorf(pos * float(BPM[_playing]) / 60.0), 2.0) == 0.0 else 0.8
		return big * exp(-ph * 5.0)
	if _spec == null:
		return 0.0
	var m := _spec.get_magnitude_for_frequency_range(30.0, 150.0).length()
	_bass_avg = lerpf(_bass_avg, m, 0.02)
	_bass = maxf(m / maxf(_bass_avg * 1.6, 0.0001) - 0.6, _bass * 0.88)
	return clampf(_bass, 0.0, 1.0)


const SYNTH := {"lounge": "menu_synth", "match": "match_synth"}
## Tempo of each music file, for beat(). Files not listed fall back to the
## bass level from a spectrum analyser on the Music bus.
const BPM := {"menu_synth": 100.0, "match_synth": 120.0}

var _playing := ""


func play(track: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	current = track
	var file := track
	if GameState.soundtrack == "synthwave" and SYNTH.has(track):
		file = SYNTH[track]
	if file == _playing:
		return
	_playing = file
	var stream: AudioStream = null
	for ext: String in ["ogg", "mp3", "wav"]:
		var path := DIR + file + "." + ext
		if ResourceLoader.exists(path):
			stream = load(path)
			break
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	var old := _players[_active]
	_active = 1 - _active
	var nu := _players[_active]
	var tw := create_tween().set_parallel(true)
	tw.tween_property(old, "volume_db", -80.0, FADE)
	tw.chain().tween_callback(old.stop)
	if stream and enabled:
		nu.stream = stream
		nu.volume_db = -40.0
		nu.play()
		_t0 = Time.get_ticks_msec() / 1000.0
		create_tween().tween_property(nu, "volume_db", VOLUME_DB, FADE)


## Re-picks the file for the current track (after the soundtrack setting changes).
func refresh() -> void:
	play(current)


func set_enabled(on: bool) -> void:
	enabled = on
	var t := current
	_playing = ""
	if on:
		play(t)
	else:
		for p in _players:
			p.stop()
		current = t
