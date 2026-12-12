# frozen_string_literal: true

# Reverse geocoding for the image library, shared by the build plugin
# (image_library.rb) and the one-shot backfill (scripts/geocode_images.rb).
# Deliberately plain Ruby with no Jekyll dependency so the script can load it
# outside a build.
#
# Uses OpenStreetMap Nominatim and stays inside its usage policy
# (https://operations.osmfoundation.org/policies/nominatim/): at most one
# request per second, an identifying User-Agent, and results cached so the
# same point is never asked twice. The caching is two-level: within a run,
# photos taken at the same spot share one lookup (a burst of shots from one
# table rounds to the same key); across runs, the answer is written into the
# photo's _images record and never looked up again.

require 'net/http'
require 'json'
require 'uri'

module ReverseGeocoder
  ENDPOINT = 'https://nominatim.openstreetmap.org/reverse'
  USER_AGENT = 'coopersmith.nyc-image-library/1.1 (+https://coopersmith.nyc)'
  MIN_INTERVAL = 1.0 # seconds between requests — Nominatim's hard limit

  # Four decimal places is ~11 m: well inside a "City, Country" answer, and
  # tight enough that it only merges photos taken in the same place.
  CACHE_PRECISION = 4

  # A lookup that succeeded but found no city or country (open sea, a
  # mid-flight shot). Callers store it as an empty `location` so the photo
  # isn't retried forever; a network error returns nil and is retried.
  NOTHING_FOUND = ''

  @cache = {}
  @last_request_at = nil

  class << self
    # "City, Country", NOTHING_FOUND, or nil when the lookup failed and is
    # worth retrying later. `log` receives warnings (a callable).
    def lookup(lat, lng, log: ->(msg) { warn msg })
      key = [lat.to_f.round(CACHE_PRECISION), lng.to_f.round(CACHE_PRECISION)]
      return @cache[key] if @cache.key?(key)

      result = request(lat, lng, log)
      @cache[key] = result unless result.nil?
      result
    end

    def cached?(lat, lng)
      @cache.key?([lat.to_f.round(CACHE_PRECISION), lng.to_f.round(CACHE_PRECISION)])
    end

    private

    def throttle
      if @last_request_at
        wait = MIN_INTERVAL - (Process.clock_gettime(Process::CLOCK_MONOTONIC) - @last_request_at)
        sleep(wait) if wait.positive?
      end
      @last_request_at = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    end

    def request(lat, lng, log)
      throttle

      uri = URI(ENDPOINT)
      # Same query the plugin has always made (default zoom, the place's own
      # language), so backfilled records read like the existing ones.
      uri.query = URI.encode_www_form(lat: lat, lon: lng, format: 'json', addressdetails: 1)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = true
      http.read_timeout = 10
      http.open_timeout = 10

      req = Net::HTTP::Get.new(uri)
      req['User-Agent'] = USER_AGENT

      response = http.request(req)
      unless response.code == '200'
        log.call("Geocoding API returned #{response.code} for #{lat}, #{lng}")
        return nil
      end

      body = JSON.parse(response.body)
      address = body['address']
      # Nominatim answers points it can't place (open water) with a 200 and
      # an "error" key — that's a definitive "nothing here", not a failure.
      return NOTHING_FOUND if address.nil? || body['error']

      city = address['city'] || address['town'] || address['village'] ||
             address['municipality'] || address['suburb']
      country = address['country']
      return NOTHING_FOUND unless city || country

      [city, country].compact.join(', ')
    rescue StandardError => e
      log.call("Geocoding failed for #{lat}, #{lng}: #{e.message}")
      nil
    end
  end
end
