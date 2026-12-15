"""Grava a ficha da App Store (textos, capturas, classificação, preço, países,
compras e notas da revisão) na versão em preparação. Nada vai para análise:
enviar é decisão do Carlos, no App Store Connect.

    python3 tool/asc_ficha.py            # só confere os arquivos
    python3 tool/asc_ficha.py --gravar

Pode rodar de novo: o que já existe é atualizado. Mesmas variáveis do
asc_assinatura.py; os dados de contato da revisão vêm do CapiBlocks (mesma
conta) e não são escritos nos registros.
"""
import hashlib
import re
import sys
import urllib.request

from asc_assinatura import BUNDLE, _api
from ficha import RAIZ, capturas, ler

IDIOMAS = {"pt-BR": "pt", "en-US": "en", "es-MX": "es"}
SITE = "https://www.chstech.dev.br"
PRIVACIDADE = "https://capihard.vercel.app/privacidade"
TELAS = {"APP_IPHONE_67": "iphone", "APP_IPAD_PRO_3GEN_129": "ipad"}
REFERENCIA = "com.capiblocks.app"

COMPRAS = {
    "capihard_sem_anuncios": {
        "nome": "Sem anúncios",
        "preco": 9.90,
        "textos": {
            "pt-BR": ("Sem anúncios", "Sem anúncio entre fases e 3 ajudas por dia"),
            "en-US": ("No Ads", "No ads between levels, 3 free helps a day"),
            "es-MX": ("Sin anuncios", "Sin pausas con anuncios y 3 ayudas al día"),
        },
    },
    "capihard_pro": {
        "nome": "Capi Pro",
        "preco": 19.90,
        "textos": {
            "pt-BR": ("Capi Pro", "Sem anúncios, ajudas à vontade e 2 visuais"),
            "en-US": ("Capi Pro", "No ads, unlimited help and 2 extra looks"),
            "es-MX": ("Capi Pro", "Sin anuncios, ayudas sin límite y 2 aspectos"),
        },
    },
}

NOTA_COMPRA = (
    "Main menu > Store (tap Skip on the introduction first). Both one-time purchases are listed on that screen, "
    "with Restore purchases right below the title. Restore is also in Settings."
)
NOTAS = """Thank you for reviewing CapiHard. No account, login or setup is needed.

VIDEO
The attached video was recorded on a physical iPhone: gameplay, the optional help, buying Capi Pro and restoring purchases (sandbox).

HOW TO REACH EVERYTHING (the app follows the device language; change it in Settings > Language)
1. First launch opens a 4-card introduction. Tap "Skip" (top right). The main menu opens.
2. Tap "Play". Touch anywhere, tilt your finger, and Capi walks that way. Avoid the spikes, reach the water at the top. Dying is part of the game: Capi comes right back.
3. "Worlds" lists the 10 worlds; "Looks" has Capi's outfits.

IN-APP PURCHASES (two, one-time, non-consumable)
Main menu > "Store". Both are on that screen from the first launch, on iPhone and iPad:
- "No Ads": no ads between levels and 3 free helps a day.
- "Capi Pro": no ads, unlimited help, and the Night and Golden looks.
If the App Store doesn't answer, the items stay listed and "Try again" asks for them again.

RESTORE PURCHASES
"Restore purchases" is right under the Store title and also in Settings > Purchases. It calls StoreKit AppStore.sync() (the system may ask to sign in) and shows the result in a window on top. Nothing is restored automatically at launch.

ADS (Google AdMob)
Never during play. A break ad may show after every 3 cleared levels, only after the first 5 levels and 10 minutes. Rewarded ads are optional: after 8 deaths on a level the "Help" button appears. While the app is not published AdMob may have no ad to show; then the help is given for free (3 a day). Inappropriate ads can be reported in Settings > Report an ad. Ads are non-personalized on iOS and the app does not track users, so there is no App Tracking Transparency prompt.

ORIGINAL GAME
CapiHard was designed and written from scratch by our small studio (CHS TECH). It is not a template, a reskin or purchased source code. Capi is our own character. The 200 levels come from our own level generator, and every one was beaten by our own solver before shipping; its recorded path is what the player sees as the "ghost Capi" help. Each world has its own hazard and a boss level; in the Gator world, one chases the player. Our other games are a block puzzle, a logic puzzle and a one-touch cave flyer, each with its own gameplay and code.

PURPOSE AND AUDIENCE
A short-session skill game for teens and adults (13+): read the rhythm, find the gap, go.

EXTERNAL SERVICES
Google AdMob (ads) and Firebase Analytics (usage statistics, can be turned off in Settings). No authentication, payment processor or AI service at runtime. Progress stays on the device.

REGIONS
The app works the same in every region, in English, Portuguese and Spanish. It is not in a regulated industry.
"""

