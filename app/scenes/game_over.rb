class Game
  def game_over_tick
    if fire_input? || touch_began? # a key, or a tap on a phone
      state.game_scene = "area1" # restart at the surface, mirroring a fresh start
      reset_game
      return
    end

    render_ending_sea
    render_ending_card
  end

  DEATH_CAUSES = [:eaten, :drowned, :crushed, :taken].freeze

  ENDING_VEIL = 70           # how much of the evening is taken off the picture
  ENDING_INSET = 44          # the card's own margin
  ENDING_HEAD_SIZE = 10
  ENDING_TEXT_SIZE = 2
  ENDING_LINE_H = 32
  ENDING_ROW_H = 30
  ENDING_TAB = 132           # where the ledger's second column starts
  ENDING_WARM = [236, 226, 150]
  ENDING_RULE = [232, 150, 110]
  ENDING_KEPT = [150, 206, 160]

  # The sea he was brought back to: the game's own, parked beside the boat,
  # with the hour it is. This screen was a blood-red card, which is how a game
  # says that you are dead — and nobody is. He is put back at the surface for
  # it (the round that follows starts there anyway), or the view would be cut
  # for a diver still down where it went wrong.
  def render_ending_sea
    spawn_at_surface
    render_boat_horizon
    outputs.sprites << { x: 0, y: 0, w: grid.w, h: grid.h, r: MENU_BG[0], g: MENU_BG[1], b: MENU_BG[2],
                         a: ENDING_VEIL, path: :solid }
  end

  # Under the horizon, where the picture is only water: the boat and the sky
  # stay clear above it.
  def ending_card
    { x: 220, y: 48, w: 840, h: 372 }
  end

  def ending_text_width
    ending_card[:w] - ENDING_INSET * 2
  end

  def render_ending_card
    card = ending_card
    render_box(card[:x], card[:y], card[:w], card[:h], nil)
    x = card[:x] + ENDING_INSET
    y = card[:y] + card[:h] - 26

    ending_label(x, y, "Zurück an Bord", 0, ENDING_WARM)
    y -= 30
    ending_label(x, y, death_heading, ENDING_HEAD_SIZE, MENU_INK)
    y -= 56
    outputs.sprites << { x: x, y: y, w: 64, h: 3, r: ENDING_RULE[0], g: ENDING_RULE[1], b: ENDING_RULE[2],
                         path: :solid }
    y -= 18
    death_lines.each do |line|
      ending_label(x, y, line, ENDING_TEXT_SIZE, MENU_INK)
      y -= ENDING_LINE_H
    end
    y -= 14
    [["Verloren", ending_lost, MENU_WARN], ["Behalten", ending_kept, ENDING_KEPT]].each do |title, what, ink|
      ending_label(x, y, title, 0, ink)
      ending_label(x + ENDING_TAB, y, what, 0, MENU_DIM_INK)
      y -= ENDING_ROW_H
    end

    render_ending_way_on(x, card[:y] + 42)
  end

  def ending_label(x, y, text, size, ink)
    outputs.labels << { x: x, y: y, text: text, size_enum: size, r: ink[0], g: ink[1], b: ink[2] }
  end

  # The way on. Always there — it blinked once, and was missing from half of
  # every second — and breathing rather than flashing: there is no hurry.
  def render_ending_way_on(x, y)
    alpha = 205 + (50 * Math.sin(Kernel.tick_count / 24.0)).to_i
    w = render_keycap(x, y, "LEERTASTE", alpha)
    outputs.labels << { x: x + w + 14, y: y + 1, text: "Neuer Tauchgang", size_enum: 0,
                        vertical_alignment_enum: 1,
                        r: MENU_INK[0], g: MENU_INK[1], b: MENU_INK[2], a: alpha }
  end

  def counted(number, one, many)
    "#{number} #{number == 1 ? one : many}"
  end

  # What the round took: the card in the camera, and whatever he was carrying.
  def ending_lost
    photos = (state.film_roll || []).length
    found = (state.inventory || []).length
    lost = photos.zero? ? "die leere Speicherkarte" : "die Speicherkarte mit #{counted(photos, "Foto", "Fotos")}"
    found.zero? ? lost : "#{lost}, #{counted(found, "Fundstück", "Fundstücke")} aus dem Rucksack"
  end

  # ... and what it did not, which is everything that was already aboard.
  def ending_kept
    "Artenbuch, Lager und #{state.credits.to_i} Cr"
  end

  # One word for how it ended. It said "GAME OVER" over every one of them,
  # which was left from the time the diver died and contradicted the sentence
  # right underneath: he is back on deck, the pictures are not.
  def death_heading
    case state.death_cause
    when :drowned then "Aufgetaucht"
    when :crushed then "Druck verloren"
    when :taken then "Losgelassen"
    else "Verjagt"
    end
  end

  # The sentence, broken where the card ends. It was drawn as one label and
  # ran out of both sides of the screen.
  def death_lines
    wrap_text(death_message, ending_text_width, ENDING_TEXT_SIZE)
  end

  # What went wrong, and how you got out of it.
  #
  # These used to end with you dead — eaten, drowned, crushed. The round already
  # takes the only thing that hurts (the undeveloped film), so killing the diver
  # on top of it was a second punishment for the same mistake, and a harsher
  # story than the game tells anywhere else. The sea here is dangerous, not
  # cruel: something goes badly, somebody or something gets you back to the
  # boat, and the pictures are what you pay with.
  def death_message
    case state.death_cause
    when :drowned then "Die Luft war weg. Du bist hochgetrieben, hustend, aber " \
                       "an Bord — und die Speicherkarte ist im Wasser geblieben."
    when :crushed then "Der Anzug hat aufgegeben. Du bist gerade noch " \
                       "hochgekommen; die Kamera hat es nicht überstanden."
    when :taken then "Etwas hat dich in die Tiefe gezogen und wieder losgelassen. " \
                     "Du weißt nicht, warum. Die Speicherkarte ist hin."
    else "Der Hai hat dich erwischt. Eine Schule Delfine hat ihn verjagt und " \
         "dich zum Schiff zurückgebracht — deine Fotos sind leider hinüber."
    end
  end
end
