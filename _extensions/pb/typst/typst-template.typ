///// GABARIT TYPST — POLICY BRIEF OFCE
//
// Hiérarchie des commentaires : ///// une page du document, //// une section,
// /// une sous-section, // une remarque ponctuelle.
//
// Le fichier est traité comme un template pandoc : le signe dollar y est un
// caractère d'échappement et doit être doublé (voir la regex de `fmt_date_iso`).

#import "@preview/icu-datetime:0.1.2": fmt-datetime, fmt-date

///// PRÉAMBULE — styles et fonctions communes

//// Constantes de style

/// Couleurs
#let grey0 = rgb("#030303")
#let grey1 = rgb("#6B6B6B")
#let grey2 = rgb("#A6A6A6")
#let grey3 = rgb("#D6D6D6")
#let scpored = rgb("#e6142d")
#let scpodarkred = rgb("#770C19")
#let colourtype = rgb("#EEC900")
#let ife1 = rgb("#7D0000")
#let ife2 = rgb("#21606E")
#let ifegrey = rgb("#DDDBDB")
// Gris des encadrés (callouts), repris pour le fond du résumé.
#let grey_encadre = rgb("#EDEAEA")
#let ifeanthracite = rgb("#28252F")

/// Polices
#let main_title_font = "Arimo"
#let serif_font = "Merriweather"

/// Filets des tableaux
//
// Trois sources dessinaient des filets d'épaisseurs et de couleurs
// différentes dans un même tableau :
//   - pandoc pose un `table.hline()` sans argument sous l'en-tête et au-dessus
//     du pied de tableau ; sans stroke explicite, typst les trace en 1pt noir ;
//   - les bordures des groupes de lignes viennent de la CSS de gt, converties
//     en `stroke:` sur les cellules : gris clair (#d3d3d3) et 1,5pt ;
//   - le filet du haut n'était pas tracé du tout : gt le dessine en html, mais
//     ni `table.border.top` ni `column_labels.border.top` ne survivent à la
//     conversion html -> pandoc -> typst.
//
// Tout est ramené à `filet_tableau` ici, sans rien changer du côté R
#let filet_tableau = 0.4pt + ifeanthracite

// Les filets de pandoc (sous l'en-tête, au-dessus du pied).
#set table.hline(stroke: filet_tableau)

// Le filet du haut, que gt ne transmet pas : il est posé ici, sur le bord
// supérieur des cellules de la première ligne. Les autres bords restent nus —
// les filets intérieurs sont ceux de gt et de pandoc, pas ceux du `table`.
#set table(
  inset: 6pt,
  stroke: (x, y) => if y == 0 { (top: filet_tableau) },
)

/// Reprise des traits que gt pose lui-même
//
// Les bordures des groupes de lignes arrivent en argument explicite sur la
// cellule (`table.cell(stroke: (top: ..., bottom: ...))`), gris clair et en
// 1,5pt. Un argument explicite l'emporte sur toute règle `set`, et une règle
// `show table.cell` ne peut remplacer que le contenu d'une cellule, pas ses
// traits : il faut reconstruire les enfants du tableau.
//
// Chaque côté effectivement dessiné prend `filet_tableau` ; les côtés nus le
// restent. `auto` et `none` sont laissés tels quels : ils relèvent du `set
// table` ci-dessus, qui a déjà la bonne épaisseur.
//
// Le trait est lu par `fields()`, et non par `enfant.stroke` : une cellule qui
// n'en porte pas explicitement fait échouer l'accès direct au champ
// (« field "stroke" in cell is not known at this point »).
#let trait_cellule(enfant) = enfant.fields().at("stroke", default: auto)

#let filet_normalise(trait) = {
  if type(trait) == dictionary {
    let sortie = (:)
    for (cote, valeur) in trait {
      sortie.insert(cote, if valeur == none { none } else { filet_tableau })
    }
    sortie
  } else if trait == none or trait == auto {
    trait
  } else {
    filet_tableau
  }
}

#let cellule_a_reprendre(enfant) = {
  enfant.func() == table.cell and filet_normalise(trait_cellule(enfant)) != trait_cellule(enfant)
}

// Le filet sous un libellé de regroupement de colonnes (`tab_spanner`), que gt
// dessine en html et que la conversion perd, comme celui du haut. La cellule
// du libellé se reconnaît à son `colspan` : dans un en-tête gt, seul un
// spanner couvre plusieurs colonnes. Le trait ne court alors que sur les
// colonnes regroupées, puisqu'il est porté par cette cellule.
//
// La cellule du pied de tableau porte elle aussi un `colspan`, mais le pied
// n'est pas parcouru : seuls les enfants de `table.header` le sont.
// Les parenthèses sont nécessaires : typst ne poursuit pas une expression
// d'une ligne sur l'autre, que l'opérateur soit en fin ou en début de ligne.
#let spanner_a_reprendre(enfant) = (
  enfant.func() == table.cell
    and enfant.fields().at("colspan", default: 1) >= 2
    and trait_cellule(enfant) == auto
)

