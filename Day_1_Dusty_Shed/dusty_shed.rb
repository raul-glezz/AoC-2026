# Advent of Code - Día 1: Dusty Shed (parte 1)
# Uso: ruby dusty_shed.rb input.txt

ids = File.readlines(ARGV.fetch(0, "input.txt"), chomp: true)
          .map(&:strip)
          .reject(&:empty?)
          .map(&:to_i)

conteo = ids.tally

mas_comunes   = conteo.max_by(3) { |_id, veces| veces }.map(&:first)
menos_comunes = conteo.min_by(3) { |_id, veces| veces }.map(&:first)

puts "Parte 1: #{mas_comunes.reduce(:*)}   (#{mas_comunes.join(', ')})"
puts "Parte 2: #{menos_comunes.reduce(:*)}   (#{menos_comunes.join(', ')})"