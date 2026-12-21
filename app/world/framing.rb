# Taking the picture, as an act rather than a query. Reopens Game.
#
# It used to be one keypress: F asked the sea for the nearest creature in front
# of you and graded the answer by how far away it was. Two things were wrong
# with that. It was not a skill — you swam up and pressed. And a photo was *one
# animal*, so "two fish in one frame" or "a yellow fish" were not hard to ask
# for, they were impossible: there was no picture to ask about, only a subject.
#
# So a photo is a **crop** now. Hold the shutter and a frame opens wide and
# closes steadily for as long as you hold it; let go and whatever is inside it
# is the photograph. The skill is composition — get the animal large, whole and
# centred, and (for a species shot) alone.
#
# The zoom runs one way on purpose. An oscillating frame would be a quick-time
# event — "release on the green" — and the sea already has a skill worth having
# in the shy fish, where the animal behaves and you respond. Closing steadily
# means the only question is *when it fits*, which is a thing about the picture
# rather than about your reflexes. Overshoot and you clip the animal, which is a
# real photographic mistake and reads as one.
#
# The frame is a mode of its own (prototype, see issue #15). A press of F opens
# it, and from then on he hangs still in the water and the stick moves the
# *frame*: composing is separated from positioning, and a fish below him can be
# photographed at all. Holding F closes the frame, letting go is the picture,
# and the mode stays open for the next one until ESC. Opening and closing the
# mode cost nothing — film is spent by the shutter, so practising is free.
class Game
  FRAME_WIDE = 620       # px across at its widest — room for a whale or a school
  FRAME_OPEN = 360       # ... what it opens at, which suits one fish better
  FRAME_TIGHT = 70       # ... and the tightest it will close to
  FRAME_CLOSE = 4.2      # px per tick it closes. About two seconds end to end
  FRAME_ASPECT = 0.68    # a picture, not a square
  FRAME_AHEAD = 90       # px in front of him the frame opens — he shoots forwards
  FRAME_AIM = 4.5        # px per tick the frame moves under the stick, at full tilt
  FRAME_EASE = 0.12      # how soon it gets there, and how soon it stops: it has weight
  FRAME_WIDEN = 4.2      # px per tick the sprint key opens it again, up to FRAME_WIDE
  FRAME_EDGE = 40        # how near the edge of the screen its middle may go

  def framing?
    !!state.framing
  end

  def reset_framing
    state.framing = false
    state.frame_closing = false
    state.frame_w = FRAME_OPEN
  end

  # Held, not tapped: the whole mechanic is the difference between the two.
  def shutter_held?
    inputs.keyboard.key_held.f || (state.touch_pressed || []).include?(:photo)
  end

  # A press is the key going down, not the key being down: the press that opens
  # the mode must not start closing the frame, or every way in would be the
  # first second of a photograph.
  def update_framing
    held = shutter_held?
    pressed = held && !state.shutter_down
    state.shutter_down = held

    unless framing?
      return unless pressed

      return state.film_left > 0 ? open_frame : refuse_camera
    end

    aim_frame
    state.frame_closing = true if pressed
    return unless state.frame_closing

    held ? close_frame : release_shutter
  end

  def open_frame
    state.framing = true
    state.frame_closing = false
    state.frame_w = FRAME_OPEN
    state.frame_dx = state.direction == :left ? -FRAME_AHEAD : FRAME_AHEAD
    state.frame_dy = 0
    state.frame_vx = 0
    state.frame_vy = 0
  end

  REFUSE_TICKS = 120
  NO_SOUND = "sounds/no.wav" # written by tools/make_sound_effects.rb

  # No room left for a picture: the camera stays down and says why. Coming up
  # anyway would be a mode in which nothing can be done.
  def refuse_camera
    state.camera_refused_at = Kernel.tick_count
    outputs.sounds << NO_SOUND
  end

  def camera_refused?
    !!state.camera_refused_at && Kernel.tick_count - state.camera_refused_at <= REFUSE_TICKS
  end

  # The stick, while the mode is open. The frame has weight: it takes a moment
  # to get going and a moment to stop, which is what lets it be set down on a
  # fish instead of jumping past it. It is kept on the screen — you photograph
  # what you can see — and he turns to face whatever it is on.
  def aim_frame
    want_x = (will_right? ? 1 : 0) - (will_left? ? 1 : 0)
    want_y = (will_up? ? 1 : 0) - (will_down? ? 1 : 0)
    state.frame_vx = eased_speed(state.frame_vx || 0, want_x)
    state.frame_vy = eased_speed(state.frame_vy || 0, want_y)

    reach = CAMERA_ANCHOR_X - FRAME_EDGE
    height = diver_height_on_screen
    state.frame_dx = (state.frame_dx + state.frame_vx).clamp(-reach, reach)
    state.frame_dy = (state.frame_dy + state.frame_vy).clamp(FRAME_EDGE - height,
                                                             SCREEN_HEIGHT - FRAME_EDGE - height)
    state.direction = state.frame_dx < 0 ? :left : :right if state.frame_dx.abs >= 1
    widen_frame if will_sprint? && !state.frame_closing
  end

  # Towards full tilt while the stick is over, towards rest once it is not —
  # and properly at rest in the end, not creeping along at a thousandth of a px.
  def eased_speed(speed, want)
    speed += (want * FRAME_AIM - speed) * FRAME_EASE
    want.zero? && speed.abs < 0.05 ? 0 : speed
  end

  # The sprint key, which has nothing else to do while he hangs still: it opens
  # the frame back out, for the animals and the schools the opening size cuts.
  def widen_frame
    state.frame_w += FRAME_WIDEN
    state.frame_w = FRAME_WIDE if state.frame_w > FRAME_WIDE
  end

  def close_frame
    state.frame_w -= FRAME_CLOSE
    state.frame_w = FRAME_TIGHT if state.frame_w < FRAME_TIGHT
  end

  # Let go without shooting. Costs nothing — film is spent by the shutter.
  def cancel_framing
    reset_framing
  end

  # How far up the screen he is, which is what the frame's room above and below
  # him hangs on. Where the view has not found him yet — the tick he is put
  # somewhere new — the frame is given the room it would have around the middle.
  def diver_height_on_screen
    height = state.camera_y ? state.depth_y - state.camera_y : -1
    height.between?(0, SCREEN_HEIGHT) ? height : SCREEN_HEIGHT / 2
  end

  # The shot first, *then* the viewfinder shuts. The other way round reset the
  # frame to its widest before take_photo ever looked at it, so every photograph
  # came out as the wide-open shot however carefully it had been composed — and
  # the composition worked perfectly right up to the moment it was used.
  #
  # The mode stays open afterwards, open again and where he left it: the next
  # picture is usually of the same animal. Unless that was the last one there
  # was room for — then the camera goes down by itself.
  def release_shutter
    take_photo
    state.frame_closing = false
    state.frame_w = FRAME_OPEN
    reset_framing if state.film_left <= 0
  end

  # Where the camera is pointed, in world coordinates. Ahead of him rather than
  # on him: you photograph what you are facing, and a frame centred on the diver
  # would put him in his own pictures.
  def frame_rect
    w = state.frame_w || FRAME_OPEN
    h = w * FRAME_ASPECT
    ahead = state.direction == :left ? -FRAME_AHEAD : FRAME_AHEAD
    dx = framing? ? state.frame_dx : ahead
    dy = framing? ? state.frame_dy : 0
    { x: state.diver_global_x + dx - w / 2, y: state.depth_y + dy - h / 2, w: w, h: h }
  end

  # Everything that could be *in* a picture, as bodies rather than points. Read
  # off each animal's own to_h, because that is where it is actually drawn — a
  # rect worked out separately would drift from the sprite the moment either
  # changed.
  def framed_bodies
    offset = world_index * SCREEN_WIDTH
    list = creatures_in_view.map do |creature|
      sprite = creature.to_h
      { species: creature.species, flip: sprite[:flip_horizontally],
        rect: { x: offset + sprite[:x], y: sprite[:y], w: sprite[:w], h: sprite[:h] } }
    end
    if shark_present?
      list << { species: Species["schattenhai"],
                rect: state.shark.hitbox(offset + state.dark_shark.x, state.dark_shark.y) }
    end
    list << { species: whale_species, rect: whale_rect } if whale_present? && whale_species
    list
  end

  # What the picture came out as. A plain report rather than a grade, so the
  # grading can change — and so a later assignment ("two fish", "something over
  # a metre") can ask its own questions of the same numbers instead of needing
  # its own machinery.
  def frame_report(rect = frame_rect)
    inside = framed_bodies.select { |body| body[:rect].intersect_rect?(rect) }
    return nil if inside.empty?

    # The biggest thing in the picture is what the picture is of.
    subject = inside.max_by { |body| body[:rect][:w] * body[:rect][:h] }
    # ... and its own kind, whole in the frame, are the picture with it. Whole is
    # part of the definition rather than a check afterwards: a school with one
    # animal sliced by the edge is a school of one fewer, and counting it would
    # let you be paid for fish you did not fit in.
    kin = inside.select do |body|
      body[:species].key == subject[:species].key && whole_in?(body[:rect], rect)
    end
    box = bounding_box(kin)
    { species: subject[:species],
      fill: frame_fill(subject[:rect], rect),
      whole: whole_in?(subject[:rect], rect),
      centred: frame_centring(subject[:rect], rect),
      company: inside.length - 1,
      flock: kin.length,
      strays: inside.count { |body| body[:species].key != subject[:species].key },
      flock_fill: box ? frame_span(box, rect) : 0.0,
      flock_centred: box ? frame_centring(box, rect) : 1.0 }
  end

  def bounding_box(bodies)
    return nil if bodies.empty?

    rects = bodies.map { |body| body[:rect] }
    x = rects.map { |rect| rect[:x] }.min
    y = rects.map { |rect| rect[:y] }.min
    { x: x, y: y,
      w: rects.map { |rect| rect[:x] + rect[:w] }.max - x,
      h: rects.map { |rect| rect[:y] + rect[:h] }.max - y }
  end

  # How much of the frame the group spans, on whichever axis runs out first. 1.0
  # is a frame closed exactly onto them.
  #
  # Deliberately *not* the area fraction the single animal is judged by, and the
  # reason is arithmetic rather than taste: a rank of fish is mostly the water
  # between them, so the most area a group can ever fill falls as the group grows
  # — measured, 0.78 for a pair against 0.42 for six. One threshold on area would
  # therefore make a big school ungradeable while a pair walked it. A span reads
  # the same for two fish and for nine, and it says the thing a photographer
  # would say: fill the frame with them.
  def frame_span(body, rect)
    across = body[:w] / rect[:w].to_f
    down = body[:h] / rect[:h].to_f
    across > down ? across : down
  end

  def frame_fill(body, rect)
    (body[:w] * body[:h]) / (rect[:w] * rect[:h]).to_f
  end

  # Nothing hanging out of the edge. This is the thing the old distance rule
  # could not say at all: it held that nearer is always better, which is how a
  # thirty-metre whale broke it.
  def whole_in?(body, rect)
    body[:x] >= rect[:x] && body[:y] >= rect[:y] &&
      body[:x] + body[:w] <= rect[:x] + rect[:w] &&
      body[:y] + body[:h] <= rect[:y] + rect[:h]
  end

  # 0 dead centre, 1 at the corner.
  def frame_centring(body, rect)
    dx = (body[:x] + body[:w] / 2) - (rect[:x] + rect[:w] / 2)
    dy = (body[:y] + body[:h] / 2) - (rect[:y] + rect[:h] / 2)
    Math.sqrt(dx * dx + dy * dy) / Math.sqrt((rect[:w] / 2)**2 + (rect[:h] / 2)**2)
  end

  # --- what it is worth --------------------------------------------------------

  # Measured rather than guessed. A 32x16 fish fills 0.154 of a frame closed to
  # 70 px and a 64x32 one fills the same at 140 — so one threshold covers both
  # sizes, and the difference between them is simply how far you have to close.
  #
  # The centring numbers from the same measurement are the interesting part: as
  # the frame closes it shrinks around its *own* middle, so an animal that is a
  # little off-centre drifts to the edge (0.05 at 620 px, 0.85 at 70). Composing
  # a tight shot therefore means putting yourself where the frame will end up —
  # which is the skill, and nobody had to design it.
  FILL_PERFECT = 0.14
  FILL_GOOD = 0.03
  CENTRED_ENOUGH = 0.45

  FLOCK_MIN = 2      # two of a kind, both whole, and it is a picture of a group
  GROUP_TIGHT = 0.50 # how much of the frame they must span to be a good one ...
  GROUP_LOOSE = 0.28 # ... and to be worth anything at all

  # Both measured rather than guessed, and the first guess was wrong in a way
  # worth writing down. At 0.72 a pair had a seven-tick window between "tight
  # enough" and "clipped" — an eighth of a second, which is a quick-time event,
  # the one thing this mechanic is built not to be. The window is
  # frame_w ∈ [span, span / GROUP_TIGHT], so its length in *ticks* grows with the
  # group while the threshold stays a ratio: a pair gets 19 ticks at 0.50, a
  # school of six gets 62. That ordering is right. Two fish are the easiest group
  # to come across and the fiddliest to compose; six are hard to catch lined up
  # and forgiving once they are. Measured against the portrait's own window of
  # 21 ticks, so the two kinds of picture ask for the same steadiness.

  # What kind of picture this is, which has to be settled before it can be
  # graded: a portrait wants one animal alone and large, a group wants several of
  # a kind and all of them in. Grading a group by the portrait's rules would call
  # every school a spoiled single, which is what it did until now — a second fish
  # was a blemish, when to a wildlife photographer it is the better photograph.
  def frame_kind(report)
    return nil unless report

    report[:flock] >= FLOCK_MIN ? :gruppe : :portrait
  end

  # Both kinds are asked the same four questions — how much of the frame it
  # fills, whether it is whole, how centred, and what else got in — only "it" is
  # one animal in the one case and the whole school in the other. Every one of
  # those is a thing a photographer would say, which is the test of whether the
  # rule is the right shape; and every one stays a number in the report, so an
  # assignment can read it its own way round.
  def frame_quality(report)
    return :unscharf unless report
    return :unscharf unless report[:whole] # clipped is a bad photograph

    quality = frame_kind(report) == :gruppe ? group_quality(report) : portrait_quality(report)
    state.sprinting ? demote(quality) : quality
  end

  def portrait_quality(report)
    if report[:fill] >= FILL_PERFECT && report[:centred] <= CENTRED_ENOUGH &&
       report[:company].zero?
      :perfekt
    elsif report[:fill] >= FILL_GOOD
      :gut
    else
      :unscharf
    end
  end

  # A stray costs a step rather than the picture, the same way company costs a
  # portrait its top grade — a school of herring with a bass in the corner is a
  # worse photograph, not a ruined one.
  def group_quality(report)
    quality =
      if report[:flock_fill] >= GROUP_TIGHT && report[:flock_centred] <= CENTRED_ENOUGH
        :perfekt
      elsif report[:flock_fill] >= GROUP_LOOSE
        :gut
      else
        :unscharf
      end
    report[:strays].zero? ? quality : demote(quality)
  end
end
