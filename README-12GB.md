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

`Sources/Engine/TensorFoldEngine.swift` se reescribió en el commit `9f0d17f` y sigue igual que en ese commit. El archivo difiere de `main`.

Esta versión llama a `tf_qwen4_load`, `tf_qwen4_generate` y `tf_qwen4_last_error`. `main` y el stub del simulador (`Sources/Engine/Simulator/tfqwen4_simulator_stub.c`) usan `tf_qwen4_open`, `tf_qwen4_chat`, `tf_qwen4_prime` y `tf_qwen4_greedy`. El encabezado del motor fijado en `ENGINE_PINS.json` (`ThinkOffApp/TensorFold` `dfc9e456c`, `tools/ios/tfqwen4.h`) declara esas cuatro funciones. `load`, `generate` y `last_error` no están en ese encabezado. `tf_qwen4_reset` y `tf_qwen4_close` sí están en `main`, en el stub y en esta rama.

`SimulatorStandInEngine` está declarado dos veces en este archivo, bajo `#if targetEnvironment(simulator)`: un `enum` en la línea 498 y una `class` en la 507. `Sources/Engine/Simulator/SimulatorStandInEngine.swift` declara una tercera clase con el mismo nombre, la de `main`. El enum lee `TF_SIMULATOR_STANDIN`; el archivo de `main` lee `TF_SIM_STANDIN`. En un binario de dispositivo ese `#if` no entra en la compilación.

`Qwen4Engine.prime()` (líneas 483-486) devuelve `TurnStats(rc: 0)` y no llama a `tf_qwen4_prime`. `Qwen4Engine.greedyCheck` (líneas 460-481) no llama a `tf_qwen4_greedy`: deja los ids vacíos y fuerza `matched = true`. En `main`, `prime()` llama a `tf_qwen4_prime` y `greedyCheck` llama a `tf_qwen4_greedy`. Además, `load` (línea 408) usa el estático `launchFourBit` sin `Self.`, y Swift lo rechaza como miembro de instancia.

La rama puede no compilar hasta restaurar `TensorFoldEngine.swift` desde `main` y volver a aplicar solo los dos cambios de caché (las listas de las líneas 53 y 166).

Compilación del simulador (Xcode 27.2, Debug, destino genérico `iphonesimulator`, 15 dic 2026): falló en `TensorFoldEngine.swift` por la redeclaración de `SimulatorStandInEngine`, los símbolos `tf_qwen4_load` / `tf_qwen4_generate` / `tf_qwen4_last_error` y el uso de `launchFourBit`.
