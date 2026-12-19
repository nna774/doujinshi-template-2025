#import "@preview/tiaoma:0.3.0": qrcode as qr-code
#import "@preview/cjk-spacer:0.2.1": cjk-spacer

/*
// 仕上がりサイズ: B5
#let trim-width = 182mm
#let trim-height = 257mm
#let bleed = 3mm // 塗り足し
// 仕上がりサイズでの余白
#let margin-top = 25mm
#let margin-bottom = 25mm
#let margin-horizon = 20mm

// font-sizeも
*/

// 仕上がりサイズ: A5
#let trim-width = 148mm
#let trim-height = 210mm
#let bleed = 3mm // 塗り足し
// 仕上がりサイズでの余白
#let margin-top = 16mm
#let margin-bottom = 16mm
#let margin-horizon = 16mm

// ヒラギノが無い環境(CI の Linux など)では `--input text-font="Noto Serif CJK JP"` で差し替える。
#let text-font = sys.inputs.at("text-font", default: "Hiragino Mincho ProN") // Todo
#let font-size = 9pt

// 印刷所に入稿する版・試し刷りを組む時は --input print=1(make print)。本文は白黒で刷るので、
// カラーのままだと薄くなる図を差し替える。PDF 版(既定)はカラーのまま。
#let print-mode = "print" in sys.inputs
// print-mode の時だけ、白黒で刷るために作った images/〇〇-print.png(写真は .jpg)に差し替える。
// 記事側では image(print-image("images/〇〇.png")) と書く。
// 差し替える画像は Makefile の PRINT_IMAGES に足し、処理は PRINT_OPS_〇〇 に書く。写真は PRINT_PHOTOS と PRINT_WIDTH_〇〇 に足す。
#let print-image(path) = if print-mode { path.replace(regex("\.(png|jpg)$"), m => "-print." + m.captures.first()) } else { path }

#let toc() = context {
  v(2em) // 適切な垂直スペース
  set text(size: 1em, weight: "bold")
  align(center)[もくじ]
  v(1em)
  // 見出しは上の「もくじ」で出しているので、outline の既定の見出し(「目次」)は消す。
  outline(title: none, depth: 3) // h3まで出す。
  pagebreak()
}

#let foreword(content) = {
  content
  pagebreak()
}

// 奥付の後半の段落は右にロゴや QR コードを置くことがある。置かない段落も同じ幅だけ右を空けて、文の右端を揃える。
#let colophon-side-width = 20mm
#let colophon-row(body, side: []) = grid(
  columns: (1fr, colophon-side-width),
  column-gutter: 1em,
  align: (left + horizon, right + horizon),
  body,
  side,
)

// 奥付に QR コードを縦に並べる時、どれが何かが分かるよう下にラベルを添える。
#let labeled-qr(url, label) = stack(
  spacing: 0.3em,
  qr-code(url, width: colophon-side-width),
  align(center, text(size: 0.7em, label)),
)

