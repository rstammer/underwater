# Going aboard: the boat's screen takes the whole window, opens on the deck, and
# the deck is where the things you do at the boat are done.
require "tests/test_helper.rb"

class DeckTests
  def build_game(args)
    game = Game.new
    game.args = args
    game
  end

  def at_the_boat(args)
    game = build_game(args)
    game.initialize_game(0)
    game.spawn_at_surface
    args.state.game_scene = "area1"
    game
  end

  def aboard(args)
    game = at_the_boat(args)
    game.toggle_home_menu(true)
    game
  end

  def overlap?(a, b)
    a[:x] < b[:x] + b[:w] && b[:x] < a[:x] + a[:w] &&
      a[:y] < b[:y] + b[:h] && b[:y] < a[:y] + a[:h]
  end

  def inside?(inner, outer)
    inner[:x] >= outer[:x] && inner[:y] >= outer[:y] &&
      inner[:x] + inner[:w] <= outer[:x] + outer[:w] &&
      inner[:y] + inner[:h] <= outer[:y] + outer[:h]
  end

  # --- the way in -------------------------------------------------------------

  def test_going_aboard_lands_on_the_deck(args, assert)
    game = aboard(args)

    assert.equal! args.state.game_scene, "home_menu"
    assert.equal! args.state.boat_page, :deck
    assert.equal! Game::BOAT_PAGES.first[:id], :deck, "and the deck is the first tab"
  end

  def test_in_the_water_the_boat_only_asks_you_aboard(args, assert)
    game = at_the_boat(args)

    lines = game.boat_action_lines
    text = lines.map { |l| l[:text] }.join("  ")

    assert.true! text.include?("[ L ]"), "it says which key (#{text})"
    assert.true! text.include?("an Bord"), "and what it does"
    assert.false! text.include?("[ Q ]"), "the rest lives on the deck now"
    assert.true! lines.length <= 3, "a tag, not a list (#{lines.length} lines)"
  end

  def test_the_tag_still_says_the_suit_is_being_mended(args, assert)
    game = at_the_boat(args)
    args.state.suit = SUIT_MAX - 10

    text = game.boat_action_lines.map { |l| l[:text] }.join("  ")

    assert.true! text.include?("Anzug wird repariert")
  end

  # --- the frame --------------------------------------------------------------

  def test_the_screen_is_the_whole_window(args, assert)
    game = aboard(args)

    assert.equal! game.menu_left, 0
    assert.equal! game.menu_bottom, 0
    assert.equal! game.menu_right, args.grid.w
    assert.equal! game.menu_top, args.grid.h
  end

  def test_the_tabs_run_right_across_the_top(args, assert)
    game = aboard(args)

    tabs = game.menu_tabs
    assert.equal! tabs.length, Game::BOAT_PAGES.length
    assert.true! tabs.first[:x] <= 4, "from the left edge (#{tabs.first[:x]})"
    assert.true! tabs.last[:x] + tabs.last[:w] >= args.grid.w - 4, "to the right one"
    tabs.each_cons(2) do |a, b|
      assert.true! a[:x] + a[:w] <= b[:x], "#{a[:page][:title]} runs into #{b[:page][:title]}"
    end
    tabs.each do |tab|
      width = args.gtk.calcstringbox(game.tab_text(tab), Game::MENU_TAB_SIZE)[0]
      assert.true! width + 16 <= tab[:w],
                   "\"#{game.tab_text(tab)}\" needs #{width.round} px of a #{tab[:w].round} px tab"
    end
  end

  def test_a_number_goes_straight_to_its_page(args, assert)
    game = aboard(args)

    game.open_boat_page(3)
    assert.equal! args.state.boat_page, Game::BOAT_PAGES[2][:id]

    game.open_boat_page(99)
    assert.equal! args.state.boat_page, Game::BOAT_PAGES[2][:id], "no such page, no change"
  end

  def test_the_footer_keys_leave_the_balance_alone(args, assert)
    game = aboard(args)
    args.state.credits = 123_456

    Game::BOAT_PAGES.each do |page|
      args.state.boat_page = page[:id]
      chips = game.menu_foot_layout
      balance = game.balance_rect
      last = chips.last
      assert.true! last[:x] + last[:w] + 16 <= balance[:x],
                   "#{page[:title]}: the keys end at #{(last[:x] + last[:w]).round}, the balance starts at #{balance[:x].round}"
      chips.each_cons(2) do |a, b|
        assert.true! a[:x] + a[:w] <= b[:x], "#{page[:title]}: #{a[:text]} runs into #{b[:text]}"
      end
    end
  end

  # --- the deck itself --------------------------------------------------------

  def test_the_deck_is_three_columns_that_keep_to_themselves(args, assert)
    game = aboard(args)

    layout = game.deck_layout
    body = { x: 0, y: game.body_bottom, w: args.grid.w, h: game.body_top - game.body_bottom }
    columns = [layout[:today], layout[:boat], layout[:actions]]

    columns.each { |c| assert.true! inside?(c, body), "a column leaves the body (#{c.inspect})" }
    columns.combination(2).each { |a, b| assert.false! overlap?(a, b), "two columns overlap" }
  end

  def test_every_action_has_a_row_of_its_own(args, assert)
    game = aboard(args)

    layout = game.deck_layout
    rows = layout[:rows]

    assert.equal! rows.length, game.deck_actions.length
    rows.each { |r| assert.true! inside?(r, layout[:actions]), "a row leaves its box (#{r.inspect})" }
    rows.combination(2).each { |a, b| assert.false! overlap?(a, b), "two rows overlap" }
  end

  def test_the_deck_names_what_you_can_do_and_with_which_key(args, assert)
    game = aboard(args)
    args.state.inventory = ["jewel", "can"]

    actions = game.deck_actions
    by_id = actions.each_with_object({}) { |a, h| h[a[:id]] = a }

    assert.equal! by_id[:sleep][:key], "S"
    assert.equal! by_id[:sail][:key], "E"
    assert.equal! by_id[:store][:key], "I"
    assert.equal! by_id[:quit][:key], "Q"
    assert.true! by_id[:store][:note].include?("2"), "how much there is to stow (#{by_id[:store][:note]})"
    assert.true! by_id[:sleep][:note].include?("Tag #{args.state.day}")
  end

  # A note that is longer than its row prints out through the box's edge.
  def test_every_note_fits_its_row(args, assert)
    game = aboard(args)
    args.state.sighted = Species::ALL.each_with_object({}) { |sp, h| h[sp.key] = true }
    states = [
      -> { args.state.inventory = []; args.state.film_left = game.film_capacity },
      -> { args.state.inventory = ["jewel", "can", "key"]; args.state.film_left = 0 },
      -> { args.state.assignment_paid_day = args.state.day },
    ]

    states.each do |set|
      set.call
      rows = game.deck_layout[:rows]
      game.deck_actions.each_with_index do |action, i|
        room = rows[i][:w] - game.deck_text_inset(action) - 12
        [[action[:title], 2], [action[:note], 0]].each do |text, size|
          width = args.gtk.calcstringbox(text, size)[0]
          assert.true! width <= room, "\"#{text}\" needs #{width.round} px and has #{room.round}"
        end
      end
    end
  end

  # The tag over the boat is as wide as two short lines need, not as wide as
  # the list it used to be.
  def test_the_tag_is_no_wider_than_it_has_to_be(args, assert)
    game = at_the_boat(args)

    assert.true! game.boat_hint_width <= 320, "#{game.boat_hint_width} px for two lines"
    game.boat_action_lines.each do |line|
      width = args.gtk.calcstringbox(line[:text], line[:size])[0]
      assert.true! width + 32 <= game.boat_hint_width, "\"#{line[:text]}\" does not fit"
    end

    args.state.aboard = true
    game.boat_action_lines.each do |line|
      width = args.gtk.calcstringbox(line[:text], line[:size])[0]
      assert.true! width + 32 <= game.boat_hint_width, "under way: \"#{line[:text]}\" does not fit"
    end
  end

  # The pages have more room than they had in the panel; a long record must
  # still end above the footer.
  def test_a_long_record_of_jobs_stays_out_of_the_footer(args, assert)
    game = aboard(args)
    args.state.assignment_log = (1..20).map { |d| { day: d, text: "Sektor #{d}", fee: 100 } }
    args.state.boat_page = :jobs

    args.outputs.labels.clear
    game.render_boat_page

    low = args.outputs.labels.flatten.select { |l| l[:y] - 24 < game.body_bottom + 10 }
    assert.equal! low.length, 0, "below the box: #{low.map { |l| l[:text] }.inspect}"
    shown = args.outputs.labels.flatten.count { |l| l[:text].to_s.start_with?("Tag ") }
    assert.true! shown >= 8, "and the extra room is used (#{shown} rows)"
  end

  def test_the_deck_shows_the_day_and_the_job(args, assert)
    game = aboard(args)
    args.state.day = 3
    args.state.sighted = Species::ALL.each_with_object({}) { |sp, h| h[sp.key] = true }
    args.state.assignment = nil
    job = game.todays_assignment

    game.home_menu_tick
    text = args.outputs.labels.flatten.map { |l| l[:text] }.join("  ")

    assert.true! text.include?("Tag 3"), "the day"
    assert.true! text.include?("#{job.fee} Cr"), "what the job pays"
    assert.true! text.include?(game.diver_name), "and whose boat it is"
  end

  def test_the_deck_draws_nothing_outside_the_body(args, assert)
    game = aboard(args)
    args.state.inventory = ["jewel"]
    args.state.film_left = game.film_capacity - 3
    args.state.suit = SUIT_MAX - 20

    args.outputs.labels.clear
    args.outputs.sprites.clear
    game.render_boat_page

    args.outputs.labels.flatten.each do |l|
      assert.true! l[:y] <= game.body_top && l[:y] >= game.body_bottom,
                   "\"#{l[:text]}\" at #{l[:y]} is outside #{game.body_bottom}..#{game.body_top}"
    end
  end

  # --- doing things from it ----------------------------------------------------

  def test_sleeping_from_the_deck_ends_the_day(args, assert)
    game = aboard(args)

    game.deck_action(:sleep)

    assert.equal! args.state.game_scene, "night"
  end

  def test_casting_off_from_the_deck_puts_you_at_the_wheel(args, assert)
    game = aboard(args)

    game.deck_action(:sail)

    assert.true! args.state.aboard, "under way"
    assert.equal! args.state.game_scene, "area1", "and out of the screen"
  end

  # E casts off on the deck and drops the anchor at the wheel. One press must
  # not do both.
  def test_the_press_that_casts_off_does_not_drop_the_anchor(args, assert)
    game = aboard(args)
    args.inputs.keyboard.key_down.e = true

    game.update_deck
    game.update_sailing

    assert.true! args.state.aboard, "still under way at the end of the tick"
  end

  # The same through a whole tick, where the order the keys are read in is what
  # decides it.
  def test_a_whole_tick_with_e_down_leaves_her_under_way(args, assert)
    game = aboard(args)
    args.state.inventory = ["jewel"]
    args.state.stash = []
    args.inputs.keyboard.key_down.e = true

    game.tick

    assert.true! args.state.aboard, "cast off, and not anchored again by the same press"
    assert.equal! args.state.game_scene, "area1"
    assert.equal! args.state.stash.length, 0, "and nothing went below on the way"
  end

  def test_a_whole_tick_with_l_down_goes_aboard_and_stays_there(args, assert)
    game = at_the_boat(args)
    args.inputs.keyboard.key_down.l = true

    game.tick

    assert.equal! args.state.game_scene, "home_menu"
    assert.equal! args.state.boat_page, :deck
  end

  def test_a_whole_tick_with_s_down_on_the_deck_is_goodnight(args, assert)
    game = aboard(args)
    args.inputs.keyboard.key_down.s = true

    game.tick

    assert.equal! args.state.game_scene, "night"
  end

  def test_stowing_from_the_deck_empties_the_pack(args, assert)
    game = aboard(args)
    args.state.inventory = ["jewel", "can"]
    args.state.stash = []

    game.deck_action(:store)

    assert.equal! args.state.inventory.length, 0
    assert.equal! args.state.stash.length, 2
    assert.equal! args.state.game_scene, "home_menu", "and you stay aboard"
  end

  def test_the_keys_work_on_the_deck_only(args, assert)
    game = aboard(args)
    args.state.boat_page = :log
    args.inputs.keyboard.key_down.s = true

    game.update_deck

    assert.equal! args.state.game_scene, "home_menu", "S on another page is not goodnight"
  end

  # E on the deck used to reach the hold as well: the pack's first thing went
  # below decks on the way to the wheel.
  def test_e_moves_cargo_on_the_hold_page_only(args, assert)
    game = aboard(args)
    args.state.inventory = ["jewel"]
    args.state.stash = []
    args.inputs.keyboard.key_down.e = true

    game.update_exchange

    assert.equal! args.state.inventory.length, 1, "the deck's E is not the hold's"
  end

  def test_unloading_from_the_deck_brings_you_back_aboard(args, assert)
    game = aboard(args)
    species = Species::ALL.first
    args.state.sighted = { species.key => true }
    args.state.film_roll = [{ key: species.key, quality: :perfekt, flock: 1,
                              day: args.state.day, sector: 0 }]
    args.state.film_left = game.film_capacity - 1

    game.deck_action(:photos)
    assert.equal! args.state.game_scene, "darkroom", "the prints come up"

    game.close_darkroom
    assert.equal! args.state.game_scene, "home_menu", "and then you are back on the deck"
    assert.equal! args.state.boat_page, :deck
  end

  def test_the_darkroom_still_lets_you_back_into_the_water(args, assert)
    game = at_the_boat(args)
    species = Species::ALL.first
    args.state.film_roll = [{ key: species.key, quality: :perfekt, flock: 1,
                              day: args.state.day, sector: 0 }]
    args.state.film_left = game.film_capacity - 1

    game.develop_at_the_boat
    game.close_darkroom

    assert.equal! args.state.game_scene, "area1"
  end
end
