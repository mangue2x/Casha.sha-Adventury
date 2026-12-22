"""Molde do iPhone: o app já compilado, sem o conteúdo do jogo.

Compilar o app exige um Mac, mas o que muda a cada versão é só o casha.pck, que
o Linux gera. O molde é refeito no Mac apenas quando muda algo que entra nele.

  chave                       identifica o molde deste projeto
  montar APP PCK IPA          põe o jogo e a versão no molde e gera o IPA
"""
import hashlib
import os
import plistlib
import re
import shutil
import sys
import zipfile
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
# Mudam a cada versão e não entram na compilação.
FORA_DA_CHAVE = (
    "application/short_version", "application/version",
    "include_filter", "exclude_filter", "export_filter", "export_path",
)


def secoes(arquivo):
    """{seção: {opção: valor}}; um valor pode ocupar várias linhas."""
    saida, atual, opcao = {}, None, None
    for linha in (RAIZ / arquivo).read_text(encoding="utf-8").splitlines():
        if m := re.fullmatch(r"\[([\w.]+)\]", linha):
            atual, opcao = saida.setdefault(m[1], {}), None
        elif atual is not None and (m := re.match(r"([\w./~]+)=(.*)", linha)):
            opcao = m[1]
            atual[opcao] = m[2]
        elif opcao and linha.strip():
            atual[opcao] += "\n" + linha
    return saida


def preset_ios():
    cfg = secoes("export_presets.cfg")
    for nome, valores in cfg.items():
        if valores.get("platform") == '"iOS"':
            return valores, cfg[nome + ".options"]
    sys.exit("export_presets.cfg não tem um preset de iOS")


def chave():
    preset, opcoes = preset_ios()
    projeto = secoes("project.godot")
    partes = [os.environ["TEMPLATES"]]
    for grupo in (preset, opcoes):
        partes += [f"{k}={v}" for k, v in sorted(grupo.items()) if k not in FORA_DA_CHAVE]
    app = projeto["application"]
    partes += [f"{k}={v}" for k, v in sorted(app.items())
               if k.startswith(("config/name", "config/icon", "boot_splash/"))]
    for nome in ("display", "rendering"):
        partes += [f"{k}={v}" for k, v in sorted(projeto.get(nome, {}).items())]
    h = hashlib.sha256("\n".join(partes).encode())
    # Imagens do ícone e da abertura, extensões nativas e a receita do Mac.
    arquivos = {RAIZ / m for m in re.findall(r'"res://([^"]+\.(?:png|svg))"', "\n".join(partes))}
    arquivos |= {p for p in RAIZ.rglob("*.gdextension") if ".godot" not in p.parts}
    arquivos.add(RAIZ / "tools" / "iphone_molde.sh")
    for arquivo in sorted(arquivos):
        h.update(arquivo.relative_to(RAIZ).as_posix().encode() + b"\0" + arquivo.read_bytes())
    return h.hexdigest()[:16]


def montar(app, pck, ipa):
    app, ipa = Path(app), Path(ipa)
    _, opcoes = preset_ios()
    info = app / "Info.plist"
    dados = plistlib.loads(info.read_bytes())
    dados["CFBundleShortVersionString"] = opcoes["application/short_version"].strip('"')
    dados["CFBundleVersion"] = opcoes["application/version"].strip('"')
    info.write_bytes(plistlib.dumps(dados, fmt=plistlib.FMT_BINARY))
    binario = dados["CFBundleExecutable"]
    if (app / binario).read_bytes()[:4] != b"\xcf\xfa\xed\xfe":
        sys.exit("o molde não tem um executável de iPhone")
    if Path(pck).read_bytes()[:4] != b"GDPC":
        sys.exit("o arquivo do jogo não é um pacote do Godot")
    shutil.copyfile(pck, app / f"{binario}.pck")
    with zipfile.ZipFile(ipa, "w", zipfile.ZIP_DEFLATED) as z:
        for arquivo in sorted(p for p in app.rglob("*") if p.is_file()):
            nome = f"Payload/{app.name}/{arquivo.relative_to(app).as_posix()}"
            item = zipfile.ZipInfo.from_file(arquivo, nome)
            item.create_system = 3
            item.compress_type = zipfile.ZIP_DEFLATED
            modo = 0o755 if arquivo.name == binario else 0o644
            item.external_attr = (0o100000 | modo) << 16
            z.writestr(item, arquivo.read_bytes())
    print(f"{ipa}: versão {dados['CFBundleShortVersionString']}, {ipa.stat().st_size} bytes")


if __name__ == "__main__":
    if sys.argv[1:] == ["chave"]:
        print(chave())
    elif len(sys.argv) == 5 and sys.argv[1] == "montar":
        montar(*sys.argv[2:])
    else:
        sys.exit(__doc__)
