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

#let toc() = context {
  v(2em) // 適切な垂直スペース
  set text(size: 1em, weight: "bold")
  align(center)[もくじ]
  v(1em)
  outline(depth: 3) // h3まで出す。
  pagebreak()
}

#let foreword(content) = {
  content
  pagebreak()
}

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

  // 後付
  set page(
    header: none,
    background: none,
    numbering: none
  )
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
  colophon_item("連絡先", contact)
  if isdn != none {
    colophon_item("ISDN", isdn)
  }

  horizontal_line()

  [
    落丁・乱丁の際は在庫がある限りお取り替えいたします。上記のメールアドレスまでご連絡ください。\
  ]
  grid(
    columns: (1fr, auto),
    align: (left + horizon, right + horizon),

    [
      この書籍は、クリエイティブ・コモンズ~表示 4.0 国際~ライセンスの下に提供されています。
      このライセンスのコピーを見るためには、#link("https://creativecommons.org/licenses/by/4.0/deed.ja") にアクセスしてください。
    ],
    image("by.svg", alt: "クリエイティブ・コモンズ 表示 4.0 国際 ライセンス", width: 20mm)
  )
  if isdn != none {
    [
      ISDN (国際標準同人誌番号)については#link("https://isdn.jp/about.html")を参照ください。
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
