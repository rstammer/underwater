# Generates the scenery: the skies, the sun and moon, the clouds, the light in
# the water, the far ridges, the grain of the sand and the soft edge of the
# dark. Nothing but Ruby stdlib, like the other make_*_sprites tools.
#
#   ruby tools/make_scenery_sprites.rb
#
# Everything here is *painted with few colours and a dither*, the way a
# sixteen-colour adventure had to do a sunset: a handful of flat bands, and a
# checkered seam where two of them meet. That is the look, and it is also what
# keeps these cheap — each is one picture stretched over a large part of the
# screen, so the game draws a sky with one sprite and not with four hundred.
#
# Most of them are white or grey on transparent. The game tints them, so one
# ridge serves every biome and one grain of sand every colour of sea floor.
require "zlib"

OUT = "sprites/scenery"

def png(pixels, w, h)
  raw = +""
  h.times do |y|
    raw << "\x00"
    w.times { |x| raw << pixels[y * w + x].pack("C4") }
  end
  chunk = lambda do |type, data|
    [data.bytesize].pack("N") + type + data + [Zlib.crc32(type + data)].pack("N")
  end
  "\x89PNG\r\n\x1a\n".b +
    chunk.call("IHDR", [w, h, 8, 6, 0, 0, 0].pack("NNC5")) +
    chunk.call("IDAT", Zlib::Deflate.deflate(raw, 9)) +
    chunk.call("IEND", "")
end

def save(name, pixels, w, h)
  Dir.mkdir(OUT) unless Dir.exist?(OUT)
  path = "#{OUT}/#{name}.png"
  File.binwrite(path, png(pixels, w, h))
  puts "#{path}: #{w}x#{h}, #{File.size(path)} B"
end

CLEAR = [0, 0, 0, 0].freeze

def canvas(w, h, fill = CLEAR)
  Array.new(w * h, fill)
end

# The ordered dither: is this pixel on, for a coverage between 0 and 1?
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]].freeze

def dither?(coverage, x, y)
  coverage * 16 > BAYER[y % 4][x % 4] + 0.5
end

# The same roll for the same place, every run: the pictures must not change
# because the tool was run again.
def roll(*keys)
  n = keys.reduce(2_166_136_261) { |acc, k| ((acc ^ (k.to_i & 0xffffffff)) * 16_777_619) & 0xffffffff }
  n ^= n >> 15
  n = (n * 2_246_822_519) & 0xffffffff
  n ^= n >> 13
  (n & 0xffffff) / 16_777_216.0
end

# Smooth noise along a line that closes on itself after `period` steps.
def ring_noise(x, period, cells, seed)
  pos = (x % period) * cells / period.to_f
  i = pos.floor
  f = pos - i
  f = f * f * (3 - 2 * f)
  a = roll(seed, i % cells)
  b = roll(seed, (i + 1) % cells)
  a + (b - a) * f
end

# --- skies -------------------------------------------------------------------
#
# 320 x 180, drawn four times the size: the bottom row is the horizon. Each sky
# is a few bands, horizon first, crowded towards the bottom where a sky does
# its changing.
SKY_W = 320
SKY_H = 180
SKY_REACH = 124 # rows above the horizon over which the bands play out

SKIES = {
  "morgen" => [[255, 222, 176], [252, 196, 168], [226, 186, 196], [178, 188, 222],
               [136, 184, 232], [104, 164, 226], [82, 146, 214]],
  "vormittag" => [[206, 236, 246], [170, 220, 242], [136, 202, 238], [108, 184, 232],
                  [84, 164, 224], [70, 148, 214]],
  "mittag" => [[188, 230, 246], [140, 208, 242], [100, 184, 236], [70, 158, 226],
               [50, 134, 212], [40, 116, 198]],
  "nachmittag" => [[236, 230, 204], [198, 222, 224], [146, 202, 232], [108, 176, 226],
                   [80, 150, 212], [64, 130, 198]],
  "abend" => [[255, 204, 104], [252, 152, 84], [232, 102, 100], [182, 72, 126],
              [118, 56, 134], [66, 44, 116], [36, 32, 88]],
  "nacht" => [[44, 78, 116], [26, 50, 94], [16, 32, 72], [10, 20, 54], [6, 12, 38]],
}.freeze

