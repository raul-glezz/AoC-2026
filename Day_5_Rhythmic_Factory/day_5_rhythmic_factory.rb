# Advent of Code - Día 5: Rhythmic Factory
# Uso: ruby day_5_rhythmic_factory.rb input.txt
require "set"

# Convierte cada botón del texto en una función número -> número
def leer_botones(texto)
  texto.scan(/\[([^\]]+)\]/).flatten.map do |b|
    case b
    when /\A(\d+)\z/        then a = $1; ->(n) { n.zero? ? a.to_i : "#{n}#{a}".to_i }
    when /\A\*(\d+)\z/      then a = $1.to_i; ->(n) { n * a }
    when %r{\A/(\d+)\z}     then a = $1.to_i; ->(n) { n / a }
    when /\A(\d+)->(\d+)\z/ then a, c = $1, $2; ->(n) { n.to_s.gsub(a, c).to_i }
    when "oct"              then ->(n) { n.to_s(8).to_i }
    when "bksp"             then ->(n) { n / 10 }
    else raise "Botón desconocido: [#{b}]"
    end
  end
end

# Explora por niveles desde 0.
#   pulsaciones: máximo de pulsaciones (nil = sin límite, hasta que no salga nada nuevo)
#   maximo:      valor máximo que cabe en pantalla (nil = sin límite); si un botón
#                se pasara, no hace nada
def alcanzables(botones, pulsaciones: nil, maximo: nil)
  vistos = Set[0]
  frontera = Set[0]
  pasos = 0
  until frontera.empty? || (pulsaciones && pasos == pulsaciones)
    frontera = frontera.flat_map do |n|
      botones.map do |b|
        r = b.(n)
        maximo && r > maximo ? n : r
      end
    end.to_set - vistos
    vistos.merge(frontera)
    pasos += 1
  end
  vistos
end

if $PROGRAM_NAME == __FILE__
  botones = leer_botones(File.read(ARGV.fetch(0, "input.txt")))
  puts "Parte 1: #{alcanzables(botones, pulsaciones: 3).sum}"
  puts "Parte 2: #{alcanzables(botones, maximo: 9999).sum}"
end