"""Grava a ficha da Google Play (textos, ícone, banner e capturas), sem mandar
para análise.

Enquanto o app não tiver mudanças recusadas ou pendentes, a Play recusa esse
modo ("Changes are sent for review automatically") e o script para sem gravar
nada: aí a ficha é preenchida e salva à mão no Play Console (14/12/2026).

    python3 tool/play_ficha.py            # só confere os arquivos
    python3 tool/play_ficha.py --gravar   # grava no Play Console

Textos em distribution/ficha/, imagens em art/loja/. Usa a conta de serviço em
PLAY_SERVICE_ACCOUNT_JSON; precisa dos pacotes google-auth e requests.
"""
import json
import os
import sys

from ficha import RAIZ, capturas, ler

PACOTE = "com.capihard.app"
API = f"https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{PACOTE}"
UPLOAD = f"https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications/{PACOTE}"
LOJA = RAIZ / "art" / "loja"
IDIOMAS = {"pt-BR": "pt", "en-US": "en", "es-419": "es"}


def _sessao():
    import requests
    from google.auth.transport.requests import Request
    from google.oauth2 import service_account

    info = json.loads(os.environ["PLAY_SERVICE_ACCOUNT_JSON"])
    cred = service_account.Credentials.from_service_account_info(
        info, scopes=["https://www.googleapis.com/auth/androidpublisher"]
    )
    cred.refresh(Request())
    s = requests.Session()
    s.headers["Authorization"] = f"Bearer {cred.token}"
    return s


def _ok(r, o_que):
    if r.status_code >= 300:
        sys.exit(f"{o_que}: {r.status_code} {r.text}")
    return r.json() if r.text else {}


def _imagem(s, edit, idioma, tipo, arquivo):
    mime = "image/png" if arquivo.suffix == ".png" else "image/jpeg"
    _ok(
        s.post(
            f"{UPLOAD}/edits/{edit}/listings/{idioma}/{tipo}",
            params={"uploadType": "media"},
            data=arquivo.read_bytes(),
            headers={"Content-Type": mime},
            timeout=120,
        ),
        f"{idioma}: enviar {arquivo.name}",
    )


def main():
    fichas = {i: (ler(p), capturas("play", p), LOJA / f"banner_{p}.png") for i, p in IDIOMAS.items()}
    for idioma, (t, fotos, _) in fichas.items():
        print(f"{idioma}: {t['titulo_play']!r}, {len(fotos)} capturas")
    if "--gravar" not in sys.argv:
        print("Tudo certo (nada gravado; use --gravar).")
        return
    s = _sessao()
    edit = _ok(s.post(f"{API}/edits", timeout=60), "abrir edição")["id"]
    try:
        detalhes = {
            "defaultLanguage": "pt-BR",
            "contactEmail": "contato@chstech.dev.br",
            "contactWebsite": "https://www.chstech.dev.br",
        }
        _ok(s.patch(f"{API}/edits/{edit}/details", json=detalhes, timeout=60), "contato")
        for idioma, (t, fotos, banner) in fichas.items():
            textos = {
                "language": idioma,
                "title": t["titulo_play"],
                "shortDescription": t["curta"],
                "fullDescription": t["completa"],
            }
            _ok(s.put(f"{API}/edits/{edit}/listings/{idioma}", json=textos, timeout=60), f"{idioma}: textos")
            imagens = {
                "phoneScreenshots": fotos,
                "sevenInchScreenshots": fotos,
                "tenInchScreenshots": fotos,
                "featureGraphic": [banner],
                "icon": [LOJA / "icone_512.png"],
            }
            for tipo, arquivos in imagens.items():
                _ok(s.delete(f"{API}/edits/{edit}/listings/{idioma}/{tipo}", timeout=60), f"{idioma}: {tipo}")
                for a in arquivos:
                    _imagem(s, edit, idioma, tipo, a)
            print(f"{idioma}: pronto")
        # Só grava se der para NÃO mandar para análise: enviar é decisão do
        # Carlos, pelo Play Console.
        _ok(
            s.post(f"{API}/edits/{edit}:commit", params={"changesNotSentForReview": "true"}, timeout=60),
            "gravar sem enviar para análise",
        )
        edit = None
        print("Ficha gravada como rascunho. Nada foi enviado para análise.")
    finally:
        if edit:
            s.delete(f"{API}/edits/{edit}", timeout=60)


if __name__ == "__main__":
    main()
