<!-- À faire relire par une personne japonaise / 日本語を母語とする方による確認が必要です -->
<p align="center"><img src="site/images/logo.svg" width="96" alt=""></p>
<h1 align="center">TippOS</h1>
<p align="center">ウェブもゲームも日本語入力も、すぐに使える無料のデスクトップ Linux です。</p>
<p align="center"><a href="README.md">Français</a> · <a href="README.en.md">English</a> · <b>日本語</b></p>
<p align="center"><a href="https://github.com/tippo-x/tippos/releases/tag/iso"><b>TippOS をダウンロード</b></a> · <a href="#インストール">インストール</a> · <a href="#現在の状況">現在の状況</a></p>

![TippOS のデスクトップ。上に細いバー、下に浮かぶドック、中央にようこそ画面](site/images/bureau.webp)

TippOS は、Windows もオンラインアカウントも必要なく、これだけで動きます。ゲーム向けの Linux である [Bazzite](https://github.com/ublue-os/bazzite) をもとにしています。

> [!NOTE]
> まだ新しいプロジェクトで、主に仮想マシンで試しています。インストールの前に[現在の状況](#現在の状況)をご確認ください。

## できること

**ガラスのような画面。** 上に細いバー、下に浮かぶドック、うっすらと透けるメニュー。ドックのアイコンは、マウスを重ねると大きくなり、アプリを開くと弾みます。テーマはライト、ダーク、自動から選べます。下にタスクバーが1本だけのほうがよければ、ようこそ画面のボタンで切り替えられます。

**なじみのあるショートカット。** `Win+E` でファイル、`Win+V` でクリップボードの履歴、`Win+Shift+S` でスクリーンショット、`Win+A` でコントロールセンターを開けます。

**すぐに使える日本語入力。** インストール中に、スペースキーの右にあるキーを押します。それが「変換」なら、日本語配列と日本語入力（Mozc）を自動で設定します。`変換`、`無変換`、`半角/全角` はいつもどおりに使えます。`Win+Space` でも切り替えられます。システムの言語が英語やフランス語でも、漢字は日本の字形で表示されます。韓国語の入力にも対応しています。

**ゲームと Windows 用のプログラム。**

| | |
|---|---|
| Steam | インストール済み |
| Battle.net | インストール済みの Faugus を使います |
| Epic、GOG | ようこそ画面で Heroic を選ぶと使えます |
| `.exe`、`.msi` | ダブルクリックで開きます |

開けないプログラムもあります。また、オンラインゲームの中には、チート対策の仕組みのために Linux では遊べないものもあります。

**選べるサインイン方法。** 「サインイン オプション」で、パスワード、PIN、入力なしから選べます。PIN が使えるのはサインインのときだけです。入力なしにすると、電源を入れた人は誰でも使えます。

**手間のかからない更新。** 更新は裏側でダウンロードされ、TippOS の署名がないものは受け付けません。再起動すると適用されます。前のバージョンはディスクに残ります。戻すときは、起動した直後に `Esc` か `Shift` を押して選びます。

**最初のアプリは7つだけ。** Chrome、画像、PDF、電卓、動画、Windows プログラム用、AppImage 用です。Chrome の初回起動時には、Google の利用規約への同意が必要です。Firefox など、ほかのアプリはストアにあります。

<p align="center"><img src="site/images/dock.webp" width="60%" alt="ドックの拡大図。マウスを重ねた「ファイル」のアイコンが、ほかより大きくなっている"></p>

<p align="center"><img src="site/images/menu.webp" width="46%" alt="ライトテーマのスタートメニュー"> <img src="site/images/installateur-clavier.webp" width="51%" alt="インストーラーのキーボード画面。日本語キーボードを認識したところ"></p>

一部のスクリーンショットはフランス語の画面です。ようこそ画面や設定の案内は、日本語でも表示されます。

## グラフィックカードに合わせた、3つのイメージ

インストーラーがカードを調べて、合うものを選びます。

| グラフィックカード | イメージ |
|---|---|
| NVIDIA GTX 16 シリーズ、RTX 以降 | `tippos` |
| NVIDIA GTX 900、1000 シリーズ | `tippos-nvidia-ancien` |
| AMD、Intel | `tippos-amd` |

## 現在の状況

試した機種はまだ多くありません。不具合があるかもしれませんので、まずは予備の PC やディスクでお試しいただくことをおすすめします。

**仮想マシンで確認したこと**
- インストールから初回起動まで
- キーボードの判別と日本語入力（Chrome の土台である Chromium でも確認）
- ドックのアニメーション
- パスワード、PIN、入力なしでのサインイン
- 小さな `.exe` プログラムをダブルクリックで起動
- 署名付きの更新で次のバージョンへ移行

**まだ十分に確認できていないこと**
- 実機のグラフィックカード（特に NVIDIA）
- 音声、Bluetooth、複数の画面
- ゲームと、Battle.net のインストール
- 赤外線カメラを使った顔認証と、指紋認証
- ノート PC のバッテリーやスリープ

お試しになった方は、[動いたこと、うまくいかなかったこと](https://github.com/tippo-x/tippos/issues)をぜひお知らせください。グラフィックカードの型番もあると助かります。

## インストール

64 ビット（x86）の PC、60 GB 以上のディスク、2 GB 以上の USB メモリ、インターネット接続をご用意ください。

> [!WARNING]
> 選んだディスクの内容は、すべて消去されます。始める前に、大切なファイルを別の場所にコピーしてください。ほかのディスクは変更されません。

1. [TippOS-installation.iso](https://github.com/tippo-x/tippos/releases/tag/iso)（約 1.3 GB）をダウンロードします。
2. Fedora Media Writer または Rufus で USB メモリに書き込みます。USB メモリの中身は消去されます。
3. USB メモリから起動し、言語、キーボード、ディスク、アカウントを選びます。
4. インストールが終わったら再起動します。この段階でシステム本体（4～5 GB）をダウンロードするので、最初から最新の状態です。

**Secure Boot について。** 有効な場合は、インストーラーがお知らせし、無効にするための PC の設定画面を開きます。そのあと、インストールを再開できます。

<!-- 公開と確認が済んだら、ここに追記：AMD と Intel で Secure Boot を有効にしたまま起動する方法。それまでは何も約束しない。 -->

![インストーラーの最初の画面。6つの大きなカードから言語を選ぶ](site/images/installateur.webp)

<details>
<summary>すでに Bazzite などの Fedora Atomic を使っている場合</summary>

```bash
sudo bootc switch ghcr.io/tippo-x/tippos:latest
```

上の表からお使いのグラフィックカードに合うイメージを選び、切り替えたあとに再起動してください。以前のデスクトップ設定は `~/.config/avant-tippos-…` に残ります。
</details>

<details>
<summary>イメージの署名を確認する</summary>

```bash
cosign verify --key cosign.pub ghcr.io/tippo-x/tippos
```

公開鍵の `cosign.pub` は、このリポジトリにあります。
</details>

## 使用しているもの

[Bazzite](https://github.com/ublue-os/bazzite)、[Universal Blue](https://universal-blue.org)、[KDE Plasma](https://kde.org)、[kwin-effects-glass](https://github.com/4v3ngR/kwin-effects-glass)（GPL-3.0）、[Darkly](https://github.com/Bali10050/Darkly)（GPL-2.0+）、[Colloid](https://github.com/vinceliuice/Colloid-icon-theme)（GPL-3.0）、[Inter](https://rsms.me/inter/)（OFL）、[Fcitx5](https://fcitx-im.org)、[Mozc](https://github.com/google/mozc)

このリポジトリの内容は Apache 2.0 ライセンスです（`LICENSE` を参照）。各コンポーネントには、それぞれのライセンスが適用されます。独立したプロジェクトであり、記載の商標はそれぞれの所有者に帰属します。
