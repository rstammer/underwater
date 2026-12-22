# What kind of island it is.
#
# There was one: a ridge, with a tunnel through its base. Every island in the
# sea was that island, a little wider or a little taller. Asked for "mehr
# Inseltopologien": a horn, a table, a pair with a strait between them, a row
# of stacks — and under some straits a hole straight down into the tunnel.
require "tests/test_helper.rb"

class IslandFormTests
  SEARCH = (6..200).to_a

  def island(sector)
    IslandWorld.new(WorldGenerator.generate(sector), sector)
  end

  def sector_of(form)
    SEARCH.find { |sector| IslandWorld.shape_for(sector)[:form] == form && yield(island(sector)) }
  end

  def sea_with(args, sector)
    game = Game.new
    game.args = args
    game.initialize_game(0)
    args.state.island_sectors = [sector]
    args.state.world_cache = {}
    args.state.active_world_index = nil
    game
  end

  def slabs_at(game, world_x)
    game.world_at(world_x.idiv(SCREEN_WIDTH)).slabs_at(world_x % SCREEN_WIDTH)
  end

  def columns(from, to)
    xs = []
    x = from
    while x < to
      xs << x
      x += World::COLUMN_WIDTH
    end
    xs
  end

  # Stretches of an island standing out of the water, as [first x, last x].
  def islets(isle)
    runs = []
    columns(isle.first_x, isle.last_x).each do |x|
      next unless isle.crown_y_at(x) > WATERLINE_Y

      if runs.last && runs.last[1] == x - World::COLUMN_WIDTH
        runs.last[1] = x
      else
        runs << [x, x]
      end
    end
    runs.select { |from, to| to - from >= 64 }
  end

  def test_the_sea_has_every_kind_of_island(args, assert)
    seen = SEARCH.map { |sector| IslandWorld.shape_for(sector)[:form] }.uniq

    IslandWorld::FORMS.uniq.each do |form|
      assert.true! seen.include?(form), "no #{form} anywhere (#{seen.inspect})"
    end
    assert.true! IslandWorld::FORMS.uniq.length >= 5, "five kinds at the least"
  end

  # The island next door, the shop's and the campsite's are places the game
  # sends you and stands things on. They stay what they were.
  def test_the_islands_the_game_sends_you_to_stay_ridges(args, assert)
    [IslandWorld::HOME_SECTOR, IslandWorld::SHOP_SECTOR, IslandWorld::BEACH_SECTOR].each do |sector|
      # ... and so does whatever is rolled next door, which is stamped over the
      # same segments.
      (sector - 2..sector + 2).each do |near|
        assert.equal! IslandWorld.shape_for(near)[:form], :ridge, "sector #{near}, beside #{sector}"
      end
    end
  end

  # The promise a beach makes: whatever he walks down, he can walk back up.
  # It held for a ridge by the numbers; it has to hold for all of them.
  def test_no_beach_of_any_kind_has_a_step_past_a_stride(args, assert)
    SEARCH.first(120).each do |sector|
      isle = island(sector)
      next unless isle.beach?

      previous = nil
      columns(isle.first_x, isle.last_x).each do |x|
        t = isle.span_t_at(WorldGenerator.terrace_start(x))
        crown = isle.sand_side?(t) ? isle.crown_y_at(x) : nil
        if previous && crown
          assert.true! (crown - previous).abs <= IslandWorld::WADE_STEP,
                       "#{isle.form} #{sector}: a #{(crown - previous).abs} px step at #{x}"
        end
        previous = crown
      end
    end
  end

  # The rolls an island already had are its identity: the new ones go on the
  # end, or every island in every sea would have moved.
  def test_the_new_rolls_did_not_move_the_old_ones(args, assert)
    shape = IslandWorld.shape_for(12)

    assert.equal! shape[:span], island(12).last_x - island(12).first_x
    assert.equal! [shape[:span], shape[:peak], shape[:chamber_count], shape[:shore], shape[:sag], shape[:cliff_at]],
                  [1992, 270, 2, :rock, 24, 0.43]
    other = IslandWorld.shape_for(31)
    assert.equal! [other[:span], other[:peak], other[:shore], other[:sag], other[:beach_left]],
                  [2112, 224, :blocked, -62, false]
  end

  def test_a_twin_is_two_islands_with_water_between(args, assert)
    sector = sector_of(:twin) { |isle| islets(isle).length == 2 }
    assert.false! sector.nil?, "there is a twin with a strait that fits"
    isle = island(sector)
    west, east = islets(isle)

    between = columns(west[1] + 8, east[0]).map { |x| isle.crown_y_at(x) }
    assert.true! between.length * 8 >= 200, "a strait, not a crack (#{between.length * 8} px)"
    assert.true! between.max <= WATERLINE_Y, "water all the way across"
    assert.true! between.min >= WATERLINE_Y - 260, "and shallow: the island is still under it"
    [west, east].each do |from, to|
      top = columns(from, to).map { |x| isle.crown_y_at(x) }.max
      assert.true! top >= WATERLINE_Y + 60, "a summit either side (#{top - WATERLINE_Y} px)"
    end
  end

  def test_the_strait_has_a_floor_of_the_islands_rock(args, assert)
    sector = sector_of(:twin) { |isle| islets(isle).length == 2 && isle.blue_hole.nil? }
    game = sea_with(args, sector)
    isle = island(sector)
    west, east = islets(isle)

    columns(west[1] + 8, east[0]).each do |x|
      slabs = slabs_at(game, x)
      assert.false! slabs.empty?, "sector #{sector}: the tunnel is still roofed at #{x}"
      assert.true! slabs.last[:crown] <= WATERLINE_Y, "and that roof is the strait's floor"
    end
  end

  # The one that changes where you can go: under some straits the rock is
  # holed, from the lagoon straight down into the tunnel.
  def test_a_blue_hole_runs_from_the_strait_down_into_the_tunnel(args, assert)
    sector = sector_of(:twin) { |isle| isle.blue_hole }
    assert.false! sector.nil?, "there is a holed twin"
    game = sea_with(args, sector)
    isle = island(sector)
    hole = isle.blue_hole

    columns(hole[:from], hole[:to]).each do |x|
      assert.equal! slabs_at(game, x), [], "sector #{sector}: open water from the tunnel to the air at #{x}"
    end
    assert.true! hole[:to] - hole[:from] >= Diver::HEIGHT, "wide enough to swim"
    t = isle.span_t_at(hole[:from])
    assert.true! isle.strait_at?(t), "and it opens in the strait, not on dry land"

    thick = columns(hole[:from] - 64, hole[:from]).map do |x|
      slab = slabs_at(game, x).last
      slab ? slab[:crown] - slab[:ceiling] : 0
    end
    assert.true! thick.uniq.length >= 3, "its walls are a funnel, not a bore (#{thick.inspect})"
    assert.true! thick.last < thick.first, "thinnest at the hole"
  end

  def test_no_chamber_loses_its_air_through_a_strait(args, assert)
    SEARCH.first(80).each do |sector|
      isle = island(sector)
      isle.chambers.each do |chamber|
        columns(chamber[:from], chamber[:to]).each do |x|
          assert.true! isle.crown_y_at(x) > isle.corridor_ceiling_at(x),
                       "sector #{sector}: the dome at #{x} has no rock over it"
        end
        hole = isle.blue_hole
        next unless hole

        assert.true! chamber[:to] < hole[:from] - IslandWorld::APRON || chamber[:from] > hole[:to] + IslandWorld::APRON,
                     "sector #{sector}: the hole comes down through a chamber"
      end
    end
  end

  def test_a_table_is_level_across_the_top(args, assert)
    sector = sector_of(:table) { |_isle| true }
    isle = island(sector)
    middle = columns(isle.first_x + isle.span / 3, isle.first_x + isle.span * 2 / 3).map { |x| isle.crown_y_at(x) }
    ridge = island(12)
    ridge_middle = columns(ridge.first_x + ridge.span / 3, ridge.first_x + ridge.span * 2 / 3).map { |x| ridge.crown_y_at(x) }

    assert.true! middle.max - middle.min <= 64, "sector #{sector}: #{middle.max - middle.min} px from its lowest to its highest"
    assert.true! middle.max - middle.min < ridge_middle.max - ridge_middle.min, "flatter than a ridge"
    assert.true! middle.min >= WATERLINE_Y + 100, "and high: a table, not a sandbank"
  end

  def test_a_horn_has_its_summit_to_one_side(args, assert)
    sector = sector_of(:horn) { |_isle| true }
    isle = island(sector)
    xs = columns(isle.first_x, isle.last_x)
    summit = xs.max_by { |x| isle.crown_y_at(x) }
    t = (summit - isle.first_x) / isle.span.to_f

    assert.true! (t - 0.5).abs >= 0.12, "sector #{sector}: its summit is at #{(t * 100).round} % of the way across"
  end

  def test_stacks_are_a_row_of_small_islands(args, assert)
    rows = SEARCH.select { |sector| IslandWorld.shape_for(sector)[:form] == :stacks }.first(8)
    assert.true! rows.length >= 4, "enough of them to say anything about"

    rows.each do |sector|
      isle = island(sector)
      tops = columns(isle.first_x, isle.last_x).map { |x| isle.crown_y_at(x) }

      # Every one of them, and on every kind of shore: the outer two used to
      # stay under water wherever the island had a beach.
      assert.equal! islets(isle).length, 3, "sector #{sector} (#{isle.shore}): three rocks out of the water"
      assert.true! tops.max <= WATERLINE_Y + IslandWorld::PEAK_MAX * 0.75, "sector #{sector}: low, stacks and not summits"
    end
  end

  # Whatever it is shaped like, you can still get through under it.
  def test_every_kind_still_has_its_tunnel(args, assert)
    IslandWorld::FORMS.uniq.each do |form|
      sector = sector_of(form) { |_isle| true }
      game = sea_with(args, sector)
      isle = island(sector)
      columns(isle.first_x, isle.last_x).each do |x|
        world = game.world_at(x.idiv(SCREEN_WIDTH))
        low = world.slabs_at(x % SCREEN_WIDTH).map { |slab| slab[:ceiling] }.min
        next unless low

        gap = low - world.floor_y_at(x % SCREEN_WIDTH)
        assert.true! gap >= IslandWorld::MIN_GAP, "#{form} #{sector}: #{gap} px of water at #{x}"
      end
      world_slabs = columns(isle.first_x, isle.last_x).flat_map { |x| slabs_at(game, x) }
      world_slabs.each do |slab|
        assert.true! slab[:crown] > slab[:ceiling], "#{form} #{sector}: an upside-down slab #{slab.inspect}"
      end
    end
  end
end
