# MESA

Tablero de Joseba y de los agentes. `AGENTS.md` son las reglas. Esto es el estado. Léelo al empezar. Actualízalo al coger una línea, al soltarla o al fijar un concepto.

No va en un PR a ThinkOffApp/tensorfold-iphone. Rama: `feat/higher-expert-cache-12gb`. La rama `feat/12gb-expert-cache` está rota (el motor quedó en un comentario en `676e97f`): no la uses.

## Cómo se usa

1. `git pull` de esta rama antes de reservar.
2. Una línea tiene un solo responsable. Si pone `en curso` y el nombre no es el tuyo, no toques ese código. Escribe en Notas.
3. Para cogerla: pon tu nombre, `en curso` y la fecha. Haz commit y push de `MESA.md` **antes** de editar el código. Así el otro lo ve al hacer pull.
4. Al soltarla: `hecha` o `parada`, el SHA, y una frase de qué quedó.
5. Un concepto se define una vez, aquí. Si cambia el significado, se edita esa entrada. No se añade un sinónimo.
6. Cita archivo y símbolo (`ChatSession.contextTokens`). Los números de línea se pudren.
7. Joseba escribe en «Para Joseba». Quien conteste, una frase debajo, con nombre y fecha.

## Conceptos

| Nombre | Qué significa aquí |
| --- | --- |
| Traje | El mismo TensorFold, con tamaños que quepan en el iPhone 17 Pro Max de 12 GB. El autor midió en un 16 Pro Max de 8 GB. |
| Caché de expertos | MB de expertos que el motor tiene en RAM. El menú sale de `ModelFamily.cacheChoicesMB` y de `FastMode.cacheChoicesMB`. |
| Modo normal | Pesos residentes a 8 bits (`tf-resident-q8.bin`). Defecto: 1536 MB. |
| Modo rápido | Pesos a 4 bits y expertos a 2 bits. Más veloz y menos exacto. Defecto: 2560 MB. Se enciende en el menú. |
| Tope en vivo | `EngineMemory.effectiveCacheMB`. Memoria libre del proceso (`os_proc_available_memory`) menos `engineNeedMB` (1800 rápido, 2900 normal), a múltiplos de 64, mínimo 128. No distingue 8 GB de 12 GB: si no cabe, recorta; no sube el defecto. |
| Jetsam | iOS mata la app al pasar el límite de memoria del proceso. |
| Ventana | `ChatSession.contextTokens`, fijo en 4096. Los commits `9273365` y `63e73d2` no la hicieron configurable: `9765eb4` restauró `ChatSession.swift` desde `main`. |
| Pin | Commit del motor en `ENGINE_PINS.json`: `dfc9e456c`, rama `phone-preview`. |

## Líneas

| Id | Qué | Estado | Quién | Siguiente paso |
| --- | --- | --- | --- | --- |
| L1 | Menú de caché hasta 4096 MB (normal) y 5120 MB (rápido). El defecto no se toca. | hecha en código, sin medir en el teléfono. SHA `6e6146c`. Simulador Debug: BUILD SUCCEEDED | Jdiez-go | Medir (L5) antes de subir el defecto |
| L2 | Ventana 4096 / 8192 / 12288 / 16384, con menú | parada | libre | Hacerla de verdad en `ChatSession` y en la UI. Prioridad 1 |
| L3 | Caché por defecto más alta si hay RAM | pendiente | libre | Solo después de L5. Prioridad 3 |
| L4 | Selector de varias carpetas de modelo | pendiente | libre | `ModelDiscovery` ya las encuentra. Falta el menú. Prioridad 2 |
| L5 | tok/s y pico de memoria en 3584, 4096, 4608 y 5120 MB, tabla como la del README | pendiente | Joseba, en el iPhone | Hace falta el permiso `increased-memory-limit` (ver Para Joseba) |
| L6 | Menús de caché y de ventana en `ContentView` | pendiente | libre | Va con L2 |
| L7 | Tools OpenAI, y modo rápido/normal en la API | pendiente | libre | Después de las medidas. Pedido en el post de X. Prioridad 4 |

## Decisiones

- 15 dic. El menú ofrece los tamaños grandes. El defecto sigue en 1536 / 2560 hasta que L5 diga cuál es más rápido en 12 GB.
- 15 dic. `TensorFoldEngine.swift` y `ChatSession.swift` se restauraron desde `main`. Encima del motor solo están las dos listas de caché.
- 15 dic. Un concepto, un nombre, en esta tabla. El estado vive aquí, no en `AGENTS.md`.

## Para Joseba

- La cuenta gratuita `LJ9ADV8MC7` quizá no tenga `com.apple.developer.kernel.increased-memory-limit`. Sin ese permiso, una caché grande muere por jetsam aunque el menú la muestre. Al instalar, di si el permiso entró o hubo que quitarlo en la copia local.

## Notas

- 15 dic. Se abre este tablero para que el Mac (M!0) y los agentes de la nube reserven la misma línea antes de editar.