#let colophon_item(key, value) = {
  set text(1em)
  align(left)[
    #block(height: 0.5em)[
      #grid(
        columns: (38mm, 1fr),
        align(left)[#key],
        align(left)[#value]
      )
    ]
  ]
}
// 連絡先の種類ごとにラベルの長さが違うので、同じ幅の箱に入れて値の書き出しを揃える。
// book の contact に配列で渡す: contact: (contact-entry("Mail", ...), contact-entry("Fediverse", ...))
#let contact-entry(label, value, width: 5.5em) = [#box(width: width)[#label:]#value]
#let horizontal_line(
  height: 5mm,
  length: 100%,
  stroke: 0.5pt,
  double: false
) = {
  let line-body = if double {
    stack(
      dir: ttb,
      spacing: 2pt,
      line(length: length, stroke: stroke),
      line(length: length, stroke: stroke)
    )
  } else {
    line(length: length, stroke: stroke)
  }

  align(horizon)[#block(height: height, line-body)]
}

// 用語解説などの囲み記事。ページをまたいでもよい。
// label を渡すと @ で参照できる。番号を持たないので、参照は題名とページで出す(show ref 側)。
// block は参照できないため、題名を持たせた metadata にラベルを付けて参照先にする。
#let column-box-kind = "column-box"
#let column-box(title, body, label: none) = {
  if label != none [#metadata((kind: column-box-kind, title: title))#label]
  block(
    width: 100%,
    inset: 3mm,
    radius: 1.5mm,
    stroke: 0.5pt + luma(60%),
    fill: luma(95%),
  )[
    #block(sticky: true, below: 1mm, text(weight: "bold")[#title])
    #body
  ]
}

// 本文中でこれ経由でリンクすると、末尾のリンク一覧に自動で載る。
// 本文側にはURLを出さず、渡した本文(なければtitle、それも無ければ同じURLに付いたtitle)とリンク一覧の番号だけを出す。
// titleを渡すとリンク一覧側にその見出しが出る。同じURLを複数箇所で使う場合は
// どこか1箇所でtitleを付けておけばよい。
#let tracked-link-kind = "tracked-link"
#let link-list-entry-kind = "link-list-entry"

// tracked-linkの出現を初出順にURLで束ねる。番号はこの並び順で振る。
#let tracked-link-entries() = {
  let entries = ()
  for m in query(metadata).filter(m => m.value.at("kind", default: none) == tracked-link-kind) {
    let url = m.value.url
    let title = m.value.title
    let i = entries.position(e => e.url == url)
    if i == none {
      entries.push((url: url, title: title, locations: (m.location(),)))
    } else {
      entries.at(i).locations.push(m.location())
      if entries.at(i).title == none {
        entries.at(i).title = title
      }
    }
  }
  entries
}

#let link-list-marker(n) = "[L" + str(n) + "]"

// noteを渡すと脚注にする。外側に#footnoteを続けると脚注番号が→[Ln]の後ろに付いてしまうので、
// 本文の直後・→[Ln]の前に置けるようここで受け取る。
#let tracked-link(dest, ..args, title: none, note: none) = {
  metadata((kind: tracked-link-kind, url: dest, title: title))
  context {
    let entries = tracked-link-entries()
    let n = entries.position(e => e.url == dest) + 1
    // 本文にURLを出すと紙では読めないので、タイトルの書き忘れはフォールバックせずエラーで止める。
    // 番号だけ置きたい時は空の本文[]を明示的に渡す。
    let body = args.pos().at(0, default: if title != none { title } else { entries.at(n - 1).title })
    if body == none {
      panic("tracked-link: 本文もtitleも無い。同じURLのどこか1箇所でtitleを付けるか、本文を渡すこと: " + dest)
    }
    let has-body = body != []
    // 紙面ではどこからどこまでがリンクか分からないので、範囲を点線の下線で示す。
    // 実線だと和文の傍線(強調)に見えるので点線にしている。
    if has-body {
      link(dest, ..args.named(), underline(stroke: (thickness: 0.4pt, dash: "dotted"), offset: 2pt, body))
    }
    if note != none {
      footnote(note)
    }
    // リンク一覧がまだ無い(qr-links-pageを呼んでいない)文書でも壊れないように、飛び先は見つかった時だけ張る。
    let target = query(metadata).find(m => m.value.at("kind", default: none) == link-list-entry-kind and m.value.n == n)
    // 上付きだと脚注番号と紛れるので本文と同じ高さに置く。下線の終わりが見えるよう少し空ける。
    // 本文との間で改行されると→[Ln]だけが次の行頭に送られるので、WJで本文の末尾とつなげる。
    // 番号ごとboxに入れると後ろの和文との間のアキが消えるので、boxにはアキだけを入れる。
    let marker = [#if has-body [#sym.wj#box(h(0.15em))#sym.wj]#text(size: 0.75em)[→#link-list-marker(n)]]
    if target != none { link(target.location(), marker) } else { marker }
  }
}

// 紙に載せるURL。どれもhttp(s)なので先頭は省いて幅を稼ぐ。
// 区切り記号の後ろでしか折り返せないと長いURLが段からはみ出すので、区切りの後ろに折り返し位置を入れる。
// 和文のアンカー(#事例紹介 など)は %E4%BA… とパーセント符号化されていて読めないので、表示だけ元の文字に戻す。
// リンク先とQRコードには符号化したままのURLを使う。
#let percent-decode(s) = s.replace(regex("(?:%[0-9A-Fa-f]{2})+"), m => {
  let hex = "0123456789abcdef"
  let digits = lower(m.text).split("%").filter(x => x != "")
  str(bytes(digits.map(d => hex.position(d.at(0)) * 16 + hex.position(d.at(1)))))
})