def sky(name, bands)
  px = canvas(SKY_W, SKY_H)
  edges = (0...bands.length).map { |i| SKY_REACH * (i / (bands.length - 1).to_f)**1.35 }
  SKY_H.times do |y|
    up = SKY_H - 1 - y # rows above the horizon
    band = edges.rindex { |edge| edge <= up } || 0
    band = bands.length - 2 if band > bands.length - 2
    span = edges[band + 1] - edges[band]
    into = ((up - edges[band]) / span).clamp(0.0, 1.0)
    # Flat for the lower two thirds of a band, then a seam into the next.
    seam = ((into - 0.45) / 0.55).clamp(0.0, 1.0)
    SKY_W.times do |x|
      colour = dither?(seam, x, y) ? bands[band + 1] : bands[band]
      px[y * SKY_W + x] = colour + [255]
    end
  end
  stars(px) if name == "nacht"
  save("sky_#{name}", px, SKY_W, SKY_H)
end

def stars(px)
  260.times do |i|
    x = (roll(7, i) * SKY_W).floor
    y = (roll(8, i)**1.6 * (SKY_H - 24)).floor # thicker towards the top
    bright = roll(9, i)
    colour = bright > 0.86 ? [255, 250, 226] : bright > 0.5 ? [186, 200, 232] : [112, 132, 180]
    px[y * SKY_W + x] = colour + [255]
    next unless bright > 0.95 && x > 0 && x < SKY_W - 1 && y > 0 && y < SKY_H - 1

    [[-1, 0], [1, 0], [0, -1], [0, 1]].each { |dx, dy| px[(y + dy) * SKY_W + x + dx] = [150, 170, 214, 255] }
  end
end

# --- sun and moon ------------------------------------------------------------
#
# White, tinted by the game. A flat disc and a dithered glow round it.
def disc(name, size, radius, glow)
  px = canvas(size, size)
  mid = (size - 1) / 2.0
  size.times do |y|
    size.times do |x|
      d = Math.sqrt((x - mid)**2 + (y - mid)**2)
      if d <= radius
        px[y * size + x] = [255, 255, 255, 255]
      elsif d <= glow
        cover = (1.0 - (d - radius) / (glow - radius))**1.6 * 0.7
        px[y * size + x] = [255, 255, 255, 255] if dither?(cover, x, y)
      end
    end
  end
  yield px, mid if block_given?
  save(name, px, size, size)
end

def sun_and_moon
  disc("sun", 48, 9, 23)
  disc("moon", 32, 9, 14) do |px, mid|
    # The dark of the moon, and a few seas on the lit part.
    32.times do |y|
      32.times do |x|
        next unless px[y * 32 + x][3] == 255 && Math.sqrt((x - mid)**2 + (y - mid)**2) <= 9

        shadow = Math.sqrt((x - mid - 5)**2 + (y - mid + 2)**2) <= 8.2
        px[y * 32 + x] = [150, 160, 190, 255] if shadow
      end
    end
    [[11, 12], [12, 12], [11, 13], [9, 17], [10, 18], [13, 20]].each { |x, y| px[y * 32 + x] = [206, 212, 228, 255] }
  end
end

# --- clouds ------------------------------------------------------------------
#
# Flat-bottomed heaps: a row of overlapping humps sitting on a line. Three grey
# levels — lit top, body, shaded belly — which the game tints for the hour.
def cloud(name, w, h, humps)
  px = canvas(w, h)
  base = h - 3
  inside = lambda do |x, y|
    next false if y > base

    humps.any? { |cx, r, squash| ((x - cx) / r.to_f)**2 + ((y - base) / (r * squash).to_f)**2 <= 1.0 }
  end
  h.times do |y|
    w.times do |x|
      next unless inside.call(x, y)

      top = !inside.call(x, y - 1) || !inside.call(x, y - 2)
      belly = y >= base - 2
      shade = if top then 255
              elsif belly then dither?(0.6, x, y) ? 176 : 204
              else dither?(0.22, x, y) ? 214 : 236
              end
      px[y * w + x] = [shade, shade, shade, 255]
    end
  end
  # A ragged underside: a few pixels of the belly hang lower.
  w.times do |x|
    next unless inside.call(x, base) && roll(31, x, w) > 0.55

    px[(base + 1) * w + x] = [176, 176, 176, 255]
  end
  save(name, px, w, h)
end

