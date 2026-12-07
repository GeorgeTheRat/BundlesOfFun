BundlesOfFun.Consumable {
    key = "betta_b",
    name = "Betta Big",
    bundle = "minnows",
    set = "Fish",
    pools = { ["fish_b"] = true },
    pos = { x = 1, y = 1 },
    attributes = { "mult" },
    config = {
        card_limit = 1,
        extra = {
            mult = 10,
            rounds_remaining = 4
        }
    },
    cost = 6,
    atlas = "consumable",
    loc_vars = function(self, info_queue, card)
        return {
            vars = {
                card.ability.extra.mult,
                card.ability.card_limit,
                card.ability.extra.rounds_remaining
            }
        }
    end,
    calculate = function(self, card, context)
        if context.joker_main then
            return {
                mult = card.ability.extra.mult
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
                    if not card.ability.bof_matey_transforming then
                        return {
                            message = localize("k_expired_ex")
                        }
                    end
                end
            else
                card.ability.hooked = nil
            end
        end
    end,
    joker_display_def = function()
        return BundlesOfFun.fish_joker_display_def("mult")
    end
}