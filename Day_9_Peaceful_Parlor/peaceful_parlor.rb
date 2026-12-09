# Advent of Code - Día 9: Peaceful Parlor
# Uso: ruby peaceful_parlor.rb input.txt

# Conexiones de cada pieza: arriba (N), abajo (S), izquierda (W), derecha (E)
PIEZAS = {
  "|" => %i[n s], "-" => %i[w e],
  "F" => %i[s e], "7" => %i[s w], "L" => %i[n e], "J" => %i[n w],
}.freeze
TIEMPO = { "|" => 2, "-" => 3, "F" => 5, "7" => 7, "L" => 11, "J" => 13 }.freeze
DIRS = { n: [-1, 0, :s], s: [1, 0, :n], w: [0, -1, :e], e: [0, 1, :w] }.freeze

# Deduce todo lo posible por propagación de restricciones (consistencia de arcos):
# una casilla conecta hacia su vecina si y solo si la vecina conecta de vuelta.
# Fuera del tablero y en los '#' no hay conexión posible.
def deducir(filas)
  alto, ancho = filas.size, filas.map(&:size).max
  dom = Array.new(alto) do |f|
    Array.new(ancho) do |c|
      t = filas[f][c] || "#"
      case t
      when "#" then nil
      when "." then PIEZAS.keys
      else [t]
      end
    end
  end

  # ¿Qué valores (true/false) puede tener la conexión de (f,c) en la dirección d?
  posibles = lambda do |f, c, d|
    next [false] if f.negative? || c.negative? || f >= alto || c >= ancho || dom[f][c].nil?
    dom[f][c].map { |p| PIEZAS[p].include?(d) }.uniq
  end

  cola = (0...alto).to_a.product((0...ancho).to_a).select { |f, c| dom[f][c] }
  en_cola = cola.to_h { [_1, true] }
  until cola.empty?
    f, c = cola.shift
    en_cola.delete([f, c])
    antes = dom[f][c].size
    dom[f][c] = dom[f][c].select do |p|
      DIRS.all? do |d, (df, dc, opuesta)|
        posibles.(f + df, c + dc, opuesta).include?(PIEZAS[p].include?(d))
      end
    end
    raise "Tablero imposible en (#{f},#{c})" if dom[f][c].empty?
    next if dom[f][c].size == antes
    DIRS.each_value do |df, dc, _|
      v = [f + df, c + dc]
      next unless v[0].between?(0, alto - 1) && v[1].between?(0, ancho - 1) && dom[v[0]][v[1]]
      next if en_cola[v]
      cola << v
      en_cola[v] = true
    end
  end
  dom.map { |fila| fila.map { |d| d.nil? ? "#" : (d.size == 1 ? d[0] : ".") } }
end

def tiempo_total(tablero)
  tablero.each_with_index.sum do |fila, f|
    fila.each_with_index.sum { |t, c| TIEMPO.fetch(t, 0) * (1 + f + 1000 * c) }
  end
end

def leer(texto) = texto.lines(chomp: true).map(&:strip).reject(&:empty?).map(&:chars)

# ---------------------------------------------------------------------------------
# Parte 2: todas las casillas que no son '#' forman un único circuito cerrado.
#
# Se trabaja con las conexiones entre casillas vecinas (aristas): cada una está
# encendida (1), apagada (0) o sin decidir (-1). Reglas que se propagan:
#   * cada casilla tiene exactamente 2 conexiones encendidas;
#   * no se puede cerrar un circuito que no pase por todas las casillas.
# Para la segunda regla se lleva la cuenta de los tramos ya formados: para cada
# extremo de un tramo se guarda dónde está el otro extremo y cuántas casillas tiene.
# Cuando las reglas no bastan, se prueba una opción y se retrocede si falla.

