local Event = require("ui/event")
local UIManager = require("ui/uimanager")
local logger = require("logger")
local Screen = require("device").screen

local SAIDA = os.getenv("FUXICO_TESTE_SAIDA") or "/tmp"

local function log(...)
    logger.info("FUXICO-TESTE", ...)
    local f = io.open(SAIDA .. "/log.txt", "a")
    if f then
        local partes = {}
        for i = 1, select("#", ...) do
            table.insert(partes, tostring((select(i, ...))))
        end
        f:write(table.concat(partes, " "), "\n")
        f:close()
    end
end

local function foto(nome)
    UIManager:forceRePaint()
    local ok, err = Screen:shot(SAIDA .. "/" .. nome .. ".png")
    log("foto", nome, ok, err)
end

local function topo()
    local pilha = UIManager._window_stack
    return pilha[#pilha] and pilha[#pilha].widget
end

local passos = {}
local function passo(espera, f)
    table.insert(passos, { espera = espera, f = f })
end

local function rodar(i)
    local p = passos[i]
    if not p then
        log("fim")
        UIManager:quit()
        return
    end
    UIManager:scheduleIn(p.espera, function()
        local ok, err = xpcall(p.f, debug.traceback)
        if not ok then
            log("ERRO no passo", i, err)
        end
        rodar(i + 1)
    end)
end

local ReaderUI = require("apps/reader/readerui")
local estado = {}

local function primeiraAntesDaPagina(texto, pagina)
    local ui = ReaderUI.instance
    local doc = ui.document
    local achados = doc:findAllText(texto, false, 5, 5000, false, 0x00FF + 0x1000) or {}
    local escolhido
    for _, r in ipairs(achados) do
        if doc:getPageFromXPointer(r.start) <= pagina then
            escolhido = r
        end
    end
    log("ocorrências de", texto, #achados, "escolhida", escolhido and escolhido.start)
    return escolhido
end

passo(4, function()
    local ui = ReaderUI.instance
    log("leitor", ui ~= nil, "fuxico", ui and ui.fuxico ~= nil, "páginas", ui and ui.document:getPageCount())
    ui:handleEvent(Event:new("GotoPage", 60))
end)

passo(2, function()
    local ui = ReaderUI.instance
    estado.pagina = ui:getCurrentPage()
    log("página atual", estado.pagina)
    foto("01-pagina")
    local r = primeiraAntesDaPagina("Capitu", estado.pagina + 1)
    estado.capitu = r
    ui.highlight.selected_text = { text = "Capitu", pos0 = r.start, pos1 = r["end"] }
    local botao = ui.highlight._highlight_buttons["13_fuxico_quem_e"](ui.highlight)
    log("botão para Capitu", botao.text, botao.show_in_highlight_dialog_func())
    ui.highlight:onShowHighlightMenu()
end)

passo(2, function()
    foto("02-menu-selecao-capitu")
    local dialogo = topo()
    if dialogo and dialogo.onClose then dialogo:onClose() end
    local ui = ReaderUI.instance
    local r = primeiraAntesDaPagina("cerca", estado.pagina + 1)
    ui.highlight.selected_text = { text = "cerca", pos0 = r.start, pos1 = r["end"] }
    local botao = ui.highlight._highlight_buttons["13_fuxico_quem_e"](ui.highlight)
    log("botão para cerca", botao.show_in_highlight_dialog_func())
    ui.highlight:onShowHighlightMenu()
end)

passo(2, function()
    foto("03-menu-selecao-cerca")
    local dialogo = topo()
    if dialogo and dialogo.onClose then dialogo:onClose() end
    local ui = ReaderUI.instance
    ui.highlight.selected_text = nil
    ui.fuxico:quemE("Capitu", estado.capitu.start)
end)

passo(5, function()
    foto("04-gaveta-capitu")
    local gaveta = topo()
    log("topo depois do quemE", gaveta and gaveta.name or tostring(gaveta), gaveta and gaveta.resultado and gaveta.resultado.total)
    if gaveta and gaveta.ao_ver_todas then
        gaveta:fechar()
        gaveta.ao_ver_todas()
    end
end)

passo(3, function()
    foto("05-tela-mencoes")
    local tela = topo()
    if tela and tela.onPaginaSeguinte then tela:onPaginaSeguinte() end
end)

passo(2, function()
    foto("06-tela-mencoes-pagina-2")
    local tela = topo()
    if tela and tela.lista then
        tela.ordem = "capitulo"
        tela.pagina = 1
        tela:_ordenar()
        tela:_remontar()
    end
end)

passo(2, function()
    foto("07-tela-mencoes-por-capitulo")
    local tela = topo()
    if tela and tela.lista and tela.lista[1] then
        local mencao = tela.lista[1]
        tela:fechar()
        tela.ao_ir(mencao)
    end
end)

passo(3, function()
    local ui = ReaderUI.instance
    log("depois de ir até a menção, página", ui:getCurrentPage())
    foto("08-pulou-para-mencao")
    ui:handleEvent(Event:new("GoBackLink"))
end)

passo(2, function()
    local ui = ReaderUI.instance
    log("depois do voltar, página", ui:getCurrentPage())
    local r = primeiraAntesDaPagina("Cerca", estado.pagina + 1)
    ui.fuxico:quemE("Cerca", r.start)
end)

passo(4, function()
    foto("09-gaveta-nao-parece-nome")
    local gaveta = topo()
    if gaveta and gaveta.fechar then gaveta:fechar() end
    local ui = ReaderUI.instance
    local r
    for _, achado in ipairs(ui.document:findAllText("Escobar", false, 5, 5000, false, 0x00FF + 0x1000) or {}) do
        if achado.start:find("DocFragment%[28%]") then r = achado break end
    end
    log("primeira do Escobar no capítulo 28", r and r.start)
    ui:handleEvent(Event:new("GotoPage", ui.document:getPageFromXPointer(r.start)))
    estado.escobar = r
end)

passo(2, function()
    local ui = ReaderUI.instance
    ui.fuxico:quemE("Escobar", estado.escobar.start)
end)

passo(4, function()
    foto("10-gaveta-escobar-sumico")
    local gaveta = topo()
    if gaveta and gaveta.fechar then gaveta:fechar() end
    local ui = ReaderUI.instance
    local itens = ui.fuxico and require("fuxico/menu").itens(ui.fuxico)
    log("menu", itens and itens.text, itens and #itens.sub_item_table, itens and itens.sub_item_table[1].text)
    itens.sub_item_table[2].callback()
end)

passo(2, function()
    foto("11-sobre")
    local janela = topo()
    if janela and janela.onClose then janela:onClose() end
    local ui = ReaderUI.instance
    ui:handleEvent(Event:new("GotoPage", estado.pagina))
end)

local function botaoNoDicionario(janela)
    return janela and janela.button_table and janela.button_table:getButtonById("fuxico_quem_e")
end

local function abrirDicionario(palavra)
    local ui = ReaderUI.instance
    local r = primeiraAntesDaPagina(palavra, estado.pagina + 1)
    ui.highlight.selected_text = { text = palavra, pos0 = r.start, pos1 = r["end"] }
    ui.dictionary:onLookupWord(palavra, false, nil, ui.highlight)
end

passo(2, function()
    abrirDicionario("cerca")
end)

passo(3, function()
    foto("12-dicionario-cerca")
    local janela = topo()
    log("dicionário de cerca", janela and janela.word, "botão", botaoNoDicionario(janela) ~= nil)
    if janela and janela.onClose then janela:onClose() end
end)

passo(2, function()
    abrirDicionario("Capitu")
end)

passo(3, function()
    foto("13-dicionario-capitu")
    local janela = topo()
    local botao = botaoNoDicionario(janela)
    log("dicionário de Capitu", janela and janela.word, "botão", botao and botao.text)
    if botao then botao.callback() end
end)

passo(5, function()
    foto("14-gaveta-pelo-dicionario")
    local gaveta = topo()
    log("gaveta pelo dicionário", gaveta and gaveta.resultado and gaveta.resultado.total)
    if gaveta and gaveta.fechar then gaveta:fechar() end
end)

local function fux() return ReaderUI.instance.fuxico end

local function fecharJanelas()
    local ui = ReaderUI.instance
    for _ = 1, 5 do
        local janela = topo()
        if not janela or janela == ui then break end
        if janela.fechar then janela:fechar() elseif janela.onClose then janela:onClose() else break end
    end
end

passo(2, function()
    fecharJanelas()
    local ui = ReaderUI.instance
    local r = primeiraAntesDaPagina("Capitu", estado.pagina + 1)
    estado.alvo = r
    ui:handleEvent(Event:new("GotoPage", ui.document:getPageFromXPointer(r.start)))
end)

passo(2, function()
    local ui = ReaderUI.instance
    local r = estado.alvo
    ui.highlight.selected_text = { text = "Capitu", pos0 = r.start, pos1 = r["end"] }
    local botao = ui.highlight._highlight_buttons["14_fuxico_parei_aqui"](ui.highlight)
    log("botão parei aqui", botao.text, botao.show_in_highlight_dialog_func())
    botao.callback()
    estado.marca_pagina = ui.document:getPageFromXPointer(r.start)
end)

passo(3, function()
    local f = fux()
    log("marca ativa", f.marcador:ativo(), "salva", ReaderUI.instance.doc_settings:readSetting("fuxico_parei_aqui") ~= nil)
    foto("15-parei-aqui-destacada")
    ReaderUI.instance:handleEvent(Event:new("GotoPage", estado.marca_pagina - 1))
end)

passo(2, function()
    log("voltar uma página mantém a marca", fux().marcador:ativo())
    ReaderUI.instance:handleEvent(Event:new("GotoPage", estado.marca_pagina))
end)

passo(2, function()
    log("de volta na página da marca, ativa", fux().marcador:ativo())
    ReaderUI.instance:handleEvent(Event:new("GotoPage", estado.marca_pagina + 1))
end)

passo(2, function()
    log("avançar uma página apaga a marca", not fux().marcador:ativo(),
        "salva", ReaderUI.instance.doc_settings:readSetting("fuxico_parei_aqui") ~= nil)
end)

passo(2, function()
    local ui = ReaderUI.instance
    local f = fux()
    log("referência da página mais lida", f:_paginaDaReferencia(), "página atual", ui:getCurrentPage())
    ui:handleEvent(Event:new("GotoPage", 150))
end)

passo(3, function()
    local f = fux()
    log("botão mais lida depois do pulo", f.botao_mais_lida:visivel(), "referência", f:_paginaDaReferencia())
    foto("16-botao-mais-lida")
    f:irMaisLida()
end)

passo(3, function()
    local ui = ReaderUI.instance
    log("depois de voltar à mais lida, página", ui:getCurrentPage(), "botão", fux().botao_mais_lida:visivel())
end)

if os.getenv("FUXICO_TESTE_SAIDA") then
    rodar(1)
end
