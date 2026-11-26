#!/usr/bin/env bash
# HG Remoto - aplica a marca HG sobre o codigo-fonte do RustDesk (tag 1.5.3).
# Roda na raiz do repositorio, depois do checkout COM submodulos.
# Idempotente: pode rodar mais de uma vez. FALHA (exit 1) se algum padrao esperado
# nao for encontrado (nada de substituicao silenciosa que nao casou).
#
# Variaveis de ambiente (todas com padrao):
#   HG_RENDEZVOUS_SERVER  host do hbbs (padrao remoto.hgvision.com.br)
#   HG_RS_PUB_KEY         chave PUBLICA do hbbs (id_ed25519.pub)
#   HG_APP_NAME           nome tecnico, so [A-Za-z0-9_-] (padrao HGRemoto)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

HG_APP_NAME="${HG_APP_NAME:-HGRemoto}"
HG_RENDEZVOUS_SERVER="${HG_RENDEZVOUS_SERVER:-remoto.hgvision.com.br}"
HG_RS_PUB_KEY="${HG_RS_PUB_KEY:-xaP6i48XQheQ43e2AR1EO2dUoHx4Un3uNh+0cMk6yMg=}"

# Validacao das entradas (evita injecao em Rust/shell).
[[ "$HG_APP_NAME" =~ ^[A-Za-z0-9_-]+$ ]] || { echo "ERRO: HG_APP_NAME invalido (sem espacos; so letras, numeros, - e _)"; exit 1; }
[[ "$HG_RENDEZVOUS_SERVER" =~ ^[A-Za-z0-9._:-]+$ ]] || { echo "ERRO: HG_RENDEZVOUS_SERVER invalido"; exit 1; }
[[ "$HG_RS_PUB_KEY" =~ ^[A-Za-z0-9+/]{42,44}={0,2}$ ]] || { echo "ERRO: HG_RS_PUB_KEY invalida (base64)"; exit 1; }

export HG_APP_NAME HG_RENDEZVOUS_SERVER HG_RS_PUB_KEY

# rep <arquivo> <antigo> <novo> : troca TODAS as ocorrencias de <antigo> (texto literal).
# Se <antigo> nao existe mas <novo> ja existe -> ja aplicado (ok). Se nenhum existe -> exit 1.
rep() {
  python3 - "$1" "$2" "$3" <<'PY'
import sys
path, old, new = sys.argv[1], sys.argv[2], sys.argv[3]
with open(path, 'rb') as f:
    data = f.read()
o, n = old.encode('utf-8'), new.encode('utf-8')
if o in data:
    data = data.replace(o, n)
    with open(path, 'wb') as f:
        f.write(data)
    print("OK    %s: %r" % (path, old[:60]))
elif n in data:
    print("JA    %s: %r" % (path, new[:60]))
else:
    print("FALHA %s: padrao nao encontrado: %r" % (path, old), file=sys.stderr)
    sys.exit(1)
PY
}

CFG=libs/hbb_common/src/config.rs
[ -f "$CFG" ] || { echo "ERRO: $CFG ausente (submodulos nao foram baixados?)"; exit 1; }

# 1. Nome tecnico, servidor e chave publica
rep "$CFG" 'RwLock::new("RustDesk".to_owned())' "RwLock::new(\"$HG_APP_NAME\".to_owned())"
rep "$CFG" 'RENDEZVOUS_SERVERS: &[&str] = &["rs-ny.rustdesk.com"];' "RENDEZVOUS_SERVERS: &[&str] = &[\"$HG_RENDEZVOUS_SERVER\"];"
rep "$CFG" 'RS_PUB_KEY: &str = "OeVuKk5nlHiXp+APNn0Y3pC1Iwpwn44JGqrQCsWqmBw=";' "RS_PUB_KEY: &str = \"$HG_RS_PUB_KEY\";"

# 2. Textos de versao do Windows (Runner.rc) - mantem o credito ao RustDesk (AGPL)
RC=flutter/windows/runner/Runner.rc
rep "$RC" 'VALUE "CompanyName", "Purslane Tech Pte. Ltd." "\0"' 'VALUE "CompanyName", "HG Vision" "\0"'
rep "$RC" 'VALUE "FileDescription", "RustDesk Remote Desktop" "\0"' 'VALUE "FileDescription", "HG Remoto" "\0"'
rep "$RC" 'VALUE "ProductName", "RustDesk" "\0"' 'VALUE "ProductName", "HG Remoto" "\0"'
rep "$RC" 'Purslane Tech Pte. Ltd. All rights reserved.' 'Purslane Tech Pte. Ltd. (RustDesk, AGPL-3.0). Modifications 2026 HG Vision.'

# 3. Fallback do nome no runner
rep flutter/windows/runner/main.cpp 'std::wstring app_name = L"RustDesk";' "std::wstring app_name = L\"$HG_APP_NAME\";"

# 4. Cargo.toml (descricao + winres)
rep Cargo.toml 'description = "RustDesk Remote Desktop"' 'description = "HG Remoto - Acesso Remoto (fork do RustDesk, AGPL-3.0)"'
rep Cargo.toml 'ProductName = "RustDesk"' 'ProductName = "HG Remoto"'
rep Cargo.toml 'FileDescription = "RustDesk Remote Desktop"' 'FileDescription = "HG Remoto"'
rep Cargo.toml 'Purslane Tech Pte. Ltd. All rights reserved.' 'Purslane Tech Pte. Ltd. (RustDesk, AGPL-3.0). Modifications 2026 HG Vision.'

# 5. Icones do Windows (3 .ico)
B=hg/branding
for f in "$B/icon.ico" "$B/tray-icon.ico"; do [ -s "$f" ] || { echo "ERRO: $f ausente"; exit 1; }; done
for f in res/icon.ico res/tray-icon.ico flutter/windows/runner/resources/app_icon.ico; do
  [ -f "$f" ] || { echo "ERRO: $f nao existe no upstream (estrutura mudou?)"; exit 1; }
done
cp -f "$B/icon.ico" res/icon.ico
cp -f "$B/icon.ico" flutter/windows/runner/resources/app_icon.ico
cp -f "$B/tray-icon.ico" res/tray-icon.ico
cmp -s "$B/icon.ico" res/icon.ico && cmp -s "$B/tray-icon.ico" res/tray-icon.ico && cmp -s "$B/icon.ico" flutter/windows/runner/resources/app_icon.ico \
  || { echo "ERRO: copia dos icones nao confere"; exit 1; }
echo "OK    icones Windows copiados"

# 6. Cores do tema (teal HG) - flutter/lib/common.dart, classe MyTheme
DART=flutter/lib/common.dart
rep "$DART" 'static const Color accent = Color(0xFF0071FF);' 'static const Color accent = Color(0xFF127A6E);'
rep "$DART" 'static const Color accent50 = Color(0x770071FF);' 'static const Color accent50 = Color(0x77127A6E);'
rep "$DART" 'static const Color accent80 = Color(0xAA0071FF);' 'static const Color accent80 = Color(0xAA127A6E);'
rep "$DART" 'static const Color idColor = Color(0xFF00B6F0);' 'static const Color idColor = Color(0xFF0F948A);'
rep "$DART" 'static const Color button = Color(0xFF2C8CFF);' 'static const Color button = Color(0xFF127A6E);'

# 7. Android / macOS: icones ficam preparados em hg/branding (android/, icon.icns),
#    mas NAO sao aplicados nesta fase (so Windows x64).

echo "Branding HG Remoto aplicado: app=$HG_APP_NAME servidor=$HG_RENDEZVOUS_SERVER"
