# The ground of one segment, painted: its sea floor and the rock standing in
# it, as sheets of sprites laid out in world coordinates.
#
# This used to happen sixty times a second. Every frame the heightmap was cut
# into runs again, every slab clipped to the screen, lit, textured and given
# its faces — some two hundred slabs of it, for ground that never changes. It
# was four fifths of what a frame cost. Now a segment is painted once, whole,
# with no camera anywhere in it, and a frame only places what is in view
# (TerrainSheet#visible).
#
# What a frame still decides is the light. Seen from under the water all rock
# is as dark as the place the view is in, so those pieces are marked and take
# that from the sheet when it is shown; everything else knows its own depth.
# And the hour: dusk and night tint the lot.
class Terrain
  FLOOR_FILL_DEPTH = 1120 # how far down a sand column is filled — a screen height plus slack
  GREEN = [96, 146, 74]       # the green cap on rock that stands well out of the water
  TURF_CAP = 28               # the turf picture: blades, the band, roots thinning out
  TURF_BLADES = 8             # ... of which this much stands up past the rock's edge
  TURF_ROOTS = 20             # px below a crown that belong to its grass and stay clear of sand
  BEACH_LIP = [250, 234, 190] # the dry top of a beach, a shade lighter than its body
  FLOOR_FACE = 150            # how strongly the face shows on the sea floor's cross-section,
  SAND_FACE = 110             # ... and on a beach: sand has less to show than rock
  GREEN_MIN = 96              # rock must clear the water by this much to grow grass — bare wet
                              # rock at the waterline and the low skerries stay stone
  ISLAND_ROCK = [138, 122, 102] # sun-bleached stone — an island wears its own colour,
                                # not the palette of the sea floor around it
  # Waterlogged oak, a century down. The wreck was drawn in the biome's own
  # floor colour before this, which is to say in the colour of the mud it lies
  # in — so the one hand-built thing in the sea read as an outcrop of rock. A
  # ship is made of something, and what it is made of is most of what says ship.
  WRECK_TIMBER = [104, 76, 50]
  BEACH_SAND = [231, 208, 156] # ... except where it meets the water as a beach, which
                               # is sand and has to look like it (IslandWorld tags those
                               # slabs; a rock coast and the skerries never carry it)
  CAVE_DIM = 0.5   # inside a cave it is dark whatever the depth says
  ROOF_FADE = 300  # px under the surface over which rock loses the daylight
  LIGHT_REACH = 60 # px above the middle of the view that rock under water is lit from
  STRATA_SHADE = 2 # how far one terrace's tone is from the next

  GRAIN_TILE = 640 # texture px across; drawn twice the size
  SAND_CAP = 28
  ROCK_LIP = 28
  ROCK_HANG = 10 # how far the ragged edge of a slab hangs below its flat bottom

  FACE_W = 640
  FACE_H = 360
  FACE_MIN = 12  # px: narrower than this and a face is not worth a sprite
  FACE_STEP = 20 # px: slabs whose tops and bottoms differ by no more than this share a face
  FACE_BAND = FACE_H * 2 # px of world a face is judged over: one height of its picture as drawn

  BLEND_W = 192     # px a ramp takes to go from all of the one ground to none of it
  BLEND_TEX_H = 360 # rows of the picture; it closes on itself top to bottom

  # The sea floor of a segment. east: the biome of the sea east of it, where
  # that is a different one — the last stretch runs into it.
  def self.floor(world, east = nil)
    new(world, east, nil).floor
  end

  # The rock of a segment. cut: the world y below which the sea hides it —
  # nil from under the water, where all of it shows.
  def self.roof(world, east = nil, cut = nil)
    new(world, east, cut).roof
  end

  # How lit rock is at a world y: bright where it stands in the sun, losing the
  # daylight over the first stretch under the surface, and after that the
  # inside of a mountain.
  def self.rock_light(world_y)
    above = (world_y - (WATERLINE_Y - ROOF_FADE)) / ROOF_FADE.to_f
    above = 1.0 if above > 1.0
    above = 0.0 if above < 0.0
    (CAVE_DIM + (1.0 - CAVE_DIM) * above) * SeaLight.at(world_y)
  end

  # How lit all rock is for a view from under the water with this camera. That
  # is not each slab's own depth but the view's, a little above the middle of
  # it. A slab is one colour from top to bottom, so two of them side by side —
  # an island's lid, reaching up into the daylight, and the rock between its
  # passages, which does not — were two different stones wherever they met.
  # Down there all of it is as dark as where he is.
  def self.glow(camera_y)
    rock_light(camera_y + SCREEN_HEIGHT / 2 + LIGHT_REACH)
  end

  # Walk a per-column array as runs of equal value: |value, first column, width|.
  # Merging equal columns is what turns the heightmap into terraces to draw.
  def self.each_run(values)
    first = 0
    (1..values.length).each do |col|
      next if col < values.length && values[col] == values[first]

      yield(values[first], first, col - first)
      first = col
    end
  end

  # Ground at a different height is a slightly different tone, so terraces can
  # be told apart. Slightly: every terrace is a column on the screen, and at
  # twice this the floor read as a row of blocks standing side by side — the
  # strata are drawn by the face now, and only need this as a hint.
  def self.strata_shade(height)
    (height.idiv(WorldGenerator::FLOOR_STEP) % 5 - 2) * STRATA_SHADE
  end

  # A colour for a piece of ground: its strata shade and what light it has of
  # its own. glow: it is rock seen from under the water, and takes the rest of
  # its light from where the view is.
  def self.ink(color, shade, dim, glow = false)
    [(color[0] + shade) * dim, (color[1] + shade) * dim, (color[2] + shade) * dim, glow]
  end

  # How far a stretch of ground is into the ramp that ends at edge: 0 before it
  # begins, 1 where the next ground stands.
  def self.ramp_share(world_x, w, edge)
    share = (world_x + w / 2.0 - (edge - BLEND_W)) / BLEND_W
    share.clamp(0.0, 1.0)
  end

  def self.solid(x, y, w, h, ink)
    TerrainSheet.piece({ w: w, h: h, path: :solid }, x, y, ink)
  end

  # A strip of texture laid along the world, tinted. It is cut out of the
  # picture at the world x it covers, so the pebbles stay where they are when
  # the camera moves — and cut in two where it runs off the end of the picture.
  def self.grain(name, x, y, w, h, ink)
    wide = w.idiv(2)
    return [] if wide < 1

    from = x.idiv(2) % GRAIN_TILE
    first = [wide, GRAIN_TILE - from].min
    path = "#{Game::SCENERY}#{name}.png"
    strip = [TerrainSheet.piece({ w: first * 2, h: h, path: path,
                                  source_x: from, source_y: 0, source_w: first, source_h: h / 2 }, x, y, ink)]
    return strip if first == wide

    strip << TerrainSheet.piece({ w: (wide - first) * 2, h: h, path: path,
                                  source_x: 0, source_y: 0, source_w: wide - first, source_h: h / 2 },
                                x + first * 2, y, ink)
  end

  # The face of a piece of ground: patches, strata and cracks laid over its
  # flat colour, cut from one picture at its own place in the world, so two
  # slabs side by side carry the same line across the join. One piece for
  # every time the ground runs off an edge of the picture.
  def self.face(x, bottom, w, h, alpha = 255)
    return [] if w < FACE_MIN

    rows = (h / 2.0).ceil
    cols = w.idiv(2)
    return [] if rows < 2 || cols < 2

    pieces = []
    col = 0
    while col < cols
      from_x = (x.idiv(2) + col) % FACE_W
      wide = [cols - col, FACE_W - from_x].min
      row = 0
      while row < rows
        from_y = (bottom.idiv(2) + row) % FACE_H
        tall = [rows - row, FACE_H - from_y].min
        pieces << TerrainSheet.piece({ w: wide * 2, h: tall * 2, path: "#{Game::SCENERY}face.png", a: alpha,
                                       source_x: from_x, source_y: from_y, source_w: wide, source_h: tall },
                                     x + col * 2, bottom + row * 2)
        row += tall
      end
      col += wide
    end
    pieces
  end

  # The part of a strip of ground that lies in a ramp, as pieces of the ramp's
  # picture in the colour of the ground that is arriving. from is the world x
  # where that other ground stands and the ramp is solid; towards is which way
  # it thins out, +1 east or -1 west. Cut at its place in the world, like a
  # face, so neighbouring strips carry the same ramp on.
  def self.blend(from, towards, x, bottom, w, h, ink)
    zone = towards > 0 ? from : from - BLEND_W
    left = x > zone ? x : zone
    right = x + w < zone + BLEND_W ? x + w : zone + BLEND_W
    return [] if right - left < 2

    rows = (h / 2.0).ceil
    return [] if rows < 1

    cols = ((right - left) / 2.0).ceil
    col = (towards > 0 ? left - from : from - right).idiv(2)
    pieces = []
    row = 0
    while row < rows
      from_y = (bottom.idiv(2) + row) % BLEND_TEX_H
      tall = [rows - row, BLEND_TEX_H - from_y].min
      pieces << TerrainSheet.piece({ w: right - left, h: tall * 2, path: "#{Game::SCENERY}blend.png",
                                     flip_horizontally: towards < 0,
                                     source_x: col, source_y: from_y, source_w: cols, source_h: tall },
                                   left, bottom + row * 2, ink)
      row += tall
    end
    pieces
  end

  # The faces of the rock, laid on after its colours. A slope is a staircase of
  # one-column slabs, and a face per column would be a sprite per column — so
  # neighbours of about the same height are joined and get one face between
  # them, as high as the lowest and as deep as the shallowest of them.
  #
  # Band by band, each as high as the face picture: what neighbours share is
  # then judged over a stretch about the size of a screen, not over the whole
  # of a mountain. Two columns of an island's flank that end five hundred
  # pixels apart far overhead are still one wall where he is looking at them,
  # and judged whole they shared nothing and the narrow one went bare.
  # bodies: [world x, bottom, width, top, strength], in the order the columns run.
  def self.faces(bodies)
    return [] if bodies.empty?

    high = bodies.map { |body| body[3] }.max
    band = bodies.map { |body| body[1] }.min.idiv(FACE_BAND)
    pieces = []
    while band * FACE_BAND < high
      from = band * FACE_BAND
      to = from + FACE_BAND
      within = []
      bodies.each do |x, bottom, w, top, strength|
        bottom = from if bottom < from
        top = to if top > to
        within << [x, bottom, w, top, strength] if top > bottom
      end
      pieces.concat(joined_faces(within))
      band += 1
    end
    pieces
  end

  def self.joined_faces(bodies)
    spans = []
    open = []
    bodies.each do |x, bottom, w, top, strength|
      # Joined only while the highest and the lowest of them stay within a
      # step of each other, at the top and at the bottom: the face reaches as
      # high as the lowest, so that is all any of them is left bare by. Held
      # against the neighbour alone, a long gentle staircase went on joining
      # all the way down and its face sank with it.
      span = open.find do |s|
        (s[:x] + s[:w] - x).abs <= 1 && s[:strength] == strength &&
          [s[:peak], top].max - [s[:top], top].min <= FACE_STEP &&
          [s[:bottom], bottom].max - [s[:base], bottom].min <= FACE_STEP
      end
      if span
        span[:w] = x + w - span[:x]
        span[:top] = top if top < span[:top]
        span[:peak] = top if top > span[:peak]
        span[:bottom] = bottom if bottom > span[:bottom]
        span[:base] = bottom if bottom < span[:base]
      else
        # Whatever lies to the left of this column and was not carried on is done.
        done, open = open.partition { |s| s[:x] + s[:w] < x - 1 }
        spans.concat(done)
        open << { x: x, bottom: bottom, base: bottom, w: w, top: top, peak: top, strength: strength }
      end
    end
    spans.concat(open)
    spans.flat_map { |s| face(s[:x], s[:bottom], s[:w], s[:top] - s[:bottom], s[:strength]) }
  end

  # Sand lying against the rock beside it. A beach ended on a ruled line where
  # its slab met the next one; now it drifts on over the rock for a way, as
  # high as the beach itself is piled. One ramp from each end of a beach, and
  # the rock slabs it crosses share a sprite wherever the drift is the same
  # height on them — on a slope that is all of them.
  # bodies: as faces takes them, with [5] the material, [6] shade, [7] its own
  # light, [8] whether it takes the view's.
  def self.drifts(bodies)
    sands = bodies.select { |body| body[5] == :sand }
    return [] if sands.empty?

    rocks = bodies.select { |body| body[5] == :rock }
    strips = []
    sands.each do |beach|
      west = beach[0]
      east = beach[0] + beach[2] - 1
      [[east, 1], [west, -1]].each do |from, towards|
        # The beach goes on past this end: nothing to drift onto.
        next if sands.any? do |other|
          !other.equal?(beach) && ((towards > 0 ? other[0] : other[0] + other[2] - 1) - from).abs <= 2
        end

        zone = towards > 0 ? from : from - BLEND_W
        color = ink(BEACH_SAND, beach[6], beach[7], beach[8])
        rocks.each do |rock|
          next if rock[0] + rock[2] <= zone || rock[0] >= zone + BLEND_W

          bottom = [beach[1], rock[1]].max
          top = [beach[3], rock[3] - TURF_ROOTS].min
          next if top - bottom < 8

          last = strips.last
          if last && last[:from] == from && last[:bottom] == bottom && last[:top] == top &&
             (last[:x] + last[:w] - rock[0]).abs <= 1
            last[:w] = rock[0] + rock[2] - last[:x]
          else
            strips << { from: from, towards: towards, x: rock[0], w: rock[2],
                        bottom: bottom, top: top, color: color }
          end
        end
      end
    end
    strips.flat_map { |s| blend(s[:from], s[:towards], s[:x], s[:bottom], s[:w], s[:top] - s[:bottom], s[:color]) }
  end

  def initialize(world, east, cut)
    @world = world
    @east = east
    @cut = cut
    @origin = world.index * SCREEN_WIDTH
    @edge = @origin + world.columns * World::COLUMN_WIDTH
  end

  # The sea floor, drawn as terraces: adjacent columns of the same height become
  # one solid filled downward from the sand surface, topped by a lighter cap.
  # Terraces vary in width and their heights snap to a grid, so the bottom reads
  # as chunky pixel steps. Tinting follows the height (like strata) rather than
  # the column, which keeps a terrace one flat colour, and everything darkens
  # with depth.
  def floor
    body = @world.biome.floor_colors[1].map { |c| c - 14 }
    cap = @world.biome.floor_colors[0]
    # Where the next sea begins, and what its floor is made of: the last
    # stretch of this one runs into it instead of stopping on a line.
    east_body = @east && @east.floor_colors[1].map { |c| c - 14 }
    pieces = []
    bodies = []
    Terrain.each_run(@world.floor) do |top, first_col, width|
      x = @origin + first_col * World::COLUMN_WIDTH
      w = width * World::COLUMN_WIDTH + 1
      bodies << [x, top - FLOOR_FILL_DEPTH, w, top - SAND_CAP / 2, FLOOR_FACE]
      shade = Terrain.strata_shade(top)
      dim = SeaLight.at(top)
      pieces << Terrain.solid(x, top - FLOOR_FILL_DEPTH, w, FLOOR_FILL_DEPTH, Terrain.ink(body, shade, dim))
      lip = cap
      if @east
        pieces.concat(Terrain.blend(@edge, -1, x, top - FLOOR_FILL_DEPTH, w, FLOOR_FILL_DEPTH,
                                    Terrain.ink(east_body, shade, dim)))
        lip = Colour.toward(cap, @east.floor_colors[0], Terrain.ramp_share(x, w, @edge))
      end
      # The sunlit top of it: a bright lip, ripples and pebbles, thinning out
      # into the plain colour below.
      pieces.concat(Terrain.grain("sand", x, top - SAND_CAP, w, SAND_CAP, Terrain.ink(lip, shade, dim)))
    end
    # The faces go on last, over the lips: one for each stretch of terraces of
    # about a height, starting below the lowest lip among them.
    TerrainSheet.new(pieces.concat(Terrain.faces(bodies)))
  end

  # Rock hanging overhead — a cave roof, or a whole island seen from the side.
  # A slab that breaks the surface gets earth colours and a band of green along
  # its crown.
  def roof
    return TerrainSheet.new([]) unless @world.roof

    pieces = []
    bodies = []
    Terrain.each_run(@world.roof) do |slabs, first_col, width|
      next if slabs.nil? || slabs.empty?

      slabs.each { |rock| slab(pieces, bodies, rock, first_col, width) }
    end
    pieces.concat(Terrain.drifts(bodies))
    TerrainSheet.new(pieces.concat(Terrain.faces(bodies)))
  end

  private

  # One slab of a column run: its body, the lit rim under it, and grass on top if
  # it stands far enough out of the water.
  def slab(pieces, bodies, rock, first_col, width)
    top = rock[:crown]
    bottom = rock[:ceiling]
    bottom = @cut if @cut && bottom < @cut
    return if top <= bottom # all of it is under the sea, and the sea is not being looked into

    island = rock[:crown] > WATERLINE_Y
    # All of an island is its own stone (rock[:isle]): its foot under the
    # water and the rock between its passages too, which used to be the colour
    # of whatever sea they stood in, right beside the lid that was not.
    stone = island || rock[:isle]
    body = if rock[:sand] then BEACH_SAND
           elsif rock[:wood] then WRECK_TIMBER
           elsif stone then ISLAND_ROCK
           else @world.biome.floor_colors[2]
           end
    material = if rock[:sand] then :sand
               elsif rock[:wood] then :wood
               else :rock
               end
    x = @origin + first_col * World::COLUMN_WIDTH
    w = width * World::COLUMN_WIDTH + 1
    shade = Terrain.strata_shade(rock[:ceiling])
    # From under the water the view lights it (Terrain.glow). From above, it
    # is as lit as its own top: an island's flank standing in the sun.
    glow = @cut.nil?
    dim = glow ? 1.0 : Terrain.rock_light(top)

    bodies << [x, bottom, w, top, rock[:sand] ? SAND_FACE : 255, material, shade, dim, glow]
    pieces << Terrain.solid(x, bottom, w, top - bottom, Terrain.ink(body, shade, dim, glow))
    # Rock under water is the colour of its sea, so it too has to run into the
    # next one. An island is its own stone whatever sea it stands in.
    rim = @world.biome.floor_colors[0]
    if @east && material == :rock && !stone
      pieces.concat(Terrain.blend(@edge, -1, x, bottom, w, top - bottom,
                                  Terrain.ink(@east.floor_colors[2], shade, dim, glow)))
      rim = Colour.toward(rim, @east.floor_colors[0], Terrain.ramp_share(x, w, @edge))
    end
    underside(pieces, rock, x, bottom, w, Terrain.ink(rock[:bedded] ? BEACH_SAND : rim, shade, dim, glow))
    return unless island

    if rock[:crown] > WATERLINE_Y + GREEN_MIN # grass on top of the island, blades standing up past its edge
      pieces.concat(Terrain.grain("turf", x, top - TURF_CAP + TURF_BLADES, w, TURF_CAP,
                                  Terrain.ink(GREEN, shade, 1.0)))
    elsif rock[:sand] # a beach: the same grain the sea floor has
      pieces.concat(Terrain.grain("sand", x, top - SAND_CAP, w, SAND_CAP, Terrain.ink(BEACH_LIP, shade, 1.0)))
    end
  end

  # The lit rim goes on the underside of the rock — but only where that
  # underside is in the picture. Drawn at the slab's own ceiling regardless, it
  # survived the cut at the surface: a skerry's ceiling is 160 px below the
  # water, so from above every island trailed a four-pixel brown line across
  # the open sea in front of it, rock with no rock attached to it.
  def underside(pieces, rock, x, bottom, w, ink)
    return unless bottom == rock[:ceiling]

    if rock[:bedded]
      # Sand lying on its rock: no lit underside, it has none. It thins out
      # downwards into the stone instead — where the stone is in the picture,
      # which from the surface it is not below the waterline.
      return if @cut && bottom - Game::SEAM_H < @cut

      pieces.concat(Terrain.grain("seam", x, bottom - Game::SEAM_H, w, Game::SEAM_H, ink))
    else
      pieces.concat(Terrain.grain("rock", x, bottom - ROCK_HANG, w, ROCK_LIP, ink))
    end
  end
end