# Países onde o jogo não sai: a China exige uma licença própria para jogos.
FORA = ["CHN"]

IDADE = {
    # 13+, como na Play e como o teto dos anúncios (a regra 2.5.18 pede
    # anúncios adequados à idade do app).
    "ageRatingOverrideV2": "THIRTEEN_PLUS",
    "advertising": True,
    "gambling": False,
    "lootBox": False,
    "healthOrWellnessTopics": False,
    "messagingAndChat": False,
    "parentalControls": False,
    "ageAssurance": False,
    "socialMedia": False,
    "socialMediaAgeRestricted": False,
    "unrestrictedWebAccess": False,
    "userGeneratedContent": False,
    "alcoholTobaccoOrDrugUseOrReferences": "NONE",
    "contests": "NONE",
    "gamblingSimulated": "NONE",
    "gunsOrOtherWeapons": "NONE",
    "medicalOrTreatmentInformation": "NONE",
    "profanityOrCrudeHumor": "NONE",
    "sexualContentGraphicAndNudity": "NONE",
    "sexualContentOrNudity": "NONE",
    "horrorOrFearThemes": "NONE",
    "matureOrSuggestiveThemes": "NONE",
    # A capivara "morre" nos espinhos e volta na hora, sem sangue.
    "violenceCartoonOrFantasy": "INFREQUENT_OR_MILD",
    "violenceRealistic": "NONE",
    "violenceRealisticProlongedGraphicOrSadistic": "NONE",
}


def ref(tipo, id_):
    return {"data": {"type": tipo, "id": id_}}


def criar(tipo, atributos, relacoes, caminho=None, incluidos=None):
    corpo = {"data": {"type": tipo, "attributes": atributos, "relationships": relacoes}}
    if not atributos:
        del corpo["data"]["attributes"]
    if incluidos:
        corpo["included"] = incluidos
    return _api("POST", caminho or f"/{tipo}", corpo)["data"]


def mudar(tipo, id_, atributos=None, relacoes=None, v2=False):
    dados = {"type": tipo, "id": id_}
    if atributos:
        dados["attributes"] = atributos
    if relacoes:
        dados["relationships"] = relacoes
    return _api("PATCH", f"{'/v2' if v2 else ''}/{tipo}/{id_}", {"data": dados})


def por_idioma(caminho):
    return {x["attributes"]["locale"]: x["id"] for x in _api("GET", caminho)["data"]}


def enviar_arquivo(tipo, arquivo, relacoes):
    dados = arquivo.read_bytes()
    r = criar(tipo, {"fileName": arquivo.name, "fileSize": len(dados)}, relacoes)
    for op in r["attributes"]["uploadOperations"]:
        pedaco = dados[op["offset"] : op["offset"] + op["length"]]
        cabecalhos = {h["name"]: h["value"] for h in op["requestHeaders"]}
        req = urllib.request.Request(op["url"], method=op["method"], data=pedaco, headers=cabecalhos)
        urllib.request.urlopen(req, timeout=180).read()
    mudar(tipo, r["id"], {"uploaded": True, "sourceFileChecksum": hashlib.md5(dados).hexdigest()})


