# The deck: the first page of the boat's screen, and the place where the things
# you do at the boat are done. Reopens Game.
#
# They used to be a card hanging over her in the water — a title and seven
# lines of "[ X ]  something", in a box that grew a line with every feature
# until it covered the boat it was about. Now going aboard is a place: what the
# day is and what it wants of you on the left, the boat herself in the middle,
# and everything she answers to on the right, each with room to say what it
# does.
class Game
  DECK_GAP = 22
  DECK_INSET = 22
  DECK_HEAD = 58      # the box's heading and the air under it
  DECK_ROW_H = 74
  DECK_ROW_GAP = 12
  DECK_BOAT_SCALE = 7
  DECK_GOLD = [236, 226, 150]
  DECK_GREEN = [180, 214, 180]
  DECK_BLUE = [176, 214, 236]

  # What she answers to, top to bottom. `live` is whether pressing it would do
  # anything — a dead one stays in its place, dimmed, so the list never shifts
  # under a thumb that has learned where things are.
  def deck_actions
    used = camera_used
    carried = state.inventory.length
    job = todays_assignment
    [
      { id: :photos, key: "F", title: "Fotos abladen", ink: DECK_GOLD, live: used > 0,
        note: used > 0 ? "#{used} auf der Speicherkarte" : "Die Speicherkarte ist leer" },
      { id: :job, key: "T", title: "Tagesauftrag", ink: boat_card_assignment_ink, live: !job.nil?,
        note: job ? deck_job_note : "Heute liegt nichts an" },
      { id: :store, key: "I", title: "Alles einlagern", ink: DECK_BLUE, live: carried > 0,
        note: carried > 0 ? "#{carried} #{carried == 1 ? "Fundstück" : "Fundstücke"} im Rucksack" : "Der Rucksack ist leer" },
      { id: :sail, key: "E", title: "Ablegen", ink: DECK_GOLD, live: true,
        note: "#{BOAT_FUEL} Cr Sprit je Sektor" },
      { id: :sleep, key: "S", title: "Schlafen", ink: DECK_GREEN, live: true,
        note: "Tag #{state.day} beenden" },
      { id: :quit, key: "Q", title: "Spiel beenden", ink: MENU_DIM_INK, live: true,
        note: "Bis zum nächsten Mal" },
    ]
  end

  def deck_job_note
    return "Erledigt und bezahlt" if assignment_paid?
    return "Im Kasten — abladen" if assignment_done?

    "Was das Magazin heute will"
  end

  # The page as rectangles: three columns, and a row per action in the third.
  # Kept apart from the drawing so a test can see an overlap, which it cannot
  # in a list of labels.
  def deck_layout
    left = menu_left + MENU_PAD
    bottom = body_bottom + 10
    h = body_top - bottom
    w = (menu_width - MENU_PAD * 2 - DECK_GAP * 2).idiv(3)
    columns = (0..2).map { |i| { x: left + i * (w + DECK_GAP), y: bottom, w: w, h: h } }

    actions = columns[2]
    top = actions[:y] + actions[:h] - DECK_HEAD
    rows = []
    deck_actions.each_with_index do |_action, i|
      rows << { x: actions[:x] + 14, y: top - (i + 1) * DECK_ROW_H - i * DECK_ROW_GAP,
                w: actions[:w] - 28, h: DECK_ROW_H }
    end
    { today: columns[0], boat: columns[1], actions: actions, rows: rows }
  end

  # --- doing them ---------------------------------------------------------------

  # T is not here: the briefing opens and shuts on the same key, in one place
  # (update_assignment_key), and that place already listens on this screen.
  DECK_KEYS = { photos: :f, store: :i, sail: :e, sleep: :s, quit: :q }

  def update_deck
    return unless state.game_scene == "home_menu" && deck_page?

    keys = inputs.keyboard.key_down
    id = DECK_KEYS.keys.find { |action| keys.send(DECK_KEYS[action]) }
    deck_action(id) if id
  end

  # The state changes on their own, so they are testable without faking keys.
  def deck_action(id)
    case id
    when :photos then unload_from_the_deck
    when :job then open_assignment
    when :store then store_items
    when :sail then cast_off_from_the_deck
    when :sleep then sleep_at_boat
    when :quit then quit_game
    end
  end

  # The prints come up as they always do, and when they have been looked at he
  # is back on the deck he pressed the key on, not in the water beside it.
  def unload_from_the_deck
    return if camera_used.zero?

    develop_at_the_boat
    state.darkroom_return = "home_menu" if state.game_scene == "darkroom"
  end

  # Out of the screen and to the wheel in one press. The press is remembered:
  # at the wheel E drops the anchor, and update_sailing reads the keys later in
  # this same tick.
  def cast_off_from_the_deck
    resume_scene
    board_boat
    state.cast_off_at = Kernel.tick_count
  end

  def just_cast_off?
    state.cast_off_at == Kernel.tick_count
  end

  # --- drawing it ---------------------------------------------------------------

  def render_deck_page
    layout = deck_layout
    render_deck_today(layout[:today])
    render_deck_boat(layout[:boat])
    render_deck_actions(layout[:actions], layout[:rows])
  end

  def deck_label(x, y, text, size, ink, alpha = 255)
    outputs.labels << { x: x, y: y, text: text, size_enum: size, vertical_alignment_enum: 2,
                        r: ink[0], g: ink[1], b: ink[2], a: alpha }
  end

  def deck_rule(x, y, w)
    outputs.sprites << { x: x, y: y, w: w, h: 1, r: MENU_ACCENT[0], g: MENU_ACCENT[1],
                         b: MENU_ACCENT[2], a: 60, path: :solid }
  end

  # The day, what it asks of you, and what you came aboard carrying.
  def render_deck_today(box)
    render_box(box[:x], box[:y], box[:w], box[:h], "Heute")
    x = box[:x] + DECK_INSET
    room = box[:w] - DECK_INSET * 2
    y = box[:y] + box[:h] - DECK_HEAD - 6

    deck_label(x, y, "Tag #{state.day}  ·  #{DAY_NAMES[time_of_day]}", 4, MENU_INK)
    y -= 62

    deck_label(x, y, "Tagesauftrag", 0, MENU_DIM_INK)
    y -= 30
    job = todays_assignment
    if job
      wrap_text(assignment_text(job), room, 1, 3).each do |line|
        deck_label(x, y, line, 1, MENU_INK)
        y -= 30
      end
      y -= 6
      state_text, ink = assignment_state_line(job)
      wrap_text(state_text, room, 0, 2).each do |line|
        deck_label(x, y, line, 0, ink)
        y -= 26
      end
      deck_label(x, y, "Honorar #{job.fee} Cr", 0, CREDIT_INK)
    else
      deck_label(x, y, "Heute liegt nichts an.", 1, MENU_DIM_INK)
    end
    y -= 44

    deck_rule(x, y, room)
    y -= 18
    deck_label(x, y, "Kamera", 0, MENU_DIM_INK)
    y -= 30
    used = camera_used
    deck_label(x, y, "#{used} von #{film_capacity} Speicherplätzen belegt", 0,
               used >= film_capacity ? MENU_WARN : MENU_INK)
    y -= 44

    deck_rule(x, y, room)
    y -= 18
    deck_label(x, y, "Fundstücke", 0, MENU_DIM_INK)
    y -= 30
    deck_label(x, y, "Rucksack  #{state.inventory.length} / #{INVENTORY_MAX}", 0,
               inventory_full? ? MENU_WARN : MENU_INK)
    y -= 26
    deck_label(x, y, "Lager  #{state.stash.length}", 0, MENU_INK)
  end

  # Herself, whose she is and where she lies — and the two things she mends
  # while you are aboard.
  def render_deck_boat(box)
    render_box(box[:x], box[:y], box[:w], box[:h], "Dein Boot")
    middle = box[:x] + box[:w] / 2
    top = box[:y] + box[:h] - DECK_HEAD

    sprite = BOAT_SPRITE
    w = sprite[:w] * DECK_BOAT_SCALE
    h = sprite[:h] * DECK_BOAT_SCALE
    outputs.sprites << { x: middle - w / 2, y: top - 34 - h, w: w, h: h, path: sprite[:path] }

    y = top - 34 - h - 40
    outputs.labels << { x: middle, y: y, text: diver_name, size_enum: 3, alignment_enum: 1,
                        vertical_alignment_enum: 2, r: MENU_INK[0], g: MENU_INK[1], b: MENU_INK[2] }
    y -= 40
    outputs.labels << { x: middle, y: y, text: deck_mooring, size_enum: 0, alignment_enum: 1,
                        vertical_alignment_enum: 2,
                        r: MENU_DIM_INK[0], g: MENU_DIM_INK[1], b: MENU_DIM_INK[2] }

    x = box[:x] + DECK_INSET
    room = box[:w] - DECK_INSET * 2
    y -= 62
    render_deck_gauge(x, y, room, repairing_suit? ? "Anzug — wird repariert" : "Anzug",
                      state.suit / SUIT_MAX.to_f, SUIT_COLOR, repairing_suit?)
    render_deck_gauge(x, y - 62, room, "Energie", state.energy / ENERGY_MAX.to_f, ENERGY_COLOR, false)
  end

  # Where she is moored: the sector, and the sea it lies in.
  def deck_mooring
    "Sektor #{boat_sector}  ·  #{world_at(boat_sector).biome.name}"
  end

  DECK_GAUGE_H = 14

  def render_deck_gauge(x, y, w, label, ratio, color, blink)
    ratio = 0 if ratio < 0
    ratio = 1 if ratio > 1
    unless blink && !Kernel.tick_count.idiv(30).even?
      deck_label(x, y, label, 0, blink ? MENU_WARN : MENU_DIM_INK)
    end
    outputs.sprites << { x: x, y: y - 28 - DECK_GAUGE_H, w: w, h: DECK_GAUGE_H,
                         r: 9, g: 22, b: 36, path: :solid }
    outputs.sprites << { x: x, y: y - 28 - DECK_GAUGE_H, w: w * ratio, h: DECK_GAUGE_H,
                         r: color[0], g: color[1], b: color[2], path: :solid }
  end

  def render_deck_actions(box, rows)
    render_box(box[:x], box[:y], box[:w], box[:h], "An Bord")
    deck_actions.each_with_index do |action, i|
      render_deck_action(rows[i], action)
    end
  end

  # How far into its row an action's words begin: past the key.
  def deck_text_inset(action)
    16 + keycap_w(action[:key]) + 16
  end

  # One thing she answers to: the key, what it is called, and under that what
  # it will do just now.
  def render_deck_action(row, action)
    alpha = action[:live] ? 255 : 110
    outputs.sprites << { x: row[:x], y: row[:y], w: row[:w], h: row[:h],
                         r: 24, g: 54, b: 82, a: action[:live] ? 255 : 150, path: :solid }
    middle = row[:y] + row[:h] / 2
    render_keycap(row[:x] + 16, middle, action[:key], alpha)
    x = row[:x] + deck_text_inset(action)
    ink = action[:ink]
    outputs.labels << { x: x, y: middle + 15, text: action[:title], size_enum: 2,
                        vertical_alignment_enum: 1, r: ink[0], g: ink[1], b: ink[2], a: alpha }
    outputs.labels << { x: x, y: middle - 17, text: action[:note], size_enum: 0,
                        vertical_alignment_enum: 1,
                        r: MENU_DIM_INK[0], g: MENU_DIM_INK[1], b: MENU_DIM_INK[2], a: alpha }
  end
end
