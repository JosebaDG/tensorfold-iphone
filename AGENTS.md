# AGENTS.md: contexto para agentes (Grok Build / Cursor)

> Fork personal de JosebaDG. Nada de esto va en un PR a ThinkOffApp/tensorfold-iphone: `AGENTS.md`, `GLOSSARY.md`, `docs/adr/`, `docs/mac.md`, `.beads/`, las líneas de Beads/Dolt en `.gitignore`, `README-12GB.md` (salvo las medidas, que se pasan al README del autor) ni la rama `__dolt_remote_info__`. El PR al autor sale de una rama nueva desde `upstream/main` con solo el código y las medidas.

## Objetivo
Sacar el máximo a TensorFold (Qwen4-35B-A3B-NVFP4) en un **iPhone 17 Pro Max de 12 GB**, y enviar al autor medidas que en 8 GB no pudo tomar.

## Léxico
Al nombrar **traje**, **caché de expertos**, **modo normal**, **modo rápido**, **tope en vivo**, **jetsam**, **ventana**, **motor** o **pin**, usa las palabras de `GLOSSARY.md`. No uses las de `_Avoid_`. Si hace falta una palabra nueva, añádela ahí en el momento, no en el chat.

Antes de cambiar un defecto, la coordinación o qué rama se usa, lee `docs/adr/`. Una decisión nueva se escribe solo si es difícil de revertir, sorprendente, y hubo una alternativa de verdad.

## Tablero
El estado está en Beads (`bd` 1.4.0), no en markdown. Al empezar: `bd dolt pull` y `bd prime`. Antes de editar código: `bd ready` y `bd update <id> --claim`. Si el claim falla, no la toques. No reclames el epic `tf-ez4` ni una issue con `ready-for-human` (eso es de Joseba, en el iPhone). Al soltarla: `bd close <id> --reason "..."`. Al terminar la sesión: `bd dolt push`.

Una issue es un corte vertical que se puede comprobar solo y cabe en una sesión. Lo que la bloquea ya está en Beads. No la partas por capas.

## Cuándo leer más
Al compilar, firmar o instalar en el iPhone, lee `docs/mac.md`. Una medida va en `README-12GB.md`.

## Cómo trabajar
- Joseba está aprendiendo solo: di en una frase por qué.
- Pocos tokens. Un cambio pequeño, directo. Uno grande, con un corte concreto. No recorras el repo si no hace falta.
- El Mac solo para compilar e instalar. El código puede hacerse en la nube.
- Si el cambio tiene tests en `Tests/`, primero uno que falle.
- Commits `feat:`, `fix:`, `docs:`. No hagas force-push ni toques `main`. No subas `vendor/`, el proyecto generado, ni bundle id o team.
- Al terminar, di el SHA, si el push está hecho, y si compiló.
