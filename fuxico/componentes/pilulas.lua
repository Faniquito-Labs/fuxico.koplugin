local Button = require("ui/widget/button")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Estilo = require("fuxico/componentes/estilo")

-- Pílulas em linhas, quebrando quando não cabem na largura. Cada item é { texto, ao_tocar }.
return function(itens, largura, show_parent)
    local linhas = VerticalGroup:new{ align = "left" }
    local linha, ocupado = HorizontalGroup:new{}, 0
    for _, item in ipairs(itens) do
        local pilula = Button:new{
            text = item.texto,
            radius = Estilo.raio_pilula,
            bordersize = Estilo.borda_fina,
            text_font_face = Estilo.fonteDeBotao(),
            text_font_bold = false,
            text_font_size = 20,
            padding_h = Estilo.espaco * 2,
            padding_v = Estilo.espaco_pequeno,
            max_width = largura,
            show_parent = show_parent,
            callback = item.ao_tocar,
        }
        local w = pilula:getSize().w
        if ocupado > 0 and ocupado + Estilo.espaco + w > largura then
            table.insert(linhas, linha)
            table.insert(linhas, VerticalSpan:new{ width = Estilo.espaco })
            linha, ocupado = HorizontalGroup:new{}, 0
        end
        if ocupado > 0 then
            table.insert(linha, HorizontalSpan:new{ width = Estilo.espaco })
            ocupado = ocupado + Estilo.espaco
        end
        table.insert(linha, pilula)
        ocupado = ocupado + w
    end
    table.insert(linhas, linha)
    return linhas
end
