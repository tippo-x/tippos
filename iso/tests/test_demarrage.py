"""Ligne de démarrage nettoyée (demarrage-logo) : seulement console=tty2, seulement les entrées de TippOS."""
import os, subprocess, sys, tempfile
P = os.path.join(os.path.dirname(__file__), "../../system_files/usr/libexec/tippos/demarrage-logo"); d = tempfile.mkdtemp()
cas = {"a": ("title TippOS\nversion 1\noptions quiet rhgb console=tty2 rhgb quiet root=UUID=x ostree=/ostree/boot.1/d/0 rw\nlinux /v\n", "title TippOS\nversion 1\noptions quiet rhgb rhgb quiet root=UUID=x ostree=/ostree/boot.1/d/0 rw\nlinux /v\n"),
       "b": ("options console=tty2 root=UUID=x rw\n",) * 2, "c": ("options console=ttyS0 console=tty2 ostree=/o rw\n",) * 2, "d": ("options quiet ostree=/o rw\n",) * 2, "e": ("options console=tty20 ostree=/o\n",) * 2}
for n, (avant, _) in cas.items(): open(f"{d}/{n}.conf", "w", newline="\n").write(avant)
for _ in range(2): subprocess.run([sys.executable, P, d], check=True, stdout=subprocess.DEVNULL)
for n, (_, apres) in cas.items(): assert open(f"{d}/{n}.conf", newline="").read() == apres, n
assert sorted(os.listdir(d)) == [f"{n}.conf" for n in cas]
print("ok")
