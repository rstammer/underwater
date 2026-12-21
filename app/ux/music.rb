# Background music, made in Sonic Pi (the sources are in music/).
#
# Two loops play all the time, side by side: a bright one for the surface and
# a dark one for the deep. They are the same length, the same tempo and share
# their notes (F major and D minor), so they can be blended into each other at
# any moment without anything clashing. How deep the diver is decides the
# blend: above SHALLOW_METRES it is all surface, below DEEP_METRES all deep,
# and in between one fades into the other.
#
# Gains never jump: each tick they move a little toward their target, so
# surfacing, a teleport to the boat or a cut to the title all fade rather
# than snap.
module Music
  SURFACE = "sounds/music-surface.ogg"
  DEEP = "sounds/music-deep.ogg"

  VOLUME = 0.6 # the whole score, below the game's own sounds
  SHALLOW_METRES = 3
  DEEP_METRES = 30
  FADE = 0.02 # share of the way to the target gain covered per tick

  # How far into the deep the music should be at this depth: 0.0 is all
  # surface, 1.0 all deep. Smoothstep, so the blend eases in and out.
  def self.depth_mix(metres)
    t = (metres - SHALLOW_METRES).to_f / (DEEP_METRES - SHALLOW_METRES)
    t = t.clamp(0.0, 1.0)
    t * t * (3 - 2 * t)
  end

  # Target gains for both loops. Equal-power crossfade: halfway down neither
  # loop dips, the sum stays as loud as either end.
  def self.gains(mix)
    angle = mix * Math::PI / 2
    {surface: Math.cos(angle) * VOLUME, deep: Math.sin(angle) * VOLUME}
  end

  def self.approach(current, target)
    current + (target - current) * FADE
  end
end

class Game
  # Called every tick. Starts both loops the first time, together, so they
  # stay in step, and then only turns their gains.
  def update_music
    start_music unless args.audio[:music_surface]

    target = Music.gains(Music.depth_mix(music_depth_metres))
    surface = args.audio[:music_surface]
    deep = args.audio[:music_deep]
    surface[:gain] = Music.approach(surface[:gain], target[:surface])
    deep[:gain] = Music.approach(deep[:gain], target[:deep])
  end

  def start_music
    args.audio[:music_surface] = {input: Music::SURFACE, looping: true, gain: Music::VOLUME}
    args.audio[:music_deep] = {input: Music::DEEP, looping: true, gain: 0.0}
  end

  # On the title, the boat or the beach the music belongs to the surface.
  def music_depth_metres
    return 0 if state.aboard || %w[title name intro].include?(state.game_scene)

    current_depth
  end
end
