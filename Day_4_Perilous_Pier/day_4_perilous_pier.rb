# Advent of Code - Día 4: Perilous Pier
# Uso: ruby day_4_perilous_pier.rb input.txt

# ¿Puede la impresora, repitiendo `p` instrucciones, reproducir el código?
# Sí, si en cada clase de posiciones i ≡ k (mod p) los colores conocidos coinciden.
# `conocidos` es la lista de pares [posición, color] sin las '?'.
def periodo_valido?(conocidos, p)
  vistos = {}
  conocidos.all? do |i, color|
    k = i % p
    (vistos[k] ||= color) == color
  end
end

def min_instrucciones(codigo)
  conocidos = codigo.each_char.with_index.filter_map { |c, i| [i, c] unless c == "?" }
  (1..[codigo.size, 1].max).find { |p| periodo_valido?(conocidos, p) }
end

if $PROGRAM_NAME == __FILE__
  lineas = File.readlines(ARGV.fetch(0, "input.txt"), chomp: true).map(&:strip).reject(&:empty?)
  puts "Parte 1: #{lineas.sum { |c| min_instrucciones(c) }}"
  puts "Parte 2: #{min_instrucciones(lineas.join)}"
end