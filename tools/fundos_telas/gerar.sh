#!/bin/bash
# Gera app/assets/telas/*.webp a partir de telas.js (as 7 cenas do dono; o app usa 3).
# Cena nova: função em TELAS (telas.js), desenhada em 390x844; abaixo de y=776 fica a barra do app.
cd "$(dirname "$0")"; T=$(mktemp -d); cp telas.js "$T"; SAIDA="$PWD/../../app/assets/telas"
CH=$(ls /root/.cache/ms-playwright/chromium_headless_shell-*/chrome-headless-shell-linux64/chrome-headless-shell | tail -1)
for m in NOITE DIA; do
  echo '<!DOCTYPE html><meta charset=utf-8><style>*{margin:0}body{display:flex;width:2730px}svg{display:block;flex:none}</style><body><script src="telas.js"></script><script>N='$m';document.body.innerHTML=TELAS.map(c=>`<svg width="390" height="844" viewBox="0 0 390 844">${c[1]()}</svg>`).join("")</script>' > "$T/q.html"
  "$CH" --no-sandbox --disable-gpu --allow-file-access-from-files --hide-scrollbars --force-device-scale-factor=3 --window-size=2730,844 --virtual-time-budget=4000 --screenshot="$T/$m.png" "file://$T/q.html" 2>/dev/null
done
python3 - "$T" "$SAIDA" <<'PY'
import sys
from PIL import Image
t, saida = sys.argv[1:]
for m in ('NOITE', 'DIA'):
    im = Image.open(f'{t}/{m}.png').convert('RGB')
    for nome, i in (('treinos', 3), ('checkin', 4), ('progressao', 6)):  # estrada, farol, escadaria
        im.crop((i*1170, 0, (i+1)*1170, 2328)).resize((1080, 2149), Image.LANCZOS).save(f'{saida}/{nome}_{m.lower()}.webp', quality=86, method=6)
PY
rm -r "$T"; ls -l "$SAIDA"
