BundlesOfFun.Consumable {
    key = "clown_b",
    name = "Clownfish Big",
    bundle = "minnows",
    set = "Fish",
    pools = { ["fish_b"] = true },
    pos = { x = 6, y = 1 },
    attributes = { "generation", "joker" },
    config = {
        card_limit = 1,
        extra = { rounds_remaining = 2 }
    },
    cost = 6,
    atlas = "consumable",
    loc_vars = function(self, info_queue, card)
        return {
            vars = {
                card.ability.card_limit,
                card.ability.extra.rounds_remaining
            }
        }
    end,
    calculate = function(self, card, context)
        if context.joker_main then
            if #G.jokers.cards + G.GAME.joker_buffer < G.jokers.config.card_limit  then
                G.GAME.joker_buffer = G.GAME.joker_buffer + 1
                G.E_MANAGER:add_event(Event({
                    func = function()
                        local new_card = SMODS.add_card {
                            set = "Joker",
                            rarity = "Uncommon",
                            key_append = "bof_clown_b"
                        }
                        new_card:start_materialize()
                        G.GAME.joker_buffer = math.max(0, G.GAME.joker_buffer - 1)
                        return true
                    end
                }))
                return {
                    message = localize("k_plus_joker"),
                    colour = G.C.GREEN
                }
            end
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
        return BundlesOfFun.fish_joker_display_def()
    end
}