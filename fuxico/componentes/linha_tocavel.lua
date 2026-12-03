local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")

-- Deixa qualquer conteúdo tocável, na área em que ele foi pintado.
local LinhaTocavel = InputContainer:extend{
    ao_tocar = nil,
}

function LinhaTocavel:init()
    self.ges_events = {
        TocarLinha = { GestureRange:new{ ges = "tap", range = function() return self.area end } },
    }
end

function LinhaTocavel:getSize()
    return self[1]:getSize()
end

function LinhaTocavel:paintTo(bb, x, y)
    local tamanho = self[1]:getSize()
    self.area = Geom:new{ x = x, y = y, w = tamanho.w, h = tamanho.h }
    self[1]:paintTo(bb, x, y)
end

function LinhaTocavel:onTocarLinha()
    if self.ao_tocar then
        self.ao_tocar()
    end
    return true
end

return LinhaTocavel
