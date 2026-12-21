# Takes "screenshots" without a window. Run through the test runner, which works
# headless:
#
#   ./dragonruby . --test tools/shot_probe.rb && python3 tools/shot.py
#
# Each scene below puts the diver somewhere, lets the game tick for a moment and
# writes everything it drew that frame — every sprite and label, in order — to
# logs/shot_<name>.txt. tools/shot.py paints those lists into PNGs with the real
# sprite files. Not a test: it asserts nothing about the game.
class ShotProbeTests
  SCENES = [
    # name, biome (nil = wherever the boat is), depth in metres, minutes into the day
    ["surface", nil, 0, nil],
    ["shallow", "Sandbank", 8, nil],
    ["reef", "Riff", 14, nil],
    ["kelp", "Kelpwald", 16, nil],
    ["mid", "Sandbank", 45, nil],
    ["deep", "Tiefsee", 120, nil],
    ["blue", "Blauwasser", 60, nil],
    ["jelly", "Quallenfeld", 70, nil],
  ]

  def dump(args, name)
    lines = []
    args.outputs.sprites.flatten.compact.each do |sprite|
      hash = sprite.is_a?(Hash) ? sprite : sprite.to_h
      lines << "S\t" + hash.map { |key, value| "#{key}=#{value}" }.join("\t")
    end
    args.outputs.labels.flatten.compact.each do |label|
      lines << "L\t" + label.map { |key, value| "#{key}=#{value}" }.join("\t")
    end
    args.gtk.write_file("logs/shot_#{name}.txt", lines.join("\n"))
  end

  def sector_of(game, biome)
    return 0 unless biome

    found = (1..60).flat_map { |i| [i, -i] }.find { |i| game.world_at(i).biome.name == biome }
    found || 0
  end

  def test_shots(args, assert)
    only = (args.gtk.read_file("logs/shot_only.txt") || "").strip
    SCENES.each do |name, biome, metres, _minutes|
      next unless only.empty? || only.split(",").include?(name)

      game = Game.new
      game.args = args
      game.initialize_game(0)
      args.state.game_scene = "area1"
      sector = sector_of(game, biome)
      x = sector * SCREEN_WIDTH + SCREEN_WIDTH / 2
      x = args.state.diver_global_x if biome.nil?
      args.state.diver_global_x = x
      floor = WorldGenerator.floor_y_at(x)
      wanted = WATERLINE_Y - metres * PIXELS_PER_METRE
      args.state.depth_y = [wanted, floor + 60].max unless metres.zero?
      game.center_camera
      game.current_world
      24.times do
        args.outputs.sprites.clear
        args.outputs.labels.clear
        game.tick
      end
      dump(args, name)
      puts "shot #{name}: sector #{sector}, biome #{game.current_world.biome.name}, " \
           "#{((WATERLINE_Y - args.state.depth_y) / PIXELS_PER_METRE).round} m, " \
           "#{args.outputs.sprites.flatten.compact.length} sprites"
    end
    assert.true! true
  end
end
