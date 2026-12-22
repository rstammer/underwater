# The boat as she lies in the water: her picture, the horizon every screen
# outside the water is built on, and the card over her while you are
# alongside. Reopens Game. Moving her is sailing.rb; her screens are
# scenes/deck.rb and scenes/home_menu.rb.
class Game
  BOAT_HINT_W = 460

  BOAT_SPRITE = { path: "sprites/decor/boat.png", w: 41, h: 20 }
  # The same boat with her ladder hauled in, for when she is making way — one
  # trailing over the side at seven pixels a tick is a ladder somebody is about
  # to lose. Same size, so nothing but the path changes.
  BOAT_UNDERWAY_SPRITE = { path: "sprites/decor/boat_underway.png", w: 41, h: 20 }

  def render_home_boat
    return unless home_visible?
    return if boat_behind_island?

    render_wake
    outputs.sprites << home_boat
  end

  # The view every screen outside the water is built on: the game's own sea, its
  # own renderer, parked beside the boat and high enough to hold the horizon.
  #
  # It is the reason those screens look like the game rather than like title
  # cards — an abstract gradient behind a menu is somebody else's picture. Only
  # the camera moves; the diver is floating at the surface, so submerged_visible?
  # is false and the sea floor stays out of it, which is the clean horizon this
  # wants. HORIZON is where the waterline lands on screen, and menus hang their
  # own layout off it.
  HORIZON = 470
  BOAT_VIEW_X = 380 # how far right of the boat the camera looks, so it sits left

  def render_boat_horizon
    state.camera_x = boat_x - CAMERA_ANCHOR_X + BOAT_VIEW_X
    state.camera_y = WATERLINE_Y - HORIZON
    render_world
  end

  # The diver's home: a small boat bobbing on the waterline over the starting
  # waterline wherever it is moored (state.boat_x). The diver spawns beside it.
  # boat_x is her *middle*, hence the anchor. It used to be her left edge, which
  # is only ever a corner of a picture and not a place a boat is — everything
  # measuring against her (how close counts as home, whether an island is across
  # her) was quietly out by half a hull.
  #
  # She is drawn pointing the way she was last driven. The motor is at her stern
  # in the drawing, so turning the picture round is what keeps it there instead
  # of leaving her steaming along backwards.
  def home_boat
    scale = 4
    bob = Math.sin(Kernel.tick_count / 45.0) * 4
    {
      x: boat_x - state.camera_x,
      y: WATERLINE_Y - 20 + bob - state.camera_y, # hull and ladder reach into the water
      w: BOAT_SPRITE[:w] * scale,
      h: BOAT_SPRITE[:h] * scale,
      anchor_x: 0.5,
      flip_horizontally: boat_heading.negative?,
      path: state.aboard ? BOAT_UNDERWAY_SPRITE[:path] : BOAT_SPRITE[:path],
    }
  end

  # A little card over the boat while you're alongside it: this is home, and this
  # is what home does for you. Only shown when you're actually there, so it reads
  # as the boat talking rather than as a permanent caption. The card is anchored
  # by its *top* and grows downward, so adding lines can never push it off the top
  # of the screen; the repair line shows (blinking) only while the suit is
  # actually being patched up.
  # Before the first dive the card carries the story instead of the actions —
  # same card, same place, so the opening is something the boat says rather than
  # a screen to click past.
  BOAT_TAG_W = 300

  # Wide for the lines at the wheel, narrow for the tag that asks you aboard.
  def boat_hint_width
    state.aboard ? BOAT_HINT_W : BOAT_TAG_W
  end

  def render_boat_hint
    render_boat_card(boat_action_lines, boat_hint_width,
                     boat_x - state.camera_x,
                     WATERLINE_Y + 210 - state.camera_y)
  end

  # Under way the card has one job — say how to stop and what stopping costs.
  # The list of things you can do at a moored boat is not a list you can act on
  # while you are steering it.
  def sailing_lines
    sectors = ((boat_x - state.boarded_x.to_i).abs / SCREEN_WIDTH.to_f).round
    [{ text: "Unterwegs", size: 2, color: [232, 244, 252] },
     { text: "←  →   steuern", size: 0, color: [150, 198, 224] },
     { text: "[ E ]  hier ankern", size: 0, color: [232, 226, 150] },
     { text: "Sprit bisher: #{sectors * BOAT_FUEL} Cr",
       size: 0, color: [232, 202, 150] }]
  end

  # In the water she only asks you aboard. Everything she answers to is on
  # the deck (app/scenes/deck.rb) — this used to be the list of it, a card that
  # had grown to cover the boat it hung over.
  def boat_action_lines
    return sailing_lines if state.aboard

    lines = [{ text: "Dein Boot", size: 2, color: [232, 244, 252] }]
    lines << { text: "Anzug wird repariert", size: 0, color: [232, 202, 150], blink: true } if repairing_suit?
    lines << { text: "[ L ]  an Bord gehen", size: 0, color: [232, 226, 150] }
    lines
  end

  # The colour the job is named in on the deck: its own state is worth a
  # glance, since a job already delivered is not something to go and read.
  def boat_card_assignment_ink
    return [180, 214, 180] if assignment_paid?
    return [232, 226, 150] if assignment_done?

    [150, 198, 224]
  end

  # Anchored rather than pinned to the boat: the shop uses the same card, over
  # its own hut. It hangs *down* from `top` so a long card can never run off the
  # upper edge of the screen.
  def render_boat_card(lines, width, x, top)
    pad = 16
    height = pad + 12
    lines.each { |line| height += boat_line_height(line) }

    left = x - width / 2

    outputs.sprites << { x: left, y: top - height, w: width, h: height,
                         r: 18, g: 42, b: 66, a: 220, path: :solid }
    outputs.sprites << { x: left, y: top - 3, w: width, h: 3,
                         r: 120, g: 190, b: 220, a: 190, path: :solid }

    ly = top - pad
    lines.each do |line|
      unless line[:blink] && !Kernel.tick_count.idiv(30).even? # blink: dark half of the cycle
        outputs.labels << { x: x, y: ly, text: line[:text], size_enum: line[:size],
                            alignment_enum: 1, vertical_alignment_enum: 2,
                            r: line[:color][0], g: line[:color][1], b: line[:color][2] }
      end
      ly -= boat_line_height(line)
    end
  end

  def boat_line_height(line)
    line[:size] >= 2 ? 34 : 26
  end

  # The boat only patches the suit up when there's damage to mend.
  def repairing_suit?
    state.suit < SUIT_MAX
  end
end
