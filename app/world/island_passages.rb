# The water inside an island: the tunnel through its base, the chambers and
# galleries off it, and the air trapped under their roofs. Reopens IslandWorld
# (island_world.rb).
class IslandWorld
  # What the water stands on: the tunnel's floor inside the island, and the
  # sea's own out under its foot.
  def ground_y_at(world_x)
    return tunnel_floor_y_at(world_x) if world_x >= first_x && world_x < last_x

    WorldGenerator.floor_y_at(world_x)
  end

  # The tunnel's roof where nothing else is going on: level across each
  # terrace, over the highest ground under it.
  def plain_ceiling_at(world_x)
    from = WorldGenerator.terrace_start(world_x)
    to = from + WorldGenerator.terrace_width(world_x) - World::COLUMN_WIDTH
    ground = ground_y_at(from)
    far = ground_y_at(to)
    (far > ground ? far : ground) + tunnel_height_at(world_x)
  end

  # Here and there a tooth hangs from the roof, or a pocket is broken up into it.
  # Read by the half-terrace-block, not the terrace: a tooth one column wide
  # is a needle, and a roof with a needle in every other column is a comb.
  def tooth(terrace_x)
    cell = terrace_x.idiv(TOOTH_CELL) * TOOTH_CELL
    roll = rough(cell, 1)
    return -(16 + (rough(cell, 2) * 4).to_i * 8) if roll > 0.84
    return 8 + (rough(cell, 2) * 4).to_i * 8 if roll < 0.22

    0
  end

  def chamber_at(world_x)
    chambers.find { |c| world_x >= c[:from] && world_x < c[:to] }
  end

  def near_a_chamber?(world_x)
    chambers.any? { |c| world_x >= c[:from] - APRON && world_x < c[:to] + APRON }
  end

  # How much lower a dome's roof hangs this close to its own edge: it is an
  # arch. Never as much as the air is deep, so there is air under all of it.
  def shoulder(inset, key)
    wide = (rough(key, 3) * 2).to_i * 8
    return 56 + (rough(key, 4) * 2).to_i * 8 if inset < 16 + wide
    return 32 if inset < 40 + wide
    return 16 if inset < 64 + wide

    0
  end

  # The roof of a dome between two edges, at this x.
  def arch(top, from, to, world_x)
    west = world_x - from
    east = to - World::COLUMN_WIDTH - world_x
    top - (west < east ? shoulder(west, from) : shoulder(east, to))
  end

  # How far below the air a dome's wall has stepped, this far outside it.
  def apron_drop(distance, key)
    step = (distance - World::COLUMN_WIDTH).idiv(16)
    16 + step * 32 + (rough(key + step * 8, 5) * 2).to_i * 8
  end

  # Beside a chamber the tunnel's roof climbs to it in steps — and is held
  # under the water standing in the chamber, or the air would run out along it.
  def beside_a_chamber(world_x, plain)
    chambers.each do |c|
      distance = if world_x < c[:from] then c[:from] - world_x
                 elsif world_x >= c[:to] then world_x - c[:to] + World::COLUMN_WIDTH
                 end
      next if distance.nil? || distance > APRON

      line = c[:ceiling] - AIR_DEPTH
      stair = line - apron_drop(distance, world_x < c[:from] ? c[:from] : c[:to])
      roof = stair > plain ? stair : plain
      return roof > line - 16 ? line - 16 : roof
    end
    plain
  end

  # The lid's underside beside a chimney: it climbs toward the passage above
  # rather than standing as the chimney's other wall.
  def leaning(corridor, world_x, crown)
    return corridor if near_a_chamber?(world_x)

    galleries.each do |g|
      west = world_x < g[:from]
      distance = if west then g[:from] - world_x
                 elsif !g[:dead_end] && world_x >= g[:to] then world_x - g[:to] + World::COLUMN_WIDTH
                 end
      next if distance.nil?

      key = west ? g[:from] : g[:to]
      width = slope_width(g[:ceiling] - corridor_ceiling_at(west ? g[:from] - 8 : g[:to]), LEAN)
      next if distance > width

      lifted = corridor + step8((g[:ceiling] - corridor) * slope_share(distance - 8, width, key, 7))
      lifted = crown - ROCK_SPAN if lifted > crown - ROCK_SPAN
      return lifted > corridor ? lifted : corridor
    end
    corridor
  end

  # How wide a slope standing in for a wall of this height is.
  def slope_width(height, least)
    width = step8(height * 0.3)
    width = least if width < least
    width > SLOPE_MAX ? SLOPE_MAX : width
  end

  # How much of the wall is still standing this far along its slope: nearly
  # all of it at the chimney, none at the far end, in SLOPE_STEPS uneven steps.
  def slope_share(distance, width, key, salt)
    step = (distance * SLOPE_STEPS).idiv(width)
    share = 1.0 - (step + 0.2 + rough(key + step * 8, salt) * 0.8) / SLOPE_STEPS
    share < 0.0 ? 0.0 : share
  end

  # The rock between the corridor and the passage over it. Towards a chimney
  # it thins from above and from below until there is none: a nose, where it
  # used to end on a vertical line.
  def between_levels(gallery, world_x, corridor)
    bite = nose_bite(gallery, world_x)
    floor = gallery_floor_at(gallery, world_x)
    thick = floor - corridor
    crown = floor - step8(thick * bite * 0.55)
    ceiling = corridor + step8(thick * bite * 0.45)
    crown - ceiling < SKIN ? nil : rock(ceiling, crown)
  end

  # How much of that rock is gone here: all of it at the chimney, none of it
  # NOSE further in.
  def nose_bite(gallery, world_x)
    distance = world_x - (gallery[:from] + SHAFT_W)
    key = gallery[:from]
    unless gallery[:dead_end]
      other = gallery[:to] - SHAFT_W - World::COLUMN_WIDTH - world_x
      if other < distance
        distance = other
        key = gallery[:to]
      end
    end
    edge = key == gallery[:from] ? gallery[:from] + SHAFT_W : gallery[:to] - SHAFT_W - World::COLUMN_WIDTH
    width = slope_width(gallery[:floor] - corridor_ceiling_at(edge), NOSE)
    return 0.0 if distance >= width

    slope_share(distance, width, key, 6)
  end

  # The corridor's own roof: a chamber dome where there is one, otherwise the
  # rolling tunnel height — never tighter than the diver.
  def corridor_ceiling_at(world_x)
    base = ground_y_at(world_x)
    ceiling = chamber_ceiling_at(world_x) || beside_a_chamber(world_x, plain_ceiling_at(world_x))
    ceiling - base < MIN_GAP ? base + MIN_GAP : ceiling
  end

  def gallery_at(world_x)
    galleries.find { |g| world_x >= g[:from] && world_x < g[:to] }
  end

  # A chimney sits at each open end of a gallery. A dead end has one only — the
  # far end is where the passage stops.
  def shaft?(gallery, world_x)
    return true if world_x < gallery[:from] + SHAFT_W
    return false if gallery[:dead_end]

    world_x >= gallery[:to] - SHAFT_W
  end

  # The roof of a gallery, lifted over the last stretch of a dead end so the air
  # trapped up there has somewhere to sit.
  def gallery_ceiling_at(gallery, world_x)
    plain = gallery[:ceiling] + gallery_pocket(gallery, world_x) - closing(gallery, world_x)
    return plain unless gallery[:dome]

    from = gallery[:to] - DOME_SPAN
    top = gallery[:ceiling] + GALLERY_RISE
    return arch(top, from, gallery[:to], world_x) if world_x >= from

    # Up to it the roof climbs in steps, under the water standing in there.
    distance = from - world_x
    return plain if distance > APRON

    stair = top - AIR_DEPTH - apron_drop(distance, from)
    stair > plain ? stair : plain
  end

  # A passage is not bored: its roof is broken up into pockets here and there,
  # and its floor is worn down. Both only ever make more water, so whatever fit
  # still fits.
  def gallery_pocket(gallery, world_x)
    cell = world_x.idiv(TOOTH_CELL) * TOOTH_CELL
    roll = rough(cell, 12)
    roll < 0.4 ? 8 + (roll * 10).to_i * 8 : 0 # 8..32, over two terraces in five
  end

  def gallery_floor_at(gallery, world_x)
    cell = world_x.idiv(TOOTH_CELL) * TOOTH_CELL
    roll = rough(cell, 13)
    gallery[:floor] - (roll < 0.45 ? 8 + (roll * 6).to_i * 8 : 0) + closing(gallery, world_x)
  end

  # A passage that simply stops (no air at the end of it) used to stop on a
  # wall. It closes up instead: the roof comes down and the floor comes up, a
  # step at a time, as far as a diver can still turn round in.
  def closing(gallery, world_x)
    return 0 unless gallery[:dead_end] && !gallery[:dome]

    left = gallery[:to] - World::COLUMN_WIDTH - world_x
    return 0 if left >= DEAD_END

    room = gallery[:ceiling] - gallery[:floor] - MIN_GAP
    return 0 if room <= 0

    step = 3 - left.idiv(DEAD_END.idiv(4)) # 0 at the start of it, 3 at the very end
    step8(room * (step + 1) / 8.0)
  end

  # Where the upper passages run. Rolled from the home sector, then *fitted*: a
  # gallery is level, so it only exists where it fits between the highest point
  # of the corridor below and the thinnest part of the island above. Where it
  # doesn't fit there simply isn't one — which is why a flat, low island has a
  # plain corridor and a tall one is riddled.
  def galleries
    @galleries ||= begin
      list = []
      @gallery_rolls.first(@gallery_count).each_with_index do |roll, i|
        # Two galleries get their own half of the island, or they'd sit on top of
        # each other and the second would always be thrown away.
        from = snap(first_x + (span * (0.12 + i * 0.42 + roll[:spot] * 0.3)).to_i)
        to = snap(from + roll[:span])
        limit = last_x - GALLERY_GAP
        to = limit if to > limit
        next if to - from < GALLERY_MIN
        next if list.any? { |g| g[:to] + GALLERY_GAP > from && g[:from] - GALLERY_GAP < to }
        next if shafts_hit_a_chamber?(from, to, roll[:dead_end])
        next if blue_hole && from - GALLERY_GAP < blue_hole[:to] && to + GALLERY_GAP > blue_hole[:from]

        fitted = fit_gallery(from, to, roll[:dead_end])
        list << fitted if fitted
      end
      list
    end
  end

  # A gallery may run *over* a chamber, but a chimney may not come up through
  # one. A chimney takes the rock away between the levels — including the dome
  # that was holding the chamber's air up — and the diver, surfacing in air with
  # nothing above it, floats there and can go no further. So the two keep apart.
  def shafts_hit_a_chamber?(from, to, dead_end)
    shafts = [[from, from + SHAFT_W]]
    shafts << [to - SHAFT_W, to] unless dead_end
    shafts.any? do |shaft_from, shaft_to|
      chambers.any? { |c| c[:to] > shaft_from - MARGIN && c[:from] < shaft_to + MARGIN }
    end
  end

  # Does a level passage fit through here, with rock above and below it? It is
  # allowed to run over a chamber — corridor_ceiling_at already includes the
  # dome, so the gallery simply sits higher where it passes one. (Refusing to
  # cross a chamber was what left almost every island with a plain corridor: a
  # single chamber sits right in the middle, exactly where a gallery wants to be.)
  def fit_gallery(from, to, dead_end)
    roof_below = WATERLINE_Y - 100_000
    lid = WATERLINE_Y + 100_000
    x = from
    while x < to
      ceiling = corridor_ceiling_at(x)
      roof_below = ceiling if ceiling > roof_below
      crown = crown_y_at(x)
      lid = crown if crown < lid
      x += World::COLUMN_WIDTH
    end

    floor_y = roof_below + ROCK_SPAN
    # Stay under water — a passage flooded to the roof, not a hall with a sky —
    # and leave the island a lid.
    top = [WATERLINE_Y - MIN_GAP, lid - ROCK_SPAN].min
    room = top - floor_y
    return nil if room < MIN_GAP

    ceiling = floor_y + (room < GALLERY_HEIGHT ? room : GALLERY_HEIGHT)
    dome = dead_end && ceiling + GALLERY_RISE <= top
    { from: from, to: to, floor: floor_y, ceiling: ceiling, dead_end: dead_end, dome: dome }
  end

  # Air sits in two kinds of place: the domes along the corridor, and under the
  # raised roof at the end of a dead-end gallery — the reward for going up.
  def air_rects
    rects = chambers.flat_map { |c| chamber_air(c) }
    galleries.each do |gallery|
      next unless gallery[:dome]

      rects.concat(air_under(gallery[:to] - DOME_SPAN, gallery[:to],
                             gallery[:ceiling] + GALLERY_RISE - AIR_DEPTH) do |x|
                     gallery_ceiling_at(gallery, x)
                   end)
    end
    rects
  end

  # The air under an arched roof: everything between the water standing in
  # there and the rock, a rect for each stretch of roof at one height. The
  # block gives the roof at a world x.
  def air_under(from_x, to_x, line)
    rects = []
    start = from_x
    x = from_x
    while x < to_x
      roof = yield(x)
      nxt = x + World::COLUMN_WIDTH
      if nxt >= to_x || yield(nxt) != roof
        rects << clip_air(start, nxt, line, roof - line)
        start = nxt
      end
      x = nxt
    end
    rects.compact
  end

  # The sand at either mouth, read from the *global* terrain function — the mouths
  # usually sit in a different segment than the one being built.
  def mouth_left
    WorldGenerator.floor_y_at(first_x)
  end

  def mouth_right
    WorldGenerator.floor_y_at(last_x - World::COLUMN_WIDTH)
  end

  # The corridor's bottom: a ramp between the sand at both mouths, plus a sag (or
  # a rise) along the way, so it isn't the same straight run through every island.
  # The deflection is zero at both ends, so the mouths still meet the sea floor
  # flush and there is no step to climb going in or out.
  def tunnel_floor_y(col)
    tunnel_floor_y_at(world_x(col))
  end

  def tunnel_floor_y_at(world_x)
    t = span_t_at(world_x)
    y = mouth_left + (mouth_right - mouth_left) * t + @sag * Math.sin(Math::PI * t)
    (y / WorldGenerator::FLOOR_STEP).floor * WorldGenerator::FLOOR_STEP
  end

  # How much clear water the corridor has here — it squeezes down to a crawl in
  # places and opens into halls in others. Read at the terrace: the roof is cut
  # in ledges, the way the sand under it is. It was a smooth wave, a pixel
  # different in every column.
  def tunnel_height_at(world_x)
    terrace = WorldGenerator.terrace_start(world_x)
    wave = TUNNEL_MIN + (TUNNEL_MAX - TUNNEL_MIN) * Noise.value(terrace, TUNNEL_WAVE, TUNNEL_SEED)
    step8(wave + tooth(terrace))
  end

  # Along the way the roof lifts into one or two chambers. Each dome is level, so
  # the air under it is a clean pocket — and leaving one means diving back under
  # the lower corridor roof.
  def chambers
    @chambers ||= chamber_spots.map do |spot|
      from = snap(first_x + (span * spot).to_i)
      to = from + DOME_SPAN
      mid = (from + to).idiv(2)
      { from: from, to: to,
        ceiling: tunnel_floor_y_at(mid) + tunnel_height_at(mid) + DOME_RISE }
    end.select { |chamber| roofed?(chamber) }
  end

  # A dome needs rock over it to hold its air down. Under a strait, in a
  # shallow sea, there may not be enough — and then there is no chamber there.
  def roofed?(chamber)
    x = chamber[:from] - APRON
    while x < chamber[:to] + APRON
      return false if crown_y_at(x) < chamber[:ceiling] + SKIN

      x += World::COLUMN_WIDTH
    end
    true
  end

  def chamber_spots
    return [0.42 + @spot_shift] if @chamber_count == 1

    [0.22 + @spot_shift, 0.64 + @spot_shift]
  end

  def chamber_ceiling_at(world_x)
    chamber = chamber_at(world_x)
    chamber && arch(chamber[:ceiling], chamber[:from], chamber[:to], world_x)
  end

  # The air trapped under a dome: from the water surface inside the chamber up to
  # the rock. Surfacing in here means breathing — the cave is a rest stop, not a
  # one-way trip. Clipped to the segment being built, so a chamber straddling a
  # border becomes a piece of air in each.
  def chamber_air(chamber)
    air_under(chamber[:from], chamber[:to], chamber[:ceiling] - AIR_DEPTH) do |x|
      chamber_ceiling_at(x)
    end
  end

  # A rect of air standing on the water at `line`, clipped to the segment being
  # built — a chamber straddling a border becomes a piece of air in each.
  def clip_air(from_x, to_x, line, height)
    from = from_x < segment_x ? segment_x : from_x
    to = to_x > segment_x + SCREEN_WIDTH ? segment_x + SCREEN_WIDTH : to_x
    return nil if to <= from

    { x: from - segment_x, y: line, w: to - from, h: height }
  end

  # The cave isn't barren: weed, coral and rocks along the corridor floor.
  def tunnel_decor(floor)
    items = []
    x = first_x + 32
    while x < last_x - 32 # stepped in world x, so the spacing runs on across borders
      if in_segment?(x)
        roll = Noise.jitter(x + 3, DECOR_SEED + 2)
        if roll > 0.45
          col = (x - segment_x).idiv(World::COLUMN_WIDTH)
          kind = TUNNEL_PLANTS[(roll * TUNNEL_PLANTS.length).to_i]
          items << { kind: kind, x: col * World::COLUMN_WIDTH, y: floor[col], scale: 2 }
        end
      end
      x += 9 * World::COLUMN_WIDTH
    end
    items
  end
end
