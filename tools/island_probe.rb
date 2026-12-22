# Dumps islands as data, for tools/island_map.py to draw in cross-section:
#
#   ./dragonruby . --test tools/island_probe.rb && python3 tools/island_map.py <out_dir>
#
# The game only ever shows a fog-window of an island at a time. This is the
# whole of it at once, which is the only way to judge a shape. Sectors come from
# logs/island_only.txt (comma-separated) or the list below. Not a test.
class IslandProbeTests
  SECTORS = [IslandWorld::HOME_SECTOR, IslandWorld::SHOP_SECTOR, IslandWorld::BEACH_SECTOR,
             11, 12, 14, 17, 21, 26, 31, 38, 44]

  def test_islands(args, assert)
    only = (args.gtk.read_file("logs/island_only.txt") || "").strip
    sectors = only.empty? ? SECTORS : only.split(",").map { |s| s.to_i }
    game = Game.new
    game.args = args
    game.initialize_game(0)
    sectors.each do |sector|
      args.state.island_sectors = [sector]
      args.state.world_cache = {}
      island = IslandWorld.new(WorldGenerator.generate(sector), sector)
      lines = ["I\t#{sector}\t#{WATERLINE_Y}\t#{island.first_x}\t#{island.last_x}\t#{island.shore}\t#{island.describe}"]
      indices = (sector - 3..sector + 3).select { |index| IslandWorld.covers?(sector, index) }
      indices.each do |index|
        world = game.world_at(index)
        world.columns.times do |col|
          slabs = (world.roof ? world.roof[col] : []).map do |s|
            "#{s[:ceiling].to_i}:#{s[:crown].to_i}:#{s[:sand] ? "s" : "r"}"
          end
          lines << "C\t#{index * SCREEN_WIDTH + col * World::COLUMN_WIDTH}\t#{world.floor[col].to_i}\t#{slabs.join(",")}"
        end
        world.air_pockets.each do |air|
          lines << "A\t#{index * SCREEN_WIDTH + air[:x]}\t#{air[:y].to_i}\t#{air[:w]}\t#{air[:h]}"
        end
      end
      args.gtk.write_file("logs/island_#{sector}.txt", lines.join("\n"))
      puts "island #{sector}: #{island.shore} #{island.describe} span #{island.span}"
    end
    assert.true! true
  end
end