class Circuito
  Estado = Struct.new(:arista, :on, :dudas, :otro_extremo, :tam)

  def initialize(filas)
    @alto = filas.size
    @ancho = filas.map(&:size).max
    @celda = filas.map { |f| Array.new(@ancho) { |c| f[c] || "#" } }
    @libres = []
    @aristas = []                                    # [casilla_a, casilla_b]
    @vecinos = Array.new(@alto * @ancho) { {} }      # casilla => { dir => arista }
    @alto.times do |f|
      @ancho.times do |c|
        next if @celda[f][c] == "#"
        @libres << id(f, c)
        { e: [0, 1, :w], s: [1, 0, :n] }.each do |d, (df, dc, op)|
          f2, c2 = f + df, c + dc
          next if f2 >= @alto || c2 >= @ancho || @celda[f2][c2] == "#"
          a = @aristas.size
          @aristas << [id(f, c), id(f2, c2)]
          @vecinos[id(f, c)][d] = a
          @vecinos[id(f2, c2)][op] = a
        end
      end
    end
    @total = @libres.size
  end

  def resolver
    n = @alto * @ancho
    e = Estado.new(Array.new(@aristas.size, -1), Array.new(n, 0),
                   Array.new(n) { @vecinos[_1].size }, Array.new(n) { _1 }, Array.new(n, 1))
    cola = @libres.dup
    @libres.each do |k|
      pieza = @celda[k / @ancho][k % @ancho]
      next if pieza == "."
      dirs = PIEZAS.fetch(pieza)
      return nil unless dirs.all? { @vecinos[k].key?(_1) } # apunta a '#' o fuera
      @vecinos[k].each { |d, a| return nil unless poner(e, a, dirs.include?(d) ? 1 : 0, cola) }
    end
    sol = buscar(e, cola)
    sol && tablero(sol)
  end

  private

  def id(f, c) = f * @ancho + c

  # Decide una arista y anota en la cola las casillas afectadas. false = contradicción.
  def poner(e, a, v, cola)
    return e.arista[a] == v unless e.arista[a] == -1
    e.arista[a] = v
    x, y = @aristas[a]
    e.dudas[x] -= 1
    e.dudas[y] -= 1
    cola << x << y
    return true if v.zero?

    e.on[x] += 1
    e.on[y] += 1
    ex, ey = e.otro_extremo[x], e.otro_extremo[y]
    if ex == y # se cierra un circuito
      return e.tam[x] == @total
    end
    t = e.tam[ex] + e.tam[ey]
    e.otro_extremo[ex] = ey
    e.otro_extremo[ey] = ex
    e.tam[ex] = e.tam[ey] = t
    # Unir los dos extremos nuevos cerraría un circuito demasiado pequeño
    if t < @total
      cierre = @vecinos[ex].values.find { |b| b != a && @aristas[b].include?(ey) }
      return false if cierre && !poner(e, cierre, 0, cola)
    end
    true
  end

  def propagar(e, cola)
    until cola.empty?
      k = cola.pop
      on, dudas = e.on[k], e.dudas[k]
      return false if on > 2 || on + dudas < 2
      next if dudas.zero? || (on < 2 && on + dudas > 2)
      v = on == 2 ? 0 : 1
      @vecinos[k].each_value do |a|
        next unless e.arista[a] == -1
        return false unless poner(e, a, v, cola)
      end
    end
    true
  end

  def copiar(e) = Estado.new(*e.to_a.map(&:dup))

  # Con las conexiones aún posibles, ¿se puede llegar de cualquier casilla a cualquier otra?
  # Si no, nunca habrá un único circuito.
  def conexo?(e)
    visto = { @libres[0] => true }
    pila = [@libres[0]]
    until pila.empty?
      k = pila.pop
      @vecinos[k].each_value do |a|
        next if e.arista[a].zero?
        x, y = @aristas[a]
        o = x == k ? y : x
        next if visto[o]
        visto[o] = true
        pila << o
      end
    end
    visto.size == @total
  end

  def buscar(e, cola)
    return nil unless propagar(e, cola) && conexo?(e)
    # Probar en una casilla a medio conectar (extremo de un tramo), si la hay
    k = @libres.find { |x| e.on[x] == 1 && e.dudas[x].positive? } ||
        @libres.find { |x| e.dudas[x].positive? }
    return e unless k # todo decidido
    a = @vecinos[k].values.find { |b| e.arista[b] == -1 }
    [1, 0].each do |v|
      copia = copiar(e)
      c = []
      next unless poner(copia, a, v, c)
      r = buscar(copia, c)
      return r if r
    end
    nil
  end

  def tablero(e)
    Array.new(@alto) do |f|
      Array.new(@ancho) do |c|
        next "#" if @celda[f][c] == "#"
        dirs = @vecinos[id(f, c)].select { |_, a| e.arista[a] == 1 }.keys
        PIEZAS.find { |_, ds| ds.sort == dirs.sort }[0]
      end
    end
  end
end

if $PROGRAM_NAME == __FILE__
  filas = leer(File.read(ARGV.fetch(0, "input.txt")))
  puts "Parte 1: #{tiempo_total(deducir(filas))}"
  solucion = Circuito.new(filas).resolver or abort "Parte 2: no hay ningún circuito posible"
  puts "Parte 2: #{tiempo_total(solucion)}"
end