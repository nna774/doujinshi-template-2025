# doujinshi-template-2025

[typst](https://typst.app/) で本を書くためのテンプレート。

## build

```sh
make
```

| コマンド | 作るもの |
| --- | --- |
| `make` | PDF 版 `main.pdf`(カラー) |
| `make lint` | 校正規約と表記揺れの検査(要 node・`npm ci`) |
| `make variants` | 使い分けることもある表記の揺れの一覧 |
| `make print` | 入稿用の白黒の本文 `main-print.pdf`(要 Ghostscript) |
| `make cover` | 入稿用の表紙 `cover/cover-flat.png`(要 ImageMagick と印刷所の表紙テンプレート) |
| `make front` / `make back` | 表1・表4 だけの絵 |
| `make proof` | コンビニ試し刷り用の中綴じ面付け(A4 横) |
| `make 入稿 ORDER=注文番号 NAME=氏名` | 印刷所に送る zip |

`make print` から下は、テイズプリントの A5 に合わせてある。ほかの印刷所・判型では `cover/dims.typ`・`cover/README.md`・Makefile を見て書き換える。

書誌情報(題名・著者・サークル名・ISDN)は `info.typ` に書く。奥付と表紙の両方がここから読む。
