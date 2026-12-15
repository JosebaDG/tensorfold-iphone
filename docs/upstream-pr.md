# Plan del PR al autor

No abre el PR ni crea la rama. Sale de una rama nueva desde `upstream/main` (`062cc60`, igual que `origin/main` el 15 dic 2026). El selector de carpetas (#5) no entra: la prueba en el iPhone no quedó cerrada.

## Qué entra

1. **Permiso `increased-memory-limit` (#2).** Ya está en `upstream/main`, en `Resources/TensorFold.entitlements`. No hay diff. En el iPhone 17 Pro Max el permiso entró con la cuenta personal (comentario de #2). El cuerpo del PR lo cita; no se cherry-pickea.
2. **Lista de caché de expertos hasta 5120.** No cherry-pickear `1f159c1` ni `9f0d17f` (dejan el motor roto). El efecto neto de `6e6146c` contra `upstream/main` es solo `Sources/Engine/TensorFoldEngine.swift` (10 líneas) y aplica limpio: modo rápido hasta 5120, modo normal hasta 4096. `README-12GB.md` de ese commit no entra.
3. **Ventana y su menú (#4, `d162b05`).** Archivos: `Sources/ContextWindow/ContextWindow.swift`, `Tests/ContextWindowTests/ContextWindowTests.swift`, `Package.swift`, `Sources/Engine/Simulator/SimulatorStandInEngine.swift`, y los trozos de ventana de `Sources/App/ChatSession.swift` y `Sources/UI/ContentView.swift`.
4. **Caché por defecto según la RAM y el menú (#6, `c2422dd`, `d9201f7`).** `Sources/CacheDeExpertos/CacheDeExpertos.swift`, `Tests/CacheDeExpertosTests/`, y el cableado en `TensorFoldEngine.swift`, `ContentView.swift` y `ChatSession.swift`. En ~12 GB el menú llega a 5120 y 3584 se lee 3.5 GB. En 8 GB no cambia el defecto ni la resta del tope en vivo.
5. **Modo benchmark (#8, `1fc601b`)**, con un arreglo antes de enviarlo. Entra el modo de la app, apagado sin `-tfBenchmark`: `Sources/Benchmark/BenchmarkPlan.swift`, `Sources/App/BenchmarkRunner.swift`, `Sources/UI/BenchmarkView.swift`, `Tests/BenchmarkPlanTests/`, el gancho de `Sources/App/TensorFoldApp.swift`, las claves `TFGitSHA` y `TFEnginePin` de `Resources/Info.plist` y `project.yml`. `scripts/bench-iphone.sh` no se cherry-pickea tal cual: trae el UDID, el bundle id `com.josebadg.tensorfold` y el team `LJ9ADV8MC7`. Esos tres tienen que ser parámetros sin valor personal. Los textos de la pantalla («Medición») están en español; el autor escribe en inglés.
6. **Tabla de 12 GB**, copiada de `README-12GB.md` al `README.md` del autor. El crudo es `benchmarks/iphone17promax-12gb-2026-12-15.jsonl` (`31c908e`). No entra `README-12GB.md`.

## Qué se queda

`AGENTS.md`, `GLOSSARY.md`, `docs/adr/`, `docs/mac.md`, `docs/upstream-pr.md`, `.cursor/rules/`, beads, el bundle id, el team, y el selector de carpetas #5 (`9e66694` y `c20843c`) hasta que esté validado.

## Orden y conflictos

Probado con cherry-pick sobre `upstream/main` el 15 dic 2026. `d162b05` y `1fc601b` se hicieron encima del selector de carpetas, así que un cherry-pick de tres vías arrastra ese código. No cherry-pickear `9273365`, `63e73d2` ni `9765eb4`.

1. Aplicar el diff de caché `git diff upstream/main 6e6146c -- Sources/Engine/TensorFoldEngine.swift`. `git apply --check` pasó. No toca `ModelDiscovery`.
2. Ventana, `d162b05`. Conflicto en `Sources/App/ChatSession.swift` y `Sources/UI/ContentView.swift`: el lado entrante incluye `modelFolders`, `refreshModelFolders` y `modelFolderMenu` (#5). Quedarse con `contextTokens`, `updateContextTokens` y el menú Window. `Package.swift`, `ContextWindow.swift`, el test y el simulador entran limpios.
3. Benchmark, `1fc601b`, después de la ventana. Si `Package.swift` ya tiene el target de `ContextWindow`, el conflicto es solo añadir el target de `BenchmarkPlan`. Sobre `upstream/main` pelado, `Package.swift` marca conflicto porque el padre ya tenía la ventana. No subir el script sin quitar UDID, bundle id y team.
4. #6, `c2422dd` y luego `d9201f7`. Tocan `Package.swift`, `ContentView.swift` (el menú Expert cache), `ChatSession.swift` (el log de arranque) y `TensorFoldEngine.swift` (`effectiveCacheMB`). Esperar conflicto pequeño en `Package.swift` y en el `init` de `ChatSession` si la ventana ya añadió líneas al lado. `d9201f7` además cambia la lista del modo normal en ~12 GB y la etiqueta 3.5 GB.

## Borrador

Title: `12 GB iPhones: 3584 MB expert cache by default, menu up to 5120`

Body:

```
On an iPhone 17 Pro Max (12 GB, iOS 27.2.1, fast mode, 200 tokens, temperature 0, engine pin dfc9e456c) a 3584 MB expert cache matches 4096 MB at 11.7 tok/s and is only 4% below 5120 MB (12.2 tok/s), with about 1.5 GB less peak (4325 MB vs 5867 MB).

- Phones that report at least ~11 GiB default to 3584 MB when the user has not chosen a size. 8 GB phones keep the measured defaults (2560 MB fast, 1536 MB normal). A saved choice is kept.
- The menu offers up to 5120 MB, labeled as maximum speed. 3584 MB is shown as 3.5 GB (1024 MB per GB). The previous normal-mode list stopped at 4096 MB, so 4.5 and 5.0 GB were missing.
- The context window is configurable: 4096, 8192, 12288, 16384. The default stays 4096.
- `com.apple.developer.kernel.increased-memory-limit` is already in the entitlements. These sizes were measured with it.
- Optional launch argument `-tfBenchmark` runs the same measurement and writes JSONL under Documents. The app is unchanged without that argument.

| Cache MB | Window | tok/s | Peak MB |
| --- | --- | --- | --- |
| 2560 | 4096 | 9.7 | 3298 |
| 3584 | 4096 | 11.7 | 4325 |
| 4096 | 4096 | 11.7 | 4841 |
| 4608 | 4096 | 12.0 | 5354 |
| 5120 | 4096 | 12.2 | 5867 |
| 5120 | 8192 | 12.4 | 5959 |
| 5120 | 16384 | 12.5 | 6141 |

5120 MB has not been watched through a long session for jetsam. Raising the window from 4096 to 16384 added 274 MB and did not slow decode.
```
