# Counts what a frame costs, headless:
#
#   ./dragonruby . --test tools/perf_probe.rb 2>&1 | grep "^- \[Game\] perf"
#
# For each place: primitives in one frame and milliseconds per tick, natively.
# The browser is slower by a constant factor, so the ranking carries over.
require "tools/probe_places.rb"

class PerfProbeTests
  PLACES = [["surface", nil, 0], ["shallow", "Sandbank", 8], ["reef", "Riff", 14],
            ["kelp", "Kelpwald", 16], ["deep", "Tiefsee", 120], ["blue", "Blauwasser", 60]]

  def test_perf(args, assert)
    PLACES.each do |name, biome, metres|
      game = Game.new
      game.args = args
      game.initialize_game(0)
      args.state.game_scene = "area1"
      sector = biome ? ((1..60).flat_map { |i| [i, -i] }.find { |i| game.world_at(i).biome.name == biome } || 0) : 0
      unless biome.nil?
        x = sector * SCREEN_WIDTH + SCREEN_WIDTH / 2
        args.state.diver_global_x = x
        args.state.depth_y = [WATERLINE_Y - metres * PIXELS_PER_METRE, WorldGenerator.floor_y_at(x) + 60].max
      end
      game.center_camera
      game.current_world
      10.times { args.outputs.sprites.clear; args.outputs.labels.clear; game.tick }
      prims = args.outputs.sprites.flatten.compact.length
      t0 = Time.now.to_f
      120.times { args.outputs.sprites.clear; args.outputs.labels.clear; game.tick }
      puts format("perf %-8s %4d sprites  %.2f ms/tick", name, prims, (Time.now.to_f - t0) * 1000 / 120)
    end
    assert.true! true
  end

  # The same count at fixed places on and under the islands, where most of a
  # frame is rock. These do not move from run to run (see probe_places.rb).
  def test_perf_at_the_islands(args, assert)
    ProbePlaces::ALL.each do |entry|
      game = ProbePlaces.game_at(args, entry)
      10.times { args.outputs.sprites.clear; args.outputs.labels.clear; game.tick }
      prims = args.outputs.sprites.flatten.compact.length
      t0 = Time.now.to_f
      120.times { args.outputs.sprites.clear; args.outputs.labels.clear; game.tick }
      puts format("perf %-16s %4d sprites  %.2f ms/tick", entry[0], prims, (Time.now.to_f - t0) * 1000 / 120)
    end
    assert.true! true
  end
end
