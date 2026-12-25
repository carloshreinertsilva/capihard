"""Signing for the TestFlight workflow (.github/workflows/testflight.yml).

    python3 tool/capibattle/asc_assinatura.py criar <pasta>
    python3 tool/capibattle/asc_assinatura.py revogar <pasta>
    python3 tool/capibattle/asc_assinatura.py registrar

`criar` makes a fresh key and, through the App Store Connect API, an Apple
Distribution certificate and an App Store profile named "CapiBattle CI" for
com.capibattle.app (the workflow signs the Unity-iPhone target with
them), after turning on the App ID capabilities the app needs
(CAPACIDADES). It writes key.pem, cert.der, perfil.mobileprovision and ids.txt to
<pasta>. `revogar` revokes that certificate and deletes the profile once the
build is uploaded: no private key outlives the run, and builds already sent
are not affected (Apple re-signs them).

Needs ASC_KEY_ID, ASC_ISSUER_ID and ASC_KEY_PATH (the .p8 file), and the
PyJWT and cryptography packages.
"""
import base64
import json
import os
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

import jwt

API = "https://api.appstoreconnect.apple.com/v1"
BUNDLE = "com.capibattle.app"
PERFIL = "CapiBattle CI"


def _token():
    with open(os.environ["ASC_KEY_PATH"]) as f:
        chave = f.read()
    agora = int(time.time())
    return jwt.encode(
        {"iss": os.environ["ASC_ISSUER_ID"], "iat": agora, "exp": agora + 900, "aud": "appstoreconnect-v1"},
        chave,
        algorithm="ES256",
        headers={"kid": os.environ["ASC_KEY_ID"], "typ": "JWT"},
    )


def _api(metodo, caminho, corpo=None, falhar=True):
    """Chama a API. Caminho com /v2/ usa a versão 2; falhar=False devolve
    None num erro, em vez de parar."""
    base = API[: -len("/v1")] if caminho.startswith("/v2/") else API
    for tentativa in range(4):
        req = urllib.request.Request(
            base + caminho,
            method=metodo,
            data=json.dumps(corpo).encode() if corpo is not None else None,
            headers={"Authorization": "Bearer " + _token(), "Content-Type": "application/json"},
        )
        try:
            with urllib.request.urlopen(req) as r:
                texto = r.read()
            break
        except urllib.error.HTTPError as e:
            # A Apple às vezes responde 401 ou 5xx sem motivo: tenta de novo.
            # POST não se repete em 5xx, para não criar duas vezes.
            if tentativa < 3 and (e.code in (401, 429) or (e.code >= 500 and metodo != "POST")):
                time.sleep(3 * (tentativa + 1))
                continue
            if not falhar:
                return None
            sys.exit(f"App Store Connect: {metodo} {caminho}: {e.code} {e.read().decode()}")
    return json.loads(texto) if texto else None


def _apagar_perfis():
    for p in _api("GET", f"/profiles?filter[name]={urllib.parse.quote(PERFIL)}&limit=200")["data"]:
        _api("DELETE", f"/profiles/{p['id']}")


# Capabilities beyond the defaults the profile must carry. CapiBattle has no
# entitlements file: in-app purchase comes with every App ID.
CAPACIDADES = []


def _capacidades(bundle_id):
    tem = {
        c["attributes"]["capabilityType"]
        for c in _api("GET", f"/bundleIds/{bundle_id}/bundleIdCapabilities")["data"]
    }
    for tipo in CAPACIDADES:
        if tipo in tem:
            continue
        _api(
            "POST",
            "/bundleIdCapabilities",
            {
                "data": {
                    "type": "bundleIdCapabilities",
                    "attributes": {"capabilityType": tipo},
                    "relationships": {"bundleId": {"data": {"type": "bundleIds", "id": bundle_id}}},
                }
            },
        )
        print(f"capacidade {tipo} ligada no App ID")


def criar(pasta):
    os.makedirs(pasta, exist_ok=True)
    chave = os.path.join(pasta, "key.pem")
    csr = os.path.join(pasta, "pedido.csr")
    subprocess.run(["openssl", "genrsa", "-out", chave, "2048"], check=True, capture_output=True)
    subprocess.run(
        ["openssl", "req", "-new", "-key", chave, "-out", csr, "-subj", "/CN=CapiBattle CI/O=CHS/C=BR"],
        check=True,
        capture_output=True,
    )
    with open(csr) as f:
        pedido = f.read()
    cert = _api(
        "POST",
        "/certificates",
        {"data": {"type": "certificates", "attributes": {"certificateType": "DISTRIBUTION", "csrContent": pedido}}},
    )["data"]
    with open(os.path.join(pasta, "cert.der"), "wb") as f:
        f.write(base64.b64decode(cert["attributes"]["certificateContent"]))

    bundles = _api("GET", f"/bundleIds?filter[identifier]={BUNDLE}")["data"]
    bundle = next((b for b in bundles if b["attributes"]["identifier"] == BUNDLE), None)
    if bundle is None:
        # First run: register the App ID (the App Store Connect "new app"
        # form only lists identifiers that are already registered).
        bundle = _api(
            "POST",
            "/bundleIds",
            {"data": {"type": "bundleIds", "attributes": {"identifier": BUNDLE, "name": "CapiBattle", "platform": "IOS"}}},
        )["data"]
        print(f"App ID {BUNDLE} registrado")
    _capacidades(bundle["id"])
    _apagar_perfis()
    perfil = _api(
        "POST",
        "/profiles",
        {
            "data": {
                "type": "profiles",
                "attributes": {"name": PERFIL, "profileType": "IOS_APP_STORE"},
                "relationships": {
                    "bundleId": {"data": {"type": "bundleIds", "id": bundle["id"]}},
                    "certificates": {"data": [{"type": "certificates", "id": cert["id"]}]},
                },
            }
        },
    )["data"]
    with open(os.path.join(pasta, "perfil.mobileprovision"), "wb") as f:
        f.write(base64.b64decode(perfil["attributes"]["profileContent"]))
    with open(os.path.join(pasta, "ids.txt"), "w") as f:
        f.write(cert["id"])
    os.remove(csr)
    print("certificado e perfil criados")


def revogar(pasta):
    ids = os.path.join(pasta, "ids.txt")
    if os.path.exists(ids):
        with open(ids) as f:
            _api("DELETE", f"/certificates/{f.read().strip()}")
        print("certificado revogado")
    _apagar_perfis()


def registrar(_=None):
    """Registra o App ID, se faltar, e diz se o app já existe no App Store Connect (só o site cria o app)."""
    achados = _api("GET", f"/bundleIds?filter[identifier]={BUNDLE}")["data"]
    if any(b["attributes"]["identifier"] == BUNDLE for b in achados):
        print(f"App ID {BUNDLE} já registrado")
    else:
        _api(
            "POST",
            "/bundleIds",
            {"data": {"type": "bundleIds", "attributes": {"identifier": BUNDLE, "name": "CapiBattle", "platform": "IOS"}}},
        )
        print(f"App ID {BUNDLE} registrado agora")
    apps = _api("GET", f"/apps?filter[bundleId]={BUNDLE}")["data"]
    print("APP EXISTE: " + apps[0]["attributes"]["name"] if apps else "APP AINDA NAO CRIADO no App Store Connect")


if __name__ == "__main__":
    {"criar": criar, "revogar": revogar, "registrar": registrar}[sys.argv[1]](*sys.argv[2:])
