# Generates the game's sound effects as WAV files with nothing but Ruby stdlib,
# the way the make_*_sprites.rb tools draw the sprites. Run from the repo root:
#
#   ruby tools/make_sound_effects.rb
#
# The small bell that says photographs have gone into the album, and the
# "no" of a camera with no room left.
RATE = 44_100

# Mono, 16 bit. samples are floats between -1 and 1.
def write_wav(path, samples)
  data = samples.map { |s| (s.clamp(-1.0, 1.0) * 32_767).round }.pack("s<*")
  header = ["RIFF", 36 + data.bytesize, "WAVE", "fmt ", 16, 1, 1, RATE, RATE * 2, 2, 16,
            "data", data.bytesize].pack("a4Va4a4VvvVVvva4V")
  File.binwrite(path, header + data)
  puts "#{path}: #{(samples.length / RATE.to_f).round(2)} s"
end

# A struck bell: a few partials that are not quite harmonic, the high ones
# dying first, with a few milliseconds of attack so it does not click.
def bell(seconds, partials)
  (seconds * RATE).to_i.times.map do |i|
    t = i / RATE.to_f
    attack = [t / 0.004, 1.0].min
    attack * partials.sum { |hz, level, decay| level * Math.sin(2 * Math::PI * hz * t) * Math.exp(-decay * t) }
  end
end

# Two notes a fourth apart, the second a little later: "kling".
first = bell(0.7, [[1318.5, 0.32, 7.0], [2640.0, 0.12, 11.0], [3962.0, 0.05, 16.0]])
second = bell(0.6, [[1760.0, 0.30, 7.5], [3524.0, 0.11, 12.0], [5290.0, 0.04, 18.0]])
late = (0.09 * RATE).to_i
album = first.each_with_index.map { |s, i| s + (i >= late ? second[i - late].to_f : 0.0) }
write_wav("sounds/album.wav", album)

# Two short low notes, the second lower: "no". Soft-edged, so it reads as a
# refusal rather than as an alarm.
def blip(seconds, hz)
  (seconds * RATE).to_i.times.map do |i|
    t = i / RATE.to_f
    edge = [t / 0.006, (seconds - t) / 0.03, 1.0].min
    edge * 0.30 * (Math.sin(2 * Math::PI * hz * t) + 0.3 * Math.sin(2 * Math::PI * hz * 3 * t))
  end
end

write_wav("sounds/no.wav", blip(0.11, 233.0) + [0.0] * (0.04 * RATE).to_i + blip(0.16, 174.6))
