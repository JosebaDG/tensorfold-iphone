# El defecto de la caché no sube hasta medir

El menú ya ofrece tamaños de **caché de expertos** que en un iPhone de 8 GB no cabían. En 8 GB el defecto sigue en los tamaños medidos en el 16 Pro Max (1536 MB en **modo normal**, 2560 MB en **modo rápido**). Subirlo ahí sin medida puede provocar **jetsam**, o ir más lento. En ~12 GB la medida ya está: el defecto es 3584 MB si no hay elección guardada.

## Considered Options

- Subir el defecto a 4096 o 5120 MB porque el teléfono tiene 12 GB. Se descartó: en 8 GB, más caché no fue siempre más rápido, y aquí todavía no hay tabla.

## Medida del 15 dic 2026

La condición se cumplió en 31c908e. En el iPhone 17 Pro Max, 3584 MB da la misma velocidad que 4096 y un 4 % menos que 5120, con 1,5 GB menos de pico. Si no hay elección guardada, un iPhone de ~12 GB usa 3584 MB. En 8 GB sigue el defecto del autor. 5120 queda en el menú como máxima velocidad. El tope en vivo no cambia.