def informacoes(app):
    info = next(
        i for i in _api("GET", f"/apps/{app}/appInfos")["data"] if i["attributes"]["state"] == "PREPARE_FOR_SUBMISSION"
    )["id"]
    tem = por_idioma(f"/appInfos/{info}/appInfoLocalizations")
    for idioma, lingua in IDIOMAS.items():
        f = ler(lingua)
        a = {"name": f["nome"], "subtitle": f["subtitulo"], "privacyPolicyUrl": PRIVACIDADE}
        if idioma in tem:
            mudar("appInfoLocalizations", tem[idioma], a)
        else:
            criar("appInfoLocalizations", {"locale": idioma, **a}, {"appInfo": ref("appInfos", info)})
    mudar(
        "appInfos",
        info,
        relacoes={
            "primaryCategory": ref("appCategories", "GAMES"),
            "primarySubcategoryOne": ref("appCategories", "GAMES_ACTION"),
            "primarySubcategoryTwo": ref("appCategories", "GAMES_CASUAL"),
        },
    )
    idade = _api("GET", f"/appInfos/{info}/ageRatingDeclaration")["data"]["id"]
    mudar("ageRatingDeclarations", idade, IDADE)
    mudar("apps", app, {"contentRightsDeclaration": "USES_THIRD_PARTY_CONTENT"})
    print("informações, categoria e classificação: ok")


def versao(app):
    numero = re.search(r"^version: ([\d.]+)", (RAIZ / "pubspec.yaml").read_text(encoding="utf-8"), re.M)[1]
    v = next(
        x
        for x in _api("GET", f"/apps/{app}/appStoreVersions")["data"]
        if x["attributes"]["appStoreState"] in ("PREPARE_FOR_SUBMISSION", "REJECTED", "METADATA_REJECTED", "DEVELOPER_REJECTED")
    )["id"]
    # MANUAL: mesmo aprovada, só sai quando o Carlos mandar.
    mudar(
        "appStoreVersions",
        v,
        {"versionString": numero, "releaseType": "MANUAL", "copyright": "2026 CHS CONSULTORIA LTDA"},
    )
    tem = por_idioma(f"/appStoreVersions/{v}/appStoreVersionLocalizations")
    for idioma, lingua in IDIOMAS.items():
        f = ler(lingua)
        a = {
            "description": f["completa"],
            "keywords": f["palavras"],
            "promotionalText": f["promocional"],
            "supportUrl": SITE,
            "marketingUrl": SITE,
        }
        if idioma in tem:
            mudar("appStoreVersionLocalizations", tem[idioma], a)
        else:
            rel = {"appStoreVersion": ref("appStoreVersions", v)}
            tem[idioma] = criar("appStoreVersionLocalizations", {"locale": idioma, **a}, rel)["id"]
        conjuntos = {
            c["attributes"]["screenshotDisplayType"]: c["id"]
            for c in _api("GET", f"/appStoreVersionLocalizations/{tem[idioma]}/appScreenshotSets")["data"]
        }
        for tela, aparelho in TELAS.items():
            c = conjuntos.get(tela)
            if c is None:
                rel = {"appStoreVersionLocalization": ref("appStoreVersionLocalizations", tem[idioma])}
                c = criar("appScreenshotSets", {"screenshotDisplayType": tela}, rel)["id"]
            fotos = capturas(aparelho, lingua)
            velhas = _api("GET", f"/appScreenshotSets/{c}/appScreenshots")["data"]
            somas = [hashlib.md5(f.read_bytes()).hexdigest() for f in fotos]
            if [x["attributes"]["sourceFileChecksum"] for x in velhas] == somas:
                continue  # já são estas
            for velha in velhas:
                _api("DELETE", f"/appScreenshots/{velha['id']}")
            for foto in fotos:
                enviar_arquivo("appScreenshots", foto, {"appScreenshotSet": ref("appScreenshotSets", c)})
        print(f"{idioma}: textos e capturas ok")

    build = _api("GET", f"/builds?filter[app]={app}&filter[preReleaseVersion.version]={numero}"
                 "&filter[processingState]=VALID&sort=-uploadedDate&limit=1")["data"]
    if build:
        _api("PATCH", f"/appStoreVersions/{v}/relationships/build", ref("builds", build[0]["id"]))
        print(f"build {build[0]['attributes']['version']} ligado à versão {numero}")
    else:
        print(f"AVISO: ainda não há build da {numero}; rode de novo depois do envio ao TestFlight")
    return v