def clouds
  cloud("cloud_1", 72, 22, [[14, 9, 0.9], [28, 14, 1.0], [44, 11, 0.95], [58, 8, 0.8]])
  cloud("cloud_2", 96, 18, [[12, 7, 0.8], [26, 10, 0.9], [44, 13, 0.95], [62, 10, 0.85], [80, 8, 0.75]])
  cloud("cloud_3", 44, 14, [[10, 6, 0.9], [22, 9, 1.0], [34, 6, 0.8]])
  cloud("cloud_4", 120, 12, [[16, 12, 0.45], [38, 16, 0.5], [62, 18, 0.5], [86, 15, 0.5], [104, 11, 0.42]])
end

# --- light in the water --------------------------------------------------------
#
# Shafts of daylight slanting down from the surface: brightest at the top, each
# thinning out to nothing on its own way down. 640 wide and it closes on itself,
# so two of them side by side make an endless sea.
RAYS_W = 640
RAYS_H = 300

def rays
  px = canvas(RAYS_W, RAYS_H)
  shafts = (0...13).map do |i|
    { x: (i * RAYS_W / 13.0 + roll(41, i) * 30).floor, w: 6 + (roll(42, i) * 22).floor,
      reach: 0.45 + roll(43, i) * 0.55, power: 0.35 + roll(44, i) * 0.4 }
  end
  RAYS_H.times do |y|
    lean = y * 0.34 # they slant: further down is further along
    RAYS_W.times do |x|
      cover = 0.0
      shafts.each do |s|
        off = ((x - s[:x] - lean) % RAYS_W)
        off -= RAYS_W if off > RAYS_W / 2
        width = s[:w] * (1.0 + y / RAYS_H.to_f * 0.8) # and they spread
        next if off.abs > width / 2

        depth = y / (RAYS_H * s[:reach])
        next if depth >= 1.0

        edge = 1.0 - (off.abs / (width / 2))**2
        cover += s[:power] * edge * (1.0 - depth)**1.3
      end
      px[y * RAYS_W + x] = [255, 255, 255, 255] if dither?(cover.clamp(0.0, 0.8), x, y)
    end
  end
  save("rays", px, RAYS_W, RAYS_H)
end

# --- what hangs in the water ---------------------------------------------------
#
# Specks: plankton near the top, snow further down. Sparse, three brightnesses,
# and it closes on itself both ways.
MOTES_W = 640
MOTES_H = 360

def motes
  px = canvas(MOTES_W, MOTES_H)
  420.times do |i|
    x = (roll(51, i) * MOTES_W).floor
    y = (roll(52, i) * MOTES_H).floor
    bright = roll(53, i)
    alpha = bright > 0.85 ? 235 : bright > 0.45 ? 150 : 84
    px[y * MOTES_W + x] = [255, 255, 255, alpha]
    px[y * MOTES_W + (x + 1) % MOTES_W] = [255, 255, 255, alpha / 2] if bright > 0.93
  end
  save("motes", px, MOTES_W, MOTES_H)
end

# --- where two seas meet -----------------------------------------------------------------
#
# Drift hanging in the water along the line between two seas: specks drawn out
# upwards, thick down the middle and thinning to nothing at the sides, over a
# faint haze. It is what there is to *see* where the water changes. Closes on
# itself top to bottom, because the game slides it upwards for ever.
CURTAIN_W = 128
CURTAIN_H = 256

def curtain
  px = canvas(CURTAIN_W, CURTAIN_H)
  mid = (CURTAIN_W - 1) / 2.0
  CURTAIN_H.times do |y|
    CURTAIN_W.times do |x|
      near = 1.0 - (x - mid).abs / mid
      px[y * CURTAIN_W + x] = [255, 255, 255, 46] if dither?(0.34 * near * near, x, y)
    end
  end
  620.times do |i|
    # Two rolls added: most of them near the middle, few at the edges.
    x = ((roll(71, i) + roll(72, i)) / 2.0 * CURTAIN_W).floor
    y = (roll(73, i) * CURTAIN_H).floor
    near = 1.0 - (x - mid).abs / mid
    bright = roll(74, i)
    alpha = (70 + 170 * bright * near).round
    long = bright > 0.8 ? 4 : bright > 0.45 ? 2 : 1
    long.times do |step|
      px[((y + step) % CURTAIN_H) * CURTAIN_W + x] = [255, 255, 255, (alpha * (1.0 - step * 0.2)).round]
    end
  end
  save("curtain", px, CURTAIN_W, CURTAIN_H)
