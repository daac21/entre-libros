extends Node
## Música ambiental por mundo. Los efectos de sonido se añadirán más adelante.

var _music: AudioStreamPlayer


func _ready() -> void:
	_music = AudioStreamPlayer.new()
	add_child(_music)


func play_music(stream: AudioStream) -> void:
	if _music.stream == stream and _music.playing:
		return
	_music.stream = stream
	_music.play()


func stop_music() -> void:
	_music.stop()