def revisao(v):
    outro = _api("GET", f"/apps?filter[bundleId]={REFERENCIA}")["data"][0]["id"]
    contato = {}
    for ov in _api("GET", f"/apps/{outro}/appStoreVersions")["data"]:
        r = _api("GET", f"/appStoreVersions/{ov['id']}/appStoreReviewDetail", falhar=False)
        if r and r["data"] and r["data"]["attributes"]["contactPhone"]:
            contato = {k: x for k, x in r["data"]["attributes"].items() if k.startswith("contact")}
            break
    a = {**contato, "demoAccountRequired": False, "notes": NOTAS}
    atual = _api("GET", f"/appStoreVersions/{v}/appStoreReviewDetail")["data"]
    if atual:
        mudar("appStoreReviewDetails", atual["id"], a)
    else:
        criar("appStoreReviewDetails", a, {"appStoreVersion": ref("appStoreVersions", v)})
    print("notas da revisão: ok; contato:", "ok" if contato else "FALTA")


def preco_e_paises(app):
    territorios = [t["id"] for t in _api("GET", "/territories?limit=200")["data"]]
    precos = _api("GET", f"/appPriceSchedules/{app}/manualPrices", falhar=False)
    if not (precos and precos["data"]):
        pontos = _api("GET", f"/apps/{app}/appPricePoints?filter[territory]=BRA&limit=200")["data"]
        gratis = next(p for p in pontos if float(p["attributes"]["customerPrice"]) == 0)["id"]
        criar(
            "appPriceSchedules",
            None,
            {
                "app": ref("apps", app),
                "baseTerritory": ref("territories", "BRA"),
                "manualPrices": {"data": [{"type": "appPrices", "id": "${p}"}]},
            },
            incluidos=[
                {
                    "type": "appPrices",
                    "id": "${p}",
                    "attributes": {"startDate": None},
                    "relationships": {"appPricePoint": ref("appPricePoints", gratis)},
                }
            ],
        )
    if not _api("GET", f"/apps/{app}/appAvailabilityV2", falhar=False):
        criar(
            "appAvailabilities",
            {"availableInNewTerritories": True},
            {
                "app": ref("apps", app),
                "territoryAvailabilities": {
                    "data": [{"type": "territoryAvailabilities", "id": "${%s}" % t} for t in territorios]
                },
            },
            caminho="/v2/appAvailabilities",
            incluidos=[
                {
                    "type": "territoryAvailabilities",
                    "id": "${%s}" % t,
                    "attributes": {"available": True},
                    "relationships": {"territory": ref("territories", t)},
                }
                for t in territorios
            ],
        )
    for t in _api("GET", f"/v2/appAvailabilities/{app}/territoryAvailabilities?include=territory&limit=200")["data"]:
        if t["relationships"]["territory"]["data"]["id"] in FORA and t["attributes"]["available"]:
            mudar("territoryAvailabilities", t["id"], {"available": False})
    print("preço (grátis) e países (fora:", ", ".join(FORA) + "): ok")
    return territorios


