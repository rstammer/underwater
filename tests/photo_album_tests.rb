# The photo album. Every picture he takes is kept as a picture — what was in
# the frame, where and when — and once the film is developed it goes into an
# album that stays with the career. Selling is something that happens to a
# species once; looking at the photographs goes on for good.
require "tests/test_helper.rb"

class PhotoAlbumTests
  def build_game(args)
    game = Game.new
    game.args = args
    game
  end

  def with_a_fish(args)
    game = build_game(args)
    game.initialize_game(0)
    args.state.game_scene = "area1"
    args.state.diver_global_x = 600
    args.state.depth_y = -400
    args.state.direction = :right
    game.current_world
    args.state.fish = [Creature.new(args, 0, species: Species["burgunder"],
                                    x: 600 + Game::FRAME_AHEAD, y: -400, size: 2)]
    args.state.crawlers = []
    args.state.jellies = []
    args.state.corals = []
    game
  end

  def shoot(game, args, ticks: 114)
    unless game.framing?
      args.inputs.keyboard.key_held.f = true
      game.update_camera
      args.inputs.keyboard.key_held.f = false
      game.update_camera
    end
    args.state.frame_w = Game::FRAME_WIDE # opened right out, where the ticks are counted from
    args.inputs.keyboard.key_held.f = true
    ticks.times { game.update_camera }
    args.inputs.keyboard.key_held.f = false
    game.update_camera
  end

  def a_photo(key = "burgunder", day: 1, quality: :gut)
    { key: key, quality: quality, flock: 1, day: day, sector: 0, depth: 30, w: 140, h: 95,
      bodies: [{ key: key, x: 38, y: 31, w: 64, h: 32, flip: false }] }
  end

  def at_the_boat(args, photos)
    game = build_game(args)
    game.initialize_game(0)
    game.spawn_at_surface
    args.state.photos = photos
    game.toggle_home_menu(true)
    args.state.boat_page = :photos
    game
  end

  # --- taking them -----------------------------------------------------------------

  def test_a_picture_keeps_what_was_in_the_frame(args, assert)
    game = with_a_fish(args)

    shoot(game, args)

    photo = args.state.film_photos[0]
    assert.equal! args.state.film_photos.length, 1
    assert.equal! photo[:key], "burgunder"
    assert.equal! photo[:quality], :perfekt
    assert.equal! photo[:day], args.state.day
    assert.true! photo[:w] < Game::FRAME_WIDE, "the frame as it was when he let go (#{photo[:w]})"

    body = photo[:bodies][0]
    assert.equal! body[:key], "burgunder"
    assert.true! body[:x] >= 0 && body[:x] + body[:w] <= photo[:w], "it sits inside the frame across"
    assert.true! body[:y] >= 0 && body[:y] + body[:h] <= photo[:h], "and up"
  end

  def test_two_pictures_of_one_fish_are_two_photographs(args, assert)
    game = with_a_fish(args)

    shoot(game, args)
    shoot(game, args, ticks: 20)

    assert.equal! args.state.film_photos.length, 2, "both are kept"
    assert.equal! args.state.film_roll.length, 1, "the roll still sells the species once"
  end

  # --- bringing them home -----------------------------------------------------------

  def test_developing_puts_them_in_the_album(args, assert)
    game = with_a_fish(args)
    args.state.photos = [a_photo("hornhering")]
    shoot(game, args)

    game.develop_film

    assert.equal! args.state.photos.length, 2
    assert.equal! args.state.photos.last[:key], "burgunder", "the new one at the end"
    assert.equal! args.state.film_photos.length, 0, "and the film is empty again"
  end

  def test_a_lost_film_takes_its_pictures_but_not_the_album(args, assert)
    game = with_a_fish(args)
    args.state.photos = [a_photo("hornhering")]
    shoot(game, args)

    game.reset_film # what dying does to the roll

    assert.equal! args.state.film_photos.length, 0
    assert.equal! args.state.photos.length, 1, "what was developed is his for good"
  end

  def test_a_picture_he_already_sold_pays_nothing_but_is_kept(args, assert)
    game = with_a_fish(args)
    args.state.album["burgunder"] = :perfekt
    args.state.credits = 0
    shoot(game, args)

    game.develop_film

    assert.equal! args.state.credits, 0, "a species is sold once"
    assert.equal! args.state.photos.length, 1, "the photograph is still his to look at"
  end

  def test_the_album_drops_its_oldest_when_it_is_full(args, assert)
    game = with_a_fish(args)
    args.state.photos = Game::PHOTO_ALBUM_MAX.times.map { |i| a_photo("hornhering", day: i + 1) }
    shoot(game, args)

    game.develop_film

    assert.equal! args.state.photos.length, Game::PHOTO_ALBUM_MAX
    assert.equal! args.state.photos.first[:day], 2, "day one made room"
    assert.equal! args.state.photos.last[:key], "burgunder"
  end

  # Nothing is pressed for the pictures to go into the album, so the game says
  # that they have — or he would never think to look.
  def test_developing_says_so_with_a_book_and_a_bell(args, assert)
    game = with_a_fish(args)
    shoot(game, args)
    shoot(game, args, ticks: 20)
    args.outputs.sounds.clear

    game.develop_film

    assert.true! args.outputs.sounds.flatten.include?(Game::ALBUM_SOUND), "the bell"
    line = game.album_message
    assert.true! line[:text].include?("2 Fotos"), "how many (#{line[:text]})"
    assert.equal! line[:icon], :book

    game.render_message(line)
    assert.true! args.outputs.sprites.flatten.length > 3, "and the book is drawn beside it"
  end

  def test_an_empty_film_says_nothing(args, assert)
    game = with_a_fish(args)
    args.state.album_note = nil
    args.outputs.sounds.clear

    game.develop_film

    assert.equal! game.album_message, nil
    assert.false! args.outputs.sounds.flatten.include?(Game::ALBUM_SOUND)
  end

  def test_the_note_goes_away_again(args, assert)
    game = with_a_fish(args)
    shoot(game, args)
    game.develop_film

    args.state.album_note[:at] -= Game::ALBUM_NOTE_TICKS + 1

    assert.equal! game.album_message, nil
  end

  # The prints come first: the line only starts counting once they are put away.
  def test_the_note_waits_for_the_darkroom_to_close(args, assert)
    game = with_a_fish(args)
    shoot(game, args)
    game.develop_at_the_boat
    args.state.album_note[:at] -= Game::ALBUM_NOTE_TICKS + 1

    game.close_darkroom

    assert.true! !!game.album_message, "it is there to be seen once the wall is gone"
  end

  def test_the_book_icon_sits_inside_its_own_box(args, assert)
    game = build_game(args)

    game.book_icon(100, 200).each do |part|
      assert.true! part[:x] >= 100 && part[:x] + part[:w] <= 100 + Game::BOOK_ICON_W
      assert.true! part[:y] >= 200 && part[:y] + part[:h] <= 200 + Game::BOOK_ICON_H
    end
  end

  # --- on disk ---------------------------------------------------------------------

  def test_the_album_survives_the_save_file(args, assert)
    photo = a_photo("burgunder", day: 4, quality: :perfekt)
    photo[:bodies] << { key: "hornhering", x: -10, y: 60, w: 32, h: 16, flip: true }

    text = SaveFile.encode(name: "Pia", album: { "burgunder" => :perfekt }, sighted: {},
                           photos: [photo])
    book = SaveFile.decode(text)

    assert.equal! book[:photos].length, 1
    assert.equal! book[:photos][0], photo
  end

  def test_a_photo_of_a_species_that_is_gone_is_left_out(args, assert)
    text = "photo nessie gut 1 3 0 40 140 95 nessie,10,10,64,32,0\n" \
           "photo burgunder gut 1 3 0 40 140 95 burgunder,10,10,64,32,0;nessie,1,1,8,8,1\n" \
           "photo burgunder\n" \
           "photo burgunder gut 1 3 0 40 0 95 x"

    book = SaveFile.decode(text)

    assert.equal! book[:photos].length, 1, "only the one that still means something"
    assert.equal! book[:photos][0][:bodies].length, 1, "without the animal nobody knows any more"
  end

  def test_a_book_from_before_the_album_has_an_empty_one(args, assert)
    assert.equal! SaveFile.decode("name Pia\nalbum burgunder gut")[:photos], []
  end

  # --- looking at them ---------------------------------------------------------------

  def test_the_album_is_a_page_of_the_boat_screen(args, assert)
    ids = Game::BOAT_PAGES.map { |page| page[:id] }

    assert.true! ids.include?(:photos)
  end

  def test_the_page_shows_the_newest_first(args, assert)
    game = at_the_boat(args, [a_photo("hornhering", day: 1), a_photo("burgunder", day: 2)])

    shown = game.album_page_photos

    assert.equal! shown.map { |photo| photo[:day] }, [2, 1]
  end

  def test_the_page_draws_the_pictures_and_says_what_they_are(args, assert)
    game = at_the_boat(args, [a_photo("burgunder", day: 3, quality: :perfekt)])

    game.home_menu_tick
    text = args.outputs.labels.flatten.map { |label| label[:text] }.join("  ")
    sheets = args.outputs.sprites.flatten.map { |sprite| sprite[:path] }

    assert.true! text.include?(Species["burgunder"].name), "its name"
    assert.true! text.include?("perfekt"), "its grade"
    assert.true! text.include?("Tag 3"), "the day"
    assert.true! text.include?("30 m"), "and how deep"
    assert.true! sheets.include?(Species["burgunder"].sheet), "and the animal itself is in it"
  end

  def test_an_empty_album_says_how_to_fill_it(args, assert)
    game = at_the_boat(args, [])

    game.home_menu_tick
    text = args.outputs.labels.flatten.map { |label| label[:text] }.join("  ")

    assert.true! text.include?("abladen"), "it points at the boat (#{text[0, 80]})"
  end

  def test_the_pictures_stay_inside_the_page_and_off_each_other(args, assert)
    game = at_the_boat(args, 20.times.map { |i| a_photo("burgunder", day: i + 1) })

    cells = game.album_cells
    assert.equal! cells.length, Game::ALBUM_PER_PAGE

    cells.each do |cell|
      assert.true! cell[:x] >= game.menu_left + Game::MENU_PAD, "inside on the left"
      assert.true! cell[:x] + cell[:w] <= game.menu_right - Game::MENU_PAD, "and on the right"
      assert.true! cell[:y] >= game.body_bottom + 10, "above the footer (#{cell[:y]})"
      assert.true! cell[:y] + cell[:h] <= game.body_top - 40, "below the heading (#{cell[:y] + cell[:h]})"
    end
    cells.each_with_index do |one, i|
      cells[(i + 1)..-1].each do |other|
        assert.false! one.intersect_rect?(other), "two pictures overlap"
      end
    end
  end

  def test_the_arrows_turn_the_pages_and_wrap(args, assert)
    game = at_the_boat(args, (Game::ALBUM_PER_PAGE + 1).times.map { |i| a_photo("burgunder", day: i + 1) })
    assert.equal! game.album_pages, 2

    game.turn_album_page(1) # a plain state change, so no key is left held for the next test
    assert.equal! game.album_page_photos.length, 1, "the last one is alone on page two"

    game.turn_album_page(1)
    assert.equal! game.album_page_photos.length, Game::ALBUM_PER_PAGE, "and round to the front"
  end

  # An animal cut by the edge of the frame is drawn cut, not hanging out of the
  # print over its neighbour.
  def test_an_animal_cut_by_the_frame_is_drawn_cut(args, assert)
    game = at_the_boat(args, [])
    photo = a_photo
    photo[:bodies] = [{ key: "burgunder", x: 108, y: 31, w: 64, h: 32, flip: false }]
    picture = { x: 100, y: 100, w: 280, h: 190 }

    sprite = game.album_sprites(photo, picture)[0]

    assert.true! sprite[:x] + sprite[:w] <= picture[:x] + picture[:w] + 0.01, "it stops at the edge"
    assert.equal! sprite[:source_w], 16, "and shows only the half that was in the frame"
  end

  def test_an_animal_wholly_outside_is_not_drawn(args, assert)
    game = at_the_boat(args, [])
    photo = a_photo
    photo[:bodies] = [{ key: "burgunder", x: 400, y: 31, w: 64, h: 32, flip: false }]

    assert.equal! game.album_sprites(photo, { x: 0, y: 0, w: 280, h: 190 }).length, 0
  end

  def test_the_longest_caption_fits_under_its_picture(args, assert)
    game = at_the_boat(args, [])
    longest = Species::ALL.map(&:name).max_by(&:length)

    width = args.gtk.calcstringbox(longest, Game::ALBUM_NAME_SIZE)[0]

    assert.true! width <= game.album_cell_w, "\"#{longest}\" runs #{width.round} of #{game.album_cell_w}"
    line = args.gtk.calcstringbox("unscharf  ·  Tag 999  ·  150 m", Game::ALBUM_NAME_SIZE)[0]
    assert.true! line <= game.album_cell_w, "the second line runs #{line.round} of #{game.album_cell_w}"
  end
end
