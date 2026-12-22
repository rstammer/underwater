# The ground is painted once for a segment and kept (Terrain, TerrainSheet).
# What a frame does with it is ask which pieces a camera sees — and that is
# what has to be right every frame: nothing in view left out, nothing out of
# view handed over, and the light on it the light of this moment.
require "tests/test_helper.rb"

class TerrainSheetTests
  WHITE = [200.0, 100.0, 50.0, false].freeze
  LIT_BY_THE_VIEW = [200.0, 100.0, 50.0, true].freeze

  def sheet_of(*pieces)
    TerrainSheet.new(pieces)
  end

  def block(x, y, ink = WHITE)
    Terrain.solid(x, y, 40, 20, ink)
  end

  # --- which pieces, and where ---------------------------------------------------

  def test_a_piece_is_put_where_the_camera_has_it(args, assert)
    sheet = sheet_of(block(5000, 3000))

    sprite = sheet.visible(-4900, 2900)[0]

    assert.equal! [sprite[:x], sprite[:y]], [100, 100]
    assert.equal! [sprite[:w], sprite[:h]], [40, 20]
  end

  def test_the_same_piece_follows_the_camera(args, assert)
    sheet = sheet_of(block(5000, 3000))
    first = sheet.visible(-4900, 2900)[0]

    second = sheet.visible(-4800, 2950)[0]

    assert.true! first.equal?(second), "no new sprite for a new frame"
    assert.equal! [second[:x], second[:y]], [200, 50]
  end

  def test_what_is_off_the_screen_is_left_out(args, assert)
    on = block(100, 100)
    sheet = sheet_of(block(-200, 100), on, block(SCREEN_WIDTH + 10, 100),
                     block(100, -50), block(100, SCREEN_HEIGHT + 5))

    assert.equal! sheet.visible(0, 0), [on[TerrainSheet::SPRITE]]
  end

  def test_a_piece_half_on_the_screen_is_still_drawn(args, assert)
    sheet = sheet_of(block(-20, 100), block(SCREEN_WIDTH - 5, 100), block(100, -10), block(100, SCREEN_HEIGHT - 5))

    assert.equal! sheet.visible(0, 0).length, 4
  end

  # Exactly at the edge is the line between the two: a piece that only touches
  # the screen from outside has no pixel on it, one pixel further in it has.
  def test_a_piece_that_only_touches_the_edge_is_out(args, assert)
    touching = sheet_of(block(-40, 100), block(SCREEN_WIDTH, 100), block(100, -20), block(100, SCREEN_HEIGHT))
    a_pixel_in = sheet_of(block(-39, 100), block(SCREEN_WIDTH - 1, 100), block(100, -19), block(100, SCREEN_HEIGHT - 1))

    assert.equal! touching.visible(0, 0), []
    assert.equal! a_pixel_in.visible(0, 0).length, 4
  end

  def test_the_order_they_were_painted_in_is_kept(args, assert)
    under = block(100, 100)
    over = block(110, 105)

    seen = sheet_of(under, over).visible(0, 0)

    assert.equal! seen, [under[TerrainSheet::SPRITE], over[TerrainSheet::SPRITE]]
  end

  def test_a_box_keeps_only_what_reaches_into_it(args, assert)
    inside = block(400, 300)
    sheet = sheet_of(block(100, 300), inside, block(900, 300), block(400, 50), block(400, 600))

    assert.equal! sheet.visible(0, 0, [300, 700, 200, 500]), [inside[TerrainSheet::SPRITE]]
  end

  # --- the light on them ------------------------------------------------------------

  def colour(sprite)
    [sprite[:r], sprite[:g], sprite[:b]]
  end

  def test_in_daylight_a_piece_has_its_own_colour(args, assert)
    assert.equal! colour(sheet_of(block(100, 100)).visible(0, 0)[0]), [200, 100, 50]
  end

  def test_the_hour_tints_every_piece(args, assert)
    sheet = sheet_of(block(100, 100), block(200, 100, LIT_BY_THE_VIEW))

    seen = sheet.visible(0, 0, nil, 1.0, [0.5, 1.0, 0.1])

    assert.equal! colour(seen[0]), [100, 100, 5]
    assert.equal! colour(seen[1]), [100, 100, 5]
  end

  def test_the_glow_only_reaches_rock_that_is_lit_by_the_view(args, assert)
    sheet = sheet_of(block(100, 100), block(200, 100, LIT_BY_THE_VIEW))

    seen = sheet.visible(0, 0, nil, 0.5)

    assert.equal! colour(seen[0]), [200, 100, 50], "its own light, whatever the view"
    assert.equal! colour(seen[1]), [100, 50, 25], "half of it where the view is dim"
  end

  def test_the_light_changes_when_it_changes(args, assert)
    sheet = sheet_of(block(100, 100, LIT_BY_THE_VIEW))
    sheet.visible(0, 0, nil, 1.0)

    assert.equal! colour(sheet.visible(0, 0, nil, 0.25)[0]), [50, 25, 12]
    assert.equal! colour(sheet.visible(0, 0, nil, 1.0)[0]), [200, 100, 50], "and back"
  end

  # Working the colour out is the dear part, and the light is the same for
  # minutes on end: a piece keeps the colour it was given until the light moves.
  # (Seen here by painting one over by hand, which nothing then undoes.)
  def test_a_piece_is_coloured_once_for_a_light(args, assert)
    sheet = sheet_of(block(100, 100))
    sprite = sheet.visible(0, 0, nil, 1.0, [0.5, 0.5, 0.5])[0]
    sprite[:r] = 1

    sheet.visible(-8, 0, nil, 1.0, [0.5, 0.5, 0.5])
    assert.equal! sprite[:r], 1, "left alone while the light is the same"

    sheet.visible(-8, 0, nil, 1.0, [0.6, 0.5, 0.5])
    assert.equal! sprite[:r], 120, "and done again when it is not"
  end

  # A piece that was off screen while the light changed has to catch up when it
  # comes into view: recolouring is put off until then.
  def test_a_piece_that_was_out_of_view_comes_back_in_the_new_light(args, assert)
    sheet = sheet_of(block(100, 100), block(5000, 100))
    sheet.visible(0, 0)

    far = sheet.visible(-4900, 0, nil, 1.0, [0.5, 0.5, 0.5])

    assert.equal! far.length, 1
    assert.equal! colour(far[0]), [100, 50, 25]
  end

  def test_a_face_has_no_colour_to_change(args, assert)
    face = TerrainSheet.piece({ w: 40, h: 20, path: "sprites/scenery/face.png", a: 90 }, 100, 100)

    sprite = sheet_of(face).visible(0, 0, nil, 0.3, [0.2, 0.2, 0.2])[0]

    assert.equal! sprite[:r], nil
    assert.equal! sprite[:a], 90
  end

  # --- kept, for a segment -----------------------------------------------------------

  def diving_under_an_island(args)
    game = Game.new
    game.args = args
    game.initialize_game(0)
    args.state.game_scene = "area1"
    sector = args.state.island_sectors.first
    args.state.diver_global_x = IslandWorld.centre_x(sector)
    args.state.depth_y = WATERLINE_Y - 400
    game.center_camera
    game.current_world
    [game, game.world_at(sector)]
  end

  def test_the_ground_of_a_segment_is_painted_once(args, assert)
    game, world = diving_under_an_island(args)
    dx = game.chunk_offset_x(world.index)
    first = game.world_roof(world, dx)
    assert.false! first.empty?, "there is rock here to draw"

    args.state.camera_x += 16
    again = game.world_roof(world, game.chunk_offset_x(world.index))

    assert.true! again.any? { |sprite| first.any? { |before| before.equal?(sprite) } },
                 "the same pieces, moved — not a new set"
    assert.true! world.kept([:roof, nil]) { raise "the rock was not kept" }.is_a?(TerrainSheet)
  end

  # From the air the sea hides the rock under it, so that is a different
  # painting of the same segment — and going under must not show the cut one.
  def test_from_the_air_and_from_under_are_two_paintings(args, assert)
    game, world = diving_under_an_island(args)
    under = world.kept([:roof, nil]) { Terrain.roof(world, game.east_sea(world), nil) }
    above = world.kept([:roof, WATERLINE_Y]) { Terrain.roof(world, game.east_sea(world), WATERLINE_Y) }

    assert.false! under.equal?(above)
    assert.true! above.length < under.length, "less of it shows from above (#{above.length} of #{under.length})"
  end
end