end

# --- where two depths of water meet ----------------------------------------------
#
# The sea is drawn in flat bands. This is the seam between two of them: the
# colour of the band above, thinning out downwards over the top of the one
# below. White; the game tints it.
SEAM_W = 640
SEAM_H = 10

def seam
  px = canvas(SEAM_W, SEAM_H)
  SEAM_H.times do |y|
    cover = 0.88 - y * 0.085
    SEAM_W.times { |x| px[y * SEAM_W + x] = [255, 255, 255, 255] if dither?(cover, x, y) }
  end
  save("seam", px, SEAM_W, SEAM_H)
end

# --- the far ground -------------------------------------------------------------
#
# What stands behind the sea floor you can reach: a skyline of the place, in one
# colour, which the game tints towards the water so it sits far off. Each closes
# on itself. A ground line first, then things are stood on it — domes, branches,
# fronds, pinnacles — and at the end the whole shape gets a lighter rim along
# everything that faces up, which is all the modelling there is.
RIDGE_W = 640
RIDGE_H = 150

class Ridge
  def initialize
    @solid = Array.new(RIDGE_W * RIDGE_H, false)
  end

  def set(x, y)
    return if y < 0 || y >= RIDGE_H

    @solid[y * RIDGE_W + (x.round % RIDGE_W)] = true
  end

  def solid?(x, y)
    return true if y >= RIDGE_H
    return false if y < 0

    @solid[y * RIDGE_W + (x % RIDGE_W)]
  end

  # Fill from the ground line down to the bottom of the picture.
  def ground
    @ground = (0...RIDGE_W).map { |x| yield(x).clamp(6, RIDGE_H - 4).round }
    RIDGE_W.times { |x| (RIDGE_H - @ground[x]...RIDGE_H).each { |y| set(x, y) } }
  end

  # The row the ground is at, so things can be stood on it.
  def foot(x)
    RIDGE_H - @ground[x.round % RIDGE_W]
  end

  def blob(cx, cy, rx, ry)
    (-ry.ceil..ry.ceil).each do |dy|
      (-rx.ceil..rx.ceil).each do |dx|
        set(cx + dx, (cy + dy).round) if (dx / rx.to_f)**2 + (dy / ry.to_f)**2 <= 1.0
      end
    end
  end

  # A line of some thickness from one point to another.
  def limb(x0, y0, x1, y1, thick)
    steps = [(x1 - x0).abs, (y1 - y0).abs].max.ceil + 1
    steps.times do |i|
      t = i / [steps - 1, 1].max.to_f
      x = x0 + (x1 - x0) * t
      y = y0 + (y1 - y0) * t
      thick.times { |k| set(x + k - thick / 2, y.round) }
    end
  end

  # A coral that forks: each limb ends in two shorter ones.
  def branch(x, y, angle, length, depth, seed)
    x1 = x + Math.cos(angle) * length
    y1 = y - Math.sin(angle) * length
    limb(x, y, x1, y1, depth > 1 ? 3 : 2)
    return blob(x1, y1, 1.6, 1.6) if depth.zero?

    spread = 0.38 + roll(seed, depth) * 0.3
    branch(x1, y1, angle + spread, length * 0.72, depth - 1, seed + 1)
    branch(x1, y1, angle - spread, length * 0.72, depth - 1, seed + 2)
  end

  def pixels
    px = canvas(RIDGE_W, RIDGE_H)
    RIDGE_H.times do |y|
      RIDGE_W.times do |x|
        next unless solid?(x, y)

        lit = !solid?(x, y - 1) || !solid?(x, y - 2) || !solid?(x - 1, y)
        dark = !solid?(x + 1, y) || !solid?(x + 2, y)
        shade = if lit then 255
                elsif dark then 188
                else dither?(0.28, x, y) ? 204 : 228
                end
        px[y * RIDGE_W + x] = [shade, shade, shade, 255]
      end
    end
    px
  end
end

def ridge(name)
  shape = Ridge.new
  yield shape
  save("ridge_#{name}", shape.pixels, RIDGE_W, RIDGE_H)
end

