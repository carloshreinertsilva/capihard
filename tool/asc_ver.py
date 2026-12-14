"""Mostra o estado do CapiHard no App Store Connect, sem mudar nada.

    python3 tool/asc_ver.py

Não escreve dados de contato (os registros do Actions são públicos).
"""
from asc_assinatura import BUNDLE, _api


def main():
    app = _api("GET", f"/apps?filter[bundleId]={BUNDLE}")["data"][0]
    a = app["id"]
    print("app", a, app["attributes"]["name"], app["attributes"]["primaryLocale"], app["attributes"].get("contentRightsDeclaration"))
    for i in _api("GET", f"/apps/{a}/appInfos?include=primaryCategory,ageRatingDeclaration")["data"]:
        print("info", i["id"], i["attributes"].get("state"), i["attributes"].get("appStoreAgeRating"),
              i["relationships"].get("primaryCategory", {}).get("data"))
        for loc in _api("GET", f"/appInfos/{i['id']}/appInfoLocalizations")["data"]:
            t = loc["attributes"]
            print("  ", t["locale"], t["name"], "|", t["subtitle"], "|", t["privacyPolicyUrl"])
        idade = _api("GET", f"/appInfos/{i['id']}/ageRatingDeclaration")["data"]
        print("   idade", idade and idade["attributes"])
    for v in _api("GET", f"/apps/{a}/appStoreVersions?include=build")["data"]:
        t = v["attributes"]
        print("versão", v["id"], t["versionString"], t["appStoreState"], t["releaseType"], v["relationships"]["build"].get("data"))
        for loc in _api("GET", f"/appStoreVersions/{v['id']}/appStoreVersionLocalizations")["data"]:
            t = loc["attributes"]
            print("  ", t["locale"], "descrição:", len(t["description"] or ""), "palavras:", t["keywords"], "suporte:", t["supportUrl"])
            for c in _api("GET", f"/appStoreVersionLocalizations/{loc['id']}/appScreenshotSets?include=appScreenshots")["data"]:
                print("     ", c["attributes"]["screenshotDisplayType"], len(c["relationships"]["appScreenshots"].get("data") or []))
        r = _api("GET", f"/appStoreVersions/{v['id']}/appStoreReviewDetail")["data"]
        print("   revisão:", r and {k: bool(x) for k, x in r["attributes"].items()})
    for b in _api("GET", f"/builds?filter[app]={a}&sort=-uploadedDate&limit=5&include=preReleaseVersion")["data"]:
        print("build", b["attributes"]["version"], b["attributes"]["processingState"], b["attributes"]["usesNonExemptEncryption"])
    for c in _api("GET", f"/apps/{a}/inAppPurchasesV2?limit=20")["data"]:
        t = c["attributes"]
        print("compra", c["id"], t["productId"], t["name"], t["inAppPurchaseType"], t["state"], "nota:", bool(t["reviewNote"]))
    from urllib.error import HTTPError  # noqa: F401
    print("preço", [p["id"] for p in _api("GET", f"/apps/{a}/appPriceSchedule?include=manualPrices")["included"]])


if __name__ == "__main__":
    main()