#let reprendre_cellule(enfant, trait) = {
  let cf = enfant.fields()
  let corps = cf.remove("body")
  // `default` est indispensable : une cellule de spanner n'a pas de champ
  // `stroke`, et `remove` sur une clé absente est une erreur.
  let _ = cf.remove("stroke", default: none)
  table.cell(..cf, stroke: trait, corps)
}

#let reprendre_entete(entete) = {
  if not entete.children.any(spanner_a_reprendre) { return entete }
  let champs = entete.fields()
  let _ = champs.remove("children")
  table.header(
    ..champs,
    ..entete.children.map(enfant => {
      if spanner_a_reprendre(enfant) {
        reprendre_cellule(enfant, (bottom: filet_tableau))
      } else {
        enfant
      }
    }),
  )
}

// La règle se rappelle sur le tableau qu'elle reconstruit ; elle s'arrête au
// second passage, où plus rien n'est à reprendre.
#show table: it => {
  let entete_a_faire = it.children.any(enfant => {
    enfant.func() == table.header and enfant.children.any(spanner_a_reprendre)
  })
  if not it.children.any(cellule_a_reprendre) and not entete_a_faire {
    return it
  }
  let champs = it.fields()
  let _ = champs.remove("children")
  table(
    ..champs,
    ..it.children.map(enfant => {
      if enfant.func() == table.header {
        reprendre_entete(enfant)
      } else if cellule_a_reprendre(enfant) {
        reprendre_cellule(enfant, filet_normalise(trait_cellule(enfant)))
      } else {
        enfant
      }
    }),
  )
}

/// Air entre la légende et le flottant
#set figure(gap: 1.1em)

/// Air au-dessus des graphiques et des tableaux (1,5em en dessous)
#let espacement_flottant = 3em

/// Taille du texte des tableaux (légende comprise) et de leurs notes
#let taille_tableau = 9pt
#let taille_note_tableau = 8pt

//// Libellés du gabarit

// Le français est la langue par défaut ; `lang: en` dans le yaml bascule
// l'ensemble des textes inscrits en dur. Les variantes régionales (en-GB,
// fr-BE, ...) sont ramenées à leur langue.
#let is_en(language) = language != none and lower(language).starts-with("en")

// Choisit entre deux libellés (chaîne ou contenu) selon la langue.
#let tr(language, fr, en) = if is_en(language) { en } else { fr }

/// Espaces insécables après les mots-outils (typographie française)
//
// On évite de laisser en fin de ligne un article, une préposition ou un mot qui
// appelle son complément. La règle n'est appliquée qu'au contenu passé en
// argument (titre, sous-titre, résumé et citation de la couverture), pas au
// corps du document : `show` posé ici ne vaut que dans cette fonction.
// Limite : l'espace qui suit un mot en italique ou en gras n'est pas traité.
#let nbsp_fr(contenu) = {
  show regex("(?i)\\b(le|la|les|un|une|des|du|de|à|au|aux|en|par|pour|dans|sur|sous|avec|sans) "): it => {
    it.text.replace(" ", "\u{00a0}")
  }
  contenu
}

//// Instituts

// `institut` dans le yaml choisit le logo (couverture et entêtes de page) et
// le sigle qui précède le numéro du Policy Brief dans les entêtes. Valeur par
// défaut : « ofce », c'est-à-dire le comportement d'avant l'ajout de cet
// argument. Le logo Sciences Po du bas de couverture ne dépend pas de
// l'institut, et la mention « Policy Brief » de la couverture non plus.
// `sigle` : forme courte, seule à tenir dans une entête de page.
// `nom` : forme développée, pour les usages où la place ne manque pas.
#let instituts = (
  "ofce": (
    logo: "ofce_m.png", logo_entete: "ofce.png",
    sigle: [OFCE], nom: [OFCE]),
  "ife": (
    logo: "IFE_Institut_logo_noir.png", logo_entete: "IFE_Institut_logo_noir.png",
    sigle: [IFE], nom: [Institut français d'économie]),
  "ife-ofce": (
    logo: "IFE-OFCE_logo_noir.png", logo_entete: "IFE-OFCE_logo_noir.png",
    sigle: [IFE|OFCE], nom: [IFE|OFCE]),
  "ife-cepii": (
    logo: "IFE-CEPII_logo_noir.png", logo_entete: "IFE-CEPII_logo_noir.png",
    sigle: [IFE|CEPII], nom: [IFE|CEPII]),
  "ife-ofce-cepii": (
    logo: "IFE-OFCE-CEPII_logo_noir.png", logo_entete: "IFE-OFCE-CEPII_logo_noir.png",
    sigle: [IFE|OFCE|CEPII], nom: [IFE|OFCE|CEPII]),
)

// Les logos n'ont pas le même format : ils sont dimensionnés en hauteur, pour
// un poids visuel identique d'un institut à l'autre. Ces hauteurs sont celles
// du logo OFCE tel qu'il était posé en largeur (2,8 cm et 1 cm).
#let hauteur_logo_couverture = 1.28cm
#let hauteur_logo_entete = 0.46cm

// Fiche de l'institut demandé ; erreur explicite si la valeur est inconnue.
#let fiche_institut(institut) = {
  let cle = if institut == none { "ofce" } else { lower(str(institut).trim()) }
  if cle not in instituts {
    panic("institut inconnu : « " + cle + " ». Valeurs possibles : " + instituts.keys().join(", ") + ".")
  }
  instituts.at(cle)
}

