# Where one kind of ground meets another. A sea floor used to change colour on
# a ruled vertical line at the edge of its segment, and a beach ended against
# its rock the same way. The one is now dithered into the other.
class BlendTests
  def build_game(args)
    game = Game.new
    game.args = args
    game.initialize_game(0)
    args.state.game_scene = "area1"
    game
  end

  BLEND = "sprites/scenery/blend.png"

  def blends(tiles)
    tiles.flatten.compact.select { |tile| tile[:path] == BLEND }
  end

  # --- the ramp itself -----------------------------------------------------------

  def test_the_picture_is_on_disk(args, assert)
    assert.false! args.gtk.stat_file(BLEND).nil?, "run tools/make_scenery_sprites.rb"
  end

  def test_a_strip_outside_the_zone_gets_nothing(args, assert)
    game = build_game(args)
    args.state.camera_x = 0
    args.state.camera_y = 0

    assert.equal! game.blend(1000, 1, 400, 0, 100, 200, [1, 2, 3]), [], "west of a ramp that runs east"
    assert.equal! game.blend(1000, 1, 1000 + Game::BLEND_W, 0, 100, 200, [1, 2, 3]), [], "past its end"
    assert.equal! game.blend(1000, -1, 1000, 0, 100, 200, [1, 2, 3]), [], "east of a ramp that runs west"
  end

  # Solid where the other ground is, thinning away from it: column 0 of the
  # picture is the solid end, whichever way the ramp runs.
  def test_the_solid_end_is_at_the_other_ground(args, assert)
    game = build_game(args)
    args.state.camera_x = 0
    args.state.camera_y = 0

    east = game.blend(1000, 1, 1000, 0, 60, 200, [1, 2, 3])
    assert.equal! east.length, 1
    assert.equal! east[0][:source_x], 0
    assert.equal! east[0][:x], 1000
    assert.false! east[0][:flip_horizontally] == true

    west = game.blend(1000, -1, 940, 0, 60, 200, [1, 2, 3])
    assert.equal! west[0][:source_x], 0
    assert.equal! west[0][:x], 940
    assert.true! west[0][:flip_horizontally], "the same picture, turned round"
  end

  def test_a_strip_is_cut_down_to_the_zone(args, assert)
    game = build_game(args)
    args.state.camera_x = 0
    args.state.camera_y = 0

    strip = game.blend(1000, 1, 900, 0, 2000, 200, [1, 2, 3])

    assert.equal! strip[0][:x], 1000
    assert.equal! strip.map { |piece| piece[:w] }.max, Game::BLEND_W
  end

  def test_two_strips_side_by_side_carry_the_ramp_on(args, assert)
    game = build_game(args)
    args.state.camera_x = 0
    args.state.camera_y = 0

    first = game.blend(1000, 1, 1000, 0, 40, 200, [1, 2, 3])[0]
    second = game.blend(1000, 1, 1040, 0, 40, 200, [1, 2, 3])[0]

    assert.equal! second[:source_x], first[:source_x] + first[:source_w]
  end

  def test_the_ramp_takes_the_colour_it_is_given(args, assert)
    game = build_game(args)
    args.state.camera_x = 0
    args.state.camera_y = 0

    piece = game.blend(1000, 1, 1000, 0, 40, 200, [10, 20, 30])[0]

    assert.equal! [piece[:r], piece[:g], piece[:b]], [10, 20, 30]
  end

  # --- one sea into the next ------------------------------------------------------

  # A sector whose eastern neighbour is a different sea, away from the islands.
  def border_sector(game, args)
    args.state.island_sectors = [IslandWorld::HOME_SECTOR]
    args.state.world_cache = {}
    (5..60).find do |index|
      game.world_at(index).biome.name != game.world_at(index + 1).biome.name
    end
  end

  def same_sea_sector(game, args)
    args.state.island_sectors = [IslandWorld::HOME_SECTOR]
    args.state.world_cache = {}
    (5..60).find do |index|
      game.world_at(index).biome.name == game.world_at(index + 1).biome.name
    end
  end

  # The camera on the east end of a sector, looking at its floor.
  def look_at_the_east_end(game, args, index)
    args.state.diver_global_x = (index + 1) * SCREEN_WIDTH - 200
    floor = WorldGenerator.floor_y_at(args.state.diver_global_x)
    args.state.depth_y = floor + 100
    game.center_camera
    args.state.camera_y = floor - 300
    game.world_at(index)
  end

  def test_the_floor_runs_into_the_next_sea(args, assert)
    game = build_game(args)
    index = border_sector(game, args)
    world = look_at_the_east_end(game, args, index)
    dx = game.chunk_offset_x(index)

    ramp = blends(game.world_floor(world, dx))

    assert.false! ramp.empty?, "sector #{index} ends on a different sea and shows it"
    edge = dx + SCREEN_WIDTH
    ramp.each do |piece|
      assert.true! piece[:x] >= edge - Game::BLEND_W - 1, "the ramp stays in the last stretch of the sector"
      assert.true! piece[:x] + piece[:w] <= edge + 1, "and inside it"
    end
  end

  def test_the_same_sea_needs_no_ramp(args, assert)
    game = build_game(args)
    index = same_sea_sector(game, args)
    world = look_at_the_east_end(game, args, index)

    assert.equal! blends(game.world_floor(world, game.chunk_offset_x(index))), []
  end

  # The lip of the floor changes colour too, a run at a time.
  def test_the_lip_changes_colour_on_the_way(args, assert)
    game = build_game(args)

    assert.equal! game.toward([100, 100, 100], [200, 0, 100], 0.0), [100, 100, 100]
    assert.equal! game.toward([100, 100, 100], [200, 0, 100], 1.0), [200, 0, 100]
    assert.equal! game.toward([100, 100, 100], [200, 0, 100], 0.5), [150, 50, 100]
  end

  # --- sand against rock --------------------------------------------------------

  # bodies as the roof collects them: [x, bottom, w, top, strength, material, shade, dim]
  def test_sand_drifts_onto_the_rock_beside_it(args, assert)
    game = build_game(args)
    args.state.camera_x = 0
    args.state.camera_y = 0
    bodies = [[0, 0, 200, 120, 110, :sand, 0, 1.0],
              [200, 0, 400, 300, 255, :rock, 0, 1.0]]

    drift = blends(game.material_blends(bodies))

    assert.false! drift.empty?
    drift.each do |piece|
      assert.true! piece[:x] >= 200, "it lies on the rock, not on the sand"
      assert.true! piece[:x] + piece[:w] <= 200 + Game::BLEND_W
      assert.true! piece[:y] + piece[:h] <= 120, "and no higher than the sand is piled"
    end
  end

  def test_it_drifts_the_other_way_as_well(args, assert)
    game = build_game(args)
    args.state.camera_x = 0
    args.state.camera_y = 0
    bodies = [[0, 0, 400, 300, 255, :rock, 0, 1.0],
              [400, 0, 200, 120, 110, :sand, 0, 1.0]]

    drift = blends(game.material_blends(bodies))

    assert.false! drift.empty?
    drift.each do |piece|
      assert.true! piece[:x] + piece[:w] <= 401
      assert.true! piece[:flip_horizontally]
    end
  end

  def test_sand_beside_sand_is_just_a_beach(args, assert)
    game = build_game(args)
    args.state.camera_x = 0
    args.state.camera_y = 0
    bodies = [[0, 0, 200, 120, 110, :sand, 0, 1.0], [200, 0, 200, 136, 110, :sand, 0, 1.0]]

    assert.equal! game.material_blends(bodies), []
  end

  # A slope is a staircase of one-column slabs. They share the drift where it
  # has the same height on all of them, or it would be a sprite a column.
  def test_a_staircase_of_rock_shares_one_drift(args, assert)
    game = build_game(args)
    args.state.camera_x = 0
    args.state.camera_y = 0
    bodies = [[0, 0, 200, 120, 110, :sand, 0, 1.0]]
    12.times { |i| bodies << [200 + i * 8, 0, 9, 200 + i * 16, 255, :rock, 0, 1.0] }

    drift = blends(game.material_blends(bodies))

    assert.true! drift.length <= 2, "#{drift.length} sprites for one drift"
  end
end
