local Geom = require("ui/geometry")
local Screen = require("device").screen
local TextWidget = require("ui/widget/textwidget")
local Widget = require("ui/widget/widget")
local Estilo = require("fuxico/componentes/estilo")

-- Título de seção com um filete até a borda. `ia` põe o ✦ do que a IA escreveu.
local Secao = Widget:extend{
    largura = nil,
    texto = "",
    ia = false,
}

function Secao:init()
    self.rotulo = TextWidget:new{
        text = (self.ia and "✦ " or "") .. self.texto,
        face = Estilo.texto(),
        bold = true,
        max_width = self.largura,
    }
    self.dimen = Geom:new{ w = self.largura, h = self.rotulo:getSize().h }
end

function Secao:getSize()
    return self.dimen
end

function Secao:free()
    self.rotulo:free()
end

function Secao:paintTo(bb, x, y)
    self.rotulo:paintTo(bb, x, y)
    local de = self.rotulo:getSize().w + Estilo.espaco
    if de < self.largura then
        bb:paintRect(x + de, y + math.floor(self.dimen.h / 2), self.largura - de, Screen:scaleBySize(1), Estilo.cinza)
    end
end

return Secao
