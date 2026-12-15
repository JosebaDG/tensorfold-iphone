#!/bin/zsh
# Mide en el iPhone. Compila, instala encima (Documentos, y el modelo, se conservan)
# y lanza la medición. Si hay jetsam, relanza saltando la combinación que quedó a medias.
# La lista por defecto (modo rápido, cachés 2560…5120, ventana 4096, y luego
# 8192/16384 con la mejor caché) la decide la app. Aquí solo se reanuda.
set -u
setopt pipefail

repo=${0:A:h:h}
udid=${UDID:-00008150-001C11893C39401C}
bundle=com.josebadg.tensorfold
out=${OUT:-/tmp/tf-bench-12gb}
app="$repo/build/device-signed/Build/Products/Release-iphoneos/TensorFold.app"
mkdir -p "$out"
cd "$repo"

if ! xcrun devicectl list devices | grep -q "$udid"; then
  echo "El iPhone no está en la lista de devicectl ($udid)." >&2
  exit 1
fi

sha=$(git rev-parse HEAD)
pin=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["qwen4"]["commit"])' "$repo/ENGINE_PINS.json")
run=${TF_BENCH_RUN:-$(uuidgen | tr '[:upper:]' '[:lower:]')}
echo "SHA $sha"
echo "pin $pin"
echo "run $run"

echo "Generando el proyecto…"
xcodegen generate --quiet

echo "Compilando para el dispositivo…"
xcodebuild -scheme TensorFold -configuration Release \
  -destination "id=$udid" \
  -derivedDataPath "$repo/build/device-signed" \
  -allowProvisioningUpdates \
  PRODUCT_BUNDLE_IDENTIFIER="$bundle" \
  DEVELOPMENT_TEAM=LJ9ADV8MC7 \
  CODE_SIGN_STYLE=Automatic \
  TF_GIT_SHA="$sha" \
  TF_ENGINE_PIN="$pin" \
  build

[[ -d "$app" ]] || { echo "No está el .app en $app" >&2; exit 1; }

echo "Instalando encima, sin borrar la app…"
xcrun devicectl device install app --device "$udid" "$app"

results="$out/results.jsonl"
skip=""
first=1
deadline=$((SECONDS + 40 * 60))

state_of() {
  python3 - "$results" "$run" <<'PY'
import json, sys
path, run = sys.argv[1], sys.argv[2]
done = False
open_combo = None
try:
    lines = open(path, encoding="utf-8").read().splitlines()
except FileNotFoundError:
    lines = []
for line in lines:
    try:
        obj = json.loads(line)
    except json.JSONDecodeError:
        continue
    if obj.get("run") != run:
        continue
    status = obj.get("status")
    combo = obj.get("combo")
    if status == "start" and combo:
        open_combo = combo
    elif status in ("ok", "error") and combo == open_combo:
        open_combo = None
    elif status == "done":
        done = True
        open_combo = None
print("done" if done else "run")
print(open_combo or "")
PY
}

copy_results() {
  local part="$out/results.part"
  rm -f "$part"
  xcrun devicectl -t 90 device copy from --device "$udid" \
    --domain-type appDataContainer --domain-identifier "$bundle" \
    --source Documents/benchmark/results.jsonl --destination "$part" >/dev/null
  mv "$part" "$results"
}

process_alive() {
  local pid="$1"
  local json="$out/procs.json"
  # Si devicectl falla, no damos el proceso por muerto: un fallo de la herramienta no es un jetsam.
  xcrun devicectl -t 60 device info processes --device "$udid" --json-output "$json" >/dev/null || return 0
  python3 - "$json" "$pid" <<'PY'
import json, sys
doc, pid = json.load(open(sys.argv[1], encoding="utf-8")), sys.argv[2]

def hit(obj):
    if isinstance(obj, dict):
        for key, value in obj.items():
            if str(key).lower() in {"pid", "processidentifier", "processid"} and str(value) == pid and pid != "0":
                return True
            if isinstance(value, str) and (value == "TensorFold" or value.endswith("/TensorFold")):
                return True
            if hit(value):
                return True
    elif isinstance(obj, list):
        return any(hit(item) for item in obj)
    return False

raise SystemExit(0 if hit(doc) else 1)
PY
}

grab_jetsam() {
  mkdir -p "$out/crashes"
  xcrun devicectl -t 45 device copy from --device "$udid" \
    --domain-type systemCrashLogs --domain-identifier Jetsam \
    --source . --destination "$out/crashes" >/dev/null 2>&1 || true
  echo "Si hubo informes de jetsam, están en $out/crashes (el dominio puede no existir)."
}

launch_once() {
  local args=(-tfBenchmark -tfBenchFast 1 -tf.qwen4.fastMode YES -tfBenchSHA "$sha" -tfBenchPin "$pin" -tfBenchRun "$run")
  [[ "$first" == 1 ]] && args+=(-tfBenchReset 1)
  [[ -n "$skip" ]] && args+=(-tfBenchSkip "$skip")
  local attempt=0
  while (( attempt < 6 )); do
    attempt=$((attempt + 1))
    local log="$out/launch-$attempt.log"
    echo "Lanzando (intento $attempt): ${args[*]}" >&2
    if xcrun devicectl -t 180 device process launch --device "$udid" --terminate-existing \
      --json-output "$out/launch.json" "$bundle" -- "${args[@]}" >"$log" 2>&1; then
      python3 - "$out/launch.json" <<'PY'
import json, sys
def find(obj):
    if isinstance(obj, dict):
        for key, value in obj.items():
            if str(key).lower() in {"pid", "processidentifier", "processid"} and isinstance(value, int):
                return value
            found = find(value)
            if found:
                return found
    elif isinstance(obj, list):
        for item in obj:
            found = find(item)
            if found:
                return found
    return None
try:
    pid = find(json.load(open(sys.argv[1], encoding="utf-8")))
except Exception:
    pid = None
print(pid or 0)
PY
      return 0
    fi
    if grep -qiE 'lock|passcode|unlocked' "$log"; then
      echo "El iPhone parece bloqueado. Reintento en 20 s." >&2
      sleep 20
      continue
    fi
    echo "El lanzamiento falló. Log: $log" >&2
    cat "$log" >&2
    return 1
  done
  echo "Sigue sin poder lanzarse. Si el iPhone está bloqueado, desbloquéalo y vuelve a correr el script." >&2
  return 1
}

