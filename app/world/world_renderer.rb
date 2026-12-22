# Draws the visible slice of the world through the camera: water, sky, sea floor,
# decorations and the home boat. Reopens Game so the underwater scenes can just
# call render_world. The World itself is pure data (app/world/world.rb) and which
# segments are on screen is world_stream.rb's job; all the sprite building is here.
class Game
  WATER_BANDS = 24      # horizontal strips the water gradient is drawn in
  BOAT_HINT_W = 460
  AIR_COLOR = [20, 26, 32]            # the gloom inside an air chamber
  AIR_SURFACE_COLOR = [150, 190, 205] # the water surface trapped under it
  BOAT_SPRITE = { path: "sprites/decor/boat.png", w: 41, h: 20 }
  # The same boat with her ladder hauled in, for when she is making way — one
  # trailing over the side at seven pixels a tick is a ladder somebody is about
  # to lose. Same size, so nothing but the path changes.
  BOAT_UNDERWAY_SPRITE = { path: "sprites/decor/boat_underway.png", w: 41, h: 20 }

  DECOR_SPRITES = {
    "seaweed"  => { path: "sprites/decor/seaweed.png",  w: 14, h: 44 },
    "coral"    => { path: "sprites/decor/coral.png",    w: 28, h: 30 },
    "starfish" => { path: "sprites/decor/starfish.png", w: 16, h: 16 },
    "palm"     => { path: "sprites/decor/palm.png",     w: 20, h: 16 },
    "bush"     => { path: "sprites/decor/bush.png",     w: 12, h: 7 },
    "grass"    => { path: "sprites/decor/grass.png",    w: 12, h: 5 },
    "gull"     => { path: "sprites/decor/gull.png",     w: 12, h: 4 },
    "palm_small" => { path: "sprites/decor/palm_small.png", w: 14, h: 10 },
    "driftwood"  => { path: "sprites/decor/driftwood.png",  w: 14, h: 5 },
    "crab"       => { path: "sprites/decor/crab.png",       w: 12, h: 6 },
    "flag"       => { path: "sprites/decor/flag.png",       w: 12, h: 10 },
    "rock"       => { path: "sprites/decor/rock.png",       w: 14, h: 10 },
    "fern"       => { path: "sprites/decor/fern.png",       w: 14, h: 9 },
    "shop"       => { path: "sprites/decor/shop.png",       w: 152, h: 44 },
    # The wood. Kept in step with what tools/make_decor_sprites.rb prints —
    # tests/vegetation_tests.rb holds this table against the pictures.
    "broadleaf"   => { path: "sprites/decor/broadleaf.png",   w: 20, h: 15 },
    "tree_fern"   => { path: "sprites/decor/tree_fern.png",   w: 15, h: 11 },
    "banana"      => { path: "sprites/decor/banana.png",      w: 15, h: 10 },
    "snag"        => { path: "sprites/decor/snag.png",        w: 8,  h: 10 },
    "flower_bush" => { path: "sprites/decor/flower_bush.png", w: 12, h: 7 },
    "cannon"      => { path: "sprites/decor/cannon.png",      w: 20, h: 9 },
    "barrel"      => { path: "sprites/decor/barrel.png",      w: 10, h: 6 },
    "wheel"       => { path: "sprites/decor/wheel.png",       w: 11, h: 14 },
    "anchor"      => { path: "sprites/decor/anchor.png",      w: 9,  h: 11 },
    "chest"       => { path: "sprites/decor/chest.png",       w: 12, h: 8 },
    # The sea floor's own growth, as tools/make_seabed_sprites.rb prints it.
    "sea_grass"  => { path: "sprites/decor/sea_grass.png",  w: 14, h: 10 },
    "shell"      => { path: "sprites/decor/shell.png",      w: 8,  h: 6 },
    "pebbles"    => { path: "sprites/decor/pebbles.png",    w: 14, h: 5 },
    "sponge"     => { path: "sprites/decor/sponge.png",     w: 14, h: 12 },
    "anemone"    => { path: "sprites/decor/anemone.png",    w: 12, h: 9 },
    "tube_worms" => { path: "sprites/decor/tube_worms.png", w: 10, h: 10 },
    "bones"      => { path: "sprites/decor/bones.png",      w: 22, h: 7 },
    "boulder"    => { path: "sprites/decor/boulder.png",    w: 18, h: 10 },
    "kelp"       => { path: "sprites/decor/kelp.png",       w: 18, h: 84 },
  }

  # How far, in degrees, a thing leans to and fro in the current. Whatever is
  # not listed stands still.
  DECOR_SWAY = { "seaweed" => 3, "kelp" => 1.4, "sea_grass" => 4, "anemone" => 2 }.freeze

  # A shark only prowls in shark biomes, and never while the diver is up
  # breathing at the surface — but one that was on his heels when he left its
  # water is still on them (carry_the_shark).
  def shark_present?
    !at_open_surface? && (current_world.biome.shark || !!state.shark_follows)
  end

  # At the surface you only see the water surface and the sky — the fish below
  # are out of view. Underwater the swarm is drawn.
  def fauna_visible?
    !at_open_surface?
  end

  # From up in the air you don't see *through* the water: the sea floor, the
  # things growing on it and anything in a cave are all out of view, and rock
  # only shows where it breaks the surface. Dip your head under and it's there.
  def submerged_visible?
    !at_open_surface?
  end

  # Brighter biomes (low fog) let the diver see farther; the dark deep closes in.
  # Depth tightens it further: the deeper you go, the less you see coming.
  def fog_radius(biome)
    bare = (120 + 290 * (1.0 - biome.fog)) * (0.55 + 0.45 * light_at(state.depth_y))
    (bare * sight_factor).to_i # ... and a better mask sees through more of it
  end

  # The box of screen the fog leaves open, as [left, right, low, high] — or nil
  # where there is no fog and the whole screen is on show.
  #
  # The fog is opaque and it is a circle, so terrain outside it is built, drawn,
  # and then painted straight over. Across the sea that is about seven rects in
  # ten. Everything that draws the sea draws the fog with it (render_fog), so
  # the same three conditions decide both — which is what keeps this from
  # cutting a hole in a picture that has nothing over it: the surface, the
  # framing screens where the diver floats at the boat, and the boat itself.
  #
  # A cell of slack either side, because the fog is snapped out to its own grid
  # and the clear circle can reach that much further than the radius says.
  def fog_window
    return nil unless FOG_OF_WAR
    return nil if at_open_surface?
    return nil if state.aboard

    radius = sight_radius
    reach = radius + fog_pad(radius) + FogOfWar::CELL
    [state.player_x - reach, state.player_x + reach, state.player_y - reach, state.player_y + reach]
  end

  # Tint the fog with the biome's deep water so it blends instead of a flat blue,
  # and let it darken with depth along with the water itself.
  def fog_color(biome)
    b = biome.water_bottom
    dim = 0.45 * (0.35 + 0.65 * light_at(state.depth_y))
    shaded([b[0] * dim, b[1] * dim, b[2] * dim])
  end

  # Draw the visible slice of the world: water fills the screen (the diver's
  # biome, shaded by how deep the camera is looking), sky covers whatever lies
  # above the waterline, then every on-screen segment's floor and decorations
  # scroll past, and the home boat if the starting segment is in view.
  def render_world
    outputs.sprites << world_water(current_world)
    outputs.sprites << sea_depth # the far ground, the light, the specks — behind everything
    outputs.sprites << swell     # ... or, from the air, the sky lying on the water
    outputs.sprites << sky_fill
    # Distance, before anything near is drawn: the island has to occlude it.
    render_backdrop
    outputs.sprites << surface_line
    # Her, then the rock. Steering has one axis, so there is no navigating round
    # an island — rather than make it a wall she goes *astern* of it, and the
    # only thing that takes is being painted before it. She reappears the far
    # side, which is exactly what watching a boat pass behind a headland looks
    # like.
    render_home_boat
    window = fog_window
    visible_world_indices.each do |index|
      world = world_at(index)
      dx = chunk_offset_x(index)
      outputs.sprites << world_floor(world, dx, window) if submerged_visible?
      outputs.sprites << world_roof(world, dx, window)
      outputs.sprites << world_air(world, dx) if submerged_visible?
      outputs.sprites << world_decorations(world, dx)
    end
    render_shop_hut
    # Not while he is talking: the bubble hangs over the same stall, and the two
    # were drawn straight through each other.
    render_shop_hint if at_the_shop? && !game_paused? && !islander_speaking?
    render_camp
    render_islanders
    render_ball
    unless game_paused?
      render_islander_hint
      render_islander_speech
    end
    # The card is not the boat: it has to stay readable when she is behind an
    # island, so it is drawn with the rest of the writing rather than with her.
    # Not while the boat screen is up either — labels always draw over sprites
    # in DragonRuby, so its text would come straight through the menu panel
    # even though its own backing box sits behind it.
    render_boat_hint if home_visible? && at_the_boat? && !game_paused?
  end

  def render_home_boat
    return unless home_visible?
    return if boat_behind_island?

    render_wake
    outputs.sprites << home_boat
  end

  # The view every screen outside the water is built on: the game's own sea, its
  # own renderer, parked beside the boat and high enough to hold the horizon.
  #
  # It is the reason those screens look like the game rather than like title
  # cards — an abstract gradient behind a menu is somebody else's picture. Only
  # the camera moves; the diver is floating at the surface, so submerged_visible?
  # is false and the sea floor stays out of it, which is the clean horizon this
  # wants. HORIZON is where the waterline lands on screen, and menus hang their
  # own layout off it.
  HORIZON = 470
  BOAT_VIEW_X = 380 # how far right of the boat the camera looks, so it sits left

  def render_boat_horizon
    state.camera_x = boat_x - CAMERA_ANCHOR_X + BOAT_VIEW_X
    state.camera_y = WATERLINE_Y - HORIZON
    render_world
  end

  # Two, not three. At three the stall stood three and a bit divers high: the
  # counter came up over his head, the trestle table with it, and the man
  # behind it read as twice his size. It is a market stall on a beach, not a
  # civic building — the whole thing was simply drawn too big for the world,
  # which is one number rather than three details to nudge.
  SHOP_SCALE = 2
  SHOP_REACH = 220 # how close counts as being at the stalls — it is a row of
                   # them now, so the reach covers its whole width

  # Where the hut stands, in world coordinates. Read off the island that is
  # actually stamped there rather than off the island's own maths: if the two
  # ever disagreed the shop would hang in the air or sit buried, and the world
  # is the one that is true.
  def shop_x
    IslandWorld.centre_x(IslandWorld::SHOP_SECTOR)
  end

  # The *lowest* rock under the whole width of the stall, not the height at its
  # middle. The island is terraced, so a stall centred on a step had its far end
  # hanging in the air over the drop — counter, boards and all. Sitting it on the
  # lowest ground buries a pixel or two of the near end instead, which reads as a
  # building dug into a slope rather than one floating off a cliff.
  def shop_ground_y
    sprite = DECOR_SPRITES["shop"]
    half = sprite[:w] * SHOP_SCALE / 2
    crowns = [shop_x - half, shop_x, shop_x + half].map do |x|
      slabs = world_at(x.idiv(SCREEN_WIDTH)).slabs_at(x % SCREEN_WIDTH)
      slabs.empty? ? nil : slabs.map { |slab| slab[:crown] }.max
    end.compact
    return nil if crowns.empty?

    crowns.min
  end

  # On the island, on foot, near the door. On foot matters: you cannot shop by
  # treading water underneath it.
  def at_the_shop?
    return false unless on_land?

    ground = shop_ground_y
    return false unless ground

    (state.diver_global_x - shop_x).abs <= SHOP_REACH
  end

  def shop_hut_visible?
    visible_world_indices.include?(shop_x.idiv(SCREEN_WIDTH))
  end

  def render_shop_hut
    return unless shop_hut_visible?

    ground = shop_ground_y
    return unless ground

    sprite = DECOR_SPRITES["shop"]
    outputs.sprites << { x: shop_x - state.camera_x - sprite[:w] * SHOP_SCALE / 2,
                         y: ground - state.camera_y,
                         w: sprite[:w] * SHOP_SCALE, h: sprite[:h] * SHOP_SCALE,
                         path: sprite[:path] }
  end

  def light_at(world_y)
    SeaLight.at(world_y)
  end

  # The ground of a segment — its sea floor, and the rock standing in it — is
  # painted once and kept with the segment (Terrain). A frame asks the sheets
  # for what is in view: dx is where the segment's west end is on the screen,
  # window the box the fog leaves open (fog_window) — the fog is opaque, so
  # whatever lies outside it would be placed, drawn, and painted straight over.
  def world_floor(world, dx, window = nil)
    sheet = world.kept(:floor) { Terrain.floor(world, east_sea(world)) }
    show(sheet, world, dx, window)
  end

  # From up in the air the sea hides the rock below its surface, so there are
  # as many pictures of a segment's rock as there are places that surface cuts
  # it: none under water, the waterline afloat, her keel aboard.
  def world_roof(world, dx, window = nil)
    cut = submerged_visible? ? nil : surface_clip_y
    sheet = world.kept([:roof, cut]) { Terrain.roof(world, east_sea(world), cut) }
    show(sheet, world, dx, window)
  end

  def show(sheet, world, dx, window)
    sheet.visible(dx - world.index * SCREEN_WIDTH, state.camera_y, on_screen(window),
                  Terrain.glow(state.camera_y), day_shade)
  end

  # The window, and no more of it than there is screen: in clear water the
  # circle is larger than the picture, and what it reaches past the edge is
  # ground nobody is shown either.
  def on_screen(window)
    return nil unless window

    [[window[0], 0].max, [window[1], SCREEN_WIDTH].min, [window[2], 0].max, [window[3], SCREEN_HEIGHT].min]
  end

  # Where the sea stops you seeing rock. From in the water that is the waterline
  # itself: an island is a wall of sand ending at the surface, and the skerries
  # in front of it are the only warning that there is more underneath.
  #
  # Aboard the boat it has to reach a little deeper, because *she* reaches a
  # little deeper — with the cut exactly at the waterline there was nothing
  # drawn to cover her hull and her ladder, and they showed straight through the
  # island she was passing. Only as far as her keel: any more and the sea starts
  # giving away what is under it, which it is not supposed to do.
  def surface_clip_y
    state.aboard ? WATERLINE_Y - BOAT_DRAUGHT : WATERLINE_Y
  end

  # Air trapped under rock — the cave's own little sky, with the water surface
  # inside drawn as a bright line along its bottom edge.
  def world_air(world, dx)
    world.air_pockets.flat_map do |air|
      x = air[:x] + dx
      y = air[:y] - state.camera_y
      [
        { x: x, y: y, w: air[:w], h: air[:h],
          r: AIR_COLOR[0], g: AIR_COLOR[1], b: AIR_COLOR[2], path: :solid },
        { x: x, y: y - 2, w: air[:w], h: 4,
          r: AIR_SURFACE_COLOR[0], g: AIR_SURFACE_COLOR[1], b: AIR_SURFACE_COLOR[2], path: :solid },
      ]
    end
  end

  def world_decorations(world, dx)
    decorations = world.decorations
    decorations = decorations.select { |d| d[:y] >= WATERLINE_Y } unless submerged_visible?
    decorations.map do |d|
      sprite = DECOR_SPRITES[d[:kind]]
      lean = DECOR_SWAY[d[:kind]]
      sway = lean ? Math.sin((Kernel.tick_count + d[:x]) / 45.0) * lean : 0
      drift_x, drift_y = decor_drift(d)
      tint = decor_tint(d, world)
      {
        x: d[:x] + dx + drift_x,
        y: d[:y] - state.camera_y + drift_y,
        w: sprite[:w] * d[:scale],
        h: sprite[:h] * d[:scale],
        path: sprite[:path],
        anchor_x: 0.5,
        anchor_y: 0,
        angle: sway,
        r: tint[0], g: tint[1], b: tint[2],
      }
    end
  end

  # Decorations keep their own colour but lose light with depth, so nothing glows
  # down in the dark.
  def decor_tint(d, _world)
    shaded([255 * light_at(d[:y])] * 3)
  end

  # Most decor stands still. Gulls don't — they drift over the coast on a long,
  # lazy loop — and the crabs scuttle a few steps along the beach.
  def decor_drift(d)
    phase = Kernel.tick_count + d[:x]
    case d[:kind]
    when "gull" then [Math.sin(phase / 150.0) * 190, Math.sin(phase / 47.0) * 14]
    when "crab" then [Math.sin(phase / 90.0) * 26, 0]
    else [0, 0]
    end
  end

  # The diver's home: a small boat bobbing on the waterline over the starting
  # waterline wherever it is moored (state.boat_x). The diver spawns beside it.
  # boat_x is her *middle*, hence the anchor. It used to be her left edge, which
  # is only ever a corner of a picture and not a place a boat is — everything
  # measuring against her (how close counts as home, whether an island is across
  # her) was quietly out by half a hull.
  #
  # She is drawn pointing the way she was last driven. The motor is at her stern
  # in the drawing, so turning the picture round is what keeps it there instead
  # of leaving her steaming along backwards.
  def home_boat
    scale = 4
    bob = Math.sin(Kernel.tick_count / 45.0) * 4
    {
      x: boat_x - state.camera_x,
      y: WATERLINE_Y - 20 + bob - state.camera_y, # hull and ladder reach into the water
      w: BOAT_SPRITE[:w] * scale,
      h: BOAT_SPRITE[:h] * scale,
      anchor_x: 0.5,
      flip_horizontally: boat_heading.negative?,
      path: state.aboard ? BOAT_UNDERWAY_SPRITE[:path] : BOAT_SPRITE[:path],
    }
  end

  # A little card over the boat while you're alongside it: this is home, and this
  # is what home does for you. Only shown when you're actually there, so it reads
  # as the boat talking rather than as a permanent caption. The card is anchored
  # by its *top* and grows downward, so adding lines can never push it off the top
  # of the screen; the repair line shows (blinking) only while the suit is
  # actually being patched up.
  # Before the first dive the card carries the story instead of the actions —
  # same card, same place, so the opening is something the boat says rather than
  # a screen to click past.
  BOAT_TAG_W = 300

  # Wide for the lines at the wheel, narrow for the tag that asks you aboard.
  def boat_hint_width
    state.aboard ? BOAT_HINT_W : BOAT_TAG_W
  end

  def render_boat_hint
    render_boat_card(boat_action_lines, boat_hint_width,
                     boat_x - state.camera_x,
                     WATERLINE_Y + 210 - state.camera_y)
  end

  SHOP_HINT_W = 400

  # The same card the boat gets, over the hut. Without it the shop was a
  # building you could stand in front of and nothing else: the boat tells you
  # every key it answers to, and a shop that keeps its own key a secret is a
  # shop nobody opens. (Which is exactly what happened.)
  def render_shop_hint
    ground = shop_ground_y
    return unless ground

    render_boat_card(shop_action_lines, SHOP_HINT_W,
                     shop_x - state.camera_x,
                     ground + DECOR_SPRITES["shop"][:h] * SHOP_SCALE + 150 - state.camera_y)
  end

  # Both things you can do here on one card, rather than a second card floating
  # over this one saying "[ E ] ansprechen": the stall and the man behind it are
  # one place, and two panels stacked on the same spot is how it looked when
  # they were kept apart.
  def shop_action_lines
    [{ text: SHOP_NAME, size: 2, color: [232, 244, 252] },
     { text: "[ L ]  Ausrüstung kaufen", size: 0, color: [232, 226, 150] },
     { text: "[ E ]  #{SHOP_KEEPER} ansprechen", size: 0, color: [232, 226, 150] },
     { text: "#{state.credits} Cr dabei", size: 0, color: [150, 198, 224] }]
  end

  # Under way the card has one job — say how to stop and what stopping costs.
  # The list of things you can do at a moored boat is not a list you can act on
  # while you are steering it.
  def sailing_lines
    sectors = ((boat_x - state.boarded_x.to_i).abs / SCREEN_WIDTH.to_f).round
    [{ text: "Unterwegs", size: 2, color: [232, 244, 252] },
     { text: "←  →   steuern", size: 0, color: [150, 198, 224] },
     { text: "[ E ]  hier ankern", size: 0, color: [232, 226, 150] },
     { text: "Sprit bisher: #{sectors * BOAT_FUEL} Cr",
       size: 0, color: [232, 202, 150] }]
  end

  # In the water she only asks you aboard. Everything she answers to is on
  # the deck (app/scenes/deck.rb) — this used to be the list of it, a card that
  # had grown to cover the boat it hung over.
  def boat_action_lines
    return sailing_lines if state.aboard

    lines = [{ text: "Dein Boot", size: 2, color: [232, 244, 252] }]
    lines << { text: "Anzug wird repariert", size: 0, color: [232, 202, 150], blink: true } if repairing_suit?
    lines << { text: "[ L ]  an Bord gehen", size: 0, color: [232, 226, 150] }
    lines
  end

  # The colour the job is named in on the deck: its own state is worth a
  # glance, since a job already delivered is not something to go and read.
  def boat_card_assignment_ink
    return [180, 214, 180] if assignment_paid?
    return [232, 226, 150] if assignment_done?

    [150, 198, 224]
  end

  # Anchored rather than pinned to the boat: the shop uses the same card, over
  # its own hut. It hangs *down* from `top` so a long card can never run off the
  # upper edge of the screen.
  def render_boat_card(lines, width, x, top)
    pad = 16
    height = pad + 12
    lines.each { |line| height += boat_line_height(line) }

    left = x - width / 2

    outputs.sprites << { x: left, y: top - height, w: width, h: height,
                         r: 18, g: 42, b: 66, a: 220, path: :solid }
    outputs.sprites << { x: left, y: top - 3, w: width, h: 3,
                         r: 120, g: 190, b: 220, a: 190, path: :solid }

    ly = top - pad
    lines.each do |line|
      unless line[:blink] && !Kernel.tick_count.idiv(30).even? # blink: dark half of the cycle
        outputs.labels << { x: x, y: ly, text: line[:text], size_enum: line[:size],
                            alignment_enum: 1, vertical_alignment_enum: 2,
                            r: line[:color][0], g: line[:color][1], b: line[:color][2] }
      end
      ly -= boat_line_height(line)
    end
  end

  def boat_line_height(line)
    line[:size] >= 2 ? 34 : 26
  end

  # The boat only patches the suit up when there's damage to mend.
  def repairing_suit?
    state.suit < SUIT_MAX
  end
end
