# What grows and flies on an island: plants on its plateaus, a flag on its
# summit, gulls over the water. Reopens IslandWorld (island_world.rb).
class IslandWorld
  # The sea floor's own decorations survive outside the island (the ones inside
  # would now sit in solid rock); everything else grows on top of it.
  def decorations(roof)
    @world.decorations.reject do |d|
      col = d[:x].idiv(World::COLUMN_WIDTH)
      island_column?(col) || foot_columns.key?(col) # under the foot there is a tunnel's mouth
    end + plants(roof) + flag(roof) + gulls
  end

  # Plants stand on the plateaus, spaced out along them. Placing them at fixed
  # intervals put palms on the very lip of a terrace with half the crown hanging
  # over the drop; a plant belongs on level ground wide enough to hold it.
  def plants(roof)
    items = []
    plateaus(roof).each do |flat|
      # A beach's approach is under water, and so is a strait: nothing grows
      # there — and over a blue hole there is no ground at all.
      next if flat[:y].nil? || flat[:y] <= WATERLINE_Y

      ground = flat[:width] * World::COLUMN_WIDTH
      slots = ground.idiv(PLANT_SPACING)
      slots = 1 if slots < 1
      room = ground.idiv(slots)

      slots.times do |i|
        seed = world_x(flat[:first]) + i * 37
        next if Noise.jitter(seed, DECOR_SEED) < 0.18 # leave gaps

        kind = plant_for(flat, room, seed)
        next unless kind

        items << { kind: kind, y: flat[:y], scale: SCALES[kind],
                   x: flat[:first] * World::COLUMN_WIDTH + room * i + room.idiv(2) }
      end
    end
    items
  end

  # The crown as runs of equal height: |first column, width in columns, world y|.
  # Reads the *topmost* slab of a column: deeper in the rock there may be others,
  # but the skyline plants stand on is the one at the top.
  def plateaus(roof)
    runs = []
    first = first_column
    (first_column + 1..last_column).each do |col|
      next if col < last_column && skyline(roof, col) == skyline(roof, first)

      runs << { first: first, width: col - first, y: skyline(roof, first) }
      first = col
    end
    runs
  end

  def skyline(roof, col)
    slabs = roof[col]
    slabs.empty? ? nil : slabs.map { |slab| slab[:crown] }.max
  end

  # Where the beach stops is a fact about *this* island, not a number of pixels.
  # It was a flat 110 px, and the island next to the boat is crossable, which
  # means it is low — its whole crown, summit included, came in under that line.
  # So every plateau on the one island the player sees every single day counted
  # as beach, and the only things that ever grew on it were grass and driftwood.
  # A beach is the strip before the ground starts climbing: the bottom third of
  # the island's own height, and never less than one terrace.
  def shore_line
    band = (crown_y_at(summit_x) - WATERLINE_Y).idiv(3)
    band = SHORE_BAND_MIN if band < SHORE_BAND_MIN
    band > SHORE_HEIGHT ? SHORE_HEIGHT : band
  end

  # What belongs where: driftwood down on the beach, and further up whatever
  # actually fits in the space — a broadleaf needs room to stand, a tuft of
  # grass doesn't.
  #
  # These lists used to be mostly palm, three of six slots on the widest ground,
  # and an island read as an atoll because of it: sand, palms, done. An island
  # here is big enough to walk across and has tunnels running through it, so what
  # belongs on top is a wood. The palm keeps its place at the front — this is
  # still the tropics — but it is now one tree among several rather than the
  # only one, and the wide ground grows the things that make a canopy.
  def plant_for(flat, room, seed)
    kinds =
      if flat[:y] - WATERLINE_Y < shore_line
        # No crab here any more: the beach carries real ones now (spawn_shore_life),
        # which walk about and photograph. A decor crab beside a living one would
        # only be the same animal drawn twice, one of them a fake.
        ["grass", "driftwood", "grass", "rock", "driftwood", "flower_bush"]
      elsif room >= base_width("broadleaf") + MARGIN
        ["broadleaf", "palm", "tree_fern", "broadleaf", "banana",
         "palm", "snag", "broadleaf"]
      elsif room >= base_width("palm_small") + MARGIN
        ["palm_small", "tree_fern", "banana", "fern",
         "flower_bush", "snag", "banana", "palm_small"]
      else
        ["grass", "bush", "fern", "flower_bush", "bush", "grass", "fern"]
      end
    kind = kinds[(Noise.jitter(seed + 7, DECOR_SEED + 1) * kinds.length).to_i]
    room >= base_width(kind) + MARGIN ? kind : nil
  end

  # What a plant actually needs level ground for is its foot, not its crown — a
  # palm's fronds may hang out over the drop, its trunk may not.
  def base_width(kind)
    foot = Game::DECOR_SPRITES[kind][:w] * SCALES[kind] / 3
    foot < 16 ? 16 : foot
  end

  # Somebody got to the summit of some of these islands before you did. The
  # summit is found across the *whole* island, not per segment — otherwise a wide
  # island would sprout a flag on every slice of itself.
  def flag(_roof)
    return [] unless @flagged
    return [] unless in_segment?(summit_x)

    [{ kind: "flag", y: crown_y_at(summit_x), scale: SCALES["flag"],
       x: summit_x - segment_x }]
  end

  # Middle of the island's highest terrace, in world x.
  def summit_x
    @summit_x ||= begin
      step = World::COLUMN_WIDTH * 2
      best = first_x
      x = first_x
      while x < last_x
        best = x if crown_y_at(x) > crown_y_at(best)
        x += step
      end
      last = best
      last += step while last + step < last_x && crown_y_at(last + step) == crown_y_at(best)
      snap((best + last).idiv(2))
    end
  end

  # Gulls range well out over the water on both sides, not just over the coast:
  # spotting birds on the horizon is the first hint that there's land out there.
  # They're low enough to be in frame from the surface, and drift on their own in
  # the renderer.
  def gulls
    birds = []
    GULL_OFFSETS.each do |offset, lift|
      edge = offset < 0 ? first_x : last_x
      wx = edge + offset * World::COLUMN_WIDTH
      next unless in_segment?(wx)

      birds << { kind: "gull", x: wx - segment_x,
                 y: WATERLINE_Y + GULL_HEIGHT + lift, scale: SCALES["gull"] }
    end
    birds
  end
end
