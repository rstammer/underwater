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
    # name, biome (nil = wherever the boat is, :island = on the shop island,
    # :coast = afloat beside it), depth in metres, how much of the day is gone
    ["surface", nil, 0, 0.0],
    ["noon", nil, 0, 0.42],
    ["evening", nil, 0, 0.75],
    ["night", nil, 0, 0.95],
    ["island", :island, 0, 0.3],
    ["coast", :coast, 0, 0.72],
    ["shallow", "Sandbank", 8, 0.0],
    ["reef", "Riff", 14, 0.3],
    ["kelp", "Kelpwald", 30, 0.3],
    ["mid", "Sandbank", 45, 0.0],
    ["dusk_dive", "Riff", 20, 0.75],
    ["night_dive", "Sandbank", 30, 0.95],
    ["deep", "Tiefsee", 120, 0.3],
    ["blue", "Blauwasser", 60, 0.3],
    ["jelly", "Quallenfeld", 70, 0.3],
    # 999 m: as deep as the place goes, which puts him on the sea floor
    ["sand_floor", "Sandbank", 999, 0.3],
    ["kelp_floor", "Kelpwald", 999, 0.3],
    ["reef_floor", "Riff", 999, 0.3],
    ["deep_floor", "Tiefsee", 999, 0.3],
    ["boat", :boat, 0, 0.3],            # alongside, with her tag over her
    ["menu_deck", :menu, 0, 0.3, :deck], # aboard: the boat's screen, page by page
    ["menu_hold", :menu, 0, 0.3, :hold],
    ["menu_book", :menu, 0, 0.3, :book],
    ["menu_photos", :menu, 0, 0.3, :photos],
    ["menu_jobs", :menu, 0, 0.3, :jobs],
    ["menu_log", :menu, 0, 0.3, :log],
    ["menu_kit", :menu, 0, 0.3, :kit],
    ["end_drowned", :ending, 0, 0.3, :drowned], # how a dive that went wrong is told
    ["end_eaten", :ending, 0, 0.3, :eaten],
    ["end_crushed", :ending, 0, 0.3, :crushed],
    ["end_taken", :ending, 0, 0.3, :taken],
    ["border", :border, 999, 0.3], # the east end of a sea that meets a different one
    ["aquarium", "Blauwasser", 40, 0.3], # one of everything with a body of its own
    # Under and inside an island: [sector, where]. The sea is told to put an
    # island on that sector, so the same rock comes up every run.
    ["flank", :rock, 0, 0.3, [12, :flank]],
    ["mouth", :rock, 0, 0.3, [12, :mouth]],
    ["chamber", :rock, 0, 0.3, [12, :chamber]],
    ["shaft", :rock, 0, 0.3, [31, :shaft]],
    ["gallery", :rock, 0, 0.3, [31, :gallery]],
    ["beach_foot", :rock, 0, 0.3, [31, :beach_foot]],
    # The forms an island comes in: a twin's strait from in it and from the
    # surface over it, the hole in its floor, a channel between two stacks.
    ["strait", :rock, 0, 0.3, [25, :strait]],
    ["lagoon", :rock, 0, 0.3, [25, :over]],
    ["blue_hole", :rock, 0, 0.3, [12, :hole]],
    ["hole_mouth", :rock, 0, 0.3, [44, :strait]],
    ["stacks", :rock, 0, 0.3, [13, :channel]],
    ["table", :rock, 0, 0.3, [16, :over]],
  ]

  # Where in an island a scene is: world x and world y.
  def spot_in(island, where)
    case where
    when :flank then [island.first_x - 130, WATERLINE_Y - 260]
    when :mouth then [island.first_x - 60, island.tunnel_floor_y_at(island.first_x) + 150]
    when :chamber
      chamber = island.chambers.first
      [chamber[:from] - 90, island.tunnel_floor_y_at(chamber[:from]) + 110]
    when :shaft
      gallery = island.galleries.first
      [gallery[:from] + 40, gallery[:floor] - 30]
    when :gallery
      gallery = island.galleries.first
      [gallery[:to] - 200, gallery[:floor] + 80]
    when :strait, :over, :channel
      at, _half = island.straits.first || [0.5, 0]
      x = island.first_x + (island.span * at).to_i
      [x, where == :over ? WATERLINE_Y : WATERLINE_Y - 70]
    when :hole
      hole = island.blue_hole
      x = (hole[:from] + hole[:to]).idiv(2)
      [x, (WATERLINE_Y - IslandWorld::STRAIT_DEPTH + island.corridor_ceiling_at(x)).idiv(2)]
    else [island.last_x + 110, WATERLINE_Y - 200]
    end
  end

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

  # Every animal that has a sheet of its own, hung in the water round the diver.
  def stock_aquarium(args)
    keys = Species::ALL.select { |s| s.sheet.start_with?(Species::SWIMMERS) }.map { |s| s.key }
    args.state.fish = keys.each_with_index.map do |key, i|
      species = Species[key]
      angle = i * 6.283 / keys.length
      Creature.new(args, 0, species: species, size: species.sizes.max, speed: 0,
                   x: SCREEN_WIDTH / 2 + Math.cos(angle) * 190 - 30,
                   y: args.state.depth_y + Math.sin(angle) * 150,
                   from_x: 0, to_x: SCREEN_WIDTH, low: args.state.depth_y - 400, high: args.state.depth_y + 400)
    end
  end

  def sector_of(game, biome)
    return 0 unless biome

    found = (1..60).flat_map { |i| [i, -i] }.find { |i| game.world_at(i).biome.name == biome }
    found || 0
  end

  def test_shots(args, assert)
    only = (args.gtk.read_file("logs/shot_only.txt") || "").strip
    SCENES.each do |name, biome, metres, gone, page|
      next unless only.empty? || only.split(",").include?(name)

      game = Game.new
      game.args = args
      game.initialize_game(0)
      args.state.game_scene = "area1"
      args.state.energy = ENERGY_MAX * (1.0 - gone)
      sector = biome.is_a?(String) ? sector_of(game, biome) : 0
      x = sector * SCREEN_WIDTH + SCREEN_WIDTH / 2
      x = args.state.diver_global_x if biome.nil?
      if biome == :island || biome == :coast
        sector = IslandWorld::SHOP_SECTOR
        island = IslandWorld.new(WorldGenerator.generate(sector), sector)
        x = IslandWorld.first_x_for(sector) + (biome == :island ? island.span / 2 : -260)
      end
      if biome == :boat || biome == :menu
        x = game.boat_x + 40
        # Something to show: a few animals in the book, a job, a little money.
        %w[burgunder hornhering taschenkrebs sprotte kugelfisch].each do |key|
          args.state.sighted[key] = true
          args.state.album[key] = :gut
        end
        args.state.credits = 340
        args.state.inventory = ["jewel"]
      end
      if biome == :border
        # The shallowest of them, so there is light to see it by.
        sector = (1..60).select do |i|
          game.world_at(i).biome.name != game.world_at(i + 1).biome.name &&
            !args.state.island_sectors.include?(i) && !args.state.island_sectors.include?(i + 1)
        end.max_by { |i| WorldGenerator.floor_y_at((i + 1) * SCREEN_WIDTH) }
        x = (sector + 1) * SCREEN_WIDTH - 110
      end
      rock_y = nil
      if biome == :rock
        sector = page[0]
        args.state.island_sectors = [sector]
        args.state.world_cache = {}
        args.state.active_world_index = nil
        x, rock_y = spot_in(IslandWorld.new(WorldGenerator.generate(sector), sector), page[1])
      end
      args.state.diver_global_x = x
      floor = WorldGenerator.floor_y_at(x)
      wanted = WATERLINE_Y - metres * PIXELS_PER_METRE
      args.state.depth_y = [wanted, floor + 60].max unless metres.zero?
      args.state.depth_y = rock_y if rock_y
      args.state.depth_y = WATERLINE_Y + 400 if biome == :island
      game.clamp_depth
      game.center_camera
      40.times { game.update_depth_and_camera } if biome == :island
      game.current_world
      if biome == :menu
        args.state.game_scene = "home_menu"
        args.state.boat_page = page
      end
      if biome == :ending
        args.state.game_scene = "game_over"
        args.state.death_cause = page
      end
      24.times do |i|
        stock_aquarium(args) if name == "aquarium" && i == 22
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
