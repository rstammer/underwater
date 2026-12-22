# An island: the hand-built places in an otherwise generated sea.
#
# It is *stamped onto* generated worlds rather than replacing them, so the sea
# floor still runs into it seamlessly. An island is **wider than a segment**, so
# it is stamped onto every segment it reaches: each one builds its own slice, and
# because every shape here is a function of the *world* position (never of the
# segment), the slices line up exactly across the borders. Above the waterline it
# breaks the surface as a terraced, overgrown ridge you can swim up to but not
# climb; through its base runs a tunnel with chambers of trapped air.
#
# Everything about an island is rolled from its home sector — the segment it is
# centred on — so every segment that carries a piece of it rolls the same island.
class IslandWorld
  SPAN_MIN = 1800      # px of island across, centred on its home sector: wider
  SPAN_MAX = 2800      # than a segment, so it always crosses at least one border
  PEAK_MIN = 220       # how far above the waterline the summit may rise
  PEAK_MAX = 300
  CROWN_MAX = 330      # ... and never higher than this, or the summit is cut off
                       # by the top of the screen when you look from the surface
  SHORE_LIP = 24       # how far the rock still stands out of the water at the shore.
                       # From floating, that is a step of SHORE_LIP +
                       # SURFACE_FLOAT_DEPTH + the diver's height — far past his
                       # stride, which is exactly what makes a rock coast a wall
  BEACH_TOE = 96       # ... a beach instead starts this far *under* the water and
                       # climbs out of it, so its first terrace is within a stride
                       # of a floating diver and he wades ashore
  SHELF_TOP = 64       # how far out of the water a blocked island's beach shelf
                       # levels off — low ground you walk in onto
  CLIFF_MIN = 128      # ... and how far under the rock at the cliff it must stay.
                       # Sized against what he can actually reach: SOLID_STEP_UP
                       # (48) plus the top of a hop (~33), plus the CROWN_STEP the
                       # crown snaps away. Raise the hop and this has to follow
  BEACH_SAND_HEIGHT = 96 # how high above the water a sand shore still reads as
                       # beach and is drawn as sand. Matches GREEN_MIN, so the
                       # sand stops exactly where the grass starts
  SHORES = [:rock, :through, :blocked]
  # What it is shaped like. Three in eight are the ridge every island used to
  # be; the rest:
  #   :horn   one summit, well to one side, and a long back down from it
  #   :table  level across the top, steep at both ends
  #   :twin   two islands on one foot, a strait of shallow water between them
  #           — and under some of those a hole, straight down into the tunnel
  #   :stacks a row of low rocks with channels between
  FORMS = [:ridge, :ridge, :ridge, :horn, :table, :twin, :twin, :stacks]
  # One island always lies just off home, and it is always one you can walk onto,
  # so a round never opens with a hunt for somewhere to come ashore.
  #
  # -2 rather than -1 because an island is up to SPAN_MAX across and centred on
  # its sector: from -1 it reaches x 676, straight over the boat at
  # SURFACE_BOAT_X, and the diver spawns under its rock with the boat unreachable
  # — no log, no developing, no patching the suit. -2 ends at x -1004, a good
  # screen's swim out and clear of home.
  HOME_SECTOR = -2
  # Where the shop stands. Fixed for every round and every save, because a shop
  # you have to search for is not somewhere you pop back to — and because the
  # sea floor is a pure function of the world position, so this stretch of coast
  # is the same in everybody's game. Measured there: the ground runs 61-164 m,
  # and the swim out is along the surface, where you are breathing, so getting
  # to it costs no air whatever your bottle is.
  SHOP_SECTOR = 3
  # Where the people are (app/world/islander.rb). Fixed for the same reason the
  # shop is: somebody you can go back and ask again has to be somewhere you can
  # go back to. Out to the *left*, opposite the shop, so the two things worth
  # finding are not both in the same direction — and far enough past the island
  # next door (-2, up to SPAN_MAX/2 wide) that the two never touch.
  BEACH_SECTOR = -5
  TUNNEL_MIN = 130     # tightest the corridor ever squeezes ...
  TUNNEL_MAX = 300     # ... and the widest it opens out
  TUNNEL_WAVE = 260    # px over which its height changes
  MIN_GAP = 96         # never narrower than this — the diver is 64 tall
  SAG_MAX = 150        # how far the corridor may dip below (or rise above) the straight ramp
  DOME_SPAN = 240      # width of the air chamber halfway through the tunnel
  DOME_RISE = 260      # how much higher the chamber's roof sits than the tunnel's
  AIR_DEPTH = 90       # how deep the air trapped under that roof reaches
  GALLERY_MIN = 400    # px of upper passage, at the least ...
  GALLERY_MAX = 1000   # ... and at the most
  GALLERY_HEIGHT = 150 # how much clear water an upper passage has
  GALLERY_RISE = 150   # how much its roof lifts where it ends in a dead end
  ROCK_SPAN = 64       # rock between the corridor and the passage above it, and
                       # between that passage and the open sky above the island
  SHAFT_W = 80         # width of the chimney joining the two levels — wide enough
                       # to swim up, narrow enough to have to look for it
  GALLERY_GAP = 240    # air kept between a gallery and a chamber, or another one
  CROWN_STEP = 16      # the island's own terrace grid — chunkier than the sea floor
  PLANT_SPACING = 90   # px of level ground each plant wants for itself
  SHORE_HEIGHT = 110   # highest a beach ever reaches above the water ...
  SHORE_BAND_MIN = 26  # ... and lowest, so the water's edge is always sand
  SKERRY_LIP_MIN = 20  # lowest a skerry pokes out of the water ...
  SKERRY_LIP_MAX = 76  # ... and highest — low rugged rock, never a summit
  SKERRY_DEPTH = 160   # how far a skerry's base reaches below the waterline
  REACH = 160          # px of open water off each shore the island still reaches
                       # into — far enough to hold the furthest skerry
  GULL_HEIGHT = 110    # how high over the water the gulls hang
  # How far out from the island's edges they range, in columns, and how much
  # higher each one flies. Negative = off the left shore, positive = off the right.
  GULL_OFFSETS = [[-92, 30], [-40, 0], [46, 44], [88, 16]]
  MARGIN = 8           # px of bare ground kept at each side of a plant's base
  SHAPE_SEED = 707
  DECOR_SEED = 808
  TUNNEL_SEED = 909
  SKERRY_SEED = 1313
  RELIEF_SEED = 1717
  FOOT_MAX = 520       # how far out under the water an island's foot may run ...
  FOOT_MIN = 96        # ... and how far it runs at the least
  FOOT_STEP = 32       # a ledge on it is this wide, or twice this
  FOOT_FLARE = 96      # how much the tunnel's mouth opens up under the tip of it
  SKIN = 24            # rock thinner than this is no rock: the slab ends
  APRON = 88           # px beside a chamber over which its wall steps down
  NOSE = 80            # px over which the rock between two levels thins to a chimney,
  LEAN = 64            # ... and over which the tunnel's roof climbs to one — at the
  SLOPE_MAX = 256      # least. A tall chimney takes more, up to this, or its
                       # walls are as good as vertical again
  SLOPE_STEPS = 8
  SAND_BED = 40        # the thinnest a beach lies on its rock; up to twice this
  TOOTH_CELL = 32      # px of roof one tooth or pocket takes up
  SHELF_DEPTH = 24     # how far under the water the rock shelf off a rock coast lies
  DEAD_END = 96        # px over which a passage that simply stops closes up
  TUNNEL_PLANTS = ["seaweed", "coral", "starfish"]

  SCALES = {
    "palm" => 6, "palm_small" => 4, "bush" => 3, "grass" => 3,
    "driftwood" => 3, "crab" => 2, "flag" => 3, "gull" => 3,
    "rock" => 3, "fern" => 3,
    # The wood. A broadleaf is the one thing out here drawn bigger than a palm:
    # it is the tree the others stand under.
    "broadleaf" => 7, "tree_fern" => 4, "banana" => 4, "snag" => 4,
    "flower_bush" => 3,
  }

  def self.build(world, sector)
    new(world, sector).build
  end

  # Everything rolled about an island, from its home sector alone — so every
  # segment it reaches into rolls exactly the same island. The order of the rolls
  # is the shape's identity: don't reorder them, every island in every saved
  # round would change.
  def self.shape_for(sector)
    rng = Rng.new(sector * 7919 + 31)
    rng.next_u32 # warm past the seeded state
    {
      span: (SPAN_MIN + rng.int(SPAN_MAX - SPAN_MIN)).idiv(World::COLUMN_WIDTH) * World::COLUMN_WIDTH,
      peak: PEAK_MIN + rng.int(PEAK_MAX - PEAK_MIN),
      flagged: rng.int(3).zero?,             # somebody got here first — but not everywhere
      sag: rng.int(SAG_MAX * 2) - SAG_MAX,   # this tunnel dips, or humps, on its way through
      chamber_count: 1 + rng.int(2),         # one big chamber, or two smaller stops
      spot_shift: rng.int(12) / 100.0,       # and they aren't always in the same place
      # Upper passages: where along the island they run, how long, and whether
      # they come back down at the far end or simply stop.
      gallery_count: 1 + rng.int(2),
      gallery_rolls: 2.times.map do
        { spot: rng.int(64) / 100.0,
          span: GALLERY_MIN + rng.int(GALLERY_MAX - GALLERY_MIN),
          dead_end: rng.int(3).zero? }
      end,
      # How this island meets the water. Appended *after* everything above on
      # purpose: the order of the rolls is the shape's identity, so new ones go
      # on the end or every island in the sea changes.
      #   :rock    a face standing out of the water — you swim up to it, no further
      #   :through sand at both ends and walkable all the way over
      #   :blocked sand at one end, and inland a wall where the walk stops
      shore: SHORES[rng.int(SHORES.length)],
      beach_left: rng.int(2).zero?,        # which end the blocked island's sand is on
      cliff_at: 0.30 + rng.int(16) / 100.0, # ... and how far in the wall stands
      # Its form, and what goes with one. After everything else, as the shore was.
      form: FORMS[rng.int(FORMS.length)],
      strait_at: 0.40 + rng.int(21) / 100.0,  # where along a twin the water lies ...
      strait_half: 0.07 + rng.int(4) / 100.0, # ... and half how much of it there is
      holed: rng.int(2).zero?,                # whether that strait has a hole in its floor
      horn_west: rng.int(2).zero?,            # which side a horn's summit is on
    }.tap do |shape|
      # Overridden after the rolls, never instead of one: the draws have to stay
      # in their order or every island in the sea changes.
      # All three of these are places the game *sends* you, so none may roll a
      # shore you cannot climb: the island next door is where a round starts,
      # the shop is no use behind a cliff face, and there is no talking to
      # anybody you cannot walk up to.
      shape[:shore] = :through if [HOME_SECTOR, SHOP_SECTOR, BEACH_SECTOR].include?(sector)
      # ... and all three have things standing on them that were placed on a
      # ridge: a market terrace, a campsite, the beach a round begins beside.
      # So have their neighbours, as far as an island reaches: one rolled next
      # door is stamped over the same segments, and a strait of its own across
      # the campsite's beach would put the people who stand there in the sea.
      near = [HOME_SECTOR, SHOP_SECTOR, BEACH_SECTOR].any? { |fixed| (sector - fixed).abs <= 2 }
      shape[:form] = :ridge if near
    end
  end

  def self.centre_x(sector)
    sector * SCREEN_WIDTH + SCREEN_WIDTH.idiv(2)
  end

  # Does the island centred on this sector reach into that segment? Wider than a
  # segment means a segment two along can still be carrying its flank. The reach
  # runs past the island itself: the skerries stand *off* its shores, in the open
  # water either side, and a segment holding only those still has to be stamped
  # or they quietly vanish.
  def self.covers?(sector, index)
    span = shape_for(sector)[:span]
    reach = REACH > FOOT_MAX ? REACH : FOOT_MAX # its foot runs out further than its skerries
    first = centre_x(sector) - span.idiv(2) - reach
    segment = index * SCREEN_WIDTH
    first < segment + SCREEN_WIDTH && first + span + reach * 2 > segment
  end

  attr_reader :span, :peak, :sector, :form

  def initialize(world, sector)
    @world = world
    @sector = sector
    shape = self.class.shape_for(sector)
    @span = shape[:span]
    @peak = shape[:peak]
    @flagged = shape[:flagged]
    @sag = shape[:sag]
    @chamber_count = shape[:chamber_count]
    @spot_shift = shape[:spot_shift]
    @gallery_count = shape[:gallery_count]
    @gallery_rolls = shape[:gallery_rolls]
    @shore = shape[:shore]
    @beach_left = shape[:beach_left]
    @cliff_at = shape[:cliff_at]
    @form = shape[:form]
    @strait_at = shape[:strait_at]
    @strait_half = shape[:strait_half]
    @holed = shape[:holed]
    @horn_west = shape[:horn_west]
  end

  # A word or two on what kind of island this is, for the tools that draw one.
  def describe
    "#{form}#{blue_hole ? " holed" : ""}"
  end

  # --- How the island meets the water --------------------------------------

  # How this island meets the water. Rolled — but a blocked island has to be tall
  # enough to carry *both* halves of what it promises: a shelf that is dry land,
  # and above it a wall nobody gets over. Where the island is too low for both,
  # it simply isn't that kind of island and is walkable through instead — fitted
  # rather than set, the same as a gallery that has nowhere to run.
  def shore
    @shore_kind ||= @shore == :blocked && !room_for_a_wall? ? :through : @shore
  end

  def room_for_a_wall?
    raw_crown_at(cliff_x) - CLIFF_MIN >= WATERLINE_Y + CROWN_STEP
  end

  def beach?
    shore != :rock
  end

  def crossable?
    shore == :through
  end

  # The side you can walk in from: sand rather than a rock face. Both ends of a
  # crossable island; on a blocked one, the single end with the beach, as far
  # inland as the cliff.
  def sand_side?(t)
    return false unless beach?
    return true if crossable?

    @beach_left ? t < @cliff_at : t > 1.0 - @cliff_at
  end

  # World x of the wall on a blocked island.
  def cliff_x
    first_x + (span * (@beach_left ? @cliff_at : 1.0 - @cliff_at)).to_i
  end

  # How high the shelf levels off. Not a share of the island's height — that left
  # flat islands with a shelf still under water, which is no beach at all — but a
  # height of its own, held far enough below the rock standing at the cliff that
  # the step up is always past a stride. The wall is the point of this island, so
  # it is built to be one rather than left to what the dice rolled.
  def shelf_ceiling
    @shelf_ceiling ||= [WATERLINE_Y + SHELF_TOP, raw_crown_at(cliff_x) - CLIFF_MIN].min
  end

  # --- Where the island lies, in world x -----------------------------------

  # Where an island starts, answerable without building one — anything that
  # wants to place something along a fixed island (the people on the beach) asks
  # this rather than reaching for a stamped world it may not have yet.
  def self.first_x_for(sector)
    centre_x(sector) - shape_for(sector)[:span].idiv(2)
  end

  def first_x
    self.class.first_x_for(sector)
  end

  def last_x
    first_x + span
  end

  def segment_x
    @world.index * SCREEN_WIDTH
  end

  # Segment-local column range of the island *in this segment*, clamped — the
  # island usually runs off both ends of it.
  def first_column
    local = (first_x - segment_x).idiv(World::COLUMN_WIDTH)
    local < 0 ? 0 : local
  end

  def last_column
    local = (last_x - segment_x).idiv(World::COLUMN_WIDTH)
    local > @world.columns ? @world.columns : local
  end

  def in_segment?(world_x)
    world_x >= segment_x && world_x < segment_x + SCREEN_WIDTH
  end

  def build
    floor = @world.floor.dup
    # Another island may already have stamped this segment — keep what's there.
    roof = @world.roof ? @world.roof.map { |slabs| slabs.dup } : Array.new(@world.columns) { [] }

    (first_column...last_column).each do |col|
      floor[col] = tunnel_floor_y(col)
      roof[col] = column_slabs(world_x(col))
    end

    # The foot goes only where nothing stands yet: another island's rock is
    # not this one's to replace.
    foot_columns.each { |col, slab| roof[col] = [slab] if roof[col].empty? }
    # A skerry is the top of the foot it stands on, where there is one — rock
    # from the tunnel's roof to above the water — and the block hanging in the
    # sea it always was where the water is too shallow for a foot.
    skerry_columns.each do |col, stack|
      under = foot_columns[col]
      roof[col] = [under && roof[col] == [under] ? rock(under[:ceiling], stack[:crown]) : stack]
    end

    World.new(index: @world.index, biome: @world.biome, floor: floor, roof: roof,
              decorations: decorations(roof) + tunnel_decor(floor),
              air_pockets: @world.air_pockets + air_rects)
  end

  # --- The tunnel system ----------------------------------------------------
  #
  # The corridor along the bottom is the way through. Above stretches of it run
  # *galleries*: level upper passages with a slab of rock between, reached by a
  # chimney at either end — and one in three simply stops, with a pocket of air
  # under its raised roof for whoever bothered to swim up and look.
  #
  # This is what the list of slabs per column is for. A column of plain corridor
  # carries one slab (the island above it); a column of gallery carries two, the
  # rock between the levels and the island's lid; and a chimney column carries
  # only the lid, so the water runs from the corridor floor straight up.

  def column_slabs(world_x)
    return [] if blue_hole_at?(world_x)

    corridor = corridor_ceiling_at(world_x)
    crown = crown_y_at(world_x)
    gallery = gallery_at(world_x)
    unless gallery
      ceiling, crown = beside_the_hole(leaning(corridor, world_x, crown), crown, world_x)
      return lid(ceiling, crown, world_x)
    end

    over = lid(gallery_ceiling_at(gallery, world_x), crown, world_x)
    return over if shaft?(gallery, world_x)

    between = between_levels(gallery, world_x, corridor)
    between ? [between] + over : over
  end

  # A piece of this island. Tagged as such, because all of an island is one
  # stone: the rock between two passages was drawn in the colour of the sea it
  # stood in, and the lid over it in the island's own, side by side.
  def rock(ceiling, crown)
    { ceiling: ceiling, crown: crown, isle: true }
  end

  # The island's own lid — what is over a column, up to the skyline. Where that
  # is beach it is two slabs: sand, lying on the rock it lies on. It was one
  # slab of sand from the beach to the roof of the tunnel, however far down that
  # was. A rock coast never gets sand however low it sits, and neither do the
  # skerries, which are rock by definition.
  def lid(ceiling, crown, world_x)
    return [] if crown - ceiling < World::COLUMN_WIDTH # no rock left: the water runs through
    return [rock(ceiling, crown)] unless beach_top?(world_x, crown) || lagoon_sand?(world_x, crown)
    return [rock(ceiling, crown).merge(sand: true)] if crown - ceiling <= SAND_BED * 2 + 16

    bed = crown - sand_bed(world_x)
    [rock(ceiling, bed), rock(bed, crown).merge(sand: true, bedded: true)]
  end

  # How deep the sand lies here: by the terrace, so it ends on no ruled line.
  def sand_bed(world_x)
    SAND_BED + (rough(world_x.idiv(TOOTH_CELL) * TOOTH_CELL, 8) * 6).to_i * 8
  end

  # --- Relief ----------------------------------------------------------------
  #
  # Rock does not end on a ruled line. Every face that used to — the roof of
  # the tunnel, the walls of a chamber, the sides of a chimney, the island's own
  # flank from the surface to the sea floor — is cut into ledges here, and all
  # of it from the world position alone, so it is the same rock from whichever
  # segment it is built.

  # A number in 0..1 that belongs to this spot in the rock and no other.
  def rough(world_x, salt)
    Noise.jitter(world_x.idiv(World::COLUMN_WIDTH), RELIEF_SEED + salt)
  end

  def step8(value)
    (value / 8.0).floor * 8
  end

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

  def beach_top?(world_x, crown)
    crown > WATERLINE_Y && crown <= WATERLINE_Y + BEACH_SAND_HEIGHT &&
      sand_side?(span_t_at(WorldGenerator.terrace_start(world_x)))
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
  # places and opens into halls in others.
  def tunnel_height(col)
    tunnel_height_at(world_x(col))
  end

  # Read at the terrace: the roof is cut in ledges, the way the sand under it
  # is. It was a smooth wave, a pixel different in every column.
  def tunnel_height_at(world_x)
    terrace = WorldGenerator.terrace_start(world_x)
    wave = TUNNEL_MIN + (TUNNEL_MAX - TUNNEL_MIN) * Noise.value(terrace, TUNNEL_WAVE, TUNNEL_SEED)
    step8(wave + tooth(terrace))
  end

  def island_column?(col)
    col >= first_column && col < last_column
  end

  # How far along the island a world x lies, 0..1.
  def span_t_at(world_x)
    t = (world_x - first_x) / (span - World::COLUMN_WIDTH).to_f
    return 0.0 if t < 0.0
    return 1.0 if t > 1.0

    t
  end

  def span_t(col)
    span_t_at(world_x(col))
  end

  # The skyline. An envelope pins the rock down to the water at both ends —
  # steeply, so the island has flanks rather than being a dome — while noise
  # sampled from the world position gives it summits, shoulders and saddles of
  # its own. It is all read at the terrace a column belongs to, so the profile
  # steps in plateaus of varying width instead of curving.
  def crown_y(col)
    crown_y_at(world_x(col))
  end

  # How much level ground the shop's island keeps around its middle, and how
  # high that terrace sits. A market row is 336 px of stall; standing it on a
  # terrace narrower than itself left the far end hanging over the drop, and
  # anchoring the sprite to the lowest rock under it only turned the overhang
  # into a building dug into a step. The ground is the thing that should give.
  # (A method, not a constant: this file is required from the top of main.rb and
  # WATERLINE_Y is defined below those requires — reaching for it here takes the
  # game down at boot, the same trap app/world/gear.rb documents.)
  MARKET_SPAN = 460
  MARKET_RISE = 190 # how high the market terrace stands over the water
  MARKET_TREAD = 64 # ... and how far along the ground each step off it runs.
                    # CROWN_STEP down per tread is a third of a stride, so the
                    # way off the terrace is also the way back onto it

  def market_top
    WATERLINE_Y + MARKET_RISE
  end

  def crown_y_at(world_x)
    return market_top if market_ground?(world_x)

    x = WorldGenerator.terrace_start(world_x)
    y = walkable_crown[x] || shaped_crown(x)
    # Read at the true x, not the terrace's: market_ground? is, and a skirt that
    # disagreed with the flat about where the flat ends left the 78 px step
    # standing in the terrace that straddles the edge.
    y = market_skirt(world_x, y)
    y = WATERLINE_Y + CROWN_MAX if y > WATERLINE_Y + CROWN_MAX
    y
  end

  # The crown of a terrace as its form shapes it, before anything is done
  # about whether it can be walked.
  def shaped_crown(terrace_x)
    t = span_t_at(terrace_x)
    return strait_floor_at(terrace_x) if strait_at?(t)

    y = raw_crown_at(terrace_x)
    if sand_side?(t)
      # A rock coast's lowest rock stands SHORE_LIP proud of the water, which
      # from floating is a step far past a stride — that is what makes it a wall.
      # Sand starts BEACH_TOE *under* the water instead, so its first terrace is
      # within reach of a floating diver and he wades up it.
      y -= SHORE_LIP + BEACH_TOE
      y = shelf_ceiling if !crossable? && y > shelf_ceiling
    end
    (y / CROWN_STEP).floor * CROWN_STEP
  end

  WADE_STEP = 48 # the most one terrace of a beach may stand over the next: his stride

  # Every terrace of sand, held to what can be walked: none more than a stride
  # above the one beside it, either way. Keyed by where the terrace starts.
  #
  # That no beach dropped him down a step he could not climb back up was true
  # of the ridge, by the numbers it happened to be built from, and it was only
  # ever checked. A table's ends and a strait's banks are steeper than a
  # ridge's shore, so it is made true here instead: each run of sand is walked
  # once each way and whatever stands too high over its neighbour is taken down
  # to a stride above it. Rock is left alone — a cliff is supposed to be one.
  def walkable_crown
    @walkable_crown ||= begin
      held = {}
      run = []
      x = WorldGenerator.terrace_start(first_x)
      while beach? && x < last_x
        if sand_side?(span_t_at(x))
          run << [x, shaped_crown(x)]
        else
          hold_to_a_stride(run, held)
          run = []
        end
        x += WorldGenerator.terrace_width(x)
      end
      hold_to_a_stride(run, held)
      held
    end
  end

  def hold_to_a_stride(run, held)
    (1...run.length).each do |i|
      most = run[i - 1][1] + WADE_STEP
      run[i][1] = most if run[i][1] > most
    end
    (run.length - 2).downto(0) do |i|
      most = run[i + 1][1] + WADE_STEP
      run[i][1] = most if run[i][1] > most
    end
    run.each { |terrace_x, y| held[terrace_x] = y }
  end

  # The ground stepping down off the market terrace.
  #
  # Without it the flat was simply stamped in at market_top with nothing joining
  # it to the rock on either side. On the eastern side the island's own crown
  # stands 78 px lower, and 78 px is past a stride and past a hop — so walking
  # east off the market was a one-way trip, with water beyond it deeper than the
  # suit is rated for. A playtester walked out there and lost the roll he was
  # carrying (#16). Note which side broke: the western edge happened to roll
  # within a stride, so the terrace could be climbed *onto* from one side and not
  # the other, which is precisely the shape of a trap.
  #
  # A staircase rather than a ramp, because the island steps in plateaus
  # everywhere else — and because a staircase is what makes the guarantee
  # checkable: CROWN_STEP down per MARKET_TREAD across is a step he can always
  # take back up. It is a floor under the island's own crown rather than a
  # replacement for it, so it stops mattering the moment the rock stands higher
  # than the stairs, and it has died away to the waterline long before the shore.
  def market_skirt(world_x, y)
    return y unless @sector == SHOP_SECTOR

    over = (world_x - self.class.centre_x(SHOP_SECTOR)).abs.to_i - MARKET_SPAN / 2
    return y if over <= 0

    stair = market_top - (over.idiv(MARKET_TREAD) + 1) * CROWN_STEP
    y > stair ? y : stair
  end

  # The flat the market stands on — only on the shop's own island, and only
  # across its middle, so every other island keeps its rolled silhouette.
  def market_ground?(world_x)
    return false unless @sector == SHOP_SECTOR

    (world_x - self.class.centre_x(SHOP_SECTOR)).abs <= MARKET_SPAN / 2
  end

  # The island's silhouette before any of this: rock coast everywhere, the shape
  # it has always had. The shelf is measured against it, so it has to be readable
  # on its own.
  def raw_crown_at(world_x)
    x = WorldGenerator.terrace_start(world_x)
    shape = if form == :table
              # A table has had its summits and saddles planed off it.
              0.76 + Noise.value(x, 320, SHAPE_SEED) * 0.1
            else
              0.45 +
                Noise.value(x, 320, SHAPE_SEED) * 0.45 +
                Noise.value(x, 110, SHAPE_SEED + 3) * 0.15
            end
    WATERLINE_Y + SHORE_LIP + peak * FORM_HEIGHT[form] * envelope(span_t_at(x)) * shape
  end

  FORM_HEIGHT = { ridge: 1.0, horn: 1.1, table: 1.0, twin: 1.0, stacks: 0.7 }.freeze
  STRAIT_BANK = 0.11  # share of the island over which the rock climbs out of a strait
  STRAIT_DEPTH = 128  # px of water in a strait at the least; up to 32 more
  STRAIT_SHOAL = 32   # ... and at its banks
  HOLE_W = 96         # px across a blue hole at its narrowest
  HOLE_FUNNEL = 128   # ... and the widest its funnel reaches to either side

  # How much of its height the island has this far along it, 0..1: its
  # silhouette before the noise. Steep at the shore and broad up top for a
  # ridge; the other forms each bend that their own way, and a strait cuts it
  # down to nothing.
  def envelope(t)
    arch = case form
           when :horn
             # The summit pulled to one side: where sin peaks, t**k is a half.
             Math.sin(Math::PI * t**(@horn_west ? 0.55 : 1.9))**0.9
           when :table
             steep = Math.sin(Math::PI * t) * 2.6
             (steep > 1.0 ? 1.0 : steep)**0.6
           when :stacks
             # Low, and as tall at the ends of the row as in the middle of it:
             # on a ridge's curve the outer two never broke the surface.
             steep = Math.sin(Math::PI * t) * 3.2
             (steep > 1.0 ? 1.0 : steep)**0.6
           else
             Math.sin(Math::PI * t)**0.55
           end
    arch * out_of_the_strait(t)
  end

  # Where the water lies across the island: [middle, half-width], as shares of
  # its span.
  def straits
    @straits ||= case form
                 when :twin then [[@strait_at, @strait_half]]
                 when :stacks
                   shift = (@strait_at - 0.5) * 0.3
                   [[0.31 + shift, 0.035], [0.67 + shift, 0.04]]
                 else []
                 end
  end

  def strait_at?(t)
    straits.any? { |at, half| (t - at).abs <= half }
  end

  # 0 in a strait, 1 well clear of one, and the bank between.
  def out_of_the_strait(t)
    least = 1.0
    straits.each do |at, half|
      clear = ((t - at).abs - half) / STRAIT_BANK
      return 0.0 if clear <= 0.0
      next if clear >= 1.0

      bank = Math.sin(Math::PI / 2 * clear)**0.55
      least = bank if bank < least
    end
    least
  end

  # The bottom of a strait: the island's own rock, a little under the water.
  def strait_floor_at(terrace_x)
    # A bowl: deepest in the middle and shoaling toward either bank, so the
    # banks are not two walls standing in a trough. And a slow roll over that,
    # not a roll of the dice per terrace — that came out as battlements.
    t = span_t_at(terrace_x)
    at, half = straits.min_by { |middle, _| (t - middle).abs }
    across = 1.0 - ((t - at).abs / half)
    across = 0.0 if across < 0.0
    bowl = Math.sin(Math::PI / 2 * across)**0.6
    deep = STRAIT_DEPTH - STRAIT_SHOAL + Noise.value(terrace_x, 180, RELIEF_SEED + 16) * 40
    WATERLINE_Y - STRAIT_SHOAL - step8(deep * bowl)
  end

  # Under a strait on a beach island the floor is sand: a lagoon.
  def lagoon_sand?(world_x, crown)
    return false if crown > WATERLINE_Y

    # Not down the throat of a blue hole: sand does not lie on a wall.
    hole = blue_hole
    return false if hole && world_x > hole[:from] - HOLE_FUNNEL && world_x < hole[:to] + HOLE_FUNNEL

    t = span_t_at(WorldGenerator.terrace_start(world_x))
    strait_at?(t) && sand_side?(t)
  end

  # A hole through the floor of a twin's strait, straight down into the tunnel
  # — where one fits. It may not come down through a chamber (the air would be
  # gone) or anywhere its funnel would reach one, so it is tried in the middle
  # of the strait and then toward either bank, and where none of the three is
  # clear the strait simply has a floor.
  def blue_hole
    return @blue_hole if @hole_sought

    @hole_sought = true
    @blue_hole = nil
    return nil unless form == :twin && @holed

    at, half = straits.first
    [0.0, -0.55, 0.55].each do |lean|
      from = snap(first_x + (span * (at + half * lean)).to_i) - HOLE_W / 2
      to = from + HOLE_W
      keep = HOLE_FUNNEL + APRON
      next if chambers.any? { |c| c[:to] + keep > from && c[:from] - keep < to }
      next unless strait_at?(span_t_at(from)) && strait_at?(span_t_at(to))

      @blue_hole = { from: from, to: to }
      break
    end
    @blue_hole
  end

  def blue_hole_at?(world_x)
    hole = blue_hole
    !hole.nil? && world_x >= hole[:from] && world_x < hole[:to]
  end

  # The rock round a blue hole: thinner toward it from above and from below,
  # so it is a funnel both ways and not a bore. Only the strait's own floor is
  # taken down — never a bank, which somebody may be standing on.
  def beside_the_hole(ceiling, crown, world_x)
    hole = blue_hole
    return [ceiling, crown] unless hole

    west = world_x < hole[:from]
    distance = west ? hole[:from] - world_x : world_x - hole[:to] + World::COLUMN_WIDTH
    width = slope_width(crown - ceiling, NOSE)
    width = HOLE_FUNNEL if width > HOLE_FUNNEL
    return [ceiling, crown] if distance > width

    bite = slope_share(distance - World::COLUMN_WIDTH, width, west ? hole[:from] : hole[:to], 17)
    thick = crown - ceiling
    lowered = strait_at?(span_t_at(WorldGenerator.terrace_start(world_x))) ? crown - step8(thick * bite * 0.5) : crown
    [ceiling + step8(thick * bite * 0.5), lowered]
  end

  def world_x(col)
    @world.index * SCREEN_WIDTH + col * World::COLUMN_WIDTH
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

  def snap(world_x)
    world_x.idiv(World::COLUMN_WIDTH) * World::COLUMN_WIDTH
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
