input = 'day1.txt'

result = []

counter = Hash.new(0)
File.foreach(input) do |line|
    num = line.chomp.to_i
    counter[num] += 1
end

puts counter.inspect

top3 = counter.sort_by { |k, v| v }.to_a.first(3)

results = 1
top3.each do |num, count|
    results *= num
end

puts results