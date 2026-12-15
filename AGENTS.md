# AGENTS.md: contexto para agentes (Grok Build / Cursor)

> Fork personal de JosebaDG. Nada de esto va en un PR a ThinkOffApp/tensorfold-iphone: `AGENTS.md`, `GLOSSARY.md`, `docs/adr/`, `docs/mac.md`, `.cursor/rules/`, `README-12GB.md` (salvo las medidas, que se pasan al README del autor). El PR al autor sale de una rama nueva desde `upstream/main` con solo el código y las medidas.

## Objetivo
Sacar el máximo a TensorFold (Qwen4-35B-A3B-NVFP4) en un **iPhone 17 Pro Max de 12 GB**, y enviar al autor medidas que en 8 GB no pudo tomar.

## Léxico
Al nombrar **traje**, **caché de expertos**, **modo normal**, **modo rápido**, **tope en vivo**, **jetsam**, **ventana**, **motor** o **pin**, usa las palabras de `GLOSSARY.md`. No uses las de `_Avoid_`. Si hace falta una palabra nueva, añádela ahí en el momento, no en el chat.

Antes de cambiar un defecto, la coordinación o qué rama se usa, lee `docs/adr/`. Una decisión nueva se escribe solo si es difícil de revertir, sorprendente, y hubo una alternativa de verdad.

## Tablero
La coordinación está en los GitHub Issues de JosebaDG/tensorfold-iphone. Al empezar, lee las issues abiertas (la etiquetada `epic` primero). Comenta en una issue para reclamarla antes de editar código. No tomes una etiquetada `ready-for-human` (eso es de Joseba, en el iPhone). Ciérrala con un comentario que diga qué se hizo y el SHA. En los commits, referencia la issue (`Refs #N` / `Closes #N`).

Una issue es un corte vertical que se puede comprobar solo y cabe en una sesión. No la partas por capas.

## Cuándo leer más
Al compilar, firmar o instalar en el iPhone, lee `docs/mac.md`. Al tocar código Swift que se verifica en el iPhone, sigue `.cursor/rules/ios-agent-cycle.mdc` (compilar → instalar → interactuar → telemetría → arreglar, y su definición de terminado). Una medida va en `README-12GB.md`.

## Cómo trabajar
- Joseba está aprendiendo solo: di en una frase por qué.
- Pocos tokens. Un cambio pequeño, directo. Uno grande, con un corte concreto. No recorras el repo si no hace falta.
- El Mac solo para compilar, instalar y verificar en el iPhone. El código puede hacerse en la nube; en ese caso la issue queda con `Refs #N` hasta pasar el ciclo en el dispositivo.
- Si el cambio tiene tests en `Tests/`, primero uno que falle.
- Commits `feat:`, `fix:`, `docs:`. No hagas force-push ni toques `main`. No subas `vendor/`, el proyecto generado, ni bundle id o team.
- Al terminar, di el SHA, si el push está hecho, y si compiló.

## Estado
Ventana en el menú (4096, 8192, 12288, 16384; defecto 4096): SHA d162b05. Medidas 8192 y 16384 en el iPhone, caché 5120 en modo rápido, sin jetsam (SHA 1fc601b).
Instalada en el iPhone 17 Pro Max: 1fc601b, com.josebadg.tensorfold, permiso de memoria: sí
Pendiente del ciclo en el dispositivo: #4 (menú de ventana) y #5 (selector de carpetas, con dos carpetas en «TF Qwen4»).
