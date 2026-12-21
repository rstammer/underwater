# What survives closing the game: the Artenbuch, what you have laid eyes on, and
# the name you dive under. Deliberately *not* the round — a dive is a dive, and
# losing an undeveloped film is the whole reason developing it means anything.
#
# A line-based format rather than anything clever, because it has to survive the
# roster changing under it. A species that no longer exists is skipped on the way
# in; one that has been added since is simply absent, which is the same as never
# having seen it. Nothing here can make the game refuse to start.
#
#   name Kins Klausky
#   album burgunder perfekt
#   sighted laternentraeger
#   stash bottle 3
#
# Pure: encoding and decoding never touch the filesystem, so they are testable
# without writing over anybody's real book (Game#save_book does the I/O).
class SaveFile
  # The single file everybody had before there were slots. Kept only so it can
  # be adopted into slot one on the first run (Game#adopt_legacy_book); nothing
  # writes to it any more.
  PATH = "artenbuch.txt"
  # Five books, at names that are known rather than discovered. Listing a
  # directory is not something to lean on in the browser build, where this all
  # lives in the IndexedDB — and an index file saying which slots exist is one
  # more thing that can drift from the truth. A slot that reads back empty is an
  # empty slot, and that is the whole of it.
  SLOTS = 5

  def self.path_for(slot)
    "book_#{slot}.txt"
  end
  # Where it goes when the suite is running. Running the tests must never cost
  # the person running them the book they collected — and it did exactly that
  # once: a sighting inside a test wrote straight over the real file, because
  # saving happens the moment a species is first seen. tmp/ is gitignored.
  TEST_PATH = "tmp/artenbuch_under_test.txt"
  QUALITIES = { "unscharf" => :unscharf, "gut" => :gut, "perfekt" => :perfekt }

  # Counters that are simply written as "key n" and read back the same way, all
  # of them optional. Listed once so adding another is a word in a list rather
  # than three edits that have to agree.
  # Kit is career, so it travels with the book. Levels rather than values: a
  # ladder that grows a rung later still reads an old save correctly, and a
  # level nobody has bought is simply absent (COUNTERS only writes what is > 0).
  COUNTERS = ["credits", "dives", "best", "sold", "earned", "day", "energy",
              "day_earned", "day_species", "day_deepest", "day_sold",
              "gear_film", "gear_air", "gear_suit", "gear_mask", "gear_fins",
              "shop_met", "kraken_met",
              # Which day's assignment has been paid for. The assignment itself
              # is rolled from the seed and the day, so it needs no storing —
              # but whether it has been handed in does, or shutting the game
              # after delivering one is a second fee for the same photograph.
              "assignment_paid_day"]

  def self.encode(name:, album:, sighted:, seed: nil, stash: [], flocks: {},
                  boat_x: nil, charted_west: nil, charted_east: nil,
                  assignment_log: [], photos: [], **counters)
    lines = []
    lines << "name #{name.strip}" if name && !name.strip.empty?
    lines << "seed #{seed}" if seed
    # Where the boat is moored. Its own line rather than one of the counters,
    # because the counters only write what is above zero and a boat sailed west
    # sits at a negative x — as a counter it would quietly come home overnight.
    lines << "boat #{boat_x.round}" if boat_x
    # The chart, for the same reason and with the same catch: west is negative.
    if charted_west || charted_east
      lines << "charted #{charted_west.to_i} #{charted_east.to_i}"
    end
    COUNTERS.each do |key|
      value = counters[key.to_sym]
      lines << "#{key} #{value}" if value && value > 0
    end
    # The boat's hold, as one line per kind. Written as counts rather than one
    # line per tin can, because a hold can hold rather a lot of tin cans.
    (stash || []).uniq.each do |kind|
      lines << "stash #{kind} #{stash.count { |stored| stored == kind }}"
    end
    # Finished jobs, newest first, one per line: day, fee, then the wording.
    # The text is written out rather than rebuilt from the seed, because what a
    # job *said* is the point of keeping it — and re-rolling an old day would
    # give the wrong answer the moment the roster or the pool changes.
    (assignment_log || []).each do |done|
      lines << "job #{done[:day].to_i} #{done[:fee].to_i} #{done[:text]}"
    end
    (album || {}).each { |key, quality| lines << "album #{key} #{quality}" }
    # The biggest school of a species brought home. One fish is not a school, so
    # it is never written — which keeps the file the same size as before for
    # anybody who has not photographed one.
    (flocks || {}).each { |key, count| lines << "flock #{key} #{count}" if count.to_i > 1 }
    # Documented implies seen, so those keys don't need saying twice.
    (sighted || {}).each_key do |key|
      lines << "sighted #{key}" unless album && album.key?(key)
    end
    (photos || []).each { |photo| lines << photo_line(photo) }
    lines.join("\n")
  end

  # A photograph on one line: what it is of and how it came out, when and where,
  # the size of the frame, and then every animal in it as key,x,y,w,h,flipped.
  #
  #   photo burgunder perfekt 1 4 -2 30 140 95 burgunder,38,31,64,32,0
  def self.photo_line(photo)
    bodies = photo[:bodies].map do |body|
      [body[:key], body[:x], body[:y], body[:w], body[:h], body[:flip] ? 1 : 0].join(",")
    end
    ["photo", photo[:key], photo[:quality], photo[:flock], photo[:day], photo[:sector],
     photo[:depth], photo[:w], photo[:h], bodies.join(";")].join(" ")
  end

  # Nil for anything that cannot be drawn any more: a species that has left the
  # roster, a frame with no size, a line cut short. An animal nobody knows any
  # more is taken out of an otherwise good picture.
  def self.read_photo(parts)
    return nil if parts.length < 10
    return nil unless known?(parts[1]) && QUALITIES.key?(parts[2])
    return nil unless parts[7].to_i > 0 && parts[8].to_i > 0

    bodies = parts[9].split(";").map { |body| body.split(",") }.select do |body|
      body.length == 6 && known?(body[0]) && body[3].to_i > 0 && body[4].to_i > 0
    end
    return nil if bodies.empty?

    { key: parts[1], quality: QUALITIES[parts[2]], flock: parts[3].to_i,
      day: parts[4].to_i, sector: parts[5].to_i, depth: parts[6].to_i,
      w: parts[7].to_i, h: parts[8].to_i,
      bodies: bodies.map do |body|
        { key: body[0], x: body[1].to_i, y: body[2].to_i,
          w: body[3].to_i, h: body[4].to_i, flip: body[5] == "1" }
      end }
  end

  def self.decode(text)
    book = blank
    return book if text.nil?

    text.split("\n").each { |line| read_line(book, line.strip.split(" ")) }
    book
  end

  def self.read_line(book, parts)
    case parts[0]
    when "name"
      book[:name] = parts[1..-1].join(" ")
    when *COUNTERS
      book[parts[0].to_sym] = parts[1].to_i if parts[1].to_i > 0
    when "stash"
      # A kind that no longer exists is dropped, the same as a retired species.
      book[:stash].concat([parts[1]] * parts[2].to_i) if Game::ITEM_KINDS.include?(parts[1])
    when "job"
      return if parts.length < 4

      book[:assignment_log] << { day: parts[1].to_i, fee: parts[2].to_i,
                                 text: parts[3..-1].join(" ") }
    when "charted"
      book[:charted_west] = parts[1].to_i
      book[:charted_east] = parts[2].to_i
    when "boat"
      # No line means a book from before the boat could be moved, which is a
      # boat that never left its first mooring.
      book[:boat_x] = parts[1].to_i
    when "seed"
      # A book written before seas had seeds simply hasn't got this line, and
      # that is not an error — it gets a fresh sea.
      book[:seed] = parts[1].to_i if parts[1].to_i > 0
    when "album"
      return unless known?(parts[1]) && QUALITIES.key?(parts[2])

      book[:album][parts[1]] = QUALITIES[parts[2]]
      book[:sighted][parts[1]] = true
    when "flock"
      return unless known?(parts[1]) && parts[2].to_i > 1

      book[:flocks][parts[1]] = parts[2].to_i
      book[:sighted][parts[1]] = true
    when "sighted"
      book[:sighted][parts[1]] = true if known?(parts[1])
    when "photo"
      photo = read_photo(parts)
      book[:photos] << photo if photo
    end
  end

  def self.known?(key)
    !key.nil? && !Species[key].nil?
  end

  # Nothing worth carrying over — so the title has nothing to offer to continue.
  def self.empty?(book)
    book.nil? || (book[:album].empty? && book[:sighted].empty?)
  end

  def self.blank
    book = { name: "", album: {}, sighted: {}, flocks: {}, seed: nil, stash: [],
             assignment_log: [], photos: [],
             boat_x: Game::SURFACE_BOAT_X,
             charted_west: -Game::CHART_START, charted_east: Game::CHART_START }
    COUNTERS.each { |key| book[key.to_sym] = 0 }
    # A day starts at one, and "no energy written" has to stay tellable from
    # "worn out": nil means a fresh morning, 0 means he has nothing left.
    book[:day] = 1
    book[:energy] = nil
    book
  end
end