def ridges
  # Dunes: long swells, boulders lying on them, tufts of sea grass.
  ridge("dunes") do |r|
    r.ground { |x| 22 + ring_noise(x, RIDGE_W, 5, 61) * 44 + ring_noise(x, RIDGE_W, 13, 62) * 16 }
    14.times do |i|
      x = (roll(63, i) * RIDGE_W).floor
      w = 6 + roll(64, i) * 16
      r.blob(x, r.foot(x) + 2, w, w * (0.5 + roll(65, i) * 0.4))
    end
    26.times do |i|
      x = (roll(66, i) * RIDGE_W).floor
      3.times { |k| r.limb(x + k * 2, r.foot(x + k * 2), x + k * 2 + (k - 1) * 2, r.foot(x) - 6 - roll(67, i, k) * 9, 1) }
    end
  end

  # Reef: heads of coral crowded on a bank — domes, tables and antlers.
  ridge("reef") do |r|
    r.ground { |x| 24 + ring_noise(x, RIDGE_W, 6, 71) * 28 + ring_noise(x, RIDGE_W, 17, 72) * 10 }
    30.times do |i|
      x = (roll(73, i) * RIDGE_W).floor
      foot = r.foot(x)
      kind = roll(74, i)
      if kind < 0.4 # a brain coral: a dome
        w = 9 + roll(75, i) * 16
        r.blob(x, foot + 1, w, w * 0.8)
      elsif kind < 0.65 # a table: a stem and a wide flat top
        h = 14 + roll(75, i) * 18
        w = 12 + roll(76, i) * 14
        r.limb(x, foot, x, foot - h, 4)
        r.blob(x, foot - h, w, 3.2)
      else # an antler
        r.branch(x, foot + 1, Math::PI / 2 + (roll(75, i) - 0.5) * 0.4, 12 + roll(76, i) * 10, 3, 700 + i * 7)
      end
    end
  end

  # Kelp: a low bank and a forest standing off it, every stalk swaying its own
  # way, with blades down both sides.
  ridge("kelp") do |r|
    r.ground { |x| 16 + ring_noise(x, RIDGE_W, 7, 81) * 20 }
    46.times do |i|
      x0 = (roll(82, i) * RIDGE_W).floor
      foot = r.foot(x0)
      height = 44 + roll(83, i) * 86
      wave = 2.5 + roll(84, i) * 3.5
      phase = roll(85, i) * 6.28
      (0..height.floor).each do |up|
        x = x0 + Math.sin(up / 13.0 + phase) * wave * (up / height)
        r.set(x, foot - up)
        r.set(x + 1, foot - up)
        next unless up > 8 && (up % 7).zero?

        side = (up / 7).odd? ? 1 : -1
        r.blob(x + side * 3.5, foot - up - 1, 3.4, 1.6)
      end
    end
  end

  # Spires: broken rock, steep and stepped, some of it leaning.
  ridge("spires") do |r|
    r.ground { |x| 16 + ring_noise(x, RIDGE_W, 8, 91) * 22 + roll(92, (x / 18)) * 10 }
    18.times do |i|
      x = (roll(93, i) * RIDGE_W).floor
      foot = r.foot(x)
      height = 30 + roll(94, i)**1.5 * 92
      half = 7 + roll(95, i) * 13
      lean = (roll(96, i) - 0.5) * 16
      (0..height.floor).each do |up|
        t = up / height
        width = half * (1.0 - t)**0.8
        width = (width / 2.0).ceil * 2 # stepped, not smooth
        mid = x + lean * t
        (-width.round..width.round).each { |dx| r.set(mid + dx, foot - up) }
      end
    end
  end
end

# --- the grain of the sand ---------------------------------------------------------
#
# The top of a terrace: a bright lip, ripples and pebbles under it, and then it
# thins out so the plain colour of the terrace takes over. Grey on transparent;
# the game tints it with the sand's own colour.
SAND_W = 640
SAND_H = 14

