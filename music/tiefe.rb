# Underwater: Tiefe (Entwurf 1)
#
# Ruhige Hintergrundmusik für das Tauchen. D-Moll, langsam, viel Hall.
# Vier Akkorde zu je 8 Schlägen, ein Durchlauf dauert gut eine halbe Minute
# und schließt nahtlos an sich selbst an.
#
# Stimmen, jede ein eigener live_loop, damit man sie später einzeln
# als Spur für das Spiel aufnehmen kann:
#   :wellen   Rauschen, das langsam auf- und abschwillt
#   :flaeche  der Akkordteppich
#   :grundton leiser Grundton ganz unten
#   :blasen   vereinzelte helle Glöckchen, wie aufsteigende Luftblasen
#   :melodie  ein kurzes Motiv, nur jeden zweiten Durchlauf

use_bpm 56
set_volume! 2.5

MOLL_AKKORDE = [
  chord(:d3, :m9),
  chord(:bb2, :major7),
  chord(:f3, :major7),
  chord(:c3, :add9)
]
GRUND = [:d2, :bb1, :f2, :c2]
TONVORRAT = scale(:d5, :minor_pentatonic, num_octaves: 2)

live_loop :wellen do
  with_fx :reverb, room: 0.9, mix: 0.6 do
    with_fx :lpf, cutoff: 70 do
      4.times do
        synth :bnoise, attack: 4, sustain: 0, release: 4, amp: 0.35, pan: rrand(-0.4, 0.4)
        sleep 8
      end
    end
  end
end

live_loop :flaeche do
  with_fx :reverb, room: 1, mix: 0.7 do
    MOLL_AKKORDE.each do |akkord|
      synth :hollow, notes: akkord, attack: 3, sustain: 3, release: 4, amp: 1.4, cutoff: 95
      synth :dark_ambience, notes: akkord, attack: 2, sustain: 4, release: 4, amp: 0.8
      sleep 8
    end
  end
end

live_loop :grundton do
  GRUND.each do |ton|
    synth :sine, note: ton, attack: 2, sustain: 4, release: 2, amp: 0.7
    sleep 8
  end
end

live_loop :blasen do
  with_fx :reverb, room: 1, mix: 0.8 do
    with_fx :echo, phase: 0.75, decay: 6, mix: 0.4 do
      16.times do
        if one_in(3)
          synth :pretty_bell, note: TONVORRAT.choose, amp: rrand(0.2, 0.4),
            release: 1.5, pan: rrand(-0.8, 0.8)
        end
        sleep 2
      end
    end
  end
end

live_loop :melodie do
  durchlauf = tick
  if durchlauf.odd?
    with_fx :reverb, room: 1, mix: 0.7 do
      with_fx :echo, phase: 1.5, decay: 8, mix: 0.3 do
        motiv = [[:a4, 3], [:f4, 1], [:g4, 4], [:d4, 4], [:e4, 2], [:f4, 2],
                 [:c5, 3], [:a4, 1], [:g4, 8], [:r, 4]]
        motiv.each do |ton, dauer|
          synth :kalimba, note: ton, amp: 1.2, release: dauer unless ton == :r
          sleep dauer
        end
      end
    end
  else
    sleep 32
  end
end
