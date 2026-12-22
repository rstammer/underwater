# Colours are [r, g, b]. What is done to them in more than one place.
module Colour
  # A colour some share of the way to another: 0 is the first, 1 the second.
  def self.toward(color, other, share)
    color.each_with_index.map { |c, i| (c + (other[i] - c) * share).round }
  end
end
