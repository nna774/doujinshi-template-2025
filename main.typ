#import "./template.typ": *
// 書誌情報は表紙(cover/cover.typ)と共有する。
#import "./info.typ"

// PDF 版の置き場所。本を買った人にだけ見せるので、本にだけ載せる。
#let download-url = "https://example.com/"
// 本の紹介や正誤表を置く公開のページ。PDF の URL は本にしか載せないので、こちらからはリンクしない。
#let public-url = "https://example.com/support"
#show: book.with(
  title: info.title,
  subtitle: info.subtitle,
  author: info.author,
  publisher: info.publisher,
  contact: (
    contact-entry("Mail", link("mailto:contact@nna774.net")[contact\@nna774.net]),
    contact-entry("Twitter", link("https://twitter.com/nonamea774")[\@nonamea774]),
    contact-entry("Fediverse", link("https://s.nna774.net/u/nana")[\@nana\@s.nna774.net]),
  ),
  printer: "最高の印刷所",
  history: (
    ("2038年1月19日", "初版発行"),
  ),
  links-accessed: "2038年1月19日",
  colophon-before: grid(
    columns: (1fr, auto),
    gutter: 1em,
    align: (left + horizon, right + bottom),
    [
      ここに一言書けるよ。
    ],
  ),
  colophon-extra: grid(
      // テンプレートの奥付の段落と右の欄の幅を合わせて、文の右端を揃える。
      columns: (1fr, colophon-side-width),
      gutter: 1em,
      align: (left + horizon, right + bottom),

      [
        訂正・補足は、以下のページで随時更新します。\
        #link(public-url)
      ],
      labeled-qr(public-url)[サポートページ],
      [
        PDF版は以下のURLからダウンロードできます。\
        #link(download-url)\
        記事中にURLを多用しているので、リンクとなっているPDFもご活用ください。
      ],
      labeled-qr(download-url)[PDF版]
    ),
  isdn: info.isdn,
  foreword-file: none // "foreword.typ",
)

// #include "kiji-1.typ"
// #include "kiji-2.typ"


= 第1章

本文をここに書きます。
和文は句読点などで自由に改行してよく、
改行由来の空白は消えます。
段落を分けたい時だけ空行を入れます。

括弧はソースでは半角で書きます(中身が和文なら全角になる)。
英字だけなら(like this)半角のまま。
参照を挟んでも(@fig を見よ)全角になります。
数字と後ろの和字(3つ、12月)は行をまたいで分かれません。

```
irb(main):001> require 'securerandom'
=> true
irb(main):002> SecureRandom.send(:choose, "象のたまごはおいしいぞう".chars, 10)
=> "いごはまのおうはのお"
```

`SecureRandom.send(:choose, "象のたまごはおいしいぞう".chars, 10)`

`long long string is long long long string is long long long string is long long long string is long long long string is long long long string is long long long string is long`

- りすと
- あいてむ
- あいてむむ
 - ふかい
 - ふかいい
- あさい(箇条書きの中の括弧)

URI: #link("https://nna774.net/img/1012_filtered.jpg")

#tracked-link("https://typst.app/", title: "Typst")で貼ったリンクは、巻末のリンク一覧に QR コードつきで載ります。
同じ URL はどこか1箇所で title を付ければよく、#tracked-link("https://typst.app/")[本文を変えて]貼ることもできます。

image #figure(
  image("1012_filtered.jpg", width: 20%),
  caption: [1012 image.(キャプションの括弧)],
) <fig>

ほげほげげほげ @fig に言及#footnote[これは脚注]#footnote[続けた脚注は番号をカンマで区切る]。

本当ですか？ 疑問符と感嘆符の後ろは三分アキで揃います！
行末で改行しても同じですか？
閉じ括弧が続く時は(空けない！)。
脚注が続く時は番号の後ろが空きますか？#footnote[脚注]
そうです。

#column-box(label: <col:sample>)[囲み記事][
  用語解説などの囲み記事です。ページをまたいでもかまいません。
]

ラベルを付けた囲み記事は @col:sample のように参照できます。

#pagebreak()

#include "atogaki.typ"
