# A stretch of painted ground, kept: every piece of it where it lies in the
# world, in the order it was painted. Terrain makes these once per segment;
# each frame only asks one which of its pieces are in view and where on the
# screen they have come to.
#
# The pieces are the very hashes handed to the renderer, set to their place and
# their light and handed over again the next frame. Nothing is built per frame
# but the list of the ones on screen.
class TerrainSheet
  # A piece: [sprite, world x, world y, w, h, r, g, b, lit by the view?, stamp].
  # The colour is what it has in full daylight, as fractions; nil for a piece
  # that has none of its own (a face is a picture laid over whatever is there).
  SPRITE = 0
  X = 1
  Y = 2
  W = 3
  H = 4
  R = 5
  G = 6
  B = 7
  GLOW = 8
  STAMP = 9

  DAYLIGHT = [1.0, 1.0, 1.0].freeze

  def self.piece(sprite, x, y, ink = nil)
    [sprite, x, y, sprite[:w], sprite[:h], ink && ink[0], ink && ink[1], ink && ink[2], ink && ink[3], nil]
  end

  def initialize(pieces)
    @pieces = pieces
    @stamp = 0
    @glow = nil
    @hour = nil
  end

  def length
    @pieces.length
  end

  # The pieces a camera sees, placed for it.
  #
  # shift_x: what turns a world x into a screen x (the camera, negated)
  # camera_y: the world y at the bottom of the screen
  # box:     [left, right, low, high] of the screen to keep, where that is
  #          not all of it: the slice the fog leaves open
  # glow:    how lit rock is that takes its light from where the view is
  # hour:    what the time of day does to every colour, per channel
  def visible(shift_x, camera_y, box = nil, glow = 1.0, hour = DAYLIGHT)
    relight(glow, hour)
    left = box ? box[0] : 0
    right = box ? box[1] : SCREEN_WIDTH
    low = box ? box[2] : 0
    high = box ? box[3] : SCREEN_HEIGHT
    stamp = @stamp
    seen = []
    i = 0
    count = @pieces.length
    while i < count
      piece = @pieces[i]
      i += 1
      x = piece[X] + shift_x
      next if x >= right || x + piece[W] <= left

      y = piece[Y] - camera_y
      next if y >= high || y + piece[H] <= low

      sprite = piece[SPRITE]
      sprite[:x] = x
      sprite[:y] = y
      if piece[STAMP] != stamp
        piece[STAMP] = stamp
        red = piece[R]
        if red
          light = piece[GLOW] ? glow : 1.0
          sprite[:r] = (red * light * hour[0]).to_i
          sprite[:g] = (piece[G] * light * hour[1]).to_i
          sprite[:b] = (piece[B] * light * hour[2]).to_i
        end
      end
      seen << sprite
    end
    seen
  end

  private

  # A new light means every piece is recoloured the next time it is seen —
  # not now: most of a segment is off screen, and stays there.
  def relight(glow, hour)
    return if @glow == glow && @hour && @hour[0] == hour[0] && @hour[1] == hour[1] && @hour[2] == hour[2]

    @glow = glow
    @hour = [hour[0], hour[1], hour[2]]
    @stamp += 1
  end
end
