#!/bin/bash
# Gera app/assets/quadros/*.webp (paisagens do quadro do mês) a partir de quadros.js.
cd "$(dirname "$0")"; T=$(mktemp -d); cp telas.js quadros.js "$T"; SAIDA="$PWD/../../app/assets/quadros"; mkdir -p "$SAIDA"
CH=$(ls /root/.cache/ms-playwright/chromium_headless_shell-*/chrome-headless-shell-linux64/chrome-headless-shell | tail -1)
echo '<!DOCTYPE html><meta charset=utf-8><style>*{margin:0}body{display:flex;width:2340px}svg{display:block;flex:none}</style><body><script src="telas.js"></script><script src="quadros.js"></script><script>N=NOITE;document.body.innerHTML=RECORTE.map(([n,y],i)=>`<svg width="390" height="455" viewBox="0 ${y} 390 455">${LUG[i][1](.3)}</svg>`).join("")</script>' > "$T/q.html"
"$CH" --no-sandbox --disable-gpu --allow-file-access-from-files --hide-scrollbars --force-device-scale-factor=3 --window-size=2340,455 --virtual-time-budget=4000 --screenshot="$T/q.png" "file://$T/q.html" 2>/dev/null
python3 - "$T" "$SAIDA" <<'PY'
import sys
from PIL import Image
t, saida = sys.argv[1:]
im = Image.open(f'{t}/q.png').convert('RGB')
for i, n in enumerate(('amanhecer', 'mar', 'neve', 'deserto', 'floresta', 'espaco')):
    im.crop((i*1170, 0, (i+1)*1170, 1365)).resize((1080, 1260), Image.LANCZOS).save(f'{saida}/{n}.webp', quality=84, method=6)
PY
rm -r "$T"; ls -l "$SAIDA"
