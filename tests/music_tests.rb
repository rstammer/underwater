# The surface and the deep loop play side by side and the diver's depth
# blends one into the other.
require "tests/test_helper.rb"

class MusicTests
  def build_game(args)
    game = Game.new
    game.args = args
    game.initialize_game(0)
    game
  end

  def test_near_the_surface_it_is_all_surface(args, assert)
    assert.equal! Music.depth_mix(0), 0.0, "at the waterline"
    assert.equal! Music.depth_mix(Music::SHALLOW_METRES), 0.0, "and just under it"
  end

  def test_far_down_it_is_all_deep(args, assert)
    assert.equal! Music.depth_mix(Music::DEEP_METRES), 1.0, "at the deep mark"
    assert.equal! Music.depth_mix(150), 1.0, "and well below it"
  end

  def test_the_blend_only_grows_on_the_way_down(args, assert)
    mixes = (0..40).map { |m| Music.depth_mix(m) }

    assert.true! mixes.each_cons(2).all? { |a, b| b >= a }, "never shallower going deeper"
  end

  def test_halfway_down_neither_loop_dips(args, assert)
    gains = Music.gains(0.5)
    power = gains[:surface]**2 + gains[:deep]**2

    assert.true! (power - Music::VOLUME**2).abs < 0.0001, "equal power across the blend"
  end

  def test_both_loops_start_together_on_the_first_tick(args, assert)
    game = build_game(args)
    game.update_music

    assert.equal! args.audio[:music_surface][:input], Music::SURFACE, "surface loop"
    assert.equal! args.audio[:music_deep][:input], Music::DEEP, "deep loop"
    assert.true! args.audio[:music_surface][:looping] && args.audio[:music_deep][:looping], "both loop"
  end

  def test_diving_deep_fades_toward_the_deep_loop(args, assert)
    game = build_game(args)
    args.state.game_scene = "area1"
    args.state.depth_y = WATERLINE_Y - 60 * PIXELS_PER_METRE
    600.times { game.update_music }

    assert.true! args.audio[:music_deep][:gain] > 0.55, "the deep loop is up"
    assert.true! args.audio[:music_surface][:gain] < 0.05, "the surface loop is gone"
  end

  def test_gains_fade_rather_than_jump(args, assert)
    game = build_game(args)
    args.state.game_scene = "area1"
    game.update_music
    args.state.depth_y = WATERLINE_Y - 60 * PIXELS_PER_METRE
    game.update_music

    assert.true! args.audio[:music_deep][:gain] < 0.05, "one tick later it has barely moved"
  end

  # Two streams decoded all the time is what the browser cannot afford. The one
  # that cannot be heard rests, and picks up where the other is when it is needed.
  def test_the_loop_nobody_hears_rests(args, assert)
    game = build_game(args)
    args.state.game_scene = "area1"
    game.update_music
    assert.true! args.audio[:music_deep][:paused], "at the surface the deep loop is not running"
    assert.false! args.audio[:music_surface][:paused], "and the surface loop is"

    args.state.depth_y = WATERLINE_Y - 60 * PIXELS_PER_METRE
    600.times { game.update_music }
    assert.true! args.audio[:music_surface][:paused], "far down it is the other way round"
    assert.false! args.audio[:music_deep][:paused]
  end

  def test_a_loop_wakes_in_step_with_the_one_playing(args, assert)
    game = build_game(args)
    args.state.game_scene = "area1"
    game.update_music
    args.audio[:music_surface][:playtime] = 41.5

    args.state.depth_y = WATERLINE_Y - 60 * PIXELS_PER_METRE
    game.update_music

    assert.false! args.audio[:music_deep][:paused], "needed again"
    assert.equal! args.audio[:music_deep][:playtime], 41.5, "and at the same place in the bar"
  end

  # --- the pause menu ----------------------------------------------------------

  def test_pausing_the_game_stops_the_music(args, assert)
    game = build_game(args)
    args.state.game_scene = "area1"
    game.update_music

    args.state.game_scene = "pause"
    game.update_music

    assert.true! args.audio[:music_surface][:paused], "the surface loop stops"
    assert.true! args.audio[:music_deep][:paused], "and so does the deep one"
  end

  def test_carrying_on_picks_the_music_up_where_it_stopped(args, assert)
    game = build_game(args)
    args.state.game_scene = "area1"
    game.update_music
    loud = args.audio[:music_surface][:gain]

    args.state.game_scene = "pause"
    5.times { game.update_music }
    assert.equal! args.audio[:music_surface][:gain], loud, "it is held, not faded away behind the menu"

    args.state.game_scene = "area1"
    game.update_music
    assert.false! args.audio[:music_surface][:paused], "the loop that was playing plays again"
    assert.true! args.audio[:music_deep][:paused], "and the one that was resting goes on resting"
  end

  # Half way down both loops are sounding; both have to come back.
  def test_both_loops_come_back_if_both_were_playing(args, assert)
    game = build_game(args)
    args.state.game_scene = "area1"
    args.state.depth_y = WATERLINE_Y - 15 * PIXELS_PER_METRE
    200.times { game.update_music }
    assert.false! args.audio[:music_deep][:paused], "both are sounding at fifteen metres"

    args.state.game_scene = "pause"
    game.update_music
    args.state.game_scene = "area1"
    game.update_music

    assert.false! args.audio[:music_surface][:paused]
    assert.false! args.audio[:music_deep][:paused]
  end

  # The boat's screens are not a pause: the music belongs to them.
  def test_the_boat_screen_keeps_its_music(args, assert)
    game = build_game(args)
    args.state.game_scene = "home_menu"
    game.update_music

    assert.false! args.audio[:music_surface][:paused]
  end
end
