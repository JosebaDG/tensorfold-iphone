# Traje 12 GB

El lenguaje de este fork: ajustar TensorFold a un iPhone de 12 GB y devolver medidas que en 8 GB no se pudieron tomar.

## Language

**Traje**:
El ajuste de esta app a un iPhone de 12 GB, el 17 Pro Max.
_Avoid_: perfil, setup, optimización

**Caché de expertos**:
Los expertos del modelo que están en memoria a la vez.
_Avoid_: cache, expert cache, buffer

**Modo normal**:
La forma de correr el modelo que conserva más precisión.
_Avoid_: exact, modo exacto, Q8

**Modo rápido**:
La forma de correr el modelo que cambia precisión por velocidad.
_Avoid_: fast mode, fast, Q4

**Tope en vivo**:
El tamaño de **caché de expertos** que cabe en la memoria libre del proceso en ese instante. El menú puede ofrecer más.
_Avoid_: cap, límite del menú

**Jetsam**:
iOS cierra la app porque el proceso se pasó de memoria.
_Avoid_: OOM, crash, kill

**Ventana**:
Lo que cabe en una conversación, la pregunta y la respuesta juntas.
_Avoid_: context window, contexto, max tokens

**Motor**:
El programa que ejecuta el modelo. No es la app.
_Avoid_: engine, runtime, librería

**Pin**:
El commit del **motor** con el que se compila la app.
_Avoid_: hash, versión del engine

**Máxima velocidad**:
La opción de 5120 MB de **caché de expertos** en el menú. Un poco más rápida que el defecto de 12 GB, con más pico.
_Avoid_: max speed, fastest