#let chemin_logo(fichier) = "/_extensions/ofce/ofce/img/" + fichier

// Mention du Policy Brief dans les entêtes de page : « Policy Brief OFCE nº 12 »
// en français, « OFCE Policy Brief no. 12 » en anglais.
#let mention_pb(language, sigle, numero) = {
  if is_en(language) [#sigle Policy Brief no. #numero] else [Policy Brief #sigle nº #numero]
}

// Nom de la série tel qu'il paraît dans la citation suggérée : « Policy Brief
// OFCE » en français, « OFCE Policy Brief » en anglais.
#let serie_pb(language, sigle) = {
  if is_en(language) [#sigle Policy Brief] else [Policy Brief #sigle]
}

//// Fonctions communes

/// Pseudo-notes des encadrés
//
// Quarto rend les blocs `::: aside` par la fonction `note()` du paquet
// marginalia, qui les renvoie dans la marge — donc hors de l'encadré.
// Comme ces blocs servent ici de notes de bas d'encadré (appels numérotés
// à la main dans le texte), on redéfinit `note` pour qu'elle compose son
// contenu sur place : sous un filet, en plus petit, à l'endroit où l'aside
// est écrit — c'est-à-dire à la fin de l'encadré qui le contient.
// Cette définition masque celle importée par quarto.
#let note(..args) = {
  let body = args.pos().at(0, default: [])
  block(width: 100%, above: 1em, below: 0.2em, {
    line(length: 30%, stroke: (thickness: 0.4pt, paint: grey1))
    v(0.4em, weak: true)
    set text(size: 0.8em, fill: grey1)
    body
  })
}

/// Encadrés (callouts)
#let callout(
  body: [],
  title: "Callout",
  background_color: none,
  icon: none,
  icon_color: none,
  body_background_color: white,
) = {
  let _bg = rgb("#EDEAEA")
  let _ic = rgb("#EDEAEA")
  let _bbg = rgb("#EDEAEA")
  block(
    breakable: true,
    fill: _bg,
    stroke: (paint: _ic, thickness: 0.5pt, cap: "round"),
    width: 100%,
    radius: 2pt,
    block(
      breakable: true,
      // Le `below: 0pt` identifie ce bandeau de titre : la règle `show block`
      // de `preprint` s'en sert pour le passer en gras et le rendre `sticky`.
      inset: 1pt,
      width: 100%,
      below: 0pt,
      block(breakable: true, fill: _bg, width: 100%, inset: 8pt)[#if icon != none [#text(_ic, weight: 900)[#icon] ]#title],
    ) + if body != [] {
      block(
        breakable: true,
        inset: 1pt,
        width: 100%,
        block(breakable: true, fill: _bbg, width: 100%, inset: 8pt, align(left, body)),
      )
    },
  )
}

/// Mise en forme d'une date ISO (première publication, dernière modification)
//
// Renvoie `none` si aucune date n'est fournie, et "????" si la valeur fournie
// n'est pas une date ISO (AAAA-MM-JJ) valide — plutôt que de faire échouer la
// compilation.
#let fmt_date_iso(value, language) = {
  if value == none { return none }

  let raw = if type(value) == str { value } else if value.has("text") { value.text } else { "" }
  if raw.trim() == "" { return none }

  // `$$` : échappement pandoc, le fichier est traité comme un template.
  let m = raw.trim().match(regex("^(\\d{4})-(\\d{1,2})-(\\d{1,2})$$"))
  if m == none { return "????" }

  let y = int(m.captures.at(0))
  let mo = int(m.captures.at(1))
  let d = int(m.captures.at(2))
  if mo < 1 or mo > 12 { return "????" }

  let leap = calc.rem(y, 4) == 0 and (calc.rem(y, 100) != 0 or calc.rem(y, 400) == 0)
  let last_day = if mo == 2 and leap {
    29
  } else {
    (31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31).at(mo - 1)
  }
  if d < 1 or d > last_day { return "????" }

  fmt-date(datetime(year: y, month: mo, day: d), length: "long", locale: language)
}

