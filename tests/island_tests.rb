require "tests/test_helper.rb"

class IslandTests
  def build_game(args)
    game = Game.new
    game.args = args
    game
  end

  # An island is wider than a segment, so it is rolled from its home sector and
  # stamped onto every segment it reaches into.
  def island_for(sector)
    IslandWorld.new(WorldGenerator.generate(sector), sector)
  end

  def island
    island_for(4)
  end

  # Shores come in kinds now (rock face, beach through, beach with a wall), and
  # several of these tests are about the rock coast in particular — the shore
  # that stands out of the water and has stacks off it. Ask for the kind under
  # test rather than trusting sector 4 to keep rolling one.
  # Ask the island, not the roll: a blocked island too low to carry both a dry
  # shelf and a wall over it is fitted down to a walkable one, so the roll and
  # what is actually out there are not the same thing.
  def sector_with_shore(kind)
    # ... and a ridge of that kind: a twin with a strait through it has a shore
    # in the middle of itself, which is another file's subject.
    (1..60).find do |s|
      IslandWorld.shape_for(s)[:form] == :ridge && IslandWorld.new(WorldGenerator.generate(s), s).shore == kind
    end
  end

  def rock_island
    island_for(sector_with_shore(:rock))
  end

  # Swim up from the tunnel floor, tick by tick, until the rock stops him. Not by
  # setting depth_y to some enormous number: rock standing out of the water is
  # ground you can be on top of now, so a diver teleported past the island is
  # legitimately up on its summit — and the air trapped in a chamber, quite
  # rightly, no longer reaches up through the mountain to pull him back down.
  def rise_to_the_roof(game, args)
    args.state.depth_y = -99_999
    game.update_depth_and_camera
    900.times do
      args.state.depth_y += 8
      game.update_depth_and_camera
    end
  end

  # Build every segment the island touches, so a test can ask about it in world
  # coordinates instead of chasing it across per-segment columns.
  def slices_of(isle)
    slices = {}
    from = (isle.first_x - IslandWorld::REACH).idiv(SCREEN_WIDTH)
    to = (isle.last_x + IslandWorld::REACH - 1).idiv(SCREEN_WIDTH)
    (from..to).each do |index|
      slices[index] = IslandWorld.build(WorldGenerator.generate(index), isle.sector)
    end
    slices
  end

  def floor_at(slices, world_x)
    slices[world_x.idiv(SCREEN_WIDTH)].floor_y_at(world_x % SCREEN_WIDTH)
  end

  def slabs_at(slices, world_x)
    slices[world_x.idiv(SCREEN_WIDTH)].slabs_at(world_x % SCREEN_WIDTH)
  end

  # Column by column from one world x to another (mruby has no Range#step).
  def xs_between(from, to)
    xs = []
    x = from
    while x < to
      xs << x
      x += World::COLUMN_WIDTH
    end
    xs
  end

  # Every world x the island covers, stepping a column at a time.
  def island_xs(isle)
    xs_between(isle.first_x, isle.last_x)
  end

  def test_an_island_is_wider_than_a_segment(args, assert)
    [4, -6, 9].each do |sector|
      isle = island_for(sector)
      assert.true! isle.span > SCREEN_WIDTH,
                   "sector #{sector}: #{isle.span} px of island against a #{SCREEN_WIDTH} px segment"
      assert.true! slices_of(isle).length >= 2, "so it lands on more than one segment"
    end
  end

  def test_the_island_breaks_the_surface(args, assert)
    isle = rock_island
    slices = slices_of(isle)
    crowns = island_xs(isle).map { |x| slabs_at(slices, x).map { |s| s[:crown] }.max }

    assert.true! crowns.max > WATERLINE_Y + 100, "the summit rises well out of the sea"
    assert.true! crowns.min > WATERLINE_Y,
                 "and on a rock coast even the shore stands clear of the water"
  end

  # The whole point of building it in world coordinates: two segments that each
  # carry a piece of the same island have to agree at the border, or there is a
  # visible seam and a wall the diver bumps into mid-tunnel.
  def test_the_slices_line_up_across_a_segment_border(args, assert)
    isle = island
    slices = slices_of(isle)
    borders = slices.keys.sort[1..-1] # every border inside the island

    assert.true! borders.length >= 1, "the island really does cross a border"
    borders.each do |index|
      border = index * SCREEN_WIDTH
      # The columns either side of the border are built by *different* segments.
      # Each has to come out as the island's own shape function says, or the two
      # halves disagree and the seam is a wall in the middle of the tunnel.
      [border - World::COLUMN_WIDTH, border].each do |x|
        assert.equal! floor_at(slices, x), isle.tunnel_floor_y_at(x),
                      "the tunnel floor at #{x} is the island's, whichever segment built it"
        assert.equal! slabs_at(slices, x).map { |s| s[:crown] }.max, isle.crown_y_at(x),
                      "and so is the skyline at #{x}"
      end
    end
  end

  # Off the shores, rugged rocks break the surface: their top stands clear of the
  # water, their base is rooted below it — on the island's foot, where it has
  # one: they hung in the sea as blocks once — and none of them sits on the
  # island itself.
  # Only a rock coast has them: stacks say "the rock reaches out here, you can't
  # swim straight in", which is the opposite of what a beach says.
  def test_skerries_break_the_surface_off_the_shore(args, assert)
    found = 0
    rocky = rock_island
    slices_of(rocky).each_value do |world|
      isle = IslandWorld.new(world, rocky.sector)
      isle.skerry_columns.each do |col, rock|
        found += 1
        assert.false! isle.island_column?(col), "a skerry stands apart from the island (#{col})"
        assert.true! rock[:crown] > WATERLINE_Y, "its top breaks the surface (#{rock[:crown]})"
        assert.true! rock[:crown] < WATERLINE_Y + IslandWorld::SHORE_HEIGHT,
                     "but stays low, no summit (#{rock[:crown]})"
        assert.true! rock[:ceiling] < WATERLINE_Y, "its base is under the water (#{rock[:ceiling]})"
        standing = world.roof[col]
        assert.equal! standing.length, 1, "one rock, from its foot to its top"
        assert.equal! standing[0][:crown], rock[:crown], "and it is really in the world's rock"
        assert.true! standing[0][:ceiling] <= rock[:ceiling], "rooted at least as deep as it ever was"
      end
    end
    assert.true! found >= 4, "there are rocks out in the water off both shores (#{found})"
  end

  # The skerry is a real wall at the surface — you can't swim straight through it.
  # It stands on the island's foot, so there is no slipping under it either any
  # more: the way past a rock coast is the tunnel, whose mouth is open below.
  def test_a_surface_swimmer_is_stopped_by_a_skerry(args, assert)
    game = build_game(args)
    game.initialize_game(0)
    args.state.island_sectors = [1]
    args.state.world_cache = {} # initialize_game already cached segments for the rolled sectors
    isle = island_for(1)
    world_x = skerry_x(isle)
    args.state.diver_global_x = world_x

    args.state.depth_y = WATERLINE_Y - SURFACE_FLOAT_DEPTH # up at the surface
    assert.true! game.blocked?(world_x), "the rock blocks him at the surface"

    world = game.world_at(world_x.idiv(SCREEN_WIDTH))
    under = world.slabs_at(world_x % SCREEN_WIDTH).first[:ceiling]
    args.state.depth_y = under - Diver::HEIGHT # in the mouth of the tunnel, under all of it
    assert.false! game.blocked?(world_x), "but the tunnel's mouth is open underneath"
    assert.true! under - world.floor_y_at(world_x % SCREEN_WIDTH) >= IslandWorld::MIN_GAP,
                 "with room to swim in"
  end

  # World x of a skerry that really made it into a built segment.
  def skerry_x(isle)
    found = nil
    slices_of(isle).each do |index, world|
      next if found

      col = IslandWorld.new(world, isle.sector).skerry_columns.keys.first
      found = index * SCREEN_WIDTH + col * World::COLUMN_WIDTH if col
    end
    found
  end

  # A plain dome would be boring: the skyline steps in plateaus and has more than
  # one shoulder to it.
  def test_the_skyline_is_not_a_smooth_dome(args, assert)
    isle = island
    slices = slices_of(isle)
    crowns = island_xs(isle).map { |x| slabs_at(slices, x).map { |s| s[:crown] }.max }

    plateaus = (1...crowns.length).count { |i| crowns[i] == crowns[i - 1] }
    assert.true! plateaus > crowns.length / 3, "the crown should sit in flat steps (#{plateaus})"

    rises = (1...crowns.length).count { |i| crowns[i] > crowns[i - 1] }
    falls = (1...crowns.length).count { |i| crowns[i] < crowns[i - 1] }
    assert.true! rises > 3 && falls > 3, "and go up and down more than once (#{rises}/#{falls})"
  end

  # Islands are rolled from their own home sector, so no two are the same rock.
  def test_islands_differ_from_one_another(args, assert)
    a = island_for(3)
    b = island_for(-7)
    shape = ->(isle) { island_xs(isle).map { |x| isle.crown_y_at(x) } }

    assert.true! [a.span, a.peak] != [b.span, b.peak] || shape.call(a) != shape.call(b),
                 "two islands should not share a silhouette"
  end

  # A corridor runs the whole way through, wide enough to swim in.
  def test_a_tunnel_runs_through_the_island(args, assert)
    isle = island
    slices = slices_of(isle)

    island_xs(isle).each do |x|
      slabs = slabs_at(slices, x)
      assert.false! slabs.empty?, "world x #{x} should be part of the island"
      rock = slabs.first
      gap = rock[:ceiling] - floor_at(slices, x)
      assert.true! gap >= Diver::HEIGHT * 2, "the tunnel must stay swimmable (gap #{gap} at #{x})"
      assert.true! rock[:crown] > rock[:ceiling], "and the rock above it has thickness"
    end
  end

  # The first sector in a range whose island has an upper passage of its own.
  def sector_with_gallery(range, &fits)
    range.find do |sector|
      # A ridge: these are about the passages, and a strait across the island
      # is its own subject (tests/island_form_tests.rb).
      next false unless IslandWorld.shape_for(sector)[:form] == :ridge

      galleries = island_for(sector).galleries
      !galleries.empty? && (fits.nil? || galleries.any? { |g| fits.call(g) })
    end
  end

  # Islands are riddled, not hollowed out with one corridor: over a handful of
  # them, some carry a passage above the corridor with rock in between.
  def test_islands_carry_upper_passages(args, assert)
    with_gallery = (2..12).count { |sector| !island_for(sector).galleries.empty? }

    assert.true! with_gallery >= 3, "several islands of eleven have an upper passage (#{with_gallery})"
  end

  # A gallery column carries the rock between the levels and the island's own
  # lid (which is two slabs where it is a beach: sand on stone) — with swimmable
  # water above and below the middle rock.
  def test_a_gallery_is_a_second_passage_with_rock_between(args, assert)
    sector = sector_with_gallery(2..12)
    isle = island_for(sector)
    slices = slices_of(isle)
    gallery = isle.galleries.first
    x = (gallery[:from] + gallery[:to]).idiv(16) * 8 # the middle of it, clear of both ends

    slabs = slabs_at(slices, x)
    assert.true! slabs.length >= 2, "sector #{sector}: rock between the levels at #{x}, and a lid"
    lower, upper = slabs
    assert.true! lower[:crown] - lower[:ceiling] >= IslandWorld::ROCK_SPAN / 2,
                 "the rock between the levels has real thickness (#{lower[:crown] - lower[:ceiling]})"
    assert.true! lower[:ceiling] - floor_at(slices, x) >= Diver::HEIGHT * 2,
                 "the corridor underneath stays swimmable"
    assert.true! upper[:ceiling] - lower[:crown] >= Diver::HEIGHT * 2,
                 "and so does the passage above it"
    assert.true! slabs.last[:crown] > WATERLINE_Y, "with the island still closed over the top"
  end

  # The chimney is the join: there, and only there, the middle rock is missing
  # and the water runs from the corridor floor straight up into the gallery.
  def test_a_chimney_joins_the_two_levels(args, assert)
    sector = sector_with_gallery(2..12)
    isle = island_for(sector)
    slices = slices_of(isle)
    gallery = isle.galleries.first
    x = gallery[:from] + IslandWorld::SHAFT_W.idiv(2)

    slabs = slabs_at(slices, x)
    assert.true! slabs.all? { |slab| slab[:ceiling] >= gallery[:ceiling] },
                 "sector #{sector}: no rock between the levels in the chimney"
    assert.true! slabs[0][:ceiling] >= gallery[:ceiling], "it is open all the way to the gallery roof"
    world = slices[x.idiv(SCREEN_WIDTH)]
    [gallery[:floor] - 20, gallery[:floor] + 20].each do |y|
      assert.false! world.solid_at?(x % SCREEN_WIDTH, y),
                    "open water right through the level of the middle rock (#{y})"
    end
  end

  # The one that matters: the upper passage has to be *reachable*. Swim up the
  # chimney from the corridor, then along the gallery — the same moves the player
  # would make, run through the real depth clamp and the real wall check.
  def test_you_can_swim_up_the_chimney_and_along_the_gallery(args, assert)
    game = build_game(args)
    game.initialize_game(0)
    sector = sector_with_gallery(2..12)
    args.state.island_sectors = [sector]
    args.state.world_cache = {} # initialize_game already cached segments for the rolled sectors
    isle = island_for(sector)
    gallery = isle.galleries.first

    args.state.diver_global_x = gallery[:from] + IslandWorld::SHAFT_W.idiv(2)
    args.state.depth_y = -99_999 # sink to the corridor floor
    game.update_depth_and_camera
    assert.true! args.state.depth_y < gallery[:floor],
                 "he starts down in the corridor (#{args.state.depth_y} under #{gallery[:floor]})"

    600.times do
      args.state.depth_y += Diver::SPEED
      game.update_depth_and_camera
    end
    assert.true! args.state.depth_y > gallery[:floor],
                 "the chimney let him up into the gallery (#{args.state.depth_y})"

    600.times { game.swim_sideways(Diver::SPEED) }
    assert.true! args.state.diver_global_x > gallery[:from] + IslandWorld::SHAFT_W + 100,
                 "and he swims on along the upper passage (#{args.state.diver_global_x})"
  end

  # A dead end is worth the detour: its roof lifts at the far end and holds air,
  # so swimming up the wrong-looking passage buys you a lungful.
  def test_a_dead_end_gallery_holds_air(args, assert)
    game = build_game(args)
    game.initialize_game(0)
    sector = sector_with_gallery(2..80) { |g| g[:dome] }
    assert.false! sector.nil?, "some ridge in eighty ends a passage in a pocket of air"

    args.state.island_sectors = [sector]
    args.state.world_cache = {} # initialize_game already cached segments for the rolled sectors
    isle = island_for(sector)
    gallery = isle.galleries.find { |g| g[:dome] }

    args.state.diver_global_x = gallery[:to] - IslandWorld::DOME_SPAN.idiv(2)
    rise_to_the_roof(game, args)

    assert.true! game.breathing?, "his head is in the trapped air up there"
    assert.false! game.at_open_surface?, "deep inside the island, nowhere near daylight"
  end

  # The tunnel meets the sea floor flush at both mouths, so there is no step to
  # climb on the way in or out — even though the mouths now lie in segments of
  # their own, far from the island's home.
  def test_the_tunnel_mouths_meet_the_sea_floor(args, assert)
    isle = island
    slices = slices_of(isle)

    [isle.first_x, isle.last_x - World::COLUMN_WIDTH].each do |x|
      sand = WorldGenerator.floor_y_at(x)
      assert.true! (floor_at(slices, x) - sand).abs <= WorldGenerator::FLOOR_STEP,
                   "flush with the sea floor at the mouth (#{floor_at(slices, x)} against #{sand})"
    end
  end

  def test_plants_stand_on_the_island_and_gulls_over_the_water(args, assert)
    isle = island
    slices = slices_of(isle)
    decor = []
    slices.each do |index, world|
      world.decorations.each { |d| decor << d.merge(wx: index * SCREEN_WIDTH + d[:x]) }
    end

    decor.each do |d|
      next unless d[:wx] >= isle.first_x && d[:wx] < isle.last_x
      next if d[:kind] == "gull" # those fly

      if d[:y] > WATERLINE_Y
        assert.equal! d[:y], slabs_at(slices, d[:wx]).map { |s| s[:crown] }.max,
                      "#{d[:kind]} stands on the crown"
      else
        assert.equal! d[:y], floor_at(slices, d[:wx]), "#{d[:kind]} grows on the tunnel floor"
      end
    end

    in_cave = decor.select { |d| d[:wx] >= isle.first_x && d[:wx] < isle.last_x && d[:y] < WATERLINE_Y }
    assert.true! in_cave.length > 0, "the cave isn't barren either"

    kinds = decor.map { |d| d[:kind] }
    assert.true! kinds.include?("palm") || kinds.include?("bush"), "the island is not bare rock"
    assert.equal! kinds.count { |k| k == "flag" } <= 1, true, "at most one flag on the whole island"

    gulls = decor.select { |d| d[:kind] == "gull" }
    assert.true! gulls.length >= 2, "gulls hang around the coast"
    off_shore = gulls.map do |gull|
      gull[:wx] < isle.first_x ? isle.first_x - gull[:wx] : gull[:wx] - isle.last_x
    end
    assert.true! off_shore.max > 400, "some range far enough out to give the island away early"
    assert.true! off_shore.min >= 0, "and none of them sit over the rock"
    gulls.each do |gull|
      assert.true! gull[:y] > WATERLINE_Y, "a gull flies above the water (#{gull[:y]})"
      assert.true! gull[:y] < WATERLINE_Y + 300, "and low enough to be in frame (#{gull[:y]})"
    end
  end

  # The one island every player sees on their very first morning, and every
  # morning after — and it was the barest one in the game. It is crossable,
  # which means it is low, and the beach used to be a flat 110 px above the
  # water: the home island's whole crown, summit included, came in under that
  # line, so every plateau on it counted as beach and nothing but grass and
  # driftwood was ever allowed to grow there.
  def test_the_island_by_the_boat_is_not_a_sandbank(args, assert)
    isle = island_for(IslandWorld::HOME_SECTOR)
    kinds = []
    slices_of(isle).each_value { |world| world.decorations.each { |d| kinds << d[:kind] } }

    trees = kinds.count { |kind| kind == "palm" || kind == "palm_small" }
    assert.true! trees >= 3, "there are trees on it (#{kinds.uniq.inspect})"
    assert.true! kinds.uniq.length >= 5, "and more than one kind of thing besides"
  end

  # The band scales with the island, so a tall rock island keeps a proper beach
  # rather than being planted right down to the waterline.
  def test_a_tall_island_still_has_a_beach(args, assert)
    isle = island_for(sector_with_shore(:rock))

    assert.true! isle.send(:shore_line) > IslandWorld::SHORE_BAND_MIN,
                 "a big island's beach is wider than the smallest one going"
    assert.true! isle.send(:shore_line) <= IslandWorld::SHORE_HEIGHT,
                 "but never runs away up the mountain"
  end

  # Where the islands land is rolled per round: never on the home sector, never
  # twice on the same one, and always one of them close enough to stumble into.
  def test_the_islands_land_near_home_but_not_on_it(args, assert)
    game = build_game(args)

    10.times do
      sectors = game.roll_island_sectors
      assert.equal! sectors.length, ISLAND_COUNT
      assert.equal! sectors.uniq.length, ISLAND_COUNT, "each island gets its own sector"
      sectors.each do |sector|
        assert.false! sector.zero?, "never on top of the boat"
        assert.true! sector.abs <= ISLAND_MAX_SECTOR, "still within reach (#{sector})"
        assert.false! IslandWorld.covers?(sector, 0), "and never reaching into home (#{sector})"
      end
      near = sectors.select { |sector| sector.abs <= ISLAND_NEAR_SECTOR }
      assert.true! near.length >= 1, "one island is always close to home (#{sectors.inspect})"
    end
  end

  # Where the fourth island lies is rolled from the world's seed, so "never"
  # has to be asked of many seas and not of the one this test happens to get.
  def island_rolls(game, args, seas: 400)
    (1..seas).map do |seed|
      args.state.world_seed = seed
      [seed, game.roll_island_sectors]
    end
  end

  # Two islands a sector apart are not two islands. Each is stamped over the
  # segments it reaches, so the second overwrites the half of the first that it
  # covers: in one sea in three the rolled island landed beside one the game
  # sends you to, and the shop's market had a wall through the middle of it.
  def test_no_segment_carries_two_islands(args, assert)
    game = build_game(args)

    island_rolls(game, args).each do |seed, sectors|
      (-ISLAND_MAX_SECTOR - 3..ISLAND_MAX_SECTOR + 3).each do |index|
        here = sectors.select { |sector| IslandWorld.covers?(sector, index) }
        assert.true! here.length <= 1,
                     "sea #{seed}: islands #{here.inspect} both reach into segment #{index}"
      end
    end
  end

  # The wreck's segment is placed by hand and takes the place of whatever was
  # rolled there — an island over it would have that slice cut out of it.
  def test_no_island_reaches_the_wreck(args, assert)
    game = build_game(args)

    island_rolls(game, args).each do |seed, sectors|
      sectors.each do |sector|
        assert.false! IslandWorld.covers?(sector, WreckWorld::SECTOR),
                      "sea #{seed}: the island at #{sector} lies over the wreck"
      end
    end
  end

  # The fix may only move an island that was in the way: a career keeps its
  # seed, and the sea it has been charting must not rearrange itself.
  def test_a_roll_that_was_clear_stays_where_it_was(args, assert)
    game = build_game(args)
    fixed = [IslandWorld::HOME_SECTOR, IslandWorld::SHOP_SECTOR, IslandWorld::BEACH_SECTOR]

    kept = 0
    island_rolls(game, args).each do |seed, sectors|
      args.state.world_seed = seed
      first = game.roll_island_sector(game.world_rng(1))
      next unless game.room_for_an_island?(first, fixed)

      assert.equal! sectors.last, first, "sea #{seed}"
      kept += 1
    end
    assert.true! kept > 100, "most seas had nothing wrong with them (#{kept} of 400)"
  end

  def test_the_fourth_island_still_turns_up_in_different_places(args, assert)
    game = build_game(args)

    places = island_rolls(game, args).map { |_seed, sectors| sectors.last }.uniq
    assert.true! places.length >= 5, "only ever at #{places.sort.inspect}"
    assert.true! places.any?(&:negative?) && places.any?(&:positive?), "east and west (#{places.sort.inspect})"
  end

  # An island reaches into its neighbours now — that's the point — but the open
  # sea further out stays open sea.
  def test_an_island_reaches_into_its_neighbours_but_no_further(args, assert)
    game = build_game(args)
    game.initialize_game(0)
    args.state.island_sectors = [3, -5]
    args.state.world_cache = {} # initialize_game already cached segments for the rolled sectors

    assert.false! game.world_for(3).roof.nil?, "an island sector has rock overhead"
    assert.true! game.island_here?(2) || game.island_here?(4), "and it spills into a neighbour"
    far = (-20..20).find { |i| !game.island_here?(i) }
    assert.equal! game.world_for(far).roof, nil, "far enough out it is open sea again (#{far})"
  end

  # World x of the middle of an island's first air chamber.
  def chamber_x(sector)
    chamber = island_for(sector).chambers.first
    (chamber[:from] + chamber[:to]).idiv(2)
  end

  def test_the_chamber_traps_air_under_its_roof(args, assert)
    isle = island
    slices = slices_of(isle)
    chamber = isle.chambers.first
    mid = (chamber[:from] + chamber[:to]).idiv(2)
    world = slices[mid.idiv(SCREEN_WIDTH)]
    local = mid % SCREEN_WIDTH

    assert.true! world.air_at?(local, chamber[:ceiling] - 10), "air right under the dome"
    assert.false! world.air_at?(local, chamber[:ceiling] - IslandWorld::AIR_DEPTH - 10),
                  "water below its surface"
    outside = chamber[:from] - 300
    assert.false! slices[outside.idiv(SCREEN_WIDTH)].air_at?(outside % SCREEN_WIDTH, chamber[:ceiling] - 10),
                  "and none out in the tunnel"
  end

  # Every island's corridor runs differently: it dips or humps on its way through,
  # squeezes in places and opens out in others — but it always stays swimmable.
  def test_tunnels_differ_but_stay_swimmable(args, assert)
    profiles = []

    [2, -4, 7, -9].each do |sector|
      isle = island_for(sector)
      slices = slices_of(isle)
      xs = island_xs(isle)
      # Under a blue hole there is no roof at all, which is as swimmable as it gets.
      roofed = xs.reject { |x| slabs_at(slices, x).empty? }
      gaps = roofed.map { |x| slabs_at(slices, x).first[:ceiling] - floor_at(slices, x) }

      assert.true! gaps.min >= IslandWorld::MIN_GAP,
                   "sector #{sector} has a gap of #{gaps.min} — the diver is #{Diver::HEIGHT * 2} tall"
      assert.true! gaps.max - gaps.min > 60, "sector #{sector}'s corridor should vary in height"
      profiles << xs.map { |x| floor_at(slices, x) }
    end

    assert.equal! profiles.uniq.length, profiles.length, "no two tunnels run the same"
  end

  # Wherever a chamber lifts the roof, the air under it is really under rock.
  def test_every_chamber_holds_its_air_under_the_roof(args, assert)
    [2, -4, 7, -9].each do |sector|
      isle = island_for(sector)
      slices = slices_of(isle)

      slices.each do |index, world|
        world.air_pockets.each do |air|
          first = index * SCREEN_WIDTH + air[:x]
          xs_between(first, first + air[:w]).each do |x|
            # Air sits under a roof — the corridor's dome, or the raised roof at
            # the end of an upper passage, so it is *some* slab, not always the
            # lowest one.
            ceilings = slabs_at(slices, x).map { |slab| slab[:ceiling] }
            assert.true! ceilings.include?(air[:y] + air[:h]),
                         "sector #{sector}: the air reaches up to rock at #{x} (#{ceilings.inspect})"
            assert.true! floor_at(slices, x) < air[:y], "and floats above the corridor floor"
          end
        end
      end
    end
  end

  # The whole point of the chamber: part way through the cave you can surface and
  # fill your lungs, so the far side is reachable.
  def test_the_diver_breathes_in_the_chamber(args, assert)
    game = build_game(args)
    game.initialize_game(0)
    args.state.island_sectors = [1]
    args.state.world_cache = {} # initialize_game already cached segments for the rolled sectors
    args.state.diver_global_x = chamber_x(1)
    rise_to_the_roof(game, args)

    assert.true! game.breathing?, "his head is in the trapped air"
    assert.false! game.at_open_surface?, "but he is nowhere near daylight"

    args.state.oxygen = 20
    game.update_oxygen
    assert.true! args.state.oxygen > 20, "so his air refills down here"
  end

  # Deeper in the water of the tunnel there is nothing to breathe.
  def test_the_tunnel_itself_has_no_air(args, assert)
    game = build_game(args)
    game.initialize_game(0)
    args.state.island_sectors = [1]
    args.state.world_cache = {} # initialize_game already cached segments for the rolled sectors
    args.state.diver_global_x = island_for(1).first_x + 40
    args.state.depth_y = -99_999 # down on the tunnel floor
    game.update_depth_and_camera

    assert.false! game.breathing?, "the tunnel is flooded"
  end

  # The island is solid to everything, not just to the diver.
  def test_the_shark_turns_around_at_the_island(args, assert)
    game = build_game(args)
    game.initialize_game(0)
    args.state.island_sectors = [1]
    args.state.world_cache = {} # initialize_game already cached segments for the rolled sectors
    isle = island_for(1)
    y = WATERLINE_Y - 100
    body = DarkShark::WIDTH * DarkShark::SCALE_FACTOR

    # The first rock on the way in from the left, skerries included.
    rock_x = isle.first_x - 24 * World::COLUMN_WIDTH
    rock_x += World::COLUMN_WIDTH until game.solid_at?(rock_x, y)

    # Spawn it a clear body-length short of that, in open water, swimming at it.
    spawn = rock_x - body - 40
    segment = spawn.idiv(SCREEN_WIDTH)
    args.state.diver_global_x = segment * SCREEN_WIDTH + 100 # the shark lives in the diver's segment
    args.state.dark_shark = { x: spawn - segment * SCREEN_WIDTH, y: y, dir: 1 }
    assert.false! game.solid_at?(spawn, y), "the shark starts in open water (#{spawn})"

    turned = false
    200.times do
      game.update_shark(0)
      turned = true if args.state.dark_shark.dir == -1
      sx = segment * SCREEN_WIDTH + args.state.dark_shark.x
      # Never, on any tick, is any part of the shark inside solid rock.
      assert.false! game.solid_at?(sx, args.state.dark_shark.y) ||
                    game.solid_at?(sx + body, args.state.dark_shark.y),
                    "the shark ended up inside the rock at #{args.state.dark_shark.x.to_i},#{args.state.dark_shark.y.to_i}"
    end

    assert.true! turned, "and it turned away from the rock instead of ploughing on"
  end

  # Fish belong to the water they were spawned in. Left to drift they used to
  # swim straight into the island — through solid rock.
  def test_fish_never_swim_into_the_rock(args, assert)
    game = build_game(args)
    game.initialize_game(0)
    args.state.island_sectors = [1]
    args.state.world_cache = {} # initialize_game already cached segments for the rolled sectors
    args.state.diver_global_x = SCREEN_WIDTH + 100
    world = game.world_for(1)

    game.spawn_fauna(world)
    900.times { args.state.fish.each { |fish| fish.tick(args, 0) } }

    args.state.fish.each do |fish|
      spot = fish.to_h
      assert.false! world.solid_at?(spot[:x], spot[:y]),
                    "a fish ended up inside the rock at #{spot[:x].to_i},#{spot[:y].to_i}"
    end
  end

  def test_renders_the_island_without_error(args, assert)
    game = build_game(args)
    game.initialize_game(0)
    args.state.island_sectors = [1]
    args.state.world_cache = {} # initialize_game already cached segments for the rolled sectors
    args.state.diver_global_x = SCREEN_WIDTH + 60 # in the water beside the island
    args.state.depth_y = WATERLINE_Y
    game.center_camera
    args.state.game_scene = "area2"

    game.area2_tick

    assert.true! true, "a frame with the island renders"
  end
end
