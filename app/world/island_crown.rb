# The land of an island: its skyline, the form it is rolled in — ridge, horn,
# table, twin, stacks — the straits and blue holes that come with some of
# them, and the terrace the shop stands on. Reopens IslandWorld
# (island_world.rb).
class IslandWorld
  def beach_top?(world_x, crown)
    crown > WATERLINE_Y && crown <= WATERLINE_Y + BEACH_SAND_HEIGHT &&
      sand_side?(span_t_at(WorldGenerator.terrace_start(world_x)))
  end

  # How much level ground the shop's island keeps around its middle, and how
  # high that terrace sits. A market row is 336 px of stall; standing it on a
  # terrace narrower than itself left the far end hanging over the drop, and
  # anchoring the sprite to the lowest rock under it only turned the overhang
  # into a building dug into a step. The ground is the thing that should give.
  # (A method, not a constant: this file is required from the top of main.rb and
  # WATERLINE_Y is defined below those requires — reaching for it here takes the
  # game down at boot, the same trap app/world/gear.rb documents.)
  MARKET_SPAN = 460
  MARKET_RISE = 190 # how high the market terrace stands over the water
  MARKET_TREAD = 64 # ... and how far along the ground each step off it runs.
                    # CROWN_STEP down per tread is a third of a stride, so the
                    # way off the terrace is also the way back onto it

  def market_top
    WATERLINE_Y + MARKET_RISE
  end

  # The skyline. An envelope pins the rock down to the water at both ends —
  # steeply, so the island has flanks rather than being a dome — while noise
  # sampled from the world position gives it summits, shoulders and saddles of
  # its own. It is all read at the terrace a column belongs to, so the profile
  # steps in plateaus of varying width instead of curving.
  def crown_y_at(world_x)
    return market_top if market_ground?(world_x)

    x = WorldGenerator.terrace_start(world_x)
    y = walkable_crown[x] || shaped_crown(x)
    # Read at the true x, not the terrace's: market_ground? is, and a skirt that
    # disagreed with the flat about where the flat ends left the 78 px step
    # standing in the terrace that straddles the edge.
    y = market_skirt(world_x, y)
    y = WATERLINE_Y + CROWN_MAX if y > WATERLINE_Y + CROWN_MAX
    y
  end

  # The crown of a terrace as its form shapes it, before anything is done
  # about whether it can be walked.
  def shaped_crown(terrace_x)
    t = span_t_at(terrace_x)
    return strait_floor_at(terrace_x) if strait_at?(t)

    y = raw_crown_at(terrace_x)
    if sand_side?(t)
      # A rock coast's lowest rock stands SHORE_LIP proud of the water, which
      # from floating is a step far past a stride — that is what makes it a wall.
      # Sand starts BEACH_TOE *under* the water instead, so its first terrace is
      # within reach of a floating diver and he wades up it.
      y -= SHORE_LIP + BEACH_TOE
      y = shelf_ceiling if !crossable? && y > shelf_ceiling
    end
    (y / CROWN_STEP).floor * CROWN_STEP
  end

  WADE_STEP = 48 # the most one terrace of a beach may stand over the next: his stride

  # Every terrace of sand, held to what can be walked: none more than a stride
  # above the one beside it, either way. Keyed by where the terrace starts.
  #
  # That no beach dropped him down a step he could not climb back up was true
  # of the ridge, by the numbers it happened to be built from, and it was only
  # ever checked. A table's ends and a strait's banks are steeper than a
  # ridge's shore, so it is made true here instead: each run of sand is walked
  # once each way and whatever stands too high over its neighbour is taken down
  # to a stride above it. Rock is left alone — a cliff is supposed to be one.
  def walkable_crown
    @walkable_crown ||= begin
      held = {}
      run = []
      x = WorldGenerator.terrace_start(first_x)
      while beach? && x < last_x
        if sand_side?(span_t_at(x))
          run << [x, shaped_crown(x)]
        else
          hold_to_a_stride(run, held)
          run = []
        end
        x += WorldGenerator.terrace_width(x)
      end
      hold_to_a_stride(run, held)
      held
    end
  end

  def hold_to_a_stride(run, held)
    (1...run.length).each do |i|
      most = run[i - 1][1] + WADE_STEP
      run[i][1] = most if run[i][1] > most
    end
    (run.length - 2).downto(0) do |i|
      most = run[i + 1][1] + WADE_STEP
      run[i][1] = most if run[i][1] > most
    end
    run.each { |terrace_x, y| held[terrace_x] = y }
  end

  # The ground stepping down off the market terrace.
  #
  # Without it the flat was simply stamped in at market_top with nothing joining
  # it to the rock on either side. On the eastern side the island's own crown
  # stands 78 px lower, and 78 px is past a stride and past a hop — so walking
  # east off the market was a one-way trip, with water beyond it deeper than the
  # suit is rated for. A playtester walked out there and lost the roll he was
  # carrying (#16). Note which side broke: the western edge happened to roll
  # within a stride, so the terrace could be climbed *onto* from one side and not
  # the other, which is precisely the shape of a trap.
  #
  # A staircase rather than a ramp, because the island steps in plateaus
  # everywhere else — and because a staircase is what makes the guarantee
  # checkable: CROWN_STEP down per MARKET_TREAD across is a step he can always
  # take back up. It is a floor under the island's own crown rather than a
  # replacement for it, so it stops mattering the moment the rock stands higher
  # than the stairs, and it has died away to the waterline long before the shore.
  def market_skirt(world_x, y)
    return y unless @sector == SHOP_SECTOR

    over = (world_x - self.class.centre_x(SHOP_SECTOR)).abs.to_i - MARKET_SPAN / 2
    return y if over <= 0

    stair = market_top - (over.idiv(MARKET_TREAD) + 1) * CROWN_STEP
    y > stair ? y : stair
  end

  # The flat the market stands on — only on the shop's own island, and only
  # across its middle, so every other island keeps its rolled silhouette.
  def market_ground?(world_x)
    return false unless @sector == SHOP_SECTOR

    (world_x - self.class.centre_x(SHOP_SECTOR)).abs <= MARKET_SPAN / 2
  end

  # The island's silhouette before any of this: rock coast everywhere, the shape
  # it has always had. The shelf is measured against it, so it has to be readable
  # on its own.
  def raw_crown_at(world_x)
    x = WorldGenerator.terrace_start(world_x)
    shape = if form == :table
              # A table has had its summits and saddles planed off it.
              0.76 + Noise.value(x, 320, SHAPE_SEED) * 0.1
            else
              0.45 +
                Noise.value(x, 320, SHAPE_SEED) * 0.45 +
                Noise.value(x, 110, SHAPE_SEED + 3) * 0.15
            end
    WATERLINE_Y + SHORE_LIP + peak * FORM_HEIGHT[form] * envelope(span_t_at(x)) * shape
  end

  FORM_HEIGHT = { ridge: 1.0, horn: 1.1, table: 1.0, twin: 1.0, stacks: 0.7 }.freeze
  STRAIT_BANK = 0.11  # share of the island over which the rock climbs out of a strait
  STRAIT_DEPTH = 128  # px of water in a strait at the least; up to 32 more
  STRAIT_SHOAL = 32   # ... and at its banks
  HOLE_W = 96         # px across a blue hole at its narrowest
  HOLE_FUNNEL = 128   # ... and the widest its funnel reaches to either side

  # How much of its height the island has this far along it, 0..1: its
  # silhouette before the noise. Steep at the shore and broad up top for a
  # ridge; the other forms each bend that their own way, and a strait cuts it
  # down to nothing.
  def envelope(t)
    arch = case form
           when :horn
             # The summit pulled to one side: where sin peaks, t**k is a half.
             Math.sin(Math::PI * t**(@horn_west ? 0.55 : 1.9))**0.9
           when :table
             steep = Math.sin(Math::PI * t) * 2.6
             (steep > 1.0 ? 1.0 : steep)**0.6
           when :stacks
             # Low, and as tall at the ends of the row as in the middle of it:
             # on a ridge's curve the outer two never broke the surface.
             steep = Math.sin(Math::PI * t) * 3.2
             (steep > 1.0 ? 1.0 : steep)**0.6
           else
             Math.sin(Math::PI * t)**0.55
           end
    arch * out_of_the_strait(t)
  end

  # Where the water lies across the island: [middle, half-width], as shares of
  # its span.
  def straits
    @straits ||= case form
                 when :twin then [[@strait_at, @strait_half]]
                 when :stacks
                   shift = (@strait_at - 0.5) * 0.3
                   [[0.31 + shift, 0.035], [0.67 + shift, 0.04]]
                 else []
                 end
  end

  def strait_at?(t)
    straits.any? { |at, half| (t - at).abs <= half }
  end

  # 0 in a strait, 1 well clear of one, and the bank between.
  def out_of_the_strait(t)
    least = 1.0
    straits.each do |at, half|
      clear = ((t - at).abs - half) / STRAIT_BANK
      return 0.0 if clear <= 0.0
      next if clear >= 1.0

      bank = Math.sin(Math::PI / 2 * clear)**0.55
      least = bank if bank < least
    end
    least
  end

  # The bottom of a strait: the island's own rock, a little under the water.
  def strait_floor_at(terrace_x)
    # A bowl: deepest in the middle and shoaling toward either bank, so the
    # banks are not two walls standing in a trough. And a slow roll over that,
    # not a roll of the dice per terrace — that came out as battlements.
    t = span_t_at(terrace_x)
    at, half = straits.min_by { |middle, _| (t - middle).abs }
    across = 1.0 - ((t - at).abs / half)
    across = 0.0 if across < 0.0
    bowl = Math.sin(Math::PI / 2 * across)**0.6
    deep = STRAIT_DEPTH - STRAIT_SHOAL + Noise.value(terrace_x, 180, RELIEF_SEED + 16) * 40
    WATERLINE_Y - STRAIT_SHOAL - step8(deep * bowl)
  end

  # Under a strait on a beach island the floor is sand: a lagoon.
  def lagoon_sand?(world_x, crown)
    return false if crown > WATERLINE_Y

    # Not down the throat of a blue hole: sand does not lie on a wall.
    hole = blue_hole
    return false if hole && world_x > hole[:from] - HOLE_FUNNEL && world_x < hole[:to] + HOLE_FUNNEL

    t = span_t_at(WorldGenerator.terrace_start(world_x))
    strait_at?(t) && sand_side?(t)
  end

  # A hole through the floor of a twin's strait, straight down into the tunnel
  # — where one fits. It may not come down through a chamber (the air would be
  # gone) or anywhere its funnel would reach one, so it is tried in the middle
  # of the strait and then toward either bank, and where none of the three is
  # clear the strait simply has a floor.
  def blue_hole
    return @blue_hole if @hole_sought

    @hole_sought = true
    @blue_hole = nil
    return nil unless form == :twin && @holed

    at, half = straits.first
    [0.0, -0.55, 0.55].each do |lean|
      from = snap(first_x + (span * (at + half * lean)).to_i) - HOLE_W / 2
      to = from + HOLE_W
      keep = HOLE_FUNNEL + APRON
      next if chambers.any? { |c| c[:to] + keep > from && c[:from] - keep < to }
      next unless strait_at?(span_t_at(from)) && strait_at?(span_t_at(to))

      @blue_hole = { from: from, to: to }
      break
    end
    @blue_hole
  end

  def blue_hole_at?(world_x)
    hole = blue_hole
    !hole.nil? && world_x >= hole[:from] && world_x < hole[:to]
  end

  # The rock round a blue hole: thinner toward it from above and from below,
  # so it is a funnel both ways and not a bore. Only the strait's own floor is
  # taken down — never a bank, which somebody may be standing on.
  def beside_the_hole(ceiling, crown, world_x)
    hole = blue_hole
    return [ceiling, crown] unless hole

    west = world_x < hole[:from]
    distance = west ? hole[:from] - world_x : world_x - hole[:to] + World::COLUMN_WIDTH
    width = slope_width(crown - ceiling, NOSE)
    width = HOLE_FUNNEL if width > HOLE_FUNNEL
    return [ceiling, crown] if distance > width

    bite = slope_share(distance - World::COLUMN_WIDTH, width, west ? hole[:from] : hole[:to], 17)
    thick = crown - ceiling
    lowered = strait_at?(span_t_at(WorldGenerator.terrace_start(world_x))) ? crown - step8(thick * bite * 0.5) : crown
    [ceiling + step8(thick * bite * 0.5), lowered]
  end
end
