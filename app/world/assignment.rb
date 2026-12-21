# One job, of the kind a magazine rings up with. Not a quest log — a single
# thing somebody wants today, and tomorrow they want something else.
#
# It exists because the Artenbuch can only ask one question, and it asks it
# once: have you got this animal yet. That is collecting, and collecting runs
# out — the pages you have are the pages you have, and the ones you have not are
# the ones you cannot reach yet. An assignment asks a different question, one
# that is worth answering again on a day when the book has nothing left to give:
# not "have you got it" but "can you get it today".
#
# The kinds are deliberately answerable from things the game already knows about
# a photograph: which animal, how many, how sharp, where, how deep and how late
# in the day. The first four asked about the animal and the place; the rest ask
# about *properties* — something big, something rare, something from the kelp —
# so the same day's job can be done three different ways, and which way is up
# to him.
#
# count is whatever number the kind needs: animals in a flock, different
# animals on a card, metres of depth. subject is its word: a family of animals
# (a habitat, as Species has it) or the name of a sea.
class Assignment
  attr_reader :kind, :species_key, :count, :sector, :subject, :fee

  def initialize(kind:, fee:, species_key: nil, count: 1, sector: 0, subject: nil)
    @kind = kind
    @fee = fee
    @species_key = species_key
    @count = count
    @sector = sector
    @subject = subject
  end

  # Identity for a test and for the save file's sake — two assignments with the
  # same key are the same job.
  def key
    "#{@kind}:#{@species_key}:#{@count}:#{@sector}:#{@subject}"
  end

  def species
    @species_key && Species[@species_key]
  end
end

