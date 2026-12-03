# Advent of Code - Día 3: Foggy Forest
# Uso: ruby foggy_forest.rb input.txt
require "set"

def leer_arboles(mapa)
  filas = mapa.lines(chomp: true).map(&:strip).reject(&:empty?)
  filas.each_with_index.flat_map do |fila, f|
    (0...fila.size).select { |c| fila[c] == "#" }.map { |c| [f, c] }
  end
end

# Parte 1: solo cuadrados alineados con la cuadrícula
def contar_cuadrados(mapa)
  arboles = leer_arboles(mapa)
  hay = arboles.to_set
  arboles.group_by(&:first).sum do |f, en_fila|
    en_fila.map(&:last).combination(2).count do |c1, c2|
      lado = c2 - c1
      hay.include?([f + lado, c1]) && hay.include?([f + lado, c2])
    end
  end
end

# Parte 2: cuadrados con cualquier rotación.
# Un cuadrado con vértices enteros tiene 4 vectores de lado: (a,b), (-b,a), (-a,-b), (b,-a).
# Exactamente uno cumple a > 0 y b >= 0, así que contando solo ese lado cada cuadrado sale una vez.
def contar_cuadrados_rotados(mapa)
  arboles = leer_arboles(mapa)
  hay = arboles.to_set
  arboles.sum do |f, c|
    arboles.count do |f2, c2|
      a = f2 - f
      b = c2 - c
      next false unless a.positive? && b >= 0
      hay.include?([f - b, c + a]) && hay.include?([f2 - b, c2 + a])
    end
  end
end

if $PROGRAM_NAME == __FILE__
  mapa = File.read(ARGV.fetch(0, "input.txt"))
  puts "Parte 1: #{contar_cuadrados(mapa)}"
  puts "Parte 2: #{contar_cuadrados_rotados(mapa)}"
end