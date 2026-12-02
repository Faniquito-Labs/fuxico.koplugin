--[[
Aviso pequeno no topo da página: um texto, um botão e o ✕. Some sozinho.

Como o botão de voltar, não é uma janela: é um módulo da ReaderView mais uma zona de toque, para a
leitura continuar normal enquanto ele está na tela.
]]

local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local TextWidget = require("ui/widget/textwidget")
local UIManager = require("ui/uimanager")
local Widget = require("ui/widget/widget")
local Screen = require("device").screen

local Estilo = require("fuxico/componentes/estilo")

local SEGUNDOS = 12
-- Zonas de toque do leitor que o aviso precisa passar na frente.
local SOBREPOE = {
    "tap_forward", "tap_backward", "readerfooter_tap", "readermenu_tap", "readermenu_ext_tap",
    "readerconfigmenu_tap", "readerconfigmenu_ext_tap", "readerhighlight_tap", "tap_link",
}

local AvisoTopo = Widget:extend{
    ui = nil,
}

function AvisoTopo:init()
    self.dimen = Geom:new{ x = 0, y = 0, w = 0, h = 0 }
    self.area_fechar = Geom:new{ x = 0, y = 0, w = 0, h = 0 }
    self.sumir = function() self:esconder() end
    self.ui.view:registerViewModule("fuxico_aviso_topo", self)
    self.ui:registerTouchZones({
        {
            id = "fuxico_aviso_topo",
            ges = "tap",
            screen_zone = { ratio_x = 0, ratio_y = 0, ratio_w = 1, ratio_h = 1 },
            overrides = SOBREPOE,
            handler = function(ges) return self:_tocar(ges) end,
        },
    })
end

function AvisoTopo:_montar()
    local largura = Screen:getWidth() - 2 * Estilo.margem
    local interno = largura - 2 * (Estilo.borda_forte + Estilo.espaco * 2)
    local botao = TextWidget:new{ text = self.botao .. " ›", face = Estilo.texto(), bold = true }
    local fechar = TextWidget:new{ text = "✕", face = Estilo.texto() }
    local separador = Screen:scaleBySize(14)
    local livre = interno - botao:getSize().w - fechar:getSize().w - 2 * separador
    local texto = TextWidget:new{ text = self.texto, face = Estilo.texto(), max_width = livre }
    local folga = math.max(0, livre - texto:getSize().w)
    self.pilula = FrameContainer:new{
        bordersize = Estilo.borda_forte,
        radius = Estilo.raio_pilula,
        padding = Estilo.espaco,
        padding_left = Estilo.espaco * 2,
        padding_right = Estilo.espaco * 2,
        background = Estilo.branco,
        HorizontalGroup:new{
            texto,
            HorizontalSpan:new{ width = folga + separador },
            botao,
            HorizontalSpan:new{ width = separador },
            fechar,
        },
    }
    local tamanho = self.pilula:getSize()
    local x = math.floor((Screen:getWidth() - tamanho.w) / 2)
    local y = Estilo.margem
    self.dimen = Geom:new{ x = x, y = y, w = tamanho.w, h = tamanho.h }
    -- O ✕ e um pouco de folga em volta dele, para o dedo.
    local largura_fechar = fechar:getSize().w + math.floor(separador / 2) + Estilo.espaco * 2
    self.area_fechar = Geom:new{ x = x + tamanho.w - largura_fechar, y = y, w = largura_fechar, h = tamanho.h }
end

function AvisoTopo:mostrar(texto, botao, ao_tocar)
    self:esconder()
    self.texto, self.botao, self.ao_tocar = texto, botao, ao_tocar
    self:_montar()
    UIManager:setDirty(self.ui, "ui", self.dimen)
    UIManager:scheduleIn(SEGUNDOS, self.sumir)
end

function AvisoTopo:visivel()
    return self.pilula ~= nil
end

function AvisoTopo:esconder()
    UIManager:unschedule(self.sumir)
    if not self.pilula then
        return
    end
    local area = self.dimen
    self.pilula:free()
    self.pilula = nil
    self.ao_tocar = nil
    UIManager:setDirty(self.ui, "ui", area)
end

function AvisoTopo:_tocar(ges)
    if not self.pilula or not ges.pos:intersectWith(self.dimen) then
        return false
    end
    local ao_tocar = not ges.pos:intersectWith(self.area_fechar) and self.ao_tocar
    self:esconder()
    if ao_tocar then
        ao_tocar()
    end
    return true
end

function AvisoTopo:paintTo(bb, x, y)
    if self.pilula then
        self.pilula:paintTo(bb, x + self.dimen.x, y + self.dimen.y)
    end
end

function AvisoTopo:resetLayout()
    if self.pilula then
        self.pilula:free()
        self:_montar()
    end
end

return AvisoTopo
