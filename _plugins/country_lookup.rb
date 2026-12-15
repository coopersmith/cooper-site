# frozen_string_literal: true

require "json"

# Which country a coordinate falls in, answered offline from a bundled copy of
# Natural Earth's 1:50m country borders (public domain; _geo/countries.json,
# reduced to English names and 3-decimal coordinates, ~100 m — plenty to tell
# countries apart, and it keeps the file to ~1.6 MB).
#
# places.rb asks this only as a last resort, for a city that neither a
# destination note, _data/places_geo.yml nor the venue's own `loc` places in a
# country. Every venue carries a `location`, so a newly synced city lands in
# the right country without a data change. Offline matters: Netlify builds
# can't reach a geocoding service (see image_library.rb), and a border file
# never rate-limits.
#
# A point in no polygon — a pin on a pier or a small island the 1:50m
# coastline rounds away — falls back to the country with the nearest border
# vertex within NEAR_DEGREES, so a harbour bar still finds its country while a
# pin in open ocean finds none.
class CountryLookup
  PATH = File.expand_path("../_geo/countries.json", __dir__)
  NEAR_DEGREES = 0.25 # ~25 km of latitude

  Polygon = Struct.new(:name, :bbox, :rings)

  def self.instance
    @instance ||= new(PATH)
  end

  def initialize(path)
    @polygons = []
    return unless File.exist?(path)

    JSON.parse(File.read(path))["countries"].each do |country|
      country["polygons"].each do |rings|
        xs = rings.first.map(&:first)
        ys = rings.first.map(&:last)
        @polygons << Polygon.new(country["name"], [xs.min, ys.min, xs.max, ys.max], rings)
      end
    end
  end

  # Country name for a [lat, lng], or nil.
  def country_at(lat, lng)
    return nil if lat.nil? || lng.nil? || @polygons.empty?

    hit = @polygons.find { |p| in_bbox?(p.bbox, lng, lat) && inside?(p.rings, lng, lat) }
    return hit.name if hit

    nearest(lng, lat)
  end

  private

  def in_bbox?(bbox, x, y, pad = 0)
    x >= bbox[0] - pad && x <= bbox[2] + pad && y >= bbox[1] - pad && y <= bbox[3] + pad
  end

  # Inside the outer ring and outside every hole.
  def inside?(rings, x, y)
    return false unless ring_contains?(rings.first, x, y)
    rings.drop(1).none? { |hole| ring_contains?(hole, x, y) }
  end

  # Even-odd ray cast.
  def ring_contains?(ring, x, y)
    inside = false
    j = ring.length - 1
    ring.each_with_index do |(xi, yi), i|
      xj, yj = ring[j]
      if (yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi
        inside = !inside
      end
      j = i
    end
    inside
  end

  def nearest(x, y)
    best = nil
    best_d = NEAR_DEGREES**2
    @polygons.each do |p|
      next unless in_bbox?(p.bbox, x, y, NEAR_DEGREES)
      p.rings.first.each do |vx, vy|
        d = (vx - x)**2 + (vy - y)**2
        if d < best_d
          best_d = d
          best = p.name
        end
      end
    end
    best
  end
end
