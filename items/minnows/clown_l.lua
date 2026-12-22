BundlesOfFun.Consumable {
    key = "clown_l",
    name = "Clownfish Legendary",
    bundle = "minnows",
    set = "Fish",
    soul_set = "Fish",
    pools = { ["fish_l"] = true },
    pos = { x = 6, y = 2 },
    attributes = { "generation", "joker", "rarity" },
    config = {
        card_limit = 1,
        extra = { consumable_slots = 0 }
    },
    cost = 20,
    unlocked = false,
    hidden = true,
    atlas = "consumable",
    loc_vars = function(self, info_queue, card)
        return { vars = { card.ability.card_limit } }
    end,
    calculate = function(self, card, context)
        if context.joker_main then
            local rarity = SMODS.poll_rarity("Joker", "bof_clown_l")
            local attempts = 0
            while rarity == 1 and attempts < 100 do
                attempts = attempts + 1
                rarity = SMODS.poll_rarity("Joker", "bof_clown_l")
            end
            if type(rarity) == "number" then
                local rarity_names = { [2] = "Uncommon", [3] = "Rare" }
                rarity = rarity_names[rarity]
            end
            if #G.jokers.cards + G.GAME.joker_buffer < G.jokers.config.card_limit then
                G.GAME.joker_buffer = G.GAME.joker_buffer + 1
                G.E_MANAGER:add_event(Event({
                    func = function()
                        local new_card = SMODS.add_card {
                            set = "Joker",
                            rarity = rarity,
                            key_append = "bof_clown_l"
                        }
                        new_card:start_materialize()
                        G.GAME.joker_buffer = math.max(0, G.GAME.joker_buffer - 1)
                        return true
                    end
                }))
                return {
                    message = localize("k_plus_joker"),
                    colour = G.C.RARITY[rarity] or G.C.BLUE
                }
            end
        end
    end
}