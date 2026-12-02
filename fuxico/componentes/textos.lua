local T = require("ffi/util").template
local _ = require("fuxico/traducao")

local Textos = {}

-- "Capítulo 4" fica como está; um título que é só número vira "cap. 4".
function Textos.capituloCurto(titulo)
    local numero = (titulo or ""):match("^%s*([%dIVXLC]+)%.?%s*$")
    return numero and T(_("ch. %1"), numero) or titulo or ""
end

-- Abreviações que acabam em ponto sem acabar a frase ("D. Glória", "Sr. Silva").
local ABREVIACOES = { D = true, Da = true, Dr = true, Dra = true, Sr = true, Sra = true, Srta = true, St = true, Sto = true, Sta = true }

-- Um texto corrido em tópicos: uma frase por tópico.
function Textos.topicos(texto)
    local topicos = {}
    local atual = ""
    for pedaco in (texto or ""):gmatch("%S+") do
        atual = atual == "" and pedaco or atual .. " " .. pedaco
        local acaba = pedaco:match("[%.!?]$") or pedaco:match("[%.!?]\226\128\157$")
        if acaba and not ABREVIACOES[pedaco:match("^(%a+)%.$") or ""] then
            table.insert(topicos, atual)
            atual = ""
        end
    end
    if atual ~= "" then
        table.insert(topicos, atual)
    end
    return topicos
end

return Textos
