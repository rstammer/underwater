# The ground alone, as the game draws it, from a fixed set of places:
#
#   ./dragonruby . --test tools/terrain_probe.rb && python3 tools/shot.py <out_dir>
#
# Rock and sea floor only — no water, no animals, nothing that moves — so two
# runs of the same code give the same pictures, pixel for pixel, and a change
# to how the ground is drawn can be held against how it looked before
# (tools/terrain_diff.py). Each place is taken twice: whole, and through the
# slice the fog leaves open.
#
require "tools/probe_places.rb"

class TerrainProbeTests
  def ground(game, window)
    game.visible_world_indices.flat_map do |index|
      world = game.world_at(index)
      dx = game.chunk_offset_x(index)
      floor = game.submerged_visible? ? game.world_floor(world, dx, window) : []
      (floor + game.world_roof(world, dx, window)).flatten.compact
    end
  end

  def dump(args, name, sprites)
    lines = sprites.map do |sprite|
      "S\t" + sprite.map { |key, value| "#{key}=#{value}" }.join("\t")
    end
    args.gtk.write_file("logs/shot_terrain_#{name}.txt", lines.join("\n"))
  end

  def test_terrain(args, assert)
    ProbePlaces::ALL.each do |entry|
      name = entry[0]
      game = ProbePlaces.game_at(args, entry)

      whole = ground(game, nil)
      dump(args, name, whole)
      dump(args, "#{name}_fog", ground(game, game.fog_window)) if game.fog_window
      puts "terrain #{name}: camera #{args.state.camera_x.round},#{args.state.camera_y.round} " \
           "#{game.submerged_visible? ? "under" : "over"} #{whole.length} sprites"
    end
    assert.true! true
  end
end
