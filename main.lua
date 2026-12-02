local InfoMessage = require("ui/widget/infomessage")
local T = require("ffi/util").template
local Trapper = require("ui/trapper")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local util = require("util")
local _ = require("fuxico/traducao")

local BotaoVoltar = require("fuxico/componentes/botao_voltar")
local Configuracoes = require("fuxico/configuracoes")
local GavetaQuemE = require("fuxico/telas/gaveta_quem_e")
local IntegracaoZen = require("fuxico/integracao_zen")
local Menu = require("fuxico/menu")
local Semia = require("fuxico/semia")
local TelaMencoes = require("fuxico/telas/tela_mencoes")

-- Quantos nomes guardar já buscados neste livro. Buscar de novo o mesmo nome é na hora.
local NOMES_GUARDADOS = 5

local Fuxico = WidgetContainer:extend{
    name = "fuxico",
    is_doc_only = true,
}

function Fuxico:init()
    self.buscas = {}
    self.ui.menu:registerToMainMenu(self)
    if self.ui.highlight then
        self.ui.highlight:addToHighlightDialog("13_fuxico_quem_e", function(destaque)
            return self:_botaoQuemE(destaque)
        end)
    end
    if self.ui.dictionary and self.ui.dictionary.addToDictButtons then
        self.ui.dictionary:addToDictButtons(self:_botaoDicionario())
    end
    if self.ui.view and self.ui.registerTouchZones then
        self.botao_voltar = BotaoVoltar:new{ ui = self.ui }
    end
    -- O Zen OS pode carregar depois do Fuxico; onReaderReady tenta de novo.
    IntegracaoZen.aplicar()
end

function Fuxico:onReaderReady()
    IntegracaoZen.aplicar()
end

function Fuxico:onCloseDocument()
    self.buscas = {}
    if self.botao_voltar then
        self.botao_voltar:esconder()
    end
end

function Fuxico:addToMainMenu(menu_items)
    menu_items.fuxico = Menu.itens(self)
end

function Fuxico:_disponivel()
    return self.ui.rolling ~= nil and self.ui.document ~= nil
end

function Fuxico:_botaoQuemE(destaque)
    return {
        text = _("Who is this?"),
        show_in_highlight_dialog_func = function()
            return destaque.selected_text ~= nil and self:_mostrarBotao(destaque.selected_text.text)
        end,
        callback = function()
            local texto = util.cleanupSelectedText(destaque.selected_text.text)
            local corte = destaque.selected_text.pos0
            destaque:onClose()
            self:quemE(texto, corte)
        end,
    }
end

function Fuxico:_mostrarBotao(texto)
    if not self:_disponivel() or not texto or texto == "" then
        return false
    end
    if not Configuracoes:ler("so_nomes_proprios") then
        return true
    end
    return Semia.pareceNome(texto)
end

function Fuxico:_botaoDicionario()
    return {
        id = "fuxico_quem_e",
        text = _("Who is this?"),
        conditional = true,
        show_func = function(janela)
            return not janela.is_wiki and self:_mostrarBotao(janela.word)
        end,
        callback = function(janela)
            local texto = util.cleanupSelectedText(janela.word)
            local selecao = janela.highlight and janela.highlight.selected_text
            local corte = selecao and selecao.pos0 or self.ui.document:getXPointer()
            janela:onClose()
            self:quemE(texto, corte)
        end,
    }
end

-- Busca guardada: a lista de resultados do livro inteiro para esse nome, ou nil.
function Fuxico:_buscaGuardada(chave)
    for i, busca in ipairs(self.buscas) do
        if busca.chave == chave then
            table.remove(self.buscas, i)
            table.insert(self.buscas, 1, busca)
            return busca.resultados
        end
    end
end

function Fuxico:_guardarBusca(chave, resultados)
    table.insert(self.buscas, 1, { chave = chave, resultados = resultados })
    while #self.buscas > NOMES_GUARDADOS do
        table.remove(self.buscas)
    end
end

function Fuxico:quemE(texto, corte, forcar)
    if self.botao_voltar then
        self.botao_voltar:esconder()
    end
    Trapper:wrap(function()
        local documento = self.ui.document
        local chave = Semia.limpar(texto)
        local resultados = self:_buscaGuardada(chave)
        if not resultados then
            -- Cartão no meio da tela, como os avisos do KOReader. Tocar nele cancela a busca.
            local aviso = InfoMessage:new{
                text = T(_("Looking for mentions of “%1”…\n\nTap to cancel."), texto),
                show_icon = false,
                alignment = "center",
            }
            UIManager:show(aviso)
            UIManager:forceRePaint()
            local completo
            completo, resultados = Trapper:dismissableRunInSubprocess(function()
                return Semia.buscarNoLivro(documento, texto)
            end, aviso)
            if not completo then
                return
            end
            -- O Trapper não fecha um aviso que não é dele. Tira o callback de cancelar antes
            -- de fechar, senão fechar o aviso tentaria cancelar uma busca que já acabou.
            aviso.dismiss_callback = nil
            UIManager:close(aviso)
            self:_guardarBusca(chave, resultados or {})
        end
        local resultado = Semia.montar(self:_contexto(), texto, resultados, corte)
        if resultado.total == 0 then
            UIManager:show(InfoMessage:new{ text = _("No mentions found up to this point.") })
            return
        end
        if Configuracoes:ler("abrir_tela_completa") and (resultado.parece_nome or forcar or not Configuracoes:ler("so_nomes_proprios")) then
            self:_mostrarTela(resultado)
        else
            self:_mostrarGaveta(resultado, texto, corte, forcar)
        end
    end)
end

function Fuxico:_contexto()
    local documento = self.ui.document
    local toc = self.ui.toc
    return {
        comparar = function(a, b) return documento:compareXPointers(a, b) end,
        pagina = function(xp) return documento:getPageFromXPointer(xp) end,
        capitulo = function(xp) return toc and toc:getTocTitleByPage(xp) or "" end,
        pagina_atual = self.ui:getCurrentPage(),
        total_paginas = documento:getPageCount(),
    }
end

function Fuxico:_mostrarGaveta(resultado, texto, corte, forcar)
    UIManager:show(GavetaQuemE:new{
        resultado = resultado,
        forcar = forcar,
        ao_ir = function(mencao)
            self:_irPara(mencao, resultado, function()
                self:_mostrarGaveta(resultado, texto, corte, forcar)
            end)
        end,
        ao_ver_todas = function() self:_mostrarTela(resultado) end,
        ao_dicionario = function() self.ui.dictionary:onLookupWord(texto) end,
        ao_buscar = function() self.ui.search:onShowFulltextSearchInput(texto) end,
        ao_mostrar_mesmo_assim = function() self:_mostrarGaveta(resultado, texto, corte, true) end,
    })
end

function Fuxico:_mostrarTela(resultado, ordem, pagina)
    UIManager:show(TelaMencoes:new{
        resultado = resultado,
        ordem = ordem,
        pagina_inicial = pagina,
        ao_ir = function(mencao, onde)
            self:_irPara(mencao, resultado, function()
                self:_mostrarTela(resultado, onde.ordem, onde.pagina)
            end)
        end,
    })
end

-- Pula para a menção e deixa o botão "‹ Menções de X" para voltar à lista de onde veio.
function Fuxico:_irPara(mencao, resultado, reabrir)
    self.ui.link:addCurrentLocationToStack()
    self.ui.rolling:onGotoXPointer(mencao.xp, mencao.xp)
    if self.botao_voltar then
        self.botao_voltar:mostrar(resultado.nome, reabrir)
    end
end

return Fuxico
