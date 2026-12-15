# AGENTS.md: contexto para agentes (Grok Build / Cursor)

> Fork personal de JosebaDG. Este archivo es solo para alinear a los agentes y **no debe ir en los PR al repo original** (ThinkOffApp/tensorfold-iphone).

## Objetivo
Sacar el máximo rendimiento a TensorFold (Qwen4-35B-A3B-NVFP4) en un **iPhone 17 Pro Max de 12 GB**, y enviar al autor sugerencias respaldadas por datos. El autor solo ha podido medir en un iPhone 16 Pro Max de 8 GB, así que nuestras mediciones con 12 GB son la aportación principal.

## Estado (15 dic 2026)
- Rama de trabajo: `feat/higher-expert-cache-12gb`.
  - `6e6146c`: `Sources/Engine/TensorFoldEngine.swift` restaurado desde `main`, con solo dos cambios. `FastMode.cacheChoicesMB = [1024, 1536, 2048, 2560, 3008, 3584, 4096, 4608, 5120]`, y en `ModelFamily.cacheChoicesMB` el caso `.qwen4` devuelve `FastMode.isOn ? FastMode.cacheChoicesMB : [1024, 1536, 2048, 2560, 3072, 3584, 4096]`. La caché por defecto sigue en 2560 MB. La compilación Debug para el simulador funciona.
  - `9765eb4`: `Sources/App/ChatSession.swift` restaurado desde `main`.
  - `4944b5e`: `README-12GB.md`. Su sección "Dónde está" cita números de línea antiguos; los actuales son 56, 61, 171, 245 y 258.
- `feat/12gb-expert-cache` está **roto**: el motor quedó reducido a un comentario en `676e97f`. No lo uses.
- La ventana de contexto **no es configurable**: es fija, `contextTokens = 4096`, en ChatSession. Los commits `9273365` y `63e73d2` que decían hacerla configurable solo dejaron placeholders.
- `EngineMemory.effectiveCacheMB` limita la caché en tiempo real según `os_proc_available_memory()` menos `engineNeedMB`. No hay ninguna lógica específica de 8 o 12 GB.

## Pendiente (de mayor a menor prioridad)
1. Ventana de contexto configurable: 4096 / 8192 / 12288 / 16384, con su menú en la UI.
2. Selector de modelos multi-carpeta en la UI. `ModelDiscovery` ya encuentra las carpetas.
3. Caché por defecto según la RAM disponible (más alta en 12 GB).
4. Passthrough de tools OpenAI, y modo Fast/Exact expuesto en la API (pedidos en el post de X).
5. Mejoras de UI en `Sources/UI/ContentView.swift` para los menús de caché y contexto.
6. Medir tokens/s y memoria máxima con 3584 / 4096 / 4608 / 5120 MB en el iPhone 17 Pro Max, en el formato de las tablas del README, y preparar un PR limpio al repo original.

## Entorno del Mac (worker privado "M!0", /Users/TheEdge)
- Clon de la app: `/Users/TheEdge/tensorfold-iphone`. Xcode 27.2 y `xcodegen` 2.49.1 en `/opt/homebrew/bin`.
- Zig 0.17.0: `/Users/TheEdge/tools/zig-0.17.0/zig`. Motor: `/Users/TheEdge/TensorFold`, fijado en `dfc9e456c` (ver `ENGINE_PINS.json`).
- `vendor/ios/libtfqwen4.a` y `vendor/ios/tfqwen4.h` ya están copiados. Están en gitignore, igual que `TensorFold.xcodeproj/` y `build/`.
- Firma: equipo personal gratuito `LJ9ADV8MC7`. No puede registrar `org.example.tensorfold`, así que se firma como `com.josebadg.tensorfold` pasando `PRODUCT_BUNDLE_IDENTIFIER` y `DEVELOPMENT_TEAM` a `xcodebuild` (`-allowProvisioningUpdates`), **sin cambiar el repo**. Falta confirmar si la cuenta gratuita admite el permiso `com.apple.developer.kernel.increased-memory-limit`. Si no, se quita solo en la copia local.
- iPhone: UDID `00008150-001C11893C39401C`. Se instala con `xcrun devicectl` por cable. El modelo ya está en el iPhone, dentro de la app TestFlight del autor ("LocalFrontier"). El usuario lo copiará con la app Archivos a la carpeta de nuestra app.

## Cómo trabajar
- El usuario es autodidacta: explica brevemente el porqué de cada decisión.
- Gasta pocos tokens. Los cambios pequeños, directos. Los grandes, con un alcance concreto. No explores todo el repo si no hace falta.
- Usa el Mac solo para compilar e instalar en el iPhone. El resto del trabajo de código puede hacerse en la nube.
- Deja rastro en el repo: commits claros con convención (`feat:`, `fix:`, `docs:`), y documenta en README-12GB.md o en issues.
- Nunca hagas force-push ni toques `main` sin pedirlo. Los cambios van en ramas de feature.
- No subas `vendor/`, el proyecto generado ni nada firmado o personal (bundle ID, team).
- Al terminar, reporta el SHA, si el push está hecho y el resultado de la compilación.
