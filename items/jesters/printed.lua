BundlesOfFun.Joker {
    key = "printed",
    name = "3D-Printed Joker",
    bundle = "jesters",
    pos = { x = 11, y = 3 },
    attributes = { "copying", "rarity" },
    cost = 10,
    rarity = 3,
    blueprint_compat = true,
    atlas = "joker",
    loc_vars = function(self, info_queue, card)
        if not card.area or card.area ~= G.jokers then return end
        if BOF.nc(G.jokers, "cards") then
            local seen = {}
            for _, other_joker in ipairs(G.jokers.cards) do
                if other_joker ~= card and other_joker:is_rarity("Common") then
                    local center = other_joker.config.center
                    if center and not seen[center.key] then
                        seen[center.key] = true
                        local res = center.loc_vars and type(center.loc_vars) == "function" and center:loc_vars({}, other_joker) or {}
                        local joker_name = localize({type = "name_text", set = res.set or center.set, key = res.key or center.key})
                        local compatible = center.blueprint_compat ~= false
                        local compat_text = localize(compatible and "k_compatible" or "k_incompatible")
                        local badge_element = {
                            n = G.UIT.C,
                            config = { align = "bm", minh = 0.4 },
                            nodes = {
                                {
                                    n = G.UIT.C,
                                    config = {
                                        align = "m",
                                        colour = mix_colours(compatible and G.C.GREEN or G.C.RED, G.C.JOKER_GREY, 0.8),
                                        r = 0.05,
                                        padding = 0.06
                                    },
                                    nodes = {
                                        { n = G.UIT.T, config = { text = " " .. compat_text .. " ", colour = G.C.UI.TEXT_LIGHT, scale = 0.32 * 0.8 } }
                                    }
                                }
                            }
                        }
                        info_queue[#info_queue + 1] = {
                            set = "Other",
                            key = "bof_printed_compat",
                            vars = { joker_name, elements = { badge_element } }
                        }
                    end
                end
            end
        end
    end,
    calculate = function(self, card, context)
        local effects = {}
        for _, other_joker in ipairs(G.jokers.cards) do
            if other_joker ~= card and other_joker:is_rarity("Common") then
                local effect = SMODS.blueprint_effect(card, other_joker, context)
                if effect then
                    table.insert(effects, effect)
                end
            end
        end
        if #effects > 0 then
            local ret = SMODS.merge_effects(effects)
            ret.colour = G.C.PURPLE
            return ret
        end
    end,
    joker_display_def = function()
        return {
            calc_function = function(card)
                if not card.joker_display_values.cycle_index then
                    card.joker_display_values.cycle_index = 1
                    card.joker_display_values.last_switch = G.TIMERS.REAL
                end
                local common_jokers = {}
                for _, other_joker in ipairs(G.jokers.cards) do
                    if other_joker ~= card and other_joker:is_rarity("Common") then
                        local def = JokerDisplay.Definitions[other_joker.config.center.key]
                        if def and (def.text or def.reminder_text or def.extra) then
                            table.insert(common_jokers, other_joker)
                        end
                    end
                end
                if #common_jokers > 0 then
                    local current_time = G.TIMERS.REAL or 0
                    if current_time - (card.joker_display_values.last_switch or 0) >= 3 then
                        card.joker_display_values.cycle_index = (card.joker_display_values.cycle_index % #common_jokers) + 1
                        card.joker_display_values.last_switch = current_time
                    end
                    if card.joker_display_values.cycle_index > #common_jokers then
                        card.joker_display_values.cycle_index = 1
                    end
                    local current_joker = common_jokers[card.joker_display_values.cycle_index]
                    if current_joker and JokerDisplay.Definitions[current_joker.config.center.key] then
                        JokerDisplay.copy_display(card, current_joker, current_joker.debuff, false, false)
                    else
                        JokerDisplay.copy_display(card, nil, false, false, true)
                    end
                else
                    JokerDisplay.copy_display(card, nil, false, false, true)
                end
            end,
            mod_function = function(card, mod_joker)
                local combined_modifiers = {}
                for _, other_joker in ipairs(G.jokers.cards) do
                    if other_joker ~= card and other_joker:is_rarity("Common") then
                        local def = JokerDisplay.Definitions[other_joker.config.center.key]
                        if BOF.nc(def, "mod_function") then
                            local modifiers = def.mod_function(card, other_joker)
                            if modifiers and type(modifiers) == "table" then
                                for k, v in pairs(modifiers) do
                                    if v and k ~= "text" then
                                        combined_modifiers[k] = (combined_modifiers[k] or 0) + v
                                    end
                                end
                            end
                        end
                    end
                end
                return combined_modifiers
            end,
            retrigger_function = function(card, scoring_hand, held_in_hand, joker_card)
                local total_retriggers = 0
                for _, other_joker in ipairs(G.jokers.cards) do
                    if other_joker ~= card and other_joker:is_rarity("Common") then
                        local def = JokerDisplay.Definitions[other_joker.config.center.key]
                        if BOF.nc(def, "retrigger_function") then
                            total_retriggers = total_retriggers + (def.retrigger_function(card, scoring_hand, held_in_hand, other_joker) or 0)
                        end
                    end
                end
                return total_retriggers
            end,
            get_blueprint_joker = function(card)
                if BOF.nc(card, "joker_display_values", "blueprint_ability_joker") then
                    return card.joker_display_values.blueprint_ability_joker
                end
                local common_jokers = {}
                for _, other_joker in ipairs(G.jokers.cards) do
                    if other_joker ~= card and other_joker:is_rarity("Common") then
                        local def = JokerDisplay.Definitions[other_joker.config.center.key]
                        if def and (def.text or def.reminder_text or def.extra) then
                            table.insert(common_jokers, other_joker)
                        end
                    end
                end
                if #common_jokers > 0 then
                    local cycle_index = BOF.nc(card, "joker_display_values", "cycle_index") or 1
                    if cycle_index > #common_jokers then
                        cycle_index = 1
                    end
                    return common_jokers[cycle_index]
                end
                return nil
            end
        }
    end
}