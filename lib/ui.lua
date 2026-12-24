-- shared Joker Display definition for fish
function BundlesOfFun.fish_joker_display_def(effect)
    local definition = {
        reminder_text = {
            { text = "(" },
            { ref_table = "card.ability.extra", ref_value = "rounds_remaining" },
            { text = "/" },
            { ref_table = "card.joker_display_values", ref_value = "fish_rounds_total" },
            { text = ")" },
        },
        calc_function = function(card)
            local base_rounds = BOF.nc(card, "config", "center", "config", "extra", "rounds_remaining") or card.ability.extra.rounds_remaining
            card.joker_display_values.fish_rounds_total = base_rounds + (card.ability.bof_fish_extra_rounds_applied or 0)
        end,
        style_function = function(card, text, reminder_text)
            local changed = false
            local children = BOF.nc(reminder_text, "children")
            if children then
                local colour = card.ability.extra.rounds_remaining <= 1 and not card.ability.hooked and G.C.RED or G.C.UI.TEXT_INACTIVE
                for i = 2, 4 do
                    local child = children[i]
                    if child and child.config.colour ~= colour then
                        child.config.colour = colour
                        changed = true
                    end
                end
            end
            return changed
        end
    }
    if effect == "chips" then definition.text = { { ref_table = "card.ability.extra", ref_value = "chips", signed = true, colour = G.C.CHIPS } }
    elseif effect == "mult" then definition.text = { { ref_table = "card.ability.extra", ref_value = "mult", signed = true, colour = G.C.MULT } }
    elseif effect == "xmult" then definition.text = { { border_nodes = { { ref_table = "card.ability.extra", ref_value = "xmult", signed = "X", retrigger_type = "^" } } } }
    elseif effect == "dollars" then definition.text = { { ref_table = "card.ability.extra", ref_value = "dollars", signed = "$", colour = G.C.MONEY } }
    elseif effect == "balance_percent" then
        definition.text = { {
            border_nodes = {
                { ref_table = "card.ability.extra", ref_value = "balance_percent" },
                { text = "%" }
            },
            border_colour = G.C.PLASMA
        } }
    end
    return definition
