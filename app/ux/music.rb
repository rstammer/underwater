# Background music, made in Sonic Pi (the sources are in music/).
#
# Two loops, a bright one for the surface and a dark one for the deep. They are the same length, the same tempo and share
# their notes (F major and D minor), so they can be blended into each other at
# any moment without anything clashing. How deep the diver is decides the
# blend: above SHALLOW_METRES it is all surface, below DEEP_METRES all deep,
# and in between one fades into the other.
#
# Only what can be heard is played. Decoding two streams every tick was more
# than the browser build could spare, so the loop at gain zero rests, and when
# it is needed again it starts at the place the other one has reached — they
# are in step exactly as if both had been running.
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
  SILENT = 0.004 # below this a loop cannot be heard and may rest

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

    surface = args.audio[:music_surface]
    deep = args.audio[:music_deep]
    return hold_music(surface, deep) if state.game_scene == "pause"

    release_music(surface, deep)
    target = Music.gains(Music.depth_mix(music_depth_metres))
    rest_or_wake(surface, deep, target[:surface])
    rest_or_wake(deep, surface, target[:deep])
    surface[:gain] = Music.approach(surface[:gain], target[:surface])
    deep[:gain] = Music.approach(deep[:gain], target[:deep])
  end

  def start_music
    args.audio[:music_surface] = {input: Music::SURFACE, looping: true, gain: Music::VOLUME, paused: false}
    args.audio[:music_deep] = {input: Music::DEEP, looping: true, gain: 0.0, paused: true}
  end

  # The pause menu stops the game, and the music with it: both loops are held
  # where they are, gains untouched, so carrying on is carrying on and not a
  # fade back in. Which of them were sounding is remembered, because a loop at
  # rest is paused too and must not be woken by the menu closing.
  def hold_music(surface, deep)
    state.music_held ||= [surface, deep].reject { |loop| loop[:paused] }
    surface[:paused] = true
    deep[:paused] = true
  end

  def release_music(_surface, _deep)
    return unless state.music_held

    state.music_held.each { |loop| loop[:paused] = false }
    state.music_held = nil
  end

  # A loop rests once it has faded out and is not wanted, and wakes the moment
  # it is wanted again, at the other loop's place in the piece.
  def rest_or_wake(loop, other, target)
    if target >= Music::SILENT
      return unless loop[:paused]

      loop[:playtime] = other[:playtime] if other[:playtime]
      loop[:paused] = false
    elsif loop[:gain] < Music::SILENT
      loop[:paused] = true
    end
  end

  # On the title, the boat or the beach the music belongs to the surface.
  def music_depth_metres
    return 0 if state.aboard || %w[title name intro].include?(state.game_scene)

    current_depth
  end
end
