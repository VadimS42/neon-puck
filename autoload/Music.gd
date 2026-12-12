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


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = -80.0
		add_child(p)
		_players.append(p)


const SYNTH := {"lounge": "menu_synth", "match": "match_synth"}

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