#let display-url(url) = {
  let s = percent-decode(url.replace(regex("^https?://"), "")).replace(regex("([/?&=#._-])"), m => m.captures.at(0) + "\u{200B}")
  // 「#」の直後に和文が続くと(#事例紹介)、間に和欧間のアキが入って空白があるように見える。
  // cjk-latin-spacing を切っても消えないので、「#」を box に入れて前後の文字と切り離す。
  s.split("#").join(box[\#])
}

// tracked-linkで貼ったURLを集めてQRコード一覧ページを作る。リンクが1つもなければ何も出さない。
#let qr-links-page(qr-size: 1cm, accessed: none, break-before: true) = context {
  let entries = tracked-link-entries()

  if entries.len() > 0 {
    let body = {
      // 一覧の見出しは heading ではないので、章ごとに脚注番号を数え直す仕組みが効かない。ここで数え直す。
      counter(footnote).update(0)
      align(center)[#text(size: 1.2em, weight: "bold")[リンク一覧]]
      v(0.5em)
      text(size: 0.85em)[
        本文中で~→\[Ln\] と示したリンクの一覧です。QRコードを読み取るとアクセスできます。番号の後ろのページ番号は、そのリンクが登場する本文のページです。
        #if accessed != none [いずれも#accessed;に閲覧しました。]
      ]
      v(0.3em)
      // A5だと横並び中央寄せでは場所を食うので、QRの右に見出しとURLを流す形を2列に並べる。
      // 1cmでも最長のURL(バージョン5相当)でモジュール0.27mmほどあり、スマホで読める想定。
      // URLは長いと折り返されるので、URLの文字のほうを小さくして行数を抑える。
      // 1ページに入りきらなくなったら、行揃えをやめてcolumns(2)で項目を上から流す手もある。
      // 隣の長い項目に高さを合わせなくて済むぶん多く入るが、収まると左の段だけ埋まって偏るので今は行揃えにしている。
      grid(
        columns: (1fr, 1fr),
        row-gutter: 0.5em,
        column-gutter: 1em,
        ..entries.enumerate(start: 1).map(((n, e)) => {
          // 本文は第2引数でも渡せるので、titleのつもりで書いてtitle:を付け忘れても通ってしまう。
          // 一覧の見出しが黙って消えるだけで気づけないため、どこにもtitleの無いURLはエラーにする。
          // Typstには利用者が警告を出す手段が無い。
          if e.title == none {
            panic("tracked-link: 同じURLのどこにもtitleが無い。本文として渡した文字列はtitleにならないので、どこか1箇所でtitle:を付けること: " + e.url)
          }
          // 同じページで複数回使っていても、本文へ戻る先としてはページ単位で十分なのでまとめる。
          let pages = ()
          for loc in e.locations {
            let page = counter(page).at(loc).first()
            if pages.all(p => p.page != page) {
              pages.push((page: page, loc: loc))
            }
          }
          grid(
            columns: (qr-size, 1fr),
            column-gutter: 0.5em,
            qr-code(e.url, width: qr-size),
            align(top)[
              #metadata((kind: link-list-entry-kind, n: n))
              // 段が狭いので、両端揃えだと英字のタイトルは語間が大きく空く。分割できない長い語の行ほど目立つ。
              #set par(leading: 0.4em, justify: false)
              // ページ番号を独立した行にすると1行食うので、番号の後ろに並べる。
              #text(size: 7pt, weight: "bold")[#link-list-marker(n)]
              #text(size: 5.5pt)[#pages.map(p => link(p.loc)[p.#p.page]).join(", ")]
              #text(size: 7pt)[#link(e.url)[#e.title]] \
              #text(size: 5.5pt)[#link(e.url)[#display-url(e.url)]]
            ],
          )
        })
      )
    }

    // break-before: false で、直前のページ(あとがきなど)の残りに続けて流す。ページ数の都合で決めるので本ごとに指定する。
    if not break-before {
      // ページ設定を変えると改ページされるので、続けて流す時は本文のページ番号のまま続ける。
      v(2em)
      body
    } else {
      // 後付のページには番号を振らない。
      set page(header: none, background: none, numbering: none)
      body
    }
  }
}

// 要職人芸 or なんかいい自動でやる方法。本当はfloatingにしたいような気もする。
#let image-height = 20em

#let img(name, caption, label_, height: image-height) = {
  let lbl = "fig:" + label_
  [
    #figure(
      image(name, height: height, fit: "contain"),
      caption: caption,
    )#label(lbl)
  ]
}

