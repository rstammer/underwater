# The sky, the light in the water, the far ground, the grain and the soft edge
# of the dark: what app/world/scenery.rb lays over the flat colours.
require "tests/test_helper.rb"

class SceneryTests
  def build_game(args)
    game = Game.new
    game.args = args
    game.initialize_game(0)
    args.state.game_scene = "area1"
    game
  end

  def diving(args, metres = 12)
    game = build_game(args)
    args.state.depth_y = WATERLINE_Y - metres * PIXELS_PER_METRE
    game.center_camera
    game.current_world
    game
  end

  def at_hour(args, progress)
    args.state.energy = ENERGY_MAX * (1.0 - progress)
  end

  def pictures(sprites)
    sprites.flatten.compact.map { |s| s[:path] }.reject { |path| path == :solid }.uniq
  end

  # --- the hour ---------------------------------------------------------------------

  def test_the_day_starts_on_the_morning_sky_alone(args, assert)
    game = build_game(args)

    assert.equal! game.sky_blend, [0, 0.0]
  end

  def test_the_next_sky_comes_up_through_the_end_of_the_hour(args, assert)
    game = build_game(args)
    hour = 1.0 / Game::SKY_NAMES.length

    at_hour(args, hour * 0.5)
    assert.equal! game.sky_blend, [0, 0.0], "half way through, still only the one"

    at_hour(args, hour * 0.9)
    phase, fade = game.sky_blend
    assert.equal! phase, 0
    assert.true! fade > 0.5 && fade < 1.0, "nearly through it, the next is most of the way in (#{fade})"
  end

  def test_the_night_is_the_last_sky(args, assert)
    game = build_game(args)
    at_hour(args, 1.0)

    assert.equal! game.sky_blend, [Game::SKY_NAMES.length - 1, 0.0]
  end

  def test_there_is_a_sky_for_every_hour_the_hud_can_name(args, assert)
    assert.equal! Game::SKY_NAMES, Game::DAY_PHASES.map { |phase| phase.to_s }
    [Game::DAY_SHADE, Game::SUN_TINT, Game::CLOUD_TINT, Game::RAY_INK, Game::RAY_POWER].each do |table|
      assert.equal! table.length, Game::SKY_NAMES.length
    end
  end

  def test_the_morning_leaves_colours_alone_and_the_night_darkens_them(args, assert)
    game = build_game(args)
    assert.equal! game.shaded([200, 100, 50]), [200, 100, 50]

    at_hour(args, 1.0)
    night = game.shaded([200, 200, 200])
    assert.true! night[0] < 120, "darker"
    assert.true! night[2] > night[0], "and bluer"
  end

  # Sight is a matter of the water and the mask, not of the clock.
  def test_the_night_does_not_shorten_what_he_can_see(args, assert)
    game = diving(args)
    by_day = game.fog_radius(Biome::SANDBANK)

    at_hour(args, 1.0)

    assert.equal! game.fog_radius(Biome::SANDBANK), by_day
  end

  # --- the sky ----------------------------------------------------------------------

  def test_no_sky_is_drawn_while_the_camera_rests_deep(args, assert)
    game = diving(args, 80)

    assert.equal! game.sky_fill, []
  end

  def test_the_sky_has_a_sun_by_day_and_a_moon_by_night(args, assert)
    game = build_game(args)
    game.center_camera
    assert.true! pictures(game.sky_fill).include?("sprites/scenery/sun.png")

    at_hour(args, 1.0)
    night = pictures(game.sky_fill)
    assert.true! night.include?("sprites/scenery/moon.png")
    assert.false! night.include?("sprites/scenery/sun.png")
    assert.true! night.include?("sprites/scenery/sky_nacht.png")
  end

  def test_the_sun_never_sinks_into_the_sea(args, assert)
    game = build_game(args)
    game.center_camera
    waterline = WATERLINE_Y - args.state.camera_y

    (0..50).each do |step|
      at_hour(args, step / 50.0)
      light = game.sky_light(waterline)
      assert.true! light[:y] - light[:h] / 4 >= waterline, "at #{step}/50 of the day"
    end
  end

  def test_every_picture_the_scenery_names_is_on_disk(args, assert)
    game = diving(args)
    named = Game::SKY_NAMES.map { |name| "sprites/scenery/sky_#{name}.png" }
    named += Game::CLOUDS.map { |cloud| "sprites/scenery/#{cloud[0]}.png" }
    named += Game::RIDGES.values.map { |kind| "sprites/scenery/ridge_#{kind}.png" }
    named += %w[sun moon rays motes seam curtain sand rock face turf swell fog surface].map { |name| "sprites/scenery/#{name}.png" }

    named.uniq.each do |path|
      assert.true! !args.gtk.stat_file(path).nil?, "#{path} is missing — run tools/make_scenery_sprites.rb"
    end
    assert.true! !game.nil?
  end

  # --- the water ---------------------------------------------------------------------

  def test_the_water_is_bands_with_a_seam_between_each_two(args, assert)
    game = diving(args)
    water = game.world_water(game.current_world)

    bands = water.select { |s| s[:path] == :solid }
    seams = water.reject { |s| s[:path] == :solid }
    assert.equal! bands.length, Game::WATER_BANDS
    assert.true! seams.length <= Game::WATER_BANDS
    assert.true! seams.length > Game::WATER_BANDS / 2, "and most of them have one (#{seams.length})"
  end

  # Swimming into another sea, the water turns over a few seconds.
  def test_a_new_sea_comes_in_gradually(args, assert)
    game = diving(args)
    args.state.sea_palette = [[200, 0, 0], [100, 0, 0]]
    args.state.sea_palette_tick = Kernel.tick_count - 1
    args.state.sea_palette_at = nil
    wanted = game.current_world.biome.water_top

    top = game.sea_palette[0]

    assert.true! top[0] < 200 && top[0] > wanted[0], "on its way from the old colour (#{top[0].round})"
  end

  def test_the_first_look_at_a_sea_is_that_sea(args, assert)
    game = diving(args)
    args.state.sea_palette = nil
    args.state.sea_palette_at = nil

    assert.equal! game.sea_palette[0], game.current_world.biome.water_top
  end

  # --- depth -------------------------------------------------------------------------

  def test_nothing_under_water_is_drawn_from_the_air(args, assert)
    game = build_game(args)
    game.center_camera

    assert.true! game.at_open_surface?
    assert.equal! game.sea_depth, []
  end

  def test_the_depth_of_the_sea_costs_a_handful_of_sprites(args, assert)
    game = diving(args)

    drawn = game.sea_depth.length
    assert.true! drawn > 0, "there is something back there"
    assert.true! drawn <= 20, "#{drawn} sprites for the far ground, the light and the specks"
  end

  def test_the_far_ground_belongs_to_the_biome(args, assert)
    game = diving(args)
    game.sea_depth
    kind = Game::RIDGES[game.current_world.biome.name]

    assert.equal! args.state.ridges.map { |ridge| ridge[:kind] }, [kind].compact
  end

  def test_the_open_blue_has_nothing_standing_in_it(args, assert)
    assert.equal! Game::RIDGES["Blauwasser"], nil
  end

  # Pieces of painted ground as the sprites they are, where they lie in the world.
  def laid(pieces)
    TerrainSheet.new(pieces).visible(0, 0, [-100_000, 100_000, -100_000, 100_000])
  end

  # --- grain ------------------------------------------------------------------------

  def test_a_strip_of_grain_is_cut_where_it_lies_in_the_world(args, assert)
    game = diving(args)
    args.state.camera_x = 0

    strip = laid(Terrain.grain("sand", 100, 50, 81, 28, [255, 255, 255]))

    assert.equal! strip.length, 1
    assert.equal! strip[0][:source_x], 50
    assert.equal! strip[0][:source_w] * 2, strip[0][:w]
  end

  def test_a_strip_that_runs_off_the_picture_carries_on_from_its_start(args, assert)
    game = diving(args)
    args.state.camera_x = 0
    from = (Terrain::GRAIN_TILE - 10) * 2 # ten texture px before the end

    strip = laid(Terrain.grain("sand", from, 50, 80, 28, [255, 255, 255]))

    assert.equal! strip.length, 2
    assert.equal! strip[0][:source_w], 10
    assert.equal! strip[1][:source_x], 0
    assert.equal! strip[1][:x], strip[0][:x] + strip[0][:w], "and the two lie end to end"
    assert.equal! strip[0][:w] + strip[1][:w], 80
  end

  # --- the face of the rock ------------------------------------------------------------

  def test_a_face_is_cut_at_its_place_in_the_world(args, assert)
    game = diving(args)
    args.state.camera_x = 0
    args.state.camera_y = 0

    left = laid(Terrain.face(100, 40, 60, 80))
    right = laid(Terrain.face(160, 40, 60, 80))

    assert.equal! left.length, 1
    assert.equal! left[0][:source_x], 50
    assert.equal! left[0][:source_y], 20
    assert.equal! right[0][:source_x], left[0][:source_x] + left[0][:source_w], "the line carries across the join"
  end

  def test_a_face_does_not_move_on_the_rock_when_the_camera_does(args, assert)
    sheet = TerrainSheet.new(Terrain.face(100, 40, 60, 80))
    before = sheet.visible(0, 0)[0]
    cut = [before[:source_x], before[:x]]

    after = sheet.visible(-37, 0)[0]

    assert.equal! after[:source_x], cut[0], "the same part of the picture"
    assert.equal! after[:x], cut[1] - 37, "37 px along with the rock it is on"
  end

  # The ground is painted whole, and that is thousands of pixels of it. What a
  # frame costs is what a camera sees of it.
  def test_only_the_part_of_a_face_on_the_screen_is_drawn(args, assert)
    tall = TerrainSheet.new(Terrain.face(100, -3000, 60, 6000))

    assert.true! tall.length >= 8, "six thousand px of rock is many pieces (#{tall.length})"
    seen = tall.visible(0, 0)
    assert.true! seen.length <= 2, "#{seen.length} of them on a screen"
    assert.true! seen.map { |piece| piece[:h] }.reduce(0) { |a, b| a + b } <= SCREEN_HEIGHT * 2
  end

  def test_a_sliver_of_rock_gets_no_face(args, assert)
    game = diving(args)

    assert.equal! laid(Terrain.face(100, 40, Terrain::FACE_MIN - 1, 80)), []
  end

  # A slope is a staircase of one-column slabs. Neighbours of about a height
  # share one face; a real step starts a new one.
  def test_neighbouring_slabs_of_a_height_share_a_face(args, assert)
    game = diving(args)
    args.state.camera_x = 0
    args.state.camera_y = 0
    stairs = [[0, 0, 9, 200, 255], [8, 0, 9, 208, 255], [16, 0, 9, 212, 255],
              [24, 0, 9, 320, 255], [32, 0, 9, 324, 255]]

    faces = laid(Terrain.faces(stairs))

    assert.equal! faces.length, 2, "two terraces, two faces"
    assert.equal! faces[0][:w], 24
    assert.equal! faces[0][:h], 200, "as high as the lowest of its columns"
    assert.equal! faces[1][:x], 24
  end

  def test_the_sky_lies_on_the_water_only_from_the_air(args, assert)
    game = build_game(args)
    game.center_camera
    assert.true! game.swell.length > 0, "afloat, looking across it"

    under = diving(args)
    assert.equal! under.swell, []
  end

  # --- the edge of the dark ------------------------------------------------------------

  # The soft edge has to hide the staircase the blocks end in, for any radius
  # the game produces: every corner where clear meets dark must lie under the
  # solid part of the picture, and inside the picture at all.
  def test_the_soft_edge_covers_every_step_of_the_blocks(args, assert)
    game = diving(args)
    cell = FogOfWar::CELL

    [110, 150, 220, 300, 380, 460].each do |radius|
      args.state.player_x = 640
      args.state.player_y = 360
      edge = game.fog_edge(radius, [0, 0, 0])
      half = edge[:w] / 2.0
      cx = edge[:x] + half
      cy = edge[:y] + half
      blocks = FogOfWar.new(args.state.diver, radius: radius + game.fog_pad(radius)).to_a

      blocks.each do |block|
        # The inner ends of a block are where the hole begins.
        [[block[:x], block[:y]], [block[:x] + block[:w], block[:y]],
         [block[:x], block[:y] + block[:h]], [block[:x] + block[:w], block[:y] + block[:h]]].each do |x, y|
          next if x <= 0 || x >= SCREEN_WIDTH || y <= 0 || y >= SCREEN_HEIGHT # the screen's own edge

          d = Math.sqrt((x - cx)**2 + (y - cy)**2)
          assert.true! d >= half * 0.72, "radius #{radius}: a step at #{x},#{y} shows through (#{d.round} of #{half.round})"
        end
      end
      # And the hole itself is inside the picture, so nothing clear is left beside it.
      reach = radius + game.fog_pad(radius)
      assert.true! half >= reach + cell * 0.75, "radius #{radius}: the picture is too small for the hole"
    end
  end

  # The edge of the dark is water, and water does not hold still: the picture
  # is a sheet of frames in which waves run round the rim, and the edge walks
  # through them. One sprite, as before — it only changes which piece it shows.
  def test_the_edge_of_the_dark_moves(args, assert)
    game = diving(args)
    args.state.player_x = 640
    args.state.player_y = 360

    now = game.fog_edge(300, [0, 0, 0], 0)
    later = game.fog_edge(300, [0, 0, 0], Game::FOG_FRAME_TICKS)

    assert.false! [now[:tile_x], now[:tile_y]] == [later[:tile_x], later[:tile_y]],
                  "a frame on, it shows another piece of the sheet"
    assert.equal! [now[:x], now[:y], now[:w], now[:h]], [later[:x], later[:y], later[:w], later[:h]],
                  "and lies where it lay: the steps it covers have not moved"
  end

  def test_the_edge_holds_a_frame_for_a_while_and_comes_round(args, assert)
    game = diving(args)

    assert.equal! game.fog_frame(0), game.fog_frame(Game::FOG_FRAME_TICKS - 1), "held, not flickered"
    assert.equal! game.fog_frame(Game::FOG_FRAMES * Game::FOG_FRAME_TICKS), game.fog_frame(0), "and round again"
    seen = (0...Game::FOG_FRAMES).map { |i| game.fog_frame(i * Game::FOG_FRAME_TICKS) }
    assert.equal! seen.uniq.length, Game::FOG_FRAMES, "every frame once on the way"
  end

  def test_every_frame_of_the_edge_is_on_the_sheet(args, assert)
    game = diving(args)
    args.state.player_x = 640
    args.state.player_y = 360
    sheet_w = Game::FOG_COLS * Game::FOG_TILE
    sheet_h = Game::FOG_ROWS * Game::FOG_TILE

    assert.equal! Game::FOG_COLS * Game::FOG_ROWS, Game::FOG_FRAMES
    Game::FOG_FRAMES.times do |i|
      edge = game.fog_edge(300, [0, 0, 0], i * Game::FOG_FRAME_TICKS)
      assert.true! edge[:tile_x] >= 0 && edge[:tile_x] + edge[:tile_w] <= sheet_w, "frame #{i} leaves the sheet sideways"
      assert.true! edge[:tile_y] >= 0 && edge[:tile_y] + edge[:tile_h] <= sheet_h, "frame #{i} leaves it downwards"
      assert.equal! edge[:tile_w], Game::FOG_TILE
    end
  end

  def test_the_soft_edge_is_what_was_cut_for_the_picture(args, assert)
    # tools/make_scenery_sprites.rb makes every frame of fog.png solid from
    # 0.72 of its half-width, and refuses to write one that is not. The test
    # above leans on that number.
    game = diving(args)
    assert.true! game.fog_pad(300) > game.fog_pad(120), "a wide view gets a wide edge"
  end
end
