#!/usr/bin/env ruby
# frozen_string_literal: true

# Download Advent of Code puzzle input into YEAR/dayN/dayN.txt
#
#   ruby download.rb              # today's puzzle (US Eastern)
#   ruby download.rb 1            # day 1 of the current AoC year
#   ruby download.rb 2025 3       # a specific year and day
#   ruby download.rb 2025 1-5     # an inclusive range
#   ruby download.rb 1 --force    # overwrite an input that is already saved
#
# Auth: export AOC_SESSION, or put the cookie value in .session
# (browser devtools → cookies for adventofcode.com → session)

require "net/http"
require "uri"
require "fileutils"

ROOT = __dir__
FORCE = ARGV.delete("--force")

def session
  from_env = ENV["AOC_SESSION"].to_s.strip
  return from_env unless from_env.empty?

  path = File.join(ROOT, ".session")
  return File.read(path).strip if File.file?(path)

  warn <<~MSG
    Missing session cookie.
    Copy the `session` cookie from adventofcode.com into .session,
    or export AOC_SESSION.
  MSG
  exit 1
end

def aoc_now
  # Puzzles unlock at midnight US Eastern. December is always UTC-5.
  Time.now.getlocal("-05:00")
end

def parse_days(token)
  token.split(",").flat_map do |part|
    if part.include?("-")
      first, last = part.split("-", 2).map(&:to_i)
      (first..last).to_a
    else
      [part.to_i]
    end
  end
end

def resolve(argv)
  now = aoc_now
  default_year = now.month == 12 ? now.year : now.year - 1
  today = now.month == 12 ? [now.day, 25].min : nil

  case argv.length
  when 0
    abort "Pass a day, for example: ruby download.rb 1" unless today
    [default_year, [today]]
  when 1
    if argv[0].match?(/\A20\d\d\z/)
      year = argv[0].to_i
      abort "Pass a day, for example: ruby download.rb #{year} 1" unless year == default_year && today
      [year, [today]]
    else
      [default_year, parse_days(argv[0])]
    end
  when 2
    [argv[0].to_i, parse_days(argv[1])]
  else
    abort "Usage: ruby download.rb [year] [day|day-day] [--force]"
  end
end

def download(year, day, cookie)
  dest_dir = File.join(ROOT, year.to_s, "day#{day}")
  dest = File.join(dest_dir, "day#{day}.txt")

  if File.file?(dest) && !FORCE
    puts "exists #{File.join(year.to_s, "day#{day}", "day#{day}.txt")}"
    return
  end

  uri = URI("https://adventofcode.com/#{year}/day/#{day}/input")
  http = Net::HTTP.new(uri.host, uri.port)
  http.use_ssl = true
  http.open_timeout = 15
  http.read_timeout = 15

  req = Net::HTTP::Get.new(uri)
  req["Cookie"] = "session=#{cookie}"
  req["User-Agent"] = "personal aoc download.rb (#{ENV.fetch("USER", "local")})"

  res = http.request(req)
  body = res.body.to_s
  unless res.is_a?(Net::HTTPSuccess)
    warn "#{year} day #{day}: HTTP #{res.code}"
    warn body.lines.first.to_s.strip
    exit 1
  end

  FileUtils.mkdir_p(dest_dir)
  File.write(dest, body)
  puts "saved #{File.join(year.to_s, "day#{day}", "day#{day}.txt")} (#{body.lines.count} lines)"
end

year, days = resolve(ARGV)
abort "Year looks wrong: #{year}" unless (2015..aoc_now.year).cover?(year)

days.each do |day|
  abort "Day must be 1..25 (got #{day})" unless (1..25).cover?(day)
end

cookie = session
days.each_with_index do |day, index|
  sleep 1 if index.positive?
  download(year, day, cookie)
end
