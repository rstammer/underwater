# What the sea and the sky are made of, beyond flat colour. Reopens Game.
#
# The world used to be painted in plain fields: one blue for the sky, bands of
# one colour each for the water, a sand-coloured step for the floor. This file
# is everything laid over and behind those fields to make it a place — a sky
# that knows the hour, light falling through the water, ground standing far off
# behind the ground you can reach, things hanging in the water, grain on the
# sand.
#
# The rule that keeps it affordable: **a picture, not a loop.** Every piece here
# is one of the textures tools/make_scenery_sprites.rb paints, stretched or
# tiled with a handful of sprites. The sky is two sprites, not four hundred
# rects. The browser build pays per primitive, and the whole of this file comes
# to a few dozen.
class Game
  SCENERY = "sprites/scenery/"
  SKY_NAMES = %w[morgen vormittag mittag nachmittag abend nacht].freeze
  SKY_FADE = 0.4 # the last share of an hour over which the next sky comes up
  SKY_SCALE = 4
  SKY_W = 320 * SKY_SCALE
  SKY_H = 180 * SKY_SCALE

  # --- the hour ---------------------------------------------------------------

  # How much of the day is gone, 0 at waking to 1 at the end of the night. The
  # day *is* the energy (see time_of_day), so this is the same clock read finely.
  def day_progress
    energy = state.energy || ENERGY_MAX
    ((ENERGY_MAX - energy) / ENERGY_MAX.to_f).clamp(0.0, 1.0)
  end

  # Which sky is up, and how far the next one has come in over it (0..1).
  def sky_blend
    last = SKY_NAMES.length - 1
    at = day_progress * SKY_NAMES.length
    phase = at.floor
    phase = last if phase > last
    return [phase, 0.0] if phase == last

    [phase, ((at - phase - (1.0 - SKY_FADE)) / SKY_FADE).clamp(0.0, 1.0)]
  end

  # A colour that changes through the day: one entry per sky, blended across
  # the same fade the skies use, so nothing in the picture changes hour alone.
  def by_the_hour(table)
    phase, fade = sky_blend
    from = table[phase]
    to = table[phase + 1] || from
    [from[0] + (to[0] - from[0]) * fade,
     from[1] + (to[1] - from[1]) * fade,
     from[2] + (to[2] - from[2]) * fade]
  end

  # What the hour does to everything the daylight falls on — the water, the
  # sand, the rock. Full and plain until the afternoon, warm and dimmer at dusk,
  # blue and dark at night. Sight is *not* shortened by it (see fog_radius): the
  # night is a colour, not a handicap.
  DAY_SHADE = [[1.0, 1.0, 1.0], [1.0, 1.0, 1.0], [1.0, 1.0, 1.0],
               [1.0, 0.98, 0.95], [0.94, 0.8, 0.88], [0.5, 0.57, 0.8]].freeze

  def day_shade
    by_the_hour(DAY_SHADE)
  end

  def shaded(color)
    shade = day_shade
    [(color[0] * shade[0]).to_i, (color[1] * shade[1]).to_i, (color[2] * shade[2]).to_i]
  end

  # --- the sky -----------------------------------------------------------------

  SUN_TINT = [[255, 224, 170], [255, 246, 208], [255, 252, 234],
              [255, 240, 190], [255, 156, 96], [255, 156, 96]].freeze
  CLOUD_TINT = [[255, 226, 214], [255, 255, 255], [255, 255, 255],
                [255, 246, 230], [255, 168, 150], [62, 76, 124]].freeze
  # Each: picture, its size, where along the sky it starts, how far above the
  # horizon it hangs, how fast it drifts, how much it gives to the camera.
  CLOUDS = [
    ["cloud_2", 96, 18, 140, 250, 0.045, 0.030],
    ["cloud_1", 72, 22, 620, 170, 0.070, 0.045],
    ["cloud_4", 120, 12, 980, 84, 0.030, 0.020],
    ["cloud_3", 44, 14, 380, 118, 0.055, 0.035],
    ["cloud_4", 120, 12, 60, 46, 0.022, 0.015],
    ["cloud_3", 44, 14, 1180, 300, 0.080, 0.050],
  ].freeze

  # Everything above the waterline: the sky for this hour with the next one
  # coming up through it, the sun or the moon, and the clouds. Empty while the
  # camera rests deep and there is no sky in the picture.
  def sky_fill
    waterline = WATERLINE_Y - state.camera_y
    return [] if waterline >= SCREEN_HEIGHT

    phase, fade = sky_blend
    sprites = [sky_sprite(phase, waterline, 255)]
    sprites << sky_sprite(phase + 1, waterline, (fade * 255).to_i) if fade > 0
    sprites << sky_light(waterline)
    sprites.concat(sky_clouds(waterline))
    sprites
  end

  def sky_sprite(phase, waterline, alpha)
    { x: 0, y: waterline, w: SKY_W, h: SKY_H, path: "#{SCENERY}sky_#{SKY_NAMES[phase]}.png", a: alpha }
  end

  # The sun climbs out of the east, stands high at noon and is low and orange
  # in the west by evening; after that it is the moon's sky.
  def sky_light(waterline)
    day = day_progress * SKY_NAMES.length / (SKY_NAMES.length - 1) # 0..1 across the daylight
    if day >= 1.0
      return { x: 930, y: waterline + 250, w: 96, h: 96, path: "#{SCENERY}moon.png",
               anchor_x: 0.5, anchor_y: 0.5 }
    end

    tint = by_the_hour(SUN_TINT)
    { x: 170 + day * 940, y: waterline + 66 + Math.sin(day * Math::PI) * 236,
      w: 144, h: 144, path: "#{SCENERY}sun.png", anchor_x: 0.5, anchor_y: 0.5,
      r: tint[0], g: tint[1], b: tint[2] }
  end

  def sky_clouds(waterline)
    tint = by_the_hour(CLOUD_TINT)
    CLOUDS.map do |name, w, h, start, height, drift, give|
      wide = w * SKY_SCALE
      lap = SCREEN_WIDTH + wide
      x = (start + Kernel.tick_count * drift - state.camera_x * give) % lap - wide
      { x: x, y: waterline + height, w: wide, h: h * SKY_SCALE, path: "#{SCENERY}#{name}.png",
        r: tint[0], g: tint[1], b: tint[2] }
    end
  end

  # --- where the sea meets the air ------------------------------------------------

  SURFACE_TILE = 640 # the crest picture, drawn twice its size
  SURFACE_INK = [226, 242, 250]

  # The bright line where water meets sky: a thin flat line for the eye to hold
  # on to, and two crests riding along it in opposite directions, which is all
  # it takes for the line to look like it is moving.
  def surface_line
    y = WATERLINE_Y - state.camera_y
    ink = shaded(SURFACE_INK)
    line = [{ x: 0, y: y - 1, w: grid.w, h: 3, r: ink[0], g: ink[1], b: ink[2], path: :solid }]
    line.concat(crests(y - 9, Kernel.tick_count * 0.35, 255, ink))
    line.concat(crests(y - 13, -Kernel.tick_count * 0.2 + 250, 120, ink))
  end

  def crests(y, drift, alpha, ink)
    left = -((state.camera_x + drift) % SURFACE_TILE)
    (0..2).map do |i|
      { x: left + i * SURFACE_TILE, y: y, w: SURFACE_TILE, h: 12, path: "#{SCENERY}surface.png",
        a: alpha, r: ink[0], g: ink[1], b: ink[2] }
    end
  end

  # --- the water itself -------------------------------------------------------------

  SEA_EASE = 0.04 # how much of the way to a new sea's colours is covered per tick
  SEA_BAND = 480  # px either side of the line between two seas where they mix

  # The water round him is not one sea's right up to a line and another's past
  # it. Within a band either side of the line it is a mixture: the sea he is
  # in, the one he is nearest, and how much of that one there is — nothing in
  # the middle of a segment, a half on the line itself, which is what makes the
  # two sides of the line agree. Returns [here, there, share of there].
  #
  # Everything the water does to the picture reads from this: its colour, how
  # far he can see through it, and the colour of the dark beyond that. It is a
  # matter of *where he is*, not of when he arrived, so swimming to and fro over
  # a line is a passage both ways.
  def sea_mix
    here = current_world.biome
    local = state.diver_global_x - world_index * SCREEN_WIDTH
    side, gap = if local < SEA_BAND then [-1, local]
                elsif SCREEN_WIDTH - local < SEA_BAND then [1, SCREEN_WIDTH - local]
                end
    return [here, here, 0.0] unless side

    there = world_at(world_index + side).biome
    return [here, here, 0.0] if there.name == here.name

    [here, there, 0.5 * (1.0 - gap / SEA_BAND.to_f)]
  end

  # A number part of the way to another, for mixing two seas' worth of anything.
  def mixed(a, b, share)
    a + (b - a) * share
  end

  # The colours the water is heading for: top and bottom, of the mixture.
  def sea_target
    here, there, share = sea_mix
    [here.water_top.each_with_index.map { |c, i| mixed(c, there.water_top[i], share) },
     here.water_bottom.each_with_index.map { |c, i| mixed(c, there.water_bottom[i], share) }]
  end

  # How far he can see, in the mixture. fog_radius is one sea's answer.
  def sight_radius
    here, there, share = sea_mix
    return fog_radius(here) if share.zero?

    mixed(fog_radius(here), fog_radius(there), share).to_i
  end

  # ... and the colour of the dark past it.
  def sight_color
    here, there, share = sea_mix
    dark = fog_color(here)
    return dark if share.zero?

    other = fog_color(there)
    dark.each_with_index.map { |c, i| mixed(c, other[i], share).to_i }
  end

  # The colours of the water he is in, top and bottom. They belong to the sea
  # (or the two he is between), and they are *eased* towards it as well, so a
  # sea he arrives in some other way than swimming still comes up over a few
  # seconds rather than in one tick.
  def sea_palette
    biome = current_world.biome
    key = [biome.name, Kernel.tick_count]
    return state.sea_palette if state.sea_palette_at == key

    old = state.sea_palette
    fresh = sea_target
    # The first look at any sea is that sea — and so is a jump across the map.
    eased = old && state.sea_palette_tick == Kernel.tick_count - 1 ? ease_palette(old, fresh) : fresh
    state.sea_palette_tick = Kernel.tick_count
    state.sea_palette_at = key
    state.sea_palette = eased
  end

  def ease_palette(old, fresh)
    (0..1).map do |end_|
      (0..2).map { |i| old[end_][i] + (fresh[end_][i] - old[end_][i]) * SEA_EASE }
    end
  end

  # The sea's colour at a world y: the eased palette, bright at the top and deep
  # below, dimmed toward the abyss and shaded by the hour.
  def sea_color_at(world_y)
    top, bottom = sea_palette
    below = WATERLINE_Y - world_y
    below = 0 if below < 0
    t = below / WATER_TWILIGHT.to_f
    t = 1.0 if t > 1.0
    dim = light_at(world_y)
    shade = day_shade

    (0..2).map { |i| ((bottom[i] + (top[i] - bottom[i]) * (1.0 - t)) * dim * shade[i]).to_i }
  end

  SEAM_H = 20

  # Water fills the whole screen in bands, each the colour of the depth it
  # shows, so the gradient stays put in the world as you dive through it. Where
  # two bands meet, the upper one is dithered down into the lower: sixteen
  # colours' worth of gradient, drawn the way sixteen colours had to.
  def world_water(_world)
    band_h = SCREEN_HEIGHT / WATER_BANDS
    colours = (0..WATER_BANDS).map { |i| sea_color_at(i * band_h + state.camera_y) }
    water = []
    (0...WATER_BANDS).each do |i|
      c = colours[i]
      water << { x: 0, y: i * band_h, w: grid.w, h: band_h + 1, r: c[0], g: c[1], b: c[2], path: :solid }
    end
    (0...WATER_BANDS).each do |i|
      above = colours[i + 1]
      next if above == colours[i] # nothing to blend: the abyss is one colour

      water << { x: 0, y: (i + 1) * band_h - SEAM_H, w: grid.w, h: SEAM_H, path: "#{SCENERY}seam.png",
                 r: above[0], g: above[1], b: above[2] }
    end
    water
  end

  # --- depth: what stands and hangs behind the things you can reach ---------------

  RIDGES = { "Sandbank" => "dunes", "Riff" => "reef", "Kelpwald" => "kelp",
             "Tiefsee" => "spires", "Wrack" => "spires", "Quallenfeld" => "dunes" }.freeze
  RIDGE_TILE = 1280 # a ridge picture is 640 wide and drawn twice its size
  RIDGE_TALL = 300
  # Two ranks: how much of the camera's travel each follows, how far above the
  # sea floor it stands, where along itself it starts, and how much of the
  # water's own colour it keeps (the farther, the more it is just water).
  RIDGE_RANKS = [[0.16, 104, 410, 0.9], [0.38, 30, 0, 0.76]].freeze
  RIDGE_FADE = 5      # alpha per tick a ridge comes or goes by
  FLOOR_EASE = 0.05   # how quickly the far ground follows the floor under him

  # Everything behind the sea floor and in front of the water: the far ground,
  # the light from above, the specks. Drawn straight after the water, so the
  # sky, the floor, the rock and the fog all still cover it where they should.
  def sea_depth
    return [] unless submerged_visible?

    follow_the_sea
    far_ground + light_shafts + specks + sea_curtain
  end

  CURTAIN_SCALE = 3
  CURTAIN_W = 128 * CURTAIN_SCALE
  CURTAIN_TILE = 256 * CURTAIN_SCALE
  CURTAIN_RISE = 0.5 # px per tick the drift climbs
  CURTAIN_ALPHA = 185

  # Where two different seas meet there is something to see for it: drift
  # hanging in the water along the line, rising slowly. The water turns another
  # colour here and he sees further or less far (sea_mix) — this is what that
  # can be put down to, so the line reads as a place in the sea and not as a
  # seam in the program.
  #
  # Two sprites to a line, one above the other, and only for a line that is on
  # the screen. It stays put in the world as he dives past it, and climbs.
  def sea_curtain(tick = Kernel.tick_count)
    first = state.camera_x.idiv(SCREEN_WIDTH)
    last = (state.camera_x + SCREEN_WIDTH).idiv(SCREEN_WIDTH) + 1
    (first..last).flat_map do |index|
      x = index * SCREEN_WIDTH - state.camera_x - CURTAIN_W / 2
      next [] if x >= SCREEN_WIDTH || x + CURTAIN_W <= 0

      west = world_at(index - 1).biome
      east = world_at(index).biome
      next [] if west.name == east.name

      ink = shaded(toward(west.water_top, east.water_top, 0.5).map { |c| (c + 255) / 2 })
      bottom = -((state.camera_y - tick * CURTAIN_RISE) % CURTAIN_TILE)
      (0..1).map do |row|
        { x: x, y: bottom + row * CURTAIN_TILE, w: CURTAIN_W, h: CURTAIN_TILE,
          path: "#{SCENERY}curtain.png", a: CURTAIN_ALPHA, r: ink[0], g: ink[1], b: ink[2] }
      end
    end
  end

  # The two things that ease rather than jump: which ridge stands back there,
  # and how high the ground it stands on is.
  def follow_the_sea
    return if state.sea_followed_at == Kernel.tick_count

    state.sea_followed_at = Kernel.tick_count
    floor = WorldGenerator.floor_y_at(state.diver_global_x)
    state.far_floor = state.far_floor ? state.far_floor + (floor - state.far_floor) * FLOOR_EASE : floor

    kind = RIDGES[current_world.biome.name]
    state.ridges ||= []
    state.ridges.each { |ridge| ridge[:alpha] += ridge[:kind] == kind ? RIDGE_FADE : -RIDGE_FADE }
    state.ridges.each { |ridge| ridge[:alpha] = 255 if ridge[:alpha] > 255 }
    state.ridges = state.ridges.select { |ridge| ridge[:alpha] > 0 }
    return if kind.nil? || state.ridges.any? { |ridge| ridge[:kind] == kind }

    # The first ridge of a dive is simply there; one met by swimming fades in.
    state.ridges << { kind: kind, alpha: state.ridges.empty? && !state.ridge_seen ? 255 : RIDGE_FADE }
    state.ridge_seen = true
  end

  def far_ground
    (state.ridges || []).flat_map do |ridge|
      RIDGE_RANKS.flat_map { |rank| ridge_rank(ridge, rank) }
    end
  end

  def ridge_rank(ridge, rank)
    follows, rise, start, water = rank
    y = state.far_floor + rise - 60 - state.camera_y
    return [] if y >= SCREEN_HEIGHT || y + RIDGE_TALL <= 0

    sea = sea_color_at(state.far_floor + rise + 80)
    left = -((state.camera_x * follows + start) % RIDGE_TILE)
    (0..1).map do |i|
      { x: left + i * RIDGE_TILE, y: y, w: RIDGE_TILE, h: RIDGE_TALL,
        path: "#{SCENERY}ridge_#{ridge[:kind]}.png", a: ridge[:alpha],
        r: sea[0] * water, g: sea[1] * water, b: sea[2] * water }
    end
  end

  RAYS_TILE = 1280
  RAYS_TALL = 600
  RAY_INK = [[255, 232, 190], [255, 250, 226], [255, 255, 240],
             [255, 244, 206], [255, 170, 120], [120, 150, 220]].freeze
  RAY_POWER = [44, 54, 62, 52, 40, 12].freeze # how strong, by the hour (as alpha)

  # Daylight coming down through the surface. It hangs from the waterline, sways
  # a little and breathes a little, and at night there is next to none of it.
  def light_shafts
    top = WATERLINE_Y - state.camera_y
    return [] if top <= 0 || top - RAYS_TALL >= SCREEN_HEIGHT

    phase, fade = sky_blend
    power = RAY_POWER[phase] + ((RAY_POWER[phase + 1] || RAY_POWER[phase]) - RAY_POWER[phase]) * fade
    power *= 0.82 + 0.18 * Math.sin(Kernel.tick_count / 70.0)
    ink = by_the_hour(RAY_INK)
    sway = Math.sin(Kernel.tick_count / 240.0) * 36
    left = -((state.camera_x * 0.55 + sway) % RAYS_TILE)
    (0..1).map do |i|
      { x: left + i * RAYS_TILE, y: top - RAYS_TALL, w: RAYS_TILE, h: RAYS_TALL,
        path: "#{SCENERY}rays.png", a: power, r: ink[0], g: ink[1], b: ink[2] }
    end
  end

  SPECK_INK = [214, 236, 226]
  SNOW_INK = [150, 196, 230]

  # What hangs in the water: plankton that drifts with the current near the
  # top, and snow that falls and falls further down. Two sheets at two
  # distances; the nearer one is coarser, slower and fainter.
  def specks
    deep = (1.0 - light_at(state.depth_y)) / ABYSS_DIM # 0 in daylight, 1 in the abyss
    ink = (0..2).map { |i| SPECK_INK[i] + (SNOW_INK[i] - SPECK_INK[i]) * deep }
    tick = Kernel.tick_count
    sheet(0.62, tick * 0.11, tick * (0.03 + deep * 0.2), 2, 70 + deep * 40, ink) +
      sheet(0.34, tick * 0.05 + 300, tick * (0.02 + deep * 0.12) + 200, 4, 46, ink)
  end

  # One sheet of specks, as the (up to four) copies it takes to cover the screen
  # from wherever the camera stands.
  def sheet(follows, drift_x, drift_y, scale, alpha, ink)
    w = 640 * scale
    h = 360 * scale
    left = -((state.camera_x * follows + drift_x) % w)
    bottom = -((state.camera_y * follows - drift_y) % h)
    tiles = []
    x = left
    while x < SCREEN_WIDTH
      y = bottom
      while y < SCREEN_HEIGHT
        tiles << { x: x, y: y, w: w, h: h, path: "#{SCENERY}motes.png", a: alpha,
                   r: ink[0], g: ink[1], b: ink[2] }
        y += h
      end
      x += w
    end
    tiles
  end

  # --- grain: the sand and the rock ---------------------------------------------------

  GRAIN_TILE = 640 # texture px across; drawn twice the size
  SAND_CAP = 28
  ROCK_LIP = 28
  ROCK_HANG = 10 # how far the ragged edge of a slab hangs below its flat bottom

  # A strip of texture laid along the world, tinted. It is cut out of the
  # picture at the world x it covers, so the pebbles stay where they are when
  # the camera moves — and cut in two where it runs off the end of the picture.
  def grain(name, x, y, w, h, color)
    wide = w.idiv(2)
    return [] if wide < 1

    from = (x + state.camera_x).round.idiv(2) % GRAIN_TILE
    first = [wide, GRAIN_TILE - from].min
    strip = [{ x: x, y: y, w: first * 2, h: h, path: "#{SCENERY}#{name}.png",
               source_x: from, source_y: 0, source_w: first, source_h: h / 2,
               r: color[0], g: color[1], b: color[2] }]
    return strip if first == wide

    strip << { x: x + first * 2, y: y, w: (wide - first) * 2, h: h, path: "#{SCENERY}#{name}.png",
               source_x: 0, source_y: 0, source_w: wide - first, source_h: h / 2,
               r: color[0], g: color[1], b: color[2] }
  end

  FACE_W = 640
  FACE_H = 360
  FACE_MIN = 12 # px: narrower than this and a face is not worth a sprite

  # The face of a piece of ground: patches, strata and cracks laid over its
  # flat colour, cut from one picture at its own place in the world, so two
  # slabs side by side carry the same line across the join. Given in world
  # coordinates; only the part on the screen is drawn. Up to four pieces where
  # the ground runs off the edge of the picture.
  def face(world_x, world_bottom, w, h, alpha = 255)
    return [] if w < FACE_MIN

    low = [world_bottom, (state.camera_y.floor.idiv(2) - 1) * 2].max
    high = [world_bottom + h, state.camera_y + SCREEN_HEIGHT + 2].min
    rows = ((high - low) / 2.0).ceil
    cols = w.idiv(2)
    return [] if rows < 2 || cols < 2

    pieces = []
    col = 0
    while col < cols
      from_x = (world_x.idiv(2) + col) % FACE_W
      wide = [cols - col, FACE_W - from_x].min
      row = 0
      while row < rows
        from_y = (low.idiv(2) + row) % FACE_H
        tall = [rows - row, FACE_H - from_y].min
        pieces << { x: world_x + col * 2 - state.camera_x, y: low + row * 2 - state.camera_y,
                    w: wide * 2, h: tall * 2, path: "#{SCENERY}face.png", a: alpha,
                    source_x: from_x, source_y: from_y, source_w: wide, source_h: tall }
        row += tall
      end
      col += wide
    end
    pieces
  end

  # --- one ground into another ---------------------------------------------------------

  BLEND_W = 192     # px a ramp takes to go from all of the one ground to none of it
  BLEND_TEX_H = 360 # rows of the picture; it closes on itself top to bottom

  # The part of a strip of ground that lies in a ramp, as pieces of the ramp's
  # picture in the colour of the ground that is arriving. from is the world x
  # where that other ground stands and the ramp is solid; towards is which way
  # it thins out, +1 east or -1 west. The strip is given in world coordinates
  # and cut down to the ramp and to the screen. Cut at its place in the world,
  # like a face, so neighbouring strips carry the same ramp on.
  def blend(from, towards, world_x, world_bottom, w, h, color)
    zone = towards > 0 ? from : from - BLEND_W
    left = world_x > zone ? world_x : zone
    right = world_x + w < zone + BLEND_W ? world_x + w : zone + BLEND_W
    return [] if right - left < 2

    low = [world_bottom, (state.camera_y.floor.idiv(2) - 1) * 2].max
    high = [world_bottom + h, state.camera_y + SCREEN_HEIGHT + 2].min
    rows = ((high - low) / 2.0).ceil
    return [] if rows < 1

    cols = ((right - left) / 2.0).ceil
    col = (towards > 0 ? left - from : from - right).idiv(2)
    pieces = []
    row = 0
    while row < rows
      from_y = (low.idiv(2) + row) % BLEND_TEX_H
      tall = [rows - row, BLEND_TEX_H - from_y].min
      pieces << { x: left - state.camera_x, y: low + row * 2 - state.camera_y,
                  w: right - left, h: tall * 2, path: "#{SCENERY}blend.png",
                  r: color[0], g: color[1], b: color[2], flip_horizontally: towards < 0,
                  source_x: col, source_y: from_y, source_w: cols, source_h: tall }
      row += tall
    end
    pieces
  end

  # A colour part of the way to another: 0 is the first, 1 the second.
  def toward(color, other, share)
    color.each_with_index.map { |c, i| (c + (other[i] - c) * share).round }
  end

  # How far a stretch of ground is into the ramp that ends at edge: 0 before it
  # begins, 1 where the next ground stands.
  def ramp_share(world_x, w, edge)
    share = (world_x + w / 2.0 - (edge - BLEND_W)) / BLEND_W
    share.clamp(0.0, 1.0)
  end

  # The sea east of this stretch, if it is a different one — the one whose
  # ground this stretch has to run into.
  def east_sea(world)
    east = world_at(world.index + 1).biome
    east.name == world.biome.name ? nil : east
  end

  # --- the sea from above ----------------------------------------------------------------

  SWELL_TILE = 1280
  SWELL_TALL = 240
  # The colour of each sky where it meets the sea: that is what lies on the water.
  SKY_ON_WATER = [[255, 226, 186], [214, 240, 250], [206, 238, 252],
             [240, 236, 214], [255, 190, 110], [70, 106, 150]].freeze
  SWELL_POWER = [150, 96, 84, 110, 190, 120].freeze

  # From the air the water is a mirror: strokes of the horizon's colour, crowded
  # under the horizon and thinning towards the bottom of the screen, sliding
  # along. Only up here — under water there is no sky on it.
  def swell
    return [] if submerged_visible?

    top = WATERLINE_Y - state.camera_y
    return [] if top <= 0

    phase, fade = sky_blend
    power = SWELL_POWER[phase] + ((SWELL_POWER[phase + 1] || SWELL_POWER[phase]) - SWELL_POWER[phase]) * fade
    ink = by_the_hour(SKY_ON_WATER)
    left = -((state.camera_x * 0.9 + Kernel.tick_count * 0.12) % SWELL_TILE)
    (0..1).map do |i|
      { x: left + i * SWELL_TILE, y: top - SWELL_TALL - 6, w: SWELL_TILE, h: SWELL_TALL,
        path: "#{SCENERY}swell.png", a: power, r: ink[0], g: ink[1], b: ink[2] }
    end
  end

  # A terrace colour as sand() would tint it: strata shade, depth, hour.
  def lit(color, shade, dim)
    hour = day_shade
    [((color[0] + shade) * dim * hour[0]).to_i,
     ((color[1] + shade) * dim * hour[1]).to_i,
     ((color[2] + shade) * dim * hour[2]).to_i]
  end

  # --- the edge of the dark ----------------------------------------------------------------

  # The blocks start further out than the sight radius, because the soft edge
  # takes the outer part of the clear circle for its dither. In proportion: a
  # wide view gets a wide edge, and the tight dark of the abyss a narrow one.
  def fog_pad(radius)
    radius * 0.22 + 24
  end

  # The dark is still built of blocks (see FogOfWar) — it has to be, the terrain
  # behind it is skipped on the strength of it being opaque. This lies over the
  # staircase the blocks end in: clear in the middle, dithering up to solid
  # before the first step, and reaching out past the last one.
  #
  # The blocks are decided by their bottom-left corners, so the hole they leave
  # sits half a cell up and to the right of the diver; the edge is centred on
  # the hole, not on him. Every frame of the picture is solid from 0.72 of its
  # half-width, which is inside the innermost step for any radius the game has.
  #
  # It moves: the picture is a sheet of frames with waves running round the
  # rim (tools/make_scenery_sprites.rb), and this shows one after another. The
  # sprite stays where it is and the size it is — only the piece of the sheet
  # changes, so the dark laps at the edge of what he can see without costing a
  # single primitive more.
  FOG_TILE = 256
  FOG_COLS = 6
  FOG_ROWS = 4
  FOG_FRAMES = FOG_COLS * FOG_ROWS
  FOG_FRAME_TICKS = 10 # six frames a second: a slow swell, and four seconds round

  def fog_frame(tick = Kernel.tick_count)
    tick.idiv(FOG_FRAME_TICKS) % FOG_FRAMES
  end

  def fog_edge(radius, color, tick = Kernel.tick_count)
    half = radius + fog_pad(radius) + FogOfWar::CELL * 0.8
    middle = FogOfWar::CELL / 2
    frame = fog_frame(tick)
    { x: state.player_x + middle - half, y: state.player_y + middle - half, w: half * 2, h: half * 2,
      path: "#{SCENERY}fog.png", r: color[0], g: color[1], b: color[2],
      tile_x: (frame % FOG_COLS) * FOG_TILE, tile_y: frame.idiv(FOG_COLS) * FOG_TILE,
      tile_w: FOG_TILE, tile_h: FOG_TILE }
  end
end
