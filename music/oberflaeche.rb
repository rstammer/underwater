# Underwater: Oberfläche (Entwurf 1)
#
# Die hellere Schwester des Tiefen-Themas (tiefe.rb): F-Dur statt D-Moll.
# F-Dur hat genau dieselben Töne wie D-Moll, dazu dasselbe Tempo und
# dieselbe Durchlauflänge (32 Schläge). So kann das Spiel beim Abtauchen
# von der einen Musik in die andere überblenden, ohne dass es schief klingt.
#
# Stimmen:
#   :plaetschern leichtes Plätschern, heller als unten
#   :akkorde  warme Akkorde F – C – Gm – B♭
#   :tupfer   gezupfte Achtel, geben den Puls
#   :schaker  ganz leises Rascheln auf den Achteln
#   :lied     eine fröhliche Melodie, jeden Durchlauf

use_bpm 56
set_volume! 2.5

DUR_AKKORDE = [
  chord(:f3, :add9),
  chord(:c3, :add9),
  chord(:g3, :m7),
  chord(:bb2, :major7)
]
TUPFER = [
  [:f4, :a4, :c5, :a4, :g4, :a4, :c5, :f5],
  [:e4, :g4, :c5, :g4, :d5, :c5, :g4, :e4],
  [:d4, :g4, :bb4, :g4, :d5, :bb4, :g4, :f4],
  [:d4, :f4, :bb4, :f4, :c5, :a4, :f4, :c4]
]

live_loop :plaetschern do
  with_fx :reverb, room: 0.7, mix: 0.5 do
    with_fx :hpf, cutoff: 70 do
      4.times do
        synth :bnoise, attack: 3, sustain: 1, release: 4, amp: 0.25, pan: rrand(-0.5, 0.5)
        sleep 8
      end
    end
  end
end

live_loop :akkorde do
  with_fx :reverb, room: 0.8, mix: 0.5 do
    DUR_AKKORDE.each do |akkord|
      synth :blade, notes: akkord, attack: 1.5, sustain: 4, release: 3, amp: 0.6, cutoff: 100
      sleep 8
    end
  end
end

live_loop :tupfer do
  with_fx :reverb, room: 0.6, mix: 0.4 do
    with_fx :echo, phase: 0.75, decay: 3, mix: 0.2 do
      TUPFER.each do |figur|
        2.times do
          figur.each do |ton|
            synth :pluck, note: ton, amp: rrand(0.6, 0.8), pan: rrand(-0.3, 0.3)
            sleep 0.5
          end
        end
      end
    end
  end
end

live_loop :schaker do
  64.times do |i|
    sample :drum_cymbal_closed, amp: (i.odd? ? 0.12 : 0.06), rate: 1.4, hpf: 110
    sleep 0.5
  end
end

live_loop :lied do
  with_fx :reverb, room: 0.8, mix: 0.5 do
    lied = [[:c5, 1], [:d5, 1], [:f5, 2], [:e5, 1], [:c5, 1], [:a4, 2],
            [:g4, 1], [:a4, 1], [:c5, 2], [:d5, 4],
            [:c5, 1], [:d5, 1], [:f5, 2], [:g5, 1], [:f5, 1], [:d5, 2],
            [:c5, 1], [:a4, 1], [:bb4, 2], [:a4, 4]]
    lied.each do |ton, dauer|
      synth :kalimba, note: ton, amp: 1.2, release: dauer * 1.5
      sleep dauer
    end
  end
end
