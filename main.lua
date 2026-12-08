-- initialize mod namespace and config
if not BundlesOfFun then BundlesOfFun = {} end
SMODS.BundlesOfFun = BundlesOfFun
BOF = BundlesOfFun

BundlesOfFun.config = SMODS.current_mod.config or {}
BundlesOfFun.config.bundles = BundlesOfFun.config.bundles or {}
BundlesOfFun.config.custom_sounds = BundlesOfFun.config.custom_sounds or {}

BundlesOfFun.mod_config = SMODS.current_mod.config

-- nil check function
function BOF.nc(value, ...)
    for i = 1, select("#", ...) do
        if value == nil or type(value) ~= "table" then return nil end
        value = value[select(i, ...)]
    end
    return value
end

---checks if an argument is present in a list
function BOF.contains(arg, list)
    for _, _arg in pairs(list) do
        if arg == _arg then return true end
    end
end

-- suit shade base function
-- currently used exclusively in tiled deck
function Card:bof_is_true_suit_shade(shade, bypass_debuff)
    if self.debuff and not bypass_debuff then return end
    if SMODS.has_no_suit(self) then return false end
    return SMODS.Suits[self.base.suit].shade == shade
end

-- define custom colors for all the stuffs
G.C.bof_appetizers = HEX("bb463c")
G.C.bof_jesters = HEX("ffc857")
G.C.bof_artisans = HEX("626e7a") 
G.C.bof_fables = HEX("535fc1")
G.C.bof_normalities = HEX("c4bca5")
G.C.bof_flats = HEX("ff7a6f")
G.C.bof_minnows = { 1.0, 0.6, 0.7, 1 }
G.C.bof_coupons = HEX("69aad8")
G.C.bof_enemies = HEX("497760")
G.C.bof_finishers = HEX("4fbb8f")
G.C.bof_george_1 = HEX("67bf9d")
G.C.bof_george_2 = HEX("1e9ae9")
G.C.bof_glitch_1 = HEX("f04360")
G.C.bof_glitch_2 = HEX("855a82")
G.C.bof_ColonParen = HEX("3498db")
G.C.PLASMA = { 0.8, 0.45, 0.85, 1 }
G.C.GREEN_COMMON = HEX("2bc2af")
local george = SMODS.Gradient{
    key = "george_the_rat",
    colours = {
        G.C.bof_george_1,
        G.C.bof_george_2
    },
    cycle = 5
}
local glitch = SMODS.Gradient {
    key = "glitchkat10",
    colours = {
        G.C.bof_glitch_1,
        G.C.bof_glitch_2
    },
    cycle = 5
}

-- register localization colors
local last_colour_palettes
local function register_loc_colours()
    G.ARGS.LOC_COLOURS.george = george
    G.ARGS.LOC_COLOURS.glitch = glitch
    G.ARGS.LOC_COLOURS.plasma = { 0.8, 0.45, 0.85, 1 }
    G.ARGS.LOC_COLOURS.small = mix_colours(G.C.BLUE, G.C.BLACK, 0.6)
    G.ARGS.LOC_COLOURS.big = mix_colours(G.C.ORANGE, G.C.BLACK, 0.6)
    G.ARGS.LOC_COLOURS.debuff = mix_colours(G.C.RED, G.C.GREY, 0.7)
    G.ARGS.LOC_COLOURS.light = mix_colours(G.C.SUITS.Hearts, G.C.SUITS.Diamonds, 0.5)
    G.ARGS.LOC_COLOURS.dark = mix_colours(G.C.SUITS.Spades, G.C.SUITS.Clubs, 0.5)
end
loc_colour()
register_loc_colours()
local function get_colour_palette_state()
    return table.concat({
        tostring(G.SETTINGS.colour_palettes.Spades),
        tostring(G.SETTINGS.colour_palettes.Hearts),
        tostring(G.SETTINGS.colour_palettes.Clubs),
        tostring(G.SETTINGS.colour_palettes.Diamonds)
    }, "|")
end
last_colour_palettes = get_colour_palette_state()
local ref = Game.update
function Game:update(dt)
    ref(self, dt)
    local palette_state = get_colour_palette_state()
    if palette_state ~= last_colour_palettes then
        last_colour_palettes = palette_state
        register_loc_colours()
    end
end

-- load all library files
local files = NFS.getDirectoryItemsInfo(SMODS.current_mod.path .. "/lib")
for i = 1, #files do
    local file_name = files[i].name
    if file_name:sub(-4) == ".lua" then
        assert(SMODS.load_file("lib/" .. file_name))()
    end
end

