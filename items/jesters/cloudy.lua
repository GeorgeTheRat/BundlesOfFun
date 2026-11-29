BundlesOfFun.Joker {
    key = "cloudy",
    name = "Cloudy Joker",
    bundle = "jesters",
    pos = { x = 4, y = 4 },
    attributes = { "chips", "hand_type" },
    rarity = 1,
    cost = 4,
    blueprint_compat = true,
    atlas = "joker",
    no_mod_badges = BundlesOfFun.config.evil_dih and true or false,
    loc_vars = function(self, info_queue, card)
        local nine_tally = 0
        if G.playing_cards then
            for _, playing_card in ipairs(G.playing_cards) do
                if playing_card:get_id() == 9 then nine_tally = nine_tally + 1 end
            end
        end
        return {
            key = BundlesOfFun.config.evil_dih and "j_bof_cloud_9" or "j_bof_cloudy",
            vars = { nine_tally }
        }
    end,
    calculate = function(self, card, context)
        if context.joker_main then
            return {
                chips = G.GAME.hands[context.scoring_name].chips
            }
        end
    end,
    set_sprites = function(self, card)
        if self.discovered and BundlesOfFun.config.evil_dih then
            card.children.center.atlas = G.ASSET_ATLAS["bof_evil_dih"]
        end
	end,
    set_card_type_badge = function(self, card, badges)
        if BundlesOfFun.config.evil_dih then
            badges[#badges + 1] = create_badge(localize("bof_green_common"), G.C.GREEN_COMMON, G.C.WHITE, 1.2)
        else
            badges[#badges + 1] = create_badge(localize("k_common"), G.C.RARITY[1], G.C.WHITE, 1.2)
        end
    end,
    joker_display_def = function()
        return {
            text = {
                {
                    ref_table = "card.joker_display_values",
                    ref_value = "chips",
                    signed = true,
                    retrigger_type = "*",
                    colour = G.C.CHIPS
                }
            },
            calc_function = function(card)
                local text = JokerDisplay.evaluate_hand()
                if text == 'Unknown' or text == 'NULL' or not G.GAME.hands[text] then
                    card.joker_display_values.chips = 0
                else
                    card.joker_display_values.chips = G.GAME.hands[text].chips
                end
            end
        }
    end,
}