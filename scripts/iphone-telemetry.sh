#!/bin/zsh
# Telemetría de un arranque. Solo lee el dispositivo, salvo que la app escriba
# en Documents/telemetry (y en benchmark/ si se pasa TF_BENCH=1).
# No usa copy to, ni --remove-existing-content, ni borra nada del contenedor.
set -u
setopt pipefail
setopt NULL_GLOB

repo=${0:A:h:h}
udid=${UDID:-00008150-001C11893C39401C}
bundle=com.josebadg.tensorfold
model=Qwen4-35B-A3B-NVFP4
out=${OUT:-/tmp/tf-telemetry}
app="$repo/build/device-signed/Build/Products/Release-iphoneos/TensorFold.app"
mkdir -p "$out"
cd "$repo"

require_model() {
  local when="$1"
  local listing
  listing=$(xcrun devicectl device info files --device "$udid" \
    --domain-type appDataContainer --domain-identifier "$bundle" \
    --subdirectory "Documents/$model" --no-recurse) || {
    echo "STOP ($when): no se pudo listar Documents/$model" >&2
    exit 2
  }
  echo "$listing" > "$out/model-$when.txt"
  if ! grep -q "model-00001-of-00011.safetensors" "$out/model-$when.txt"; then
    echo "STOP ($when): falta el modelo en Documents/$model" >&2
    exit 2
  fi
  if ! grep -q "Qwen4-35B-A3B-NVFP4.experts_q2" "$out/model-$when.txt"; then
    echo "STOP ($when): falta el fichero de expertos" >&2
    exit 2
  fi
  echo "Modelo presente ($when)."
}

require_model antes

if [[ "${TF_SKIP_BUILD:-}" == 1 && -d "$app" ]]; then
  echo "Reutilizo $app"
else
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
    build
fi
[[ -d "$app" ]] || { echo "No está el .app" >&2; exit 1; }

require_model antes-de-instalar
echo "Instalando encima, sin borrar la app…"
xcrun devicectl device install app --device "$udid" "$app"
require_model despues-de-instalar

args=(-tfTelemetry)
[[ "${TF_BENCH:-}" == 1 ]] && args+=(-tfBenchmark)
launch=(xcrun devicectl device process launch --device "$udid" --terminate-existing)
if [[ -n "${TF_AUTOCHAT:-}" ]]; then
  launch+=(--environment-variables "{\"TF_AUTOCHAT\":\"${TF_AUTOCHAT}\"}")
fi
echo "Lanzando: ${args[*]}"
"${launch[@]}" "$bundle" -- "${args[@]}"

shot="$out/screen.png"
xcrun devicectl device capture screenshot --device "$udid" --destination "$shot" || true

deadline=$((SECONDS + ${WAIT_SECONDS:-150}))
rm -rf "$out/telemetry"
mkdir -p "$out/telemetry"
while (( SECONDS < deadline )); do
  xcrun devicectl device copy from --device "$udid" \
    --domain-type appDataContainer --domain-identifier "$bundle" \
    --source Documents/telemetry --destination "$out/telemetry" >/dev/null 2>&1 || true
  if grep -q '"event":"generation"' "$out"/telemetry/*.jsonl 2>/dev/null; then
    break
  fi
  if grep -q '"event":"load"' "$out"/telemetry/*.jsonl 2>/dev/null && (( SECONDS > deadline - 40 )); then
    break
  fi
  sleep 5
done
require_model despues

echo "==== telemetría ===="
python3 - "$out/telemetry" <<'PY'
import json, sys
from pathlib import Path
root = Path(sys.argv[1])
files = sorted(root.glob("*.jsonl"))
if not files:
    files = sorted(root.rglob("*.jsonl"))
peak = 0
minimum = None
count = 0
last_tok = None
cache = None
window = None
for path in files:
    for line in path.read_text(encoding="utf-8").splitlines():
        if not line.strip():
            continue
        obj = json.loads(line)
        count += 1
        peak = max(peak, int(obj.get("footprintBytes") or 0))
        available = int(obj.get("availableBytes") or 0)
        minimum = available if minimum is None else min(minimum, available)
        if obj.get("event") == "generation" and "decodeTokPerSec" in obj:
            last_tok = obj["decodeTokPerSec"]
        cache = obj.get("cacheMB", cache)
        window = obj.get("contextTokens", window)
print(f"muestras {count}")
print(f"pico {peak} bytes ({peak/1048576:.0f} MB)")
print(f"mínimo libre {0 if minimum is None else minimum} bytes ({0 if minimum is None else minimum/1048576:.0f} MB)")
print(f"caché {cache} MB · ventana {window}")
print(f"tok/s {last_tok if last_tok is not None else 'sin generación'}")
PY

echo "==== jetsam ===="
jetsam_list="$out/jetsam-list.txt"
if xcrun devicectl device info files --device "$udid" \
  --domain-type systemCrashLogs --domain-identifier Jetsam --no-recurse >"$jetsam_list" 2>"$out/jetsam-err.txt"; then
  mkdir -p "$out/jetsam"
  today=$(date +%Y-%m-%d)
  copied=0
  while IFS= read -r name; do
    [[ "$name" == JetsamEvent-${today}-* ]] || continue
    xcrun devicectl device copy from --device "$udid" \
      --domain-type systemCrashLogs --domain-identifier Jetsam \
      --source "$name" --destination "$out/jetsam/$name" >/dev/null 2>&1 && copied=$((copied + 1))
  done < <(awk 'NR>2 {print $1}' "$jetsam_list")
  if [[ "$copied" != 0 ]]; then
    echo "jetsam sí: $copied informe(s) de hoy en $out/jetsam"
  else
    echo "jetsam no: ningún JetsamEvent de hoy"
  fi
else
  echo "jetsam desconocido: devicectl no listó systemCrashLogs (ver $out/jetsam-err.txt)"
fi
echo "Captura: $shot"
