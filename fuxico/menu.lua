local InfoMessage = require("ui/widget/infomessage")
local UIManager = require("ui/uimanager")
local T = require("ffi/util").template
local _ = require("fuxico/traducao")
local N_ = _.ngettext

local Configuracoes = require("fuxico/configuracoes")

local REPOSITORIO = "https://github.com/Faniquito-Labs/fuxico.koplugin"

-- Opções do aviso de sumiço, em páginas. Uma lista curta é mais clara que um seletor de números.
local OPCOES_SUMICO = { 10, 20, 30, 50, 100 }

-- Dias parado para avisar ao abrir o livro; 0 é nunca.
local OPCOES_PARADA = { 0, 2, 3, 7, 15 }

local Menu = {}

local function dias(n)
    if n == 0 then
        return _("never")
    end
    return T(N_("1 day", "%1 days", n), n)
end

local function caixa(texto, chave)
    return {
        text = texto,
        checked_func = function() return Configuracoes:ler(chave) end,
        callback = function() Configuracoes:alternar(chave) end,
    }
end

local function versao(plugin)
    local ok, meta = pcall(dofile, plugin.path .. "/_meta.lua")
    return ok and meta and meta.version or "?"
end

function Menu.itens(plugin)
    return {
        text = _("Fuxico"),
        sorting_hint = "tools",
        sub_item_table = {
            {
                text = _("What happened?"),
                callback = function() plugin:oQueRolou() end,
            },
            {
                text = _("Who's in the scene?"),
                callback = function() plugin:quemTaNaCena() end,
            },
            {
                text = _("Go to where I stopped"),
                callback = function() plugin:irParada() end,
            },
            {
                text = _("Go to the furthest page read"),
                callback = function() plugin:irMaisLida() end,
            },
            caixa(_("Button to return to the furthest page read"), "mostrar_botao_mais_lida"),
            {
                text_func = function()
                    return T(_("Remind me after a break: %1"), dias(Configuracoes:ler("aviso_parada_dias")))
                end,
                sub_item_table_func = function()
                    local opcoes = {}
                    for __, n in ipairs(OPCOES_PARADA) do
                        table.insert(opcoes, {
                            text = dias(n),
                            radio = true,
                            checked_func = function() return Configuracoes:ler("aviso_parada_dias") == n end,
                            callback = function() Configuracoes:gravar("aviso_parada_dias", n) end,
                        })
                    end
                    return opcoes
                end,
            },
            {
                text = _("“Who is this?” settings"),
                sub_item_table = {
                    caixa(_("Only on proper names"), "so_nomes_proprios"),
                    {
                        text_func = function()
                            local paginas = Configuracoes:ler("aviso_sumico_paginas")
                            return T(N_("Warn when missing for: 1 page", "Warn when missing for: %1 pages", paginas), paginas)
                        end,
                        sub_item_table_func = function()
                            local opcoes = {}
                            for __, paginas in ipairs(OPCOES_SUMICO) do
                                table.insert(opcoes, {
                                    text = T(N_("1 page", "%1 pages", paginas), paginas),
                                    radio = true,
                                    checked_func = function()
                                        return Configuracoes:ler("aviso_sumico_paginas") == paginas
                                    end,
                                    callback = function()
                                        Configuracoes:gravar("aviso_sumico_paginas", paginas)
                                    end,
                                })
                            end
                            return opcoes
                        end,
                    },
                    caixa(_("Show the timeline thumbnail"), "mostrar_miniatura"),
                    caixa(_("Skip the drawer and open the list of mentions"), "abrir_tela_completa"),
                },
            },
            {
                text = _("About and privacy"),
                keep_menu_open = true,
                callback = function()
                    UIManager:show(InfoMessage:new{
                        text = T(_([[Fuxico %1

"Who is this?" only searches the book on this device. No text from the book leaves your e-reader.

%2]]), versao(plugin), REPOSITORIO),
                    })
                end,
            },
        },
    }
end

return Menu
