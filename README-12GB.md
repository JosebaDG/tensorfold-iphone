# Caché de expertos para iPhone de 12 GB

Esta rama amplía las opciones de caché de expertos de Qwen4 para teléfonos con 12 GB de RAM, como el iPhone 17 Pro Max.

## Qué cambió

En modo rápido la lista llega hasta 5120 MB. `FastMode.cacheChoicesMB` es:

`[1024, 1536, 2048, 2560, 3008, 3584, 4096, 4608, 5120]`

En modo normal, el caso `qwen4` de `ModelFamily.cacheChoicesMB` llega hasta 4096 MB y devuelve:

`FastMode.isOn ? FastMode.cacheChoicesMB : [1024, 1536, 2048, 2560, 3072, 3584, 4096]`

En `main` el modo rápido terminaba en 3008 MB (`[1024, 1536, 2048, 2560, 3008]`) y el modo normal en 2048 MB (`[256, 512, 1024, 1536, 2048]`). El valor por defecto no cambia: 2560 MB en rápido y 1536 MB en normal.

La caché que se aplica sigue limitada en ejecución por `EngineMemory.effectiveCacheMB`. Lee `os_proc_available_memory()`, resta `ModelFamily.engineNeedMB` (1800 MB en rápido, 2900 MB en normal), redondea hacia abajo a múltiplos de 64 MB y deja un mínimo de 128 MB.

## Dónde está

- `Sources/Engine/TensorFoldEngine.swift`, línea 53: caso `qwen4` de `cacheChoicesMB`.
- Líneas 58-61 del mismo archivo: `engineNeedMB`.
- Línea 166: `FastMode.cacheChoicesMB`.
- Líneas 240-242 y 253-260: `availableBytes()` (`os_proc_available_memory`) y `effectiveCacheMB`.
- `Sources/UI/ContentView.swift`, líneas 211-223: menú «Expert cache».

## Cómo probarlo

Compila en Xcode e instala en un iPhone de 12 GB. Activa el modo rápido en el menú de la barra, abre «Expert cache» y elige 4096 MB o 5120 MB. Mira los tokens/s en la app y la memoria en el medidor de Xcode. Si jetsam cierra la app, elige un valor más bajo: `effectiveCacheMB` también recorta el tamaño pedido cuando no cabe en la memoria libre del proceso.

## Estado conocido

`Sources/Engine/TensorFoldEngine.swift` se restauró desde `main` y solo se volvieron a aplicar los cambios de caché (listas de `FastMode.cacheChoicesMB` y del caso `qwen4` de `ModelFamily.cacheChoicesMB`, con sus comentarios).

Compilación del simulador (Xcode 27.2, Debug, destino `generic/platform=iOS Simulator`, 15 dic 2026): correcta (`BUILD SUCCEEDED`).
