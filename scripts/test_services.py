"""Uji HTTP layanan aktual GeoServer lokal (Python standard library).
Jalankan: python scripts/test_services.py [--url http://localhost:8080/geoserver]
"""
import argparse
import json
import urllib.parse
import urllib.request
from xml.etree import ElementTree
from pathlib import Path

def fetch(base, endpoint, params):
    url = base.rstrip("/") + "/iig/" + endpoint + "?" + urllib.parse.urlencode(params)
    with urllib.request.urlopen(url, timeout=90) as r:
        return r.status, r.read()

def main():
    p = argparse.ArgumentParser()
    p.add_argument("--url", default="http://localhost:8080/geoserver")
    a = p.parse_args()
    checks = []
    tests = [
        ("WMS GetCapabilities","wms",dict(service="WMS",version="1.3.0",request="GetCapabilities")),
        ("WFS GetCapabilities","ows",dict(service="WFS",version="2.0.0",request="GetCapabilities")),
        ("WFS GetFeature","ows",dict(service="WFS",version="2.0.0",request="GetFeature",typeNames="iig:batas_kecamatan",outputFormat="application/json",srsName="EPSG:4326")),
        ("WMS GetMap","wms",dict(service="WMS",version="1.1.1",request="GetMap",layers="iig:zona_per_jenis",styles="",srs="EPSG:4326",bbox="112.287,-8.466,112.951,-7.759",width=800,height=800,format="image/png",transparent="true",viewparams="jenis:Banjir")),
        ("WMS GetLegendGraphic","wms",dict(service="WMS",version="1.1.1",request="GetLegendGraphic",layer="iig:zona_bahaya",rule="Banjir - Sedang",format="image/png")),
    ]
    out = Path("geoserver")
    for name, ep, params in tests:
        try:
            status, body = fetch(a.url,ep,params)
            detail = ""
            if "Capabilities" in name:
                root = ElementTree.fromstring(body)
                ok = "Capabilities" in root.tag
            elif "GetFeature" in name:
                f = json.loads(body)
                n = len(f.get("features",[]))
                ok = f.get("type")=="FeatureCollection" and n==33
                detail=f"{n} fitur (target 33)"
            else:
                ok=body.startswith(b"\x89PNG\r\n\x1a\n")
                if ok and "GetMap" in name:
                    (out/"wms_preview_malang.png").write_bytes(body)
            checks.append(dict(test=name,http=status,ok=bool(ok),detail=detail))
        except Exception as e:
            checks.append(dict(test=name,ok=False,detail=str(e)))
    (out/"ogc_verification.json").write_text(json.dumps(checks,ensure_ascii=False,indent=2),encoding="utf-8")
    print(json.dumps(checks,ensure_ascii=False,indent=2))
    return 0 if all(x["ok"] for x in checks) else 1

if __name__=="__main__":
    raise SystemExit(main())
