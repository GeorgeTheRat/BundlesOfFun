BundlesOfFun.Consumable {
    key = "koi_s",
    name = "Koi Small",
    bundle = "minnows",
    set = "Fish",
    pools = { ["fish_s"] = true },
    pos = { x = 4, y = 0 },
    attributes = { "balance" },
    config = {
        card_limit = 1,
        extra = {
            balance_percent = 10,
            rounds_remaining = 2
        }
    },
    cost = 4,
    atlas = "consumable",
    loc_vars = function(self, info_queue, card)
        return {
            vars = {
                card.ability.extra.balance_percent,
                card.ability.card_limit,
                card.ability.extra.rounds_remaining
            }
        }
    end,
    calculate = function(self, card, context)
        if context.joker_main then
            return {
                bof_balance_percent = card.ability.extra.balance_percent
            }
        end
        if context.end_of_round and context.main_eval and not context.repetition then
            if not card.ability.hooked then
                if card.ability.extra.rounds_remaining > 1 then
                    card.ability.extra.rounds_remaining = card.ability.extra.rounds_remaining - 1
                    return {
                        message = card.ability.extra.rounds_remaining .. ""
                    }
                else
                    SMODS.destroy_cards(card, { pinch_anim = true })
                    return {
                        message = localize("k_expired_ex")
                    }
                end
            else
                card.ability.hooked = nil
            end
        end
    end,
    joker_display_def = function()
        return BundlesOfFun.fish_joker_display_def("balance_percent")
    end
}