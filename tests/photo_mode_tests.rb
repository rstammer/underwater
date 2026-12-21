# The photo mode. F opens it; from then on he hangs still in the water and the
# stick moves the frame instead of the man. Holding F closes the frame, letting
# go is the picture, and the mode stays open for the next one until ESC.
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

  # --- getting in and out -------------------------------------------------------

  def test_a_tap_opens_the_mode_and_takes_no_picture(args, assert)
    game = with_a_fish(args)
    film = args.state.film_left

    tap(game, args)

    assert.true! game.framing?, "the frame is up"
    assert.equal! args.state.frame_w, Game::FRAME_WIDE, "wide open, and not closing"
    assert.equal! args.state.film_left, film, "opening the camera is not a photograph"
    assert.equal! args.state.film_roll.length, 0
  end

  def test_holding_the_opening_press_does_not_close_the_frame(args, assert)
    game = with_a_fish(args)

    press(game, args, 40)

    assert.equal! args.state.frame_w, Game::FRAME_WIDE, "the press that opens it only opens it"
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
    game = with_a_fish(args, dx: 0, dy: -150)
    tap(game, args)
    assert.true! game.frame_report[:centred] > 0.3, "at the edge of the frame he opens"

    steer(game, args, :left, (Game::FRAME_AHEAD / Game::FRAME_AIM).ceil)
    steer(game, args, :down, (150 / Game::FRAME_AIM).ceil)

    report = game.frame_report
    assert.true! report[:centred] < 0.15, "moved down onto it (#{report[:centred]})"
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

    press(game, args, 114)
    assert.true! args.state.frame_w < Game::FRAME_WIDE, "it closes while he holds"
    assert.equal! args.state.film_roll.length, 0, "and nothing is spent yet"
    let_go(game, args)

    assert.equal! args.state.film_roll.length, 1
    assert.equal! args.state.film_roll[0][:quality], :perfekt
  end

  def test_the_mode_stays_open_for_the_next_picture(args, assert)
    game = with_a_fish(args)
    tap(game, args)
    press(game, args, 114)
    let_go(game, args)

    assert.true! game.framing?, "still composing"
    assert.equal! args.state.frame_w, Game::FRAME_WIDE, "with the frame wide again"
  end

  def test_the_frame_stays_where_he_aimed_it_after_a_picture(args, assert)
    game = with_a_fish(args, dx: 0, dy: -220)
    tap(game, args)
    steer(game, args, :down, 30)
    aimed = game.frame_rect[:y] + game.frame_rect[:h] / 2

    press(game, args, 20)
    let_go(game, args)

    rect = game.frame_rect
    assert.equal! rect[:y] + rect[:h] / 2, aimed
  end

  # A fish he already has is still a fish he can photograph: the shutter always
  # works and always costs a frame. It used to throw such a shot away without a
  # word, which from the outside was a key that did not register.
  def test_a_fish_he_already_has_can_be_photographed_again(args, assert)
    game = with_a_fish(args)
    args.state.album["burgunder"] = :perfekt
    tap(game, args)
    film = args.state.film_left

    press(game, args, 114)
    let_go(game, args)
    press(game, args, 114)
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
end
