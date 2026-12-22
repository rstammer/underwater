# The shape of the rock.
#
# An island was a box: a ruled wall from the surface down to its tunnel, ruled
# chimneys, rectangular chambers, a beach that was sand to the bottom of the
# sea. Reported from a screenshot with the words "diese geraden Kanten sind
# noch unnatürlich". Everything here is about a face that used to be a line.
require "tests/test_helper.rb"

class ReliefTests
  ROCKY = 12   # a rock coast in deep water, two chambers
  RIDDLED = 31 # sand at one end, a wall inland, two galleries
  MANY = [-2, 3, -5, 11, 12, 14, 17, 21, 26, 31, 38, 44]

  def sea_with(args, sector)
    game = Game.new
    game.args = args
    game.initialize_game(0)
    args.state.island_sectors = [sector]
    args.state.world_cache = {}
    args.state.active_world_index = nil
    game
  end

  def island(sector)
    IslandWorld.new(WorldGenerator.generate(sector), sector)
  end

  def slabs_at(game, world_x)
    game.world_at(world_x.idiv(SCREEN_WIDTH)).slabs_at(world_x % SCREEN_WIDTH)
  end

  def floor_at(game, world_x)
    game.world_at(world_x.idiv(SCREEN_WIDTH)).floor_y_at(world_x % SCREEN_WIDTH)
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

  def runs(values)
    values.each_with_index.select { |v, i| i.zero? || v != values[i - 1] }.length
  end

  # --- the tunnel's roof ---------------------------------------------------------

  # It was a smooth wave, a pixel or two different in every column: a curve
  # drawn with a ruler that bends. Rock breaks in ledges.
  def test_the_tunnel_roof_is_cut_in_ledges(args, assert)
    isle = island(ROCKY)
    xs = columns(isle.first_x + 200, isle.first_x + 200 + 640)
    heights = xs.map { |x| isle.tunnel_height_at(x) }

    assert.true! runs(heights) <= xs.length / 2, "#{runs(heights)} ledges in #{xs.length} columns"
    assert.true! heights.all? { |h| h % 8 == 0 }, "on the grid the sand is on"
    jumps = heights.each_cons(2).map { |a, b| (a - b).abs }.max
    assert.true! jumps >= 16, "and some of them a real step (the biggest is #{jumps})"
  end

  def test_no_roof_anywhere_comes_down_past_the_diver(args, assert)
    MANY.each do |sector|
      game = sea_with(args, sector)
      isle = island(sector)
      columns(isle.first_x - IslandWorld::FOOT_MAX, isle.last_x + IslandWorld::FOOT_MAX).each do |x|
        low = slabs_at(game, x).map { |slab| slab[:ceiling] }.min
        next unless low

        gap = low - floor_at(game, x)
        assert.true! gap >= IslandWorld::MIN_GAP, "island #{sector}: #{gap} px of water at #{x}"
      end
    end
  end

  def test_every_slab_is_the_right_way_up(args, assert)
    MANY.each do |sector|
      game = sea_with(args, sector)
      isle = island(sector)
      columns(isle.first_x - IslandWorld::FOOT_MAX, isle.last_x + IslandWorld::FOOT_MAX).each do |x|
        slabs = slabs_at(game, x)
        slabs.each do |slab|
          assert.true! slab[:crown] - slab[:ceiling] >= 8, "island #{sector} at #{x}: #{slab.inspect}"
        end
        slabs.each_cons(2) do |below, above|
          assert.true! above[:ceiling] >= below[:crown], "island #{sector} at #{x}: slabs overlap"
        end
      end
    end
  end

  # --- the chambers ---------------------------------------------------------------

  def test_a_chamber_is_an_arch_not_a_box(args, assert)
    isle = island(ROCKY)
    chamber = isle.chambers.first
    roof = columns(chamber[:from], chamber[:to]).map { |x| isle.corridor_ceiling_at(x) }

    assert.true! roof.uniq.length >= 3, "its roof steps (#{roof.uniq.inspect})"
    assert.equal! roof.max, chamber[:ceiling], "up to where it always was"
    assert.true! roof[roof.length / 2] == roof.max, "highest in the middle"
    assert.true! roof.first < roof.max && roof.last < roof.max, "and lower at both ends"
  end

  # Air is whatever is above the water inside: it reaches the rock in every
  # column, and never into it.
  def test_the_air_fills_the_arch_exactly(args, assert)
    MANY.each do |sector|
      game = sea_with(args, sector)
      isle = island(sector)
      isle.chambers.each do |chamber|
        line = chamber[:ceiling] - IslandWorld::AIR_DEPTH
        columns(chamber[:from], chamber[:to]).each do |x|
          world = game.world_at(x.idiv(SCREEN_WIDTH))
          local = x % SCREEN_WIDTH
          roof = isle.corridor_ceiling_at(x)
          assert.equal! world.air_line_at(local), line, "island #{sector}: the water stands level at #{x}"
          assert.true! world.air_at?(local, roof - 1), "island #{sector}: air right up to the rock at #{x}"
          assert.false! world.air_at?(local, roof + 4), "island #{sector}: and none inside it"
        end
        [chamber[:from] - 8, chamber[:to]].each do |x|
          assert.true! isle.corridor_ceiling_at(x) < line, "island #{sector}: the air cannot get out at #{x}"
        end
      end
    end
  end

  def test_the_walls_of_a_chamber_step_down_to_the_tunnel(args, assert)
    isle = island(ROCKY)
    chamber = isle.chambers.first
    outside = columns(chamber[:from] - 64, chamber[:from]).map { |x| isle.corridor_ceiling_at(x) }

    assert.true! outside.uniq.length >= 3, "a stair, not a wall (#{outside.inspect})"
    assert.true! outside.each_cons(2).all? { |a, b| b >= a }, "rising toward the chamber"
  end

  # --- the chimneys ---------------------------------------------------------------

  def gallery_of(isle)
    isle.galleries.first
  end

  def test_water_still_runs_up_a_chimney(args, assert)
    game = sea_with(args, RIDDLED)
    isle = island(RIDDLED)
    gallery = gallery_of(isle)

    columns(gallery[:from], gallery[:from] + IslandWorld::SHAFT_W).each do |x|
      assert.equal! slabs_at(game, x).length, 1, "only the lid over the chimney at #{x}"
    end
  end

  # The rock between the two levels ended on a ruled vertical line at the
  # chimney. It runs out in a nose now, thinner step by step.
  def test_the_rock_between_the_levels_ends_in_a_nose(args, assert)
    game = sea_with(args, RIDDLED)
    isle = island(RIDDLED)
    gallery = gallery_of(isle)
    start = gallery[:from] + IslandWorld::SHAFT_W
    thick = columns(start, start + 96).map do |x|
      slabs = slabs_at(game, x)
      slabs.length > 1 ? slabs.first[:crown] - slabs.first[:ceiling] : 0
    end

    assert.true! thick.uniq.length >= 4, "it thins in steps (#{thick.inspect})"
    assert.true! thick.first < thick.last, "thinnest at the chimney"
    assert.true! thick.first(3).max < thick.last(3).min, "and thicker the further in (#{thick.inspect})"
  end

  def test_the_chimney_leans_on_its_other_side_too(args, assert)
    isle = island(RIDDLED)
    gallery = gallery_of(isle)
    side = columns(gallery[:from] - 64, gallery[:from]).map { |x| isle.column_slabs(x).last[:ceiling] }
    far = isle.column_slabs(gallery[:from] - 200).last[:ceiling]

    assert.true! side.uniq.length >= 3, "the roof climbs to it in steps (#{side.inspect})"
    assert.true! side.last > far, "from the tunnel's own height"
    assert.true! side.max <= gallery[:ceiling], "and no higher than the passage it meets"
  end

  # --- the island's foot ----------------------------------------------------------

  # From the surface to the tunnel an island was one sheer wall, exactly on its
  # end. It stands on a foot now: rock running out under the water and down.
  def test_the_island_stands_on_a_foot(args, assert)
    game = sea_with(args, ROCKY)
    isle = island(ROCKY)
    crowns = columns(isle.first_x - 200, isle.first_x).map do |x|
      slabs = slabs_at(game, x)
      slabs.empty? ? nil : slabs.map { |s| s[:crown] }.max
    end

    assert.true! crowns.compact.length >= 20, "rock under the water off the shore"
    under = crowns.compact.reject { |c| c > WATERLINE_Y } # the skerries stand out of it
    assert.true! under.first < under.last, "deeper the further out"
    assert.true! under.uniq.length >= 4, "in ledges (#{under.uniq.inspect})"
  end

  def test_no_face_of_it_is_the_whole_way_down(args, assert)
    [ROCKY, 11, 38, 44].each do |sector|
      game = sea_with(args, sector)
      isle = island(sector)
      edge = isle.first_x
      deep = WATERLINE_Y - isle.corridor_ceiling_at(edge)
      next if deep < 300

      tops = columns(edge - IslandWorld::FOOT_MAX - 8, edge + 8).map do |x|
        slabs = slabs_at(game, x)
        slabs.empty? ? floor_at(game, x) + isle.tunnel_height_at(x) : [slabs.map { |s| s[:crown] }.max, WATERLINE_Y].min
      end
      worst = tops.each_cons(2).map { |a, b| (a - b).abs }.max
      assert.true! worst <= deep * 0.5, "island #{sector}: a #{worst} px face in #{deep} px of water"
    end
  end

  def test_the_foot_is_the_same_rock_from_both_sides_of_a_border(args, assert)
    game = sea_with(args, ROCKY)
    isle = island(ROCKY)
    columns(isle.first_x - IslandWorld::FOOT_MAX, isle.last_x + IslandWorld::FOOT_MAX).each do |x|
      next unless (x % SCREEN_WIDTH).zero?

      west = slabs_at(game, x - 8).map { |s| s[:crown] }.max
      east = slabs_at(game, x).map { |s| s[:crown] }.max
      next if west.nil? || east.nil?

      assert.true! (west - east).abs <= 200, "a seam at #{x}: #{west} beside #{east}"
    end
    assert.true! true
  end

  # --- what it is made of ---------------------------------------------------------

  # A beach was sand from its top to the roof of the tunnel, six hundred pixels
  # of it. Sand lies *on* an island.
  def test_a_beach_is_sand_lying_on_rock(args, assert)
    game = sea_with(args, RIDDLED)
    isle = island(RIDDLED)
    sandy = columns(isle.first_x, isle.last_x).select { |x| slabs_at(game, x).any? { |s| s[:sand] } }

    assert.false! sandy.empty?, "it has a beach"
    deep = sandy.map do |x|
      slab = slabs_at(game, x).find { |s| s[:sand] }
      slab[:crown] - slab[:ceiling]
    end
    assert.true! deep.max <= 100, "no deeper than a bank of it (#{deep.max} px)"
    assert.true! deep.uniq.length >= 3, "and not to a ruled depth (#{deep.uniq.inspect})"
    x = sandy[sandy.length / 2]
    below = slabs_at(game, x).reject { |s| s[:sand] }.last
    sand = slabs_at(game, x).find { |s| s[:sand] }
    assert.equal! below[:crown], sand[:ceiling], "rock straight under it"
  end

  def test_all_of_an_island_is_one_stone(args, assert)
    game = sea_with(args, RIDDLED)
    isle = island(RIDDLED)
    columns(isle.first_x - 96, isle.last_x + 96).each do |x|
      slabs_at(game, x).each do |slab|
        assert.true! slab[:isle], "the rock at #{x} is the island's (#{slab.inspect})"
      end
    end
  end
end
