# Advent of Code - Día 11: Sprawling Warehouse
# Uso: ruby dia11.rb input.txt

# Cada instrucción queda como [operación, X, condición, Y]
#   operación: :suma (acc = acc + X) o :resta (acc = X - acc)
#   condición: nil, :< o :>
def leer_programa(texto)
  texto.each_line.filter_map do |linea|
    linea = linea.strip
    next if linea.empty?
    m = linea.match(/\Aacc = (?:acc \+ (-?\d+)|(-?\d+) - acc)(?: if acc ([<>]) (-?\d+))?\z/) or
      raise "Instrucción no reconocida: #{linea.inspect}"
    op, x = m[1] ? [:suma, m[1].to_i] : [:resta, m[2].to_i]
    [op, x, m[3]&.to_sym, m[4]&.to_i]
  end
end

def ejecutar(programa, acc)
  programa.each do |op, x, cond, y|
    next if cond && !acc.public_send(cond, y)
    acc = op == :suma ? acc + x : x - acc
  end
  acc
end

# Parte 2 ---------------------------------------------------------------
# Se recorre el programa al revés, pero en lugar de guardar los valores uno a uno
# (pueden ser muchísimos) se guardan como intervalos [desde, hasta].
# Para cada intervalo de valores que el acumulador puede tener después de una instrucción,
# los valores que podía tener justo antes son:
#   * si la instrucción se ejecutó: el intervalo "deshecho" (v - X o X - v), quedándonos
#     con la parte en la que la condición se cumplía;
#   * si no se ejecutó: el mismo intervalo, quedándonos con la parte en la que la
#     condición no se cumplía.
# Como cada paso es reversible, al llegar arriba quedan exactamente las entradas buscadas.

INF = Float::INFINITY

def cortar((a, b), (c, d))
  lo, hi = [a, c].max, [b, d].min
  lo <= hi ? [lo, hi] : nil
end

# Une intervalos que se solapan o se tocan
def juntar(intervalos)
  intervalos.sort.each_with_object([]) do |(a, b), r|
    if r.any? && a <= r.last[1] + 1
      r.last[1] = [r.last[1], b].max
    else
      r << [a, b]
    end
  end
end

def entradas_para(programa, objetivo)
  intervalos = [[objetivo, objetivo]]
  programa.reverse_each do |op, x, cond, y|
    si, no =
      case cond
      when nil then [[-INF, INF], nil]
      when :<  then [[-INF, y - 1], [y, INF]]
      when :>  then [[y + 1, INF], [-INF, y]]
      end
    previos = []
    intervalos.each do |a, b|
      deshecho = op == :suma ? [a - x, b - x] : [x - b, x - a]
      previos << cortar(deshecho, si)
      previos << cortar([a, b], no) if no
    end
    intervalos = juntar(previos.compact)
  end
  intervalos
end

def contar(intervalos) = intervalos.sum { |a, b| b - a + 1 }

if $PROGRAM_NAME == __FILE__
  programa = leer_programa(File.read(ARGV.fetch(0, "input.txt")))
  puts "Parte 1: #{ejecutar(programa, 2026)}"
  puts "Parte 2: #{contar(entradas_para(programa, 2026))}"
end