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

- `Sources/Engine/TensorFoldEngine.swift`: `ModelFamily.cacheChoicesMB` (caso `qwen4`), `ModelFamily.engineNeedMB`, `FastMode.cacheChoicesMB`, `EngineMemory.availableBytes` y `EngineMemory.effectiveCacheMB`.
- `Sources/UI/ContentView.swift`: menú «Expert cache».
- Quién mide cada tamaño está en el issue `epic` de GitHub.

## Cómo probarlo

Compila en Xcode e instala en un iPhone de 12 GB. Activa el modo rápido en el menú de la barra, abre «Expert cache» y elige 4096 MB o 5120 MB. Mira los tokens/s en la app y la memoria en el medidor de Xcode. Si jetsam cierra la app, elige un valor más bajo: `effectiveCacheMB` también recorta el tamaño pedido cuando no cabe en la memoria libre del proceso.

## Estado conocido

`Sources/Engine/TensorFoldEngine.swift` se restauró desde `main` y solo se volvieron a aplicar los cambios de caché (listas de `FastMode.cacheChoicesMB` y del caso `qwen4` de `ModelFamily.cacheChoicesMB`, con sus comentarios).

Compilación del simulador (Xcode 27.2, Debug, destino `generic/platform=iOS Simulator`, 15 dic 2026): correcta (`BUILD SUCCEEDED`).

## Medidas en iPhone 17 Pro Max (12 GB)

15 dic 2026, modo rápido, 200 tokens de salida, temperatura 0. Modelo Qwen4-35B-A3B-NVFP4, pin del motor `dfc9e456c`, SHA `1fc601bf21036d4fbf575a99ba2f9c348be149f8`, iOS 27.2.1, iPhone18,2. Modo de bajo consumo: no. El estado térmico era serio durante toda la pasada. Ninguna combinación acabó en jetsam.

| Caché MB | Ventana | Modo | Carga s | Decode tok/s | Prefill tok/s | Pico MB | Mín. disponible MB | Estado |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 2560 | 4096 | rápido | 8.0 | 9.7 | 22.6 | 3298 | 2845 | ok |
| 3584 | 4096 | rápido | 6.1 | 11.7 | 26.4 | 4325 | 1818 | ok |
| 4096 | 4096 | rápido | 5.5 | 11.7 | 27.5 | 4841 | 1302 | ok |
| 4608 | 4096 | rápido | 5.9 | 12.0 | 28.8 | 5354 | 789 | ok |
| 5120 | 4096 | rápido | 5.4 | 12.2 | 29.2 | 5867 | 276 | ok |
| 5120 | 8192 | rápido | 5.4 | 12.4 | 29.3 | 5959 | 184 | ok |
| 5120 | 16384 | rápido | 5.4 | 12.5 | 29.5 | 6141 | 2 | ok |

En la ventana 4096, más caché fue más rápido en cada salto. 5120 MB es la más rápida que cupo (12.2 tok/s, 276 MB libres). Con esa misma caché, 8192 y 16384 también terminaron; en 16384 quedaban 2 MB, así que cabe pero sin margen. El defecto de la app sigue en 2560 MB hasta que se decida subirlo.
