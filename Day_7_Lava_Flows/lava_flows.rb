# Advent of Code - Día 7: Lava Flows
# Uso: ruby lava_flows.rb input.txt
#
# Una misma ubicación puede aparecer en varias instrucciones, y a veces solo se puede
# deducir "hacia atrás" (p. ej. si A is +1,+2 from B y A es conocido, B también lo es).
# Por eso todas las instrucciones se tratan como ecuaciones lineales y se resuelven
# por eliminación de Gauss, con números racionales exactos y por separado para x e y.

def leer_ecuaciones(texto)
  texto.each_line.filter_map do |linea|
    case linea.strip
    when /\A([A-Z]+) is at (-?\d+),(-?\d+)\z/
      # Z = (x, y)
      [{ $1 => 1 }, [Rational($2), Rational($3)]]
    when /\A([A-Z]+) is ([+-]\d+),([+-]\d+) from ([A-Z]+)\z/
      # Y - X = (dx, dy)
      [{ $1 => 1, $4 => -1 }, [Rational($2), Rational($3)]]
    when /\A([A-Z]+) is between ([A-Z]+) and ([A-Z]+)\z/
      # 2Z - A - B = 0
      [{ $1 => 2, $2 => -1, $3 => -1 }, [0, 0]]
    when "" then nil
    else raise "Instrucción no reconocida: #{linea.inspect}"
    end
  end
end

# Eliminación de Gauss-Jordan dispersa. Cada fila es [coeficientes, constante].
# Devuelve { variable_pivote => fila } en forma reducida.
def resolver(ecuaciones)
  pivotes = {}
  ecuaciones.each do |coefs, c|
    fila = coefs.transform_values { Rational(_1) }
    c = Rational(c)
    # sustituir los pivotes ya conocidos
    (fila.keys & pivotes.keys).each do |v|
      k = fila.delete(v)
      pc, pk = pivotes[v]
      pc.each { |w, a| (fila[w] = fila.fetch(w, 0) - k * a).zero? && fila.delete(w) }
      c -= k * pk
    end
    if fila.empty?
      raise "Instrucciones contradictorias" unless c.zero?
      next
    end
    piv, a = fila.first
    fila = fila.transform_values { _1 / a }
    c /= a
    fila.delete(piv)
    # eliminar el nuevo pivote de las filas anteriores
    pivotes.each_value do |fila_p|
      pc, = fila_p
      next unless (k = pc.delete(piv))
      fila.each { |w, b| (pc[w] = pc.fetch(w, 0) - k * b).zero? && pc.delete(w) }
      fila_p[1] -= k * c
    end
    pivotes[piv] = [fila, c]
  end
  pivotes
end

# Valor de una ubicación, o nil si las instrucciones no bastan para fijarla
def valor(pivotes, nombre)
  fila, c = pivotes[nombre]
  fila&.empty? ? c : nil
end

def localizar(ecuaciones, nombre)
  coords = [0, 1].map do |eje|
    valor(resolver(ecuaciones.map { |coefs, cs| [coefs, cs[eje]] }), nombre)
  end
  coords.all? ? coords : nil
end

def mostrar(punto)
  return "no se puede determinar" unless punto
  punto.map { |v| v.denominator == 1 ? v.to_i : v.to_f }.join(",")
end

if $PROGRAM_NAME == __FILE__
  ecuaciones = leer_ecuaciones(File.read(ARGV.fetch(0, "input.txt")))
  puts "Parte 1: #{mostrar(localizar(ecuaciones, "SHOVEL"))}"
  puts "Parte 2: #{mostrar(localizar(ecuaciones, "X"))}"
end