// 括弧は「中身が英字のみなら半角、それ以外は全角」とする(kmc-jp/bushi-template2 の校正規約)。
// ソースでは半角で書いてよい。1段の入れ子まで対応し、内側は内側の中身で判定される。
#let paren-cjk = regex("[\p{Han}\p{Hiragana}\p{Katakana}\u{3000}-\u{30FF}\u{FF01}-\u{FF60}]")
#let paren-pair = regex("\((?:[^()]|\([^()]*\))*\)")
#let paren-seq = [*a* b].func()

// 数字の直後に和字が続く所(「1つ」「2コア」「12月」)は、行をまたいで分かれると読みにくいので WJ でつなぐ。
// show regex で WJ を差し込むと text が分割され、括弧の全角化が効かなくなるので、ここで文字列のまま入れる。
#let digit-cjk = regex("([0-9])([\p{Han}\p{Hiragana}\p{Katakana}ー])")

// 1つの text に収まる括弧を変換し、数字と後ろの和字を WJ でつなぐ。
// コード(raw)の中にも効くので、括弧の中身に和文があるコードは括弧が全角になる。
// show text からは raw の中かが分からず、context で確かめると cjk-spacer が前後の文字を見られなくなって組みが崩れるので、除外していない。
#let fix-text-parens(it) = {
  let s = it.text.replace(digit-cjk, m => m.captures.at(0) + "\u{2060}" + m.captures.at(1))
  if s.matches(paren-pair).any(m => m.text.contains(paren-cjk)) {
    s = s.replace(paren-pair, m => {
      let inner = m.text.slice(1, -1)
      if inner.contains(paren-cjk) { "（" + inner + "）" } else { m.text }
    })
  }
  if s == it.text { it } else { s }
}

// 括弧の中身判定用に、要素を代表する文字列へ潰す。
#let paren-plain(c) = {
  let f = c.func()
  if f == text { c.text }
  else if f == footnote { "" }
  else if f == paren-seq { c.children.map(paren-plain).join(default: "") }
  // 参照は「図」などの和文で出る。段落の中では展開済みで styled に包まれているが、それより前なら ref のまま。
  else if f == ref { "図" }
  else if c.has("child") { paren-plain(c.child) }
  else if c.has("body") { paren-plain(c.body) }
  else { "" }
}

// 段落の中で括弧の対応を取ってよい要素。これ以外が来たら段落が切れたとみなす。
#let paren-inline = (text, [ ].func(), [~].func(), ref, link, footnote, strong, emph, smartquote, box, highlight, h, linebreak)

// 参照・リンク・~ などを挟んで text をまたぐ括弧を変換する。変換しなかった時は body をそのまま返す。
// cjk-spacer は半角括弧の前後に欧文のゴーストを置くので、それより前の展開前の content に掛けること。
#let fix-seq-parens(body) = {
  if body.func() != paren-seq { return body }
  let ch = body.children
  let stack = ()
  let acc = ""
  let marks = (:) // 子の添字 => 全角にする書記素の添字
  for (i, c) in ch.enumerate() {
    let f = c.func()
    if f == text {
      for (j, g) in c.text.clusters().enumerate() {
        if g == "(" {
          stack.push((i, j, acc.len()))
        } else if g == ")" and stack.len() > 0 {
          let (oi, oj, start) = stack.pop()
          if oi != i and acc.slice(start).contains(paren-cjk) {
            marks.insert(str(oi), marks.at(str(oi), default: ()) + (oj,))
            marks.insert(str(i), marks.at(str(i), default: ()) + (j,))
          }
        }
        acc += g
      }
    } else if f == paren-seq or f in paren-inline {
      acc += paren-plain(c)
    } else {
      stack = ()
    }
  }
  let fixed = ch.enumerate().map(((i, c)) => {
    if c.func() == paren-seq { return fix-seq-parens(c) }
    let m = marks.at(str(i), default: none)
    if m == none { return c }
    text(c.text.clusters().enumerate().map(((j, g)) => {
      if j in m { if g == "(" { "（" } else { "）" } } else { g }
    }).join())
  })
  if fixed == ch { body } else { fixed.join() }
}

