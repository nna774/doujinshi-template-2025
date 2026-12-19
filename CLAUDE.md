# CLAUDE.md

## 写真の扱い

- iPhone の写真は HEIC なので Typst では読めない。`images/` に原本の HEIC と、変換した JPEG を並べて置く。
  - HEIC には撮影地点の GPS 座標が入っているため `.gitignore` で除外し、ローカルにだけ置く。
- JPEG を作る・作り直す時は必ず GPS を消すこと。PDF に画像が EXIF ごと埋め込まれ、頒布物から自宅の位置が漏れる。

  ```sh
  sips -s format jpeg -s formatOptions 90 images/IMG_XXXX.HEIC --out images/IMG_XXXX.jpg
  exiftool -overwrite_original -gps:all= -xmp:all= images/IMG_XXXX.jpg
  exiftool -gps:all images/IMG_XXXX.jpg  # 何も出なければOK
  ```

## 和文の書き方

- 和文は句読点などで自由にソース改行してよい。改行由来の空白は cjk-spacer が消す。段落を分けたい時だけ空行を入れる。
- 同じ行でも、空白の直後が記号・`#式`・`@参照`・括弧などの場合は改行と同じ扱いになり、和文に隣接していると消える。残したい空白は `~` で書く。
- 括弧は「中身が英字のみなら半角、それ以外は全角」(kmc-jp/bushi-template2 の校正規約)。ソースは半角で書けば `template.typ` が自動で全角にする（参照・リンク・`~` を挟んでもよい。段落をまたぐ括弧と脚注の中の要素をまたぐ括弧は対象外）。
  - コードの中の括弧も、中身に和文があれば全角になる。

## 校正

- `make lint` で、校正規約(kmc-jp/bushi-template2 の kousei.md)のうち字面で判定できるもの(`scripts/lint.py`)と、表記揺れの辞書 `prh.yml`(textlint)を検査する。CI でも回る。
  - `scripts/lint.py` の誤検出は、報告された行に `// lint <ID>: ok` と書くと規則ごとに無視できる。
  - prh の誤検出は `// textlint-disable prh` と `// textlint-enable prh` で挟む。次の1行だけ止める `// textlint-disable-next-line` は Typst のコメントでは効かない。
- 意味で使い分けることもある表記(良い/いい など)は prh で強制しない。`make variants` で両方の出現箇所を並べ、どちらかに決めたものだけ `prh.yml` に移す。
- 誤変換(「漢字」を「感じ」とする類の同音異義語)は lint では拾えないので、Claude に原稿を読ませて探す。CI には入れない。
  - タグを切る前・入稿前などの区切りで行う。
  - 誤変換・送り仮名・仮名遣い・脱字・助詞の抜けを、行番号つきの一覧で出す。原稿は直さない(本文は著者が書く)。

## テンプレートへのフィードバック

- この本は nna774/doujinshi-template-2025 から作っている。テンプレートにも戻せる改善(組版・ビルド・CI・lint など)をしたら、本のリポジトリに「テンプレートへのフィードバックをする」issue を立て、コメントで追記していく。本が終わったらテンプレートに戻す。
  - コメントには、コミットハッシュと、変更の理由・副作用・対象外のケースを書く。
  - 1つの改善を複数のコミットで直した時(後から直し足した・不具合を直した等)は、新しいコメントを足さずにその改善の既存コメントを更新する。項目にコミットハッシュを並べ、説明は最終的な挙動に合わせて書き直す。テンプレートに戻す人が、途中経過ではなく最終形だけを読めばよいようにするため。
    - 更新は全文置換になる。直前に `gh api repos/<owner>/<repo>/issues/comments/<id> --jq .body` で今の本文を取ってから書き換える。
