--[[
A palavra onde a pessoa disse "parei de ler aqui", destacada na página.

É um módulo da ReaderView: pinta junto com a página, por cima do texto, invertendo as cores da
palavra (fundo preto, letra branca), que é o destaque mais legível em e-ink. Não é um destaque do
KOReader: não entra na lista de destaques nem nas anotações do livro.
]]

local Screen = require("device").screen
local UIManager = require("ui/uimanager")
local Widget = require("ui/widget/widget")

local Marcador = Widget:extend{
    ui = nil,
    pos0 = nil,
    pos1 = nil,
}

function Marcador:init()
    self.ui.view:registerViewModule("fuxico_marcador", self)
end

function Marcador:definir(pos0, pos1)
    self.pos0, self.pos1 = pos0, pos1 or pos0
    UIManager:setDirty(self.ui, "ui")
end

function Marcador:ativo()
    return self.pos0 ~= nil
end

function Marcador:limpar()
    if not self.pos0 then
        return
    end
    self.pos0, self.pos1 = nil, nil
    UIManager:setDirty(self.ui, "ui")
end

function Marcador:paintTo(bb, x, y)
    if not self.pos0 then
        return
    end
    local documento = self.ui.document
    local ok, caixas = pcall(documento.getScreenBoxesFromPositions, documento, self.pos0, self.pos1, true)
    if not ok or type(caixas) ~= "table" then
        return
    end
    local altura = Screen:getHeight()
    for __, caixa in ipairs(caixas) do
        if caixa.w > 0 and caixa.h > 0 and caixa.y + caixa.h > 0 and caixa.y < altura then
            bb:invertRect(x + caixa.x, y + caixa.y, caixa.w, caixa.h)
        end
    end
end

return Marcador