end
if JokerDisplay and type(JokerDisplay.get_display_areas) == "function" then
    local original_get_display_areas = JokerDisplay.get_display_areas
    function JokerDisplay.get_display_areas()
        local areas = original_get_display_areas()
        if G.consumeables and not BOF.contains(areas, G.consumeables) then
            areas[#areas + 1] = G.consumeables
        end
        return areas
    end
end
if JokerDisplay and type(CardArea.draw) == "function" then
    local original_cardarea_draw = CardArea.draw
    function CardArea:draw(...)
        local show_count = self == G.consumeables and JokerDisplay.config
            and JokerDisplay.config.joker_count and not G.OVERLAY_MENU
        if not show_count then
            return original_cardarea_draw(self, ...)
        end
        local area_uibox = self.children and self.children.area_uibox
        if area_uibox and area_uibox.FRAME then area_uibox.FRAME.DRAW = G.FRAMES.DRAW end
        local ui_root = area_uibox and area_uibox.UIRoot
        local children = ui_root and ui_root.children
        if children and self.states.visible then
            local container_row = children[1]
            if container_row and container_row.draw_self then
                container_row:draw_self()
            end
        end
        local result = original_cardarea_draw(self, ...)
        if children and self.states.visible then
            local count_row = children[2]
            for _, child in ipairs(count_row and count_row.children or {}) do
                if child.draw_self then
                    child:draw_self()
                end
            end
        end
        return result
    end
end

-- credit tags
SMODS.Tag {
    key = "credit_george",
    pos = { x = 0, y = 0 },
    atlas = "credit",
    no_collection = true,
    no_mod_badges = true,
    in_pool = function()
        return false
    end
}
SMODS.Tag {
    key = "credit_glitch",
    pos = { x = 1, y = 0 },
    atlas = "credit",
    no_collection = true,
    no_mod_badges = true,
    in_pool = function()
        return false
    end
}
SMODS.Tag {
    key = "credit_amo",
    pos = { x = 3, y = 1 },
    atlas = "credit",
    no_collection = true,
    no_mod_badges = true,
    in_pool = function()
        return false
    end
}
SMODS.Tag {
    key = "credit_marffe",
    pos = { x = 2, y = 0 },
    atlas = "credit",
    no_collection = true,
    no_mod_badges = true,
    in_pool = function()
        return false
    end
}
SMODS.Tag {
    key = "credit_revo",
    pos = { x = 2, y = 1 },
    atlas = "credit",
    no_collection = true,
    no_mod_badges = true,
    in_pool = function()
        return false
    end
}
SMODS.Tag {
    key = "credit_arc",
    pos = { x = 1, y = 1 },
    atlas = "credit",
    no_collection = true,
    no_mod_badges = true,
    in_pool = function()
        return false
    end
}
SMODS.Tag {
    key = "credit_sophe",
    pos = { x = 4, y = 0 },
    atlas = "credit",
    no_collection = true,
    no_mod_badges = true,
    in_pool = function()
        return false
    end
}
SMODS.Tag {
    key = "credit_lapsem",
    pos = { x = 0, y = 1 },
    atlas = "credit",
    no_collection = true,
    no_mod_badges = true,
    in_pool = function()
        return false
    end
}
SMODS.Tag {
    key = "credit_minty",
    pos = { x = 3, y = 0 },
    atlas = "credit",
    no_collection = true,
    no_mod_badges = true,
    in_pool = function()
        return false
    end
}
SMODS.Tag {
    key = "credit_drunk",
    pos = { x = 4, y = 1 },
    atlas = "credit",
    no_collection = true,
    no_mod_badges = true,
    in_pool = function()
        return false
    end
}

-- basically just copying the function in engine/ui.lua to generate tags in the collection
-- works well though
local function credit_tag_sprite(tag_key, tag_pos)
    local full_key = nil
    for k, _ in pairs(G.P_TAGS) do
        if k:sub(-#tag_key) == tag_key then
            full_key = k
            break
        end
    end
    local tag_def = G.P_TAGS[full_key]
    local tag_sprite = SMODS.create_sprite(
        0, 0,
        1.5, 1.5,
        SMODS.get_atlas(tag_def.atlas),
        tag_pos
    )
    tag_sprite.T.scale = 1
    tag_sprite:define_draw_steps({
        { shader = "dissolve", shadow_height = 0.05 },
        { shader = "dissolve" },
    })
    tag_sprite.float = true
    tag_sprite.states.hover.can = true
    tag_sprite.states.drag.can = false
    tag_sprite.states.collide.can = true
    tag_sprite.config = {
        tag = tag_def,
        force_focus = true
    }
    tag_sprite.hover = function(self)
        if not G.CONTROLLER.dragging.target
        and not G.CONTROLLER.using_touch
        and not self.hovering
        and self.states.visible then
            self.hovering = true
            self.hover_tilt = 3
            self:juice_up(0.05, 0.02)
            play_sound("paper1", math.random() * 0.1 + 0.55, 0.42)
            play_sound("tarot2", math.random() * 0.1 + 0.55, 0.09)
            self.ability_UIBox_table = generate_card_ui(
                tag_def,
                nil,
                {},
                'Tag',
                nil,
                false,
                nil,
                nil,
                tag_def
            )
            self.config.h_popup = G.UIDEF.card_h_popup(self)
            self.config.h_popup_config =
                (self.T.x > G.ROOM.T.w * 0.4)
                and {
                    align = 'cl',
                    offset = { x = -0.1, y = 0 },
                    parent = self
                }
                or {
                    align = 'cr',
                    offset = { x = 0.1, y = 0 },
                    parent = self
                }
            Node.hover(self)
        end
    end
    tag_sprite.stop_hover = function(self)
        self.hovering = false
        Node.stop_hover(self)
        self.hover_tilt = 0
    end
    if BundlesOfFun.config.evil_dih then
        tag_sprite:juice_up(28, 37)
    else
        tag_sprite:juice_up(0.1, 0.3)
    end
    return {
        n = G.UIT.C,
        config = {
            align = "cm",
            padding = 0.1
        },
        nodes = {
            {
                n = G.UIT.O,
                config = {
                    object = tag_sprite,
                    focus_with_object = true,
                    w = 1.5,
                    h = 1.5
                }
            }
        }
    }
end

-- store reference to tab content
G.FUNCS.bof_store_tab_ref = function(e)
    local p = e.parent
    while p do
        if p.config and p.config.object and p.config.object.UIRoot then
            BundlesOfFun.tab_content_box = p
            break
        end
        p = p.parent
    end
    e.config.func = nil
end

-- config tab with... well what do you expect
SMODS.current_mod.config_tab = function()
    return {
        n = G.UIT.ROOT,
        config = {
            emboss = 0.05,
            minh = 6,
            r = 0.1,
            minw = 10,
            align = "cm",
            padding = 0.3,
            colour = G.C.BLACK,
        },
        nodes = {
            { n = G.UIT.R, config = { align = "cm", padding = 0.2, r = 0.1, emboss = 0.05, colour = G.C.SET.Joker }, nodes = {
                create_toggle {
                    label = "Custom Sounds",
                    ref_table = BundlesOfFun.config,
                    ref_value = "custom_sounds",
                }
            }},
            { n = G.UIT.R, config = { align = "cm", padding = 0.2, r = 0.1, emboss = 0.05, colour = G.C.SET.Joker }, nodes = {
                create_toggle {
                    label = "evil dih (joke setting)",
                    ref_table = BundlesOfFun.config,
                    ref_value = "evil_dih",
                },
                create_toggle {
                    label = "dih jiggle (EXTREMELY ANNOYING)",
                    ref_table = BundlesOfFun.config,
                    ref_value = "dih_jiggle",
                }
            }}
        }
    }
end

-- create toggle ui element for bundle
local function bundle_toggle(item, colour)
    return { n = G.UIT.R, config = { align = "cm" }, nodes = {
        create_toggle {
            label = localize("bof_" .. item),
            active_colour = colour,
            col = true,
            label_scale = 0.4,
            ref_table = BundlesOfFun.config.bundles,
            ref_value = item,
            callback = function()
                BundlesOfFun.on_bundle_toggle(item)
            end,
            align = "cm"
        }
    }}
end

-- define the tabs for bundles and credits
SMODS.current_mod.extra_tabs = function()
    return {
        {
            label = "Bundles",
            tab_definition_function = function()
                return {
                    n = G.UIT.ROOT,
                    config = {
                        emboss = 0.05,
                        minh = 6,
                        r = 0.1,
                        minw = 10,
                        align = "cm",
                        padding = 0.2,
                        colour = G.C.BLACK,
                    },
                    nodes = {
                        { n = G.UIT.R, config = { align = "cm" }, nodes = {
                            { n = G.UIT.C, config = { align = "cm", padding = 0.1, r = 0.1, emboss = 0.05, colour = G.C.SET.Joker }, nodes = {
                                { n = G.UIT.R, config = { align = "cm" }, nodes = {
                                    { n = G.UIT.C, config = { align = "cm", padding = 0.1 }, nodes = {
                                        bundle_toggle("appetizers", G.C.bof_appetizers),
                                        bundle_toggle("jesters", G.C.bof_jesters),
                                        bundle_toggle("artisans", G.C.bof_artisans),
                                        bundle_toggle("normalities", G.C.bof_normalities),
                                        bundle_toggle("fables", G.C.bof_fables)
                                    }},
                                    { n = G.UIT.C, config = { align = "cm", padding = 0.1 }, nodes = {
                                        bundle_toggle("flats", G.C.bof_flats),
                                        bundle_toggle("minnows", G.C.bof_minnows),
                                        bundle_toggle("coupons", G.C.bof_coupons),
                                        bundle_toggle("enemies", G.C.bof_enemies),
                                        bundle_toggle("finishers", G.C.bof_finishers)
                                    }}
                                }},
                                { n = G.UIT.R, config = { align = "cm"}, nodes = {
                                    create_toggle {
                                        label = "Cross-Mod Content",
                                        active_colour = G.C.BLACK,
                                        col = true,
                                        label_scale = 0.35,
                                        ref_table = BundlesOfFun.config,
                                        ref_value = "crossmod",
                                        callback = BundlesOfFun.sync_all_crossmods,
                                        align = "cm"
                                    }
                                }}
                            }}
                        }},
                        { n = G.UIT.R, config = { align = "cm" }, nodes = {
                            { n = G.UIT.O, config = {
                                object = DynaText({
                                    string = { "Some items only appear if multiple sets are enabled" },
                                    colours = { G.C.WHITE },
                                    scale = 0.35,
                                    shadow = true,
                                    bump = true
                                })
                            } }
                        }},
                        { n = G.UIT.R, config = { func = "bof_store_tab_ref" } },
                    }
                }
            end
        },
        {
            label = "Credits",
            tab_definition_function = function()
                return {
                    n = G.UIT.ROOT,
                    config = {
                        emboss = 0.05,
                        minh = 6,
                        r = 0.1,
                        minw = 10,
                        align = "cm",
                        padding = 0.3,
                        colour = G.C.BLACK,
                    },
                    nodes = {
                        { n = G.UIT.C, config = { align = "cm", padding = 0.2, r = 0.1, emboss = 0.05, colour = G.C.SET.Joker }, nodes = {
                            { n = G.UIT.R, config = { align = "cm", minw = 5 }, nodes = {
                                credit_tag_sprite("credit_george", { x = 0, y = 0 }),
                                credit_tag_sprite("credit_glitch", { x = 1, y = 0 }),
                                credit_tag_sprite("credit_amo", { x = 2, y = 0 }),
                                credit_tag_sprite("credit_marffe", { x = 3, y = 0 }),
                                credit_tag_sprite("credit_revo", { x = 4, y = 0 }),
                            }},
                            { n = G.UIT.R, config = { align = "cm", minw = 5 }, nodes = {
                                credit_tag_sprite("credit_arc", { x = 0, y = 1 }),
                                credit_tag_sprite("credit_sophe", { x = 1, y = 1 }),
                                credit_tag_sprite("credit_lapsem", { x = 2, y = 1 }),
                                credit_tag_sprite("credit_minty", { x = 3, y = 1 }),
                                credit_tag_sprite("credit_drunk", { x = 4, y = 1 }),
                            }}
                        }}
                    }
                }
            end
        }
    }
end