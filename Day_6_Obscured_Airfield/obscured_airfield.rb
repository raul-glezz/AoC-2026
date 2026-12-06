# Advent of Code - Día 6: Obscured Airfield
# Uso: ruby obscured_airfield.rb input.txt

# Lee el manual y devuelve el grafo como { luz => [vecinos] } (conexiones en ambos sentidos)
def leer_grafo(texto)
  grafo = Hash.new { |h, k| h[k] = [] }
  texto.each_line do |linea|
    linea = linea.strip
    next if linea.empty?
    luz, resto = linea.split("-", 2)
    resto.to_s.split(",").map(&:strip).reject(&:empty?).each do |otra|
      grafo[luz] << otra
      grafo[otra] << luz
    end
    grafo[luz] # por si una luz no tuviera conexiones
  end
  grafo.transform_values(&:uniq)
end

def distancias(grafo, origen)
  dist = { origen => 0 }
  cola = [origen]
  until cola.empty?
    nodo = cola.shift
    grafo[nodo].each do |v|
      next if dist.key?(v)
      dist[v] = dist[nodo] + 1
      cola << v
    end
  end
  dist
end

# En una cuadrícula n×n las esquinas son las únicas luces con 2 conexiones,
# y la del centro es la única que está a la misma distancia (n-1) de las cuatro.
def centro(grafo)
  return grafo.keys.first if grafo.size == 1
  esquinas = grafo.keys.select { |k| grafo[k].size == 2 }
  raise "Esperaba 4 esquinas, hay #{esquinas.size}" unless esquinas.size == 4
  dists = esquinas.map { |e| distancias(grafo, e) }
  candidatos = grafo.keys.select { |k| dists.map { |d| d[k] }.uniq.size == 1 }
  raise "La cuadrícula no tiene un centro único (¿lado par?)" unless candidatos.size == 1
  candidatos.first
end

# Parte 2 ---------------------------------------------------------------

# Reconstruye la cuadrícula: da a cada luz unas coordenadas (x, y) enteras, en una
# orientación cualquiera. Se toma una esquina A en (0,0) y una esquina vecina B en (n-1,0);
# como en la cuadrícula la distancia es |dx|+|dy|:
#   dA = x + y   y   dB = (n-1-x) + y   =>   x = (dA - dB + n-1) / 2,  y = dA - x
def coordenadas(grafo)
  return { grafo.keys.first => Complex(0, 0) } if grafo.size == 1
  esquinas = grafo.keys.select { |k| grafo[k].size == 2 }
  a = esquinas.first
  da = distancias(grafo, a)
  lado = esquinas.map { |e| da[e] }.max / 2      # n - 1
  b = esquinas.find { |e| da[e] == lado }
  db = distancias(grafo, b)
  grafo.keys.to_h do |k|
    x = (da[k] - db[k] + lado) / 2
    [k, Complex(x, da[k] - x)]
  end
end

# Busca la transformación (giro, posible reflexión, escala y traslación) que lleva
# las luces fijas a sus coordenadas. Con números complejos:  w = m·z + t  o  w = m·conj(z) + t
def orientar(coords, fijas)
  (id1, w1), (id2, w2), *resto = fijas.to_a
  [false, true].each do |espejo|
    f = ->(z) { espejo ? z.conj : z }
    m = (w2 - w1) / (f.(coords.fetch(id2)) - f.(coords.fetch(id1)))
    t = w1 - m * f.(coords.fetch(id1))
    transformar = ->(z) { m * f.(z) + t }
    ok = resto.all? { |id, w| transformar.(coords.fetch(id)) == w }
    return transformar if ok
  end
  raise "Ninguna orientación encaja con las coordenadas dadas"
end

def mostrar(z)
  [z.real, z.imaginary].map { |v| v.to_r.denominator == 1 ? v.to_i : v.to_f }.join(",")
end

def c(x, y) = Complex(Rational(x), Rational(y))

FIJAS = { "1" => c(47, 30), "2" => c(29, 59), "3" => c(56, 35) }

if $PROGRAM_NAME == __FILE__
  grafo = leer_grafo(File.read(ARGV.fetch(0, "input.txt")))
  puts "Parte 1: #{centro(grafo)}"
  transformar = orientar(coordenadas(grafo), FIJAS)
  puts "Parte 2: #{mostrar(transformar.(coordenadas(grafo).fetch("2026")))}"
end