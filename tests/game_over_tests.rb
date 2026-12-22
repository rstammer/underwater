require "tests/test_helper.rb"

class GameOverTests
  def build_game(args)
    game = Game.new
    game.args = args
    game
  end

  # Which segment has a shark in it is a fact about the sea floor now, not about
  # the index — the deep biomes only happen where the ground has fallen away. So
  # the tests go and find one instead of assuming segment 1 is the deep sea.
  def a_shark_segment(game)
    (0..80).find { |i| game.world_for(i).biome.shark }
  end

  def test_shark_collision_ends_game_as_eaten(args, assert)
    game = build_game(args)
    game.initialize_game(0)
    args.state.game_scene = "area2"   # un-paused, underwater
    sector = a_shark_segment(game)
    args.state.diver_global_x = sector * SCREEN_WIDTH + 220
    args.state.depth_y = 100          # collide in world space at this depth
    # The shark's x is local to the diver's segment, so the same 220 puts the
    # two of them on top of each other.
    args.state.dark_shark = { x: 220, y: 100 }

    game.update_characters(0)

    assert.equal! args.state.game_scene, "game_over"
    assert.equal! args.state.death_cause, :eaten
  end

  # In a shark biome, under water, with the shark placed by hand.
  def hunted(args, gap_x:, shark_y:)
    game = build_game(args)
    game.initialize_game(0)
    args.state.game_scene = "area2"
    sector = a_shark_segment(game)
    args.state.diver_global_x = sector * SCREEN_WIDTH + 220
    args.state.depth_y = 100
    # gap_x is how far the shark sits from him, in world px; its own x is local
    # to the segment he is in.
    args.state.dark_shark = { x: 220 + gap_x, y: shark_y }
    game.update_characters(0)
    game
  end

  # The frustrating one. Both bodies used to be collided as their whole sprite
  # frame — and the diver's was pinned by its corner while his position is his
  # centre — so the shark ate you from most of a body-length away, with clear
  # water still showing between you.
  def test_the_shark_does_not_eat_you_across_clear_water(args, assert)
    hunted(args, gap_x: 60, shark_y: 100)

    assert.equal! args.state.game_scene, "area2", "60 px of open water is not a bite"
    assert.equal! args.state.death_cause, nil
  end

  def test_nor_from_a_body_length_above(args, assert)
    hunted(args, gap_x: 0, shark_y: 100 + 70)

    assert.equal! args.state.game_scene, "area2", "a shark cruising overhead is not a bite"
  end

  # ... but it still bites when it really is on you.
  def test_the_shark_does_eat_you_when_it_is_on_you(args, assert)
    hunted(args, gap_x: -20, shark_y: 100 - 30)

    assert.equal! args.state.game_scene, "game_over"
    assert.equal! args.state.death_cause, :eaten
  end

  # The box has to sit on him, not beside him: his position is his middle.
  def test_the_divers_hitbox_is_centred_on_him(args, assert)
    box = Diver.new(args, 0).hitbox(1000, 500)

    assert.equal! box[:x] + box[:w] / 2, 1000, "centred left to right"
    assert.equal! box[:y] + box[:h] / 2, 500, "and top to bottom"
    assert.true! box[:w] < Diver::WIDTH * 2, "and it is the man, not his sprite's empty corners"
    assert.true! box[:h] < Diver::HEIGHT * 2
  end

  def test_death_message_depends_on_cause(args, assert)
    game = build_game(args)
    game.initialize_game(0)

    # What it says, not that you died: nobody dies any more. The round already
    # takes the film, which is the only thing that hurts.
    args.state.death_cause = :eaten
    assert.true! game.death_message.include?("Hai"), "the eaten message names the shark"
    assert.true! game.death_message.include?("Delfine"), "and who got you out"

    args.state.death_cause = :drowned
    assert.true! game.death_message.downcase.include?("luft"), "drowned message mentions air"

    Game::DEATH_CAUSES.each do |cause|
      args.state.death_cause = cause
      assert.true! game.death_message.length > 0, "#{cause} has something to say"
    end
  end

  # --- the screen that says so --------------------------------------------------

  # Nobody dies any more, so the screen must not say that somebody did: every
  # ending has its own word for how you got back.
  def test_no_ending_is_called_game_over(args, assert)
    game = build_game(args)
    game.initialize_game(0)
    headings = Game::DEATH_CAUSES.map do |cause|
      args.state.death_cause = cause
      game.death_heading
    end

    headings.each { |h| assert.false! h.upcase.include?("GAME OVER"), "\"#{h}\" is the old rule" }
    assert.equal! headings.uniq.length, Game::DEATH_CAUSES.length, "one each (#{headings.inspect})"

    args.state.death_cause = :drowned
    assert.equal! game.death_heading, "Aufgetaucht"
    args.state.death_cause = :eaten
    assert.equal! game.death_heading, "Verjagt"
    args.state.death_cause = :crushed
    assert.equal! game.death_heading, "Druck verloren"
  end

  def ending(args, cause)
    game = build_game(args)
    game.initialize_game(0)
    args.state.death_cause = cause
    args.state.game_scene = "game_over"
    args.outputs.sprites.clear
    args.outputs.labels.clear
    yield game if block_given?
    game.game_over_tick
    game
  end

  def left_edge(args, label)
    width = args.gtk.calcstringbox(label[:text], label[:size_enum] || 0)[0]
    case label[:alignment_enum]
    when 1 then label[:x] - width / 2
    when 2 then label[:x] - width
    else label[:x]
    end
  end

  # The sentences are two lines long and were drawn as one: they ran out of
  # both sides of the screen. Everything written on the card stays on it.
  def test_every_line_of_every_ending_fits_its_card(args, assert)
    Game::DEATH_CAUSES.each do |cause|
      game = ending(args, cause)
      card = game.ending_card

      labels = args.outputs.labels.flatten
      assert.true! labels.any? { |l| l[:text] == game.death_heading }, "#{cause}: its heading is up"
      labels.each do |label|
        width = args.gtk.calcstringbox(label[:text], label[:size_enum] || 0)[0]
        left = left_edge(args, label)
        assert.true! left >= card[:x] + 20 && left + width <= card[:x] + card[:w] - 20,
                     "#{cause}: \"#{label[:text]}\" runs from #{left.round} to #{(left + width).round}"
        assert.true! label[:y] <= card[:y] + card[:h] && label[:y] >= card[:y] + 20,
                     "#{cause}: \"#{label[:text]}\" is at #{label[:y]}, off its card"
      end
    end
  end

  # It was a blood-red card with the word on it, which is how a game tells you
  # that you are dead. Nobody is: he is back on deck. So it is told over the
  # sea itself, with the boat in the picture, in the colours of the boat's own
  # screens.
  def test_it_is_told_over_the_sea_with_the_boat_in_it(args, assert)
    game = ending(args, :drowned) { |_g| args.state.depth_y = -900 }

    sprites = args.outputs.sprites.flatten.compact
    boat = sprites.find { |s| s.is_a?(Hash) && s[:path] == Game::BOAT_SPRITE[:path] }
    assert.false! boat.nil?, "the boat he was brought back to"
    assert.true! boat[:x] >= 0 && boat[:x] + boat[:w] <= args.grid.w, "on the screen (#{boat[:x]})"
    assert.true! boat[:y] >= game.ending_card[:y] + game.ending_card[:h], "above the card, not under it"
    red = sprites.select do |s|
      s.is_a?(Hash) && s[:w] == args.grid.w && s[:h] == args.grid.h && s[:r].to_i > s[:b].to_i + 10
    end
    assert.equal! red, [], "and no red laid over all of it"
  end

  def card_text(args)
    args.outputs.labels.flatten.map { |l| l[:text] }.join(" | ")
  end

  # What it cost and what it did not: the sentence says the card is gone, and
  # leaves him wondering about everything else.
  def test_it_says_what_is_gone_and_what_is_safe(args, assert)
    ending(args, :eaten) do |_game|
      args.state.film_roll = [{}, {}, {}]
      args.state.inventory = %w[jewel bottle]
      args.state.credits = 340
    end

    text = card_text(args)
    assert.true! text.include?("3 Fotos"), "the pictures on the card (#{text})"
    assert.true! text.include?("2 Fundstücke"), "what he was carrying"
    assert.true! text.include?("340 Cr"), "his money is still his"
    assert.true! text.include?("Artenbuch"), "and so is the book"
  end

  def test_one_of_a_thing_is_one_of_it(args, assert)
    ending(args, :eaten) do |_game|
      args.state.film_roll = [{}]
      args.state.inventory = ["jewel"]
    end

    text = card_text(args)
    assert.true! text.include?("1 Foto") && !text.include?("1 Fotos"), text
    assert.true! text.include?("1 Fundstück") && !text.include?("1 Fundstücke"), text
  end

  def test_an_empty_card_and_empty_hands_are_not_counted_out(args, assert)
    ending(args, :drowned) do |_game|
      args.state.film_roll = []
      args.state.inventory = []
    end

    text = card_text(args)
    assert.false! text.include?("0 Foto"), text
    assert.false! text.include?("Fundstück"), text
    assert.true! text.include?("leere Speicherkarte"), text
  end

  # The way on is always there: it used to blink, and half the time a picture
  # of this screen had no way out of it written anywhere.
  def test_the_way_on_is_always_written(args, assert)
    ending(args, :crushed)

    assert.true! card_text(args).include?("LEERTASTE"), card_text(args)
  end

  def test_the_sentence_is_broken_into_lines_that_keep_every_word(args, assert)
    game = build_game(args)
    game.initialize_game(0)

    Game::DEATH_CAUSES.each do |cause|
      args.state.death_cause = cause
      lines = game.death_lines

      assert.true! lines.length >= 2, "#{cause}: more than one line (#{lines.length})"
      assert.equal! lines.join(" "), game.death_message, "#{cause}: and nothing lost on the way"
    end
  end
end
