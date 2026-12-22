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
#
# This file is the island as a whole: what is rolled for it, where it lies,
# how it meets the water, and how a column of it is stacked. The rest of the
# class is in four files beside it:
#
#   island_crown.rb     the land: skyline, forms, straits, the shop's terrace
#   island_passages.rb  the water inside: tunnel, chambers, galleries, air
#   island_foot.rb      the foot under the water and the skerries off the shore
#   island_growth.rb    plants, flag and gulls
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

  # Every segment it reaches into. Never further than two from its own: half
  # the widest island and its foot together come to less than that.
  def self.segments(sector)
    (sector - 2..sector + 2).select { |index| covers?(sector, index) }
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

  def world_x(col)
    @world.index * SCREEN_WIDTH + col * World::COLUMN_WIDTH
  end

  def snap(world_x)
    world_x.idiv(World::COLUMN_WIDTH) * World::COLUMN_WIDTH
  end
end
