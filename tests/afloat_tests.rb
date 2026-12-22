# Floating at the surface. The sea seen from the air is a mirror, so what is
# under it cannot be seen — and that goes for his own legs.
require "tests/test_helper.rb"

class AfloatTests
  def build_game(args)
    game = Game.new
    game.args = args
    game.initialize_game(0)
    args.state.game_scene = "area1"
    game
  end

  def afloat(args)
    game = build_game(args)
    args.state.on_land = false
    args.state.airborne = false
    args.state.depth_y = WATERLINE_Y - SURFACE_FLOAT_DEPTH
    game.center_camera
    args.state.player_y = args.state.depth_y - args.state.camera_y
    game
  end

  def body(game)
    game.diver_sprites.find { |sprite| sprite[:path] == Diver::PATH || sprite[:path] == Diver::LAND_PATH }
  end

  def test_afloat_nothing_of_him_shows_below_the_waterline(args, assert)
    game = afloat(args)
    waterline = WATERLINE_Y - args.state.camera_y

    sprite = body(game)

    assert.true! sprite[:y] >= waterline - 1, "his picture starts at the water (#{sprite[:y]} against #{waterline})"
    assert.true! sprite[:source_h] < Diver::HEIGHT, "and only the top of it is drawn"
    assert.true! sprite[:h] >= 14, "head and shoulders, not a dot (#{sprite[:h]} px)"
  end

  def test_what_is_drawn_is_the_top_of_the_picture(args, assert)
    game = afloat(args)
    whole = args.state.diver.to_h

    sprite = body(game)

    assert.equal! sprite[:source_y] + sprite[:source_h], whole[:source_y] + whole[:source_h]
    assert.equal! sprite[:h], sprite[:source_h] * 2, "at the scale he is always drawn at"
  end

  def test_the_water_closes_round_him(args, assert)
    game = afloat(args)

    rings = game.diver_sprites.select { |sprite| sprite[:path] == :solid }

    assert.equal! rings.length, 2, "a ripple either side"
  end

  def test_under_water_he_is_drawn_whole(args, assert)
    game = build_game(args)
    args.state.depth_y = WATERLINE_Y - 30 * PIXELS_PER_METRE
    game.center_camera

    sprites = game.diver_sprites

    assert.equal! sprites.length, 1
    assert.equal! sprites[0][:source_h], Diver::HEIGHT
  end

  def test_on_land_he_is_drawn_whole(args, assert)
    game = afloat(args)
    args.state.on_land = true

    sprites = game.diver_sprites

    assert.equal! sprites.length, 1
    assert.equal! sprites[0][:source_h], Diver::HEIGHT
  end

  # Going under, he sinks out of sight rather than vanishing at once.
  def test_he_sinks_out_of_sight_as_he_dives(args, assert)
    game = afloat(args)
    resting = body(game)[:h]

    args.state.depth_y -= 8
    args.state.player_y = args.state.depth_y - args.state.camera_y
    sinking = body(game)

    assert.true! sinking.nil? || sinking[:h] < resting, "less of him shows on the way down"
  end
end
