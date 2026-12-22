# Fixed places for the probes to stand in (terrain_probe.rb, perf_probe.rb), so
# two runs look at the same rock: the islands are rolled anew for every game,
# and here the one island a place needs is pinned to its sector instead.
#
# [name, sector with an island pinned to it, how far along the island (0..1,
#  or px outside it when negative / past 1), metres down or a world y, energy gone]
module ProbePlaces
  ALL = [
    ["ridge_tunnel", 31, 0.5, :tunnel, 0.3],
    ["ridge_gallery", 31, :gallery, :gallery, 0.3],
    ["ridge_west_foot", 31, -130, 26, 0.3],
    ["ridge_east_foot", 31, 1.06, 20, 0.3],
    ["ridge_surface", 31, 0.5, 0, 0.3],
    ["ridge_from_sea", 31, -200, 0, 0.3],
    ["twin_chamber", 12, :chamber, :chamber, 0.3],
    ["twin_hole", 12, :hole, 30, 0.3],
    ["twin_strait", 25, :strait, 7, 0.3],
    ["twin_lagoon", 25, :strait, 0, 0.3],
    ["twin_dusk", 25, :strait, 7, 0.78],
    ["twin_night", 25, :strait, 0, 0.96],
    ["stacks", 13, :strait, 6, 0.3],
    ["table_top", 16, 0.5, 0, 0.3],
    ["table_under", 16, 0.4, :tunnel, 0.3],
    ["horn", 21, 0.3, 0, 0.3],
    ["home", -2, 0.5, 0, 0.3],
    ["home_tunnel", -2, 0.5, :tunnel, 0.3],
    ["shop", 3, 0.5, 0, 0.3],
    ["beach", -5, 0.2, 0, 0.3],
    ["beach_wade", -5, 0.04, 3, 0.3],
    ["wreck", -8, :plain, 150, 0.3],
    ["border", nil, :border, 999, 0.3],
    ["reef_floor", nil, "Riff", 999, 0.3],
    ["deep_floor", nil, "Tiefsee", 999, 0.3],
    ["sand_shallow", nil, "Sandbank", 8, 0.3],
  ]

  # A new game with the diver settled at the place.
  def self.game_at(args, entry)
    _name, sector, along, down, gone = entry
    game = Game.new
    game.args = args
    game.initialize_game(0)
    args.state.game_scene = "area1"
    args.state.energy = ENERGY_MAX * (1.0 - gone)
    args.state.island_sectors = sector && sector != -8 ? [sector] : []
    args.state.world_cache = {}
    args.state.active_world_index = nil
    x, y = spot(game, sector, along, down)
    args.state.diver_global_x = x
    args.state.depth_y = y
    game.clamp_depth
    game.center_camera
    30.times { game.update_depth_and_camera }
    game.current_world
    game
  end

  def self.spot(game, sector, along, down)
    if sector.nil?
      index = if along == :border
                (1..60).select { |i| game.world_at(i).biome.name != game.world_at(i + 1).biome.name }
                       .max_by { |i| WorldGenerator.floor_y_at((i + 1) * SCREEN_WIDTH) }
              else
                (1..60).flat_map { |i| [i, -i] }.find { |i| game.world_at(i).biome.name == along }
              end
      x = along == :border ? (index + 1) * SCREEN_WIDTH - 110 : index * SCREEN_WIDTH + SCREEN_WIDTH / 2
      return [x, [WATERLINE_Y - down * PIXELS_PER_METRE, WorldGenerator.floor_y_at(x) + 60].max]
    end
    return [sector * SCREEN_WIDTH + 640, WATERLINE_Y - down * PIXELS_PER_METRE] if along == :plain

    island = IslandWorld.new(WorldGenerator.generate(sector), sector)
    x = case along
        when :chamber then island.chambers.first[:from] - 90
        when :gallery then island.galleries.first[:to] - 200
        when :hole then (island.blue_hole[:from] + island.blue_hole[:to]).idiv(2)
        when :strait then island.first_x + (island.span * island.straits.first[0]).to_i
        else along.is_a?(Float) ? island.first_x + (island.span * along).to_i : island.first_x + along
        end
    y = case down
        when :tunnel, :chamber then island.tunnel_floor_y_at(x) + 110
        when :gallery then island.galleries.first[:floor] + 80
        else WATERLINE_Y - down * PIXELS_PER_METRE
        end
    [x, y]
  end
end
