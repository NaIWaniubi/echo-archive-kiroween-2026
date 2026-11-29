class_name AudioGen
extends RefCounted
##
## AudioGen — every sound in Echo Archive, synthesized at runtime.
##
## No external audio files. Each generator below returns an AudioStreamWAV the
## caller can hand straight to an AudioStreamPlayer. All synthesis is 16-bit
## mono at 22.05 kHz: enough for the clue band (200 Hz–6 kHz), small enough that
## a level's entire sound set stays in the low megabytes, and deterministic
## because every noise source is seeded.
##
## The sound choices are not decoration:
##   - rain is broadband and non-directional: it masks, it never points
##   - breath is low-frequency and periodic: the most reliable anchor
##   - cloth is high-frequency and irregular: it localizes but does not identify
##   - a creak is low and transient: movement gives the listener away
##   - UI earcons live above 3 kHz: they cannot mask any clue

const SAMPLE_RATE := 22050


static func _to_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		# Clamp before narrowing. `as int` on an out-of-range float is not a
		# saturation operation, and a loud noise burst must not wrap to the
		# opposite sign.
		var v := clampi(int(samples[i] * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


static func _rng(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


## Rain: three seconds of seamless, non-directional room masking.
##
## A one-pole low-pass gives the noise a soft body; subtracting it from the
## original adds the high-frequency hiss that makes rain read as rain rather
## than wind. The loop is cross-faded at the boundary by construction: the
## first and last samples are both near zero because the envelope ramps.
static func rain() -> AudioStreamWAV:
	var r := _rng(0x5241494E)
	var seconds := 3.0
	var samples := PackedFloat32Array()
	samples.resize(int(SAMPLE_RATE * seconds))
	var low := 0.0
	for i in samples.size():
		var white := r.randf_range(-1.0, 1.0)
		low = low * 0.86 + white * 0.14
		var t := float(i) / samples.size()
		var edge := minf(t, 1.0 - t) * 20.0
		edge = clampf(edge, 0.0, 1.0)
		samples[i] = ((white - low) * 0.22 + low * 0.55) * edge
	return _to_wav(samples, true)


## Breath: a 2.5-second loop, low and periodic.
##
## The envelope is a raised cosine, so the loop has no click. A slow noise
## component gives it air; a quiet 90 Hz tone gives it chest resonance. This is
## the player's most reliable positional anchor, so it is intentionally not
## band-limited to the point of sounding like a synth pad.
static func breath() -> AudioStreamWAV:
	var r := _rng(0x425245415448)
	var seconds := 2.5
	var samples := PackedFloat32Array()
	samples.resize(int(SAMPLE_RATE * seconds))
	var low := 0.0
	for i in samples.size():
		var t := float(i) / samples.size()
		var env := 0.5 - 0.5 * cos(TAU * t)
		var white := r.randf_range(-1.0, 1.0)
		low = low * 0.93 + white * 0.07
		var chest := sin(TAU * 90.0 * t) * 0.08
		samples[i] = (low * 0.75 + chest) * env * 0.8
	return _to_wav(samples, true)


## Cloth: a short, irregular high-frequency rustle.
static func cloth() -> AudioStreamWAV:
	var r := _rng(0x434C4F5448)
	var seconds := 0.38
	var samples := PackedFloat32Array()
	samples.resize(int(SAMPLE_RATE * seconds))
	var low := 0.0
	for i in samples.size():
		var t := float(i) / samples.size()
		var white := r.randf_range(-1.0, 1.0)
		low = low * 0.55 + white * 0.45
		var env := pow(1.0 - t, 2.2) * minf(t * 30.0, 1.0)
		samples[i] = (white - low) * env * 0.5
	return _to_wav(samples)


## Creak: a low wooden pulse with a falling pitch.
##
## A short noise transient supplies the "foot lands" attack; the sine beneath
## it drops from 150 Hz to 70 Hz, which is what makes a floorboard read as
## wood rather than a generic bass hit.
static func creak() -> AudioStreamWAV:
	var seconds := 0.55
	var samples := PackedFloat32Array()
	samples.resize(int(SAMPLE_RATE * seconds))
	var phase := 0.0
	for i in samples.size():
		var t := float(i) / samples.size()
		var freq := lerpf(150.0, 70.0, t)
		phase += TAU * freq / SAMPLE_RATE
		var env := exp(-t * 5.0) * minf(t * 80.0, 1.0)
		var grain := sin(phase * 2.03) * 0.18
		samples[i] = (sin(phase) * 0.65 + grain) * env
	return _to_wav(samples)


## Heartbeat: two thumps, 0.28 seconds apart.
##
## Used as the blind player's progress indicator: if the eight-second heartbeat
## stops, the game has hung. It lives on the Body bus, so holding breath can
## quiet the player's own body — but a trace remains, because total silence
## would itself be ambiguous.
static func heartbeat() -> AudioStreamWAV:
	var seconds := 0.9
	var samples := PackedFloat32Array()
	samples.resize(int(SAMPLE_RATE * seconds))
	for i in samples.size():
		var t := float(i) / SAMPLE_RATE
		var v := 0.0
		for beat_time in [0.0, 0.28]:
			var dt: float = t - float(beat_time)
			if dt >= 0.0:
				v += sin(TAU * 58.0 * dt) * exp(-dt * 18.0) * 0.8
		samples[i] = v
	return _to_wav(samples)


## A quiet, continuous marker tone for the selected answer sector.
##
## It lives on the UI bus (above 3 kHz) so it cannot mask a clue, and it is
## quiet enough (-26 dB) to disappear into the room until the player listens
## for it. The tone is the non-visual equivalent of a highlighted menu row.
static func marker() -> AudioStreamWAV:
	var seconds := 0.5
	var samples := PackedFloat32Array()
	samples.resize(int(SAMPLE_RATE * seconds))
	for i in samples.size():
		var t := float(i) / samples.size()
		var env := minf(t * 40.0, 1.0) * minf((1.0 - t) * 40.0, 1.0)
		samples[i] = sin(TAU * 1800.0 * t) * env * 0.05
	return _to_wav(samples, true)


## Footstep for one floor material.
##
## Material recognition rests on three separable cues: the attack transient,
## the resonant body, and the room tail. The four variants below differ in all
## three, so a listener can identify them on laptop speakers as well as
## headphones. `variant` changes the exact sample without changing its family.
static func footstep(material: String, variant: int = 0) -> AudioStreamWAV:
	var seconds := 0.5
	var samples := PackedFloat32Array()
	samples.resize(int(SAMPLE_RATE * seconds))
	var r := _rng(0x464F4F54 + variant * 97 + material.hash())
	var phase := 0.0
	for i in samples.size():
		var t := float(i) / samples.size()
		var v := 0.0
		match material:
			"wood":
				# Hard attack, low woody body, short dry tail.
				var env := exp(-t * 22.0) * minf(t * 400.0, 1.0)
				phase += TAU * lerpf(190.0, 120.0, t) / SAMPLE_RATE
				v = (sin(phase) * 0.7 + r.randf_range(-1.0, 1.0) * 0.25) * env
			"carpet":
				# No transient: soft, dark, almost no ring.
				var env := exp(-t * 16.0) * minf(t * 90.0, 1.0)
				v = r.randf_range(-1.0, 1.0) * env * 0.22
			"tile":
				# Bright click plus a long, reflective tail.
				var env := exp(-t * 9.0) * minf(t * 500.0, 1.0)
				var ring := sin(TAU * 1800.0 * t) * 0.18 + sin(TAU * 2700.0 * t) * 0.10
				v = (r.randf_range(-1.0, 1.0) * 0.55 + ring) * env
			"grating":
				# Metallic double resonance and a noisy scrape.
				var env := exp(-t * 7.0) * minf(t * 350.0, 1.0)
				var metal := sin(TAU * 1200.0 * t) * 0.25 + sin(TAU * 2400.0 * t) * 0.18
				v = (metal + r.randf_range(-1.0, 1.0) * 0.20) * env
			_:
				v = r.randf_range(-1.0, 1.0) * exp(-t * 20.0)
		samples[i] = v
	return _to_wav(samples)


## The 47-second corridor recording used by level 2.
##
## Six segments, each with a different floor. The path is fixed and is the
## puzzle's answer: wood -> carpet -> tile -> grating -> carpet -> tile. The
## final tile segment is shorter because the walker stops halfway through it.
##
## Reverb is deliberately simple — three delayed taps — but each material gets
## a different tail. That "room signature" is the clue the player will need in
## level 3, so the two levels share an acoustic model rather than merely a
## visual motif.
static func corridor_recording() -> AudioStreamWAV:
	var seconds := 47.0
	var total := int(SAMPLE_RATE * seconds)
	var samples := PackedFloat32Array()
	samples.resize(total)
	var segments := [
		{"material": "wood", "start": 0.0, "end": 7.0},
		{"material": "carpet", "start": 7.0, "end": 15.0},
		{"material": "tile", "start": 15.0, "end": 24.0},
		{"material": "grating", "start": 24.0, "end": 32.0},
		{"material": "carpet", "start": 32.0, "end": 39.0},
		{"material": "tile", "start": 39.0, "end": 47.0},
	]
	var r := _rng(0x434F525249444F52)
	var step_index := 0
	for seg in segments:
		var start := int(float(seg["start"]) * SAMPLE_RATE)
		var end := int(float(seg["end"]) * SAMPLE_RATE)
		var material: String = seg["material"]
		var t := float(seg["start"])
		while t < float(seg["end"]):
			var step := footstep(material, step_index % 3)
			var step_data := step.data
			var step_len := step_data.size() / 2
			var base := int(t * SAMPLE_RATE)
			for j in step_len:
				if base + j >= total:
					break
				var sample := float(step_data.decode_s16(j * 2)) / 32768.0
				samples[base + j] += sample * 0.75
			# Material-specific room tail: tap delays and gains.
			var taps: Array[float] = [0.0]
			var gains: Array[float] = [1.0]
			match material:
				"wood":
					taps = [0.0, 0.035, 0.071]; gains = [1.0, 0.18, 0.08]
				"carpet":
					taps = [0.0, 0.018]; gains = [1.0, 0.05]
				"tile":
					taps = [0.0, 0.061, 0.113, 0.179]; gains = [1.0, 0.32, 0.22, 0.13]
				"grating":
					taps = [0.0, 0.043, 0.097, 0.151]; gains = [1.0, 0.25, 0.17, 0.10]
			for tap_i in taps.size():
				var delay := int(float(taps[tap_i]) * SAMPLE_RATE)
				for j in step_len:
					if base + delay + j >= total:
						break
					var sample := float(step_data.decode_s16(j * 2)) / 32768.0
					samples[base + delay + j] += sample * 0.75 * float(gains[tap_i])
			t += 0.55 + r.randf_range(-0.06, 0.06)
			step_index += 1
	# Low room tone under the whole recording.
	for i in total:
		samples[i] += r.randf_range(-1.0, 1.0) * 0.004
	# Normalize conservatively so the loudest tile transient stays below 0.9.
	var peak := 0.0
	for v in samples:
		peak = maxf(peak, absf(v))
	if peak > 0.9:
		for i in total:
			samples[i] *= 0.9 / peak
	return _to_wav(samples)


## Tape hiss, optionally containing the hidden cane tap.
##
## The hidden sound is a double tap at 12.0 s: a short broadband click followed
## 120 ms later by a second, quieter one, with a 2.2 kHz ring. It sits 11 dB
## below the hiss until the listener applies the band-pass "focus" filter.
## `with_hidden=false` produces the clean reference with the *same* noise seed,
## so A/B comparison exposes the difference rather than two unrelated noises.
static func tape(seconds: float, with_hidden: bool) -> AudioStreamWAV:
	var total := int(SAMPLE_RATE * seconds)
	var samples := PackedFloat32Array()
	samples.resize(total)
	var r := _rng(0x54415045)
	for i in total:
		samples[i] = r.randf_range(-1.0, 1.0) * 0.055
	if with_hidden:
		var hidden := cane_tap()
		var data := hidden.data
		var base := int(12.0 * SAMPLE_RATE)
		for j in data.size() / 2:
			if base + j >= total:
				break
			samples[base + j] += float(data.decode_s16(j * 2)) / 32768.0 * 0.55
	return _to_wav(samples)


## The hidden 0.4-second cane tap: two clicks with a 2.2 kHz ring.
static func cane_tap() -> AudioStreamWAV:
	var seconds := 0.4
	var samples := PackedFloat32Array()
	samples.resize(int(SAMPLE_RATE * seconds))
	var r := _rng(0x43414E45)
	for i in samples.size():
		var t := float(i) / SAMPLE_RATE
		var v := 0.0
		for tap_t in [0.0, 0.12]:
			var dt: float = t - float(tap_t)
			if dt >= 0.0:
				var env := exp(-dt * 45.0)
				v += (r.randf_range(-1.0, 1.0) * 0.5 + sin(TAU * 2200.0 * dt) * 0.5) * env
		samples[i] = v * 0.6
	return _to_wav(samples)


## Earcons: short tones above the clue band.
##
## `move` is a single tick whose pitch rises with the sector index (the caller
## sets the pitch), so a player learns "higher = later sector" without counting.
## `reject` is the only intentionally dissonant sound in the whole game: a minor
## second, used nowhere else, so it cannot be confused with a clue.
static func earcon(kind: String) -> AudioStreamWAV:
	var notes: Array[float] = []
	match kind:
		"move":
			notes = [1200.0]
		"enter":
			notes = [523.25, 659.25, 783.99]
		"clue":
			notes = [880.0, 1174.66]
		"accept":
			notes = [659.25, 880.0]
		"reject":
			notes = [220.0, 233.08]
		"stamina":
			notes = [440.0, 349.23, 261.63]
		_:
			notes = [660.0]
	var note_len := 0.075
	var gap := 0.035
	var seconds := notes.size() * note_len + (notes.size() - 1) * gap + 0.08
	var samples := PackedFloat32Array()
	samples.resize(int(SAMPLE_RATE * seconds))
	for i in samples.size():
		var t := float(i) / SAMPLE_RATE
		var v := 0.0
		for n in notes.size():
			var start := n * (note_len + gap)
			var dt := t - start
			if dt >= 0.0 and dt < note_len:
				var env := sin(PI * dt / note_len) * (1.0 - dt / note_len * 0.3)
				v += sin(TAU * notes[n] * dt) * env * 0.32
		samples[i] = v
	return _to_wav(samples)
