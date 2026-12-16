<p align="center"><img src="site/images/logo.svg" width="96" alt=""></p>
<h1 align="center">TippOS</h1>
<p align="center">A free desktop Linux, ready for the web, games and Japanese typing.</p>
<p align="center"><a href="README.md">Français</a> · <b>English</b> · <a href="README.ja.md">日本語</a></p>
<p align="center"><a href="https://github.com/tippo-x/tippos/releases/tag/iso"><b>Download TippOS</b></a> · <a href="#install">Install</a> · <a href="#where-the-project-stands">Where the project stands</a></p>

![The TippOS desktop: slim bar at the top, floating Dock at the bottom, welcome window in the center](site/images/bureau.webp)

TippOS runs on its own, with no Windows alongside and no online account. It builds on [Bazzite](https://github.com/ublue-os/bazzite), a Linux made with gaming in mind.

> [!NOTE]
> The project is young and has mostly been tested in virtual machines. See [where it stands](#where-the-project-stands) before you install it.

## What you get

**A glass interface.** A slim bar at the top, a floating Dock at the bottom, translucent menus. Dock icons grow under the pointer and bounce when an app opens. Light, dark or automatic theme. If you prefer a single taskbar, it is one button in the welcome assistant.

**Familiar shortcuts.** `Win+E` opens your files, `Win+V` the clipboard history, `Win+Shift+S` takes a screenshot, `Win+A` opens the control center.

**Japanese, ready to type.** In the installer, you press the key to the right of the space bar. If it is 変換, TippOS sets up the Japanese layout and input (Mozc). `変換`, `無変換`, `半角/全角` and `Win+Space` do what you expect. Kanji keep their Japanese shapes, even when the system is in English or French. Korean is covered too.

**Games and .exe programs.**

| | |
|---|---|
| Steam | already installed |
| Battle.net | through Faugus, already installed |
| Epic, GOG | through Heroic, one tick in the welcome assistant |
| `.exe`, `.msi` | with a double-click |

Some programs refuse to open, and some online games block Linux because of their anti-cheat system.

**Sign in your way.** Password, PIN or straight to the desktop, under “Sign-in options”. The PIN only opens your session. If you go straight to the desktop, anyone who turns on the PC gets in.

**Updates you don't have to think about.** They download in the background, and any update without the TippOS signature is refused. They become active after a restart. The previous version stays on the disk: to go back, press `Esc` or `Shift` right as the PC starts, then pick it.

**Few things to start with.** Seven apps: Chrome, pictures, PDF, calculator, video, Windows programs, AppImage files. The first time Chrome opens, Google asks you to accept its terms. The rest, Firefox included, is in the store.

<p align="center"><img src="site/images/dock.webp" width="60%" alt="The Dock up close: under the pointer, the Files icon is larger than the others"></p>

<p align="center"><img src="site/images/menu.webp" width="46%" alt="The Start menu in the light theme"> <img src="site/images/japonais.webp" width="51%" alt="A Japanese keyboard recognized, with conversion candidates for “nihongo”"></p>

The screenshots are in French. TippOS's own screens also come in English and Japanese, and the installer in six languages.

## Three images, depending on the graphics card

The installer looks at your card and picks the right one.

| Graphics card | Image |
|---|---|
| NVIDIA GTX 16, RTX and newer | `tippos` |
| NVIDIA GTX 900 and 1000 | `tippos-nvidia-ancien` |
| AMD and Intel | `tippos-amd` |

## Where the project stands

TippOS has run on few kinds of hardware. Expect rough edges. A spare PC or a spare disk is the best place to try it.

**Tested in a virtual machine**
- full installation, then first start;
- keyboard detection and Japanese typing, including in Chromium, the engine behind Chrome;
- the animated Dock;
- signing in with a password, with a PIN and directly;
- a small `.exe` program opened with a double-click;
- a signed update from one version to the next.

**Not proven yet**
- real graphics cards, NVIDIA in particular;
- sound, Bluetooth, several screens;
- games, and installing Battle.net;
- signing in with your face, with an infrared camera, and with a fingerprint;
- laptops: battery, sleep.

Tried it? [Tell us what works and what breaks](https://github.com/tippo-x/tippos/issues), and include your graphics card model.

## Install

You need a 64-bit (x86) PC, a disk of at least 60 GB, a USB drive of 2 GB or more and an Internet connection.

> [!WARNING]
> The disk you choose is completely erased. Copy your files somewhere else first. Other disks are left alone.

1. Download [TippOS-installation.iso](https://github.com/tippo-x/tippos/releases/tag/iso), about 1.3 GB.
2. Write it to the USB drive with Fedora Media Writer or Rufus. The drive will be erased.
3. Start the PC from the drive. Choose your language, keyboard, disk and account.
4. Let TippOS install, then restart. The system is downloaded at this point (4 to 5 GB), so it is up to date from the start.

**Secure Boot.** If it is on, the installer tells you and opens the PC settings so you can turn it off. The installation then picks up again.

<!-- TO ADD here once released and tested: starting with Secure Boot on, for AMD and Intel. Promise nothing before that. -->

![First screen of the installer: six large cards to choose a language](site/images/installateur.webp)

<details>
<summary>I already run Bazzite or another atomic Fedora</summary>

```bash
sudo bootc switch ghcr.io/tippo-x/tippos:latest
```

Pick the image for your graphics card in the table above, then restart. Your old desktop settings are kept in `~/.config/avant-tippos-…`.
</details>

<details>
<summary>Check an image signature</summary>

```bash
cosign verify --key cosign.pub ghcr.io/tippo-x/tippos
```

The public key, `cosign.pub`, is in this repository.
</details>

## Built with

[Bazzite](https://github.com/ublue-os/bazzite) and [Universal Blue](https://universal-blue.org), [KDE Plasma](https://kde.org), [kwin-effects-glass](https://github.com/4v3ngR/kwin-effects-glass) (GPL-3.0), [Darkly](https://github.com/Bali10050/Darkly) (GPL-2.0+), [Colloid](https://github.com/vinceliuice/Colloid-icon-theme) (GPL-3.0), [Inter](https://rsms.me/inter/) (OFL), [Fcitx5](https://fcitx-im.org) and [Mozc](https://github.com/google/mozc).

The recipe is under the Apache 2.0 license (see `LICENSE`). Each component keeps its own. An independent project; trademarks belong to their owners.
