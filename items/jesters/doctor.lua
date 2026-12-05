BundlesOfFun.Joker {
    key = "doctor",
    name = "Doctor",
    bundle = "jesters",
    pos = { x = 10, y = 3 },
    attributes = { "xmult", "scaling", "reset", "economy", "hands", "sell_value" },
    cost = 6,
    rarity = 1,
    blueprint_compat = true,
    atlas = "joker",
    loc_vars = function(self, info_queue, card)
        return { vars = { math.max(1, 1 + (card.ability.extra_value or 0)) } }
    end,
    calculate = function(self, card, context)
        if context.joker_main then
            return {
                xmult = math.max(1, 1 + (card.ability.extra_value or 0)),
                colour = G.C.MULT
            }
        end
        if context.after and (card.ability.extra_value or 0) > 0 and not context.blueprint then
            SMODS.reset_card(card, {
                ref_table = card.ability,
                ref_value = "extra_value",
                reset_value = 0,
            })
            card:set_cost()
        end
        if context.end_of_round and not context.main_eval and not context.blueprint then
            local hand_value = 0
            if not G.GAME.modifiers.no_extra_hand_money then
                hand_value = (G.GAME.current_round.hands_left or 0) * (G.GAME.modifiers.money_per_hand or 1)
            end
            if hand_value > 0 then
                card.ability.extra_value = (card.ability.extra_value or 0) + hand_value
                card:set_cost()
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
                            ref_value = "display_xmult",
                            retrigger_type = "^",
                            signed = "X"
                        }
                    }
                }
            },
            calc_function = function(card)
                card.joker_display_values.display_xmult = math.max(1, 1 + (card.ability.extra_value or 0))
            end
        }
    end
}