def sand
  px = canvas(SAND_W, SAND_H)
  SAND_W.times do |x|
    SAND_H.times do |y|
      shade = if y < 2 then roll(101, (x / 3), y) > 0.82 ? 222 : 255
              elsif y < 7 then 232
              else dither?(1.0 - (y - 6) / 8.0, x, y) ? 226 : nil
              end
      px[y * SAND_W + x] = [shade, shade, shade, 255] if shade
    end
  end
  # Ripple marks: short dark dashes, staggered.
  (0...SAND_W).step(11) do |x|
    row = 3 + (roll(102, x) * 3).floor
    length = 3 + (roll(103, x) * 5).floor
    length.times { |i| px[row * SAND_W + (x + i) % SAND_W] = [196, 196, 196, 255] }
  end
  # Pebbles and the occasional shell.
  46.times do |i|
    x = (roll(104, i) * (SAND_W - 4)).floor
    y = 2 + (roll(105, i) * 5).floor
    if roll(106, i) > 0.7
      px[y * SAND_W + x] = [255, 255, 255, 255]
      px[y * SAND_W + x + 1] = [255, 255, 255, 255]
      px[(y + 1) * SAND_W + x] = [206, 206, 206, 255]
    else
      [[0, 0, 150], [1, 0, 166], [0, 1, 132], [1, 1, 150]].each do |dx, dy, shade|
        px[(y + dy) * SAND_W + x + dx] = [shade, shade, shade, 255]
      end
      px[(y - 1) * SAND_W + x] = [248, 248, 248, 255]
    end
  end
  save("sand", px, SAND_W, SAND_H)
end

# --- rock ------------------------------------------------------------------------------
#
# The lit edge of a slab of rock, upside down from the sand: it hangs. Cracks,
# knobs, and a fringe of weed where it ends.
ROCK_W = 640
ROCK_H = 14

def rock
  px = canvas(ROCK_W, ROCK_H)
  ROCK_W.times do |x|
    hang = (ring_noise(x, ROCK_W, 90, 111) * 5).floor # how ragged the lip is here
    ROCK_H.times do |y|
      from_lip = ROCK_H - 1 - y - hang
      next if from_lip < 0

      shade = if from_lip < 2 then 255
              elsif from_lip < 6 then dither?(0.3, x, y) ? 208 : 232
              else dither?(1.0 - (from_lip - 5) / 8.0, x, y) ? 214 : nil
              end
      px[y * ROCK_W + x] = [shade, shade, shade, 255] if shade
    end
  end
  (0...ROCK_W).step(17) do |x|
    start = x + (roll(112, x) * 9).floor
    (2 + (roll(113, x) * 6).floor).times do |i|
      y = ROCK_H - 4 - i
      next if y < 0

      px[y * ROCK_W + (start + (i / 2)) % ROCK_W] = [150, 150, 150, 255]
    end
  end
  save("rock", px, ROCK_W, ROCK_H)
end

# --- the face of the rock ------------------------------------------------------------------
#
# Laid over any flat piece of ground, whatever colour it is: darker patches,
# strata that break and step, cracks, and a few lit pebbles. Black and white at
# part strength, so it shades the colour under it and does not replace it.
# Closes on itself both ways.
FACE_W = 640
FACE_H = 360

def noise2(x, y, cells_x, cells_y, seed)
  px = (x % FACE_W) * cells_x / FACE_W.to_f
  py = (y % FACE_H) * cells_y / FACE_H.to_f
  ix = px.floor
  iy = py.floor
  fx = px - ix
  fy = py - iy
  fx = fx * fx * (3 - 2 * fx)
  fy = fy * fy * (3 - 2 * fy)
  corner = ->(dx, dy) { roll(seed, (ix + dx) % cells_x, (iy + dy) % cells_y) }
  top = corner.call(0, 0) + (corner.call(1, 0) - corner.call(0, 0)) * fx
  bottom = corner.call(0, 1) + (corner.call(1, 1) - corner.call(0, 1)) * fx
  top + (bottom - top) * fy
end