class Game
  # What the day's job pays. The scale is set against the shop rather than
  # against a photograph: the cheapest thing on Andi's shelf is 150 Cr, so a good
  # assignment is a decent step towards a bottle and a poor one is pocket money.
  # It is not meant to out-earn a dive's worth of new pages — the book is still
  # the living, this is the overtime.
  ASSIGNMENT_BASE = 60
  ASSIGNMENT_SEED = 5150
  # A group asked for is a group that has to exist: the roster's schooling sizes
  # run 6/5/4/3/2, so asking for more than a species goes about in would be a job
  # nobody can do (Species#shoal).
  ASSIGNMENT_FLOCK_MIN = 2

  # Today's job. Rolled from the world seed and the day number, so it costs the
  # save file nothing at all — the day *is* the assignment, and a book reloaded
  # on the same morning gets the same call.
  #
  # Memoised per day rather than per session: the roll walks the roster, and this
  # is asked once a frame by the HUD.
  def todays_assignment
    if state.assignment && state.assignment_day == state.day
      return state.assignment
    end

    state.assignment_day = state.day
    state.assignment = roll_assignment
  end

  # The pool is filtered by what he has actually met, so the job is always one he
  # could go and do. Shore and sector jobs need nothing from the roster at all,
  # which is what a diver on his first morning is left with.
  def roll_assignment
    rng = world_rng(ASSIGNMENT_SEED + state.day.to_i * 31)
    pool = assignment_pool(rng)
    pool[(rng.float * pool.length).to_i] || pool.first
  end

  def assignment_pool(rng)
    known = assignable_species
    pool = [shore_assignment(rng), sector_assignment(rng),
            variety_assignment(rng, known), night_assignment, biome_assignment(rng),
            deep_assignment(rng)]
    pool.concat(property_assignments(rng, known))
    unless known.empty?
      pick = known[(rng.float * known.length).to_i]
      pool << Assignment.new(kind: :species, species_key: pick.key,
                             fee: species_assignment_fee(pick))
      schooling = known.select { |s| s.shoal >= ASSIGNMENT_FLOCK_MIN }
      unless schooling.empty?
        shoaler = schooling[(rng.float * schooling.length).to_i]
        count = ASSIGNMENT_FLOCK_MIN + (rng.float * (shoaler.shoal - ASSIGNMENT_FLOCK_MIN + 1)).to_i
        count = shoaler.shoal if count > shoaler.shoal
        pool << Assignment.new(kind: :flock, species_key: shoaler.key, count: count,
                               fee: flock_assignment_fee(shoaler, count))
      end
    end
    pool.compact
  end

  BIG_CM = 100  # "something big" is longer than a metre,
  SMALL_CM = 10 # ... "something tiny" shorter than ten centimetres
  # The families a job may ask for, by the habitat the roster files them under.
  FAMILIES = %w[floor sessile drift].freeze
  DEEP_STEPS = [30, 50, 70, 90, 110].freeze # metres a deep job may name

  # Jobs about what kind of animal it is. Each only once he has seen one that
  # would do, the same rule the species jobs keep: it is always a job he knows
  # how to go and do.
  def property_assignments(rng, known)
    jobs = []
    sharp = known[(rng.float * known.length).to_i]
    if sharp
      jobs << Assignment.new(kind: :perfect, species_key: sharp.key,
                             fee: cap(ASSIGNMENT_BASE + 20 + (sharp.fee * 3).idiv(2)))
    end
    jobs << Assignment.new(kind: :big, fee: cap(ASSIGNMENT_BASE + 50)) if known.any? { |s| s.size_cm >= BIG_CM }
    jobs << Assignment.new(kind: :small, fee: cap(ASSIGNMENT_BASE + 25)) if known.any? { |s| tiny?(s) }
    jobs << Assignment.new(kind: :rare, fee: cap(ASSIGNMENT_BASE + 90)) if known.any? { |s| s.rarity == :rare }
    families = FAMILIES.select { |family| known.any? { |s| s.habitat.to_s == family } }
    unless families.empty?
      family = families[(rng.float * families.length).to_i]
      jobs << Assignment.new(kind: :family, subject: family, fee: cap(ASSIGNMENT_BASE + 25))
    end
    jobs
  end

  def tiny?(species)
    species.size_cm > 0 && species.size_cm < SMALL_CM
  end

  # Different animals on one card. Three is a thing anybody can do on his first
  # morning; more than that is asked once the book shows he knows where to look.
  def variety_assignment(rng, known)
    most = 3 + known.length.idiv(6)
    most = 6 if most > 6
    count = 3 + (rng.float * (most - 2)).to_i
    count = most if count > most
    Assignment.new(kind: :variety, count: count, fee: cap(ASSIGNMENT_BASE + count * 18))
  end

  # Anything at all, as long as the light was going when he took it.
  def night_assignment
    Assignment.new(kind: :night, fee: cap(ASSIGNMENT_BASE + 45))
  end

  # A sea on his chart, and the nearest sector of it to steer for. Not the sea
  # the boat is lying in — that would be a job done from the ladder.
  def biome_assignment(rng)
    west = (state.charted_west || -CHART_START).to_i
    east = (state.charted_east || CHART_START).to_i
    here = boat_sector
    home = world_at(here).biome.name
    seas = {}
    (west..east).each do |sector|
      name = world_at(sector).biome.name
      next if name == home
      seas[name] = sector if seas[name].nil? || (sector - here).abs < (seas[name] - here).abs
    end
    names = seas.keys.sort
    return nil if names.empty?

    name = names[(rng.float * names.length).to_i]
    Assignment.new(kind: :biome, subject: name, sector: seas[name], fee: cap(ASSIGNMENT_BASE + 35))
  end

  # A depth he has already been to — never one the job would have to teach him.
  def deep_assignment(rng)
    steps = DEEP_STEPS.select { |metres| metres <= state.log_best.to_i }
    roll = rng.float
    return nil if steps.empty?

    metres = steps[(roll * steps.length).to_i]
    Assignment.new(kind: :deep, count: metres, fee: cap(ASSIGNMENT_BASE + metres))
  end

  # Seen it, and it is a thing a photograph can be of — the kraken is a rumour
  # that never lands on film, so nobody may be sent after it.
  def assignable_species
    seen = state.sighted || {}
    Species::ALL.select { |s| seen[s.key] && s.fee > 0 }
  end

  def species_assignment_fee(species)
    cap(ASSIGNMENT_BASE + species.fee)
  end

  def flock_assignment_fee(species, count)
    cap(ASSIGNMENT_BASE + species.fee + count * 18)
  end

  def shore_assignment(_rng)
    Assignment.new(kind: :shore, fee: cap(ASSIGNMENT_BASE + 30))
  end

  # Somewhere he has already been, or one step past the edge of the chart — the
  # same reach the boat has, so a sector job is never a place he cannot get to.
  def sector_assignment(rng)
    west = (state.charted_west || -CHART_START).to_i
    east = (state.charted_east || CHART_START).to_i
    span = east - west
    pick = west + (rng.float * (span + 1)).to_i
    Assignment.new(kind: :sector, sector: pick, fee: cap(ASSIGNMENT_BASE + 40))
  end

  def cap(fee)
    return 40 if fee < 40
    return 260 if fee > 260

    fee
  end

  # Is it on the roll? Asked of the exposed film rather than of the Artenbuch,
  # which is what makes drowning cost the assignment as well as the pictures —
  # the magazine is buying a photograph, and a photograph you did not bring home
  # is not one.
  def assignment_done?(job = todays_assignment)
    return false unless job

    (state.film_roll || []).any? { |shot| shot_satisfies?(job, shot) }
  end

  # A blurred frame is never a delivery, whatever it is of.
  def shot_satisfies?(job, shot)
    return false if shot[:quality] == :unscharf

    species = Species[shot[:key]]
    case job.kind
    when :species then shot[:key] == job.species_key
    when :flock   then shot[:key] == job.species_key && (shot[:flock] || 1) >= job.count
    when :shore   then species&.habitat == :shore
    when :sector  then shot[:sector] == job.sector
    when :perfect then shot[:key] == job.species_key && shot[:quality] == :perfekt
    when :big     then !species.nil? && species.size_cm >= BIG_CM
    when :small   then !species.nil? && tiny?(species)
    when :family  then species&.habitat.to_s == job.subject
    when :rare    then species&.rarity == :rare
    when :deep    then shot[:depth].to_i >= job.count
    when :night   then shot[:night] == true
    when :biome   then world_at(shot[:sector].to_i).biome.name == job.subject
    when :variety then sharp_on_the_card(shot[:key]).length >= job.count
    else false
    end
  end

  # The different animals the card holds a usable frame of, with this one added:
  # a variety job is the one question asked of the card rather than of a frame,
  # so the frame that satisfies it is whichever one completes the set.
  def sharp_on_the_card(key)
    keys = (state.film_roll || []).reject { |shot| shot[:quality] == :unscharf }.map { |shot| shot[:key] }
    keys << key
    keys.uniq
  end

  # The light is going: evening or night, the last third of the day.
  def dusk?
    time_of_day == :abend || time_of_day == :nacht
  end

  # Handed in already today? Kept as the day it was paid rather than as a flag,
  # so it clears itself at the turn of the day and needs nothing in wake_up.
  def assignment_paid?
    state.assignment_paid_day == state.day
  end

  # Called by the tank. Pays once: develop, swim out, photograph the same fish
  # again and develop a second time, and the magazine does not pay twice for the
  # one job it asked for.
  def settle_assignment
    return 0 if assignment_paid?

    job = todays_assignment
    return 0 unless job && assignment_done?(job)

    state.assignment_paid_day = state.day
    state.assignment_earned = job.fee
    record_assignment(job)
    job.fee
  end

  # How many finished jobs a book keeps. A career is open-ended and the file is
  # a text file read on every load, so the list is the recent past rather than
  # the whole of it — enough to look back over a fortnight's work.
  ASSIGNMENT_LOG_MAX = 24

  # The done ones, newest first. Kept because a job you finished and were paid
  # for otherwise leaves no trace at all: the credits go into one pile with
  # everything else, and by the evening there is nothing to show that Tuesday had
  # you photographing a school of six in the dark.
  def record_assignment(job)
    state.assignment_log ||= []
    state.assignment_log.unshift({ day: state.day, fee: job.fee,
                                   text: assignment_short(job), kind: job.kind })
    state.assignment_log = state.assignment_log.first(ASSIGNMENT_LOG_MAX)
  end

  def assignment_log
    state.assignment_log || []
  end

  # What the job says out loud. German, like everything the game says.
  def assignment_text(job = todays_assignment)
    return "" unless job

    case job.kind
    when :species then "Ein Bild von: #{job.species.name}"
    when :flock   then "#{job.count} × #{job.species.name} auf einem Bild"
    when :shore   then "Etwas vom Strand — was oben an Land lebt"
    when :sector  then "Eine Aufnahme aus Sektor #{job.sector}"
    when :perfect then "Ein perfektes Bild von: #{job.species.name}"
    when :big     then "Etwas Großes — länger als ein Meter"
    when :small   then "Etwas Winziges — kleiner als zehn Zentimeter"
    when :family  then FAMILY_TEXT[job.subject] || ""
    when :rare    then "Etwas Seltenes"
    when :variety then "#{job.count} verschiedene Arten auf einer Speicherkarte"
    when :deep    then "Eine Aufnahme aus #{job.count} m Tiefe oder mehr"
    when :night   then "Eine Aufnahme in der Dämmerung"
    when :biome   then "Ein Bild #{BIOME_FROM[job.subject] || job.subject}"
    else ""
    end
  end

  FAMILY_TEXT = { "floor" => "Etwas mit Panzer und Beinen",
                  "sessile" => "Etwas, das festgewachsen ist",
                  "drift" => "Eine Qualle" }.freeze
  FAMILY_SHORT = { "floor" => "ein Krebstier", "sessile" => "etwas Festgewachsenes",
                   "drift" => "eine Qualle" }.freeze
  # "Out of the kelp", "off the reef": German wants a different preposition for
  # nearly every sea.
  BIOME_FROM = { "Sandbank" => "von der Sandbank", "Kelpwald" => "aus dem Kelpwald",
                 "Riff" => "vom Riff", "Wrack" => "vom Wrack", "Tiefsee" => "aus der Tiefsee",
                 "Blauwasser" => "aus dem Blauwasser", "Quallenfeld" => "aus dem Quallenfeld" }.freeze

  # The short form, for the line that has to share the screen with the sea.
  def assignment_short(job = todays_assignment)
    return "" unless job

    case job.kind
    when :species then job.species.name
    when :flock   then "#{job.count} × #{job.species.name}"
    when :shore   then "etwas vom Strand"
    when :sector  then "Sektor #{job.sector}"
    when :perfect then "#{job.species.name}, perfekt"
    when :big     then "etwas über 1 m"
    when :small   then "etwas unter 10 cm"
    when :family  then FAMILY_SHORT[job.subject] || ""
    when :rare    then "etwas Seltenes"
    when :variety then "#{job.count} verschiedene Arten"
    when :deep    then "tiefer als #{job.count} m"
    when :night   then "ein Bild in der Dämmerung"
    when :biome   then "etwas #{BIOME_FROM[job.subject] || job.subject}"
    else ""
    end
  end
end
