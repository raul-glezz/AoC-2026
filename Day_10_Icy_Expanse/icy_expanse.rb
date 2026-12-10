# Advent of Code - Día 10: Icy Expanse
# Uso: ruby icy_expanse.rb input.txt
#
# Los robots son intercambiables, así que lo mínimo es la asignación robot -> refugio
# con menor suma de distancias (que los robots se estorben no cambia el total: si uno
# tendría que "atravesar" a otro, basta con que se intercambien los papeles).
# Distancias con búsqueda en anchura; asignación con el algoritmo húngaro.

MOVS = [[1, 0], [-1, 0], [0, 1], [0, -1]].freeze

def distancias(mapa, origen)
  dist = { origen => 0 }
  cola = [origen]
  until cola.empty?
    f, c = cola.shift
    MOVS.each do |df, dc|
      v = [f + df, c + dc]
      ch = v[0] >= 0 && v[1] >= 0 ? mapa[v[0]]&.[](v[1]) : nil
      next if ch.nil? || ch == "#" || dist.key?(v)
      dist[v] = dist[[f, c]] + 1
      cola << v
    end
  end
  dist
end

# Algoritmo húngaro para una matriz n×m (n <= m). Devuelve el coste mínimo.
def hungaro(coste)
  n, m = coste.size, coste[0].size
  inf = Float::INFINITY
  u = Array.new(n + 1, 0)
  v = Array.new(m + 1, 0)
  p = Array.new(m + 1, 0)
  camino = Array.new(m + 1, 0)
  (1..n).each do |i|
    p[0] = i
    j0 = 0
    minv = Array.new(m + 1, inf)
    usado = Array.new(m + 1, false)
    loop do
      usado[j0] = true
      i0 = p[j0]
      delta = inf
      j1 = nil
      (1..m).each do |j|
        next if usado[j]
        cur = coste[i0 - 1][j - 1] - u[i0] - v[j]
        if cur < minv[j]
          minv[j] = cur
          camino[j] = j0
        end
        if minv[j] < delta
          delta = minv[j]
          j1 = j
        end
      end
      raise "Hay robots que no pueden llegar a ningún refugio libre" if delta == inf
      (0..m).each do |j|
        if usado[j]
          u[p[j]] += delta
          v[j] -= delta
        else
          minv[j] -= delta
        end
      end
      j0 = j1
      break if p[j0].zero?
    end
    loop do
      j1 = camino[j0]
      p[j0] = p[j1]
      j0 = j1
      break if j0.zero?
    end
  end
  (1..m).sum { |j| p[j].zero? ? 0 : coste[p[j] - 1][j - 1] }
end

def minimo_region(texto)
  mapa = texto.lines(chomp: true)
  robots, refugios = [], []
  mapa.each_with_index do |fila, f|
    fila.each_char.with_index do |ch, c|
      robots << [f, c] if ch == "@"
      refugios << [f, c] if ch == "S"
    end
  end
  return 0 if robots.empty?
  raise "Hay más robots que refugios" if robots.size > refugios.size
  coste = robots.map do |r|
    d = distancias(mapa, r)
    refugios.map { |s| d.fetch(s, Float::INFINITY) }
  end
  hungaro(coste)
end

def regiones(texto) = texto.gsub("\r", "").split(/\n[ \t]*\n/).map(&:strip).reject(&:empty?)


# ---------------------------------------------------------------------------------
# Parte 2: modo difusión. Todas las instrucciones van a todos los robots a la vez,
# así que se hace una búsqueda en anchura sobre el estado conjunto (posición de cada
# robot). Cada estado se codifica como un entero y los visitados se guardan en un
# mapa de bits para que quepan muchos millones de estados.

def minimo_difusion(texto)
  mapa = texto.lines(chomp: true)
  libre = ->(f, c) { f >= 0 && c >= 0 && (ch = mapa[f]&.[](c)) && ch != "#" }
  robots = []
  mapa.each_with_index { |fila, f| fila.each_char.with_index { |ch, c| robots << [f, c] if ch == "@" } }
  return 0 if robots.empty?

  # Casillas que puede pisar cada robot, numeradas
  zonas = robots.map { |r| distancias(mapa, r).keys }
  indice = zonas.map { |z| z.each_with_index.to_h }
  if zonas.combination(2).any? { |a, b| (a & b).any? }
    return minimo_difusion_con_choques(mapa, robots, libre)
  end

  # Zonas separadas: cada robot se mueve sin afectar a los demás.
  # mov[r][d][i] = casilla a la que pasa el robot r desde la casilla i con la instrucción d
  mov = zonas.each_with_index.map do |z, r|
    MOVS.map do |df, dc|
      z.map { |f, c| libre.(f + df, c + dc) ? indice[r][[f + df, c + dc]] : indice[r][[f, c]] }
    end
  end
  refugio = zonas.map { |z| z.map { |f, c| mapa[f][c] == "S" } }
  base = zonas.map(&:size)
  # Demasiados estados para recorrerlos todos: búsqueda A* guiada
  return a_estrella(robots.each_with_index.map { |p, r| indice[r][p] }, mov, refugio, base) if base.reduce(1, :*) > 50_000_000

  peso = base.each_index.map { |r| base[0...r].reduce(1, :*) }
  total = base.reduce(1, :*)

  codificar = ->(pos) { pos.each_with_index.sum { |i, r| i * peso[r] } }
  inicio = codificar.(robots.each_with_index.map { |p, r| indice[r][p] })
  visto = "\0".b * ((total + 7) / 8)
  marcar = ->(s) { visto.setbyte(s >> 3, visto.getbyte(s >> 3) | (1 << (s & 7))) }
  visto_p = ->(s) { visto.getbyte(s >> 3)[s & 7] == 1 }

  marcar.(inicio)
  nivel = [inicio]
  pasos = 0
  n = robots.size
  until nivel.empty?
    nivel.each do |s|
      return pasos if (0...n).all? { |r| refugio[r][(s / peso[r]) % base[r]] }
    end
    siguiente = []
    nivel.each do |s|
      pos = (0...n).map { |r| (s / peso[r]) % base[r] }
      4.times do |d|
        t = 0
        n.times { |r| t += mov[r][d][pos[r]] * peso[r] }
        next if visto_p.(t)
        marcar.(t)
        siguiente << t
      end
    end
    nivel = siguiente
    pasos += 1
  end
  raise "Es imposible meter a todos los robots en refugios"
