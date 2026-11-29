BundlesOfFun.Joker {
    key = "fish_bowl",
    name = "Fish in a Bowl",
    bundle = { "normalities", { "minnows" } },
    config = {
        extra = {
            sell_cost_mod = 1,
            odds = 3
        }
    },
    pos = { x = 11, y = 5 },
    pixel_size = { h = 69 },
    attributes = { "scaling", "generation", "chance", "fish" },
    cost = 5,
    rarity = 2,
    blueprint_compat = false,
    eternal_compat = false,
    atlas = "joker",
    loc_vars = function(self, info_queue, card)
        info_queue[#info_queue + 1] = G.P_CENTERS.j_bof_dead_fish_bowl
        local numerator, denominator = SMODS.get_probability_vars(card, 1, card.ability.extra.odds, "j_bof_fish_bowl")
		return {
			vars = {
                card.ability.extra.sell_cost_mod,
				numerator,
                denominator
            }
        }
    end,
    calculate = function(self, card, context)
        if context.end_of_round and context.main_eval and not context.blueprint then
            if SMODS.pseudorandom_probability(card, "j_bof_fish_bowl", 1, card.ability.extra.odds) then
                G.GAME.bof_fish_bowl_sell_cost = card.sell_cost
                G.GAME.bof_fish_bowl_extra_value = card.ability.extra_value
                G.E_MANAGER:add_event(Event({
                    trigger = "after",
                    delay = 0.1,
                    func = function()
                        play_sound("tarot1")
                        card:juice_up(0.3, 0.5)
                        return true
                    end
                }))
                G.E_MANAGER:add_event(Event({
                    trigger = "after",
                    delay = 0.15,
                    func = function()
                        card:flip()
                        play_sound("card1", 1)
                        card:juice_up(0.3, 0.3)
                        return true
                    end
                }))
                delay(0.2)
                G.E_MANAGER:add_event(Event({
                    trigger = "after",
                    delay = 0.1,
                    func = function()
                        card:set_ability("j_bof_dead_fish_bowl")
                        return true
                    end
                }))
                SMODS.calculate_effect({ message = localize("k_expired_ex") }, card)
                G.E_MANAGER:add_event(Event({
                    trigger = "after",
                    delay = 0.15,
                    func = function()
                        card:flip()
                        play_sound("tarot2", 1, 0.6)
                        card:juice_up(0.3, 0.3)
                        return true
                    end
                }))
            else
                SMODS.scale_card(card, {
                    ref_table = card.ability,
                    ref_value = "extra_value",
                    scalar_table = card.ability.extra,
                    scalar_value = "sell_cost_mod",
                    scaling_message = {
                        message = localize("k_val_up"),
                        colour = G.C.MONEY
                    }
                })
                card:set_cost()
            end
        end
    end,
    in_pool = function(self, args)
        return not next(SMODS.find_card("j_bof_dead_fish_bowl"))
    end,
    joker_display_def = function()
        return {
            extra = {
                {
                    { text = "(" },
                    { ref_table = "card.joker_display_values", ref_value = "odds" },
                    { text = ")" },
                }
            },
            extra_config = { colour = G.C.GREEN, scale = 0.3 },
            reminder_text = {
                { text = "(" },
                { text = "$", colour = G.C.GOLD },
                { ref_table = "card", ref_value = "sell_cost", colour = G.C.GOLD },
                { text = ")" },
            },
            reminder_text_config = { scale = 0.35 },
            calc_function = function(card)
                local numerator, denominator = SMODS.get_probability_vars(card, 1, card.ability.extra.odds, "j_bof_fish_bowl")
                card.joker_display_values.odds = localize({ type = "variable", key = "jdis_odds", vars = { numerator, denominator } })
            end
        }
    end
}