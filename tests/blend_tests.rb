# Where one kind of ground meets another. A sea floor used to change colour on
# a ruled vertical line at the edge of its segment, and a beach ended against
# its rock the same way. The one is now dithered into the other.
require "tests/test_helper.rb"

class BlendTests
  def build_game(args)
    game = Game.new
    game.args = args
    game.initialize_game(0)
    args.state.game_scene = "area1"
    game
  end

  BLEND = "sprites/scenery/blend.png"

  # Pieces of painted ground as the sprites they are, where they lie in the world.
  def laid(pieces)
    TerrainSheet.new(pieces).visible(0, 0, [-100_000, 100_000, -100_000, 100_000])
  end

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

    assert.equal! laid(Terrain.blend(1000, 1, 400, 0, 100, 200, [1, 2, 3])), [], "west of a ramp that runs east"
    assert.equal! laid(Terrain.blend(1000, 1, 1000 + Terrain::BLEND_W, 0, 100, 200, [1, 2, 3])), [], "past its end"
    assert.equal! laid(Terrain.blend(1000, -1, 1000, 0, 100, 200, [1, 2, 3])), [], "east of a ramp that runs west"
  end

  # Solid where the other ground is, thinning away from it: column 0 of the
  # picture is the solid end, whichever way the ramp runs.
  def test_the_solid_end_is_at_the_other_ground(args, assert)
    game = build_game(args)
    args.state.camera_x = 0
    args.state.camera_y = 0

    east = laid(Terrain.blend(1000, 1, 1000, 0, 60, 200, [1, 2, 3]))
    assert.equal! east.length, 1
    assert.equal! east[0][:source_x], 0
    assert.equal! east[0][:x], 1000
    assert.false! east[0][:flip_horizontally] == true

    west = laid(Terrain.blend(1000, -1, 940, 0, 60, 200, [1, 2, 3]))
    assert.equal! west[0][:source_x], 0
    assert.equal! west[0][:x], 940
    assert.true! west[0][:flip_horizontally], "the same picture, turned round"
  end

  def test_a_strip_is_cut_down_to_the_zone(args, assert)
    game = build_game(args)
    args.state.camera_x = 0
    args.state.camera_y = 0

    strip = laid(Terrain.blend(1000, 1, 900, 0, 2000, 200, [1, 2, 3]))

    assert.equal! strip[0][:x], 1000
    assert.equal! strip.map { |piece| piece[:w] }.max, Terrain::BLEND_W
  end

  def test_two_strips_side_by_side_carry_the_ramp_on(args, assert)
    game = build_game(args)
    args.state.camera_x = 0
    args.state.camera_y = 0

    first = laid(Terrain.blend(1000, 1, 1000, 0, 40, 200, [1, 2, 3]))[0]
    second = laid(Terrain.blend(1000, 1, 1040, 0, 40, 200, [1, 2, 3]))[0]

    assert.equal! second[:source_x], first[:source_x] + first[:source_w]
  end

  def test_the_ramp_takes_the_colour_it_is_given(args, assert)
    game = build_game(args)
    args.state.camera_x = 0
    args.state.camera_y = 0

    piece = laid(Terrain.blend(1000, 1, 1000, 0, 40, 200, [10, 20, 30]))[0]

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
      assert.true! piece[:x] >= edge - Terrain::BLEND_W - 1, "the ramp stays in the last stretch of the sector"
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

    assert.equal! Colour.toward([100, 100, 100], [200, 0, 100], 0.0), [100, 100, 100]
    assert.equal! Colour.toward([100, 100, 100], [200, 0, 100], 1.0), [200, 0, 100]
    assert.equal! Colour.toward([100, 100, 100], [200, 0, 100], 0.5), [150, 50, 100]
  end

  # --- sand against rock --------------------------------------------------------

  # bodies as the roof collects them: [x, bottom, w, top, strength, material, shade, light]
  def test_sand_drifts_onto_the_rock_beside_it(args, assert)
    game = build_game(args)
    args.state.camera_x = 0
    args.state.camera_y = 0
    bodies = [[0, 0, 200, 120, 110, :sand, 0, 1.0],
              [200, 0, 400, 300, 255, :rock, 0, 1.0]]

    drift = blends(laid(Terrain.drifts(bodies)))

    assert.false! drift.empty?
    drift.each do |piece|
      assert.true! piece[:x] >= 200, "it lies on the rock, not on the sand"
      assert.true! piece[:x] + piece[:w] <= 200 + Terrain::BLEND_W
      assert.true! piece[:y] + piece[:h] <= 120, "and no higher than the sand is piled"
    end
  end

  def test_it_drifts_the_other_way_as_well(args, assert)
    game = build_game(args)
    args.state.camera_x = 0
    args.state.camera_y = 0
    bodies = [[0, 0, 400, 300, 255, :rock, 0, 1.0],
              [400, 0, 200, 120, 110, :sand, 0, 1.0]]

    drift = blends(laid(Terrain.drifts(bodies)))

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

    assert.equal! laid(Terrain.drifts(bodies)), []
  end

  # A slope is a staircase of one-column slabs. They share the drift where it
  # has the same height on all of them, or it would be a sprite a column.
  def test_a_staircase_of_rock_shares_one_drift(args, assert)
    game = build_game(args)
    args.state.camera_x = 0
    args.state.camera_y = 0
    bodies = [[0, 0, 200, 120, 110, :sand, 0, 1.0]]
    12.times { |i| bodies << [200 + i * 8, 0, 9, 200 + i * 16, 255, :rock, 0, 1.0] }

    drift = blends(laid(Terrain.drifts(bodies)))

    assert.true! drift.length <= 2, "#{drift.length} sprites for one drift"
  end

  # --- the water itself, across the line ------------------------------------------
  #
  # The ground ran into the next sea and the water did not: how far he could
  # see and what colour the dark was were read off the segment he was in, so
  # both switched on the line. They are a mixture now, of the sea he is in and
  # the one he is nearest, by how near he is.

  # Under water at the east end of a sector, `back` px short of the line.
  def dive_near_the_line(game, args, index, back)
    args.state.diver_global_x = (index + 1) * SCREEN_WIDTH - back
    args.state.depth_y = WorldGenerator.floor_y_at(args.state.diver_global_x) + 200
    game.center_camera
    game.current_world
  end

  def test_in_the_middle_of_a_sea_the_water_is_that_sea(args, assert)
    game = build_game(args)
    index = border_sector(game, args)
    dive_near_the_line(game, args, index, SCREEN_WIDTH / 2)

    here, _there, share = game.sea_mix

    assert.equal! share, 0.0
    assert.equal! here.name, game.current_world.biome.name
    assert.equal! game.sight_radius, game.fog_radius(game.current_world.biome)
  end

  def test_on_the_line_it_is_half_of_each(args, assert)
    game = build_game(args)
    index = border_sector(game, args)
    dive_near_the_line(game, args, index, 1)

    here, there, share = game.sea_mix

    assert.true! (share - 0.5).abs < 0.01, "half (#{share})"
    assert.false! here.name == there.name
  end

  def test_between_the_same_sea_there_is_nothing_to_mix(args, assert)
    game = build_game(args)
    index = same_sea_sector(game, args)
    dive_near_the_line(game, args, index, 1)

    assert.equal! game.sea_mix[2], 0.0
  end

  # The point of it: nothing jumps when he swims over the line.
  def test_sight_and_the_dark_do_not_jump_on_the_line(args, assert)
    game = build_game(args)
    index = border_sector(game, args)

    dive_near_the_line(game, args, index, 1)
    west_radius = game.sight_radius
    west_dark = game.sight_color
    west_water = game.sea_target
    depth = args.state.depth_y

    dive_near_the_line(game, args, index, -1) # one px into the next sea
    args.state.depth_y = depth

    assert.true! (game.sight_radius - west_radius).abs <= 2,
                 "he sees #{west_radius} px on one side and #{game.sight_radius} on the other"
    game.sight_color.each_with_index do |c, i|
      assert.true! (c - west_dark[i]).abs <= 3, "the dark changes colour on the line (#{west_dark.inspect} to #{game.sight_color.inspect})"
    end
    game.sea_target.flatten.each_with_index do |c, i|
      assert.true! (c - west_water.flatten[i]).abs <= 3, "the water changes colour on the line"
    end
  end

  def test_but_the_two_seas_are_not_the_same_a_band_apart(args, assert)
    game = build_game(args)
    index = border_sector(game, args)

    dive_near_the_line(game, args, index, Game::SEA_BAND)
    west = game.sea_target
    dive_near_the_line(game, args, index, -Game::SEA_BAND)

    assert.false! game.sea_target == west, "it is still a passage from one sea into another"
  end

  # What he is shown and what is skipped behind the dark must agree, or rock
  # goes missing at the edge of what he can see.
  def test_the_window_in_the_dark_is_cut_for_the_mixed_sight(args, assert)
    game = build_game(args)
    index = border_sector(game, args)
    dive_near_the_line(game, args, index, 1)

    window = game.fog_window
    radius = game.sight_radius

    reach = radius + game.fog_pad(radius) + FogOfWar::CELL
    assert.true! (window[1] - args.state.player_x - reach).abs < 0.01,
                 "the window reaches #{(window[1] - args.state.player_x).round} px, his sight #{reach.round}"
  end

  # --- and a reason to be seen for it ----------------------------------------------
  #
  # "It got darker there" wants a "because of that". Where two different seas
  # meet, drift hangs in the water along the line: a curtain of specks rising
  # where the two bodies of water rub against each other.

  CURTAIN = "sprites/scenery/curtain.png"

  def test_the_curtain_is_on_disk(args, assert)
    assert.false! args.gtk.stat_file(CURTAIN).nil?, "run tools/make_scenery_sprites.rb"
  end

  def test_drift_hangs_on_the_line_between_two_seas(args, assert)
    game = build_game(args)
    index = border_sector(game, args)
    dive_near_the_line(game, args, index, 100)

    curtain = game.sea_curtain
    line = (index + 1) * SCREEN_WIDTH - args.state.camera_x

    assert.false! curtain.empty?, "there is something to see at the line"
    assert.true! curtain.length <= 3, "and it is a couple of sprites, not a cloud of them (#{curtain.length})"
    curtain.each do |piece|
      assert.equal! piece[:path], CURTAIN
      assert.true! (piece[:x] + piece[:w] / 2.0 - line).abs < 1, "it stands on the line"
    end
    assert.true! curtain.map { |p| p[:y] }.min <= 0, "from the bottom of the screen"
    assert.true! curtain.map { |p| p[:y] + p[:h] }.max >= SCREEN_HEIGHT, "to the top of it"
  end

  def test_the_same_sea_has_no_curtain_in_it(args, assert)
    game = build_game(args)
    index = same_sea_sector(game, args)
    dive_near_the_line(game, args, index, 100)

    assert.equal! game.sea_curtain, []
  end

  def test_no_curtain_where_the_line_is_off_the_screen(args, assert)
    game = build_game(args)
    index = border_sector(game, args)
    # As far from both ends of the sector as it gets — unless the line at the
    # other end is a border too, which is its own curtain and none of this
    # test's business.
    dive_near_the_line(game, args, index, 100)
    args.state.camera_x += 2 * SCREEN_WIDTH

    lines = game.sea_curtain.map { |p| p[:x] + p[:w] / 2.0 }
    lines.each { |x| assert.true! x > -Game::CURTAIN_W && x < SCREEN_WIDTH + Game::CURTAIN_W, "one is drawn off screen at #{x.round}" }
    assert.true! true
  end

  def test_the_drift_rises(args, assert)
    game = build_game(args)
    index = border_sector(game, args)
    dive_near_the_line(game, args, index, 100)

    now = game.sea_curtain(0).map { |p| p[:y] }.min
    later = game.sea_curtain(20).map { |p| p[:y] }.min

    assert.false! now == later, "it moves"
  end

  def test_the_drift_is_drawn_with_the_far_water(args, assert)
    game = build_game(args)
    index = border_sector(game, args)
    dive_near_the_line(game, args, index, 100)

    behind = game.sea_depth.flatten.compact.select { |p| p[:path] == CURTAIN }

    assert.false! behind.empty?, "behind the floor and the rock, where the ridges are"
  end
end
