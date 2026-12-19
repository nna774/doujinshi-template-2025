// 表紙。表4・背・表1 を1枚に組む。寸法は cover/dims.typ、書誌情報は info.typ から読む。
// 書き出しは Makefile(make cover / make front / make back)。リポジトリ直下を root にして組む。
//   --input part=front|back で表1・表4 だけを仕上がりサイズで出す(告知・お品書き用)。
//   --input guide=1 で仕上がり線と紹介文の置き場所を赤い破線で出す。
#import "dims.typ": *
#import "../info.typ"

#let part = sys.inputs.at("part", default: "full")
#let guide = sys.inputs.at("guide", default: "0") == "1"

#let bg = rgb("#0b1020")
#let accent = rgb("#f5c542")
// 全面に敷く写真(cover/ からの相対パス)。none なら bg の単色。
// 写真の補正(コントラスト・彩度など)は Makefile のステップにして、元の写真は書き換えない。
#let photo = none
#let photo-zoom = 1
#let photo-dx = 0mm
#let photo-dy = 0mm

// 裏表紙の紹介文。仮置きの印が残っていると make 入稿 が止まる。印は cover.typ 全体から grep するので、コメントにも書かないこと。
// 本文と違って cjk-spacer を通していないので、段落の途中で改行すると空白が入る。
#let blurb = [TODO: 本の紹介文]

// EAN-13。ISDN の13桁から描く(パッケージ不要)。
#let ean13(digits, module: 0.3mm, bar-h: 18mm) = {
  let l = ("0001101", "0011001", "0010011", "0111101", "0100011", "0110001", "0101111", "0111011", "0110111", "0001011")
  let g = ("0100111", "0110011", "0011011", "0100001", "0011101", "0111001", "0000101", "0010001", "0001001", "0010111")
  let r = ("1110010", "1100110", "1101100", "1000010", "1011100", "1001110", "1010000", "1000100", "1001000", "1110100")
  let parity = ("LLLLLL", "LLGLGG", "LLGGLG", "LLGGGL", "LGLLGG", "LGGLLG", "LGGGLL", "LGLGLG", "LGLGGL", "LGGLGL")
  let d = digits.clusters().map(int)
  let bits = "101"
  for i in range(6) {
    bits += if parity.at(d.at(0)).at(i) == "L" { l.at(d.at(i + 1)) } else { g.at(d.at(i + 1)) }
  }
  bits += "01010"
  for i in range(6) { bits += r.at(d.at(i + 7)) }
  bits += "101"
  box(width: bits.len() * module, height: bar-h, {
    for (i, b) in bits.clusters().enumerate() {
      if b == "1" { place(dx: i * module, rect(width: module, height: bar-h, fill: black)) }
    }
  })
}

#let art = {
  set text(lang: "ja", fill: white)
  if photo != none {
    // Typst(0.15時点)では、place した画像がページからはみ出すと width だけの指定でも縮尺が変わる。
    // 元の縦横比から高さも決めて渡す。
    context {
      let natural = measure(image(photo))
      let w = page-w * photo-zoom
      place(top + left, dx: photo-dx, dy: photo-dy, image(photo, width: w, height: w * (natural.height / natural.width)))
    }
  }

  // 表1
  place(top + left, dx: front-left, dy: trim-top + safe + 6mm, box(width: trim-w - safe, align(right, stack(
    spacing: 4mm,
    text(font: "Hiragino Mincho ProN", weight: "bold", size: 38pt, tracking: 0.02em, info.title),
    text(font: "Hiragino Sans", weight: 600, size: 17pt, fill: accent, info.subtitle),
  ))))
  place(top + left, dx: front-left, dy: trim-top + trim-h - safe - 12mm, box(width: trim-w - safe, align(right,
    text(font: "Hiragino Mincho ProN", weight: "bold", size: 18pt, tracking: 0.15em, info.author),
  )))

  // 表4
  place(top + left, dx: back-left + safe, dy: trim-top + safe + 6mm, box(
    width: trim-w - 2 * safe, inset: 5mm, fill: rgb(10, 16, 32, 75%), radius: 1mm, {
      set text(font: "Hiragino Mincho ProN", size: 9.5pt)
      set par(leading: 0.9em, justify: true)
      blurb
    },
  ))
  place(bottom + left, dx: back-left + safe, dy: -(trim-top + safe), stack(
    spacing: 3mm,
    text(font: "Hiragino Sans", weight: 700, size: 14pt, info.publisher),
    if info.isdn != none {
      box(fill: white, inset: (x: 3mm, top: 3mm, bottom: 2mm), stack(
        spacing: 1.5mm,
        align(center, ean13(info.isdn.replace("-", ""))),
        align(center, text(font: "Hiragino Sans", size: 8pt, fill: black, tracking: 0.05em)[ISDN #info.isdn]),
      ))
    },
  ))

  if guide {
    let g = (paint: red, thickness: 0.5pt, dash: "dashed")
    place(top + left, dx: back-left, dy: trim-top, rect(width: trim-w, height: trim-h, stroke: g))
    place(top + left, dx: front-left, dy: trim-top, rect(width: trim-w, height: trim-h, stroke: g))
  }
}

#if part == "full" {
  set page(width: page-w, height: page-h, margin: 0pt, fill: bg)
  art
} else {
  // 表1・表4 を仕上がりサイズで切り出す。
  set page(width: trim-w, height: trim-h, margin: 0pt, fill: bg)
  let x = if part == "front" { front-left } else if part == "back" { back-left } else { panic("part は full・front・back のどれか: " + part) }
  place(top + left, dx: -x, dy: -trim-top, box(width: page-w, height: page-h, art))
}
