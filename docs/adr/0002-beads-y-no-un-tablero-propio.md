# La coordinación es Beads, no un tablero propio ni Gas Town

Varios agentes y Joseba comparten el mismo trabajo, en la nube y en el Mac. Un markdown que cada uno edita se desfasa y se pisa. Gas Town añade alcalde, workers y una cola de merge: demasiado para este fork. Beads (`bd`) ya tiene claim atómico, aristas que bloquean, y sync entre máquinas.

## Considered Options

- `MESA.md`, un tablero escrito a mano. Se retiró el mismo día: era otra libreta que mantener.
- Gas Town entero. Se descartó: la operación no cabe en este equipo.

## Consequences

El estado vive en Beads y se sincroniza con `bd dolt push` / `bd dolt pull`. No se abre otra lista de tareas en markdown.
