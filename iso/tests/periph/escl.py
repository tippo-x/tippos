#!/usr/bin/env python3
"""Scanner « sans pilote » simulé (eSCL) : python3 escl.py <adresse> <port>. Répond seulement aux capacités : de quoi être listé par scanimage -L (sane-airscan)."""
import sys
from http.server import BaseHTTPRequestHandler, HTTPServer
XML = """<?xml version="1.0" encoding="UTF-8"?>
<scan:ScannerCapabilities xmlns:pwg="http://www.pwg.org/schemas/2010/12/sm" xmlns:scan="http://schemas.hp.com/imaging/escl/2011/05/03">
<pwg:Version>2.63</pwg:Version><pwg:MakeAndModel>Scanner d'essai</pwg:MakeAndModel><scan:UUID>0b3d5a8e-1c2f-4e6a-9d7b-5a1f2c3d4e5f</scan:UUID>
<scan:Platen><scan:PlatenInputCaps><scan:MinWidth>16</scan:MinWidth><scan:MaxWidth>2550</scan:MaxWidth><scan:MinHeight>16</scan:MinHeight><scan:MaxHeight>3508</scan:MaxHeight><scan:MaxScanRegions>1</scan:MaxScanRegions>
<scan:SettingProfiles><scan:SettingProfile><scan:ColorModes><scan:ColorMode>RGB24</scan:ColorMode><scan:ColorMode>Grayscale8</scan:ColorMode></scan:ColorModes>
<scan:DocumentFormats><pwg:DocumentFormat>image/jpeg</pwg:DocumentFormat></scan:DocumentFormats>
<scan:SupportedResolutions><scan:DiscreteResolutions><scan:DiscreteResolution><scan:XResolution>300</scan:XResolution><scan:YResolution>300</scan:YResolution></scan:DiscreteResolution></scan:DiscreteResolutions></scan:SupportedResolutions>
</scan:SettingProfile></scan:SettingProfiles><scan:SupportedIntents><scan:Intent>Preview</scan:Intent></scan:SupportedIntents></scan:PlatenInputCaps></scan:Platen></scan:ScannerCapabilities>"""
class H(BaseHTTPRequestHandler):
    def do_GET(s):
        ok = s.path.rstrip("/").endswith("ScannerCapabilities"); s.send_response(200 if ok else 404); s.send_header("Content-Type", "text/xml"); s.end_headers()
        if ok: s.wfile.write(XML.encode())
        print("escl", s.path, flush=True)
HTTPServer((sys.argv[1], int(sys.argv[2])), H).serve_forever()