while true; do
  if (( SECONDS > deadline + 600 )); then
    echo "Tiempo agotado sin terminar la medición." >&2
    break
  fi
  pid=$(launch_once) || exit 1
  pid=${pid##*$'\n'}
  echo "PID $pid"
  first=0
  misses=0
  while true; do
    sleep 15
    if copy_results; then
      :
    else
      echo "Todavía no hay results.jsonl"
    fi
    state=$(state_of || true)
    kind=${state%%$'\n'*}
    open=${state#*$'\n'}
    echo "estado=$kind abierto=${open:-—} t=$((SECONDS / 60)) min"
    if [[ "$kind" == done ]]; then
      break 2
    fi
    if process_alive "$pid"; then
      misses=0
      if (( SECONDS > deadline )); then
        echo "Sigue en marcha pasados 40 min. No la corto; espero a que termine esta combinación." >&2
      fi
      continue
    fi
    misses=$((misses + 1))
    # Un fallo suelto de la lista de procesos no es un jetsam.
    if (( misses < 2 )); then
      continue
    fi
    sleep 3
    copy_results || true
    state=$(state_of || true)
    kind=${state%%$'\n'*}
    open=${state#*$'\n'}
    if [[ "$kind" == done ]]; then
      break 2
    fi
    if [[ -z "$open" ]]; then
      echo "El proceso ya no está y no hay una combinación abierta ni done." >&2
      grab_jetsam
      exit 1
    fi
    if (( SECONDS > deadline + 600 )); then
      echo "Pasó el tiempo y $open no terminó. No relanzo más." >&2
      grab_jetsam
      break 2
    fi
    echo "Jetsam (o cierre) en $open. Se salta y se relanza."
    grab_jetsam
    if [[ ",$skip," == *",$open,"* ]]; then
      echo "Esa combinación ya se había saltado y volvió a morir. Paro." >&2
      exit 1
    fi
    skip=${skip:+$skip,}$open
    break
  done
done

if [[ ! -f "$results" ]]; then
  echo "No hubo resultados." >&2
  exit 1
fi

python3 - "$results" "$run" "$out/tabla.md" <<'PY'
import json, sys
path, run, dest = sys.argv[1], sys.argv[2], sys.argv[3]
rows = {}
order = []
meta = {}
for line in open(path, encoding="utf-8"):
    try:
        obj = json.loads(line)
    except json.JSONDecodeError:
        continue
    if obj.get("run") != run:
        continue
    for key in ("device", "machine", "ios", "sha", "enginePin", "model", "modelFolder", "lowPower"):
        if key in obj and key not in meta:
            meta[key] = obj[key]
    combo = obj.get("combo")
    status = obj.get("status")
    if not combo:
        continue
    if combo not in rows:
        order.append(combo)
        rows[combo] = {"combo": combo, "status": "jetsam"}
    row = rows[combo]
    row.update({k: obj.get(k, row.get(k)) for k in (
        "cacheMB", "contextTokens", "mode", "loadS", "decodeTokS", "prefillTokS",
        "peakMB", "minAvailableMB")})
    if status in ("ok", "error", "start"):
        if status != "start" or row.get("status") == "jetsam":
            row["status"] = "jetsam" if status == "start" else status

def num(value, digits):
    if not isinstance(value, (int, float)):
        return "—"
    return f"{value:.{digits}f}" if digits else str(int(value))

lines = [
    f"Modelo: {meta.get('model', '—')} ({meta.get('modelFolder', '—')})",
    f"Pin del motor: {meta.get('enginePin', '—')}",
    f"SHA: {meta.get('sha', '—')}",
    f"iOS: {meta.get('ios', '—')}",
    f"Dispositivo: {meta.get('device', '—')} ({meta.get('machine', '—')})",
    f"Modo de bajo consumo: {'sí' if meta.get('lowPower') else 'no'}",
    "",
    "| Caché MB | Ventana | Modo | Carga s | Decode tok/s | Prefill tok/s | Pico MB | Mín. disponible MB | Estado |",
    "| --- | --- | --- | --- | --- | --- | --- | --- | --- |",
]
for combo in order:
    row = rows[combo]
    if row["status"] == "ok":
        cells = [
            str(row.get("cacheMB", "—")),
            str(row.get("contextTokens", "—")),
            str(row.get("mode", "—")),
            num(row.get("loadS"), 1),
            num(row.get("decodeTokS"), 1),
            num(row.get("prefillTokS"), 1),
            num(row.get("peakMB"), 0),
            num(row.get("minAvailableMB"), 0),
            "ok",
        ]
    else:
        cells = [
            str(row.get("cacheMB", combo.split(":")[0])),
            str(row.get("contextTokens", combo.split(":")[1] if ":" in combo else "—")),
            str(row.get("mode", "—")),
            "—", "—", "—", "—", "—",
            row["status"],
        ]
    lines.append("| " + " | ".join(cells) + " |")
text = "\n".join(lines) + "\n"
open(dest, "w", encoding="utf-8").write(text)
print(text)
PY

echo "Tabla: $out/tabla.md"
echo "JSONL: $results"
