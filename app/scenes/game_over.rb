class Game
  def game_over_tick
    if fire_input? || touch_began? # a key, or a tap on a phone
      state.game_scene = "area1" # restart at the surface, mirroring a fresh start
      reset_game
      return
    end

    cx = grid.w / 2
    lines = death_lines

    # dark backdrop + a subtly darker band behind the text, as deep as the text
    outputs.sprites << { x: 0, y: 0, w: grid.w, h: grid.h, r: 40, g: 14, b: 16, path: :solid }
    band_bottom = ENDING_TEXT_Y - lines.length * ENDING_LINE_H - 24
    outputs.sprites << { x: 0, y: band_bottom, w: grid.w, h: 540 - band_bottom,
                         r: 55, g: 18, b: 20, path: :solid }
    # accent line under the heading
    rule = $gtk.calcstringbox(death_heading, ENDING_HEAD_SIZE)[0] + 60
    outputs.sprites << { x: cx - rule / 2, y: 446, w: rule, h: 3, r: 205, g: 95, b: 82, path: :solid }

    labels = []
    labels << {
      x: cx, y: 520, text: death_heading,
      size_enum: ENDING_HEAD_SIZE, alignment_enum: 1,
      r: 242, g: 228, b: 224,
    }
    lines.each_with_index do |line, i|
      labels << {
        x: cx, y: ENDING_TEXT_Y - i * ENDING_LINE_H, text: line,
        size_enum: ENDING_TEXT_SIZE, alignment_enum: 1,
        r: 236, g: 198, b: 193,
      }
    end
    # gentle blink so the restart prompt draws the eye
    if Kernel.tick_count.idiv(30).even?
      labels << {
        x: cx, y: 170, text: "Drücke LEERTASTE, um es nochmal zu versuchen",
        size_enum: 2, alignment_enum: 1,
        r: 228, g: 182, b: 178,
      }
    end

    outputs.labels << labels
  end

  DEATH_CAUSES = [:eaten, :drowned, :crushed, :taken].freeze

  ENDING_HEAD_SIZE = 24
  ENDING_TEXT_SIZE = 5
  ENDING_TEXT_Y = 424
  ENDING_LINE_H = 42
  ENDING_TEXT_W = 900 # the widest a line of the sentence may run

  # One word for how it ended. It said "GAME OVER" over every one of them,
  # which was left from the time the diver died and contradicted the sentence
  # right underneath: he is back on deck, the pictures are not.
  def death_heading
    case state.death_cause
    when :drowned then "AUFGETAUCHT"
    when :crushed then "DRUCK VERLOREN"
    when :taken then "LOSGELASSEN"
    else "VERJAGT"
    end
  end

  # The sentence, broken where the panel ends. It was drawn as one label and
  # ran out of both sides of the screen.
  def death_lines
    wrap_text(death_message, ENDING_TEXT_W, ENDING_TEXT_SIZE)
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
