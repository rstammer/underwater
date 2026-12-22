# Required by every test file.
#
# The game rolls dice — where the islands lie, which fish turn up, what the
# shark does next — and a test that builds a game got a different sea every
# run. One or two tests in a thousand failed for it, never the same ones, and
# passed again when run alone.
#
# Every test now starts from a seed of its own, made from the run's seed and
# its name. So a test sees the same sea however many others ran before it, and
# a failure can be had again:
#
#   bin/test                          the whole suite, seed 1
#   bin/test tests/shark_tests.rb     one file, the same seas as in the suite
#   bin/test tests/all_tests.rb 7     other seas, to go looking for trouble
module TestSeed
  DEFAULT = 1

  def self.of_the_run
    given = $gtk.cli_arguments[:seed]
    given ? given.to_i : DEFAULT
  end

  # Not String#hash: this has to come out the same on every machine.
  def self.for(name)
    name.each_byte.reduce(of_the_run) { |sum, byte| (sum * 31 + byte) % 2_147_483_647 }
  end
end

module GTK
  class Tests
    unless method_defined?(:run_test_unseeded)
      alias_method :run_test_unseeded, :run_test

      def run_test(target_and_m)
        unless @seed_logged
          log "* TEST: seed #{TestSeed.of_the_run}"
          @seed_logged = true
        end
        srand(TestSeed.for("#{target_and_m.target.class}##{target_and_m.m}"))
        run_test_unseeded(target_and_m)
      end
    end
  end
end

# For a file that counts money and is not about the day's job. Which job a day
# brings is rolled, and one that happens to want the very fish a test is
# holding pays its fee on top of what the test is counting.
def without_a_job(game)
  def game.settle_assignment
    0
  end
  game
end
