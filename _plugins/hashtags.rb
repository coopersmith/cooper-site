# frozen_string_literal: true

require "set"

# Inline Obsidian hashtags.
#
# Notes written in Obsidian carry inline tags in their bodies — a closing line
# like "#KvalvikaBeach #LofotenIslands #Norway", or "#Travel/city/paris" on a
# line of its own. They mean something in the vault, but on the web they're
# noise, and worse than noise: kramdown reads a line that starts with "#" as
# an ATX heading, so "#Travel/city/paris" rendered as a giant <h1>.
#
# This generator takes them out of the rendered body without throwing them
# away: each note's inline tags are collected, in order and de-duplicated, into
# `inline_tags` (e.g. ["KvalvikaBeach", "LofotenIslands", "Norway"]), so a
# later feature can use them (tag pages, filters…) without re-parsing bodies.
# Frontmatter `tags` are untouched; those already drive collections.
#
# What counts as a hashtag: "#" at the start of a line or after whitespace,
# then a letter, then letters/digits/_/-// (Obsidian's nested-tag form). That
# leaves alone: headings ("# Title" has a space), URL fragments and wikilink
# heading refs ("…/#x", "[[Note#Heading]]" — no whitespace before the "#"),
# kramdown attribute lists ("{: #id}"), and anything in fenced or inline code.
# A line left empty once its tags are gone is dropped.
#
# Runs at :high, before BidirectionalLinksGenerator (:normal), so the body the
# rest of the pipeline sees is already clean.
class HashtagsGenerator < Jekyll::Generator
  priority :high

  TAG = %r{(?<=\A|\s)#(\p{L}[\p{L}\p{N}_/-]*)}
  FENCE = /\A\s*(```|~~~)/
  INLINE_CODE = /`[^`]*`/

  def generate(site)
    notes = site.collections["notes"]
    return unless notes

    stripped = 0
    notes.docs.each do |doc|
      tags = []
      doc.content = strip(doc.content.to_s, tags)
      next if tags.empty?

      doc.data["inline_tags"] = tags.uniq
      stripped += 1
    end
    Jekyll.logger.info "Hashtags:", "hid inline tags in #{stripped} note(s)" if stripped.positive?
  end

  private

  def strip(content, tags)
    in_fence = false
    out = []
    content.each_line do |line|
      if line =~ FENCE
        in_fence = !in_fence
        out << line
        next
      end
      if in_fence || line.lstrip.start_with?("{:")
        out << line
        next
      end

      cleaned = strip_line(line, tags)
      if cleaned.equal?(line)
        out << line
      elsif !cleaned.strip.empty?
        out << cleaned
      end
      # else: the line held nothing but tags — drop it.
    end
    out.join
  end

  # Returns the original line object when it has no tags, so the caller can
  # tell "untouched" from "emptied".
  def strip_line(line, tags)
    return line unless line.include?("#")

    found = false
    # Split around inline code so tags inside backticks survive.
    pieces = line.split(/(#{INLINE_CODE})/).map do |piece|
      next piece if piece.start_with?("`")

      piece.gsub(TAG) do
        found = true
        tags << Regexp.last_match(1)
        ""
      end
    end
    return line unless found

    newline = line.end_with?("\n") ? "\n" : ""
    pieces.join.gsub(/[ \t]{2,}/, " ").rstrip + newline
  end
end
