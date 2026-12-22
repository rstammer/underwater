# What grows and lies on the sea floor. Three things used to do for every sea —
# seaweed, a coral, a starfish — so a kelp forest was a sandbank with more
# seaweed on it. Each sea now has growth of its own.
require "tests/test_helper.rb"

class SeabedTests
  def generated(index_range = (-30..30))
    index_range.map { |index| WorldGenerator.generate(index) }
  end

  def seas(name)
    generated.select { |world| world.biome.name == name }
  end

  def kinds_in(name)
    seas(name).flat_map { |world| world.decorations.map { |d| d[:kind] } }.uniq
  end

  def test_every_sea_has_growth_of_its_own(args, assert)
    assert.true! kinds_in("Kelpwald").include?("kelp"), "a kelp forest has kelp in it"
    assert.true! kinds_in("Riff").include?("sponge")
    assert.true! kinds_in("Riff").include?("anemone")
    assert.true! kinds_in("Sandbank").include?("sea_grass")
    assert.true! kinds_in("Tiefsee").include?("tube_worms")
    assert.false! kinds_in("Sandbank").include?("kelp"), "and it does not grow on the sandbank"
    assert.false! kinds_in("Tiefsee").include?("sea_grass")
  end

  def test_everything_on_the_sea_floor_can_be_drawn(args, assert)
    Biome::ALL.each do |biome|
      biome.growth.each_key do |kind|
        assert.false! Game::DECOR_SPRITES[kind].nil?, "#{biome.name} grows #{kind}, which has no picture"
      end
    end
  end

  def test_the_same_sea_grows_the_same_things_every_time(args, assert)
    first = WorldGenerator.generate(5).decorations
    again = WorldGenerator.generate(5).decorations

    assert.equal! again, first
  end

  # The new growth is rolled on dice of its own, so the seaweed, corals and
  # starfish of an old world are where they always were — and so is everything
  # generated after them.
  def test_the_old_growth_is_where_it_was(args, assert)
    (-4..6).each do |index|
      world = WorldGenerator.generate(index)
      old = world.decorations.select { |d| %w[seaweed coral starfish].include?(d[:kind]) }
      wanted = world.biome.seaweed + world.biome.coral + world.biome.starfish

      assert.equal! old.length, wanted, "sector #{index}"
      assert.equal! world.decorations.first(wanted), old, "and they still come first"
    end
  end

  # Kelp is tall, and a kelp forest can be shallow.
  def test_nothing_grows_out_of_the_water(args, assert)
    generated.each do |world|
      world.decorations.each do |d|
        sprite = Game::DECOR_SPRITES[d[:kind]]
        top = d[:y] + sprite[:h] * d[:scale]
        assert.true! top <= WATERLINE_Y - 8,
                     "sector #{world.index}: a #{d[:kind]} reaches #{(top - WATERLINE_Y).round} px above the surface"
      end
    end
  end

  def test_tall_things_sway_and_stones_do_not(args, assert)
    assert.true! Game::DECOR_SWAY["kelp"] > 0
    assert.true! Game::DECOR_SWAY["seaweed"] > 0
    assert.equal! Game::DECOR_SWAY["boulder"], nil
  end
end
