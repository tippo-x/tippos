"""Tests de l'analyse de l'outil Atelier (distrobox, podman, nvidia-smi, mémoire, modèles d'IA) : python3 test_atelier.py"""
import importlib.machinery, importlib.util, json, os, sys
sys.dont_write_bytecode = True
f = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../system_files/usr/libexec/tippos/atelier")
l = importlib.machinery.SourceFileLoader("atelier", f); s = importlib.util.spec_from_loader("atelier", l); A = importlib.util.module_from_spec(s); l.exec_module(A)

DB = '''ID           | NAME                 | STATUS             | IMAGE
a1b2c3d4e5f6 | code-python          | Up 2 hours         | registry.fedoraproject.org/fedora-toolbox:latest
0f9e8d7c6b5a | fedora               | Exited (0) 3 days ago | ghcr.io/ublue-os/fedora-toolbox:latest
'''
e = A.analyser_distrobox(DB)
assert [x["nom"] for x in e] == ["code-python", "fedora"] and e[0]["etat"] == "actif" and e[1]["etat"] == "arrete"
assert e[0]["image"].endswith("fedora-toolbox:latest")
assert A.analyser_distrobox("") == [] and A.analyser_distrobox("rien à voir\nici") == []
assert A.genre_espace("code-rust") == "rust" and A.genre_espace("fedora") == "" and A.genre_espace("code-cobol") == ""

assert A.analyser_podman("tippos-ollama|running\nautre|exited\n") == "actif"
assert A.analyser_podman("tippos-ollama|exited\n") == "arrete" and A.analyser_podman("autre|running\n") is None and A.analyser_podman("") is None

assert A.analyser_nvidia("NVIDIA GeForce RTX 3060, 12288\n") == ("NVIDIA GeForce RTX 3060", 12288)
assert A.analyser_nvidia("NVIDIA GeForce GTX 1050, 2048\nNVIDIA RTX A4000, 16376\n") == ("NVIDIA RTX A4000", 16376)
assert A.analyser_nvidia("") is None and A.analyser_nvidia("NVIDIA-SMI has failed because it couldn't communicate with the NVIDIA driver.") is None

assert A.analyser_meminfo("MemTotal:       16318464 kB\nMemFree: 1 kB\n") == 15936 and A.analyser_meminfo("") == 0
g = A.analyser_sysfs([("0x1002\n", 8 * 2**30, "x"), ("0x8086\n", 0, "iGPU")]); assert g["type"] == "amd" and g["vram_mo"] == 8192
assert A.analyser_sysfs([("0x8086\n", 0, "iGPU")]) is None and A.analyser_sysfs([("0x1234", 2**33, "?")]) is None

def noms(ram, gpu): return [m["nom"] for m in A.proposer_modeles(ram, gpu)]
assert noms(4096, None) == []                                                       # trop juste : on ne promet rien
assert noms(8192, None) == ["llama3.2:3b"]                                          # 60 % de 8 Go = 4,8 Go
assert noms(16384, None) == ["llama3.2:3b", "qwen2.5-coder:7b"]
assert noms(32768, None) == ["qwen2.5-coder:7b", "qwen2.5-coder:14b", "gpt-oss:20b"]
assert noms(16384, {"type": "nvidia", "vram_mo": 24576}) == ["qwen2.5-coder:7b", "qwen2.5-coder:14b", "gpt-oss:20b"]
assert noms(32768, {"type": "amd", "vram_mo": 8192}) == ["llama3.2:3b", "qwen2.5-coder:7b"]
assert noms(32768, {"type": "nvidia", "vram_mo": 2048}) == ["qwen2.5-coder:7b", "qwen2.5-coder:14b", "gpt-oss:20b"]   # carte trop petite : mémoire vive
assert A.proposer_modeles(16384, {"type": "nvidia", "vram_mo": 12288})[0]["rapide"] is True and A.proposer_modeles(16384, None)[0]["rapide"] is False
assert all(m["telecharger_mo"] > 0 for m in A.proposer_modeles(65536, None))

i, a = A.args_ollama({"type": "nvidia"}); assert i.endswith("ollama:latest") and "nvidia.com/gpu=all" in a
i, a = A.args_ollama({"type": "amd"}); assert i.endswith("ollama:rocm") and "/dev/kfd" in a
i, a = A.args_ollama(None); assert i.endswith("ollama:latest") and "--device" not in a and "127.0.0.1:11434:11434" in " ".join(a)

p = A.SuiviPull()
assert p.ligne('{"status":"pulling manifest"}') == -1
assert p.ligne('{"status":"pulling aa","digest":"aa","total":1000,"completed":250}') == 25
assert p.ligne('{"status":"pulling bb","digest":"bb","total":1000,"completed":0}') == 12
assert p.ligne('{"status":"pulling aa","digest":"aa","total":1000,"completed":1000}') == 50
assert p.ligne('{"error":"dial tcp: lookup registry.ollama.ai: no such host"}') == -2 and p.ligne("pas du json") == -1
assert p.ligne('{"status":"success"}') == 100

assert A.progression("Installing… ████ 45%") == 45 and A.progression("Installing 2/4") == 25 and A.progression("Looking for matches") == -1
assert A.progression("Installing runtime/org.freedesktop.Platform/x86_64/26.08") == -1
assert A.RESEAU.search("error: Unable to connect to dl.flathub.org") and A.RESEAU.search("lookup registry.ollama.ai") and not A.RESEAU.search("no space left on device")

b = "/home/x"
assert A.dossier_projets(lambda p: False, b, "fr_FR.UTF-8").replace("\\", "/") == "/home/x/Projets" and A.dossier_projets(lambda p: False, b, "en_US.UTF-8").replace("\\", "/") == "/home/x/Projects"
assert A.dossier_projets(lambda p: False, b, "ja_JP.UTF-8").replace("\\", "/") == "/home/x/プロジェクト"
assert A.dossier_projets(lambda p: p.endswith("Projects"), b, "fr_FR.UTF-8").replace("\\", "/") == "/home/x/Projects"     # celui qui existe déjà passe avant
assert A.NOM_MODELE.match("qwen2.5-coder:14b") and not A.NOM_MODELE.match("x; rm -rf") and not A.NOM_MODELE.match("-v")
assert set(A.ESPACES) == {"python", "web", "c", "rust"} and all("git" in v for v in A.ESPACES.values())
assert json.loads(A.REGLAGE_VSCODE)["terminal.integrated.profiles.linux"]["bash"]["path"] == "/usr/bin/flatpak-spawn"
print("Atelier : tout est bon")
