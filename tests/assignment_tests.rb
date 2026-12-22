# The day's assignment: one job a magazine wants, good for the day it is set.
#
# It is the piece that turns "photograph whatever swims past" into work. The
# Artenbuch is collecting — every animal once, for ever. An assignment is the
# other half: a thing somebody asked for, today, which may well be an animal you
# already have a page for.
require "tests/test_helper.rb"

class AssignmentTests
  def build_game(args)
    game = Game.new
    game.args = args
    game
  end

  def at_sea(args, day: 3)
    game = build_game(args)
    game.initialize_game(0)
    args.state.day = day
    args.state.game_scene = "area1"
    game.current_world
    game
  end

  # Everything is a candidate once he has laid eyes on it.
  def sight_everything(args)
    args.state.sighted = {}
    Species::ALL.each { |s| args.state.sighted[s.key] = true }
  end

  # --- where it comes from ---------------------------------------------------

  # Rolled from the seed and the day, so it costs nothing in the save file: the
  # day *is* the assignment. Same book, same morning, same job.
  def test_the_same_day_always_sets_the_same_job(args, assert)
    game = at_sea(args, day: 7)
    sight_everything(args)

    first = game.todays_assignment
    args.state.assignment = nil # nothing cached
    second = game.todays_assignment

    assert.false! first.nil?, "there is a job"
    assert.equal! second.key, first.key, "and it is the same one on the same day"
  end

  def test_different_days_set_different_jobs(args, assert)
    game = at_sea(args)
    sight_everything(args)

    keys = (1..14).map do |day|
      args.state.day = day
      args.state.assignment = nil
      game.todays_assignment.key
    end

    assert.true! keys.uniq.length > 4,
                 "a fortnight brought only #{keys.uniq.length} different jobs"
  end

  # It may only ask for animals he has actually met. "Photograph the blue whale"
  # on the first morning is not a job, it is a wall.
  def test_it_only_asks_for_animals_he_has_seen(args, assert)
    game = at_sea(args)
    seen = Species::ALL.first
    args.state.sighted = { seen.key => true }

    (1..30).each do |day|
      args.state.day = day
      args.state.assignment = nil
      job = game.todays_assignment
      next if job.nil? || job.species_key.nil?

      assert.equal! job.species_key, seen.key,
                    "day #{day} asks for #{job.species_key}, which he has never seen"
    end
  end

  # A diver who has seen nothing at all still gets something to do — the sea is
  # full of shore crabs and sectors.
  def test_a_beginner_still_gets_a_job(args, assert)
    game = at_sea(args, day: 1)
    args.state.sighted = {}

    assert.false! game.todays_assignment.nil?, "there is something he can be asked for"
  end

  # --- more than four questions ------------------------------------------------

  ALL_KINDS = %i[species flock shore sector perfect big small family rare variety deep night biome].freeze

  # A diver who has seen everything and been everywhere.
  def old_hand(args)
    sight_everything(args)
    args.state.log_best = 140
    args.state.charted_west = -6
    args.state.charted_east = 8
  end

  def jobs_over(game, args, days)
    (1..days).map do |day|
      args.state.day = day
      args.state.assignment = nil
      game.todays_assignment
    end
  end

  def test_an_old_hand_is_asked_every_kind_of_thing(args, assert)
    game = at_sea(args)
    old_hand(args)

    kinds = jobs_over(game, args, 300).map { |job| job.kind }.uniq

    ALL_KINDS.each do |kind|
      assert.true! kinds.include?(kind), "nobody ever rang about a #{kind} job"
    end
  end

  # The rule the first four kinds kept: never a job he could not go and do.
  def test_a_beginner_is_only_asked_what_a_beginner_can_do(args, assert)
    game = at_sea(args)
    args.state.sighted = {}
    args.state.log_best = 0

    jobs_over(game, args, 120).each do |job|
      assert.true! %i[shore sector variety night biome].include?(job.kind),
                   "day #{args.state.day}: a #{job.kind} job for somebody who has seen nothing"
      assert.true! job.count <= 3, "and no more than three animals asked of him" if job.kind == :variety
    end
  end

  def test_a_job_about_size_needs_one_he_has_seen(args, assert)
    game = at_sea(args)
    args.state.sighted = { "burgunder" => true, "hornhering" => true } # neither big nor tiny
    args.state.log_best = 0

    kinds = jobs_over(game, args, 150).map { |job| job.kind }.uniq

    assert.false! kinds.include?(:big), "nothing over a metre has shown itself yet"
    assert.false! kinds.include?(:small)
    assert.false! kinds.include?(:rare)
    assert.false! kinds.include?(:family)
  end

  def test_a_deep_job_stays_above_where_he_has_been(args, assert)
    game = at_sea(args)
    sight_everything(args)
    args.state.log_best = 55

    deep = jobs_over(game, args, 300).select { |job| job.kind == :deep }

    assert.false! deep.empty?, "there are deep jobs for somebody who has been to 55 m"
    deep.each { |job| assert.true! job.count <= 55, "#{job.count} m asked of a 55 m diver" }
  end

  def test_a_biome_job_names_a_sea_on_the_chart(args, assert)
    game = at_sea(args)
    old_hand(args)

    jobs = jobs_over(game, args, 300).select { |job| job.kind == :biome }

    assert.false! jobs.empty?
    jobs.each do |job|
      assert.true! job.sector >= -6 && job.sector <= 8, "sector #{job.sector} is off the chart"
      assert.equal! game.world_at(job.sector).biome.name, job.subject, "and the sector it points at is that sea"
    end
  end

  def shot(key, quality: :gut, flock: 1, sector: 0, depth: 10, night: false)
    { key: key, quality: quality, flock: flock, day: 1, sector: sector, depth: depth, night: night }
  end

  def test_a_perfect_job_takes_nothing_less(args, assert)
    game = at_sea(args)
    job = Assignment.new(kind: :perfect, species_key: "burgunder", fee: 100)

    assert.false! game.shot_satisfies?(job, shot("burgunder", quality: :gut))
    assert.false! game.shot_satisfies?(job, shot("hornhering", quality: :perfekt))
    assert.true! game.shot_satisfies?(job, shot("burgunder", quality: :perfekt))
  end

  def test_a_big_job_wants_something_over_a_metre(args, assert)
    game = at_sea(args)
    job = Assignment.new(kind: :big, fee: 100)

    assert.false! game.shot_satisfies?(job, shot("burgunder"))
    assert.true! game.shot_satisfies?(job, shot("sandrochen"))
    assert.true! game.shot_satisfies?(job, shot("blauwal"))
  end

  def test_a_small_job_wants_something_tiny(args, assert)
    game = at_sea(args)
    job = Assignment.new(kind: :small, fee: 100)

    assert.false! game.shot_satisfies?(job, shot("burgunder"))
    assert.true! game.shot_satisfies?(job, shot("garnele"))
  end

  def test_a_family_job_wants_one_of_the_family(args, assert)
    game = at_sea(args)
    crabs = Assignment.new(kind: :family, subject: "floor", fee: 100)
    jellies = Assignment.new(kind: :family, subject: "drift", fee: 100)

    assert.true! game.shot_satisfies?(crabs, shot("hummer"))
    assert.false! game.shot_satisfies?(crabs, shot("mondqualle"))
    assert.true! game.shot_satisfies?(jellies, shot("mondqualle"))
  end

  def test_a_rare_job_wants_something_rare(args, assert)
    game = at_sea(args)
    job = Assignment.new(kind: :rare, fee: 100)

    assert.false! game.shot_satisfies?(job, shot("burgunder"))
    assert.true! game.shot_satisfies?(job, shot("schildkroete"))
  end

  def test_a_deep_job_wants_the_depth(args, assert)
    game = at_sea(args)
    job = Assignment.new(kind: :deep, count: 60, fee: 100)

    assert.false! game.shot_satisfies?(job, shot("burgunder", depth: 59))
    assert.true! game.shot_satisfies?(job, shot("burgunder", depth: 60))
  end

  def test_a_night_job_wants_the_dusk(args, assert)
    game = at_sea(args)
    job = Assignment.new(kind: :night, fee: 100)

    assert.false! game.shot_satisfies?(job, shot("burgunder", night: false))
    assert.true! game.shot_satisfies?(job, shot("burgunder", night: true))
  end

  def test_a_biome_job_wants_a_picture_from_that_sea(args, assert)
    game = at_sea(args)
    here = game.world_at(4).biome.name
    job = Assignment.new(kind: :biome, subject: here, sector: 4, fee: 100)
    elsewhere = (-8..12).find { |sector| game.world_at(sector).biome.name != here }

    assert.true! game.shot_satisfies?(job, shot("burgunder", sector: 4))
    assert.false! game.shot_satisfies?(job, shot("burgunder", sector: elsewhere))
  end

  # The one job that is about the whole card rather than a single frame.
  def test_a_variety_job_counts_different_animals_on_the_card(args, assert)
    game = at_sea(args)
    job = Assignment.new(kind: :variety, count: 3, fee: 100)

    args.state.film_roll = [shot("burgunder"), shot("hornhering")]
    assert.false! game.assignment_done?(job), "two are not three"

    args.state.film_roll << shot("scalarus", quality: :unscharf)
    assert.false! game.assignment_done?(job), "and a blurred third does not count"

    args.state.film_roll << shot("taschenkrebs")
    assert.true! game.assignment_done?(job)
  end

  # The star in the viewfinder: the frame that would finish the job.
  def test_the_third_animal_is_the_one_that_counts(args, assert)
    game = at_sea(args)
    job = Assignment.new(kind: :variety, count: 3, fee: 100)
    args.state.film_roll = [shot("burgunder"), shot("hornhering")]

    assert.false! game.shot_satisfies?(job, shot("burgunder")), "one he already has adds nothing"
    assert.true! game.shot_satisfies?(job, shot("taschenkrebs"))
  end

  def test_a_shot_remembers_how_deep_and_how_late(args, assert)
    game = at_sea(args)
    args.state.film_roll = []
    args.state.depth_y = WATERLINE_Y - 42 * PIXELS_PER_METRE
    args.state.energy = ENERGY_MAX * 0.1 # the day is nearly gone

    game.store_shot("burgunder", :gut)

    taken = args.state.film_roll.last
    assert.equal! taken[:depth], 42
    assert.equal! taken[:night], true
  end

  # One entry per species on the card, so the deepest and the latest of them is
  # what the card can prove.
  def test_a_second_frame_of_the_same_animal_keeps_the_better_claim(args, assert)
    game = at_sea(args)
    args.state.film_roll = []
    args.state.energy = ENERGY_MAX
    args.state.depth_y = WATERLINE_Y - 70 * PIXELS_PER_METRE
    game.store_shot("burgunder", :gut)
    args.state.depth_y = WATERLINE_Y - 20 * PIXELS_PER_METRE
    game.store_shot("burgunder", :gut)

    assert.equal! args.state.film_roll.length, 1
    assert.equal! args.state.film_roll.last[:depth], 70
  end

  def test_every_kind_of_job_can_be_said_out_loud(args, assert)
    game = at_sea(args)
    old_hand(args)
    room = Game::ASSIGNMENT_W - Game::ASSIGNMENT_PAD * 2
    tall = Game::ASSIGNMENT_H - Game::ASSIGNMENT_PAD * 2 - 24

    jobs_over(game, args, 300).uniq { |job| job.key }.each do |job|
      assert.false! game.assignment_text(job).empty?, "a #{job.kind} job has no words"
      assert.false! game.assignment_short(job).empty?, "a #{job.kind} job has no short form"
      assert.false! game.assignment_detail(job).empty?, "a #{job.kind} job does not say how"
      game.assignment_briefing(job).each do |line|
        width = args.gtk.calcstringbox(line[:text], line[:size] || 1)[0]
        assert.true! width <= room, "#{job.key}: \"#{line[:text]}\" is #{width.round} px in #{room}"
      end
      used = Game::ASSIGNMENT_HEAD_H +
             game.assignment_briefing(job).sum { |line| line[:gap] || Game::ASSIGNMENT_LINE_H }
      assert.true! used <= tall, "#{job.key}: the briefing runs #{used - tall} px past the bottom"
    end
  end

  def test_every_short_form_fits_the_boat_screen(args, assert)
    game = at_sea(args)
    old_hand(args)
    args.state.game_scene = "home_menu"
    room = game.menu_width - Game::MENU_PAD * 2 - 36

    jobs_over(game, args, 300).uniq { |job| job.key }.each do |job|
      label = "Tagesauftrag:  #{game.assignment_short(job)}"
      width = args.gtk.calcstringbox(label, 1)[0] + args.gtk.calcstringbox("[ T ]  ansehen", 1)[0]
      assert.true! width <= room, "\"#{label}\" plus the key needs #{width.round} px of #{room}"
    end
  end

  # --- what it pays ----------------------------------------------------------

  def test_it_pays_something_worth_the_detour(args, assert)
    game = at_sea(args)
    sight_everything(args)

    (1..20).each do |day|
      args.state.day = day
      args.state.assignment = nil
      fee = game.todays_assignment.fee
      assert.true! fee >= 40, "day #{day} pays #{fee}, which is not worth a dive"
      assert.true! fee <= 260, "day #{day} pays #{fee}, which beats a day's photography"
    end
  end

  # --- what satisfies it -----------------------------------------------------

  def roll_with(args, key, quality: :perfekt, flock: 1, sector: 0)
    args.state.film_roll = [{ key: key, quality: quality, flock: flock,
                              day: args.state.day, sector: sector }]
  end

  def job_of_kind(game, args, kind)
    (1..80).each do |day|
      args.state.day = day
      args.state.assignment = nil
      job = game.todays_assignment
      return job if job && job.kind == kind
    end
    nil
  end

  def test_a_species_job_wants_that_species(args, assert)
    game = at_sea(args)
    sight_everything(args)
    job = job_of_kind(game, args, :species)
    assert.false! job.nil?, "there is a plain species job in there somewhere"

    roll_with(args, job.species_key)
    assert.true! game.assignment_done?(job), "the animal it asked for is on the roll"

    other = Species::ALL.find { |s| s.key != job.species_key }
    roll_with(args, other.key)
    assert.false! game.assignment_done?(job), "something else is not that animal"
  end

  def test_a_flock_job_counts_the_group(args, assert)
    game = at_sea(args)
    sight_everything(args)
    job = job_of_kind(game, args, :flock)
    assert.false! job.nil?, "there is a group job in there somewhere"

    roll_with(args, job.species_key, flock: job.count - 1)
    assert.false! game.assignment_done?(job), "one short is not enough"
    roll_with(args, job.species_key, flock: job.count)
    assert.true! game.assignment_done?(job), "the full group counts"
  end

  def test_a_shore_job_wants_something_off_the_beach(args, assert)
    game = at_sea(args)
    sight_everything(args)
    job = job_of_kind(game, args, :shore)
    assert.false! job.nil?, "there is a beach job in there somewhere"

    shore = Species::ALL.find { |s| s.habitat == :shore }
    deep = Species::ALL.find { |s| s.habitat == :water }
    roll_with(args, deep.key)
    assert.false! game.assignment_done?(job), "a fish out in the water is not the beach"
    roll_with(args, shore.key)
    assert.true! game.assignment_done?(job), "a shore animal is"
  end

  def test_a_sector_job_wants_a_picture_taken_there(args, assert)
    game = at_sea(args)
    sight_everything(args)
    job = job_of_kind(game, args, :sector)
    assert.false! job.nil?, "there is a sector job in there somewhere"

    roll_with(args, Species::ALL.first.key, sector: job.sector + 1)
    assert.false! game.assignment_done?(job), "the wrong sector does not count"
    roll_with(args, Species::ALL.first.key, sector: job.sector)
    assert.true! game.assignment_done?(job), "a picture taken there does"
  end

  # A blurred frame is not a delivery. The magazine is buying a photograph.
  def test_a_blurred_frame_does_not_fill_an_assignment(args, assert)
    game = at_sea(args)
    sight_everything(args)
    job = job_of_kind(game, args, :species)

    roll_with(args, job.species_key, quality: :unscharf)
    assert.false! game.assignment_done?(job), "out of focus is not a delivery"
  end

  # --- handing it in ---------------------------------------------------------

  # At the boat, with the rest of the money. It is the tank that turns exposed
  # film into work delivered, so it is the tank that pays for the job.
  def test_developing_the_roll_pays_the_assignment(args, assert)
    game = at_sea(args)
    sight_everything(args)
    job = job_of_kind(game, args, :species)
    args.state.album = {}
    args.state.credits = 0
    roll_with(args, job.species_key)

    game.develop_film

    assert.true! args.state.credits >= job.fee,
                 "the job paid (#{args.state.credits} Cr against a #{job.fee} Cr fee)"
    assert.true! game.assignment_paid?, "and is marked as handed in"
  end

  def test_an_unfilled_assignment_pays_nothing(args, assert)
    game = at_sea(args)
    sight_everything(args)
    job = job_of_kind(game, args, :species)
    other = Species::ALL.find { |s| s.key != job.species_key && s.fee > 0 }
    args.state.album = { other.key => :perfekt } # so the photo itself earns nothing either
    args.state.credits = 0
    roll_with(args, other.key, quality: :gut)

    game.develop_film

    assert.equal! args.state.credits, 0, "nothing was owed"
    assert.false! game.assignment_paid?, "and nothing was handed in"
  end

  # Twice in a day is once too often: develop, go out, photograph the same fish
  # again, develop again.
  def test_an_assignment_is_only_paid_once_a_day(args, assert)
    game = at_sea(args)
    sight_everything(args)
    job = job_of_kind(game, args, :species)
    args.state.album = {}
    args.state.credits = 0

    roll_with(args, job.species_key)
    game.develop_film
    after_first = args.state.credits

    roll_with(args, job.species_key)
    game.develop_film

    assert.equal! args.state.credits - after_first, 0, "the second delivery paid nothing"
  end

  # And tomorrow is a fresh job, whether or not today's was done.
  def test_sleeping_brings_a_new_job(args, assert)
    game = at_sea(args, day: 4)
    sight_everything(args)
    before = game.todays_assignment.key
    args.state.assignment_paid_day = 4

    game.wake_up

    assert.false! game.assignment_paid?, "the new day is not handed in yet"
    assert.true! args.state.day == 5, "and it is a new day"
    fresh = game.todays_assignment
    assert.false! fresh.nil?, "with a job on it"
    assert.false! fresh.key == before && args.state.assignment_day != 5,
                  "rolled for the new day"
  end

  # --- what it says on screen ------------------------------------------------

  # Two rows in the same slot is one row nobody can read.
  def test_the_assignment_row_does_not_collide_with_the_boat_row(args, assert)
    game = at_sea(args)
    sight_everything(args)
    args.state.aboard = true

    slots = game.running_messages.map { |row| row[:slot] }
    assert.equal! slots.length, slots.uniq.length, "two messages want the same row"
  end

  def test_the_row_is_gone_once_the_job_is_handed_in(args, assert)
    game = at_sea(args)
    sight_everything(args)
    args.state.assignment_paid_day = args.state.day

    texts = game.running_messages.map { |row| row[:text] }
    assert.false! texts.any? { |t| t.include?("Auftrag") }, "nothing left to nag about"
  end

  # The star means "this counts", and it may only appear when it does.
  def test_the_viewfinder_marks_a_subject_that_counts(args, assert)
    game = at_sea(args)
    sight_everything(args)
    job = job_of_kind(game, args, :species)
    args.state.film_roll = []

    wanted = Species[job.species_key]
    other = Species::ALL.find { |s| s.key != job.species_key && s.fee > 0 }

    assert.equal! game.assignment_mark(wanted, 1, :perfekt), Game::ASSIGNMENT_MARK,
                  "the animal it asked for is marked"
    assert.equal! game.assignment_mark(other, 1, :perfekt), "",
                  "something else is not"
    assert.equal! game.assignment_mark(wanted, 1, :unscharf), "",
                  "and a blurred one would not count either"
  end

  # It has to survive a reload, or closing the game after handing in a job and
  # opening it again is a second fee for the same photograph.
  def test_a_handed_in_job_survives_a_reload(args, assert)
    game = at_sea(args, day: 6)
    sight_everything(args)
    args.state.assignment_paid_day = 6

    book = SaveFile.decode(game.encode_book)

    assert.equal! book[:assignment_paid_day], 6, "the save file remembers it"
  end

  # --- the window it gets to itself ------------------------------------------

  # T at the boat. A tab page had it before, three presses deep behind whatever
  # page you happened to leave open — the one thing you are supposed to plan the
  # day around should be one key away.
  def test_t_at_the_boat_opens_the_assignment(args, assert)
    game = at_sea(args)
    sight_everything(args)
    args.state.diver_global_x = game.boat_x
    args.state.game_scene = "area1"

    game.open_assignment

    assert.equal! args.state.game_scene, "assignment", "the window is up"
    assert.true! game.game_paused?, "and the sea is on hold behind it"
  end

  def test_it_closes_again_to_where_he_was(args, assert)
    game = at_sea(args)
    sight_everything(args)
    args.state.diver_global_x = game.boat_x
    game.open_assignment
    game.close_assignment

    assert.false! args.state.game_scene == "assignment", "closed"
  end

  # It is a briefing, not a menu: it may be read from the boat screen too, so
  # you do not have to back out of the hold to look at the job.
  def test_it_opens_from_the_boat_screen_as_well(args, assert)
    game = at_sea(args)
    sight_everything(args)
    args.state.diver_global_x = game.boat_x
    args.state.game_scene = "home_menu"

    game.open_assignment

    assert.equal! args.state.game_scene, "assignment"
  end

  # Away from the boat it stays shut — this is a thing you read at home.
  def test_it_does_not_open_out_at_sea(args, assert)
    game = at_sea(args)
    sight_everything(args)
    args.state.diver_global_x = game.boat_x + 4000
    args.state.game_scene = "area1"

    game.open_assignment

    assert.equal! args.state.game_scene, "area1", "not out here"
  end

  # What the briefing has to say. The fee is the reason to read it.
  def test_the_briefing_says_what_and_what_for(args, assert)
    game = at_sea(args)
    sight_everything(args)
    job = game.todays_assignment

    lines = game.assignment_briefing(job)

    assert.false! lines.empty?, "there is something written on it"
    assert.true! lines.any? { |line| line[:text].include?("Cr") }, "the fee is on it"
    assert.true! lines.any? { |line| line[:text] == game.assignment_text(job) },
                 "and what they actually want"
    lines.each do |line|
      assert.false! line[:text].to_s.strip.empty?, "no blank lines on a briefing"
    end
  end

  # The briefing tells you how to go about it, and for a sector that means a
  # bearing rather than a number: "sector -4" is not a place anybody can steer to.
  def test_a_sector_briefing_says_which_way_to_steer(args, assert)
    game = at_sea(args)
    sight_everything(args)
    job = job_of_kind(game, args, :sector)

    detail = game.assignment_detail(job)
    here = game.boat_sector
    if job.sector == here
      assert.true! detail.include?("Boot"), "it says he is already there"
    else
      way = job.sector < here ? "Westen" : "Osten"
      assert.true! detail.include?(way), "\"#{detail}\" does not say which way"
    end
  end

  # Measured against the window it is drawn in, for every job the game can set.
  # The briefing writes whole sentences — where an animal lives, which way to
  # steer — and it had no wrapping at all, so the long ones ran straight out
  # through the side of the panel.
  def test_no_briefing_line_runs_out_of_the_window(args, assert)
    game = at_sea(args)
    sight_everything(args)
    room = Game::ASSIGNMENT_W - Game::ASSIGNMENT_PAD * 2

    (1..40).each do |day|
      args.state.day = day
      args.state.assignment = nil
      job = game.todays_assignment

      game.assignment_briefing(job).each do |line|
        width = args.gtk.calcstringbox(line[:text], line[:size] || 1)[0]
        assert.true! width <= room,
                     "day #{day}: \"#{line[:text]}\" is #{width.round} px in a #{room} px window"
      end
    end
  end

  # Wrapping turns one line into three, so the other edge matters too: the whole
  # briefing has to end above the foot of the panel.
  def test_the_briefing_ends_above_the_bottom_of_the_window(args, assert)
    game = at_sea(args)
    sight_everything(args)

    (1..40).each do |day|
      args.state.day = day
      args.state.assignment = nil
      used = Game::ASSIGNMENT_HEAD_H +
             game.assignment_briefing.sum { |line| line[:gap] || Game::ASSIGNMENT_LINE_H }
      room = Game::ASSIGNMENT_H - Game::ASSIGNMENT_PAD * 2 - 24 # 24: the closing hint

      assert.true! used <= room,
                   "day #{day}: the briefing runs #{used - room} px past the bottom"
    end
  end

  # And the same for the line the boat screen carries on every page.
  def test_the_boat_screen_line_fits_its_strip(args, assert)
    game = at_sea(args)
    sight_everything(args)
    args.state.game_scene = "home_menu"
    room = game.menu_width - Game::MENU_PAD * 2 - 36

    (1..40).each do |day|
      args.state.day = day
      args.state.assignment = nil
      job = game.todays_assignment
      label = "Tagesauftrag:  #{game.assignment_short(job)}"
      key = "[ T ]  ansehen"
      width = args.gtk.calcstringbox(label, 1)[0] + args.gtk.calcstringbox(key, 1)[0]

      assert.true! width <= room,
                   "day #{day}: \"#{label}\" plus the key needs #{width.round} px of #{room}"
    end
  end

  # The band across the boat screen is gone: the job belongs on the deck, where
  # the keys are, and its history belongs on a page. A strip on every page was a
  # third place saying the same thing.
  def test_there_is_no_band_across_the_boat_screen(args, assert)
    game = at_sea(args)
    sight_everything(args)

    assert.false! game.respond_to?(:render_assignment_band), "no band left"
    assert.equal! game.body_top, game.menu_top - Game::MENU_BAR_H - 14,
                  "and the body has everything under the tabs"
  end

  # A new morning has to say so. Waking up at the boat with a fresh job and no
  # word about it is how you get to the evening having done the wrong thing.
  def test_waking_up_announces_the_new_job(args, assert)
    game = at_sea(args, day: 3)
    sight_everything(args)
    args.state.diver_global_x = game.boat_x

    game.wake_up

    note = game.running_messages.find { |row| row[:text].include?("Tagesauftrag") }
    assert.false! note.nil?, "the morning says there is one"
  end

  # Landing the job is a moment, not a state. It said "Auftrag im Kasten" from
  # the shutter until the tank, which on a long dive is most of the dive — and a
  # line that is always there is a line nobody reads.
  def test_the_landed_note_is_a_moment_not_a_banner(args, assert)
    game = at_sea(args)
    sight_everything(args)
    job = job_of_kind(game, args, :species)
    args.state.diver_global_x = game.boat_x + 4000 # out at sea, not at the boat
    args.state.assignment_note_at = nil
    roll_with(args, job.species_key)
    game.note_assignment_landed

    assert.false! game.running_messages.find { |r| r[:text].include?("Kasten") }.nil?,
                  "it says so when it happens"

    args.state.assignment_landed_at -= Game::ASSIGNMENT_NOTE_TICKS + 1
    assert.true! game.running_messages.find { |r| r[:text].include?("Kasten") }.nil?,
                 "and not for the rest of the dive"
  end

  # It is announced once. Photographing a second thing that also fits must not
  # start the announcement over.
  def test_landing_it_twice_only_announces_it_once(args, assert)
    game = at_sea(args)
    sight_everything(args)
    job = job_of_kind(game, args, :species)
    roll_with(args, job.species_key)

    game.note_assignment_landed
    first = args.state.assignment_landed_at
    args.state.assignment_landed_at -= 100
    game.note_assignment_landed

    assert.equal! args.state.assignment_landed_at, first - 100,
                  "the second one did not reset the clock"
  end

  def test_the_morning_note_goes_away_again(args, assert)
    game = at_sea(args, day: 3)
    sight_everything(args)
    args.state.diver_global_x = game.boat_x
    game.wake_up

    args.state.assignment_note_at -= Game::ASSIGNMENT_NOTE_TICKS + 1
    note = game.running_messages.find { |row| row[:text].include?("neuen Tagesauftrag") }
    assert.true! note.nil?, "it is not still up an hour later"
  end

  # --- the card over the boat ------------------------------------------------

  def at_the_boat(args)
    game = at_sea(args)
    sight_everything(args)
    args.state.diver_global_x = game.boat_x
    args.state.aboard = false
    args.state.game_scene = "area1"
    game
  end

  # The job is a thing you do here, so it belongs in the list of things you do
  # here — that list is the deck, not a page of records.
  def test_the_deck_offers_the_assignment(args, assert)
    game = at_the_boat(args)

    action = game.deck_actions.find { |a| a[:id] == :job }

    assert.false! action.nil?, "the deck names it"
    assert.equal! action[:key], "T", "and says which key"
    assert.true! action[:title].include?("Tagesauftrag")
  end

  def test_the_deck_says_when_the_job_is_done(args, assert)
    game = at_the_boat(args)
    args.state.assignment_paid_day = args.state.day

    action = game.deck_actions.find { |a| a[:id] == :job }
    assert.true! action[:note].include?("Erledigt"), "no point sending him to read it again"
  end

  # T opens the briefing from the deck, and shutting it puts you back on the
  # deck rather than in the water beside the boat.
  def test_the_briefing_opened_from_the_deck_closes_back_onto_it(args, assert)
    game = at_the_boat(args)
    game.toggle_home_menu(true)

    game.deck_action(:job)
    assert.equal! args.state.game_scene, "assignment"

    game.close_assignment
    assert.equal! args.state.game_scene, "home_menu"
  end

  # A fee is money, and money on this boat comes in whole credits. Half of an
  # odd fee is a fraction in this Ruby, and the deck said "Honorar 87.5 Cr".
  def test_every_fee_is_a_whole_number(args, assert)
    game = at_sea(args)
    sight_everything(args)

    (1..120).each do |day|
      args.state.day = day
      args.state.assignment = nil
      job = game.todays_assignment
      next unless job

      assert.equal! job.fee, job.fee.to_i, "day #{day}, #{job.kind}: #{job.fee} Cr"
    end
  end

  # --- the record of finished ones -------------------------------------------

  def test_finishing_a_job_writes_it_down(args, assert)
    game = at_sea(args, day: 5)
    sight_everything(args)
    job = job_of_kind(game, args, :species)
    args.state.album = {}
    roll_with(args, job.species_key)

    game.develop_film
    entry = game.assignment_log.first

    assert.false! entry.nil?, "it is written down"
    assert.equal! entry[:day], args.state.day
    assert.equal! entry[:fee], job.fee
    assert.false! entry[:text].to_s.strip.empty?, "with what it was"
  end

  def test_the_record_survives_a_reload(args, assert)
    game = at_sea(args, day: 5)
    sight_everything(args)
    args.state.assignment_log = [{ day: 4, fee: 130, text: "3 × Rotflosser" }]

    book = SaveFile.decode(game.encode_book)

    assert.equal! book[:assignment_log].length, 1, "the file kept it"
    assert.equal! book[:assignment_log].first[:text], "3 × Rotflosser",
                  "including what the job actually said"
    assert.equal! book[:assignment_log].first[:fee], 130
  end

  # Newest first, and bounded: a career is open-ended, the save file is not.
  def test_the_record_is_recent_and_bounded(args, assert)
    game = at_sea(args)
    sight_everything(args)
    args.state.assignment_log = []

    (1..Game::ASSIGNMENT_LOG_MAX + 6).each do |day|
      args.state.day = day
      args.state.assignment = nil
      game.record_assignment(game.todays_assignment)
    end

    log = game.assignment_log
    assert.equal! log.length, Game::ASSIGNMENT_LOG_MAX, "it stops growing"
    assert.true! log.first[:day] > log.last[:day], "newest first"
  end

  # Five tabs at the old width are wider than the panel they sit in — the last
  # one hung out over the right edge and through the "[ Tab ] blättert" hint.
  def test_the_jobs_page_is_a_tab_again(args, assert)
    ids = Game::BOAT_PAGES.map { |page| page[:id] }

    assert.true! ids.include?(:jobs), "the record has a page"
    assert.false! ids.include?(:job), "and it is not the old briefing page"
  end

  # --- where the sector on a shot comes from ---------------------------------

  # store_shot merges by species, so the sector has to travel with the shot it
  # belongs to — otherwise "a picture from sector -5" is unanswerable the moment
  # you photograph the same fish twice.
  def test_a_shot_remembers_where_it_was_taken(args, assert)
    game = at_sea(args)
    args.state.film_roll = []
    args.state.diver_global_x = IslandWorld.centre_x(-5)

    game.store_shot(Species::ALL.first.key, :gut, 1)

    assert.equal! args.state.film_roll.first[:sector], -5, "it knows where he stood"
  end
end
