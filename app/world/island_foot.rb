# What an island stands on and what stands off it: the foot it spreads out
# under the water, and the skerries breaking the surface off its shores.
# Reopens IslandWorld (island_world.rb).
class IslandWorld
  # --- The foot ---------------------------------------------------------------
  #
  # An island was a wall from the surface to the roof of its tunnel, exactly on
  # its end: a box hanging in the sea. It stands on a foot now — rock running
  # out under the water from each shore and down, in ledges, to a tip over the
  # tunnel's mouth, which opens up under it.

  def foot(side)
    @feet ||= {}
    return @feet[side] if @feet.key?(side)

    edge = side == :west ? first_x : last_x - World::COLUMN_WIDTH
    shore = crown_y_at(edge) - World::COLUMN_WIDTH
    top = shore < WATERLINE_Y - 16 ? shore : WATERLINE_Y - 16
    drop = top - corridor_ceiling_at(edge)
    salt = sector * 53 + (side == :west ? 1 : 2)
    reach = snap((drop * (0.55 + 0.35 * Noise.jitter(salt, RELIEF_SEED + 9))).to_i)
    reach = FOOT_MIN if reach < FOOT_MIN
    reach = FOOT_MAX if reach > FOOT_MAX
    # Off a rock coast the skerries stand on it: a shelf just under the water
    # as far out as they go, and only then the way down.
    shelf = skerry_reach(side)
    reach += shelf
    reach = FOOT_MAX if reach > FOOT_MAX
    @feet[side] = if drop < SKIN * 3 then nil
                  else { top: top, reach: reach, shelf: shelf,
                         power: 0.7 + 0.9 * Noise.jitter(salt, RELIEF_SEED + 10) }
                  end
  end

  # How far off this shore its skerries stand, in px — 0 off a beach, which
  # has none.
  def skerry_reach(side)
    cluster = skerry_clusters.find { |start_x, _width| side == :west ? start_x < first_x : start_x >= last_x }
    return 0 unless cluster

    start_x, width = cluster
    outer = side == :west ? first_x - start_x : start_x + width * World::COLUMN_WIDTH - last_x
    outer + 2 * World::COLUMN_WIDTH
  end

  # The ledge of the foot a world x lies on: [where it starts, how wide it is].
  # Ledges are cut on the world's own grid, one or two FOOT_STEPs wide.
  def foot_ledge(world_x)
    pair = world_x.idiv(FOOT_STEP * 2) * FOOT_STEP * 2
    return [pair, FOOT_STEP * 2] if rough(pair, 15) < 0.4

    [world_x.idiv(FOOT_STEP) * FOOT_STEP, FOOT_STEP]
  end

  # How far along the way down a ledge is, 0..1 — read at its far end, so the
  # whole of it is level. nil past the end of the foot.
  def foot_share(shape, west, world_x)
    start, width = foot_ledge(world_x)
    far = west ? first_x - start : start + width - last_x
    return nil if (west ? first_x - world_x : world_x - last_x + World::COLUMN_WIDTH) > shape[:reach]

    far = shape[:reach] if far > shape[:reach]
    slope = shape[:reach] - shape[:shelf]
    far <= shape[:shelf] ? 0.0 : (far - shape[:shelf]) / slope.to_f
  end

  # How far below its top the foot has fallen by then, as a share of the way
  # to the roof of the tunnel's mouth. Knobbly, but less and less so toward the
  # tip, or a ledge of it would stand free in the water past where it had
  # already run out.
  def foot_fall(shape, share, key)
    return 0.0 if share.zero?

    knob = (rough(key, 11) - 0.5) * 0.14 * (1.0 - share)
    fall = share**shape[:power] + knob
    fall < 0.0 ? 0.0 : fall
  end

  # The foot's rock over a world x outside the island, or nil where it has
  # run out.
  def foot_slab_at(world_x)
    west = world_x < first_x
    shape = foot(west ? :west : :east)
    return nil unless shape

    share = foot_share(shape, west, world_x)
    return nil if share.nil? || share > 0.9 # the last of it is too thin to be anything

    start, _width = foot_ledge(world_x)
    ceiling = corridor_ceiling_at(world_x) + step8(FOOT_FLARE * share * share)
    top = shape[:top] - (share.zero? ? SHELF_DEPTH - 16 + (rough(start, 14) * 3).to_i * 8 : 0)
    fall = foot_fall(shape, share, start)

    # The edge of a ledge is worn: its column nearest the island stands half
    # way up to the ledge above, the one after that a little. Without it every
    # riser was a ruled vertical line as high as the ledge was far down.
    step = west ? World::COLUMN_WIDTH : -World::COLUMN_WIDTH
    [[step, 0.5], [step * 2, 0.2]].each do |reach, worn|
      inner = world_x + reach
      next if west ? inner >= first_x : inner < last_x

      above = foot_share(shape, west, inner)
      next if above.nil? || above == share

      fall -= (fall - foot_fall(shape, above, foot_ledge(inner)[0])) * worn
      break
    end

    crown = top - step8((top - ceiling) * fall)
    crown = top if crown > top
    crown - ceiling < SKIN ? nil : rock(ceiling, crown)
  end

  # The foot in this segment, keyed by column.
  def foot_columns
    @foot_columns ||= begin
      cols = {}
      [[first_x - FOOT_MAX, first_x], [last_x, last_x + FOOT_MAX]].each do |from, to|
        x = from
        while x < to
          if in_segment?(x)
            slab = foot_slab_at(x)
            cols[(x - segment_x).idiv(World::COLUMN_WIDTH)] = slab if slab
          end
          x += World::COLUMN_WIDTH
        end
      end
      cols
    end
  end

  # Rugged rocks that break the surface in the water off the island's shores.
  # They are not the island itself — they make plain that the rock reaches out
  # here and you can't swim straight through: you bump into them up top and dive
  # under to pass. Solid like everything else, so the diver, shark and fish all
  # respect them. Keyed by column so build can drop them straight into the roof.
  def skerry_columns
    @skerry_columns ||= begin
      cols = {}
      skerry_clusters.each do |start_x, width|
        width.times do |w|
          wx = start_x + w * World::COLUMN_WIDTH
          next unless in_segment?(wx)

          col = (wx - segment_x).idiv(World::COLUMN_WIDTH)
          next if island_column?(col) # never overwrite the island itself

          cols[col] = { ceiling: WATERLINE_Y - SKERRY_DEPTH, crown: skerry_crown(wx) }
        end
      end
      cols
    end
  end

  # A skerry pokes out of the water by a rolled amount, its top snapped to the
  # island's terrace grid so it reads as chunky rock rather than a spike.
  def skerry_crown(world_x)
    lip = SKERRY_LIP_MIN + (Noise.jitter(world_x, SKERRY_SEED) * (SKERRY_LIP_MAX - SKERRY_LIP_MIN)).to_i
    ((WATERLINE_Y + lip) / CROWN_STEP).floor * CROWN_STEP
  end

  # Where the stacks stand: a cluster hugging each shore, just off the island's
  # edge in the shallows — [first world x, width in columns], rolled from the home
  # sector so they scatter differently every round. In world x, so both segments
  # of a shore that falls on a border place the same rocks.
  # Only off a rock shore, and this has now been measured twice.
  #
  # A stack is solid from SKERRY_DEPTH below the water to a little above it, so
  # meeting one at the surface means going under. Off a rock coast that is the
  # point. Off a beach it is fatal to the beach: ducking puts the diver *below*
  # the height the sand starts at, and an island is solid rock from its crown all
  # the way down — so he surfaces into the underside of the beach he was trying
  # to walk up. A beach can only be waded from the surface.
  #
  # (Simulated both ways: swimming in at a fixed depth, and diving under and
  # rising again when the way up is clear. Neither gets ashore.)
  def skerry_clusters
    clusters = []
    unless sand_side?(0.0)
      clusters << [first_x - (6 + skerry_roll(1, 3)) * World::COLUMN_WIDTH, 3 + skerry_roll(2, 3)]
    end
    unless sand_side?(1.0)
      clusters << [last_x + (2 + skerry_roll(5, 3)) * World::COLUMN_WIDTH, 3 + skerry_roll(6, 3)]
    end
    clusters
  end

  def skerry_roll(salt, span)
    (Noise.jitter(sector * 131 + salt, SKERRY_SEED + 4) * span).to_i
  end
end
