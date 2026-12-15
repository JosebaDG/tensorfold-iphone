# Caché de expertos para iPhone de 12 GB

Esta rama amplía las opciones de caché de expertos de Qwen4 para teléfonos con 12 GB de RAM, como el iPhone 17 Pro Max.

## Qué cambió

En modo rápido la lista llega hasta 5120 MB. `FastMode.cacheChoicesMB` es:

`[1024, 1536, 2048, 2560, 3008, 3584, 4096, 4608, 5120]`

En modo normal la lista del autor llega hasta 4096 MB. En un iPhone de ~12 GB se le añaden 4608 y 5120, así que el menú llega a la máxima velocidad también en modo normal:

`[1024, 1536, 2048, 2560, 3072, 3584, 4096, 4608, 5120]`

En `main` el modo rápido terminaba en 3008 MB (`[1024, 1536, 2048, 2560, 3008]`) y el modo normal en 2048 MB (`[256, 512, 1024, 1536, 2048]`). En 8 GB el defecto sigue siendo el del autor: 2560 MB en modo rápido y 1536 MB en modo normal. En un iPhone que informa al menos ~11 GiB (un 12 GB informa un poco menos de 12 GiB), si no hay elección guardada, el defecto pasa a 3584 MB. La elección guardada se conserva. 5120 sigue en el menú como máxima velocidad.

La etiqueta del menú cuenta GB de 1024 MB (lo mismo que un GiB): 3584 MB se lee 3.5 GB. En 8 GB el tope en vivo sigue restando `engineNeedMB`. En ~12 GB no: esa resta bajaba 3584 a 3200 y la pantalla decía 3.1 GB, un tamaño que el menú no ofrece. El valor que se muestra es una opción del menú.

## Dónde está

- `Sources/Engine/TensorFoldEngine.swift`: `ModelFamily.cacheChoicesMB` (caso `qwen4`), `ModelFamily.engineNeedMB`, `FastMode.cacheChoicesMB`, `EngineMemory.availableBytes` y `EngineMemory.effectiveCacheMB`.
- `Sources/UI/ContentView.swift`: menú «Expert cache».
- Quién mide cada tamaño está en el issue `epic` de GitHub.

## Cómo probarlo

Compila en Xcode e instala en un iPhone de 12 GB. Activa el modo rápido en el menú de la barra, abre «Expert cache» y elige 4096 MB o 5120 MB. Mira los tokens/s en la app y la memoria en el medidor de Xcode. Si jetsam cierra la app, elige un valor más bajo: `effectiveCacheMB` también recorta el tamaño pedido cuando no cabe en la memoria libre del proceso.

## Estado conocido

`Sources/Engine/TensorFoldEngine.swift` se restauró desde `main` y solo se volvieron a aplicar los cambios de caché (listas de `FastMode.cacheChoicesMB` y del caso `qwen4` de `ModelFamily.cacheChoicesMB`, con sus comentarios).

Compilación del simulador (Xcode 27.2, Debug, destino `generic/platform=iOS Simulator`, 15 dic 2026): correcta (`BUILD SUCCEEDED`).

## Medidas en iPhone 17 Pro Max (12 GB)

Modo rápido, 200 tokens, temperatura 0. Dispositivo: iPhone 17 Pro Max (`iPhone18,2`). iOS 27.2.1. Commit `1fc601bf21036d4fbf575a99ba2f9c348be149f8`. Pin del motor `dfc9e456c`. Modo de bajo consumo: no. El JSONL está en `benchmarks/iphone17promax-12gb-2026-12-15.jsonl`.

| Caché MB | Ventana | tok/s | Pico MB |
| --- | --- | --- | --- |
| 2560 | 4096 | 9.7 | 3298 |
| 3584 | 4096 | 11.7 | 4325 |
| 4096 | 4096 | 11.7 | 4841 |
| 4608 | 4096 | 12.0 | 5354 |
| 5120 | 4096 | 12.2 | 5867 |
| 5120 | 8192 | 12.4 | 5959 |
| 5120 | 16384 | 12.5 | 6141 |

El salto grande es de 2560 a 3584 (+21%). 3584 y 4096 dan la misma velocidad. De 3584 a 5120 se gana solo un +4% de velocidad a cambio de +1.5 GB de pico. Subir la ventana de 4096 a 16384 cuesta +274 MB y no baja la velocidad. Defecto recomendado para 12 GB: caché de expertos de 3584 MB, con 5120 como opción de velocidad máxima (aún sin validar en sesiones largas frente al jetsam).
