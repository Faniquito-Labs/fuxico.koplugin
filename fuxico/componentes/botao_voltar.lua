--[[
Botão "‹ Menções de X  ✕" que fica sobre a página depois de pular para uma menção.

Não é uma janela: é um módulo da ReaderView (pintado junto com a página) mais uma zona de
toque no ReaderUI. Assim a leitura continua normal (virar página, selecionar, menus) e só o
toque em cima do botão é dele. Tocar no texto reabre a lista onde você estava; tocar no ✕
esconde o botão (e, se o botão tiver `ao_fechar`, avisa quem o criou).
]]

local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local TextWidget = require("ui/widget/textwidget")
local UIManager = require("ui/uimanager")
local Widget = require("ui/widget/widget")
local Screen = require("device").screen
local T = require("ffi/util").template
local _ = require("fuxico/traducao")

local Estilo = require("fuxico/componentes/estilo")

-- Zonas de toque do leitor que o botão precisa passar na frente.
local SOBREPOE = {
    "tap_forward", "tap_backward", "readerfooter_tap", "readermenu_tap", "readermenu_ext_tap",
    "readerconfigmenu_tap", "readerconfigmenu_ext_tap", "readerhighlight_tap", "tap_link",
}

local BotaoVoltar = Widget:extend{
    ui = nil,
    ao_reabrir = nil,
    nome = nil,
    -- Vários botões podem existir ao mesmo tempo, cada um com o seu id, o seu texto e o seu canto.
    id = "fuxico_botao_voltar",
    rotulo = nil,
    lado = "direita",
    ao_fechar = nil,
}

function BotaoVoltar:init()
    self.dimen = Geom:new{ x = 0, y = 0, w = 0, h = 0 }
    self.area_fechar = Geom:new{ x = 0, y = 0, w = 0, h = 0 }
    self.ui.view:registerViewModule(self.id, self)
    self.ui:registerTouchZones({
        {
            id = self.id,
            ges = "tap",
            screen_zone = { ratio_x = 0, ratio_y = 0, ratio_w = 1, ratio_h = 1 },
            overrides = SOBREPOE,
            handler = function(ges) return self:_tocar(ges) end,
        },
    })
end

function BotaoVoltar:_montar()
    local texto = TextWidget:new{
        text = "‹ " .. (self.rotulo or T(_("Mentions of “%1”"), self.nome)),
        face = Estilo.texto(),
        bold = true,
        max_width = math.floor(Screen:getWidth() * 0.6),
    }
    local fechar = TextWidget:new{ text = "✕", face = Estilo.texto() }
    local separador = Screen:scaleBySize(14)
    local pilula = FrameContainer:new{
        bordersize = Estilo.borda_forte,
        radius = Estilo.raio_pilula,
        padding = Estilo.espaco_pequeno,
        padding_left = Estilo.espaco * 2,
        padding_right = Estilo.espaco * 2,
        background = Estilo.branco,
        HorizontalGroup:new{ texto, HorizontalSpan:new{ width = separador }, fechar },
    }
    local tamanho = pilula:getSize()
    local x = self.lado == "esquerda" and Estilo.margem or Screen:getWidth() - tamanho.w - Estilo.margem
    local y = Screen:getHeight() - tamanho.h - Screen:scaleBySize(56)
    self.pilula = pilula
    self.dimen = Geom:new{ x = x, y = y, w = tamanho.w, h = tamanho.h }
    -- O ✕ e um pouco de folga em volta dele, para o dedo.
    local largura_fechar = fechar:getSize().w + separador + Estilo.espaco * 2
    self.area_fechar = Geom:new{ x = x + tamanho.w - largura_fechar, y = y, w = largura_fechar, h = tamanho.h }
end

function BotaoVoltar:mostrar(nome, ao_reabrir)
    self:esconder()
    self.nome = nome
    self.ao_reabrir = ao_reabrir
    self:_montar()
    UIManager:setDirty(self.ui, "ui", self.dimen)
end

function BotaoVoltar:visivel()
    return self.pilula ~= nil
end

function BotaoVoltar:esconder()
    if not self.pilula then
        return
    end
    local area = self.dimen
    self.pilula:free()
    self.pilula = nil
    self.ao_reabrir = nil
    UIManager:setDirty(self.ui, "ui", area)
end

function BotaoVoltar:_tocar(ges)
    if not self.pilula or not ges.pos:intersectWith(self.dimen) then
        return false
    end
    if ges.pos:intersectWith(self.area_fechar) then
        local ao_fechar = self.ao_fechar
        self:esconder()
        if ao_fechar then
            ao_fechar()
        end
        return true
    end
    local reabrir = self.ao_reabrir
    self:esconder()
    if reabrir then
        reabrir()
    end
    return true
end

function BotaoVoltar:paintTo(bb, x, y)
    if self.pilula then
        self.pilula:paintTo(bb, x + self.dimen.x, y + self.dimen.y)
    end
end

function BotaoVoltar:resetLayout()
    if self.pilula then
        self.pilula:free()
        self:_montar()
    end
end

return BotaoVoltar