// 疑問符・感嘆符の直後に脚注が続く時は、三分アキを脚注番号の後ろに回す。
// show regex は脚注が続くことを知らずに番号の手前を空けてしまうので、
// ？ の後ろに WJ を置いてそちらを止める。WJ は show regex の除外文字に含めてある。
#let bang-end = regex("[？！]\s*$")
#let bang-no-aki = regex("^\s*[」』）〕】\]\)、。]")
#let fix-seq-bang(body) = {
  if body.func() != paren-seq { return body }
  let ch = body.children
  let space = [ ].func()
  let out = ()
  let i = 0
  while i < ch.len() {
    let c = ch.at(i)
    if c.func() == paren-seq {
      out.push(fix-seq-bang(c))
      i += 1
      continue
    }
    let j = i + 1
    while j < ch.len() and ch.at(j).func() == space { j += 1 }
    if c.func() == text and c.text.contains(bang-end) and j < ch.len() and ch.at(j).func() == footnote {
      let k = j
      while k < ch.len() and ch.at(k).func() in (footnote, space) { k += 1 }
      out.push(text(c.text.trim(at: end) + "\u{2060}"))
      out += ch.slice(j, k).filter(x => x.func() == footnote)
      let next = ch.at(k, default: none)
      if not (next != none and next.func() == text and next.text.contains(bang-no-aki)) {
        out.push(h(1em / 3, weak: true))
      }
      i = k
      continue
    }
    out.push(c)
    i += 1
  }
  if out == ch { body } else { out.join() }
}

