"""Lê a ficha das lojas (distribution/ficha/<pt|en|es>.txt) e confere os limites."""
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
CAPTURAS = RAIZ / "art" / "loja" / "capturas"

# campo: (rótulo no arquivo, máximo de caracteres na loja)
CAMPOS = {
    "nome": ("Nome", 30),
    "subtitulo": ("Subtítulo", 30),
    "titulo_play": ("Título na Play", 30),
    "curta": ("Descrição curta", 80),
    "palavras": ("Palavras-chave (App Store)", 100),
    "promocional": ("Texto promocional (App Store)", 170),
}


def ler(lingua):
    cabeca, corpo = (
        (RAIZ / "distribution" / "ficha" / f"{lingua}.txt").read_text(encoding="utf-8").split("Descrição completa:", 1)
    )
    valores = dict(linha.split(": ", 1) for linha in cabeca.splitlines() if ": " in linha)
    ficha, erros = {"completa": corpo.strip()}, []
    if len(ficha["completa"]) > 4000:
        erros.append("descrição completa passa de 4000")
    for campo, (rotulo, limite) in CAMPOS.items():
        ficha[campo] = valores.get(rotulo, "").strip()
        if not 0 < len(ficha[campo]) <= limite:
            erros.append(f"{rotulo}: {len(ficha[campo])} caracteres (de 1 a {limite})")
    if erros:
        sys.exit(f"Ficha {lingua} com problemas:\n  " + "\n  ".join(erros))
    return ficha


def capturas(aparelho, lingua):
    fotos = sorted((CAPTURAS / aparelho / lingua).glob("*.jpg"))
    if not 2 <= len(fotos) <= 8:
        sys.exit(f"{aparelho}/{lingua}: {len(fotos)} capturas (de 2 a 8)")
    return fotos


if __name__ == "__main__":
    for lingua in ("pt", "en", "es"):
        f = ler(lingua)
        print(lingua, f["titulo_play"], "|", {a: len(capturas(a, lingua)) for a in ("play", "iphone", "ipad")})
