local FrameContainer = require("ui/widget/container/framecontainer")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local TextBoxWidget = require("ui/widget/textboxwidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local TextWidget = require("ui/widget/textwidget")
local VerticalSpan = require("ui/widget/verticalspan")
local Estilo = require("fuxico/componentes/estilo")

-- Cartão invertido: tudo o que a IA escreveu fica nele (veja docs/design.md). `notas` são linhas
-- pequenas no pé do cartão. Com `topicos`, cada um vira um item, em letra maior.
local CartaoIA = FrameContainer:extend{
    largura = nil,
    titulo = nil,
    texto = "",
    topicos = nil,
    notas = nil,
}

local function caixa(texto, face, largura, negrito)
    return TextBoxWidget:new{
        text = texto,
        face = face,
        bold = negrito,
        fgcolor = Estilo.branco,
        bgcolor = Estilo.preto,
        width = largura,
    }
end

function CartaoIA:init()
    self.bordersize = 0
    self.radius = Estilo.raio_cartao
    self.padding = Estilo.espaco
    self.background = Estilo.preto
    local interno = self.largura - 2 * Estilo.espaco
    local conteudo = VerticalGroup:new{ align = "left" }
    if self.titulo then
        table.insert(conteudo, caixa("✦ " .. self.titulo, self.topicos and Estilo.texto() or Estilo.pequeno(), interno, true))
        table.insert(conteudo, VerticalSpan:new{ width = Estilo.espaco_pequeno })
    end
    if self.topicos then
        self:_porTopicos(conteudo, interno)
    else
        table.insert(conteudo, caixa(self.texto, Estilo.texto(), interno))
    end
    if self.notas and #self.notas > 0 then
        table.insert(conteudo, VerticalSpan:new{ width = Estilo.espaco_pequeno })
        table.insert(conteudo, caixa(table.concat(self.notas, "\n"), Estilo.pequeno(), interno))
    end
    self[1] = conteudo
end

function CartaoIA:_porTopicos(conteudo, interno)
    for i, topico in ipairs(self.topicos) do
        if i > 1 then
            table.insert(conteudo, VerticalSpan:new{ width = Estilo.espaco })
        end
        local marca = TextWidget:new{ text = "•  ", face = Estilo.grande(), fgcolor = Estilo.branco, bgcolor = Estilo.preto }
        table.insert(conteudo, HorizontalGroup:new{
            align = "top",
            marca,
            caixa(topico, Estilo.grande(), interno - marca:getSize().w),
        })
    end
end

return CartaoIA
