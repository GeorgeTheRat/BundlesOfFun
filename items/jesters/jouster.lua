BundlesOfFun.Joker {
    key = "jouster",
    name = "Jouster",
    bundle = "jesters",
    config = { extra = { xmult = 2 } },
    pos = { x = 1, y = 4 },
    attributes = { "xmult" },
    cost = 6,
    rarity = 1,
    blueprint_compat = true,
    atlas = "joker",
    loc_vars = function(self, info_queue, card)
        return { vars = { card.ability.extra.xmult } }
    end,
    calculate = function(self, card, context)
        if context.joker_main then
            local chips_remaining = G.GAME.blind.chips - G.GAME.chips
            local scoring = hand_chips * mult
            local boosted_scoring = scoring * card.ability.extra.xmult
            if scoring < chips_remaining and boosted_scoring >= chips_remaining then
                return {
                    xmult = card.ability.extra.xmult
                }
            end
        end
    end,
    joker_display_def = function()
        return {
            text = {
                {
                    border_nodes = {
                        {
                            ref_table = "card.joker_display_values",
                            ref_value = "xmult",
                            retrigger_type = "*"
                        }
                    }
                }
            },
            calc_function = function(card)
                card.joker_display_values.xmult = "X" .. card.ability.extra.xmult .. "?"
            end
        }
    end
}