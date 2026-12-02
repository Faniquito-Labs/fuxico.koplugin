local Geom = require("ui/geometry")
local Screen = require("device").screen
local TextBoxWidget = require("ui/widget/textboxwidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local Estilo = require("fuxico/componentes/estilo")

-- O que a IA escreveu: texto com uma barra grossa à esquerda e o ✦ no título (veja docs/design.md).
-- `notas` são linhas pequenas no pé.
local CartaoIA = WidgetContainer:extend{
    largura = nil,
    titulo = nil,
    texto = "",
    notas = nil,
}

local BARRA = Screen:scaleBySize(4)
local RECUO = Screen:scaleBySize(16)

local function caixa(texto, face, largura, cor, negrito)
    return TextBoxWidget:new{ text = texto, face = face, bold = negrito, fgcolor = cor, width = largura }
end

function CartaoIA:init()
    local interno = self.largura - RECUO
    local conteudo = VerticalGroup:new{ align = "left" }
    if self.titulo then
        table.insert(conteudo, caixa("✦ " .. self.titulo, Estilo.pequeno(), interno, Estilo.preto, true))
        table.insert(conteudo, VerticalSpan:new{ width = Estilo.espaco_pequeno })
    end
    table.insert(conteudo, caixa(self.texto, Estilo.leitura(), interno, Estilo.preto))
    if self.notas and #self.notas > 0 then
        table.insert(conteudo, VerticalSpan:new{ width = Estilo.espaco_pequeno })
        table.insert(conteudo, caixa(table.concat(self.notas, "\n"), Estilo.pequeno(), interno, Estilo.preto))
    end
    self[1] = conteudo
    self.dimen = Geom:new{ w = self.largura, h = conteudo:getSize().h }
end

function CartaoIA:getSize()
    return self.dimen
end

function CartaoIA:paintTo(bb, x, y)
    self.dimen.x, self.dimen.y = x, y
    bb:paintRoundedRect(x, y, BARRA, self.dimen.h, Estilo.preto, math.floor(BARRA / 2))
    self[1]:paintTo(bb, x + RECUO, y)
end

return CartaoIA
