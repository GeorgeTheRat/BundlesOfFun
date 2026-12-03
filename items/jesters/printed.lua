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
    end
}