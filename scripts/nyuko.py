#!/usr/bin/env python3
"""テイズプリントに送る zip を作る。

使い方: nyuko.py 注文番号 氏名 表紙 本文 出力先ディレクトリ
名前の付け方は https://www.teis-p.com/html/manual.html の「ファイル名の付け方」に従う。
"""
import sys
import unicodedata
import zipfile
from pathlib import Path


def main():
    order, name, cover, body, out = sys.argv[1:]
    order, name = order.strip(), unicodedata.normalize("NFC", name.strip())
    if not order or not name:
        sys.exit("注文番号と氏名が要る: make 入稿 ORDER=注文番号 NAME=氏名")
    if "/" in order + name:
        sys.exit("注文番号と氏名に / は使えない")

    folder = f"{order}_{name}"
    # 本文は表紙(1・2ページ)の次から始まるので 003。
    files = [(cover, f"000{name}_{order}"), (body, f"003{name}_{order}")]

    Path(out).mkdir(exist_ok=True)
    dest = Path(out) / f"{folder}.zip"
    # zipfile は日本語名に UTF-8 フラグを立てるので、Windows で開いても化けない。
    with zipfile.ZipFile(dest, "w", zipfile.ZIP_DEFLATED) as z:
        for src, stem in files:
            z.write(src, f"{folder}/{stem}{Path(src).suffix}")

    print(dest)
    with zipfile.ZipFile(dest) as z:
        for info in z.infolist():
            print(f"  {info.filename} ({info.file_size / 1e6:.1f}MB)")


if __name__ == "__main__":
    main()
