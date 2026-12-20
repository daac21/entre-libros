extends RefCounted
## Sonidos de animales sintetizados por código (sin archivos de audio).

const RATE := 22050
static var _cache := {}


static func stream(kind: String) -> AudioStreamWAV:
	if _cache.has(kind):
		return _cache[kind]
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = _synth(kind)
	_cache[kind] = w
	return w


static func _dur(kind: String) -> float:
	match kind:
		"cluck":
			return 0.5
		"moo":
			return 1.0
		"baa":
			return 0.7
		"oink":
			return 0.35
		"squeak":
			return 0.16
		"snort":
			return 0.3
		"yip":
			return 0.5
		"howl":
			return 1.8
		"chatter":
			return 0.5
	return 0.4


static func _synth(kind: String) -> PackedByteArray:
	var dur := _dur(kind)
	var n := int(dur * float(RATE))
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	var ph := 0.0
	var ns := 0.0
	for i in n:
		var t := float(i) / float(RATE)
		var u := t / dur
		var f := 200.0
		var a := 0.0
		var mix := 0.0     # cuánto ruido
		var harm := 0.4
		match kind:
			"cluck":
				for blip in [[0.0, 0.09], [0.15, 0.24], [0.30, 0.44]]:
					if t >= float(blip[0]) and t < float(blip[1]):
						var lu := (t - float(blip[0])) / (float(blip[1]) - float(blip[0]))
						a = sin(PI * lu)
						f = 600.0 + 900.0 * lu
				mix = 0.15
			"moo":
				f = 150.0 - 40.0 * u + 6.0 * sin(TAU * 5.0 * t)
				a = pow(sin(PI * u), 0.6)
				harm = 0.5
			"baa":
				f = 330.0 - 40.0 * u + 12.0 * sin(TAU * 3.0 * t)
				a = sin(PI * u) * (0.65 + 0.35 * sin(TAU * 28.0 * t))
				harm = 0.5
			"oink":
				f = 200.0 - 80.0 * u
				a = 1.0 - u
				mix = 0.25
				harm = 0.9
			"squeak":
				f = 1200.0 + 800.0 * u
				a = sin(PI * u)
				harm = 0.1
			"snort":
				a = sin(PI * u)
				mix = 1.0
				f = 0.0
			"yip":
				var l1 := t < 0.22
				var l2 := t >= 0.27 and t < 0.49
				if l1:
					f = 900.0 + 1300.0 * (t / 0.22)
					a = sin(PI * t / 0.22)
				elif l2:
					f = 900.0 + 1300.0 * ((t - 0.27) / 0.22)
					a = sin(PI * (t - 0.27) / 0.22)
				harm = 0.3
			"howl":
				f = 300.0 + 260.0 * sin(PI * u) + 8.0 * sin(TAU * 5.5 * t)
				a = pow(sin(PI * u), 0.7)
				harm = 0.45
			"chatter":
				var per := fmod(t, 0.08)
				if per < 0.04:
					a = sin(PI * per / 0.04)
				f = 2200.0
				harm = 0.2
		var s := 0.0
		if f > 0.0:
			ph += TAU * f / float(RATE)
			s = (sin(ph) + harm * sin(2.0 * ph) + harm * 0.5 * sin(3.0 * ph)) / (1.0 + harm * 1.5)
		ns = ns * 0.6 + (rng.randf() * 2.0 - 1.0) * 0.4
		s = lerpf(s, ns * 2.0, mix)
		bytes.encode_s16(i * 2, int(clampf(s * a, -1.0, 1.0) * 18000.0))
	return bytes
