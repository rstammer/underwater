# The photo mode. F opens it; from then on he hangs still in the water and the
# stick moves the frame instead of the man. Holding F closes the frame, letting
# go is the picture, and the mode stays open for the next one until ESC.
require "tests/test_helper.rb"

class PhotoModeTests
  def build_game(args)
    game = Game.new
    game.args = args
    game
  end

  # One fish, by default right where the frame opens.
  def with_a_fish(args, dx: Game::FRAME_AHEAD, dy: 0)
    game = build_game(args)
    game.initialize_game(0)
    args.state.game_scene = "area1"
    args.state.diver_global_x = 600
    args.state.depth_y = -400
    args.state.direction = :right
    game.current_world
    game.center_camera # which settles him between rock and surface first
    args.state.fish = [Creature.new(args, 0, species: Species["burgunder"],
                                    x: 600 + dx, y: args.state.depth_y + dy, size: 2)]
    args.state.crawlers = []
    args.state.jellies = []
    args.state.corals = []
    game
  end

  def press(game, args, ticks = 1)
    args.inputs.keyboard.key_held.f = true
    ticks.times { game.update_camera }
  end

  def let_go(game, args)
    args.inputs.keyboard.key_held.f = false
    game.update_camera
  end

  def tap(game, args)
    press(game, args)
    let_go(game, args)
  end

  def steer(game, args, way, ticks)
    args.state.touch_intents = { way => true }
    ticks.times do
      game.basic_movements_per_tick
      game.update_camera
    end
    args.state.touch_intents = {}
  end

  # Hands off the stick until the frame has come to rest.
  def settle(game, args)
    args.state.touch_intents = {}
    120.times { game.update_camera }
  end

  def frame_middle(game)
    rect = game.frame_rect
    [rect[:x] + rect[:w] / 2, rect[:y] + rect[:h] / 2]
  end

  # How long to hold for a fish this size to fill the frame without being cut.
  def ticks_to(width, from: Game::FRAME_OPEN)
    ((from - width) / Game::FRAME_CLOSE).round
  end

  # --- getting in and out -------------------------------------------------------

  def test_a_tap_opens_the_mode_and_takes_no_picture(args, assert)
    game = with_a_fish(args)
    film = args.state.film_left

    tap(game, args)

    assert.true! game.framing?, "the frame is up"
    assert.equal! args.state.frame_w, Game::FRAME_OPEN, "open, and not closing"
    assert.true! Game::FRAME_OPEN < Game::FRAME_WIDE, "and it does not open at its very widest"
    assert.equal! args.state.film_left, film, "opening the camera is not a photograph"
    assert.equal! args.state.film_roll.length, 0
  end

  def test_holding_the_opening_press_does_not_close_the_frame(args, assert)
    game = with_a_fish(args)

    press(game, args, 40)

    assert.equal! args.state.frame_w, Game::FRAME_OPEN, "the press that opens it only opens it"
  end

  def test_escape_closes_the_mode(args, assert)
    game = with_a_fish(args)
    tap(game, args)

    args.inputs.keyboard.key_down.escape = true
    game.update_escape

    assert.false! game.framing?
    assert.equal! args.state.game_scene, "area1", "and it does not open the pause menu"
  end

  # --- he holds still, the frame moves --------------------------------------------

  def test_the_stick_moves_the_frame_and_not_the_diver(args, assert)
    game = with_a_fish(args)
    tap(game, args)
    before = game.frame_rect
    x = args.state.diver_global_x
    y = args.state.depth_y

    steer(game, args, :right, 20)

    assert.equal! args.state.diver_global_x, x, "he stays where he is"
    assert.equal! args.state.depth_y, y
    assert.true! game.frame_rect[:x] > before[:x], "and the frame went right"
  end

  def test_he_does_not_sink_while_he_composes(args, assert)
    game = with_a_fish(args)
    tap(game, args)
    y = args.state.depth_y

    60.times { game.basic_movements_per_tick }

    assert.equal! args.state.depth_y, y, "hanging still is the whole point of the mode"
  end

  def test_the_frame_can_be_aimed_at_a_fish_below_him(args, assert)
    game = with_a_fish(args, dx: Game::FRAME_AHEAD, dy: -180)
    tap(game, args)
    press(game, args, ticks_to(140))
    assert.equal! game.frame_report, nil, "closed onto the water in front of him, it is not in it"
    game.cancel_framing
    args.inputs.keyboard.key_held.f = false
    game.update_camera

    tap(game, args)
    fish_y = args.state.depth_y - 180 + 16
    steer(game, args, :down, 1) until frame_middle(game)[1] <= fish_y + 14
    settle(game, args)
    press(game, args, ticks_to(140))

    report = game.frame_report
    assert.true! !!report && report[:whole], "moved down onto it, and all of it is in"
  end

  def test_he_turns_to_face_what_he_is_framing(args, assert)
    game = with_a_fish(args)
    tap(game, args)

    steer(game, args, :left, 60)

    assert.equal! args.state.direction, :left
  end

  def test_the_frame_stays_on_the_screen(args, assert)
    game = with_a_fish(args)
    tap(game, args)

    steer(game, args, :right, 600)
    steer(game, args, :up, 600)

    rect = game.frame_rect
    centre_x = rect[:x] + rect[:w] / 2 - args.state.camera_x
    centre_y = rect[:y] + rect[:h] / 2 - args.state.camera_y
    assert.true! centre_x <= SCREEN_WIDTH, "its middle is still in view across (#{centre_x})"
    assert.true! centre_y <= SCREEN_HEIGHT, "and up (#{centre_y})"
  end

  # --- the picture ----------------------------------------------------------------

  def test_holding_closes_the_frame_and_letting_go_is_the_picture(args, assert)
    game = with_a_fish(args)
    tap(game, args)

    press(game, args, ticks_to(140))
    assert.true! args.state.frame_w < Game::FRAME_OPEN, "it closes while he holds"
    assert.equal! args.state.film_roll.length, 0, "and nothing is spent yet"
    let_go(game, args)

    assert.equal! args.state.film_roll.length, 1
    assert.equal! args.state.film_roll[0][:quality], :perfekt
  end

  def test_the_mode_stays_open_for_the_next_picture(args, assert)
    game = with_a_fish(args)
    tap(game, args)
    press(game, args, ticks_to(140))
    let_go(game, args)

    assert.true! game.framing?, "still composing"
    assert.equal! args.state.frame_w, Game::FRAME_OPEN, "with the frame open again"
  end

  def test_the_frame_stays_where_he_aimed_it_after_a_picture(args, assert)
    game = with_a_fish(args, dx: 0, dy: -220)
    tap(game, args)
    steer(game, args, :down, 30)
    settle(game, args)
    aimed = frame_middle(game)

    press(game, args, 20)
    let_go(game, args)

    assert.equal! frame_middle(game), aimed
  end

  # A fish he already has is still a fish he can photograph: the shutter always
  # works and always costs a frame. It used to throw such a shot away without a
  # word, which from the outside was a key that did not register.
  def test_a_fish_he_already_has_can_be_photographed_again(args, assert)
    game = with_a_fish(args)
    args.state.album["burgunder"] = :perfekt
    tap(game, args)
    film = args.state.film_left

    press(game, args, ticks_to(140))
    let_go(game, args)
    press(game, args, ticks_to(140))
    let_go(game, args)

    assert.equal! args.state.film_left, film - 2, "two pictures, two frames"
    assert.true! !!args.state.shot_note, "and he is told what he got"
  end

  def test_sprinting_keys_do_not_blur_a_picture_taken_standing_still(args, assert)
    game = with_a_fish(args)
    tap(game, args)
    args.inputs.keyboard.key_held.space = true
    args.state.touch_intents = { right: true }
    game.update_sprint
    args.state.touch_intents = {}

    assert.false! args.state.sprinting, "he is not swimming, so he is not sprinting"
  end

  def test_the_mode_closes_at_the_boat(args, assert)
    game = with_a_fish(args)
    tap(game, args)

    game.spawn_at_surface
    game.update_camera

    assert.false! game.framing?
  end

  # --- the frame has weight ---------------------------------------------------------

  def test_the_frame_takes_a_moment_to_get_going(args, assert)
    game = with_a_fish(args)
    tap(game, args)
    before = frame_middle(game)[0]

    steer(game, args, :right, 1)

    moved = frame_middle(game)[0] - before
    assert.true! moved > 0 && moved < Game::FRAME_AIM / 2.0, "a nudge, not a jump (#{moved})"
  end

  def test_it_never_runs_faster_than_full_tilt(args, assert)
    game = with_a_fish(args)
    tap(game, args)
    steer(game, args, :left, 40)
    before = frame_middle(game)[0]

    steer(game, args, :left, 1)

    assert.true! (before - frame_middle(game)[0]) <= Game::FRAME_AIM + 0.001
  end

  def test_it_glides_on_a_little_and_then_stands_still(args, assert)
    game = with_a_fish(args)
    tap(game, args)
    steer(game, args, :right, 40)
    let_go_at = frame_middle(game)[0]

    game.update_camera
    assert.true! frame_middle(game)[0] > let_go_at, "it does not stop dead"

    settle(game, args)
    rested = frame_middle(game)[0]
    game.update_camera
    assert.equal! frame_middle(game)[0], rested, "but it does stop"
    assert.true! rested - let_go_at < 60, "and not a long way on (#{(rested - let_go_at).round})"
  end

  # --- how wide --------------------------------------------------------------------

  def test_the_sprint_key_opens_the_frame_out_to_its_widest(args, assert)
    game = with_a_fish(args)
    tap(game, args)

    args.inputs.keyboard.key_held.space = true
    game.update_camera
    assert.true! args.state.frame_w > Game::FRAME_OPEN, "wider at once"

    200.times { game.update_camera }
    args.inputs.keyboard.key_held.space = false
    assert.equal! args.state.frame_w, Game::FRAME_WIDE, "and no wider than that"
  end

  def test_a_whale_fits_the_frame_at_its_widest(args, assert)
    whale = Species["blauwal"].frame_w * Game::WHALE_SCALE

    assert.true! Game::FRAME_WIDE > whale, "#{whale} px of whale into #{Game::FRAME_WIDE}"
  end

  # --- no room for another picture ----------------------------------------------------

  def test_with_no_room_left_the_camera_stays_down_and_says_no(args, assert)
    game = with_a_fish(args)
    args.state.film_left = 0
    args.outputs.sounds.clear

    tap(game, args)

    assert.false! game.framing?, "there is nothing he could do in there"
    assert.true! args.outputs.sounds.flatten.include?(Game::NO_SOUND), "a sound"
    assert.true! game.photo_message[:text].include?("Speicher voll"), "and the reason"
  end

  def test_the_no_goes_away_again(args, assert)
    game = with_a_fish(args)
    args.state.film_left = 0
    tap(game, args)

    args.state.camera_refused_at -= Game::REFUSE_TICKS + 1

    assert.false! game.camera_refused?
  end

  def test_the_last_picture_puts_the_camera_down(args, assert)
    game = with_a_fish(args)
    args.state.film_left = 1
    tap(game, args)

    press(game, args, ticks_to(140))
    let_go(game, args)

    assert.equal! args.state.film_left, 0
    assert.false! game.framing?, "no room for another, so the mode is over"
  end

  # --- beside the boat --------------------------------------------------------------

  def beside_the_boat_with_pictures(args)
    game = with_a_fish(args)
    tap(game, args)
    press(game, args, ticks_to(140))
    let_go(game, args)
    game.spawn_at_surface
    game
  end

  def test_staying_beside_the_boat_unloads_the_camera(args, assert)
    game = beside_the_boat_with_pictures(args)

    (Game::BOAT_UNLOAD_TICKS - 1).times { game.update_camera }
    assert.equal! args.state.film_roll.length, 1, "not the moment he arrives"

    game.update_camera
    assert.equal! args.state.film_roll.length, 0, "but after a breath beside her"
    assert.equal! args.state.film_left, game.film_capacity, "and there is room again"
    assert.equal! args.state.photos.length, 1
  end

  def test_an_empty_camera_beside_the_boat_does_nothing(args, assert)
    game = with_a_fish(args)
    game.spawn_at_surface

    (Game::BOAT_UNLOAD_TICKS * 2).times { game.update_camera }

    assert.equal! args.state.game_scene, "area1"
  end

  def test_a_camera_full_of_empty_water_is_unloaded_too(args, assert)
    game = with_a_fish(args)
    args.state.film_left = game.film_capacity - 3 # three pictures of nothing
    game.spawn_at_surface

    Game::BOAT_UNLOAD_TICKS.times { game.update_camera }

    assert.equal! args.state.film_left, game.film_capacity
    assert.equal! args.state.game_scene, "area1", "and there is nothing to show for it"
  end

  # --- the sea outside the frame steps back -------------------------------------------

  def veil_area(game)
    game.viewfinder_veil.reduce(0) { |sum, band| sum + band[:w] * band[:h] }
  end

  def frame_on_screen(game, args)
    rect = game.frame_rect
    { x: rect[:x] - args.state.camera_x, y: rect[:y] - args.state.camera_y, w: rect[:w], h: rect[:h] }
  end

  def test_the_veil_covers_the_screen_and_leaves_the_frame_clear(args, assert)
    game = with_a_fish(args)
    tap(game, args)
    frame = frame_on_screen(game, args)

    game.viewfinder_veil.each do |band|
      apart = band[:x] + band[:w] <= frame[:x] || band[:x] >= frame[:x] + frame[:w] ||
              band[:y] + band[:h] <= frame[:y] || band[:y] >= frame[:y] + frame[:h]
      assert.true! apart, "a band lies over the picture: #{band}"
    end
    screen = args.grid.w * args.grid.h
    assert.true! (veil_area(game) + frame[:w] * frame[:h] - screen).abs < 1, "and nothing else is left bright"
  end

  def test_the_veil_stays_on_the_screen_when_the_frame_is_at_the_edge(args, assert)
    game = with_a_fish(args)
    tap(game, args)
    steer(game, args, :right, 400)
    steer(game, args, :up, 400)

    game.viewfinder_veil.each do |band|
      assert.true! band[:x] >= 0 && band[:x] + band[:w] <= args.grid.w, "across: #{band}"
      assert.true! band[:y] >= 0 && band[:y] + band[:h] <= args.grid.h, "up: #{band}"
    end
  end

  def veil_alpha(args)
    veil = args.outputs.sprites.flatten.select { |s| s[:r] == Game::VEIL_INK[0] && s[:g] == Game::VEIL_INK[1] }
    veil.empty? ? nil : veil[-1][:a]
  end

  def test_the_veil_is_only_there_with_the_camera_up_and_darker_while_he_holds(args, assert)
    game = with_a_fish(args)
    args.outputs.sprites.clear
    game.render_viewfinder_veil
    assert.equal! veil_alpha(args), nil, "nothing while he just swims"

    tap(game, args)
    game.render_viewfinder_veil
    assert.equal! veil_alpha(args), Game::VEIL_ALPHA

    press(game, args, 5)
    game.render_viewfinder_veil
    assert.equal! veil_alpha(args), Game::VEIL_ALPHA_HELD, "darker with the shutter down"
  end
end
