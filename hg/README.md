# HG Remoto

Cliente de acesso remoto da HG Vision. **Fork modificado do [RustDesk](https://github.com/rustdesk/rustdesk)**
(tag `1.5.3`), licenciado sob a **GNU AGPL-3.0** (ver `LICENCE` na raiz).

- Sem afiliacao: este projeto NAO e afiliado, patrocinado nem endossado pela Purslane Tech / RustDesk.
  "RustDesk" e marca de seus titulares; aparece aqui apenas como atribuicao factual da origem do codigo.
- Copyright original: (c) Purslane Tech Pte. Ltd. e colaboradores do RustDesk. Modificacoes (c) 2026 HG Vision.
- Como o codigo e distribuido em binario, o codigo-fonte correspondente a cada versao e este repositorio
  (ramo `hg-remoto`): inclui o script de marca e o workflow de build usados.

## O que mudou em relacao ao upstream

Tudo e aplicado por `hg/apply-branding.sh` (idempotente; falha se algum padrao esperado nao casar):

- nome tecnico `HGRemoto` (`APP_NAME`; sem espaco, o instalador so aceita letras, numeros, `-` e `_`);
  nome visivel "HG Remoto", empresa "HG Vision" (recursos de versao do Windows);
- servidor de rendezvous e chave PUBLICA embutidos (parametros; a chave privada nunca entra no repositorio);
- icones do Windows (`hg/branding/`), cores do tema (teal HG);
- como `APP_NAME` deixa de ser "RustDesk", o cliente se comporta como "custom client" e nao consulta
  `api.rustdesk.com` para atualizacoes.

Icones de Android (`hg/branding/android`) e macOS (`hg/branding/icon.icns`) ficam preparados, mas ainda nao sao aplicados.

## Como compilar (Windows x64)

Pelo GitHub Actions: aba Actions -> "HG Remoto - Windows x64" -> Run workflow (ramo `hg-remoto`), com:

- `rendezvous_server`: host do hbbs (padrao `remoto.hgvision.com.br`);
- `rs_pub_key`: conteudo de `id_ed25519.pub` do hbbs.

Ou via CLI: `gh workflow run hg-windows.yml --ref hg-remoto -f rendezvous_server=HOST -f rs_pub_key=CHAVE`.

O artifact `HGRemoto-windows-x86_64-unsigned` contem o instalador auto-extraivel
(`HGRemoto-1.5.3-x86_64.exe`), **sem assinatura de codigo** (o SmartScreen/antivirus podem alertar).
Tempo tipico: ~1 h na primeira execucao.

Localmente (precisa de Windows, MSVC, Rust 1.75, Flutter 3.24.5 com o engine do RustDesk, vcpkg): rode
`HG_RENDEZVOUS_SERVER=... HG_RS_PUB_KEY=... bash hg/apply-branding.sh` e siga os passos de `.github/workflows/hg-windows.yml`.

Os workflows herdados do upstream com gatilho automatico (nightly/cron, push, PR) foram removidos neste ramo.