def compras(app, territorios):
    tem = {c["attributes"]["productId"]: c for c in _api("GET", f"/apps/{app}/inAppPurchasesV2?limit=50")["data"]}
    for produto, c in COMPRAS.items():
        if produto in tem:
            i = tem[produto]["id"]
        else:
            i = criar(
                "inAppPurchases",
                {
                    "name": c["nome"],
                    "productId": produto,
                    "inAppPurchaseType": "NON_CONSUMABLE",
                    "reviewNote": NOTA_COMPRA,
                },
                {"app": ref("apps", app)},
                caminho="/v2/inAppPurchases",
            )["id"]
        mudar("inAppPurchases", i, {"reviewNote": NOTA_COMPRA}, v2=True)
        dono = {"inAppPurchaseV2": ref("inAppPurchases", i)}
        ja = por_idioma(f"/v2/inAppPurchases/{i}/inAppPurchaseLocalizations")
        for idioma, (nome, descricao) in c["textos"].items():
            if idioma in ja:
                mudar("inAppPurchaseLocalizations", ja[idioma], {"name": nome, "description": descricao})
            else:
                criar("inAppPurchaseLocalizations", {"locale": idioma, "name": nome, "description": descricao}, dono)
        if not _api("GET", f"/v2/inAppPurchases/{i}/inAppPurchaseAvailability", falhar=False):
            criar(
                "inAppPurchaseAvailabilities",
                {"availableInNewTerritories": True},
                {
                    "inAppPurchase": ref("inAppPurchases", i),
                    "availableTerritories": {"data": [{"type": "territories", "id": t} for t in territorios]},
                },
            )
        agenda = _api("GET", f"/v2/inAppPurchases/{i}/iapPriceSchedule", falhar=False)
        precos = agenda and _api("GET", f"/inAppPurchasePriceSchedules/{i}/manualPrices", falhar=False)
        if not (precos and precos["data"]):
            pontos = _api("GET", f"/v2/inAppPurchases/{i}/pricePoints?filter[territory]=BRA&limit=8000")["data"]
            ponto = next((p["id"] for p in pontos if abs(float(p["attributes"]["customerPrice"]) - c["preco"]) < 0.001), None)
            if ponto is None:
                sys.exit(f"{produto}: a Apple não tem o preço R$ {c['preco']:.2f}")
            criar(
                "inAppPurchasePriceSchedules",
                None,
                {
                    "inAppPurchase": ref("inAppPurchases", i),
                    "baseTerritory": ref("territories", "BRA"),
                    "manualPrices": {"data": [{"type": "inAppPurchasePrices", "id": "${p}"}]},
                },
                incluidos=[
                    {
                        "type": "inAppPurchasePrices",
                        "id": "${p}",
                        "attributes": {"startDate": None},
                        "relationships": {
                            "inAppPurchasePricePoint": ref("inAppPurchasePricePoints", ponto),
                            "inAppPurchaseV2": ref("inAppPurchases", i),
                        },
                    }
                ],
            )
        foto = _api("GET", f"/v2/inAppPurchases/{i}/appStoreReviewScreenshot", falhar=False)
        if not (foto and foto["data"]):
            enviar_arquivo("inAppPurchaseAppStoreReviewScreenshots", RAIZ / "art" / "loja" / "compras.png", dono)
        print(f"compra {produto}: ok")


def main():
    if len(NOTAS) > 4000:
        sys.exit(f"notas da revisão com {len(NOTAS)} caracteres (o limite é 4.000)")
    for lingua in IDIOMAS.values():
        ler(lingua)
        for aparelho in TELAS.values():
            capturas(aparelho, lingua)
    for produto, c in COMPRAS.items():
        for idioma, (nome, descricao) in c["textos"].items():
            if len(nome) > 30 or len(descricao) > 45:
                sys.exit(f"{produto} {idioma}: nome ou descrição comprida demais")
    if "--gravar" not in sys.argv:
        print("Tudo certo (nada gravado; use --gravar).")
        return
    app = _api("GET", f"/apps?filter[bundleId]={BUNDLE}")["data"][0]["id"]
    informacoes(app)
    revisao(versao(app))
    compras(app, preco_e_paises(app))
    print("Ficha gravada como rascunho. Nada foi enviado para análise.")


if __name__ == "__main__":
    main()
