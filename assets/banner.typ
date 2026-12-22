// Titelbild für die README. Neu setzen mit:
//   typst compile --root . --ppi 150 assets/banner.typ assets/banner.png
// Schriften: Inter, JetBrains Mono.

#let schwarz = rgb("#151515")
#let papier  = rgb("#F7F4EC")
#let hell    = rgb("#D8D2C5")
#let grau    = rgb("#7D786E")
#let regenbogen = (
  rgb("#D42A20"), rgb("#E8561C"), rgb("#F08C12"), rgb("#F4B90B"), rgb("#A2BE2A"),
  rgb("#3F9C50"), rgb("#14907F"), rgb("#1F7FB8"), rgb("#2149A3"), rgb("#5C3B99"),
)
#let spektrum(i, n) = gradient.linear(..regenbogen).sample(i / (n - 1) * 100%)
#let auf(c) = if oklab(c).components().first() > 68% { schwarz } else { white }

#set page(width: 400mm, height: 150mm, margin: 0pt, fill: papier)
#set text(font: "Inter", fill: schwarz)
#let mono = "JetBrains Mono"

// Kasten mit zentriertem Text
#let kasten(x, y, b, h, inhalt, fill: schwarz, stroke: none, farbe: white, groesse: 11pt) = place(
  top + left, dx: x, dy: y,
  block(width: b, height: h, fill: fill, stroke: stroke, align(center + horizon,
    text(font: mono, size: groesse, weight: "bold", fill: farbe, inhalt))),
)
#let linie(x1, y1, x2, y2) = place(top + left,
  line(start: (x1, y1), end: (x2, y2), stroke: 1.4pt + schwarz))

// ─── Spektrumsbalken ──────────────────────────────────────────────────
#place(top + left, dx: 16mm, dy: 14mm, grid(
  columns: (368mm / 10,) * 10,
  ..regenbogen.map(c => rect(width: 100%, height: 3mm, fill: c)),
))

// ─── Links: Titel ─────────────────────────────────────────────────────
#place(top + left, dx: 16mm, dy: 25mm,
  text(size: 8pt, weight: "bold", tracking: 0.24em)[FLAKE · HOME MANAGER · DEKLARATIV])

#place(top + left, dx: 15mm, dy: 34mm,
  text(size: 70pt, weight: 900, tracking: -0.02em)[NIXOS])
#place(top + left, dx: 16mm, dy: 66mm, block(width: 150mm, {
  set par(leading: 0.55em)
  text(size: 14pt, weight: "medium")[Die ganze Maschine als Beschreibung —\ reproduzierbar auf jedem Rechner.]
}))

// Hosts
#kasten(16mm, 89mm, 34mm, 10mm, "thinkpad", groesse: 10pt)
#kasten(53mm, 89mm, 34mm, 10mm, "thinktop", groesse: 10pt)
#place(top + left, dx: 91mm, dy: 89mm, block(height: 10mm, align(horizon,
  text(size: 9pt, fill: grau)[zwei Hosts, eine Konfiguration])))

// Fußzeile
#place(top + left, dx: 16mm, dy: 89mm + 34mm, line(length: 150mm, stroke: 1.2pt + schwarz))
#place(top + left, dx: 16mm, dy: 134mm,
  text(font: mono, size: 8.5pt)[nixos-26.11 · home-manager · stylix · agenix · mango])

// ─── Rechts: Aufbau des Repositorys ──────────────────────────────────
#let x0 = 190mm
#let mitte = 287.5mm

// flake.nix
#kasten(mitte - 30mm, 30mm, 60mm, 13mm, "flake.nix")
#linie(mitte, 43mm, mitte, 51mm)
#linie(x0 + 30mm, 51mm, x0 + 165mm, 51mm)
#for x in (x0 + 30mm, mitte, x0 + 165mm) { linie(x, 51mm, x, 59mm) }

// Hosts und gemeinsame Teile
#kasten(x0, 59mm, 60mm, 13mm, "hosts/thinkpad", fill: none, stroke: 1.4pt + schwarz, farbe: schwarz, groesse: 9.5pt)
#kasten(mitte - 32.5mm, 59mm, 65mm, 13mm, "default · user · services", fill: hell, farbe: schwarz, groesse: 9pt)
#kasten(x0 + 135mm, 59mm, 60mm, 13mm, "hosts/thinktop", fill: none, stroke: 1.4pt + schwarz, farbe: schwarz, groesse: 9.5pt)
#for x in (x0 + 30mm, mitte, x0 + 165mm) { linie(x, 72mm, x, 80mm) }
#linie(x0, 80mm, x0 + 195mm, 80mm)
#place(top + left, dx: x0, dy: 82.5mm,
  text(size: 7pt, weight: "bold", tracking: 0.2em, fill: grau)[MODULES/ · SECRETS/])

// Module als Farbfelder aus dem Spektrum
#let module = ("theme", "mango", "cli", "viewers", "yazi", "neovim", "browsers", "backup")
#let b = 45mm
#let abstand = (195mm - 4 * b) / 3
#for (i, name) in module.enumerate() {
  let c = spektrum(i, module.len())
  let x = x0 + calc.rem(i, 4) * (b + abstand)
  let y = 89mm + calc.quo(i, 4) * 19mm
  kasten(x, y, b, 15mm, name, fill: c, farbe: auf(c), groesse: 10pt)
}

// Grundformen als Signatur
#place(top + left, dx: x0, dy: 134.6mm, grid(columns: 3, column-gutter: 4pt, align: horizon,
  square(size: 6pt, fill: schwarz), circle(radius: 3pt, fill: hell),
  polygon(fill: grau, (0pt, 6pt), (3pt, 0pt), (6pt, 6pt))))
#place(top + left, dx: x0 + 12mm, dy: 134mm,
  text(font: mono, size: 8.5pt, fill: grau)[github.com/andri-berger/nixOs])
