# How much daylight reaches a depth. Water, sand and rock all read from this,
# so the deep looks deep instead of just further down the same picture.
module SeaLight
  TWILIGHT = 1400 # px below the waterline over which the daylight holds
  ABYSS = 3400    # px below the waterline where it is as good as gone
  ABYSS_DIM = 0.82 # how much of the light the abyss swallows

  # Full at the waterline, fading through the twilight zone, essentially gone
  # in the abyss.
  def self.at(world_y)
    below = WATERLINE_Y - world_y
    return 1.0 if below <= TWILIGHT

    fade = (below - TWILIGHT) / (ABYSS - TWILIGHT).to_f
    fade = 1.0 if fade > 1.0
    1.0 - ABYSS_DIM * fade
  end
end
