# Advent of Code - Día 12: Unfathomable Workshop
# Uso: ruby dia12.rb input.txt [expansiones]   (por defecto 8)
#
# El mapa final es gigantesco (en el ejemplo, 9765625 × 9765625), así que no se construye.
# Cada sala se resume con una tabla 4×4: cuántos pasos hay entre sus puertas
# (norte, sur, oeste, este).
#
#   * Sala mundana: las puertas son el único hueco de cada pared, y las distancias
#     entre ellas se calculan con una búsqueda en anchura dentro de la sala.
#   * Sala recursiva tras una expansión más: es una cuadrícula N×N de salas del nivel
#     anterior. Se calculan las distancias con Dijkstra sobre las puertas de esas
#     subsalas (moverse de una puerta a la de la sala vecina cuesta 1 paso). Sus puertas
#     exteriores son las de la subsala central de cada lado, que es donde queda el hueco
#     de esa pared.
#
# Con las tablas del último nivel, la respuesta sale de un último Dijkstra sobre la
# plantilla de la sala "T": desde la puerta oeste de cualquier subsala de la columna
# izquierda hasta la puerta este de cualquier subsala de la columna derecha.

PUERTAS = %i[n s w e].freeze
INF = Float::INFINITY

def leer_salas(texto)
  salas = {}
  bloques = texto.gsub("\r", "").split(/^Room "(.)":[ \t]*$/)[1..]
  bloques.each_slice(2) do |nombre, cuerpo|
    rejillas = cuerpo.strip.split(/\n[ \t]*\n/).map { |b| b.split("\n").map(&:strip).map(&:chars) }
    raise "La sala #{nombre} debería tener dos diagramas" unless rejillas.size == 2
    salas[nombre] = { plantilla: rejillas[0], mundana: rejillas[1] }
  end
  salas
end

# Distancias entre las 4 puertas de una sala mundana
def tabla_mundana(m)
  n = m.size
  puertas = {
    n: [0, m[0].index(".")],
    s: [n - 1, m[n - 1].index(".")],
    w: [m.map(&:first).index("."), 0],
    e: [m.map(&:last).index("."), n - 1],
  }
  puertas.each { |d, (f, c)| raise "Sala sin puerta #{d}" if f.nil? || c.nil? }
  PUERTAS.each_with_object({}) do |a, tabla|
    dist = { puertas[a] => 0 }
    cola = [puertas[a]]
    until cola.empty?
      f, c = cola.shift
      [[f + 1, c], [f - 1, c], [f, c + 1], [f, c - 1]].each do |v|
        next unless v.all? { _1.between?(0, n - 1) } && m[v[0]][v[1]] == "." && !dist.key?(v)
        dist[v] = dist[[f, c]] + 1
        cola << v
      end
    end
    PUERTAS.each { |b| tabla[[a, b]] = dist.fetch(puertas[b], INF) }
  end
end

# Montículo binario mínimo para Dijkstra
class Monticulo
  def initialize = @a = []
  def empty? = @a.empty?

  def push(prio, valor)
    @a << [prio, valor]
    i = @a.size - 1
    while i.positive? && @a[(i - 1) / 2][0] > @a[i][0]
      @a[i], @a[(i - 1) / 2] = @a[(i - 1) / 2], @a[i]
      i = (i - 1) / 2
    end
  end

  def pop
    ultimo = @a.pop
    return ultimo if @a.empty?
    cima = @a[0]
    @a[0] = ultimo
    i = 0
    loop do
      menor = i
      [2 * i + 1, 2 * i + 2].each { |h| menor = h if h < @a.size && @a[h][0] < @a[menor][0] }
      break if menor == i
      @a[i], @a[menor] = @a[menor], @a[i]
      i = menor
    end
    cima
  end
end

VECINA = { e: [0, 1, :w], w: [0, -1, :e], s: [1, 0, :n], n: [-1, 0, :s] }.freeze

# Dijkstra sobre las puertas de las subsalas de una plantilla.
# Nodos: [fila, columna, puerta]. Devuelve el hash de distancias.
def dijkstra(plantilla, tablas, fuentes)
  n = plantilla.size
  dist = Hash.new(INF)
  cola = Monticulo.new
  fuentes.each { |s| dist[s] = 0; cola.push(0, s) }
  until cola.empty?
    du, u = cola.pop
    next if du > dist[u]
    f, c, d = u
    tabla = tablas.fetch(plantilla[f][c]) { raise "Sala desconocida: #{plantilla[f][c].inspect}" }
    PUERTAS.each do |d2|
      w = tabla[[d, d2]]
      v = [f, c, d2]
      if du + w < dist[v]
        dist[v] = du + w
        cola.push(dist[v], v)
      end
    end
    df, dc, op = VECINA[d]
    f2, c2 = f + df, c + dc
    next unless f2.between?(0, n - 1) && c2.between?(0, n - 1)
    v = [f2, c2, op]
    if du + 1 < dist[v]
      dist[v] = du + 1
      cola.push(dist[v], v)
    end
  end
  dist
end

# Tablas del nivel siguiente: cada sala desplegada en modo recursivo sobre las del nivel actual
def expandir(salas, tablas)
  salas.to_h do |nombre, sala|
    pl = sala[:plantilla]
    n = pl.size
    c = n / 2
    exterior = { n: [0, c, :n], s: [n - 1, c, :s], w: [c, 0, :w], e: [c, n - 1, :e] }
    tabla = {}
    PUERTAS.each do |a|
      dist = dijkstra(pl, tablas, [exterior[a]])
      PUERTAS.each { |b| tabla[[a, b]] = dist[exterior[b]] }
    end
    [nombre, tabla]
  end
end

def pasos_minimos(salas, expansiones)
  tablas = salas.transform_values { |s| tabla_mundana(s[:mundana]) }
  expansiones.times { tablas = expandir(salas, tablas) }
  t = salas.fetch("T")[:plantilla]
  n = t.size
  dist = dijkstra(t, tablas, (0...n).map { [_1, 0, :w] })
  (0...n).map { dist[[_1, n - 1, :e]] }.min
end

if $PROGRAM_NAME == __FILE__
  salas = leer_salas(File.read(ARGV.fetch(0, "input.txt")))
  puts pasos_minimos(salas, Integer(ARGV.fetch(1, 8)))
end