/// Année affichée sur la couverture et dans les entêtes
//
// `annee` dans le yaml si elle est renseignée ; à défaut, l'année de la date
// de publication ; `none` si l'on ne dispose ni de l'une ni de l'autre.
#let annee_doc(year, first_publish) = {
  if year != none and year != [] { return year }
  if first_publish == none { return none }
  let raw = if type(first_publish) == str { first_publish } else if first_publish.has("text") { first_publish.text } else { "" }
  let m = raw.trim().match(regex("^(\\d{4})-"))
  if m == none { none } else { m.captures.at(0) }
}

///// PAGES 1 ET 2 — COUVERTURE ET PAGE DE GARDE

#let title-page(
  title: [],
  subtitle: [],
  authors: none,
  email: [],
  first_publish: none,
  modified: none,
  abstract: none,
  year: none,
  number: [],
  citation: none,
  stable-url: none,
  institut: none,
  draft: false,
  embargo: false,
  language: "fr",
  body,
) = {

  //// Valeurs dérivées des métadonnées

  let fiche = fiche_institut(institut)

  let pretty_date = fmt_date_iso(first_publish, language)
  let pretty_modified = fmt_date_iso(modified, language)
  let annee = annee_doc(year, first_publish)

  // Pandoc échappe « // » en « /\/ » à l'interpolation : on rétablit l'URL.
  let url_stable = if stable-url != none and stable-url != "" { stable-url.replace("/\\/", "//") } else { none }

  //// Géométrie de la couverture

  let marge = 3.5cm
  let ph = 29.7cm // hauteur de page A4
  let pw = 21.0cm // largeur de page A4
  let logo_column = 4cm
  let lc_space = 0.75cm
  let line_x = -0.5cm + (logo_column - marge) + lc_space * 2

  //// Bloc auteurs

  let authorblock() = {
    if authors != none {
      let nrows = calc.min(authors.len(), 3)
      grid(
        rows: nrows,
        row-gutter: 0.5em,
        ..authors.map(author => align(left)[
          #text(author.name, weight: "bold", size: 11pt), #text(author.affiliation, style: "italic", size: 11pt)
        ]),
      )
    }
  }

  //// Réglages de page communs aux pages 1 et 2

  // Quarto pose un `set page(numbering: "1")` global qui régit les pages 1 et 2
  // (celui de `preprint` ne prend effet qu'à partir de la page 3) : on le
  // neutralise ici pour la couverture et la page de garde.
  set page(margin: (top: marge, rest: marge), numbering: none)
  set text(font: main_title_font, size: 14pt)
  set heading(numbering: "1.1.1")

  // place(top + right, text(blue, "+")) // repère de position

  ///// PAGE 1 — COUVERTURE

  //// Logos et filet vertical

  place(top + left, dx: -marge + lc_space, dy: -2cm,
    image(chemin_logo(fiche.logo), height: hauteur_logo_couverture))

  place(bottom + left, dx: -marge + lc_space, dy: 2cm,
    image(chemin_logo("sciencespo.png"), width: logo_column * 0.7))

  place(left,
    line(start: (line_x, 0cm), end: (line_x, ph - 2 * marge), stroke: (thickness: 1.25pt, paint: grey1)))

  //// Titre, sous-titre, auteurs et lien

  place(dx: 2cm, dy: 4cm,
    box(width: 13cm,
      align(horizon + left)[
        #set par(justify: false)
        #text(size: 24pt, nbsp_fr(title), fill: ife2, weight: "bold", font: serif_font)
        #v(1em)
        #text(nbsp_fr(subtitle), fill: grey1)
        #v(2em)

        #authorblock()

        // Lien vers la version en ligne du Policy Brief, si `stable-url` (ou à
        // défaut `citation.url`) est renseignée dans le yaml.
        #if url_stable != none [
          #v(1.5em)
          #text(size: 10pt, fill: grey1)[
            #tr(language, [Version en ligne du document :], [Online version of this paper:])
            #link(url_stable)[#text(fill: ife2, url_stable)]
          ]
        ]
      ]))

  //// Numéro et année, ou mention « brouillon »

  if not draft {
    place(top + right, dy: -2cm, dx: marge,
      square(fill: ife1, size: 2cm, align(center + horizon, text(fill: white, size: 1.5cm, number))))

    // L'année n'est affichée que si elle est connue (`annee` dans le yaml, ou
    // déduite de la date de publication).
    if annee != none {
      place(top + right, dy: 0cm, dx: marge, text(fill: ife1, size: 0.9cm, annee))
    }
  } else {
    // Le bandeau se pose à la hauteur de l'année, et non à celle du carré du
    // numéro : à cette hauteur-là il recouvrait la mention « Policy Brief ».
    place(top + right, dy: 0cm, dx: marge,
      box(fill: ife1, inset: 8pt, radius: 2pt,
        align(center + horizon, text(fill: white, size: 0.9cm, weight: "bold", if embargo { tr(language, "SOUS EMBARGO", "EMBARGOED") } else { tr(language, "BROUILLON", "DRAFT") }))))
  }

  //// Mention « Policy Brief »

  place(top + right, dx: 1.25cm, dy: -1.5cm,
    align(horizon, text(fill: gray, size: 1cm, weight: "bold", font: serif_font, style: "italic", "Policy Brief")))

  //// Dates de publication et de dernière modification

  place(bottom + right, dx: 1.5cm, [
    #if pretty_date != none [
      #text(weight: "semibold", size: 10pt)[#tr(language, [Première publication : ], [First published: ])]
      #text(size: 10pt)[#pretty_date \ ]
    ]
    #if pretty_modified != none [
      #text(weight: "semibold", size: 10pt)[#tr(language, [Dernière modification : ], [Last modified: ])]
      #text(size: 10pt)[#pretty_modified \ ]
    ]
  ])

  ///// PAGE 2 — PAGE DE GARDE

  pagebreak()
  set page(fill: none, margin: auto)

  // Ancre invisible : sans contenu, le `set page` de `preprint` s'appliquerait
  // à la page 2 elle-même et y ferait réapparaître le numéro.
  box()

  //// Résumé, en tête de la page de garde

  // Le résumé était dans un bandeau gris en bas de la couverture ; il ouvre
  // désormais la page 2, avant la citation suggérée, avec le même encadré.
  v(2cm)
  if abstract != none and abstract != [] {
    block(width: 100%, fill: grey_encadre, inset: 1em, {
      // Résumé justifié : c'est un bloc de texte suivi, pas un titre.
      set par(justify: true)
      text(style: "italic", nbsp_fr(abstract), size: 10pt)
    })
    v(1.5em)
  }

  //// Citation suggérée

  // Reprise de la mention « Veuillez citer ce travail comme suit » de la
  // version html. Construite à partir des métadonnées (auteurs, année, titre,
  // nom de la série, numéro du Policy Brief), faute d'une référence formatée
  // par citeproc en typst. `citation.container-title` ne remplace le nom de la
  // série que si `institut` n'est pas renseigné.
  if authors != none and authors.len() > 0 and title != [] {
    let auteurs = authors.map(a => [#a.name]).join(", ", last: " & ")
    let revue = if institut == none and citation != none and citation.container-title != "" {
      citation.container-title
    } else {
      serie_pb(language, fiche.sigle)
    }
    let titre_cite = if url_stable != none { link(url_stable)[#title] } else { title }

    text(weight: "bold", font: serif_font, size: 10pt, fill: ife2)[#tr(language, [Veuillez citer ce travail comme suit : ], [For attribution, please cite this work as: ])]
    block(width: 100%, fill: white, stroke: 0.5pt + grey2, radius: 2pt, inset: 0.75em,
      text(size: 9pt, nbsp_fr[
        #set par(justify: false)
        #auteurs#if annee != none [ (#annee)]. #tr(language, [«~#titre_cite~»], [“#titre_cite”]), #emph(revue)#if number != [] [#tr(language, [, nº #number], [, no. #number])].
      ]))
  }

  //// Bas de page : direction de la publication à gauche, coordonnées à droite

  // Les deux blocs partagent une même ligne de grille, alignée en haut : les
  // intitulés « Directeur de la publication » et « Contact » sont au même
  // niveau. `float: true` réserve la place en bas de page : un résumé long
  // repousse la citation sans la faire passer sous ce bloc.
  let intitule(t) = text(weight: "bold", font: serif_font, fill: ife2, t)
  place(bottom, float: true, clearance: 1.5em,
    text(size: 9pt, font: main_title_font, fill: black,
      grid(
        columns: (1fr, auto),
        column-gutter: 1cm,
        align: (left + top, left + top),
        [
          #intitule(tr(language, [Directeur de la publication], [Publication director])) \
          Xavier Ragot \
          \
          #intitule(tr(language, [Rédacteurs en chef du blog et des Policy briefs], [Editors-in-chief of the blog and Policy Briefs])) \
          Elliot Aurissergues #tr(language, [et], [and]) Paul Malliet
        ],
        [
          #intitule[Contact] \
          Institut Français d'économie \
          10 place de Catalogne \
          75014 Paris, FRANCE \
          #tr(language, [Tel : +33 1 44 18 54 24], [Tel: +33 1 44 18 54 24]) \
          #link("https://ife.eco")
        ],
      )))

  //// Suite du document

  body
}

///// PAGES DE TEXTE — CORPS DU DOCUMENT

#let preprint(
  title: none,
  subtitle: none,
  running-head: none,
  authors: none,
  affiliations: none,
  abstract: none,
  keywords: none,
  authornote: none,
  citation: none,
  first_publish: none,
  modified: none,
  number: none,
  year: none,
  institut: none,
  draft: false,
  embargo: false,
  leading: 0.6em,
  spacing: 1em,
  first-line-indent: 0cm,
  linkcolor: rgb(0, 0, 0),
  paper: "a4",
  language: "fr",
  region: "US",
  font: ("Times", "Times New Roman", "Arial"),
  fontsize: 11pt,
  section-numbering: none,
  toc: false,
  toc_title: none,
  toc_depth: none,
  toc_indent: 1.5em,
  bibliography-title: none,
  bibliography-style: "apa",
  cols: 1,
  col-gutter: 4.2%,
  doc,
) = {

  //// Valeurs dérivées des métadonnées

  let fiche = fiche_institut(institut)
  let logo_entete = chemin_logo(fiche.logo_entete)

  let pretty_date = fmt_date_iso(first_publish, language)
  let pretty_modified = fmt_date_iso(modified, language)

  // Noms d'auteurs, réutilisés sous le titre et dans la note d'auteur.
  let author_strings = ()
  if authors != none {
    for a in authors {
      author_strings.push([#a.name])
    }
  }

  // Numéro du Policy Brief, « ?? » tant que `nb` n'est pas renseigné.
  let numero = if number != none and number != [] { number } else { [??] }

  // Année, « ???? » tant qu'elle n'est ni renseignée ni déductible.
  let annee = {
    let a = annee_doc(year, first_publish)
    if a != none { a } else { [????] }
  }

  // Mention portée par les entêtes courantes : numéro et année, ou brouillon.
  let mention_courante = if draft {
    [#mention_pb(language, fiche.sigle, numero) — #text(fill: ife1, weight: "bold")[#if embargo { tr(language, [sous embargo], [embargoed]) } else { tr(language, [brouillon], [draft]) }]]
  } else {
    [#mention_pb(language, fiche.sigle, numero) - #annee]
  }

  // Titres transmis par quarto s'ils sont définis, sinon repli selon la langue.
  let titre_toc = if toc_title != none { toc_title } else { tr(language, "Table des matières", "Contents") }
  let titre_biblio = if bibliography-title != none { bibliography-title } else { tr(language, [Références], [References]) }

  //// Mise en page : entêtes et pieds de page

  set page(
    paper: paper,
    margin: (inside: 3.5cm, outside: 2.5cm, rest: 3cm),
    numbering: "1",
    header-ascent: 50%,
    header: context {
      let repere = query(<ofce-main-start>)
      let debut = if repere.len() > 0 { repere.first().location().page() } else { 3 }

      /// Première page du texte principal : numéro du document et dates
      if here().page() == debut {
        grid(
          columns: (3fr, 1fr),
          align(left + bottom)[#text(if draft [
            #mention_pb(language, fiche.sigle, numero) \
            #text(fill: ife1, weight: "bold")[#if embargo { tr(language, [Sous embargo], [Embargoed]) } else { tr(language, [Brouillon], [Draft]) }] #if pretty_modified != none [#pretty_modified] else [#pretty_date]
          ] else [
            #mention_pb(language, fiche.sigle, numero) \
            #tr(language, [Publié le], [Published]) #pretty_date#if pretty_modified != none [ \- #tr(language, [modifié le], [modified]) #pretty_modified]
          ], style: "italic")],
          align(right + bottom)[#image(logo_entete, height: hauteur_logo_entete)],
        )

      /// Page(s) de table des matières : entête sans numéro de page
      } else if here().page() < debut {
        grid(
          columns: (1fr, auto),
          align(left)[#text(mention_courante, style: "italic")],
          align(right)[#image(logo_entete, height: hauteur_logo_entete)],
        )
        line(start: (0cm, -0.5em), end: (15cm, -0.5em), stroke: (thickness: 0.25pt, paint: grey1))

      /// Pages suivantes : numéro de page à l'extérieur
      } else {
        if calc.even(here().page()) {
          grid(
            columns: (1fr, 1fr),
            align(left + bottom)[#counter(page).display()],
            align(right + bottom)[#image(logo_entete, height: hauteur_logo_entete)],
          )
        } else {
          grid(
            // `auto` pour le numéro : la mention garde toute la largeur
            // restante et tient sur une seule ligne.
            columns: (1fr, auto),
            align(left)[#text(mention_courante, style: "italic")],
            align(right)[#counter(page).display()],
          )
        }
        line(start: (0cm, -0.5em), end: (15cm, -0.5em), stroke: (thickness: 0.25pt, paint: grey1))
      }
    },
    footer-descent: 24pt,
    // Pied de page vide, conservé pour le `footer-descent`.
    footer: context if here().page() == 3 { } else { },
  )

  //// Réglages de texte

  set par(justify: true, leading: leading, first-line-indent: first-line-indent, spacing: spacing)
  set text(region: region, font: font, size: fontsize)
  set bibliography(title: titre_biblio, style: bibliography-style)

  show link: set text(fill: linkcolor)
  show cite: set text(fill: linkcolor)

  //// Titres de section

  set heading(numbering: section-numbering)

  /// Niveaux 1 à 3 : titres en bloc, au fer à gauche (jamais justifiés)
  show heading.where(level: 1): it => block(width: 100%, below: 1em, above: 1.25em)[
    #set par(justify: false)
    #set text(size: fontsize * 1.3, weight: "bold", font: serif_font)
    #it
  ]
  show heading.where(level: 2): it => block(width: 100%, below: 1em, above: 1.25em)[
    #set par(justify: false)
    #set text(size: fontsize * 1.05)
    #it
  ]
  show heading.where(level: 3): it => block(width: 100%, below: 0.8em, above: 1.2em)[
    #set par(justify: false)
    #set text(size: fontsize, style: "italic")
    #it
  ]

  /// Niveaux 4 et 5 : titres dans le paragraphe
  show heading.where(level: 4): it => box(
    inset: (top: 0em, bottom: 0em, left: 0em, right: 1em),
    text(size: 1em, weight: "bold", it),
  )
  show heading.where(level: 5): it => box(
    inset: (top: 0em, bottom: 0em, left: 0em, right: 1em),
    text(size: 1em, weight: "bold", style: "italic", it),
  )

  //// Encadrés, figures et citations

  // Les callouts référençables sont enveloppés dans un `figure`, dont le bloc
  // n'est pas sécable : un encadré long refusait alors de se répartir sur
  // deux pages. On rend sécables les figures de type callout.
  //
  // Les graphiques et les tableaux, eux, sont précédés d'`espacement_flottant` et suivis de 1,5em.
  // L'espacement est posé par un bloc enveloppant, et non par un `set block`
  // sur la figure : celui-ci vaudrait aussi pour les blocs intérieurs, et
  // écarterait la légende de son contenu.
  show figure: it => {
    if type(it.kind) == str and it.kind.starts-with("quarto-callout") {
      set block(breakable: true)
      it
    } else if it.kind == "quarto-float-fig" or it.kind == "quarto-float-tbl" {
      // Graphiques et tableaux flottants : pas de bloc enveloppant (il empêcherait le
      // flottement) ; le placement est posé par le `show ... set` ci-dessous.
      // Les sous-figures (`layout-nrow`, `layout-ncol`) sont des figures imbriquées
      // dans la figure principale : elles ne flottent pas, sinon chacune serait
      // placée indépendamment et elles se chevaucheraient.
      show figure: set figure(placement: none)
      it
    } else {
      block(above: espacement_flottant, below: 1.5em, it)
    }
  }
  // Graphiques flottants (placement: auto) : typst les place sur la page où
  // ils sont écrits, ou en haut de la suivante, et le texte comble le vide.
  show figure.where(kind: "quarto-float-fig"): set figure(placement: auto)
  // Tableaux du texte : flottants et insécables s'ils tiennent sur une page,
  // sécables sinon (voir la règle « Texte des tableaux » ci-dessous). Les
  // tableaux d'annexe (longs) restent sécables.
  show figure.where(kind: table): set block(breakable: true)
  show figure.where(kind: "quarto-float-tbl"): set block(breakable: true)
  show figure.where(kind: "quarto-float-apptbl"): set block(breakable: true)

  // Texte des tableaux du texte, en petit
  //
  // Le tableau et sa légende sont en `taille_tableau` ; les notes et les
  // sources, en `taille_note_tableau` et en gris, comme sous les graphiques
  // (ofce_caption) et les tableaux gt (tab_source_note). Les notes sont
  // concernées si elles sont écrites dans la figure, c'est-à-dire dans un
  // bloc `::: {#tbl-...}` qui contient le tableau, les notes puis la légende
  // en dernier paragraphe. Pas de justification ni de césure : les colonnes
  // sont étroites.
  show figure.where(kind: "quarto-float-tbl"): set par(justify: false)
  show figure.where(kind: "quarto-float-tbl"): set text(size: taille_note_tableau, fill: grey1, hyphenate: false)
  //
  // Placement : un tableau qui tient sur une page flotte comme un graphique
  // (sur la page où il est écrit, ou en haut de la suivante) et n'est pas
  // coupé. Un tableau plus haut qu'une page ne peut pas flotter (typst ne
  // coupe jamais un élément flottant : il déborderait sur le texte) ; il est
  // alors composé à sa place et se poursuit sur la page suivante, la légende
  // restant en tête. La hauteur est mesurée avec la taille de texte réduite.
  show figure.where(kind: "quarto-float-tbl"): it => {
    let corps = {
      show par: set align(left)
      show table: set text(size: taille_tableau, fill: black)
      show figure.caption: set text(size: taille_tableau, fill: black)
      it
    }
    layout(zone => {
      let hauteur = measure(corps, width: zone.width).height
      if hauteur <= zone.height {
        place(auto, float: true, clearance: 1.5em, block(breakable: false, corps))
      } else {
        block(above: espacement_flottant, below: 1.5em, corps)
      }
    })
  }

  // Légendes des graphiques et des tableaux
  //
  // Alignées à gauche (et non centrées, comme le veut le défaut de typst),
  // avec l'appel « Graphique 3 : » en gras et le libellé en romain.
  //
  // Le deux-points est précédé d'une espace fine insécable en français, et
  // d'aucune espace en anglais. L'espace est posée par `h()` plutôt que par le
  // caractère U+202F : elle ne dépend alors pas de la fonte, et n'offre aucune
  // occasion de retour à la ligne.
  //
  // Les légendes placées au-dessus du contenu sont `sticky`, pour ne pas
  // rester seules en bas de page. `cap-location: top` dans _extension.yml les
  // met toutes au-dessus, graphiques compris ; la condition sur `position`
  // n'est là que pour le jour où ce réglage changerait, `sticky` rattachant un
  // bloc à ce qui le suit et non à ce qui le précède.
  //
  // Seules les figures sécables en tirent parti — les tableaux, rendus tels
  // ci-dessus —, une figure insécable emportant déjà sa légende avec elle.
  show figure.caption: it => block(
    width: 100%,
    sticky: it.position == top,
    {
      set par(justify: false)
      set align(left)
      // Pas de numérotation (figure non référençable) : il n'y a pas d'appel
      // à composer, seul le libellé est rendu.
      if it.numbering != none {
        text(weight: "bold", {
          it.supplement
          [ ]
          context it.counter.display(it.numbering)
          tr(language, h(0.16em), none)
          [:]
        })
        [ ]
      }
      it.body
    },
  )

  // Bandeau de titre des encadrés (seuls blocs à porter `below: 0pt`) :
  // en gras, et `sticky` pour qu'il ne reste pas seul en bas de page.
  // La règle est posée ici, et non dans la règle `show figure` ci-dessus,
  // afin de couvrir aussi les encadrés sans référence croisée, qui ne sont
  // pas enveloppés dans un `figure`. `sticky: false` dans le sélecteur évite
  // que la règle ne s'applique à son propre résultat (récursion infinie).
  show block.where(below: 0pt, sticky: false): b => {
    let f = b.fields()
    let inner = f.remove("body")
    if f.at("below", default: none) != none { f.below = f.below.abs }
    block(..f, sticky: true, text(weight: "bold", inner))
  }

  // Citations en bloc : retrait des deux côtés, encadrées par de grands
  // guillemets. Ne concerne que les blocs `>` (`quote(block: true)`),
  // pas les citations en ligne.
  show quote.where(block: true): it => block(
    width: 100%,
    above: 1.4em,
    below: 1.4em,
    inset: (left: 1.5em, right: 1.5em),
    grid(
      columns: (auto, 1fr),
      column-gutter: 0.5em,
      align: (left + top, left + top),
      // `top-edge`/`bottom-edge` sur la ligne de base : les guillemets ne
      // comptent pas dans la hauteur, ils ne déforment donc ni une citation
      // d'une seule ligne ni la dernière ligne d'une longue citation.
      text(size: 2.5em, fill: ife2, font: serif_font, top-edge: "baseline", bottom-edge: "baseline", baseline: 0.72em)[“],
      {
        set text(size: 0.95em, fill: grey1)
        // Le guillemet fermant est placé à la suite du texte, et non dans une
        // colonne de la grille : il suit ainsi le dernier mot et reste sur la
        // bonne page quand la citation se répartit sur plusieurs pages.
        it.body
        h(0.15em)
        text(size: 2.5em, fill: ife2, font: serif_font, top-edge: "baseline", bottom-edge: "baseline", baseline: 0.5em)[”]
      },
    ),
  )

  ///// TABLE DES MATIÈRES — sur sa propre page, si `toc: true` dans le yaml

  pagebreak()

  if toc {
    v(2cm)
    text(titre_toc, size: 18pt, weight: "bold", font: serif_font, fill: ife2)
    v(1em)
    outline(title: none, depth: toc_depth, indent: toc_indent)
    pagebreak()
  }

  ///// TEXTE PRINCIPAL

  // Repère du début du texte principal : l'entête particulière (nº du document
  // et date de publication) se pose sur cette page, quel que soit le nombre de
  // pages occupées par la table des matières.
  [#metadata("start") <ofce-main-start>]

  //// Titre, sous-titre et auteurs

  v(4cm)

  // Les titres ne se justifient pas : ils restent au fer à gauche.
  block(width: 100%)[
    #set par(justify: false)
    #text(title, size: 24pt, weight: "bold", font: serif_font)
    #if subtitle != none {
      v(1em)
      text(subtitle, size: 16pt, weight: "semibold")
    }
  ]

  v(1em)
  text(author_strings.join(", ", last: " & "))

  //// Corps du document

  // Séparation avec les pages liminaires
  v(4em)

  if cols == 1 {
    doc
  } else {
    columns(cols, gutter: col-gutter, doc)
  }

  v(4cm)
}
