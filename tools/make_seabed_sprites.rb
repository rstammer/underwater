# Generates what grows and lies on the sea floor, beyond the seaweed, coral and
# starfish every sea shares — same approach as the other sprite tools, and it
# borrows their PNG writer. Runs in MRI: this is an authoring tool.
#
#   ruby tools/make_seabed_sprites.rb
#
# Each picture is ASCII art with a palette of its own, '.' transparent, drawn
# standing on its bottom row. The kelp is the exception: it is too tall to type,
# so it is grown — a stalk that leans from side to side, with a blade and a
# float at every turn.
#
# The sizes it prints go into DECOR_SPRITES in app/world/world_renderer.rb;
# tests/vegetation_tests.rb holds that table against the pictures.
require_relative "make_species_sprites"

SEABED_OUT = "sprites/decor"

SEABED = {
  "sea_grass" => {
    palette: { "G" => [58, 122, 84], "g" => [104, 170, 104], "l" => [156, 206, 128] },
    art: [
      "..l.....l.....",
      "..g....lg...l.",
      ".lg....gG..lg.",
      ".gG.l..gG..gG.",
      ".gG.g..G..lgG.",
      ".G..gG.G..gG..",
      ".G.lgG.Gl.gG..",
      ".G.gG..Gg.G...",
      ".GgG...GgGG...",
      "..GG...GGG....",
    ],
  },

  "shell" => {
    palette: { "P" => [244, 214, 200], "p" => [226, 170, 160], "d" => [170, 120, 118] },
    art: [
      "..pPPp..",
      ".PpPPpP.",
      "PpPpPpPP",
      "PpPpPpPp",
      ".PPPPPP.",
      "..dddd..",
    ],
  },

  "pebbles" => {
    palette: { "R" => [150, 146, 140], "r" => [198, 194, 186], "d" => [104, 100, 98] },
    art: [
      "....rr........",
      "..rrRRr....rr.",
      ".rRRRRRr.rrRRr",
      ".RRRRRRdrRRRRd",
      ".dRRRRdddRRRdd",
    ],
  },

  "sponge" => {
    palette: { "O" => [226, 150, 60], "o" => [250, 204, 110], "d" => [120, 62, 40], "D" => [176, 104, 44] },
    art: [
      "...oo.........",
      "..oOOo....oo..",
      "..OddO...oOOo.",
      "..OOOD...OddO.",
      "..OOoD...OOOD.",
      "..OOOD.oo.OoD.",
      "..OoODoOOoOOD.",
      "..OOODOddOOOD.",
      "..OOODOOODOoD.",
      "...OoDOOODOD..",
      "...OODOoODOD..",
      "....DDOOODD...",
    ],
  },

  "anemone" => {
    palette: { "p" => [255, 190, 210], "t" => [232, 112, 150], "B" => [150, 60, 100], "b" => [196, 92, 132] },
    art: [
      ".p..p..p..p.",
      ".t.pt..tp.t.",
      ".t.t.tt.t.t.",
      "..tt.tt.tt..",
      "..tttttttt..",
      "...BBBBBB...",
      "...BbBBbB...",
      "...BBBBBB...",
      "..BBBBBBBB..",
    ],
  },

  "tube_worms" => {
    palette: { "R" => [214, 60, 70], "r" => [255, 130, 120], "W" => [226, 226, 214], "w" => [170, 172, 168] },
    art: [
      ".rr...rr..",
      "rRRr.rRRr.",
      ".rr.rr.rr.",
      "..WrRRrW..",
      "..W.rr.W..",
      "..W.WW.W..",
      "..W.Ww.W..",
      "..WwWw.W..",
      "..WwWwWw..",
      "..wwWwww..",
    ],
  },

  # What is left of something very large that sank a long time ago.
  "bones" => {
    palette: { "b" => [226, 222, 204], "d" => [160, 158, 150] },
    art: [
      "..b...b...b...b.......",
      ".b...b...b...b....bbb.",
      ".b...b...b...b...bb.bd",
      ".b...b...b...b..bbbbbd",
      ".d...d...d...d..bd.bdd",
      "bbbbbbbbbbbbbbbbbbddd.",
      "ddddddddddddddddd.....",
    ],
  },

  "boulder" => {
    palette: { "S" => [112, 112, 122], "s" => [164, 164, 172], "D" => [70, 70, 84] },
    art: [
      "......ssss........",
      "....ssSSSSss......",
      "...sSSSSSSSSs.....",
      "..sSSSSSSSSSSss...",
      ".sSSSSSSDSSSSSSs..",
      ".SSSSSDDSSSSSSSSs.",
      "SSSSSDDSSSSSDSSSS.",
      "SSSSSSSSSSSDDSSSSS",
      "DSSSSSSSSSSSSSSSDD",
      "DDDSSSSSSSSSSDDDD.",
    ],
  },
}.freeze

def seabed_pixels(spec)
  w = spec[:art].map(&:length).max
  h = spec[:art].length
  pixels = spec[:art].flat_map do |row|
    row.ljust(w, ".").each_char.map do |ch|
      next [0, 0, 0, 0] if ch == "."

      (spec[:palette][ch] or abort "no colour for #{ch}") + [255]
    end
  end
  [pixels, w, h]
end

KELP_W = 18
KELP_H = 84
KELP_STALK = [74, 92, 40].freeze
KELP_BLADE = [112, 138, 52].freeze
KELP_LIT = [166, 180, 76].freeze
KELP_FLOAT = [214, 196, 96].freeze

# Row 0 is the top of the picture. The stalk thins towards the tip; a blade
# leaves it every few rows on alternating sides, hanging a little, with the
# gas float that holds the whole plant up at its root.
def kelp_pixels
  px = Array.new(KELP_W * KELP_H) { [0, 0, 0, 0] }
  put = ->(x, y, c) { px[y * KELP_W + x] = c + [255] if x >= 0 && x < KELP_W && y >= 0 && y < KELP_H }
  centre = ->(y) { KELP_W / 2 + Math.sin((KELP_H - y) / 8.5) * 2.6 }
  KELP_H.times do |y|
    cx = centre.call(y).round
    put.call(cx, y, KELP_STALK)
    put.call(cx - 1, y, KELP_STALK) if y > 14 # thicker below the tip
  end
  side = 1
  (6...KELP_H - 6).step(7) do |y|
    cx = centre.call(y).round
    length = 4 + ((KELP_H - y) % 3) # blades differ a little, by where they sit
    put.call(cx + side, y, KELP_FLOAT)
    put.call(cx + side, y + 1, KELP_FLOAT)
    length.times do |i|
      x = cx + side * (2 + i)
      drop = i / 2 # the blade hangs as it goes out
      put.call(x, y + drop, KELP_LIT)
      put.call(x, y + drop + 1, KELP_BLADE)
      put.call(x, y + drop + 2, KELP_BLADE) if i < length - 2
    end
    side = -side
  end
  px
end

if __FILE__ == $0
  SEABED.each do |name, spec|
    pixels, w, h = seabed_pixels(spec)
    File.binwrite(File.join(SEABED_OUT, "#{name}.png"), png(pixels, w, h))
    puts "\"#{name}\" => { path: \"#{SEABED_OUT}/#{name}.png\", w: #{w}, h: #{h} },"
  end
  File.binwrite(File.join(SEABED_OUT, "kelp.png"), png(kelp_pixels, KELP_W, KELP_H))
  puts "\"kelp\" => { path: \"#{SEABED_OUT}/kelp.png\", w: #{KELP_W}, h: #{KELP_H} },"
end