def face
  px = canvas(FACE_W, FACE_H)
  dark = ->(x, y, a) { px[(y % FACE_H) * FACE_W + (x % FACE_W)] = [0, 0, 0, a] }
  light = ->(x, y, a) { px[(y % FACE_H) * FACE_W + (x % FACE_W)] = [255, 255, 255, a] }
  # Patches: where the rock is a shade darker, and where a shade lighter.
  FACE_H.times do |y|
    FACE_W.times do |x|
      n = noise2(x, y, 9, 6, 121) * 0.65 + noise2(x, y, 23, 15, 122) * 0.35
      dark.call(x, y, 34) if dither?(((n - 0.55) / 0.3).clamp(0.0, 0.85), x, y)
      light.call(x, y, 26) if dither?(((0.34 - n) / 0.3).clamp(0.0, 0.7), x, y)
    end
  end
  # Strata: long lines that hold a level, then step.
  level = 0
  (0...FACE_H).step(26) do |band|
    y = band + 8
    x = 0
    while x < FACE_W
      run = 18 + (roll(123, band, x) * 60).floor
      gap = roll(124, band, x) > 0.72 ? 6 + (roll(125, band, x) * 14).floor : 0
      level = (level + (roll(126, band, x) * 3).floor - 1).clamp(-3, 3)
      (0...run).each do |i|
        dark.call(x + i, y + level, 62)
        light.call(x + i, y + level + 1, 34)
      end
      x += run + gap
    end
  end
  # Cracks: short, steep, and they wander.
  70.times do |i|
    x = (roll(127, i) * FACE_W).floor
    y = (roll(128, i) * FACE_H).floor
    (5 + (roll(129, i) * 16).floor).times do |k|
      dark.call(x, y + k, 74)
      x += (roll(130, i, k) * 3).floor - 1 if k.odd?
    end
  end
  # Pebbles caught in it.
  110.times do |i|
    x = (roll(131, i) * FACE_W).floor
    y = (roll(132, i) * FACE_H).floor
    light.call(x, y, 70)
    light.call(x + 1, y, 70)
    dark.call(x, y + 1, 60)
    dark.call(x + 1, y + 1, 60)
  end
  save("face", px, FACE_W, FACE_H)
end

# --- grass --------------------------------------------------------------------------------
#
# The top of an island that has earth on it: blades standing up past the edge,
# a band of turf, and roots thinning out into the rock below.
TURF_W = 640
TURF_H = 14

def turf
  px = canvas(TURF_W, TURF_H)
  TURF_W.times do |x|
    blade = (roll(141, x) * 4).floor # how far this blade stands up
    TURF_H.times do |y|
      shade = if y < 4 then y >= 4 - blade ? (roll(142, x, y) > 0.5 ? 255 : 226) : nil
              elsif y < 8 then roll(143, x / 2, y) > 0.8 ? 188 : 226
              else dither?(1.0 - (y - 7) / 7.0, x, y) ? 176 : nil
              end
      px[y * TURF_W + x] = [shade, shade, shade, 255] if shade
    end
  end
  save("turf", px, TURF_W, TURF_H)
end

# --- the sea from above ----------------------------------------------------------------------
#
# Looking down at the water you see the sky lying on it: short bright strokes,
# crowded just under the horizon and thinning out towards you. White; the game
# gives them the colour of the sky at the horizon.
SWELL_W = 640
SWELL_H = 120

def swell
  px = canvas(SWELL_W, SWELL_H)
  SWELL_H.times do |y|
    density = 0.5 * (1.0 - y / SWELL_H.to_f)**1.8 + 0.02
    x = (roll(151, y) * 20).floor
    while x < SWELL_W
      length = 3 + (roll(152, x, y) * (4 + y / 6)).floor
      if roll(153, x, y) < density
        length.times { |i| px[y * SWELL_W + (x + i) % SWELL_W] = [255, 255, 255, y < 30 ? 255 : 200] }
      end
      x += length + 2 + (roll(154, x, y) * 9).floor
    end
  end
  save("swell", px, SWELL_W, SWELL_H)
end

# --- one ground into another --------------------------------------------------------------
#
# Where two kinds of ground meet — one sea's floor and the next, a beach and
# the rock behind it — the one is laid over the other through this: solid at
# its left edge, breaking up into tongues and then into dither, gone at the
# right. White; the game gives it the colour of the ground that is arriving.
# Closes on itself top to bottom, so a tall strip can be cut from it twice.
BLEND_TW = 96
BLEND_TH = 360

def blend
  px = canvas(BLEND_TW, BLEND_TH)
  cells_y = 10
  wobble = lambda do |x, y|
    gx = x * 3.0 / BLEND_TW
    gy = (y % BLEND_TH) * cells_y / BLEND_TH.to_f
    ix = gx.floor
    iy = gy.floor
    fx = gx - ix
    fy = gy - iy
    fx = fx * fx * (3 - 2 * fx)
    fy = fy * fy * (3 - 2 * fy)
    at = ->(dx, dy) { roll(171, ix + dx, (iy + dy) % cells_y) }
    top = at.call(0, 0) + (at.call(1, 0) - at.call(0, 0)) * fx
    bottom = at.call(0, 1) + (at.call(1, 1) - at.call(0, 1)) * fx
    top + (bottom - top) * fy
  end
  BLEND_TH.times do |y|
    BLEND_TW.times do |x|
      reach = (1.0 - x / BLEND_TW.to_f) * (1.0 + wobble.call(x, y) * 1.2)
      level = reach.clamp(0.0, 1.0)**1.4
      px[y * BLEND_TW + x] = [255, 255, 255, 255] if x < 2 || dither?(level, x, y)
    end
  end
  save("blend", px, BLEND_TW, BLEND_TH)