-- define bundle structure and item lists
-- this replaces "order" from many other mods
local files = {
    appetizers = {
        list = {
			"dragonfruit",
            "blueberries",
            "grapes",
            "leek",
            "durian",
            "macarons",
            "gnocchi",
            "apple",
            "core",
            "tomatoes",
            "shrimp",
            "melon",
            "mango",
            "mliko",
            "pancakes"
		}, directory = "items/appetizers/"
    },
    jesters = {
        list = {
            "hal",
            "henry",
            "tom",
            "barber",
            "ballbo",
            "rogue",
            "evil",
            "super",
            "eureka",
            "timmy",
            "gary",
            "golden_sun",
            "jack_frost",
            "jim",
            "gumphrey",
            "soothsayer",
            "polymath",
            "luminary",
            "furious",
            "larry",
            "phony",
            "fancy",
            "crafted",
            "schlitzohr",
            "hotboxer",
            "director",
            "zeke",
            "stock",
            "angler",
            "pianoman",
            "elephant",
            "bouncer",
            "prom_king",
            "prom_queen",
            "freeze",
            "fnesen",
            "nerd",
            "jocker",
            "postman",
            "satanist",
            "doctor",
            "printed",
            "hooked",
            "hypnotic",
            "band",
            "matey",
            "jouster",
            "cloudy",
            "synesthesiac",
            "strongman",
            "knight",
            "gelatinous",
            "pinhead",
            "muddy"
        }, directory = "items/jesters/"
    },
    artisans = {
        list = {
            "butcher",
            "bartender",
            "farmer",
            "beekeeper",
            "crossmod/wizard",
            "crossmod/ruler"
        }, directory = "items/artisans/"
    },
    normalities = {
        list = {
            "notebook",
            "eraser",
            "rummikub",
            "passport",
            "alarm",
            "gnome",
            "keyboard",
            "ticket",
            "astrolabe",
            "billy_bass",
            "fish_bowl",
            "dead_fish_bowl",
            "anvil",
            "sign",
            "calendar"
        }, directory = "items/normalities/"
    },
    fables = {
        list = {
            "narr",
            "manqian",
            "waite",
            "taillefer",
            "glue",
            "gonella",
            "payne",
            "durie",
            "mezzetino",
            "beltrame",
            "white",
            "alder",
            "valdo",
            "kay"
        }, directory = "items/fables/"
    },
    flats = {
        list = {
            "embroidered",
            "flannel",
            "illusion",
            "fossilized",
            "wooden",
            "tiled",
            "retro",
            "soapy",
            "display",
            "lightning",
            "scaly"
        }, directory = "items/flats/"
    },
    minnows = {
        list = {
            "bass_s",
            "betta_s",
            "trout_s",
            "gold_s",
            "koi_s",
            "blob_s",
            "clown_s",
            "octopus_s",
            "bass_b",
            "betta_b",
            "trout_b",
            "gold_b",
            "koi_b",
            "blob_b",
            "clown_b",
            "octopus_b",
            "bass_l",
            "betta_l",
            "trout_l",
            "gold_l",
            "koi_l",
            "blob_l",
            "clown_l",
            "octopus_l",
            "tackle_normal_1",
            "tackle_normal_2",
            "tackle_jumbo_1",
            "tackle_jumbo_2",
            "fry_1",
            "fry_2",
            "hooked_1",
            "hooked_2"
        }, directory = "items/minnows/"
    },
    coupons = {
        list = {
            "dark_alley",
            "illegal_wares",
            "unboxing",
            "shoplifting",
            "scratch_off",
            "lottery_ticket",
            "ice_bucket",
            "buried_treasure"
        }, directory = "items/coupons/"
    },
    enemies = {
        list = {
            "dominant",
            "risk",
            "irradiated",
            "change",
            "tiny",
            "damping",
            "viscous",
            "angle",
            "array",
            "curve",
            "decay",
            "average",
            "frequent",
            "random",
            "useless",
            "irrational",
            "dense",
            "stress",
            "terminal",
            "circuit",
            "particle",
            "golden",
            "square",
            "wave",
            "resistance"
        }, directory = "items/enemies/"
    },
    finishers = {
        list = {
            "fire",
            "water",
            "air",
            "earth",
            "aether"
        }, directory = "items/finishers/"
    }
}

-- load all bundle items
for _, name in ipairs(files["appetizers"].list) do
    assert(SMODS.load_file(files["appetizers"].directory .. name .. ".lua"))()
end

for _, name in ipairs(files["jesters"].list) do
    assert(SMODS.load_file(files["jesters"].directory .. name .. ".lua"))()
end

for _, name in ipairs(files["artisans"].list) do
    assert(SMODS.load_file(files["artisans"].directory .. name .. ".lua"))()
end

for _, name in ipairs(files["normalities"].list) do
    assert(SMODS.load_file(files["normalities"].directory .. name .. ".lua"))()
end

for _, name in ipairs(files["fables"].list) do
    assert(SMODS.load_file(files["fables"].directory .. name .. ".lua"))()
end

for _, name in ipairs(files["flats"].list) do
    assert(SMODS.load_file(files["flats"].directory .. name .. ".lua"))()
end

for _, name in ipairs(files["minnows"].list) do
    assert(SMODS.load_file(files["minnows"].directory .. name .. ".lua"))()
end

for _, name in ipairs(files["coupons"].list) do
    assert(SMODS.load_file(files["coupons"].directory .. name .. ".lua"))()
end

for _, name in ipairs(files["enemies"].list) do
    assert(SMODS.load_file(files["enemies"].directory .. name .. ".lua"))()
end

for _, name in ipairs(files["finishers"].list) do
    assert(SMODS.load_file(files["finishers"].directory .. name .. ".lua"))()
end