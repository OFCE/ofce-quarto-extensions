-- presife.lua : couleur dominante et logo de la diapo de titre.
--
-- Option YAML `accent` : ofce (#7D0000), cepii (#21606E) ou ife (anthracite, par défaut).
-- Une couleur hexadécimale (#RRGGBB) est aussi acceptée.
-- La couleur est posée dans la variable CSS --ife-accent, que presife.scss utilise
-- pour les filets des titres, l'ordre du jour, la diapo de titre, les barres, etc.

local accents = {
  ife   = "#29242F",
  ofce  = "#7D0000",
  cepii = "#21606E",
}

local function read_file(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local content = f:read("a")
  f:close()
  return content
end

function Meta(meta)
  if not quarto.doc.is_format("revealjs") then return nil end

  local key = meta.accent and pandoc.utils.stringify(meta.accent) or "ife"
  local color = accents[key:lower()] or (key:match("^#%x%x%x%x%x%x$") and key) or accents.ife

  local css = ":root:root { --ife-accent: " .. color .. "; --r-link-color: " .. color
    .. "; --r-link-color-hover: " .. color .. ";"
  -- IFE : filets en dégradé cepii → ofce (valeur par défaut du SCSS) ; sinon couleur pleine
  if color ~= accents.ife then
    css = css .. " --ife-bar: linear-gradient(" .. color .. ", " .. color .. ");"
  end
  css = css .. " }\n"

  -- Logo de la diapo de titre, embarqué en data URI pour ne dépendre d'aucun chemin
  local svg = read_file(quarto.utils.resolve_path("img/IFE_Institut_logo_anthracite.svg"))
  if svg then
    css = css .. ".reveal #title-slide::before { background-image: url(\"data:image/svg+xml;base64,"
      .. quarto.base64.encode(svg) .. "\"); }\n"
  end

  quarto.doc.include_text("in-header", "<style>\n" .. css .. "</style>")
  return nil
end
