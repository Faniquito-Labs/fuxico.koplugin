local T = require("ffi/util").template
local _ = require("fuxico/traducao")

local Textos = {}

-- "Capítulo 4" fica como está; um título que é só número vira "cap. 4".
function Textos.capituloCurto(titulo)
    local numero = (titulo or ""):match("^%s*([%dIVXLC]+)%.?%s*$")
    return numero and T(_("ch. %1"), numero) or titulo or ""
end

return Textos