#let book(
  title: "本のタイトル",
  subtitle: "サブタイトル",
  author: "久我山\u{a0}菜々",
  publisher: "いっと☆わーくす！",
  history: (
    ("2038年1月19日", "初版発行"),
  ),
  printer: "TODO: 最高の印刷所",
  contact: "mail@example.com",
  isdn: none,
  colophon-before: none,
  colophon-extra: none,
  foreword-file: none,
  // リンク一覧に載せる閲覧日。Webの引用元は変わりうるので、いつの内容を見たかを示す。
  links-accessed: none,
  // false にすると、リンク一覧を改ページせず直前のページ(あとがきなど)の残りに続けて流す。
  // 続けた時はリンク一覧のページにも本文と同じくページ番号が付く。
  links-page-break: true,
  // 総ページ数をこの倍数に揃える。足りない分は奥付の手前に白ページを入れる。
  // 印刷所は本文を偶数(中綴じなら4の倍数)ページで受け付けるので、入稿前に揃っている必要がある。
  page-multiple: 2,
  body
) = {
  set document(
    title: title,
    author: author,
    date: auto,
  )
  set page(
    width: trim-width + bleed * 2,
    height: trim-height + bleed * 2,
    margin: (
      top: margin-top + bleed,
      bottom: margin-bottom + bleed,
      x: margin-horizon + bleed,
    ),
    header-ascent: 40%,
    footer-descent: 30%,
  )
  set text(
    lang: "ja",
    font: text-font,
    size: font-size,
  )
  // 和文組版の基本の両端揃え。既定の左揃えでは行ごとに右端が不揃いになる。
  set par(justify: true)

  // ソース上の改行は空白になるが、和文の前後では不要なので消す(typst/typst#792)。
  // 改行と同じ扱いになる空白(同じ行でも直後が記号・#式・括弧などのもの)も
  // 和文に隣接していると消えるので、残したい箇所は ~ を書くこと。
  show: cjk-spacer
  // 括弧の全角化(fix-text-parens)。cjk-spacer は括弧や . の位置で text を分割してしまい、
  // show regex では先を越されるので、cjk-spacer より後に show text として書いて先に適用させる。
  show text: fix-text-parens
  // 脚注番号が行頭に来ないよう、直前にワードジョイナー(改行禁止)を置く。
  // 和文の直後では行分割の候補になり、「5。」のように番号だけが次の行に送られることがある。
  // 脚注が連続すると番号が「910」のように密着するので、直前の脚注の末尾と同じ位置で
  // 始まる時は上付きのカンマで区切る。末尾に置いた metadata の位置と比べて判定する。
  show footnote: it => {
    sym.wj
    context {
      let prev = query(selector(<footnote-end>).before(here()))
      if prev.len() > 0 {
        let a = prev.last().location().position()
        let b = here().position()
        if a.page == b.page and calc.abs(a.y - b.y) < 0.1pt and calc.abs(a.x - b.x) < 0.1pt {
          super[,]
        }
      }
    }
    it
    [#metadata((kind: "footnote-end"))<footnote-end>]
  }
  // 文中の疑問符・感嘆符の後ろは三分アキ。ソースの空白は欧文の語間扱いで幅が揺れ、
  // 改行で書くと cjk-spacer に消されて密着するので、どちらも固定のアキに置き換える。
  // 閉じ括弧・句読点が続く時は空けず、行末に来た時は弱いアキなので消える。
  show regex("[？！]+(?:[」』）〕】\]\)、。\u{2060}]| +)?"): it => {
    let t = it.text.trim(at: end)
    if t.ends-with(regex("[？！]")) { text(t) + h(1em / 3, weak: true) } else { it }
  }
  show ref: it => {
    let el = it.element
    if el == none or el.func() != metadata or type(el.value) != dictionary { return it }
    if el.value.at("kind", default: none) != column-box-kind { return it }
    let page = counter(page).at(el.location()).first()
    link(el.location())[「#el.value.title」(p.~#page)]
  }
  // text をまたぐ括弧(fix-seq-parens)。本文は末尾で body ごと変換する。
  // 箇条書きとキャプションの中身は body の走査では届かないので、ここで個別に変換する。
  show list: it => {
    let items = it.children.map(c => list.item(fix-seq-parens(c.body)))
    if items == it.children { return it }
    let fields = it.fields()
    let _ = fields.remove("children")
    list(..fields, ..items)
  }
  show figure.caption: it => {
    let b = fix-seq-parens(it.body)
    if b == it.body { return it }
    context [#it.supplement~#it.counter.display(it.numbering)#it.separator#b]
  }
  // 既定の目次エントリは見出しとリーダーの間を弱いアキで空けるが、
  // cjk-spacer が和文末尾に置く弱いアキに潰されて密着するので、明示的に空ける。
  show outline.entry: it => link(
    it.element.location(),
    it.indented(it.prefix(), {
      it.body()
      h(0.35em)
      box(width: 1fr, it.fill)
      h(0.35em)
      it.page()
    }),
  )


  // いい感じにするシリーズ
  show raw.where(block: true): block.with(
    fill: luma(95%),
    inset: 1em,
    width: 100%,
    radius: 4pt,
    breakable: true,
  )

  show raw.where(block: false): body => {
    // set text(size: 0.9em)
    body
  }

  // quoteをブロックにしてアミカケにする。
  show quote: it => block(
    fill: luma(0, 5%),
    inset: 1em,
    radius: 4pt,
    width: 100%,

    {
      set text(0.95em)
      it.body

      // attributionがある場合だけ、右寄せで表示
      if it.attribution != none {
        align(right)[
          #text(size: 0.9em, fill: luma(100))[
            — #it.attribution
          ]
        ]
      }
    }
  )
  // いい感じにするシリーズここまで

  {
    let titlepageitem(body, size: 22pt, vt: 0%) = {
      set align(center)
      set text(size: size)
      v(vt)
      body
    }
    [
      #titlepageitem(title, size: 22pt, vt: 20%)
      #titlepageitem(subtitle, size: 18pt)
      #titlepageitem(author, size: 14pt, vt: 40%)
      #pagebreak()
    ]
  }

  if foreword-file != none {
    foreword(
      include foreword-file
    )
  }

  set page(numbering: "i")
  counter(page).update(1)
  toc()

  set page(numbering: "1")
  set heading(numbering: "1.1")
  counter(page).update(1)

  // 章をまたぐと数字リセット
  show heading.where(level: 1): it => {
    counter(footnote).update(0)
    counter(figure.where(kind: image)).update(0)
    counter(math.equation).update(0)
    it
  }
  set figure(numbering: (..nums) => {
    let chapter = counter(heading).get().first()
    numbering("1.1", chapter, ..nums)
  })
  set math.equation(numbering: (..nums) => {
    let chapter = counter(heading).get().first()
    numbering("(1.1)", chapter, ..nums)
  })

  fix-seq-bang(fix-seq-parens(body))

  // 後付。リンク一覧は直前のページに続けて流すことがあるので、ページ設定を変えるより先に置く。
  qr-links-page(accessed: links-accessed, break-before: links-page-break)
  set page(
    header: none,
    background: none,
    numbering: none
  )
  // ここは奥付のページの先頭なので、ここまでのページ数に奥付の1ページを足したものが総ページ数になる。
  // 白ページはこの位置より後ろに入れるので、数えたページ数は白ページの有無で変わらない。
  context {
    let total = here().page()
    for _ in range(calc.rem(page-multiple - calc.rem(total, page-multiple), page-multiple)) {
      // 中身の無いページでの pagebreak() は捨てられるので、空のページを置く。
      page[]
    }
  }
  // 奥付
  if colophon-before != none { colophon-before }
  v(1fr)

  text(1.5em)[#title]
  if subtitle != none { text(1.2em)[~〜~#subtitle~〜] }
  horizontal_line(double: true)

  for (date, desc) in history {
    colophon_item(date, desc)
  }

  colophon_item("著作・発行", author)
  colophon_item("サークル", publisher)
  colophon_item("印刷", printer)
  // 連絡先は複数並べられる。2つ目からは見出しを空けて下の行に続ける。
  let contacts = if type(contact) == array { contact } else { (contact,) }
  for (i, c) in contacts.enumerate() {
    colophon_item(if i == 0 { "連絡先" } else { [] }, c)
  }
  if isdn != none {
    // isdn.jp はハイフンを抜いた番号をパスに付けると書誌情報のページが開く。
    colophon_item("ISDN", link("https://isdn.jp/" + isdn.replace("-", ""), isdn))
  }

  horizontal_line()

  colophon-row[
    落丁・乱丁の際は在庫がある限りお取り替えいたします。上記のメールアドレスまでご連絡ください。
  ]
  colophon-row(
    [
      この書籍は、クリエイティブ・コモンズ~表示 4.0 国際~ライセンスの下に提供されています。
      このライセンスのコピーを見るためには、#link("https://creativecommons.org/licenses/by/4.0/deed.ja")にアクセスしてください。
    ],
    side: image("by.svg", alt: "クリエイティブ・コモンズ 表示 4.0 国際 ライセンス", width: colophon-side-width),
  )
  if isdn != none {
    // 今の段落の幅だと URL が「https://isdn.jp/about.」で折れるので、URL を2行目の頭から始める。
    colophon-row[
      ISDN (国際標準同人誌番号)については\
      #link("https://isdn.jp/about.html")を参照ください。
    ]
  }
  if colophon-extra != none { colophon-extra }
}

// utilities

#let float-figure(
  img,
  caption: none,
  label: none,
  width: 35%,
  margin-left: 1em
) = {
  let fig = if label != none {
    [#figure(
      img,
      caption: caption,
    ) #label]
  } else {
    figure(
      img,
      caption: caption,
    )
  }

  place(
    top + right,
    float: true,
    clearance: 0.5em,
    dx: -margin-left,
    pad(
      left: margin-left,
      box(
        width: width,
        fig
      )
    )
  )
}

// 要出典したい。
#let citation_needed = super(text(size: 1em)[\[要出典\]])
