# AGENTS.md: contexto para agentes (Grok Build / Cursor)

> Fork personal de JosebaDG. Este archivo es solo para alinear a los agentes y **no debe ir en los PR al repo original** (ThinkOffApp/tensorfold-iphone).

## Objetivo
Sacar el máximo rendimiento a TensorFold (Qwen4-35B-A3B-NVFP4) en un **iPhone 17 Pro Max de 12 GB**, y enviar al autor sugerencias respaldadas por datos. El autor solo ha podido medir en un iPhone 16 Pro Max de 8 GB, así que nuestras mediciones con 12 GB son la aportación principal.

## Mesa
El tablero vivo es [`MESA.md`](MESA.md): líneas de trabajo, conceptos y notas para Joseba. Léelo justo después de este archivo. El estado ya no se copia aquí, para que no haya dos sitios que se desactualicen.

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
- Deja rastro en el repo: commits claros con convención (`feat:`, `fix:`, `docs:`). El estado de la línea va en `MESA.md`. El detalle de una medida va en `README-12GB.md`.
- Antes de editar código, reserva la línea en `MESA.md` (nombre, `en curso`, fecha) y haz push de esa reserva. Si ya está `en curso` a nombre de otro, no la toques.
- Nunca hagas force-push ni toques `main` sin pedirlo. Los cambios van en ramas de feature.
- No subas `vendor/`, el proyecto generado ni nada firmado o personal (bundle ID, team).
- Al terminar, reporta el SHA, si el push está hecho y el resultado de la compilación.
