# frozen_string_literal: true

# Fills in `location` on image library records (_images/*.md) that don't have
# one yet, by reverse geocoding the photo's EXIF GPS through Nominatim.
#
# This is the same lookup image_library.rb does during a build, pulled out so
# it can run somewhere the answer gets committed: the "Geocode photos" GitHub
# Action runs it whenever images land on main, and you can run it locally
# (`ruby scripts/geocode_images.rb`, needs the exifr gem). Netlify builds skip
# geocoding because their writes are discarded — see image_library.rb.
#
# Fill-don't-clobber, like the plugin: a record that already has a `location`
# key (including a hand-edited one, or `""` for "looked, found nothing") is
# never touched, and only the `location` line is added — the rest of the file
# stays byte-for-byte as it was. A lookup that errors is left blank and tried
# again next run.

require 'exifr/jpeg'
require 'exifr/tiff'
require 'yaml'
require 'date'
require_relative '../_plugins/reverse_geocoder'

ROOT = File.expand_path('..', __dir__)
RECORDS = File.join(ROOT, '_images')
FRONTMATTER = /\A---\s*\n(.*?)\n?---\s*\n?/m

def gps_for(image_path)
  exif = case File.extname(image_path).downcase
         when '.jpg', '.jpeg' then EXIFR::JPEG.new(image_path)
         when '.tiff', '.tif' then EXIFR::TIFF.new(image_path)
         end
  gps = exif&.gps
  gps if gps&.latitude && gps&.longitude
rescue StandardError
  nil
end

# Insert `location:` after the line it belongs after in the plugin's key order
# (lens, else camera, else height…), or just before `surfaces`, so the record
# reads the same as one the plugin wrote.
def insert_location(content, location)
  match = content.match(FRONTMATTER)
  lines = match[1].lines
  line = "location: #{location.to_yaml.sub(/\A--- /, '').strip}\n"
  anchor = %w[lens camera height width image].map { |k| lines.rindex { |l| l.start_with?("#{k}:") } }.compact.first
  if anchor
    # Skip continuation lines (e.g. a folded multi-line value) after the anchor key.
    idx = anchor + 1
    idx += 1 while idx < lines.size && lines[idx].start_with?(' ', '-')
    lines.insert(idx, line)
  else
    lines << line
  end
  content.sub(match[1], lines.join.chomp)
end

filled = empty = failed = 0
Dir.glob(File.join(RECORDS, '*.md')).sort.each do |md_path|
  content = File.read(md_path, encoding: 'UTF-8')
  match = content.match(FRONTMATTER)
  next unless match

  data = YAML.safe_load(match[1], permitted_classes: [Date, Time], aliases: true) || {}
  next if data.key?('location')
  next unless data['image'].is_a?(String)

  image_path = File.join(ROOT, data['image'].sub(%r{^/}, ''))
  next unless File.exist?(image_path)

  gps = gps_for(image_path)
  next unless gps

  location = ReverseGeocoder.lookup(gps.latitude, gps.longitude, log: ->(msg) { warn "  #{msg}" })
  if location.nil?
    failed += 1
    next
  end

  File.write(md_path, insert_location(content, location))
  if location.empty?
    empty += 1
    puts "#{File.basename(md_path)}: nothing found, marked so it isn't retried"
  else
    filled += 1
    puts "#{File.basename(md_path)}: #{location}"
  end
end

puts "Filled #{filled}, nothing found #{empty}, failed (will retry) #{failed}."
