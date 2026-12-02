# Advent of Code - Día 2: Fulminating Farmland
# Uso: ruby fulminating_farmland.rb input.txt

COLORES = "roygbv"

# Distancia desde el color `desde` hasta el siguiente punto del color `hasta` (índices 0..5)
def paso(desde, hasta)
  d = (hasta - desde) % 6
  d.zero? ? 6 : d
end

def indice(c)
  COLORES.index(c) or raise "Color desconocido: #{c.inspect}"
end

# Parte 1: seguir el programa tal cual
def distancia_total(programa)
  pos = 0
  programa.each_char.sum do |c|
    destino = indice(c)
    paso(pos, destino).tap { pos = destino }
  end
end

# Parte 2: reordenar de forma voraz, eligiendo siempre el color que más lejos lleva.
# Desde el color c, el mejor es el propio c (6), luego c-1 (5), c-2 (4)...
def distancia_reordenada(programa)
  quedan = Array.new(6, 0)
  programa.each_char { |c| quedan[indice(c)] += 1 }

  pos = 0
  total = 0
  while quedan.sum.positive?
    destino = (0..5).map { |k| (pos - k) % 6 }.find { |col| quedan[col].positive? }
    total += paso(pos, destino) # primer salto hasta ese color
    quedan[destino] -= 1
    pos = destino
    total += 6 * quedan[pos]    # el resto de ese color: vueltas completas de 6
    quedan[pos] = 0
  end
  total
end

programa =
  if ARGV[0] == "-p"
    ARGV[1]
  else
    File.read(ARGV.fetch(0, "input.txt")).gsub(/\s+/, "")
  end

puts "Parte 1: #{distancia_total(programa)}"
puts "Parte 2: #{distancia_reordenada(programa)}"