end

# ---------------------------------------------------------------------------------
# Regiones con muchos robots: A*. La estimación de lo que falta es exacta para
# subgrupos de 3 robots: para cada trío se calcula de antemano (búsqueda hacia atrás
# desde los estados en que los tres están en refugios) cuántas instrucciones necesita
# como mínimo. Cualquier solución completa resuelve también cada trío, así que el
# máximo de esas cifras nunca sobreestima y A* da el mínimo exacto.

def tabla_subgrupo(mov, refugio, base, rs)
  tam = rs.map { base[_1] }
  total = tam.reduce(:*)
  decodificar = ->(s) { tam.map { |t| x = s % t; s /= t; x } }
  codificar = ->(v) { v.each_with_index.reverse_each.reduce(0) { |acc, (x, k)| acc * tam[k] + x } }
  previos = Array.new(total) { [] }
  total.times do |s|
    v = decodificar.(s)
    4.times { |d| previos[codificar.(rs.each_with_index.map { |r, k| mov[r][d][v[k]] })] << s }
  end
  dist = Array.new(total, nil)
  cola = (0...total).select { |s| decodificar.(s).each_with_index.all? { |x, k| refugio[rs[k]][x] } }
  cola.each { dist[_1] = 0 }
  i = 0
  while i < cola.size
    s = cola[i]
    i += 1
    previos[s].each do |p|
      next if dist[p]
      dist[p] = dist[s] + 1
      cola << p
    end
  end
  [rs, tam, dist]
end

def a_estrella(inicio, mov, refugio, base, tamano_grupo = 3)
  n = inicio.size
  grupos = (0...n).to_a.combination([tamano_grupo, n].min).map { |rs| tabla_subgrupo(mov, refugio, base, rs) }
  estimar = lambda do |pos|
    grupos.map do |rs, tam, dist|
      dist[rs.each_with_index.reverse_each.reduce(0) { |a, (r, k)| a * tam[k] + pos[r] }] || (return nil)
    end.max
  end
  h0 = estimar.(inicio) or raise "Es imposible meter a todos los robots en refugios"
  g = { inicio => 0 }
  cubos = Hash.new { |h, k| h[k] = [] } # f = g + h  =>  [[estado, g], ...]
  cubos[h0] << [inicio, 0]
  f = h0
  loop do
    f += 1 while cubos[f].empty? && f <= cubos.keys.max
    raise "Es imposible meter a todos los robots en refugios" if cubos[f].empty?
    pos, gp = cubos[f].pop
    next if g[pos] < gp # entrada obsoleta
    return gp if f == gp # estimación 0: todos en refugios
    4.times do |d|
      t = Array.new(n) { |r| mov[r][d][pos[r]] }
      next if g.key?(t) && g[t] <= gp + 1
      ht = estimar.(t) or next
      g[t] = gp + 1
      cubos[gp + 1 + ht] << [t, gp + 1]
    end
  end
end

# Caso general (zonas compartidas): un robot no puede entrar en una casilla ocupada
# por otro que se queda quieto, ni dos robots pueden acabar en la misma casilla.
def minimo_difusion_con_choques(mapa, robots, libre)
  inicio = robots.sort
  visto = { inicio => true }
  nivel = [inicio]
  pasos = 0
  until nivel.empty?
    return pasos if nivel.any? { |pos| pos.all? { |f, c| mapa[f][c] == "S" } }
    siguiente = []
    nivel.each do |pos|
      MOVS.each do |df, dc|
        dest = pos.map { |f, c| libre.(f + df, c + dc) ? [f + df, c + dc] : [f, c] }
        loop do # anular movimientos que chocan, hasta que no quede ninguno
          cambio = false
          dest.each_index do |i|
            next if dest[i] == pos[i]
            choca = dest.each_index.any? { |j| j != i && dest[j] == dest[i] }
            next unless choca
            dest[i] = pos[i]
            cambio = true
          end
          break unless cambio
        end
        nuevo = dest.sort
        next if visto[nuevo]
        visto[nuevo] = true
        siguiente << nuevo
      end
    end
    nivel = siguiente
    pasos += 1
  end
  raise "Es imposible meter a todos los robots en refugios"
end

if $PROGRAM_NAME == __FILE__
  regs = regiones(File.read(ARGV.fetch(0, "input.txt")))
  m1 = regs.map { minimo_region(_1) }
  puts "Parte 1: #{m1.reduce(1, :*)}   (por región: #{m1.join(', ')})"
  m2 = regs.map { minimo_difusion(_1) }
  puts "Parte 2: #{m2.reduce(1, :*)}   (por región: #{m2.join(', ')})"
end