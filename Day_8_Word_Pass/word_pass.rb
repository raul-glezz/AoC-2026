# Advent of Code - Día 8: Word Pass
# Uso: ruby word_pass.rb input.txt
#
# No hace falta construir la cadena: cada letra añadida es copia de una letra anterior,
# así que basta con "seguir hacia atrás" su posición hasta caer dentro de la semilla.
#
# Tras el paso N la cadena mide  L0 + N(N+1)/2.  En el paso N se añaden N letras:
# la j-ésima añadida (j = 0..N-1) es la letra en la posición (N-1) + (N-1-j) = 2N-2-j.

def letra(semilla, p) # p empieza en 0
  l0 = semilla.size
  while p >= l0
    q = p - l0                                   # posición dentro de la parte añadida
    n = (Integer.sqrt(8 * q + 1) - 1) / 2 + 1    # paso en el que se añadió
    j = q - (n - 1) * n / 2                      # índice dentro de lo añadido en ese paso
    p = 2 * n - 2 - j
  end
  semilla[p]
end

def contrasena(semilla, inicio, largo) # inicio empieza en 1, como en el enunciado
  (0...largo).map { |k| letra(semilla, inicio - 1 + k) }.join
end

def leer(texto)
  semilla = texto[/Seed:\s*(\S+)/, 1]
  inicio  = texto[/Password start:\s*(\d+)/, 1].to_i
  largo   = texto[/Password length:\s*(\d+)/, 1].to_i
  [semilla, inicio, largo]
end

if $PROGRAM_NAME == __FILE__
  semilla, inicio, largo = leer(File.read(ARGV.fetch(0, "input.txt")))
  puts "Parte 1: #{contrasena(semilla, inicio, largo)}"
  puts "Parte 2: #{contrasena(semilla, inicio + 100_000_000_000_000, largo)}"
end