end

# --- the edge of the dark ------------------------------------------------------------------
#
# The dark used to stop at a staircase. This is laid over the stairs: clear in
# the middle, thickening through a dither, solid before the steps begin.
#
# And it does not hold still, because it is water. The sheet is a loop of
# frames in which waves run round the rim: a slow three-lobed one going one
# way, a five-lobed one going the other at twice the pace, and a long two-lobed
# swell under both. Where they meet the edge bulges and where they part it
# draws in, so the hole breathes unevenly rather than turning like a wheel.
# Every wave goes round a whole number of times in the loop, which is what
# lets the last frame hand over to the first.
#
# The game leans on two numbers here (Game#fog_edge, and the test beside it):
# every frame is solid from FOG_SOLID of its half-width outward, and FOG_COLS x
# FOG_ROWS frames of FOG px make the sheet.
FOG = 256
FOG_COLS = 6
FOG_ROWS = 4
FOG_CLEAR = 0.5    # where the dither begins, when the water is still
FOG_WAVE = 0.03    # how far the waves carry that, either way
FOG_RAMP = 0.19    # clear to solid
FOG_SOLID = 0.72

def fog_wave(theta, phase)
  (0.55 * Math.sin(3 * theta + phase) +
   0.30 * Math.sin(5 * theta - 2 * phase + 1.1) +
   0.25 * Math.sin(2 * theta + phase + 2.4)) / 1.1
end

def fog
  frames = FOG_COLS * FOG_ROWS
  sheet_w = FOG * FOG_COLS
  px = canvas(sheet_w, FOG * FOG_ROWS)
  mid = (FOG - 1) / 2.0
  frames.times do |frame|
    phase = Math::PI * 2 * frame / frames
    left = (frame % FOG_COLS) * FOG
    top = (frame / FOG_COLS) * FOG
    FOG.times do |y|
      FOG.times do |x|
        d = Math.sqrt((x - mid)**2 + (y - mid)**2) / (FOG / 2.0)
        start = FOG_CLEAR + FOG_WAVE * fog_wave(Math.atan2(y - mid, x - mid), phase)
        cover = ((d - start) / FOG_RAMP).clamp(0.0, 1.0)
        on = cover >= 1.0 || dither?(cover**1.4, x, y)
        raise "fog frame #{frame} is not solid at #{x},#{y} (#{d.round(3)})" if d >= FOG_SOLID && !on

        px[(top + y) * sheet_w + left + x] = [255, 255, 255, 255] if on
      end
    end
  end
  save("fog", px, sheet_w, FOG * FOG_ROWS)
end

# --- where the sea meets the air ---------------------------------------------------------------
#
# The line of the surface: a bright crest that is not straight, and flecks of
# foam riding just under it. Closes on itself.
SURFACE_W = 320
SURFACE_H = 6

def surface
  px = canvas(SURFACE_W, SURFACE_H)
  SURFACE_W.times do |x|
    crest = (Math.sin(x * Math::PI * 2 / 40.0) * 0.9 + Math.sin(x * Math::PI * 2 / 64.0 + 1.3) * 0.7 + 1.6).round
    crest = crest.clamp(0, 3)
    px[crest * SURFACE_W + x] = [255, 255, 255, 255]
    px[(crest + 1) * SURFACE_W + x] = [255, 255, 255, 170]
    px[(crest + 2) * SURFACE_W + x] = [255, 255, 255, 70] if dither?(0.5, x, crest)
  end
  save("surface", px, SURFACE_W, SURFACE_H)
end

SKIES.each { |name, bands| sky(name, bands) }
sun_and_moon
clouds
rays
motes
seam
curtain
ridges
sand
rock
face
turf
swell
blend
fog
surface
