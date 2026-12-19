--[[
    NEXT HUB: FRUIT ESP + AUTO COLLECT  (single file)

    What it does
      * Shows every spawned or dropped fruit with its picture, name, island and distance.
      * Filters what you see by rarity (Mythical / Legendary / Other / Unknown).
      * Auto Collect: World Warp (Portal, key C) to the fruit's island, then tween to it.

    File layout (search for the "SECTION" lines)
      1. CONFIG ........ every setting you may want to change
      2. DATA .......... rarity list, mesh numbers, fruit pictures
      3. UTILITIES ..... small helpers
      4. ASSETS ........ picture loading (in the background, only when needed)
      5. ISLANDS ....... island positions, cached once and kept current by events
      6. IDENTIFY ...... works out which fruit something is
      7. ESP ........... labels over fruits (event driven, throttled updates)
      8. TWEEN / WARP / AUTO
      9. HUB ........... the window with tabs, search and toggle rows
     10. START

    Adding a fruit later: see "HOW TO ADD A FRUIT" in the DATA section.
]]

--------------------------------------------------------------------------------
-- SECTION 1: CONFIG  (everything you may want to change is here)
--------------------------------------------------------------------------------
local CONFIG = {
    DEBUG = true,                -- print what the script finds in the console (F9)
    DUMP_UNKNOWN = true,         -- copy a fruit's structure to the clipboard when it can't be named

    -- Keeping your settings when you server hop
    SAVE_SETTINGS = true,        -- save toggles and settings to a file, and load them again next time
    RELOAD_ON_TELEPORT = true,   -- re-run this script by itself after a server hop (needs RELOAD_URL below)
    RELOAD_URL = "",             -- your raw Pastebin link. Also settable in the hub (Settings > Saving).
                                 -- Leave empty if you use your executor's autoexecute instead.
    AUTO_COLLECT = false,        -- Auto Collect starts on or off (this one is saved automatically)

    -- Next Joiner (server hopping). Roblox does not tell us a server's age or its fruits in advance,
    -- so the joiner hops, checks the server when it arrives, and stops when it finds a match.
    JOIN_MODE = "off",           -- "off", "age" (find a long-running server) or "fruit" (find a server with a fruit)
    JOIN_MIN_HOURS = 4,          -- "age" mode: the server must have been running at least this many hours
    JOIN_GOOD_ONLY = false,      -- "fruit" mode: only stop for Mythical or Legendary fruits
    -- Next Joiner filters (they apply to the shared list; the player limit also applies to random hops)
    JOIN_VISITED_MAX = 20,       -- recent JobIds that are remembered and never rejoined
    JOIN_MAX_PLAYERS = 0,        -- skip servers with more players than this (0 = any)
    JOIN_MAX_REPORT_AGE = 90,    -- ignore listed servers reported more than this many seconds ago (0 = any)
    JOIN_TARGET_FRUIT = "",      -- only servers whose fruit name, tier or island contains this text ("" = any)
    JOIN_HOP_DELAY = 2,          -- seconds to wait before each hop (helps avoid Roblox rate limits)
    JOIN_MAX_HOPS = 200,         -- stops by itself after this many hops, so it can't hop forever
    JOIN_FRUIT_WAIT = 6,         -- "fruit" mode: seconds to look for fruits after arriving
    JOIN_KEEP_HOPPING = false,   -- false: each Join click joins ONE server, and the hub stays idle after it loads there.
                                 -- true: the joiner keeps hopping from server to server until it finds a match.
    JOIN_USE_BROWSER = true,     -- join through the game's own server browser (the game itself signs the teleport,
                                 -- so no client teleport token is needed). Falls back to TeleportToPlaceInstance.
    JOIN_PENDING = "",           -- (used internally) a Job ID to join as soon as this script starts in the target Sea
    JOIN_SEA = 0,                -- 0 = hop inside the Sea you are in, or 1 / 2 / 3 to hop into that Sea
    -- A server's JobId only works together with the PlaceId of the Sea it belongs to.
    SEA_PLACE_IDS = { [1] = 2753915549, [2] = 79091703265657, [3] = 100117331123089 },
    -- PlaceIds the script has actually seen while you were in each Sea (saved automatically). They win over
    -- SEA_PLACE_IDS, so if the game's real IDs ever differ from the list above, the script corrects itself.
    SEA_LEARNED = {},
    -- PlaceIds that refused a join-by-JobId with "Cannot join with teleport token". For those places the
    -- joiner skips JobId joins and lets Roblox pick the server instead. Saved automatically; reset in the hub.
    JOIN_JOBID_BLOCKED = {},
    JOIN_HOPS = 0,               -- (used internally) hops so far
    JOIN_VISITED = {},           -- (used internally) server ids already tried

    -- Shared server list (the API in worker.js). When it is set up, "Join fruit server" and "Join 4hr server"
    -- teleport straight to a server that a scanner account has already reported, instead of hopping at random.
    API_URL = "",                -- your worker link, e.g. https://nexthub.yourname.workers.dev
    API_KEY = "",                -- read key (READ_KEY in the worker)
    API_WRITE_KEY = "",          -- scanner key (WRITE_KEY in the worker); only needed on scanner accounts
    JOIN_USE_API = true,         -- use the shared list when API_URL is set
    JOIN_API_FALLBACK = true,    -- nothing on the list: hop at random instead of waiting
    JOIN_FROM_API = false,       -- (used internally) the server we are heading to came from the list
    SCAN_AGE_HOURS = 4,          -- scanner: also report servers that have been running at least this long
    SCAN_REPORTED = 0,           -- (used internally) reports sent so far

    -- Toggles (the panel buttons flip these while the script runs)
    ESP_ENABLED = true,          -- show the fruit labels
    SHOW_PICTURE = true,         -- fruit picture on the label
    SHOW_ISLAND = true,          -- island name on the label
    SHOW_DISTANCE = true,        -- distance on the fruit label
    ISLAND_ESP_ENABLED = false,  -- independent world markers for island names and distance
    ISLAND_ESP_MAX_DISTANCE = 12000, -- studs; island markers beyond this range are hidden
    ISLAND_SHOW_NAME = true,     -- show island names on island markers
    ISLAND_SHOW_DISTANCE = true, -- show distance on island markers
    BERRY_ESP_ENABLED = false,
    BERRY_SHOW_DISTANCE = true,
    BERRY_MAX_DISTANCE = 5000,
    SHOW_PANEL = true,           -- the hub window

    -- Rarity filter: which categories are shown (and, if AUTO_RESPECT_FILTER, auto-collected)
    SHOW_TIERS = { Mythical = true, Legendary = true, Other = true, Unknown = true },
    GOOD_TIERS = { Mythical = true, Legendary = true },   -- tiers treated as "good fruit"

    -- Distance indicator
    DISTANCE_UNIT = "studs",     -- "studs" or "meters"
    STUD_TO_METER = 0.28,        -- Roblox convention: 1 stud = 0.28 m
    MAX_RENDER_DISTANCE = 6000,  -- labels farther than this (in studs) are hidden
    UPDATE_RATE = 0.15,          -- seconds between label updates (throttled timer; labels only redraw when the text changes)

    -- Label look
    COLORS = {
        Mythical = Color3.fromRGB(255, 255, 255),
        Legendary = Color3.fromRGB(225, 228, 235),
        Other = Color3.fromRGB(255, 255, 255),
        Unknown = Color3.fromRGB(163, 166, 175),
        Info = Color3.fromRGB(200, 200, 210),   -- island | distance line
    },
    TEXT = {
        FONT = Enum.Font.GothamBold,
        NAME_SIZE = 16,          -- fruit name text size
        INFO_SIZE = 13,          -- island | distance text size
    },
    ESP = {
        WIDTH = 200,
        PIC_SIZE = 52,           -- picture size in pixels
        NAME_HEIGHT = 20,
        INFO_HEIGHT = 16,
        HEIGHT_ABOVE = 3,        -- studs above the fruit
    },

    -- Hub window look (layout is the sidebar + rows style)
    HUB = {
        TITLE = "Next Hub",
        SUBTITLE = "ESP + Auto Collect",
        VERSION = "1.0",
        LOGO = true,             -- show the logo image (falls back to the letters "NH" if it can't load)
        LOGO_VERSION = 1,        -- bump this if you replace the logo image
        WIDTH = 540,             -- window size in pixels (shrinks to fit small screens)
        HEIGHT = 340,
        TRANSPARENCY = 0.06,     -- window see-through amount (0 = solid black, 1 = invisible)
        ROW_TRANSPARENCY = 0.15, -- same for the rows and cards inside it
        THEME = {
            WINDOW = Color3.fromRGB(16, 16, 20),
            ROW = Color3.fromRGB(28, 28, 34),
            ICON = Color3.fromRGB(38, 38, 46),
            ACTIVE = Color3.fromRGB(44, 44, 52),
            BORDER = Color3.fromRGB(62, 62, 72),
            TEXT = Color3.fromRGB(246, 247, 249),
            MUTED = Color3.fromRGB(163, 166, 175),
            ACCENT = Color3.fromRGB(232, 235, 241),
            OFF = Color3.fromRGB(74, 76, 86),
            ROW_HOVER = Color3.fromRGB(42, 42, 49),
            ICON_HOVER = Color3.fromRGB(55, 55, 64),
            ACCENT_HOVER = Color3.fromRGB(255, 255, 255),
        },
    },

    -- Animations (Quart / Quint easing, in seconds)
    ANIM = {
        TIME = 0.25,             -- general fades and slides
        OPEN = 0.30,             -- window open / restore
        TAB = 0.22,              -- tab switching
        HOVER = 0.15,            -- hover colour changes
        TOGGLE = 0.20,           -- toggle switches
    },

    -- Tween / auto collect
    TWEEN_SPEED = 300,           -- studs per second. Higher is faster but easier for the game to flag
    AUTO_ONLY_GOOD = false,      -- Auto Collect only goes for tiers in GOOD_TIERS
    AUTO_RESPECT_FILTER = true,  -- Auto Collect skips tiers you have switched off

    -- World Warp (Portal fruit)
    WARP_KEY = Enum.KeyCode.C,
    WARP_MIN_DISTANCE = 400,     -- closer than this, skip the warp and just tween
    WARP_COOLDOWN = 6,           -- seconds between warps (a guess; raise it if warps fail)
    WARP_TRIES = 2,              -- attempts per warp before falling back to tweening
    -- If the World Warp menu names an island differently: ["our island name"] = "name in the menu"
    WARP_ALIASES = {
        -- ["Ice Cream Island"] = "Ice Cream",
    },

    -- Loading speed
    FOLDER = "FruitESP",         -- executor workspace folder for the picture files
    PIC_VERSION = 1,             -- bump this number if you replace a picture, so the new file is used
    AUTO_MESH_INDEX = false,     -- slow startup scan of the game files for extra mesh numbers (not needed)
}

--------------------------------------------------------------------------------
-- SECTION 2: DATA
--------------------------------------------------------------------------------
--[[
    HOW TO ADD A FRUIT
      1. Mesh numbers: add lines to MESH_NAMES below, like   ["123456789"] = "Venom",
         (one line per number; the name must be the fruit's name).
      2. Rarity: add the fruit to RARITY (lowercase, no spaces or dashes) if it isn't there yet.
      3. Picture (optional): add   venom = "<base64 png>",   to FRUIT_PICS.
]]

-- Rarity by fruit name (lowercase, no spaces/dashes). Anything not listed counts as "Other".
local RARITY = {
    -- Mythical
    dragon = "Mythical", tiger = "Mythical", kitsune = "Mythical", venom = "Mythical",
    dough = "Mythical", control = "Mythical", spirit = "Mythical", shadow = "Mythical",
    gravity = "Mythical", gas = "Mythical", trex = "Mythical", mammoth = "Mythical", yeti = "Mythical",
    -- Legendary
    quake = "Legendary", buddha = "Legendary", love = "Legendary", creation = "Legendary",
    spider = "Legendary", sound = "Legendary", phoenix = "Legendary", portal = "Legendary",
    rumble = "Legendary", pain = "Legendary", blizzard = "Legendary",
}

-- Fruits that should be recognised by name even though they have no picture
local KNOWN_EXTRA = {
    magma = true, barrier = true, door = true, revive = true, chop = true, falcon = true, kilo = true, string = true,
}

-- Old or alternative names -> current name. Leopard was reworked into Tiger.
local ALIASES = { leopard = "Tiger" }

-- Words that mark an island worth knowing (matched against the island name, ignoring spaces/case)
local ISLAND_WORDS = {
    "port", "hydra", "tiki", "castleonthesea", "peanut", "icecream", "cream",
    "chocolate", "greattree", "turtle", "hauntedcastle", "cakeland", "cake", "northpole",
}
-- Names the game's islands use in workspace.Map -> the name we show
local ISLAND_DISPLAY = {
    cakeloaf = "Cake Land", chocolateisland = "Chocolate Island",
    icecreamisland = "Ice Cream Island", peanutisland = "Peanut Island",
}

-- Trusted mesh numbers: ONE match is enough to name a spawned fruit.
-- (A MeshId or a TextureId number both work.)
local MESH_NAMES = {
    -- Quake
    ["15057718441"] = "Quake",
    ["15057718501"] = "Quake",
    ["15057718463"] = "Quake",
    ["15057718450"] = "Quake",
    -- Love
    ["15116730102"] = "Love",
    ["15116730093"] = "Love",
    ["15116730105"] = "Love",
    ["15116730094"] = "Love",
    ["15116730129"] = "Love",
    ["15116730130"] = "Love",
    -- Creation
    ["85809853722407"] = "Creation",
    ["103152797185088"] = "Creation",
    ["105539911935567"] = "Creation",
    ["120307465031407"] = "Creation",
    ["116151149526063"] = "Creation",
    ["119613014098747"] = "Creation",
    ["99411690976028"] = "Creation",
    ["122832309561853"] = "Creation",
    ["94442317060209"] = "Creation",
    ["73270893579770"] = "Creation",
    ["89477866336962"] = "Creation",
    ["84379354218249"] = "Creation",
    ["82836883401581"] = "Creation",
    -- Spider
    ["15116967784"] = "Spider",
    ["15116967801"] = "Spider",
    ["15116967832"] = "Spider",
    ["15116967821"] = "Spider",
    ["15116967828"] = "Spider",
    -- Sound
    ["14661873358"] = "Sound",
    ["14661873405"] = "Sound",
    ["14661873374"] = "Sound",
    ["14661873433"] = "Sound",
    ["14661873430"] = "Sound",
    ["14661873442"] = "Sound",
    ["14661873489"] = "Sound",
    -- Phoenix
    ["15100246632"] = "Phoenix",
    ["15100246600"] = "Phoenix",
    ["15100246626"] = "Phoenix",
    ["15100246640"] = "Phoenix",
    ["15100246653"] = "Phoenix",
    ["15100246669"] = "Phoenix",
    ["15100246670"] = "Phoenix",
    ["15100246674"] = "Phoenix",
    ["15100246679"] = "Phoenix",
    ["15100246691"] = "Phoenix",
    ["15100246617"] = "Phoenix",
    -- Pain
    ["15116721173"] = "Pain",
    ["15116721204"] = "Pain",
    ["15116721199"] = "Pain",
    ["15116721197"] = "Pain",
    ["15116721235"] = "Pain",
    ["15116721239"] = "Pain",
    -- Blizzard
    ["15100384816"] = "Blizzard",
    ["15100384823"] = "Blizzard",
    ["15100384835"] = "Blizzard",
    ["15100384818"] = "Blizzard",
    -- Buddha
    ["15100313696"] = "Buddha",
    ["15100313717"] = "Buddha",
    ["15100313720"] = "Buddha",
    ["15100313699"] = "Buddha",
    ["15100313702"] = "Buddha",
    ["15100313704"] = "Buddha",
    ["15100313780"] = "Buddha", -- texture
    -- Portal
    ["15112215862"] = "Portal",
    ["15112215868"] = "Portal",
    ["15112215887"] = "Portal",
    ["15112215886"] = "Portal",
    ["15112215912"] = "Portal",
    ["15112215934"] = "Portal",
    ["15112215941"] = "Portal",
    ["15112215931"] = "Portal",
    -- Gravity
    ["71154316449302"] = "Gravity",
    ["90582921962686"] = "Gravity",
    ["81439904755626"] = "Gravity",
    ["77086628792470"] = "Gravity",
    ["140228484832614"] = "Gravity",
    ["97555594643911"] = "Gravity",
    -- Mammoth
    ["14661837634"] = "Mammoth",
    ["14661837606"] = "Mammoth",
    ["14661837669"] = "Mammoth",
    ["14661837648"] = "Mammoth",
    ["14661837654"] = "Mammoth",
    ["14661837626"] = "Mammoth",
    -- Spirit
    ["11908375285"] = "Spirit",
    ["11908375264"] = "Spirit",
    ["11908375830"] = "Spirit",
    ["11908375463"] = "Spirit",
    ["11908375441"] = "Spirit",
    ["11908375481"] = "Spirit",
    ["11908375504"] = "Spirit",
    ["11908375516"] = "Spirit",
    ["11908375575"] = "Spirit",
    ["11908375614"] = "Spirit",
    ["11908375613"] = "Spirit",
    -- T-Rex
    ["15708895165"] = "T-Rex",
    ["15708895136"] = "T-Rex",
    ["15708895164"] = "T-Rex",
    -- Gas
    ["86024571204851"] = "Gas",
    ["102564092226931"] = "Gas",
    ["104856271432800"] = "Gas",
    ["108155168510842"] = "Gas",
    ["75243566554087"] = "Gas",
    ["131857455551120"] = "Gas",
    -- Magnet
    ["123282891027483"] = "Magnet",
    ["127879309983636"] = "Magnet",
    ["101423505915875"] = "Magnet",
    -- Yeti
    ["101378450824208"] = "Yeti",
    ["96747665551647"] = "Yeti",
    ["88384687280941"] = "Yeti",
    ["104186682137630"] = "Yeti",
    ["129838061663109"] = "Yeti",
    -- Dough
    ["15100273645"] = "Dough",
    ["15100273652"] = "Dough",
    ["15100273681"] = "Dough",
    ["15100273676"] = "Dough",
    ["15100273711"] = "Dough",
    ["15100273700"] = "Dough",
    -- Kitsune
    ["15482881956"] = "Kitsune",
    ["15482881910"] = "Kitsune",
    ["15482881907"] = "Kitsune",
    ["15482881888"] = "Kitsune",
    ["15482881962"] = "Kitsune",
    ["15482881967"] = "Kitsune",
    -- Control
    ["136707235551517"] = "Control",
    ["98129062128834"] = "Control",
    ["105994612665472"] = "Control",
    ["97140735760657"] = "Control",
    ["79849525547834"] = "Control",
}

-- Weaker clues (numbers from skill effects, not the fruit itself): a fruit needs TWO of these.
local EFFECT_MESHES = {
    -- Rumble
    ["5683250373"] = "Rumble", ["750305703"] = "Rumble",
    -- Shadow
    ["5651617188"] = "Shadow", ["5651606151"] = "Shadow", ["5652531730"] = "Shadow",
    ["5651606042"] = "Shadow", ["2158338547"] = "Shadow", ["5651643620"] = "Shadow",
    ["20925363"] = "Shadow", ["5924473355"] = "Shadow", ["6564585284"] = "Shadow",
    ["7350142005"] = "Shadow", ["3422574015"] = "Shadow",
}

-- Fruit pictures (64px PNG, base64). Key = fruit name, lowercase, no spaces or dashes.
-- Each picture is only written to disk the first time that fruit is shown.
local FRUIT_PICS = {
    magnet = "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",
    mammoth = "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",
    pain = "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",
    phoenix = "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",
    portal = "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",
    rocket = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAALnElEQVR42u1bzW/b5h1+KMqSbFlUqKqhosimolhO5sarWhQe3HRz0MOcHToURTCgF9962WnYaf0L9h/s3l4KtFlaoB9IOqSoiwoGDMPW4C6xI9UwHdWJZYWsKMuyJVPvDvLLkhT1ZVnpx/YzDFOkRPF5ft/v+zPwY8qfj3+tx/9rQgj50b6beSpa/kfj6Xh4HGqxCDfvImRIA7PP4lCpMJzPBwBIbz/4hRBgISIeHofmqZKqqwp2+hAAMPHKKACguulGOpuGtuBG5TuN2Sk++vkSEAqF4HK5CQC4j9xMevsB4uFxwEdI9eXvMTBdwfPXBMTPinB7WBweaPpn//1PGfe+3kLt7hCuXZth3n333Z8PAfHwOACA276G3OXPCNVy7e4QyJAGdvoQA9MV/P6P49hRCwAAgfOb7rGjFiBwfnz69ibKN519tQTnqYP3EXLAlKF5/qWfH5iuIP7KKO59vYWB6QpeuHbOFriVhIHpCso3nX11Acdpgue2r+GwXAE7fQj2b7Lu4wDw6FcZTL39jA5+Vy02vZfA+eGAA9UFF2hQ/MkToHmqJHf5M0KGNGgLbgAA/1YF3J+qGBype1o6/wg11ExatsquWsSOWsDKl4+gLbiROPN8Xwk4Nfs6OqqBnflB49UFF/ZQweAIwPrNeb6GGhzHP1ZLoARVF1yofKcxHxQ/+HlkAcF3Dq7zLPH8tYjhK4BWMN/aSMLFoHBsfg5b8Et/V1C7O4StLanvabrnLyAgCPnCcJ1nCY3wRqHmX35IMDjCgPUTaAVGfz1+8SwA4MG3OZQfElQXXCjfdDKP1W0wTP/LFGevge+iJ0YGZ44AHGFguoLhK8DeN2jQfvV9F4AKhv11MgBAfX8AS1DqMWRhGMw+C/eRm9ksPmgAHw+P96U6ZHtNedpv1Trwl2s4UoFKru6/7Ei9sCnfcUFza6h+MAQC1I+Pr9eyLLQFN0jWqZfCh5UKwsEw5OIT0/dZX/+oLhAPj+OA2yfGNFfXohsc60dpKqe7QnXBBQB4a+wv+PLgU6Szab02qC648MbEm/XX+UEoigJFUVAqlZDP5/FI3cZAZQDl8gE0TWOYMgvO5ztVS+jYBebm5nD79m2wLEvgI+BYP7z/8SIYDMLr9YLneYRvnIdw/izSe/dxa+E9vDHxJn5z/Sr2qyVEgzE8Wd1BGmnTfffSB8dHB3j99dfB8zwUpe4WxWIRsixjc3MTGxsbhBLzHP8cisU9HByUeyaF6Ubjk7FfIxKJgOd5cByHQCAAAPpfo2QyGdN5WZbxxLWDW/feM71vxvkHjEcvYWxsDD6fz0QAAPA8DwANpMiyDEmSkM1mIUkSVK2AQ7nCXL9+Hd30Dm0JEAQB3BmO8H4eoigiFouB4ziMjY0BAHzHlVqx2FjZybLccC69d18/njyXgBAI6SCtYiSilRSLRWQyGSSTSayt3cf+fpl5/Phx7wSEQiH4/D4SvxiH1+tFqVTSr1GzF0VR116zh6PXeJ6H36b+L9hUhJ0SQYn3+XwoFou4e/cubt++o3egPRFw9uxZRKNRIoqiCbydUEJ4nkc0GoUoik0BNxMrEc2A21mbUd555x0sLS0xuVyutyDIsiyCwWBHD18qlVAqlZDNZrG6ugoADfGCktIOZDuA7SQSiWBlZYUAYObm5lrGhJYEDAy4CAV3Eslms8hms7qF3Lhxo2dwnYgoihgc9PTeDTqdDv3hexGv14tXX321aZw4bQkEAmAH6rptlxEcT+OBaLDst/ZpegQA3s/rq1MnJoCy2KsViKKIpy3BYBBqB4Q7uzXlk8QDu0LpNLXetFMd1IDiCQkIhUJwOV22JFijf7uIHAgE+mb+iUQCALC1tWUio1OLdXai9Vapz3jdjgye5/Ui5bRlZmYGzz77LADAz/kx/9X86TVDrbarKFC76tB6jeM423vQut/P+VFQC1AUpWOSZFlGIpHQwQNA4JlGN/N4Bkk8PN6yIjzxgsjk5KTeujaziHaZYWpqynRucXERW1tbHfn6hQsXzNef1DNAIBCALMuIxWKQJAmbm5unnwZfe+01vdDxer0tQTcLgFYAADA1NYXJK5NNU5vxnkbt7+7u6uZPSVAUBaIows/7SSgUOj0CEokEZFnG6uqqCTg9trpEUzN+Yh+9L12+hNHR0ZbR3VpQLS8vm95vPI5fjINhGHIqBMRiMQQCAaRSqY5NvZkFbErNTXNqako3ZTuJilHT69nZWb09twviIyMjEAShdwKi0Sg2NzdP3BtYG547d+5gfW0du7u7bbVs1O7qN6sNnxkdHW0aa4LBINxuD7GrDJ3dmD4AbGxs9NwbGEmY/2q+IaLTB5ckydaaMpmMngkuXLgA+YmML774omUtks/nbQOis5MagOd5BAKBthHVjv127e3M72Zw6fIl07n1tXWkUimIoojZ2VksLi5CURTMzs5ifW0dH370IWS5NWjj99NyXCkoxOFwmFaLnN0A2djYOPVS2boIsri4iFQqBQB48cUX9ZhgDJJjY2PIZDJdKYHneZRKJX2doGMCKKButd+ppFKphgVPu1R30i7UWrtIkoRarYadnZ32QdBY2FDt02Uv+ttN6dwsS0iSBEmSmqaybhogq3Acp1ejHMdhYmICbreHzM3NtSaAlsKxWKwpo92ca9e/211bX1tvOL+7u9sRAdlsFp988glSqRQkSdKX5RKJBHy+YXz++eetXcDjGSSiKILjOEiS1BIUvUYrw5O2r1ZZ/Wa1IUAuLy9DVdWmPYb1u+bn5xk/79eX9UulEsrlffgcHB7jsT0B8fA4XL4BRCIRqKra0cMqiqKvDJ8UsPX9mUwGN2/exOSVSQSeCWB5eRkrKysdgQcATdOYXC6HXC7HCIKgxzG/84y+k2RLwB4pkhfEFyCKYkMutlvVpUHMeK1TN2hHViaT0SN+p5oHgHw+b3pNgx4A5JBrngbj4XG4+Lr22/m1MTD2a1XHGtC6Eb/zjAlsR+1w4eh7RL1Rk/Y71Xq/gHcrqqpCKShIb6e7XxSlwa+dyTdLg+1A0sjfD/A0Xm1sbGBP3QNQ39Xu2AIEQYDPN4xEIgFVVU0Ae9F6vzRt5yKqquLevXuo1WoM0H5fwESAw+EgExMTffP1foqqqlAUBclkEru7ux3tC5oIOB55MRU+iqIglUrhkbqNc1z4RCR0E7lPau7WdcpyeZ/4neMd7Q6bLID387oZra6uIv1tGgdMGXQwIplMwus1T4U8Le1ShdC/FHA+n9efJxaLIRqN4uOPP8bS0lJ3FlCsqUCBIJlMIp/P4+HDhyCEMD6/j1CwV69eRTabRT6fhyRJfSPDCNi68EoBU21PTk6aLEyWZUQiEayt3Se5XPvdYdN8QCgUQq1WH1bM5XIQBAGiKOpZwRoUS6WSniqNZNgVRc3coB1YACaS6X3t7kfdTVVV3ProFtLr6bYTMG0HJF566SUSiUQa9vGNAKlVGDtIo5aMPbk1o9DBJwrU2FUaP9cMsJUMSkIymexoSKLleoCf95NmzY2RkEgkoleOlIx8Pm8KTMFg0ESUUbPUf9sFSytgu/cbz7EsS9opuSUBWvVIB2Gd1rK2npQo6z6BkQRKVju3sMsg7bIJTYP0edLfpvVa4MQuEA+PY48USSAQgNfrhTUWWMmwG6Iy+myzpW5rx9mpJRjjhiRJqBxVcFiu4OCgzDgcDnQyKdbRnCANjh7PIPH5hhsCXrNlNOtyFA1Q3TY3VLvGKVKloGBP3et5grTrUVlBEEAIwfCwlwwODkEUxbZEdOvjdmAPyxVUqxVG0zQwDGNqb3uRnubRBUGAw+Egw9wweD9vaxU0K9B9hVZ+SwOnqhVwVND0BY1+yomHpY3mRl2EZVkTGcYsQUdgrZrVqkc/DEMzDBiGaeq7/RiZP/X/SKBkDA97CTvghMvp0vcLyuV9E9jTMuOfrIRCIYRCIX1aq11v/ouRduNpnYyv/V+ekvwXAlBHxcWeExwAAAAASUVORK5CYII=",
    rubber = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAK5ElEQVR42t2bXUxb5xnHf8cGfwAG2yEEB2gMJC2tx/IB6heNshUpXZdWabd1aylqpXYXmyrtstMuJoS6bmq3m+WiaqX2YlHKpnbV0qVZu6xJywJLpEGXKHJLCzEO2DEkxDafxibO2YV9DucYH2OMndA+kiV8zvE55/9//s/zPu/7PsAGsK4M5zqxFfTZwkYA3w28wxP8nY+ZpUI+Z2GaI4S+uQRI4DuxUax3ihea4gRcZvn8/vdiBOMh4WjXswjd3d8sApTgh1x1YsBlZu6Ak4pHdsrXhH2TVL01hOvQCE8/sUdw3/Uu+eZBKCTAYTr4iv8A0JRGzoeMu/jfdUE88UPDCvBKM3T34jr0pfA+Xpm4DUvAIgZMxDJe04mNxq4Q57qd+F3l4vCLd8rgpz84T9lxr4qQsG+S2zs+ock9LuQ7JxTl2+sS+E5sqoSmTGpHCEE3HARVzId9k9z+6heJL+4vGAYqHtmJtXYL4XYHs+4ZIEQHHfTQs7EIUMb0LHZxyFUKCoAOdwQo56DbDsQFC9PANA53OcMHlu8jqcHQ3UvZcS/hXdVYa7dwtcUK6AHksNowBKRm84FkTJP0IMAVCeAH5wHEHa9+QfOQnuYhCCSBKq+XY/TcBNRukb6K+Q7b/NxMhEMmdUITk57TsrBvEuHcBJsHw1hPBpBGAYDNg2EiE2H5PkByNEgkwnyGwLoJ6MTGEUIcxMnAj7eIEgjpxZWelI5Za7cQ9k2qzpUd9ybDBBUZ0m82bBI8QohFDPxcbxNlQSjAW14+y/73pFHhKy40xRl+8U5QXCPuqmZ2VzWzGs+wvHyWGvd8QarCvOSAn1LKUFMcf7NRlfcl8Bea4oTbHVhPBhJx/9xXnH4hzJXnm7SlqQiPGvc8R8URISoYVx1ibyoBndg4IobkQKq4zaEC4HBHCMbnCbgqmX2+KQG44xOeGdEJF04GxKstVlktlpfPyiEAUOOeB+JCu9HKL7gIAjzHj+jkQxoJ5a0YKso16w/TwQ0AoYe7jdsYSnxTyTrcHgYCqhwQbndw0j0iQukKshKgJYsLV1jgcBRacSKkSVcddACwg56cCSnKFvBxnPyXUQSE5MOWs/DhaJjmIRuBZAUngb3aYk2O32p7tPY+ulzDqmO7Wvdw7/R1ql1OdBYTl88OyTmlP+CmJq6XSVmihAG8K0aCjmTpfQBv1oQI2YzvqXYfVVRhEQHs+nIA2hwuzrYX8WlFAKW0U+P6z8ea2V3ZwF7Dn+TrhHMTPD/eyO/tjwEwGwwxH15Oibq5GJHQDACn+vvwBC8TiIYIxme4wqwgEaI1QuVEgBJ8K06KWaAKi+gq2UaDfStb722iSV+Jsa6SUqsFY40dQ0Tk4/DnvDDxZ5XnJZBPnDLzknk/kdAMu7//iYqkqreGODH5uOaLmm3lWO/ZgSEiEjMLBN2XiI5Pcaq/T1ZJMD4DxAU/MND1LHR3r0qCkAl8K05q0MugH2x7AMf3WjBExIyszgZD9J0+zdFqH59WBPjOtIMfzG9nd2UDAJHQDL81neXdB5eT3ts9O7jLWpvxvvbmeix2m+YzgxdGVQq5EA8J6ZSRkQAJ/EGc2PU2sc3h4uEnH8Pu2paYmmYAL72E5DEJbOrfN8oMAETHp7A31wPICoqZBaL+IIAcBkqFZWMxs0Dgo0HePPYO7gVPxmm0kAn8Q/HtAMzVGtlZWsemXdsyeuFS72c5ezDfFjMnoL396z9yzHeG97kopAsHIV3iKNY7ZfDprPGO7Wx9tIXqhttUxyc8Y0THp24qeAlo1B9kPjyLbi4mq02yTEoQlENIDz0cxMmjtQ+IZb7oqg9vvGM7td9tpurb21VhoMzgpVZLVsCVQFJNeT8ti45PgfsaJrOZxchybjGZzfhnrvLayEdpc4KQupJzkEbxKfasyQtaitACmhrj67Xo+BQmz0LGa/4R+Iy3fCeEM1xRjQyqEGjFSbMi9tdqd/+kfcUoUQjAqTJfDTyAf+Yqv/nyHd7noiAiypVlUaaCZ612qr8P+vt4+MnHKLVa8gZYy9umNfyupnxzomiLoyqrdSTreoAawGHMPVGV+aKU+aJ8+JejRHzXCpLdjXWVLDaU5PTbNoeL+6iSk71MgHKNrcG+dd0vWeaLqrJwIUgQWqrXdY8bPLxMwLLpRb4mdqPMgNBSnbMaJKfrAA6sUi5uZBKUIbHYULJmUoogvzstt8KMdZVs2Xcb1/fXU1xvZ2k0MepMvd6L0DumurYKNTm6W/HCpVaL/MnX/STwAMX1dorr7TheeRxxX2ptotdeELHry8mmAlzPi5qfVBdZxtNegu5L66oJLA02hCT4VHO88jiBX/5NqQTV3kJRIT0tFSwA1nt2oNvrlL0kW72d6jdEJjxjBXuPyp/twz/+nrQ6l1hm534G8BYuBEyeBcTBCcTBCcy1mzA+s2cl+JR5QK6JcDYYkuM+nRXX29m2L315r1OWwYUwoaV6hexXU8tabT48S9GJUZZGg5pEpJKs48PCh4AkfS3PL40GuXHaS9QflBdJcrUJzxi8PpZYuNF4XlriuwoA2m6yyOOybq+2sqZe7yX02ml5FSkflm7VaGk0SNQfpNq1/C6NydlgQRVgtpVrel+ehkcimDwg2GLrVoGkhOo3EpLX7XXKCtOamBWEgLHKGN9KWZVJ5xXdXAyTOdE/IA5OoGupzhsJAGQxvBZkFNi5sEkeCaKHV64TRg9/RvAP/0IcnFAdL+QEKmMpXEgLfDSI3R/EWJMIBWk9P90ihsmzwCJTGOsqvzkEmDwLLHjcSHCjkYgs+3T5AEpunQIcRhssFJgQLfANJUBJYt/gax8Cm7P34mJDArQxmfxu3OQcoNMaw2+GLTaUYKyrzEvmz6sCUkkILs4WDPytthUEmIsMRK7HNAkpBBk3Te4WU+YQCERXb0Kymyw3NUwKZb8iEXZF0nLYAF6ak0vF5qL0MalUhkRCOkVsKi7bkKCb9MshJzVb6dKBNBmM6Wv7IsMKcnJVg8mzoLmRWij7POyT/+5ShoDUbBSMh4SxygQzJoNR/qQjIl8kCL2JHeXUTyFswu0F4gIkep5kAnroYREDfuCY7wwXg5fVL6pBgpKI9eQGk2dB/uC+VjAFeIKX8Sf/lrYC5BD4HTEG8GIhKPxTP8L5kmsrSCikGlarFNdr0fEp3AuXGEjpEZAJkA4cIcRS3Csc853htel/p1VDKhFaSXM96wj5Bv/SX9/An5T/qoVQYu88JLTGnaAfEdtKjNwRLlMBNxmMLMaiK0hIrSFysXxWhrq5GKf6+wgmmyNSd8I15wKJJgIvA3GvEPSF6NfbxDarS57rpyMhH2pYbCjBmAfQkdAMp/r7ku1zIc1GqawbJaWWObu+nIfi22lM2UVWElHjrMs5loUsV4WUzZOA3C8Iyp5B8BPP2CqX1YK8sqVEScRTxbuxlVhWEGGqsVFTvjkn79ub6zW7RD8P+5JDGXIvYGL4TpzP1DW6LgJWIyKdImoat2UHOhLh2tIcAJNOvQxQCVICKIEEWEounGQC24pz1b7hNW/JdKWMGlLfsF1fTpvDJe8tNtq3smlrlfw7CeT5+fEVAJVeTAWZjTelQk6XQyt9zntSndh4k3m5plb2E8NyE7VqWp3s5ZU6vlfzoGQiIk/ztOrYelrk80JAurBIJ0EUk61s1CWVqE1M5/UfIwpGgPLlL2JjiArNuJP6+W/nfnYke/1vdXPG/wEB8OLa3uueUAAAAABJRU5ErkJggg==",
    sand = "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",
    shadow = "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",
    smoke = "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",
    sound = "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",
    spider = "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",
    spike = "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",
    spin = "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",
    spirit = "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",
    spring = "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",
    trex = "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",
    tiger = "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",
    venom = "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",
    yeti = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAWt0lEQVR42uWbf1RU55nHPxdmBob5gQMDCAyKiIrJ4G8R/AkWjUYrceN2NZiTtM0m7Zr2bE+3u7FNE7Vp656227RN0m13u5tusXG3SVOMJEZRBvwBKuAPUFGRYPgNA6PMMAPDDHf/GO5lhhn8kZjdntP3nDkz3Pu+977P83yf7/M87/sigMBfcgv7v3rR9piniNEUPrDnxWgKH9TzhM/0sz3m6c/8HZ/u8xk9OEazPeB3YmQWkw3rRRApWPQaacb1AX3u5/P1bc+RZlwfcO0bn9CYwmfJAQWLfsGZ+v9CP8kl5kyZxhGrloh+m6BUtIqOqEy8NhudtkPC/cC+b2AfMZpC1AkjotZZh6tfwcfO88KfHQckRi6mofVX4obHU8V3/u0pVi8bQeusY0hvEB1RmQC43bH3NfG+gX3yb62zju9sm8orzyUza7JZnBI1T5Q4YXvMU/dDAA8eAVOi5onzpwk882QGyzasBeCLW39OtSsDdc4GXJUljLQ3Ch2DZ2XLTiTw+HuSEhIjF5M13SN+f+8TJKUa+ce973P86BV67HMFaZy/wj5zEpTIbkrUfLHg4QXie3ufEM//5jmxr+5N8b29T4izJmeK6YX7xC/9+w0xOe0J8dO86xvArNh/ZtbkTPHfn80S++reFPvq3hT/6xsbxVmTM0WJW+6FgBUPKsQV9f2WxMjFzJ/m4fG1SQH3i+s8OKIy0S3Pob6nHoA04zo8zk5RrffQf0stdAyeJTFyMcqwYRHAITwsWzLCe01+1lD4TBgo4mrvCyRGLhbeO+kRVZq32filLWz80hYMCYf5h1cviFAoFPX99q5zVzyIeCwJnzXdI35+me+RXU2NpMTNB6DnfCOQwfANG/3TzT5B9AYx+Ztf9WGwvFwMu5YOgCpnAwDqyhJxSuc8vAkj6GauAMB+rQOVrZefDgiCpIyG3gu4B7o5WXIYgGUb1vJjkJVwNzf41AqQrKTXXRA/v0wtX09I8wnU3myloXcYosbG6L71CgDejdEMHLwNBWZ0456rW56D50Sl74/lOQA8ohT58AffBdvYu7XiPCpbIYdGAE6W+JSwos7D4XcviX0g3IkPHkgU0IqXxOULxoSfY072kWFWDlXWlIC+wzds8vetnzXLf4+/D6BYnoNieQ72H72I/UcvUlFWJROg3H9EKVhvemSlp8TpOFlymL/fmoVa75mQTB8YAiS/XzUrHvdAN4uWzJfvtTdbSeiqHaPbjgYflP9YIl9T52yA6T4Le05UMlhZwqB0HXBVlshhT+hNBKBj8KwsUMfAPmA+Kk18gNt5uq/znW1T+adfqlFrYxnSj4iJ7YsFaayEiE+sgDTjOm65YtHrLoiPr52Ke6CbhLR0Wnrs2Lr6mWNOxtN9PWCMq7IErbMOLeDqV6DWe3BUQmRiBsrpBlyVJXhtPgQ43i8iKhwhArjlioWETJFrHfL9O/l2SpyOlh47C1bnovzVPtHj7GRNmpJKp0scshcGhEnFJ7F4WFK6uNLo4Fj9JTJilQEvvljfBsDF+jbmmJOZ9vACHFGQlbdxtNfGgOfVDYrQ0QDTc9DNTAQSsY8K6vQiCq5egfBYIvptAkCT7VBA7qAVL4kA7oHukPNdbU7hWH0L4cZOVsyYzfGjPnK8LxeQtCUx/eNr+/n+WzdR68E4VS2/vKXHzhxzsqwEgKRUI7u/W8Cj2zaHfPb+4mbeOOBLiJ794nNsLUiVr+ud5yg54RXPlB3E09nJ8IhSmGxYJ4YbDMCIj0iZTdw8D5WtzayaFR/w7KRUI7aB1lEuUPL8agMwm5J3rtExeJbtMU/dXQH+Md4nvC/GL/nWbuyXB8kJfzVojCFBj62rfywidBUDoRXwxoGzKEZZ/vjhalkBvu9UHt0GsIX333qXij6lOM9k5o0DZ2V3WvG52T5+MaQCTl475nORlfFO2putGDQm6P1orD7JVHD8qEvMMv1CKKr+GuF3SoUl4QGSjTHic4+lMMeczB/qvQgZhXwutROV7Qbe4QFUmnjU2gj6nW5sXf0YEvREayIYGFajw4FmzqNBz3/py9tpJoOwKb5IYU0yceVUBflZM4P6zsicTX7WTIqOniAlUUla1kOkqbs4fvQKU9PiAGhubUNQTwLg5oCSqvo2hLBWpiQqyTFBkimRzLxcTr5fzZmrdbsdnvY7h8Givt8Soylk1mSz+K1Najm8Sa3khDeIfCThU+J0Mhsr4mfQd+TnQc/vjXwMRW8tnhOV8meeyTzhfCKv/x5V7X727tjI3h0byc5/nPiMaERbM6Kt2Yeio1fk/j3nG1k1K54c06i/x88A4JknM+SMM+xO1pdIJiNWiUoz5l8r453YKk8TO/inIPKZY06WhZeap/s6H12qDXrH669v4duzr/LTzBJeyFfw0u71sguEan+sVlOQOea1P9r5CjOj3KPwJ4ADRFuznJInpKWj0sRTe8wiZ4tqvYcYTWFoDpCgH6MpZH7qZaT01l9IQ89BbF1ODAnpdDU1jioiecLJT3t4ATWvPu1LkxMKyDa2UHvMgnugm5S4ZJYtcjFo0t6RjxK6ikmJ01Hz6tMU13n8fN/3Pcds4DvboKJ7TBkSalPidFSfPsfHZyqZkpVDRqySq50ThEHJ77XiJdE4VSk/SGJ390C3jAhbVz+Llsyn+vQ5qk+fIyEtXc4DpMjgcwv7WJhs+glVo+9SaeJRxM+gvdlKzIw7E7Ktq5+UOB0pcTpE2zmZAEWbFAEMvvfWtwW4YfXpc0EJWkPvMDGawmAXkKDvy/CEoNAyx5zMoiXzMSToA4RctGQ+i5bMJyVOhyFBz8X6NqpPnwtwCylMLloyX4blHHMySanGkC4SKrpIOUaOSSqygpsPVWPC+7uvIn4GtccsuPoV9A3sC44CF10XfMWIIhlzStKuaVNE5i/wsbJbEIjWRPhY9iMrbkFg5jQj1+sv443QEq2JoPr0OYbdCp9gpkS5vzSmq9tOV7edwYEh5piTaemx03L9BilxOoa6GlFPXxJSqJpXn5ZhHK7SEK7S0ONxceJUB1MfmkEibbS3dZJkSiTJlMjF+jYS4vUkmRLp6raTEK+nva2TyQYVf6j3UlZ7TLhrIqSYEQk4ZQhJVpSsLP0tFSEX69tkq0pNQkFl65i/Sq3imI2V8U4Z3oYEOzFrJp7Pxfo2X+X310/6/L77HcDH+lUDqWRrmuW5Si7rj1QJrcePXrm3VLg38jEMCQfpauoO8kNpQv6+Nr4YkuBX0R1FuaGAlXnZ5OYa5PvWGisVB16UlXA3/3cPdCMYUlGtWENpsYWjlQrWj/KApOQcEwFK8FeeShNPcZ3HB3/nvtDl8Piy0bblNSpbxyxpSNDLKPAPeRfr24KErxpIpaI7CgvBwgMYFxpZuftfqeiOkoWMvP77IOHff+tdWUD3gq0AIfOFx1amB1ha4iGJvN853M7xo1dwCA+HrgXGLxxcaathM+tGodscUGlJD5WgNl7bVQOpWCjw5Q152byyPSWkZUtbHbgXbMV9dS8qTTyDM54I6vPots28VPoOgiGV/IJc8k1aMGk537qFE0dOsjy2hT2/KZKzy2xNM11NjXKUcQ90895JD+c+EnEIcwNWicJ9GxeFuIbrcA3XjSlDFS8qbNex3JzMo5ue5Fx9LWHdDXgjtKTE6UiI15MQ70ODWhshk93F+jbZ6gBL1LPZ+8LE8S1Nr8LaoeJcfS1f/vl/U9rqoKnfTZpeFcgXC9Yz1K8hLSNVvpefNZPX9hTx5Bc3MyPT5woupwCtlag08YSrNJRf7Wa/xUVTR4TQ5qrd7S9jwLL49pinOOq8jDJsWPROnk1W3kY2LA/n5e8Vo87ZwMq8bMLKdgKQrWkOIjsJdsV1HiwUICZmkH1LICI7ekLrh2q7W1wsE7w+K9/D9dJWR9C1l768fSwkLtjKmSMnuXX6cshNGEWMppBJ6l7K9G4xbFI6L40rXR/dtpkdO96mvucS5rwfUt9ziRPl5SyPbcE9ygvS+p8PdqmIiRmsyph034sspa0OqiNFlg2FLtBOiuHkj+OGUGX2nt8Usb+4GeNCI/kmLftNZo4nV3OmzCB6bTaiwhGWjiRQ1PefKCapexnSG8Rv/nDXhHn45p3rfBMsttA/aR4UmHE7z1MBqGr3w2haCj6/X5UxifKGWwgdDby0e31Ii5W2Oigttoz59F3aMsHLzyJEefz+4mbqvYvoL26W+5xvrWfvjo1+5bTvfVLdAVvYX9zMT3buEo+2XxYgjHCb8wZ6Q+auqAwjJCXR1O8O8sHf3fbSQhi5GVPxtrj4qKKKjumLSV//MBes0Sj603ApMhCUj2FSxqEwRfL0lkRW5c0IEO6F1w+iH9BSf/UWihsnmbH2c1hrrHRqFaTpVaTpVVzvG2GKIMrzkD4nxXCSPGF8KUVDaasDZ4eTr39hKp1aBZuy4qm/eovJet+3eRR9kpLNeQ/x698dhqQknB1OKo9aaO/5cHcABySnbRM3fvjLkJqX4Cf9fVIM5+iug/JCxlKlGDCmvOEWOxbrAhBV2urAYrFh1nmDkLZ/1IpbC1IpbXUEvMsf/i+nqCeEvmRpa401AAlSe7GoBeUqI+Vf28Nty3F5cTQ8RrMd13AdGky72toieTJvOi1+6UFRqY1jRzpoqumj5ZZIWJoGgCfzpstomDrNJPc/NSywIiGStz88gxoN5oxJvPD6QdIyUnlmeRydWoWMMInxN2XF06lVcKasnU1Z8XjsQ0wRfErNN2lp6nczRRBJ06vYX9zM5i05stASQiwWG40XTmPOeyggUvgLP1xu5fKfDrDaO3n3RdcFXMN1PgTEaArZvknDO6ft4ud2bCG/IFe2Qnlp79gGhd96/ar8WBkNpb9qDCC9V7anBLDz/uJmzrfWc/T1t5GeP7759zUuNAZc80eKhBLJ0vbLg3LOYr/WwdnLbwahDiA318DOtc8T0W8TmqyH5JxHVoD/vvsj3/4eylVGWQHSmv3SBWpO1boCJrUyL5tTw0KAG+TmGoImv/ihp+Xfa4wOVi/zLWrabvuSf4sQx4q1i6i3h4ccL1nSrPMS/uEHGKKP8PjNDGw3OwDYMXiFht5hnvvZO7KLvVjU4otecQ9jqzxN5R9/R6ftkBC0L+C/Tp7Wv0748AffFfmB38YF8NLu9TJ7Sz45XG6Vd2vIy5ZdoOLlD7BuWhzg61rnWAKy3JHK6opotA89DAwA8BQDHKj6PSMnw7DqfgwhFBBWthNjvJNNw0vBupRhDRimIitBSq/9kQg+NO4pE++8MyQpocm6jzalKCyyZRGWlC5mRgqjIWQMqpIScnMN5Oaux2KxUd5wC+V0A8M3bHc8cZARq2RdpK+uVw70+ba3NDEoB/rYxFLcjkqe+ZtZbB0cChqbGbGMx2+2MKwZGyuv9t6Chglyi3d/eAhXZYl8IMM/FVaEWhBZONglhicZ8M8NJKEl65eX9lLul1Aqp/sKnZe/Mg2Yhvv4EUpbjTKUHVGZASjwb5Iw0nd7COEB/vqNr7Jj5RZeNwWvGhdPghXzZge4Tmmrgz0vfyDvOPUNHAqqd+QFEelGa5gZlTFyV1beRhZ+YQ5N/W45D5A+Ei9Im5kjtkFWJESSEg7NzYOkpqp5ZNncACZ+dsdjNNUdp/ZSFwlKNenKCAZvO1BP0mG72cHgbQd/6myHb22X8/pQrScmi//88C36262YBoYZvO3gcOcVrkbCT0rep7TVIb83Ta/ihl1Pa4OX4d6rOAYbd6tVcwJqnpBHZGI0hahUvWK4wSDXAcpVRpn1h8utcrwHUE43BOUCUukbKk/vOd/I58Vkwm63BdwbeeWfJtxBCoL2zr/C8z/tjEQnUzVfzZ7fFPHC6weZZzLLkcLf+m53bMizAnc8I5QYuZjo3BWiJ3YBrsoS1DkbyIwUqBsUZfaXtrP9w+CpYd8zv71mUkg2l8KY3nkuqOz9tO3FohZZ+RaLjVNvv4G7+nJA6LsnBUgLI+qEkSD6fOTb35MRIB4/i7BicYACyhtusSpjklwF+uf9oVDxIJp/jWGx2AIWX3aufZ62preEUGsedz0l5r9CpE4YEdU5GxATMxA6GhhptBOWrmPlaAiUhM9/Lj0gjZWSEQDP7QuyIqSJSgqRiPZ+FDRecEDOYSRXrSirYuCdnwWdDbin3WGps78ixONnEdJ1zDXrfdvb4yzvXz8sE7wB1rBY5soT9dy+AOQGZHahskT/9sLrB9m7Y6OcMZYWW7CazHL8PzUs4Nl1EEVvLfZrvvzAa7PhDp8JnA1ygXveHpdjcaQAZj1RQgZOsUEWXOhoQAByv7I+gCgZtw4oKaO02IIieq5fqmpEYZ97z1avt4fD6Fjp96lhgdnVVRApcOZaB21NbwltiSLJNuHTHZLqG9jH9pinKMMNQJSQMcbcjXZoPIsIhKXrsFhsVJRVMdJoZ6inAvgeubkG9rz8AUsXqMeqND9LS5C3YMNisZG/XTuh4IrouQF8Ar7vPS9/QGakwOad68g3aVn9WA2J7YtJ7jh7x0OT4fdyUjRGU8jp/t+hwbSro7OF1GlLfb4mGImNt5OWMJeUhGTaPFY+Kr2CEBOBEBOBImsT7dFqvC0unvpiJhfebeCf/3iJlIVTyTdp5TUAWZkx4TQ3D3LsYj8jMeFyxfgfB7pYPSeaM2XtPLQ0lo87o3lmeRxpehVN/W52rn2eBTNmsXnnOl9x9l4nl/90gEhR2G1zNjI+9t9zGBy/WiwVS21Nb1H4TE1AH6fYQN2gSGakILuHxA/+1aO1xsobB87yd+NqhfF1vUSQ1hqrD+ITFFkrv/wHlqh9idNp1xX5LJLXZiNfSBDeH/Lc8TzRPZ8VlnaM04zrGNIbRPCd+/F3B0kR0jVpQoAcOfwPTEmptv/6nb8SSostzBslOGuNVe4jMb6t8jRRQgYL12ipOeIbs3CNluOHq+XK725y3fM5QWnHuMl6CFdXmABwpuygTIRSk4Qff13oaGCJejYr87JZmZeNOmcDr/3LMUpbHRw/XM3Otc/Lgr/7Q99BqPyCXLYWpJJv0sqML/l7RVlVgPCnXVeIyI7GuNCIIWcJ4QYDX9/27F3luu/T4pI7fH3bs/zPoY9HDywFo6Gy7oycIEnMb62xypaKyI6WS+kl6tlU1p0hLF3HS7vXy4TmX4Xu2PE2uocisV8epG5QZIl6NhHZ0fL9oarbQS4wvvb/xCQYcNZvuI4YTSGW2jdxDDbuVrrn7lZqxV1tzdeIT41BKfjicWy8ne5bVm42t3LSE4e3xUW3Owx7ywVqB3uYOs3E5C4dbR4r01ekkzhspKXhIyoufswS9Wyq65toUhpZPSea/cXNfHyjnZqWYaYpZzN9RTre1iEUpkh5XvNmKwn7OJrG47+Vc//xmz0PBAF3Ojg5nhucYgMX6vsJS9fJlpb8VCK2oarbRGRHY9Z5qTnioLLuDLl/u4ahqtvyb8nX/ceadYHnk2qOOLAc+/F9/xfKp1aAP8RiNIXE6S6IjqhMIuJWkpOZJfdbuGaMvUMJEOreGwfOMtJoJ/dv12DWeam3hzNUdTtojFNs4EzZQbw2G19YN0UoOjBw19OkDxwBE6EhIm4lADmZWURkR08oQKh2puzgPb1P2u1psh6677k+UAWMR4NK1QsgE+XdhABQDXXijpiMaqgTRdTkgMndcsUGls8RCmIeieDnb/36E8/5M0HAeOaVaolQhdWjEYqAMPug3vn/qoBPI0Qo353oH6ceRPs/U0Cof1h4kIL82Svgz7WF8Rfe/uIV8L+N1fhJPbu49QAAAABJRU5ErkJggg==",
    blade = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAPHElEQVR42s1b228bV37+ZngfccSLqJtJWpHXshJZK8RJHW8QqUke0tRFsS3Q7gUokBZIbaBo39LHBtu0wKIP3X8grougfUiCZIF20SR1iyZxpEZxW292bVnWbS2JF0kUSVHkjIbikJzTh9E5nCE5vMiyswcgJJLDw/l+5/t9v8s5BB7beP3o8es1uEc1cYQfY/8ntNWHnuuQL8JxNkh6psMAAPX9GLQDlXvYuR+JAUL2iOlmD+aScCSrUIp5LlNJ1C783veADz5oO99p8TzZ+4EA7lLQ9Lr3J9uwrRQfygjcyVL8OgMvvzHM3hm8xWMHGXCXghi8xWP/nbvcn1cSeKvdlD8CIn87huo5D5tP2ZcAAIJfZEbYXrrDgRwPDX9i+H90Xb8xj49I0y52s8q+hB1k2GWpSxocZ4Pk7SenSMgeaUp35j51FlL2JXiWy/Asl9lr0rQLIXvk2EtpPzEDvKXffDlsa6BqPQB649wb58nwT4Ior+1xbs0DvsdJymGbTvvkeebjw5gCubUHD4Dg+wrKYRt2xyXGAqPxunUH+6NWWQqYuxQEjugrTbvAXQrqdH5jGIO3wuRgLon9I+bQIc7ZSGgtwtlWilwwWSXlsA1KMc85ECRG8ILHRyAluIT2mwC+KQMQIM6tYiR5HuTWHorjjo6Mo4xLSF0SMYgw5Euayc8BQESQ8MkqtAOVK68VIXh8ZG/aZWK8UsxzOgO+QEL7plyA090wcqBy4pyNiHMlSIYVpaDqX/csl0Gwh/VxBwSIJvDFcQeK444jFgkE8OOQsomxpASb5jl2uH0kYZDGbcHjIwBA/dooXEaQRlEzMsezXG5gkuDXjUT/hv8mr2vFm6toH1YeYyJk9g6CKH+OPafGKYdtkKZdzAhGY1CNsDLCSeUB9kfFAJOV/+D7wAeGm9SAK8pl7kbyS1KvCeJcCeW1Pc4xVyJ4Yxh9VzVkf2mO1uTWHrtuW0v8eqbC3WSMRhYE31cQk+5xEX4MfI+T7P1AaHCT4PvKiaTBj1wD2g2jGxhFbXvpDtdJXXHFdsU037WqBuD64zTA67hi4/EJ+RwJbRUhewQvnvkh6Q8MQvT2IuAchEtw6/QOkIZPF3Mc5qv/jl+ElgEAO8jgtzMvILQdRkZJAgDyWgoAkM2mEcsscQDg1jw4idU/UQZE+DFcOvt75I9H36zl2X4VABA45W352bXcIvt/ciZqeu9wQTRdM3//U2SUJGLZFVQ0FZmDbZYHHMc43MPSnIa6IXEEf/Xtd7svRqKS6bmqHZqeO3m3+QOSC9q+kz3dsS1DlQj2qzvYVRMoy2X8C/6x4+jAHQf4wMAIOdM/idGBp9jrLrsAga+lpyHuVO09rgeBSmPhw/tVqD35lt93KKum5+UD0nQuOvomnFjLLeJnX76Lmw/eOyq/X7fUBq5b1T4zMEWeib6Msci3ERL7IfK+2uJoeRzYd5l/A0BOTpuFjxcxqb3cAN640vUsOJRV9Pb2Yjm3wF4rKfo1O+kkJgcuYqg6Dj4qQdUO2Vzv3Pp7fHXvo5ZM4DoROlrnnxmYIlHvRMMV/YFB3UD+IQS8/SbDSFoeGSnNDPEcvqtrg1gyAa2nev17X8U/Q2Z/ByH/UM0IFQUAMGP/YcOcTt6NbCWFN3/6GmLSPY6AgGsCt4NE6Doi/BhODYw1BQ8A6VzK9JcaJeQfYjcJAGOuC0AV7EYPZRVur7Pltzt5N+4k/w/313+J/sCgaT4KHgCynhhEzccMqWqH6LMP4uLwZWgHKjiN674hQuMs3+O0BN9qGG824Bw00bRT8NlKCrd/NQcaWo1jzHWBCWmffbBRMAE8+61p8D1O0ixDbWuAa9VriPBjGBJHugIe7h013azLLjC/NwqbUeBU7dD0cPJuFAoF3F74qil4o0FbRY+p8G/guSdesawW+da+rxcu3a6+ajPT9LRt/CjN06k//moI46+GUBaKOJTVBqWn44vNj7BVWm0AbzRotpIyCd+JFUME/wAO11mc72YYb3jMdQFD1XH0TTjhnnQiOuNHYFRPfaMzAuKzChZm43DD2eD36VwKZ6JPNcw/Zn8GqOgJlpr3MQbURxIn78a/3X0Xn9//kOvaAFQxj0P/ZjR1Tzox9VrATGNmiHF88uNlOBQPC3c/T3zeHLzrAgKVCPiohLVcCg7F06AlFHy2ksLHi+8gU0nAKgrw3ZS13dKf0nT4eSeiM0LDtbn1EjPE5EwUvVw/CoUCVhN3ERLCDdczgx5Rvx481Q86fvblu9AOVM64oB0ZgAI/jv/XKzStA+hqNwNPR4Gk8cXmRw1uZDQondOYgFmFzri8eLx9gcvcS7Vu6zH8n64UTUvrV5+Crx9fPfjMErwx5OWkrGUYpdSP7a0i6p1oW5Y3NcDb1bePV1q6Kkyh+yacyElZTM5EG1a/XgNy6yV8/vHPodqUpuDrqV8oFCxXXtUOMX//U4T8QyxDbeXOfDsB5FyVzmsFIYwJ37Pg/SrWcovIbueb+n1g1GUySnxWwWririV4Sv2sJwaR98HtdcLtdZpCKP27tK3XCwFvv2k+yuqOowC1WEgII11KdWSA08ExjIT1KFBIelAGMdG/GfVz6yXcmr9tHVX4MUDTq7zwZJTNF59VsD2volAosGKJUv90cKxh00TvFnVhAL7HSU73nTPl961Gf2AQU70vAABS+SRkWYbX60V8VkFg1IXcegnxWaVBD25+eAfr6zFLv6chb+zP/AiMBurcJ4dhhLD9HxwKhTTmNz9l85SUQ7jsAi4OX4ZSzCNTud60LLZb1ft/eOEv8OTwJOY3/wuSXGhriN994k8QOOXFWm4Rpd0qAECWZSzM1kRo+UYGQIg9/+THy1iI323I8koVhfk9AAw/72waRagxt+f3sRi/zVwGABRNglvqxYXQDG4+eA9WO0fMAIQQcBwHvsdJ/uiFv8R3Tr8IAPj9qdf0L5SyKBQK2JBWENtbhbMqIFlYBwC8evb7LNxR8Kwg2q3i9k839D6+14vlGxks3wCbp75mMKa6tMERnbFZimhuvYRsJYXM/g6jvktwI7efwnPid7HAf9ZhKnyUJ4R6hrF2bwlr95bg8Dow1B/Gk8OTkLQ8zoYnMIJRAK8iJ2WhaoeQtDz67LrVN5Prll/k9db6grIsI6emIHp7GWhjBTnpngYqesfIPVkyUb9eS+KzClN92oDNyWmMqE+jb8oJV8zNdKDrjZGyXEZc3kB8fQPEV0YyGEd4MAqR9+kGCUxgEGGT31sNWZbh4npQIgdYLX1tWnEjeOr3tHiKzvhbJlAPUmtM9Y1dp9PCk6bOUVe1APGVweXN21Fc3oGdahLx9Q12jdEgmZ299v0BcoBYdbkpeGO8pwlPfYlLQ6jxeex2waT6JeVQT8GjEnLSCW+NleVyU4OEg6MY8A+3/XyGbKFUUZqCN6a6vF8Pb2WhiMDoiGUIvfnhHV3tBbcpbPLho97gga/zVJgmP3beeSyDdAI+p6YswbOeAQC1Jw9ZliHyPuTWSyyEGlf/zj/lsDq7awIvFoPo8w7UEiOxdLIMOO6wAi/wIhRNwmnbeI36fhWSlmcg5v5up6Fh8iC11hT8UHUcECXLVLljAzirAsrofHV31QQGYO0CObUxh6B7CAIvmsAXSNqURxh1dfnGUW6x+zWG+s3lMu07mMBLruNVg719vSe2+s1Ez7iBEjYUKQWSbhlJygcEGbKFof6wafVDh1F9n0E77H5nyrIl5iufCPVpVkeB1+8e0ZAn+1qHURfXg6S2CkWTmvq92pNv2ltUNMm0d2hpAEL00r+iqQ/VBbLyeyNwI20p9VuBpyFU0SRTvA+J/Ud+X2K60XAf+zsdRgHuT3XKZpa4pa3bptjatg9QlzMYwTcDbgx5lPqdsEngRYTEmgEC22drfp9u3xXWj9FZuoBeJWUqCfzPxn/i9q/muqZ7p+CNft+O+nRORZMQHow2+H2hUIAsy3D0NLK8QNJti7imGhCT7nE3H7zHpR0bXWuBokmWlK/3+06oT+ek1M9IaYTEfgQqEZNo6hGj+Vzuo2N0zXaILUXQrXkQy65A9PYi7dhA2rEBh9f68KOW5xpEr9moD3ndUJ+B3z5rabz61+LyYssDE81rARBwGodTqHWFAGBLWQUcACnZTfsAZbmMRHUFotrbEny933dCfQAm6iPtbms82oyRZZmJele7wxx0QdyRNrG+ex+jA09Bkgu1Xr2gJ0tbpVXWE0AOpq1rUwgT3BCLtdOdvF+FLHVPfbEYRKAaQYEkO3KdDNli54qi/DlA6zgV1n1FO1C5WHaFGE+CGENfSAgDQuuboOCN1M96YoDUneqHxH4E5LMdiSbTsr3VugjQ1eaovptKWdCsZ9du0ISFgqfUr+8ataN+Rkq39Hurkc6lWgpgGwPUfuD0tPgyAs5BdnTNMlkxnAeg4Mfk57sKeUxbDOBDh9GO8wWaNcqyzASQJnldVoO6xS4OX8aU+JLuPxEzrdqt/HH8PkO22OeZ6suRrozn6OEwv3kTO9ImAOCq/Wp3eQDbE7BHcCE0g74JJ1Px3/FfxTN9L8JZ1Z3fyApJLjSWp11me9Tfmd8fg/qU/nRj9Fr1muV1TdutBbJ3lMz0Yrec+OtMfB9inwAv0VvaXhLCGWEKIe8gvGIv8sU9Zgyftw8eZw9GSk93TX0Fkon6QqEPHq0X2+W1tpS3c072+O/tj3Fz/UPES0tv6a78tXUa39GWlz0CweMjF4cv40JoRneJurFjW8bC7v/C5bNj0j1tOsu3Y1vumPo04aEMytkTKJGDBsDGIilDthDbW0U6l0JcXsSD3Tvmn+e1qmO6VXZ6XO7Z3t/C+f7nWffVshnSBEA9mBI5gGvAxlaeNjbp5+urwnrAO9ImlGKeO84Z4g4NoB+KNvoSPc7+3BOvoL/8BL7zrVcaTnA2o75x9QAgqa0yYXVWBTw7+BKbZ8e2jN39bSSqK0jnUuBcFTxIL7DzwdaArU+GPjQDrtiuNIhKMxfh/Sq2pPWmIqflOeyqCag2Bf+a/2eU1/Y4QN/IpAbd1RJYL/zCdBjaitb0OF8rsTsxA7QyBj1AfWZgipzuO4dYdqVWlPQm4EjWEqBWoFr9/o8Qgqv2q8f6bcBjHd2cL6r9WvT1pnQ+zlmlb2zU/4qjvsq8YrvCALe69nGN/wf6uC4dM3j6xgAAAABJRU5ErkJggg==",
    blizzard = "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",
    bomb = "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",
    buddha = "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",
    control = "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",
    creation = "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",
    dark = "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",
    diamond = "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",
    dough = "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",
    dragon = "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",
    eagle = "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",
    flame = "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",
    gas = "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",
    ghost = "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",
    gravity = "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",
    ice = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAARFUlEQVR42u2bf3BU13XHP/ftL0m72h9CiyTED2E5EJAVbLARmIBtDMUWxLVLGtPao7Qe4pn2D88Ep/GkE8/E9kybzDTujP9IpxMcjz31kLhDXbeAQ6wgwMZYYLAx5pcMAUuspGWFtLvaReyu9t3+8fY9vbc/pBXGmbTNmdnR7ntX++75nnPP+Z5z79r4PYrNsRXFthTFthSpHrdcF5UpFP7UuK5fE86ZyEyE/1Vic2zl/6VYFF/2r0XvO4PrcQbXA3LC0lV34greLUXVncZYZ3A9ruDd0hW8Wyruli9tzuJmKp/NbNdAqA1Jb9DHtYFeMtdiQk2eQlTdif/WW6U+/tpAL+PRxcLuPy2Dfsl9SxrZ1WPn2kAvErdwN8yQmxaMA9B1IsTApRahf382s/0PDwAdhIamUzJZOQ998m8c6EfiFjP9CXnfkkYWuR0AnElm6DoRAsB8veuzYc5E4ujfscjt4Ewyw64eO/EzHnEzlQdQbrbygDFxgKBf4m6YIRcFvcY1gEVuB4uCXhbPsFuu18+qBsA99jnhy2HOJDMscjvYtGAc1fHxTY8xZQIgsXV0YHNsLXi4/tnm/9xiTd1qycp5uMc+NxQzS/2saupm1xmfzyQzACQr5wFw+uq45brT7ZQA0nn4pgFgL3elZF/Lx0SieG6DdG7920O5iWuT3tVjxzOnjkRfuEDBfMm/ri2fRgb7R7/0wG2fMqg1PCi9QR/xSAw1FhFCjKEmT4EQqACc0sbzoDQrtGkBdJ04gjvnFVPJrh477rZ1iP6T3FsZsiwH/X46mRYAIr3SeO5NA8Ds2sUCTcOmzei5K9ndCWAFJRYRBH3S/D/5incFHtDe7H/Zcq/rRAgq5zHe1o69G/b3Y4BgWa+Z28ny4U3NAvZSSuufswNvi+T4etwgx9vaaWqtZeHf/SWZYzFtUoPdcv/pIQOU/WONRSe/f6yR6jsaGalbQqq701gq+TJavZzqWVYQdvXYSQ5cFdnML1HcLYj0ypsGgs2wfoWC4gwgnDMt9FNxtzAe/YDRs/3POT47+qPE/NVcSFdxcXgMlgcJLpzPow8s5Zt/9U1GB2MMvL+L+fXeggd9enEM6QmihD7Deb7LMuZSeJSMw08FWVzpEONt7fhqqum5eIWLp8/iHI8RGx56TmYiyEzEoMuKu+UL02TNA2pD0h+8Fc8cLSJrgavVNKyVeESzeOqlbbieepGEx8PFQxEuAhm3YNVSJ1u+/4Tm0m/9wojmnjl1yFmtuNsmvs0cLHXxzKkjkfMitXo5LF6Cg1/z5Es76Dn7MQc6u2Sir5Xo+fNCiDHNC5Lb9SSF4mnRYtONECFncD0zH35Urlm7EccyHwAVqouviahl8KHjaeO9Y5mPmOoEoA5Bq0+lxqZl1ZGRKIf3vMuBzi7krFbG29pxvPkTS0bQiZIeA9Y8/x+sWurkx9ueR85qZbR6Od5zL/PM9n9irlchkbR+b6IvbICRTXyKEBqns3V0wA5n2UvEbnNsJX3l5wzMauejpkZGkksA2LDGzyeqn41zJgZvmT3xPpEspBTDWS0v4PWysn01an0bb//jd3HnvGrjX28BYPcrvyzNOGZpnqd0/gOybR1HRzOcjLm4rqTYPNvPnCe/Qftj39DBkAc6u7DPakdU3amB8dpEvi4HDKGnO8XdQuO962TmkWdIeDyaWyYSBhh3VWts7WRMMTxDerV1XGPTlD8ZK+RVu3/6CsnuTlb/yf1s+f4TjIxENSv3HDH4P8C33nid60qKzLGYBlrbOn7wvUeMZ+jPsSwbN/TGVd7fP8TBfbtJdncWpmtTSi+5BMw5v2HTZsbb2g0QzEDoYMRUJ3UlyojrSsryebkc0/66JUeSgsN73gXgQGeXMeaedfexsn01R0Slce2uagciHicQ8ANMeFdOjo5mqFBdludVqC5GP7pigGEuxiaNAWYv8DW3StdTL0JDzYS7j6atyCcSbFjjL6qoLivmBWjOo1mfDQ5zJCmM++rQsOW+fi8fCN3Djo5mphXgsrt/w4HOLq4cOWoCQlpqQFGM+eleoINgBsBT7SQxmsaTSDB2eoiNdwVZtdTJY82Bm0ZOdKB0IO6qdkxbebNXHNz5GwZ/9WrRarJg0cp4r9BJjVlpT7XTAoauvJ4d/vbfw7x+YYTPBoe/MABfqa/hseaA4VU3onxPlYuerINPPLD8z++h/tFvQ21ISmkQ2sJ+wGReYFbebP1S8kW8QgfxK/U1XBiHn74ZpvqOmVxXUsRUJ2HP9NsYdQnJsaefJrS/0xITCoohxd0CQ40i2d0pXW3tN2zFQ8fTHDoeLgDiQh4DDmUnrNF3OWpwjX1JyVp3mLvvrdW4iaq5cwx5Q/PxKemixZ69gP9ntAovObBeuLv3yHwvyLf+7qMTVLSYRxw6niYQmJj0cFYtSGfDWS2VHZnl5rY7NCK2QUlzbsTOvt2RgoC74FqKnirXl1AN1oYkgBqLiPFr/SS7OynlBfuSkrHTQ9acfzRSAMKqpc6CNKa/14GosSk4lvlYfizGxZmVUK0QHnUgGhU2BLS0W6G7MoJwjoGa3dts6emAYzeTBG/Qh7ttHYDUA6G9e48RCzzVTkhA5eJaxk4PUbm41vJl+YCUIx63xio3N7rora7FMZrh0IVxVjXY6cFl0O3J1rbOScJIYqpzWh5iN8rezHbikQcNi7va2rF379GCn8eDJ+8fS4FQTPJJjOV6UjGo9VyvwlyvNvG9B6PMf6DOsLpFaQQkCmOBPu76dHuCejNExnuF482f5DogNYw//DjR+7+V1xmpscSEcsS85mtsSk5R7eVxY7zMstYtDNcOTxL4ijHSqbymAAC9364mT9F/vIdA+ARNtYoR9HQOQBEvKBYbLLzC67Ws+ZGRKDtDKePVdzlKb1w1iqvdfZr1Hct8hKUkLGVJxesm6erXJSQLrqWm3xOU8V4x+KtX5Ujdkhuy9tjpITAFQp3GzvUqRprbl5yY2F5grXuILQ/NZGcoxd73omxY46cnm2uVVyuEAUxrfcqcr49TXRMBUimjJWbr6CD72mvEI3MJAgwMGzFAZ4Q3IjU2hd198NZ7KTas8bMi56I+Jc3eg1GDA+x9N8WKr8+kJ5tn9VEVxNTKX1dSRtWqV651CCM4Tu0BO5zmWCAzjzxjrQirTazQ47FUiZPJyEiUt95L0dRay7kREN7c2s5OTPaFd1PMXxUsdPlRtaxntPpUVgYqLAXYhQB88PkIn0h/yTii5BMhW0cHz5pjQWuthQrrr3KU/6o/xd5oihfeTRWQmTohWGDL8OxqF1/1p/jhxiB1QlCXs7T+3nytlNxTA48HbQXVZ7NdqzrzS/TJ9wV2OPkR8EK8VyTe/7UWC/IaJKVET427j0Z4er2Xs1EX+w5GDcsDCK/ga0Jh4xxY46oAKiBHlVcGNGq8u09YLDbZ2m/1qbTX2Ereb7Zrpfo7OMsMgs7DiIxE4TYSfWFcQH0DJBI1RkwoR85GXexLSjas8efcXiDjkjoheLJJFFhLn2yzXdDYBIdHineY8mVloLTyB1OySOuuCABmNqhVSgJomQiACee0172eDmOqk3pfzpI+zfLNU2zINduBgA0R19bvZNZvthcHYM+w5MCwHhwr8Yl0aQB05RV3C/aqWWTtdqnT4miRjtBUy6AUUWn1qaxx2cr6nmY7MC/AJ5dKk6C5XqWgytTB9biB4RyJUp0F1WCBB0jnYdTkKdzNrTJXD2g1wDSlVC8xv7Ex16vQaBNTekOrr/hSaPWpNNpsBeW1/rnRJtg4R9Ibl4h4nCNUFs8CNsdWvIsS0tfcKm0ND8prA72a8g8/blGmLJmCNFWoLk7GFE7GNF4Qyk5d25utPF1ptAkjRkzKA64N9BJ8+AncuY1PowwuAkApC+sFk94zLEd64yoXArYbUq5cYEJZqfUW5STVYDaCSHbPla6nXpyoArv3QH4hlM8Gq2s0TlDtxPMlKqG3wnRWV4dgZyjFcjnGnNl+w9rFlO+7HCUmtboi0RdGysri/YDkwFXBS9uk66kXmb21g0snh/AkElaLF6HC06XHrT7VEgOmst7OUMpwX50bhJGEsw5iwokvlLK05XVA+i5HmTPbzxFRSViVXDwUwd22jngkJrPXJiKzXd8PSEfeIZO8UzR275G0dhhr2pPLAtNRdKplMJXyemzYGUrliqLi/huW0qDTPTioE8IABFEJl6Pa35ysWbuRhE/y3z+LkL2mVcB2PffbHFsho8WAWFMjTevuZ+i63lpw3nAg0l3WXKCACpO4f9/lKEdE5URFWO6zpJbyBmOqNveGSm3pCLiYo+YzvvNnHH/rF7K/v0WQprApGrvQIsiVw02ttQxdv47HkyaRmD4ICY8Hn5ImnLeVdjKmcHR0gp9vbnQZSi+XYzekvF4/fPDeFaOhkumHKjB2vM9GXfysOcAHSxp5vT9u7QobhxCT24merzSWgq74jYCgZQm/AYJFcpZaGBin77JWEvfk1jWmzQtzIVSqOZI/bq1bGA3ZFfMChLKS7OgRVq5ezYVx7bQKnCmsBfR4oCY/ZGDXTgCatnYwdP26oXyxtV0qPiQ8Hs6N6I8oXtaeG7Gz3K/tB8q4JOwFGZfU+xQLmwyj1RGlQPApaTLHYhbl58z2E8pKGm2C7/7NQ+UVQ2ryU2yO78AQItndKS/nGGFTay2XhooroQdJY+coB4gnkaDeV2WZ5AQgE/KO9OUMrrLAliHmK777XLI9JoRxZsmsfH5QLRZ4ixBRQTbHWGMXWkQ8EpPe7k4u5e0YT+r2CQwSZVFEdbEwkCoAYTCmWhqausUL23VWzzD//6WkZG3uqE4g4CeRLGy0GgbrCxtnByZlImryFNmBt0X0/HmRemkb9v/8t5IuX2wLvZhM1rFdGBi3ADYYUwlLaQBU71OMZqh53KWTQ5adqF2/vcLISLT4kovLqTygcK9QTX5I/MztIh7ZKb3dnfDUi3gaaorGg0SZzZNS4FTkAXJuxG5Yvej+ALDi6zPxKWkD3A/eu4JDVDKnRHuuZEuslBfobDE78LZIDly1eMO0UxWChYHxAsvnX6tDUKG6LFYvxTPMscWnpFnrFgUHNspviRURvV9gc2wlHdlONrpVxCM75az+k2QeeQZKeMNkVWF97lCpXqeXOnZj3vYyj7XsBZrYoh4MzUEwX/Qjf7aOjnIPS+dxhcx2GEBc7org79um9Q/yCqepukfm3j1aZ3DSYmhwxM4gdm753VWqTPcywPwc2dGV33T/zEmDoBFUdx6bHgBmEACy17YbsaFBb6BM0xumotEAPlOwu8Ut2PLQTIMy63IkB4LZ9Qv6gV748bbntXPNgNi87Iv9YsTcS3QG1+NumCHVdX9PdnmTkS1WNNvL3tEpZnlzgNQ3Up5d7TJOjxlZx03RBqjuBY02wXM/fJm9r75CKvK+KDsIlhMbQJKOvEP8jEckdjyD/7dv3FAWKBYrKnJLxKekjfeHjqeN/cbhrGoomb/ROjISpe+y9vrnf/kv9r76Cg/du15YWc9NEuN8UUcHtrcHcDfMkO62dYy3tRubIroC+dbNV9p8X1/X+5KSQPgEo5e0E+Q/+N4jBAJ+I61d/d0oPWc/Jh7STqx8dOZT42iu0eaLLi744dVN/9FUNvNzQFh+PVb/6Le545bbjarMrBiAMthNPBTheEybjug/aTlXrEdt+3iMdDItnG6nrGqYa/lFSjwSM+4DmE+KTiY3FYBisUFxt+Co8smqhrkl05F54vrkzTykFEGbakypOf1eRMsUcsrJlycSxd1ivIr9aszm2Gq5X+4vy8TvBYi/0NJiwUlus+xwThJk/0Cs+kf5o/zfk/8BBGWRveb1r/sAAAAASUVORK5CYII=",
    kitsune = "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",
    light = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAANr0lEQVR42u1bfWxV5R1+3nPOvb2F3msLtZW2XBjhqxQD9aOirokzysTIotlkijFRZwLGZQnaqlm2VWJm5kBZdImaKbpVq4ElohCcwLotRUML0jZ6Cy0Ng3JvR5vWy84t9H6cc3774+17es79OPe2tHUse5Mb6L2n97zP7/f8vp73FPj/+naWQWS+yDgHin7G/68pMIj+9w1Aeh3/N9FOiZ7HKH5kJVH0M/4e7ZqxfSjfCnhNAZO3I0YGtFOPY3PrPwAAf/D9lQwixhiDQQSJsWnfi/StGEBOgDQFbgpBPXKAv3dzJTR1PxgFuYGM+hnZi/RtxD7bw8AUDTTSQh8zHefKFmLp/Dy8d2oYWm8DMUUD6HczkgukmQROmgKJMbD7ADLOAcEOPPu1FxUL8gEAn2MW9PAAyDgHpmiQGJv2pDhjBpAY93qMDBhqE2m9DfTul43wlLgBAD3nYqCbK/Fkz0nEjm4mQ20iqyGma7EZoTxjiJMBV+RD0s8fQmPrp2gYnAtjYQW+v0pB8Owo5vefAd1cCQA4+PEZbC0Zxsal18Fd+RDgfZBJ05QYp90AtHcz2Po3QMY5JNrWUflHcbhrFgEArinhRejJM18CAD4sW2GGw2edGqQzQZxeXwNl8VbGpPnTYoDpL4N3F6SGw5kgjIUVOD+o4ZoSBZ9jFgBg2J2PwBjwu0pGcWvJJcizqhBn5Vd2CAj6IvIBIdiB8LEmPMPy8MnXso0N5wc1xNtO46WVETxy/cNAxepppf+MGCB5xciAm0LQehtIPXIAywOz4Clxw1hYAelMEB1XX8CcB/cirqxieUyyGfGK7/1JU2yGMIIv087GeXT1s0tp/ssraWfjPDLUJrPmEe2a9l5AmSnwTHfx5sc4B+rfRfqpx6FnuP5vRPgeY2BsgzkzXNll0AJe620gHPgzQp1xeGuL8eMuGZ2UBwD4wUodry/Jh1LxKOCbZ8Y/0S4wtuHKY4CI3QYiUKKDEm3r0P92r/l5675BdH5nIVaxGJ46/S/o+xM4VOnCTffsAAD41hyiGBmMMWnajMCm2/MkJ4DIB6R1vWgDL1bXvw2suEpCNBCFp8oDb22x7XPfmrUwlrzF8ph05fQBuYIHgBVXSejpjGLpKg/86+MA+qFHZWAwH6rPB3Q0QgIoRsa0lENlWsAb9TzmEx30zZ5nEGkZSnttT2cUAHD9TytQVDgG3Op9VYWKUvim0QjK1MfUbjB5u0h4aN03CP1EAnn56ctZMnjZw2uDnmSEopPvQp5VxQUT3TVlRphSA4hEJbL9wV+8lzN4Ady2SkaBwXz4VBVhlMEbfAeKbx4xn8Zo7xNTYgRlqsGPyVwU2taUEXxslOHaNXnO4NMYQe0BvHiR6wXSfBj0+n+HHmAQAc9vgEEEV2gHqUcO4KsjMUfw/vXx7ODTrEjPBWi9DRQjgwsml9koSVOS9LAbbCv4sHO8Hl9sC2UF77SSk6E1KQIAOhrhCu0g0SZfTrusXC5w7BmXuBJt63DoPQV5+ekBXrsmD+V36ibIiXrfmhRnh5qRV7aBJ9y9IzNrgOTkI5Je/9u90E8koOQjrfe9tcWQPf0TAz+Yn54JZw+AvK+RQcRwGVVBmnCsj+l74kRH6Hu5xH1OSc8KOg146zXhY01gFARTNDCjflKhoEwozseAMwqCQq9QLNQM+WgLQp1xRANRLPHy6/u0zNS3xnk6Q2SK/+Ql+0fgi46C+neZhynAdlADgF/VgaRtOTGCTYTusTFhU+t6EZGeC4i0DCEa4N1cgcVZ2iKP+f6pCMMt9eUZvZ/8nmiDHVfJKGSPDj0qQ42Wouje34IV1DJiFfbQ1BSQnHA0BMsFvFXFEaNsNBC1gRZrZJT/ax1sigr7bddoJSugVDwK/VIA8sl37V7PEbxY4QtlAADv0kIYbAHySqsB/yYWZ+UQipKTqsSyNTZCyxMDTS7AZ9+1Dt6KOCQ6C2WwK/Xi67aBlf0MAJBoqwbr684OPA14kz2L66ArQ7jwVRjSxaPwLi2E4rsbqFiNhPcBU1qjvZtB97xuM0RaA5BeZx5eukI7SP/iOYQOymnBJwMvvLYI9E0blMGu1P4+KoP8y+BavRNwV/N79b8KHK/PPfaTQiheug7u8tvtYXUpYJ45zl62Cu7Kh2yGcGSAAJ+s3iino2m9LoDPvem7nJLNO+DzDGTcvFayAq6adguCdiQ6HkvPlOSwsVxjxv/tWwA1zf18pdAvBUxWCEMkq8xKSrZnzASvHjmASGfcTGwATEMI8P6GX49jCTWjqLDfjEtr/GslK6DPqYHLv9m+UXc1zwdzAjbmWFkje3S4Vu8EDbXY2DJ72SoTrM0IYz/LKMbcm6oAdQnCx5p4SK4A7x3M6pYm4blOPEfhY00Z5/hoIIq5T99nej2TB8zPfKVgxbUm7R093bvJTIwi05N/mcmaRFv1eHitfhiyVgxN3W+yI3yhjHvbW5Wyn3DzDsxetgqsZi/LYxJIrxtnAMNu7hAKIaHuzwgewDh4dSBDv1qKeKgZ7oFPOeWXt+fcmMizqlLDxvKza/VOaH1vcLaMgWd93dDBWeHzDABnD0Dzn+XiatIe5aJSyGN+J2nbeCdIuJ/TmJWDzanJuEEz3rOAl88eQLx0HZSKR3miy2Wk7n8VWvAde+Jc/og9Z7iroSx+E66adujKEJTBLsgePeXF+roRDzVzJvpKMdx6mFeHxVtNpdmWA8RoyZgEQ21C+Z2N+MsLmtna+hUe81mXOgC3twrxBeA0HAsBrXeT6V1RApOBK4NdtqSkL38EyuI3cwqVrD3/xaNgc9aCWIXN4ba6QNI2HmfeBxhWP4xr1+QhNsrM9varIzG0v/QRhlsPj8d4utj3lcJdfjt0ZchkBDoageP13MNxe0howXc4jaNySjmk/ldTr58g+OHWwzyBC+/rdWYvYDOAKA95TIKyeCsrr98IudJlGkGwwdEI6oD5kmdxBkh01kxoymAXz+YZyqQVkHzyXeB4PRIdj0Hr3ZSTdiCMKHt0uL1V0C8FUKjvQ9HtW0CsAqTXmY5OOwyNn8TMByXaccdTbTj0Sg9iSfJW+0sfofpZ2POBr9SkssjIRYX95k3MuL4UMN+j/lf59R5OeREm+qWAaQTW1w15sAvwbwbc1aBv2oDFdSBL9rcaMXyhDEUrNwK+UqjNTZi9bC2Usg1pnz5jWY+zEu2k/fM1hLY1pYy7sVGGNc/fi7mVS+y1uHd7imeS67poh0VZS26RxRKtsmii2JwazozFdbZ7xiMBnuG1YtMZw62HcVX5KSgrfg7Jt5GlmweY4whsUXtEY/Tl74OIjTLTEGLWL6/fOF7C1AGEjzWZHWGmOBXdnZgA9RtrkXfjHluXqH1yK58TLHOAHpWhL1jLW2AL+6x9x3DrYRTq+yDf9UfA+yBjRn3aETnrOEyaYj7c5ArtoHDzDkRahsxDDWGEvHxC9bP32dgQjwTgHvjUec63DkElo5BXbgFb9CPQUAtvq4UOKBRiAORfxocdK+ikFhgdjbxRWvK2mfiYvH1yZ4NWydutdZohIWZ+USVsbNCKUygq1sXuTq4P9BU4SuGZPlOjpSi6YSPCx5rMMdjtrUoBL84UnQ5WczJA8lmf/qfNaQckIYTMffo+SBePpswF1vkgJ+EjB0HEGmLiXhM5UM1ZFGWKBkPlusDpJjWtJiBOeKWLR03apzvzyxgOYxTPRQ+EfyRFGPF5BiDf8hskyrdYPM8uTxMUXxIjA/qpxzOe8orlrS3myW8wH1DzoSeJGDZDJFHddp1/xJEl6ZogeeUWE7yYbC9fFTbabCc+mRQhIYqkeG8wP2exI5v4kS55iu8uKuxH+FgTXJEPCUDOD1s7GoD2bgaTt4NREFrwHURahjKCF8qQLWtnobPs0SH7R+zUdwqLDCwQRvB5BhA/8T5iZIDJ23OSyRWnxEcADHod2qmfkJMeKFRhLctxVyaPyh4desnopE+LrL9zsbsTRZUfEiyih1MSzMgAtu8J/oAzBaGHBxzBW+PfibJOoZA8B0x0CeP5PAPQzx8CUZDvf/fuSSbBdW9xFoReIfloCzxVHpuHrSVQyGNp6Z9shLFDjZxXjqUyeYiia+4gAAw/bJt4DjCIwBQNCRDioWaEOlMPO7VFHmiLPBgZ5fR39H6yt/oKckqME02e1pwQP/E+f45A3u74N0hpGSAyqDt2EN90dzretCCfGyOr9zOwwTEBTrBREiyQPTrU7k64K1s4C57fMMEQ+IT3zBQfJp+qIuIkYi7y4LLWZLvBLMtWERw6wvRJ8F5OGVZQy+gGf9abTYT+U7aSp0PLy1oR3LGDZlKf1NkgIh+Qfv4Q0NGI0EE5fec3UfpPsQEc123vQfJtZJQBrGMrLDEGEDEqqAVdcwf5V3ZwGfpYn5kYIy1D8K1yTxku1efLTu8xg5veThNGqs/HZwMzVhVA0SZ3OmyrDhQEjbRQ/MT7uNjdaW4ml41nAjKZLtAEGi3N/P2WqXDSeoD5LJC+EWzMggYREiC4KcQffb8UgB7m4qftd9mC1ExdxDcspCtdGUo5DLGjmJe66fzKsS8rdty/eF7AqRuc0EM11kdkkt8XBhGHK07LleNtp+JJ0GytMJvslzKjHpBqALZhWv/ogDQFeEEDfqkAnz7O/whr/3gn+feCUtx2WxoG7Qbo/vuzGvE/A2BWMLUasdAAAAAASUVORK5CYII=",
    lightning = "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",
    love = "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",
}

-- Hub logo (128px PNG, base64)
local LOGO_PNG = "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"

--------------------------------------------------------------------------------
-- SECTION 3: UTILITIES
--------------------------------------------------------------------------------
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local VIM = game:GetService("VirtualInputManager")
local GuiService = game:GetService("GuiService")
local TeleportService = game:GetService("TeleportService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local player = Players.LocalPlayer

if not game:IsLoaded() then game.Loaded:Wait() end

local parentGui = (gethui and gethui()) or game:GetService("CoreGui")

-- Only one copy runs at a time: if the script is executed again (autoexecute + reload link, or a
-- second manual run), the old copy is shut down first so there are no double windows or labels.
local env = (getgenv and getgenv()) or _G
if env.NextHubUnload then pcall(env.NextHubUnload, true) end -- true: a hop in progress carries on

local function log(...)
    if CONFIG.DEBUG then print("[NextHub]", ...) end
end

-- lowercase, no spaces or punctuation: "T-Rex Fruit" -> "trexfruit"
local function norm(s)
    return (tostring(s):lower():gsub("[%s%p]", ""))
end

-- "Dragon Fruit" -> "dragon"
local function stripFruit(n)
    n = norm(n)
    n = n:gsub("fruit$", "")
    return n
end

local function canonName(name)
    return ALIASES[stripFruit(name)] or name
end

local function isKnownKey(k)
    return FRUIT_PICS[k] ~= nil or RARITY[k] ~= nil or KNOWN_EXTRA[k] ~= nil or ALIASES[k] ~= nil
end

-- Dropped fruits are named like "Portal-Portal" (name, dash, same name)
local function pairName(name)
    local n = #name
    if n % 2 == 1 then
        local h = (n - 1) / 2
        if name:sub(h + 1, h + 1) == "-" and name:sub(1, h) == name:sub(h + 2) then
            return name:sub(1, h)
        end
    end
end

-- The fruit's name if `name` is one (or looks like "Name-Name" / "Name Fruit"), otherwise nil
local function nameIdentity(name)
    local p = pairName(name)
    if p then return p end
    if isKnownKey(stripFruit(name)) then
        return (name:gsub("%s*[Ff]ruit$", ""))
    end
end

-- Mythical / Legendary / Other / Unknown
local function tierOf(name, unknown)
    if unknown then return "Unknown" end
    return RARITY[stripFruit(canonName(name))] or "Other"
end

local function getHRP()
    local c = player.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function formatDistance(d)
    if CONFIG.DISTANCE_UNIT == "meters" then
        return math.floor(d * CONFIG.STUD_TO_METER + 0.5) .. " m"
    end
    return math.floor(d + 0.5) .. " studs"
end

-- Connection manager: every RBXScriptConnection is stored in a named group, so a toggle or
-- the Close button can disconnect a whole group at once (no leaks).
local Conns = { groups = {} }
local running = true -- false once the script is unloaded; declared before all async workers

function Conns.add(group, conn)
    -- A worker can finish after unload (for example, after a WaitForChild timeout).
    -- Never allow it to register a fresh live connection once the script is stopping.
    if not running then
        if conn then pcall(function() conn:Disconnect() end) end
        return conn
    end
    local g = Conns.groups[group]
    if not g then
        g = {}
        Conns.groups[group] = g
    end
    g[#g + 1] = conn
    return conn
end

function Conns.clear(group)
    local g = Conns.groups[group]
    Conns.groups[group] = nil
    if g then
        for _, c in ipairs(g) do pcall(function() c:Disconnect() end) end
    end
end

function Conns.clearAll()
    local names = {}
    for name in pairs(Conns.groups) do names[#names + 1] = name end
    for _, name in ipairs(names) do Conns.clear(name) end
end

-- One tween helper for the whole script: Quart (or Quint) easing, about 0.2-0.3s
local function tween(inst, props, time, style)
    -- UI callbacks can race with tab destruction on mobile executors. A failed tween
    -- must not abort the callback that owns the UI state.
    if not inst or not props then return nil end
    local ok, t = pcall(function()
        return TweenService:Create(inst,
            TweenInfo.new(time or CONFIG.ANIM.TIME, style or Enum.EasingStyle.Quart, Enum.EasingDirection.Out), props)
    end)
    if not ok or not t then return nil end
    pcall(function() t:Play() end)
    return t
end

-- Saved settings: toggles and numbers are written to a small file and read back on the next run,
-- so a server hop (or a re-execute) keeps everything as you left it.
local HttpService = game:GetService("HttpService")
local Settings = {}
local canSaveFile = (writefile ~= nil) and (readfile ~= nil) and (isfile ~= nil)

local function settingsPath()
    return CONFIG.FOLDER .. "/settings.json"
end

-- Everything that gets saved, in one place. To save another setting, add it here and in applySettings.
local function snapshot()
    return {
        ESP_ENABLED = CONFIG.ESP_ENABLED,
        SHOW_PICTURE = CONFIG.SHOW_PICTURE,
        SHOW_ISLAND = CONFIG.SHOW_ISLAND,
        SHOW_DISTANCE = CONFIG.SHOW_DISTANCE,
        ISLAND_ESP_ENABLED = CONFIG.ISLAND_ESP_ENABLED,
        ISLAND_ESP_MAX_DISTANCE = CONFIG.ISLAND_ESP_MAX_DISTANCE,
        AUTO_COLLECT = CONFIG.AUTO_COLLECT,
        AUTO_ONLY_GOOD = CONFIG.AUTO_ONLY_GOOD,
        AUTO_RESPECT_FILTER = CONFIG.AUTO_RESPECT_FILTER,
        TWEEN_SPEED = CONFIG.TWEEN_SPEED,
        WARP_MIN_DISTANCE = CONFIG.WARP_MIN_DISTANCE,
        DISTANCE_UNIT = CONFIG.DISTANCE_UNIT,
        MAX_RENDER_DISTANCE = CONFIG.MAX_RENDER_DISTANCE,
        NAME_SIZE = CONFIG.TEXT.NAME_SIZE,
        INFO_SIZE = CONFIG.TEXT.INFO_SIZE,
        DEBUG = CONFIG.DEBUG,
        DUMP_UNKNOWN = CONFIG.DUMP_UNKNOWN,
        RELOAD_ON_TELEPORT = CONFIG.RELOAD_ON_TELEPORT,
        RELOAD_URL = CONFIG.RELOAD_URL,
        JOIN_MODE = CONFIG.JOIN_MODE,
        JOIN_MIN_HOURS = CONFIG.JOIN_MIN_HOURS,
        JOIN_GOOD_ONLY = CONFIG.JOIN_GOOD_ONLY,
        JOIN_MAX_PLAYERS = CONFIG.JOIN_MAX_PLAYERS,
        JOIN_MAX_REPORT_AGE = CONFIG.JOIN_MAX_REPORT_AGE,
        JOIN_TARGET_FRUIT = CONFIG.JOIN_TARGET_FRUIT,
        JOIN_HOP_DELAY = CONFIG.JOIN_HOP_DELAY,
        JOIN_MAX_HOPS = CONFIG.JOIN_MAX_HOPS,
        JOIN_SEA = CONFIG.JOIN_SEA,
        JOIN_USE_BROWSER = CONFIG.JOIN_USE_BROWSER,
        JOIN_KEEP_HOPPING = CONFIG.JOIN_KEEP_HOPPING,
        JOIN_PENDING = CONFIG.JOIN_PENDING,
        SEA_LEARNED = CONFIG.SEA_LEARNED,
        JOIN_JOBID_BLOCKED = CONFIG.JOIN_JOBID_BLOCKED,
        JOIN_HOPS = CONFIG.JOIN_HOPS,
        JOIN_VISITED = CONFIG.JOIN_VISITED,
        API_URL = CONFIG.API_URL,
        API_KEY = CONFIG.API_KEY,
        API_WRITE_KEY = CONFIG.API_WRITE_KEY,
        JOIN_USE_API = CONFIG.JOIN_USE_API,
        JOIN_API_FALLBACK = CONFIG.JOIN_API_FALLBACK,
        JOIN_FROM_API = CONFIG.JOIN_FROM_API,
        SCAN_AGE_HOURS = CONFIG.SCAN_AGE_HOURS,
        SCAN_REPORTED = CONFIG.SCAN_REPORTED,
        TIERS = {
            Mythical = CONFIG.SHOW_TIERS.Mythical ~= false,
            Legendary = CONFIG.SHOW_TIERS.Legendary ~= false,
            Other = CONFIG.SHOW_TIERS.Other ~= false,
            Unknown = CONFIG.SHOW_TIERS.Unknown ~= false,
        },
    }
end

-- Reads a saved table back into CONFIG. Every value is checked first, so a damaged file can't break anything.
local function applySettings(t)
    if type(t) ~= "table" then return end
    local function bool(key, set) if type(t[key]) == "boolean" then set(t[key]) end end
    local function num(key, min, max, set)
        if type(t[key]) == "number" then set(math.clamp(t[key], min, max)) end
    end
    bool("ESP_ENABLED", function(v) CONFIG.ESP_ENABLED = v end)
    bool("SHOW_PICTURE", function(v) CONFIG.SHOW_PICTURE = v end)
    bool("SHOW_ISLAND", function(v) CONFIG.SHOW_ISLAND = v end)
    bool("SHOW_DISTANCE", function(v) CONFIG.SHOW_DISTANCE = v end)
    bool("ISLAND_ESP_ENABLED", function(v) CONFIG.ISLAND_ESP_ENABLED = v end)
    num("ISLAND_ESP_MAX_DISTANCE", 1000, 30000, function(v) CONFIG.ISLAND_ESP_MAX_DISTANCE = v end)
    bool("AUTO_COLLECT", function(v) CONFIG.AUTO_COLLECT = v end)
    bool("AUTO_ONLY_GOOD", function(v) CONFIG.AUTO_ONLY_GOOD = v end)
    bool("AUTO_RESPECT_FILTER", function(v) CONFIG.AUTO_RESPECT_FILTER = v end)
    bool("DEBUG", function(v) CONFIG.DEBUG = v end)
    bool("DUMP_UNKNOWN", function(v) CONFIG.DUMP_UNKNOWN = v end)
    bool("RELOAD_ON_TELEPORT", function(v) CONFIG.RELOAD_ON_TELEPORT = v end)
    num("TWEEN_SPEED", 100, 500, function(v) CONFIG.TWEEN_SPEED = v end)
    num("WARP_MIN_DISTANCE", 0, 3000, function(v) CONFIG.WARP_MIN_DISTANCE = v end)
    num("MAX_RENDER_DISTANCE", 500, 20000, function(v) CONFIG.MAX_RENDER_DISTANCE = v end)
    num("NAME_SIZE", 10, 28, function(v) CONFIG.TEXT.NAME_SIZE = v end)
    num("INFO_SIZE", 9, 24, function(v) CONFIG.TEXT.INFO_SIZE = v end)
    if t.DISTANCE_UNIT == "studs" or t.DISTANCE_UNIT == "meters" then CONFIG.DISTANCE_UNIT = t.DISTANCE_UNIT end
    if type(t.RELOAD_URL) == "string" and #t.RELOAD_URL < 400 then CONFIG.RELOAD_URL = t.RELOAD_URL end
    bool("JOIN_GOOD_ONLY", function(v) CONFIG.JOIN_GOOD_ONLY = v end)
    bool("JOIN_USE_API", function(v) CONFIG.JOIN_USE_API = v end)
    bool("JOIN_USE_BROWSER", function(v) CONFIG.JOIN_USE_BROWSER = v end)
    bool("JOIN_KEEP_HOPPING", function(v) CONFIG.JOIN_KEEP_HOPPING = v end)
    if type(t.JOIN_PENDING) == "string" and #t.JOIN_PENDING <= 40 and t.JOIN_PENDING:match("^[%x%-]*$") then
        CONFIG.JOIN_PENDING = t.JOIN_PENDING
    end
    bool("JOIN_API_FALLBACK", function(v) CONFIG.JOIN_API_FALLBACK = v end)
    bool("JOIN_FROM_API", function(v) CONFIG.JOIN_FROM_API = v end)
    num("SCAN_AGE_HOURS", 1, 24, function(v) CONFIG.SCAN_AGE_HOURS = v end)
    num("SCAN_REPORTED", 0, 10000000, function(v) CONFIG.SCAN_REPORTED = math.floor(v) end)
    for _, key in ipairs({ "API_URL", "API_KEY", "API_WRITE_KEY" }) do
        if type(t[key]) == "string" and #t[key] < 300 then CONFIG[key] = t[key] end
    end
    num("JOIN_MIN_HOURS", 1, 24, function(v) CONFIG.JOIN_MIN_HOURS = v end)
    num("JOIN_MAX_PLAYERS", 0, 30, function(v) CONFIG.JOIN_MAX_PLAYERS = math.floor(v) end)
    num("JOIN_MAX_REPORT_AGE", 0, 600, function(v) CONFIG.JOIN_MAX_REPORT_AGE = math.floor(v) end)
    if type(t.JOIN_TARGET_FRUIT) == "string" and #t.JOIN_TARGET_FRUIT <= 30 then CONFIG.JOIN_TARGET_FRUIT = t.JOIN_TARGET_FRUIT end
    num("JOIN_HOP_DELAY", 1, 10, function(v) CONFIG.JOIN_HOP_DELAY = v end)
    num("JOIN_MAX_HOPS", 10, 500, function(v) CONFIG.JOIN_MAX_HOPS = math.floor(v) end)
    num("JOIN_HOPS", 0, 100000, function(v) CONFIG.JOIN_HOPS = math.floor(v) end)
    num("JOIN_SEA", 0, 3, function(v) CONFIG.JOIN_SEA = math.floor(v) end)
    if type(t.JOIN_JOBID_BLOCKED) == "table" then
        local blocked = {}
        for key, v in pairs(t.JOIN_JOBID_BLOCKED) do
            if type(key) == "string" and #key < 24 and v == true then blocked[key] = true end
        end
        CONFIG.JOIN_JOBID_BLOCKED = blocked
    end
    if type(t.SEA_LEARNED) == "table" then
        local learned = {}
        for _, sea in ipairs({ "1", "2", "3" }) do
            local id = t.SEA_LEARNED[sea]
            if type(id) == "number" and id > 0 then learned[sea] = id end
        end
        CONFIG.SEA_LEARNED = learned
    end
    if t.JOIN_MODE == "off" or t.JOIN_MODE == "age" or t.JOIN_MODE == "fruit" or t.JOIN_MODE == "scan" or t.JOIN_MODE == "best" then CONFIG.JOIN_MODE = t.JOIN_MODE end
    if type(t.JOIN_VISITED) == "table" then
        local list = {}
        for _, id in ipairs(t.JOIN_VISITED) do
            if type(id) == "string" and #id < 64 and #list < 100 then list[#list + 1] = id end
        end
        while #list > CONFIG.JOIN_VISITED_MAX do table.remove(list, 1) end -- keep only the most recent
        CONFIG.JOIN_VISITED = list
    end
    if type(t.TIERS) == "table" then
        for tier in pairs(CONFIG.SHOW_TIERS) do
            if type(t.TIERS[tier]) == "boolean" then CONFIG.SHOW_TIERS[tier] = t.TIERS[tier] end
        end
    end
end

function Settings.load()
    if not CONFIG.SAVE_SETTINGS or not canSaveFile then return end
    local ok, data = pcall(function()
        if isfile(settingsPath()) then return HttpService:JSONDecode(readfile(settingsPath())) end
    end)
    if ok and data then
        applySettings(data)
        log("Saved settings loaded.")
    end
end

-- write the file right now
function Settings.flush()
    if not CONFIG.SAVE_SETTINGS or not canSaveFile then return end
    pcall(function()
        if makefolder and isfolder and not isfolder(CONFIG.FOLDER) then makefolder(CONFIG.FOLDER) end
        writefile(settingsPath(), HttpService:JSONEncode(snapshot()))
    end)
end

-- called after every change; waits half a second so quick taps (like + + +) become one write
local saveQueued = false
function Settings.save()
    if not CONFIG.SAVE_SETTINGS or not canSaveFile or saveQueued then return end
    saveQueued = true
    task.delay(0.5, function()
        saveQueued = false
        Settings.flush()
    end)
end

function Settings.reset()
    pcall(function()
        if delfile and isfile(settingsPath()) then delfile(settingsPath()) end
    end)
end

-- Re-run this script after a server hop. Queued once per session; the next server queues it again.
local reloadQueued = false
local function queueReload()
    if reloadQueued or not CONFIG.RELOAD_ON_TELEPORT or CONFIG.RELOAD_URL == "" then return end
    local q = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
    if not q then return end
    -- the recent JobIds travel with the script too, so the anti-loop memory survives even if the save file can't
    local ids = {}
    for _, id in ipairs(CONFIG.JOIN_VISITED) do
        if type(id) == "string" and id:match("^[%x%-]+$") then ids[#ids + 1] = ("%q"):format(id) end
    end
    local code = ("local e = (getgenv and getgenv()) or _G; e.NEXTHUB_VISITED = {%s}; loadstring(game:HttpGet(%q))()")
        :format(table.concat(ids, ","), CONFIG.RELOAD_URL)
    local ok = pcall(q, code)
    if ok then
        reloadQueued = true
        log("Will reload after the next server hop.")
    end
end

Settings.load() -- applied now, before anything below reads CONFIG

--------------------------------------------------------------------------------
-- SECTION 4: ASSETS  (everything here loads in the background; nothing blocks the UI)
--------------------------------------------------------------------------------
local canWriteFiles = (writefile ~= nil) and (isfile ~= nil) and (getcustomasset ~= nil)
if not canWriteFiles then
    warn("[NextHub] Your executor can't load local pictures, so labels will show text only.")
end

-- base64 decoder: the executor's built-in one when it works, else a Lua one that
-- yields now and then so a big picture never freezes a frame.
local decode
do
    local B = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local lookup = {}
    for i = 1, #B do lookup[B:byte(i)] = i - 1 end
    local function luaDecode(s)
        s = s:gsub("[^%w%+/]", "")
        local out, n = {}, 0
        for i = 1, #s, 4 do
            local a, b, c, d = s:byte(i, i + 3)
            local v = (lookup[a] or 0) * 262144 + (lookup[b] or 0) * 4096
                + (lookup[c] or 0) * 64 + (lookup[d] or 0)
            n = n + 1
            local chunk = string.char(math.floor(v / 65536) % 256)
            if c then chunk = chunk .. string.char(math.floor(v / 256) % 256) end
            if d then chunk = chunk .. string.char(v % 256) end
            out[n] = chunk
            if n % 3000 == 0 then task.wait() end -- micro-yield: keeps the frame rate smooth
        end
        return table.concat(out)
    end
    decode = luaDecode
    local native
    pcall(function()
        native = (crypt and (crypt.base64decode or (crypt.base64 and crypt.base64.decode)))
            or base64decode or base64_decode
            or (syn and syn.crypt and syn.crypt.base64 and syn.crypt.base64.decode)
    end)
    if native then
        local ok, res = pcall(native, "TWE=")
        if ok and res == "Ma" then decode = native end
    end
end

-- Writes a picture file (once) and turns it into an asset id, on its own thread.
local function loadAsset(path, data, done)
    task.spawn(function()
        local id
        pcall(function()
            if makefolder and isfolder and not isfolder(CONFIG.FOLDER) then makefolder(CONFIG.FOLDER) end
            if not isfile(path) then writefile(path, decode(data)) end
            id = getcustomasset(path)
        end)
        done(id)
    end)
end

local picCache = {}    -- fruit key -> asset id, or false if it couldn't be loaded
local picWaiting = {}  -- fruit key -> callbacks waiting for it to finish loading

-- Returns the picture id if it is ready. Otherwise it starts loading in the background,
-- returns nil, and calls onReady(id) when the picture arrives.
local function requestPic(key, onReady)
    if not canWriteFiles or not CONFIG.SHOW_PICTURE then return nil end
    local cached = picCache[key]
    if cached ~= nil then return cached or nil end
    local data = FRUIT_PICS[key]
    if not data then
        picCache[key] = false
        return nil
    end
    local waiting = picWaiting[key]
    if waiting then
        if onReady then waiting[#waiting + 1] = onReady end
        return nil
    end
    picWaiting[key] = { onReady }
    local path = CONFIG.FOLDER .. "/fruit_v" .. CONFIG.PIC_VERSION .. "_" .. key .. ".png"
    loadAsset(path, data, function(id)
        picCache[key] = id or false
        local list = picWaiting[key]
        picWaiting[key] = nil
        if list then
            for _, cb in ipairs(list) do pcall(cb, id) end
        end
    end)
    return nil
end

local function picForName(name, onReady)
    local key = stripFruit(canonName(name))
    if not FRUIT_PICS[key] then return nil end
    return requestPic(key, onReady)
end

-- The hub logo: loads in the background, then done(id) is called
local function loadLogo(done)
    if not canWriteFiles or not CONFIG.HUB.LOGO then return end
    loadAsset(CONFIG.FOLDER .. "/logo_v" .. CONFIG.HUB.LOGO_VERSION .. ".png", LOGO_PNG, done)
end

--------------------------------------------------------------------------------
-- SECTION 5: ISLANDS  (cached once in the background, then kept current by events)
--------------------------------------------------------------------------------
local Islands = {}       -- island instance -> { name, pos }
local islandNames = {}   -- normalized names already cached (stops duplicates)
local IslandMarkers = {} -- island instance -> { billboard, label, adornee }
local refreshIslandESP -- assigned after nearestIsland helpers are available
local startIslandESP -- forward declaration: startIslands may invoke it after caching

local function isWantedIsland(n)
    for _, w in ipairs(ISLAND_WORDS) do
        if n:find(w, 1, true) then return true end
    end
    return false
end

local function isNoiseIsland(n)
    return n == "sea" or n:find("seaoftreats", 1, true) ~= nil or n:find("trial", 1, true) ~= nil
        or n:find("dimension", 1, true) ~= nil or n:find("arena", 1, true) ~= nil
end

-- Middle of an island model: the median of its parts' positions (ignores stray far-away parts)
local function modelCenter(m)
    local xs, ys, zs = {}, {}, {}
    local n = 0
    for _, d in ipairs(m:GetDescendants()) do
        if not running then return nil end
        n = n + 1
        if n % 800 == 0 then
            task.wait() -- micro-yield on big models
            if not running then return nil end
        end
        if d:IsA("BasePart") and #xs < 3000 then
            local pp = d.Position
            xs[#xs + 1], ys[#ys + 1], zs[#zs + 1] = pp.X, pp.Y, pp.Z
        end
    end
    if #xs == 0 then return nil end
    table.sort(xs) table.sort(ys) table.sort(zs)
    local mid = math.ceil(#xs / 2)
    return Vector3.new(xs[mid], ys[mid], zs[mid])
end

-- an island marker in workspace._WorldOrigin.Locations
local function addLocationPart(part)
    if not part:IsA("BasePart") then return end
    local n = norm(part.Name)
    if isWantedIsland(n) or not isNoiseIsland(n) then
        Islands[part] = { name = part.Name, pos = part.Position }
        islandNames[n] = true
        if refreshIslandESP then refreshIslandESP() end
    end
end

-- an island that only exists as a model in workspace.Map (Cake Land, Chocolate, Ice Cream, Peanut)
local function addMapModel(m)
    if not running or not m:IsA("Model") then return end
    local key = norm(m.Name)
    if not isWantedIsland(key) then return end
    for k in pairs(islandNames) do
        if k:find(key, 1, true) or key:find(k, 1, true) then return end
    end
    islandNames[key] = true -- reserve now so it isn't added twice while the centre is computed
    task.spawn(function()
        if not running then islandNames[key] = nil return end
        local pos = modelCenter(m)
        if running and pos and m.Parent then
            Islands[m] = { name = ISLAND_DISPLAY[key] or m.Name, pos = pos }
            if refreshIslandESP then refreshIslandESP() end
        else
            islandNames[key] = nil
        end
    end)
end

local function dropIsland(inst)
    local marker = IslandMarkers[inst]
    IslandMarkers[inst] = nil
    if marker and marker.billboard then pcall(function() marker.billboard:Destroy() end) end
    if Islands[inst] then
        Islands[inst] = nil
        islandNames[norm(inst.Name)] = nil
    end
end

local function startIslands()
    if not running then return end
    task.spawn(function()
        local origin = workspace:FindFirstChild("_WorldOrigin") or workspace:WaitForChild("_WorldOrigin", 10)
        if not running then return end
        local locs = origin and (origin:FindFirstChild("Locations") or origin:WaitForChild("Locations", 10))
        if not running then return end
        if locs then
            for i, part in ipairs(locs:GetChildren()) do
                if not running then return end
                addLocationPart(part)
                if i % 25 == 0 then task.wait() end
            end
            if not running then return end
            Conns.add("islands", locs.ChildAdded:Connect(addLocationPart))
            Conns.add("islands", locs.ChildRemoved:Connect(dropIsland))
        end
        if not running then return end
        local map = workspace:FindFirstChild("Map") or workspace:WaitForChild("Map", 10)
        if not running then return end
        if map then
            for _, m in ipairs(map:GetChildren()) do
                if not running then return end
                addMapModel(m)
            end
            if not running then return end
            Conns.add("islands", map.ChildAdded:Connect(addMapModel))
            Conns.add("islands", map.ChildRemoved:Connect(dropIsland))
        end
        if not running then return end
        local count = 0
        for _ in pairs(Islands) do count = count + 1 end
        if CONFIG.ISLAND_ESP_ENABLED then startIslandESP() end
        log("Islands cached:", count)
    end)
end

local function nearestIsland(pos)
    local best, bestD = "Unknown", math.huge
    for _, i in pairs(Islands) do
        local d = (i.pos - pos).Magnitude
        if d < bestD then best, bestD = i.name, d end
    end
    return best
end

-- Independent Island ESP: one compact monochrome marker per cached island.
-- Location markers use their own BasePart; map-model islands use the BasePart nearest the cached centre.
local function islandAdornee(inst, data)
    if inst and inst:IsA("BasePart") then return inst end
    if not (inst and inst:IsA("Model")) then return nil end
    local best, bestD
    local ok, descendants = pcall(function() return inst:GetDescendants() end)
    if not ok or type(descendants) ~= "table" then return nil end
    for _, d in ipairs(descendants) do
        if d:IsA("BasePart") then
            local distance = (d.Position - data.pos).Magnitude
            if not bestD or distance < bestD then best, bestD = d, distance end
        end
    end
    return best
end

local function removeIslandMarker(inst)
    local marker = IslandMarkers[inst]
    IslandMarkers[inst] = nil
    if marker and marker.billboard then pcall(function() marker.billboard:Destroy() end) end
end

local function createIslandMarker(inst, data)
    local adornee = islandAdornee(inst, data)
    if not adornee then return nil end
    local bb = Instance.new("BillboardGui")
    bb.Name = "NextHubIslandESP"
    bb.Adornee = adornee
    bb.AlwaysOnTop = true
    bb.LightInfluence = 0
    bb.Size = UDim2.fromOffset(190, 48)
    bb.StudsOffset = Vector3.new(0, 42, 0)
    bb.MaxDistance = math.huge
    bb.Enabled = false
    bb.Parent = parentGui

    local card = Instance.new("Frame")
    card.Name = "Marker"
    card.Size = UDim2.fromScale(1, 1)
    card.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
    card.BackgroundTransparency = 0.12
    card.BorderSizePixel = 0
    card.Parent = bb
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 9)
    corner.Parent = card
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(205, 208, 216)
    stroke.Transparency = 0.28
    stroke.Thickness = 1
    stroke.Parent = card

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Name = "IslandName"
    nameLabel.BackgroundTransparency = 1
    nameLabel.Position = UDim2.fromOffset(8, 4)
    nameLabel.Size = UDim2.new(1, -16, 0, 21)
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.Text = tostring(data.name)
    nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    nameLabel.TextSize = 14
    nameLabel.TextStrokeTransparency = 0.8
    nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
    nameLabel.Parent = card

    local distanceLabel = Instance.new("TextLabel")
    distanceLabel.Name = "Distance"
    distanceLabel.BackgroundTransparency = 1
    distanceLabel.Position = UDim2.fromOffset(8, 25)
    distanceLabel.Size = UDim2.new(1, -16, 0, 17)
    distanceLabel.Font = Enum.Font.GothamMedium
    distanceLabel.Text = "-- studs"
    distanceLabel.TextColor3 = Color3.fromRGB(190, 193, 201)
    distanceLabel.TextSize = 11
    distanceLabel.Parent = card

    return { billboard = bb, label = distanceLabel, adornee = adornee, name = nameLabel }
end

local function updateIslandMarkers()
    local hrp = getHRP()
    if not CONFIG.ISLAND_ESP_ENABLED or not hrp then
        for inst in pairs(IslandMarkers) do
            local marker = IslandMarkers[inst]
            if marker and marker.billboard then marker.billboard.Enabled = false end
        end
        return
    end

    for inst, data in pairs(Islands) do
        local marker = IslandMarkers[inst]
        if marker and (not marker.adornee or not marker.adornee.Parent) then
            removeIslandMarker(inst)
            marker = nil
        end
        if not marker then
            marker = createIslandMarker(inst, data)
            if marker then IslandMarkers[inst] = marker end
        end
        if marker and marker.billboard and marker.adornee and marker.adornee.Parent then
            local distance = (data.pos - hrp.Position).Magnitude
            local visible = distance <= CONFIG.ISLAND_ESP_MAX_DISTANCE
            marker.billboard.Enabled = visible and (CONFIG.ISLAND_SHOW_NAME or CONFIG.ISLAND_SHOW_DISTANCE)
            marker.name.Visible = CONFIG.ISLAND_SHOW_NAME
            marker.label.Visible = CONFIG.ISLAND_SHOW_DISTANCE
            if visible then
                marker.name.Text = data.name
                marker.label.Text = formatDistance(distance)
            end
        end
    end
end

refreshIslandESP = updateIslandMarkers

startIslandESP = function()
    Conns.clear("islandesp")
    if not CONFIG.ISLAND_ESP_ENABLED or not running then
        updateIslandMarkers()
        return
    end
    updateIslandMarkers()
    local elapsed = 0
    Conns.add("islandesp", RunService.Heartbeat:Connect(function(dt)
        if not running or not CONFIG.ISLAND_ESP_ENABLED then return end
        elapsed = elapsed + dt
        if elapsed < 0.25 then return end
        elapsed = 0
        local ok, err = pcall(updateIslandMarkers)
        if not ok then warn("[NextHub] Island ESP update failed: " .. tostring(err)) end
    end))
end


--------------------------------------------------------------------------------
-- SECTION 5B: BERRY ESP (MeshId based, independent from Fruit ESP)
--------------------------------------------------------------------------------
-- Berry icon assets supplied by the user. Embedded so this remains a single-file build.
local BerryIconFiles = {
    Green_Toad_Berry = [=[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]=],
    Orange_Berry = [=[iVBORw0KGgoAAAANSUhEUgAAAG4AAABuCAYAAADGWyb7AABQIElEQVR42uX9ebBl13XeCf72cIY7vjnfy5czkBgJgAAIkOAgkZJFiSJFDZZsV5SnmtqOqo4qR9U/FT1GV3dHtKMmtyWX7WpXWSG72u0uO0RZs0yRos15AggQc2YikeObxzudYe+9+o993suXABKgOEi0+zI2E+++zHvPOWvvtdf61re+rfihfmnuffhhIKAJpGFMhx1smCDeQxBlvVd3nbs3hKTFK5dem/Oijhuj+kbqWrtizfhwszedubXtUs8vzodQTtB5j4HqMJI2u3sTggpoqviVkgKaoF3zs779iuT2K7x08bXb35A/mSdjf6jtpgIah8KReUciFZoaxCMiGhE5f+994eUXX/lQEP4dY/SHQh3OKUWfgK8910zO10fD8lenZ3q/t7u7q1Xw0km7kmaG2geUBDSA0oeTBTQ6aFDhLQ2hmvdE/Sk+Gn7IXw8/dDdpqGi7AkuBZ4AHg8eroI45J/+1Ef586mm1LEy3YbqLF4fe3EetTkBynNL67+0Own+5fGpxsrUzUN3pOZGkzer2BI9tjKBBbPNgAhDe2g80hgsKLl68+KfyXOwPt6MEI44kVKShwlDh49te4CkV5FdzuD/xhHtOar8822V5tq87qTG9fl/S3kz41qXr4fNPv6Y2i/CfTk0lU6ura//+4vHjARy1m2CkQpQmiEVUXG1KQBNQohEV7nx98qf3bMwPu+GOz02hxYFyBHFGWxu88z8mwm+qklNn+oTHzmXqnqW+nk3RTHbV/s42W+vryo+31S/++Hu1DUP17KuDUGt5zGoG3Xb25eH+js7TTCZFEQ2HaeaxoBBsEDSBoDRBKeQOY3t768jVqj+xTc7+sLtKTcBIQMRpj3hX+Xfh+Cc2MHPXIv6JMzOmJRNstU9dOxIDHQsuQFs7bL2PLnbVVAu96QSl+d8Xg71PTXW7r+3sb2uDDgaNJ8U3q0tL/E4NIA65g8sMaPQdHer/37vK6CJtCMH5kGkr/6MIS3fP4R8/3TfTpsKNC2oBayAIuBqm2vDexx/j5taIV6+OmZtG1QN84ZitCvcf5m31f/DBaa1DMIAib74x7m+GgBGHDQUo95bX51V65yBB/WCjTP3DazJNABQOFSpD8Kjg/2I9CR+cbSPvOtM3XVXhJiN0AKvAKAUeMg2PPXwfWZ7wzLdfpqqhl0IvAeUBxU/sj/b7UzPTDoXSVBg1xjLGMiRhTCLF4chkrPIwVO0wVHkYqkzGzd8ZkzT7jf4TXnd/6ivuyfc89oZ8SRPQiNIYxmRhDRnui23lyKj+d9sezi92pGO1qicFqWrsHMDVQq8DTzz2LqZ7bS5ceJW1jSFKQSdJyU2l8xSc49219w+E4L6qFHphbtp7ZdFaUxee4ea+SsUoLWgvXhJLONZvidWKG5tDJYkYkxiZ6XfDQ0Ct2hSqi1cpWiCo0ESp4c153htf8m+JqwzNDR+4rMHerppp2VDV1ZTSLGcG5notfDkkVOAUJEYx1e8yO9Pl/JnTXH39Mt/aXCfrTNHKE/SkRoJgNUqD04YssfZdWdb6quztixbY31nXAAtzC6G30JM0JGJMEpwEgitQYZRWda27U1lp0ravCBgFhoogFq0C/jaPEf7tXXG6SWZFgdeBoGJgoAAjkARHogzleKw6/d7esKxGRsPO3h6nT82QTbVJu1OINvi6ZH1Y8MJnvsruVtxi7r8vozfTwezdpAoBY0FrwIMP4SHnHNZY9neGZmZ63kMg1MJgb/dkYtIPlEX9hPfcbZQsKu+6otHeMKlH++tG+X88NT31v77zJPy3ODgxAZQKjZN0GAkkIWBDRd7uyP7e2BiUF80/c4EnLlyvydQ2x6Y7TLY32d8fMNiDqoDZaciyuOet7g45ceIESkEIgtEao4MSB0URTqrBQPvSyezCXNhc3zyRGP3TKoQ/J4736eCmVA0ZkCUQPBgLY3HBaKXrwP2j/cG/Ar32J5oH/LAYTosmCYE0OLJQYaUgCVUDdQW8r9RUkkuStPRWvfd3guIjHn76K6+50LF7updBqiFPwXSgBJJMM64Cxe6YvLNDp9uhHBTYxKJNqZSCxLJc146W1XPD3a3/NNP6L9fjcE6XyPEp1IkZmG4h01NTkmpFboWk0+O1ndJ/8bkNLYbd2odSHUBlov9EXOQPheEUkIaC3DtyX5GFikQKrFRK4zQEpXTqx6LDYH1bLXSmxlv7ez/nlflvSPTfGPpaOmmunK8pRTASwAN1wBrQHsZFgXcOpd7ktxJN+GkL/7Ub8WAnDTI/g7/vzAk1l6Nmco/yharrWhEcvihpdxL6mQpNZPr6sGCv1/3TeXZ/qoZLgCm3T8uP0RIa/MIpjRNN8EqgnXd1GExOJbZ10qrk/t7U7LmSsDQMrqrKOh2NC47PZRTjEm2gKiMUlbYtWjmGwzEiClBIECSgRUCEh5Tw66EkvWsO/9j5abXQahk/3EOKmvEohho2SylLx+4+tOyElWFg4iFt8+y5xWnZ3No3cdf8N9xw+hBVuB0IOvjTHslNc6Dlxzr3BaJCAJQiBAgdJeG9WvhQOdh8qiPh/uD8qTAhSQx0DExZ2HMwLKDqlSwuTLGxtkeQCOonztNNLKOJI0ki+q8CiMSVmArtxMP7HmrJ/cszRu/vIXt72CAgoJWl1pbaB4oAwwq0WFnZ3LNe4azi6QavVFqFmKSrcMRRhh8olmm/VxM9/vjjTQQVDqEiVMCrmJEtLyxivSdXjpaCMN4nxbO/u6OpK/WxD3/Ii3f8wR/+fqvd7rxPKfVLrpj8ZFWHMzZI2hJPL4GpDjLTxc33YaqTqn4rM/u2xT/4V+usr8HpaZjOYT9A6SGvBUkhayXUdY2xFj+usIB1MKXhqXcfY3kmVW5nl8l4RG4URmm8C4h2YA37pbBbeJKeZX2/lI09lM65UCm+cKzbZbI39qmxqDTFmRaheaRaVdFw8kO64g7rVoeps8MER94YsRtKciVYqTBlwc7aNSUGelrJ/Pxs+Nef/fTd4t3PtcX/pbC//5gO0DYw24fFWRtOzyYy17Pq2HRftUywOSW5DuRaGGRdXtkf8VtfGHF9ZY/TZ48z2FxDXKD24JwQxKN0TOg9MBjExfHA+YQTPUu1vYHC0c7SmOSVFSpRGK0pgme/cJSiqCRha1Sp0gOa3ztz/OT+5deu29k8c0FAeUdJRaUhKI0JukEzfzDhyvdguAixKtEgGqMqtAooVZH7itmiIvWBY/WIUTGkHI10qEpOHz8e6nLC3u7+w2ubW/9bpP45XdVLXWCuTbh7EU4cs2pxIaedie4mhswIWg9wrsTqQGI0JtHkyYhPfPA+nrvwNBfXoXNC022n+KLAeah9oGNBG02hUnYmBQ44saiY77co9rfQUmKNAgkUI0FZ0AomhWdQgquAXLHjErmyPlEK1hLHfycjz7FWTzIDEgKtesLEBUZJTqlyEIuo5Id8j1MH+Zcj9Y62q2j5gsw7Mj9kf7SjlYf52X5YvXb13k6W/he6GP4VG3wrV3DmBP7e4311frmvp9KCTlaSZw6r6pgxpzZujLXgfY0EqAPUlWOq3+NHH+/y6qeH3Njc5r7lFpOdgtpB7QWTJ3hRDCthMAFjYG5mGtyYtKPwNbggMXixEJRiWAjDMZQBdEtRBsvq9j6Fh9m23pmdmj125dLK6j33nPOT8Y4RgvehOExhrIZKtan1Dw4K/p7qcYKwdOIYSjk0NXko6dUlLV+iVI23lRpM9vXU7HTYHo6OjUaT/zLV/F0ZDX902ot97BTyice68uS51Nx9tq2mp2qmphVZF3RuINcxA05ChFJShU4sOtEoHUBrgivpzy/y9Us73NhwnFnUtFLPcCJYY0iNoHTG9e0Jg4kwN62ZaWnmOwpLBUrhRHDGUIlmaxQY11AKFMCu06zuO/b2UTogvUQWdDX+92a6/ZNSuot42RBfKVTQhiBpUBjRiLZ4rbmxvvYD2ebs9xpBJlKRBEcaootsO0ciAaeDDgo5dfxY2Fhb/cU2/N/qsXvABsJDZwiPnZ3X5xdTNd8dkiQFpAFJQdkjcan4WIFWHhVM9GECiEJbQ+4V470Bve4UD93d4vWVCfv7Y6Z7bZQdUzjBSUpZ1AzHnsTCdDuhpT3iPQ6oRSg8lEX8eaKgVNFwE6/YGgUmI+hp+PEPzCkZT+TyhXG6u7f/1007/3ls+v/0on8Z5cYKTCIuEArxQeN13OP8D9uKS4B75/v06oJ+XdGra6w4UGK8lgBqwU/Kv11vF3+z58L8+RnCx99r9Pvu6+p7T1mM3aI1I6jcxZWlPaI8XnuCCgQtaCHuowchmvIxGDIKNOTtjGDblLR4+dUBpYP5pRnG48BkXNNqt9gfl6zuCPNzCUv9lJwCvKfywqCEQRXH2MPIK/adYacQ9grY3gdTwl/8sOJnHjvGPTOiTk4FfOnCuHKdiTEfrTA/rlDPKVHXgw5GlMdQA8KVzQHuT2vFvVVuZojPuuULOq4i8wEjQQXtlI/J808k4v6u3qvuOZERnrgPHrl72pyYE1pJgc4KWl2BrEYQxEd6nIgCpfAHtnrLuRUrdWiNCoIuxyznbY634GYFe1WgVh6VavYqx34VSDLo9Tso6xgXMYlWCsbE1VUFqIOiEkVRecYT8AW0avjLPzPDL7x3kbbbAFszl7XUyaUF88xr++Fzz+wFE3i/YD7nsf9Xp/Tf0gRvxOkQCJ0jQFgAXPPnG5/pd4M6ve3riceeOEJHiwi+EUfbV3TqgvfffxdtHXjmmWc0BHn3ww/Iiy89/5/XXv7vrXrSfqBH+InH+3p5qUMrrbB2TJp7SGpwAilgE0JZozOLEJAjyLqRW3Q4gOACOoulbl8EJvuwsQOFTPEvvrLHH16DpfvnsH6P3V1Hq9difWOCUjA3ldAxHlwgUWBT2CvAKU3pEirnEe+oJlCO4PwC/LWf7fPImT4dPYF6hHiHBENRG4aTlJUVxTMv7YRvXECNNUq18n8uxv7HP/3xn9r81G/9tlatXqi1xVlNoXOGtk+tcqzECfmlr37xuzKeeae1trx0AoUCPIqI4qdS03ET2r7g3OIczz/7Tf3gIw+G1Y2VbHfz5t9PXfm/y8bOvPcuGz7x1DFzaskgZkSdVqTzGWoqQXUsIQmxIl15VJZACIdTSVRcceoNs0tZCyFQlYG6hFRBrjWJzhmMC567CoM6klxNClUwjAoft0wJaKMoaqGsYOxgUMKwECYjTzUMMIYTM/CxH0n4Kz97ngfmClpqF+ohIg6RgDKeNHG0U5hpJSzN9NTslJX93TIUE/dQluqPXXjl1S98/Kd/eu3KaxdNEmpJcIDgtUWwaKVRorh649p3FbyodzLc4489EalqzSLXoslDwXS9TcsX5Mbqhx54MHzjma8tpYn6VTcsP3aqjf+p+9v64bM9lXULymxC69Q8nXtPw0wG3RwSDWUFX30O1jZj4JEkiKsPV9yh4Y7emTa4sqauQByEEnKboemyMrH8xjNrfOZFGBgIKRitqCsheBAft0bxDd0ggd0CWhbOTcNdC/Duc/DwvcssH5+mHqzTT0soh6ANSEBCU+RVCkipSk0IGdXQcnU98Dtf2vZXdzA+taulzv+STu1nggpaaUKlLQPbp9BtvO5Qa8sXvvrl72rF2e88goxMYush91XDKnbmwQcf8i+++Nyp3MqnEl+953gP/9OPz5lHZgMzU2NW1YCFB89gnngIZjqx+KZ1LJ6NJ0yKEVZF1DeR8I6zT1w0WhBIErBpgq88pR8wMzXFJ3/8DP35G/yzTzuKEaRGWOzB9Fysp+3txVpd3oKsDSfvmuHU8R73HWuxlAfSahvqTerNdfLEQh0QEZSEiHdaEwFPCQgB2wJxY3IU92RdPvnji+aPvrYWXrjqltqd+lO16L+sRP8LTTBC8G1foAVKJSD5d81Ifsd/9+jjT2Bx5GFMyxV0XEESHBqnUSGkVp8z1eTXM1c/upzjPvaetj0zC/NdYT+ZIPfOMfvRD0JuY2DsmtJLsGx9+avI9Zt0AyQ2i4bxdVOnu3WB6u2sKZEPGYigsFjLyGV849kNXnmp5OQsLM4plk8s0umkkHisFYzVKNPQyJXDUGF8jZUAwQEaLSGiQXcI6EVFdCZNMvAKV2qcy9kcZvzBl1f8V1/E6FY6rmn/RWPVbwQjxpngK2spkoyxafPZr12i/oGsOOUwoSL1FXkoYs0sOO00AQnngi8/lbr63ef6hB97ZNbeN1/T60wYWkd2dpr2j78PcgFVxpmapVB5qGuydspIQzAa19RatLplqHc0WiTJRZRUB7SqSExNokp+9JFZHj85wU6GJMqRpxtYaxFdoQ58sABBE4hBlxzkiGhUsLdm9ttMb5XA0JcoD2mWkCbCjNT81PsXjVZr4asvVG2bmX/kavvvamV/OwWtqIKIwycKA9+V4d4xjzu5PEsWCnp+RB6q6DUVwQaZM5S/YcQ9fmaG+mceW7Tnep5uu6ZMS/anYe6jT0E/ZzLaI0mSGH/rEDcn60kRyp0dpKypao8SQWt1W1Ci3okhJXHZaAEjAjowGo5oG6GTeFJVkliwGZAblPKgIOjmn4uKnk8d5cFotDQ4rA53nD2iA6UB3dKoVkqNwgtkaca08SxNtdWomoSVDZd7rT4RsF/Qoq5oUVqDOGW5tDb8Hgx35AkdJVIb4NxSh46f0K1L0uCUEi0aSRIp/2k71B853sF99N3TybleYCotSZKSMhXmf/xxODUPAZJWP4KEziGuQrRHJRraLdrHlsjbbVrLx7FFSShLdPMgD2b725JO5egVC4FAluro3kIZb02DSg/IIy6uriYAum11NytcH7hgJYejqcWiRG49LKVQuSV/+F0kDz1AdmwW8T7u225Mp52wMH9MDYs9f33dt0xqPqoDvyWitiAYUUqubkyQw6v/Y7jKdz/+bkSBaIPxkf+BCnjrycOYh5dmmQkOW1Zce+11dfrsSbl548qvUFWfWGoT/uzjfbvUmTDVSUgSkNqT5AksHYt52oXrbF69Rv/EMdL770ZphyjTZKEKpnKYPQ/DCj0eU23u0ksyyrpCJUnsmvHhdg6iioYVQBn/hjv2SLhFTlDm1i9DXaIa4PdgYhyCMk3Sc/DZB6UqJSCYW18tAbSNII5zuMqTdLvQb8FMRnbmONmNdSZPv4jbGDHfcfzsB06avdF1f2F9dErZ9j92no9+/Gd/evip3/pN9dH7ZmRkc7azNhOdoUOKBIXT8fufffrZO3B11O1LPya9gZav6NSOfvBkruL665fM3efOhPWV6/+ZDAd/fUbhP/r4oj5mJkyZEqNLhBqVaKSqYWcEL7zGxc98i9GlLV75ykuwuQtpKz6oKkAtYDQUI/YvvMyV1y/hBTCGrJWjlYpht9agNU0F6dCtHV668ofjje41HBm33/jt3TYHq+0W2OCbceT5HM4IiZPOWqphYPjcCzDaB6mBCZyao/VjT5KfniXveRZnHD/xvmPm9BTeuvFTUpW/LC6WXPNQ0PJj8hBJUkbcd1Q9N0vHlzjwJ6oJ+1vOsVDUTFcVC70ul1+7pM+ePR1eu3zhQ8qEX5tKfPLRh6bVfceM6rcdWUtQ1sTkVCmSJKG+ucH+1RW6TlABshz6d5+BTorUFUpsRDuvrbP67VcYjobM9afJS4cpPeIDdVGhiG4qWI3TCkGiOzvwYvxxhzp0v0eNrA+sexC3qMaVohsXGf+t0hofHCE4PAFrFcOywKWQLy3ERNGV0Mkxi0vozSHD9R0W+m2mMqUvv1YFUfbxV167tP6xT3zy6xcuXrRB6xCwiOimc0gfrH9WV9fe2nDLS0vNxq6xEjDiabma6aqm7SvmZ2eYme3Lq5debVvt/7+q8qffc1crfOjuaZ2Xa/T6BpUqlCKi+QhKaarBhMxHXol3YKczWnefje5Lp7C6zeqXv8nNy1c4c+89TD/8EOnSEubmBqOtEbtlYOjiovRKECOHaMpB8PKdJTRv3BfVLYOpN0Svb3DFQYPXmqCPrFAhTtKpNsn8FGNxbAUH8116p08gdYFq5Ug1QQWBuSWqlRX87ibH+jMYncjrN0aqNuqply5d/gOlWBGFRunYZItGUASlUChW7mA4a5oLMsFjEQyOFI83FV4cl1+/YE+dPuHSrPV/nOwN3vPQPOGpu7o6qdZoJwGlfcx7FChRBKNwXkhVgvYxBzICupXB1FRspXnmRS5//TUkhXt//kdhcQ7KAqzFl45hDb375mifPQXDMXuvXsKIIbOxf0q8xwePSdM4K6RhAd3BUI2fi4l0895tbcBaE2oXgxilwBiUgqJ2+Dz+Re8CmSiME8ZO6Dz1Ljh7nN5wQMsEZLpNKTWJSVB1QKkUrMBCSu+997H9+1+jVezzgUeO6ysbu/4L16o5l9j/PkE+ZoQ6DVVc3TTbAgan7zwrzcnFJZRAgsKIJxFHFmoSJiicOXvmjL9+/cp7ldR/ux1c/skne5yd9sqPJ0xNEy/uwGdpUE3vysFmr0KgBnTHks7Mwte/xcaL18lqOPHAabjvLIQ6JkSvXOLCC9c58757SJ58KBp0agqzvsF4OKIuaxIUWil0luLLEn2wKWlzy1BHh0iThhiUibAVR1ym8wFlNCq3lMHjFCijEQmE3NB/+H7yd91H4ip29wYwjgh/dtcxWOhDrtHzU5Ti8d6RKQNJGletqyKJqtcl29yh3h1gxdHptvXrG0UYF+4urdQumC9riJBMMIjS1Dqh1pqVldW3NtzxpWUUCtGxvyx1FUkosapUKBdWVtZty6hf0ePJo++/27r33zdn3P4m3TakbQWJRPBCN49DNFpU9NUqBmBppvDDCv/q61SrI9Im18jvOg4nFqOLunidlz//HPf/xLvhgbPQIu4VdWD/lYuUtaff72DTlGoywYhCOQ8iTYj+NrleEMTH6DRmUI3LU9F4pQQK5Un6HSQ1TMoKrcB0WtjHH4R+BicX8cWY0bUhBLA9jTl+DBKDiIfgaXV74A4+3xO0IMbGhD7L2b54nX4C3bSLcymrNycK5PGgzW+hwgagE29EsIwTS6UNq3cy3MnF4yitUBosnlaYkEqBjaGAJDb7hC6H/9WyIfzko8dNTwYklLR6GpObw1KPNK5SNXmVqEhwFBUQCSSeOFQs1dQKtC8xCHL1Ble++iLnH74LHnsQmFBKjc1bcOE661dX6C3P0H7PIzA3zXB/m8LVeKsojVAaKLVQG6HSt0atBAeMQyyU7pYQciFkGt+kE8YYvAr4dkrnqcdJzp9ltLGKLhxeabKT8xGu66SkU7P4169gKmFje8jU7BRMT6F8wAQDmyPq128SNncxXqNnZtFVHR+OMejdLcYbY/ppRr81pba3d93aUHpO6Y7o8C80KBMUXmvG1uK0YW1l7bZA6mCK2sSYRikiYHxFnngy8RiSECpnUqv+T60AH3qwo5azSNjRNsUaDeJRKDQxY1Yc5D9HaGkSJSdCLFgjEt/PBOrVAaO155gYmF7sw8MPgisRH0gTC4OKlVcukrQSpj7wHuhm4B1Ts4/B3hi3P8QYAz5Q1zUiQllNcC66Lak8YVJilcZkCbnVtBfnSRcWYViw87Vn6FeCQROshU4OU23mHn+I7c98A8YlDGpYaBEmE3SnTf/sOfafvshUDYPPf5te2oZj87C+xernv4Tb8/gaerOW3tnjJB96PM7UbpcqTxgDebXNXF7wxAOZeXG7lDJRfzWI/4fLxxe+sL6yo08uzUmr1adMujz/zecOjRWOFGXtYWhNHXMIP8HXhUlty+dp8heK4daT0y144NSc6jCiEHc7AiS6kZa4xfg6miu9SQxEJG7BPnKA2jpukVN3nYlJbLWPyloQNHvPPcvOTsGDH30/zHSp/QSbabzKsdNdrDoefXHwpCEGKJltWmtCIFK9JO5/VtM0tMVr6jqy2RnczV2yJGVce6hchONmZ5idP8Z4a4fyyk2yE8fRxsbHNr9Aml4mq4Rip2b3D7/C9LEZZG9MuuaZSyKO7tYdG3vXWMhaJI++C0Ig8ZosAevBqDF3nZhR956swpdeKbXt8V8AX1haXAhOCW0coS6wd8pDMRENMOJIxWMlqCxJ/MLcrJF69NdzD4/e2/dpWlPWe6AqUFWElBrW8p3QqFswkn7r0VyRtsDcdAxSdAqVhm+8wrUvX+Hsfafg+DxMRlhRKAdWJRFC0yo+aBXiLLEqJuIH/51GF0duGh/dbHquhjzF9LpMKoEaspGHC9chZKDyaOxKGL2+Ci9cBJM0iIlQOo/zgVwp7K5j8toGk5URfQU2aFrG0E6h52Djy6/C734JPvc06sYOXQFtFN6ATYWn7l3WZ3qgHD+/srH9EW0MGyvXdDae0A/hjlWABgKvYxOhOELttU2U31xf/UlVFD96oovce7yjVRhiLDjxR3KnZiN+Gy2QW+1Ht6IF1UR2UVdE8BOBa+swMwsoym8+w85z15jNoX3PuchKKj3KJhFGCyoW5EJogMjkVkR5NFA5jCoPsmqJ6YNOQSdk3R7bY+i7EqNh57nXmHKeEBQ7r63QE0gFNp5+kXkVUPPHCK++1kyemGd1EaRsso4kQ3xN6SPsliVgaqhfX6MsodWOE9U5QVvIbeDstOH+JcK1i+gk13+DIJ8LVaVSV2J8dccmfRtUVBhIQqxHJRrv6xqj5RdS4OEz+OMdb9OijtztA1jIAXkGfoI0D0saJOg2o+km5FQKXKSDD3Yd3kG7B2lumLaa6tnL2AurTFyF+Jqe0SQn5mBxFqig1Y1uDxVdWlVDUcOwjMzVooC6bowZgwGsgV4L8gTaOSQWkiz+PmiYX6KdvUio4tRqaxg/ewUlilkX9+5Exdrv7pdfBl4mdYq2Vo23iBu2EmK5KjgqgaBjVcELpFahJC58XJxzxjRIjS/p6H0evWdOPXNti0FRfHhrdf3JsydPfX3l5orpnsj9o/ef56svXzoCQsf/t6JAh4ANNUlwKtRerNUn6nL0Zzsa7ppvm6Tcx9dF7DlrCsB1GUiMg0ShjDpEJAhyu8NUtlklAe8qiiJG+dZE9oKgwAmpB8oxbQmI1UxCIG31I5dsMISVm5TrO5TDEXVZ4YsSGdXYMmBdtJc0i1A388QnMPQQckjaCSZJaaUZSWLo9Hso08KEgxQm7j2pOoqiBLSJ15Z6bge6j5QDpQZMRTC3QDR9sMcfxVXllu+J3xFIdMn8VEfde9y4F25WM77WPx9C/fXaTQiuJE9SQOEJaAwHneb2gE2lQ02mAl4JoD7ivMwdP0Y4NdfT6WSNKoDXCuOjgaoRSHAk/bgElW1Wl/K3rbgwLHBVwDVvl0XTv5aBsilYQ0VAe9+w7uLTt1rB7gj+1TOMblynXB+TCNSNp243YVaaqiOeUR1WGEUEqaEDVGPBT2rwNYkf4RxsqQ2yDDIxTe3tVuQmGmzj/aNojXBYZJCD9yM+joeyjHmpyQWtFEbiKgXwtonPmp8P2WshfltIA50s4f5T0/rS61vUnfDzK2sbf2vp1PHNqzub6msvbIoHTIzdD6N4i2gIggkBCU5prUWC+9nEw/nleZUEhw0gWiFBH3Z2uiCE0jPeFnQCqfVY6yndUfTdU47ifx/sgpmOW0yaNkayqln2hhAc4iRu/O2UyfVV/JVVjMCsNNP4gOkcDpZF/NmH+IC1UgSJ5CAFZKmhJYJvKuwGIDUE59CYWI04MIi6FQS/lTLeYeXgaB0XqKo4Z02iMCYaRMmdcdSjyH9QAQkFp+ZTfWIWf2FQPeisfZ9Jkt8JwfH4A6f5wktXCQh1k2YB2E67SzcoZLKuer1O8D60/WD7ySmBpVQQ73A6lvhV86UigtUgQeNVIFRCmEDVEAkk3AJuMxrXpWOYLKIjgpEAiUcqR9C6iR8CykCKwtcR3krM7QCwNE/6EHP04TbS7mG60bzhvSeE6KOMBe9Bi0Oswocj5RN1pHh7pCik5OCXt3vJ+O802mi0qSn3QQchmdExovUgQdC+KU0dyk3dDnBrL7SUo587Tp9AXXgFdKL+7Mnl479z+eZNOnrMhx4+y9D0cSo9XLr6CFdZAUzK8hEV/LGpFHqJQsmtwqRBYZq+NxsOLsSig4n+OygycoykEBKypAWJRic6qhaIBn/g0nQTSBxEmeFNs1s1LkfLmyvEf9yKsW6enW7KNbcno6FRyYvNmfrI9byxbnf7NWq8mMPFX4ygHHikiKtbKRULNPIW7Cx1awIkypMnNYvzRmUJ1OXkJ5771re6H3rqfZJIgQ1Vc023sct143mitI/3/l0eOnkOiTGKEGewUT62EYWACVFhzkg4DO2dVtQGAhVGK4LqsF22uTrM2NUzjEio/cH+RZz+d/JJ34dX0BJ7D7RgbYzoXNXg2b6JftX31kcjCirnKEpIspw8y6lHUA8aBpCW75hkntqExfk5Nd2GXHG8duUTTTVDa948efSRXKvxPuqkUmAsQURQjTvREomkt12HkkMNq6BiLclFIScubNX8/je2+K0vTnh9u0SSdpQQDAfRlsaHH6yIy63JbdBoQhEJtKGOQ74PraJJYklaLXbLlK88V7AxNgxrTVE2EYzod+wtVBLQSsgtzPWMhCokWviwBIUOWr/Vin/Tp4r4rvfQypHJeIILARcOVJGjwmcMA27Jw2nlSUioK8vGnvDSWsUXr494Zhu2AhTBoJIcFwLqNqrED67xTweFPpgVQVDOUO1DGIFNWugGWP+eJoRAcDWiE15dqfnDZ+F3n/FcrfvslzmTAYTQrI2gDschB6OhzIkIWgnt1HBiYTqkAbzzj8XfIuYWMz9iD+p2w6kmOkuMAa21FLVjUgdILA5DsBmSZgSd4JTFiUVUxmQCa5sFr62WXBvAixsFF/agbEHahqleH1dWWGuw5mCzVljzg9c5revGo1Qxj9eeqGLzfVrqofaEWpifWyLtwOUd+ObFXSqmGRWGwaCmrvwhSPHWHuGWqlI/V6qTg4Rw7lvf+taMFrySSAU9QKHeaLgYJylVi4DzQVWuZmWzZlQrvOlQqxynM0qdUgTDxGesbJRcXYNr27CtUl4aKL69DmMB52BxCmZaFuWrSMhsKtERdfjBy4NoHXu060mNIbrIg5zle3aVEhUcbF1yvCecOg7DGi7dhBcubhJUl6qG8QSqSnANnf12I4bmQgKKwFwvV+0UlGJZRJ3WcisQOUgHRYEN2Lg/NeGwsWbXlTCpULXKGY6HXLxS02nvYmzMb4OLRql9rHyYfpuh0VzdGfLSChQWpuZb7F+fMN+FFhWJ0YjzhAA+CNo1WZj+/kx+dQgIqdt2ARsgTDxVAYmNUhh15Uh8VLz7fsiJW3EYNeT0MctzW469Cbx63THf95yasVA6JkWMx1odIUkaaOdQ+SWSkow4DAXTbbg+ZtbX9UKs3oRbkXeTVtj9scOFkoU0D3vjfUzwr2jwA69Mobtk6QRfe/bHcX+TJlBJmuJQ3bLsknBx4Li8EW/k4z92lhsDxTdfv8xCT2PdGB0qEmNRiVC5GhmVpL0M0fVtaIv+LqyojiYGIgRRiDLYYCINcBA/v5aAN+C8RKA4beEp3jq6vEO0G3m9QmRBeJyANgEVRpw+1qP/+g7rheLyUJhf18wlXWa6FWU1Bg+jCejEk6eQ2KTR5oSgHJVzTHemVa+NDwETPFNREKBSB0Xpg31OH+QHoSmqaWU+74XN/VqxNRapVR4/+CBxtIZgE+qkxVC32fAZ376xx8srIwY1/OSPt/nAE3ezu7FOoqGbZxhxiAuxuNko99Q1uNpDE0TcFkz8MSOE255xo02kSCDpIgNPNWpSAG0PXaSfeKR0aPnjRSgSmj1a4uqdVPHztJT02pZOS6FtykSlXNkqub4l7I0siME0UXmoY843GdaUg5piv/lzWKNDTStBrIBRKleHqyw0jIJmgicUJKEkCU6UBK2UWVNp/i/3S1jZHTAWQ9AWI5A1hByXWnYTw01l+dbKiNd2IoT1yZ9s8+GnTsJkheH+mDSFTruLiBBCuK3a4p3gSofy6rA+990Y7SDK8hq8UogotNKICNVgxERyQtpBKY1yHitgPLhJoB7VqKBvmziHE0jJHfM8LdG/h/pWRSvUgTy1LM72wJU4V7G6V3Bha8zr+zB0GpOY2Mdw0PvnQLnQjFgCss7QtZpUgZU7J5pWEcWqdaixEreIJG3/ci36L93cm6j5dpekP01qYuQzFs+g8lzfGXJ1AyoF3S58/GNzPPmuY6R+g41BYDSIsJj3AZKIlhhjCKFGNcFkWQppFtDKRFEs0Rx1Cd9RBqyO7G1K450nSdtMypRra7u4Scp8p0tHKrTUWBthOV/FHDltgUrtoQXe/pwBjQoHJarYSZvoiO5ULgL1021DpondsBVc2q7ptC2pCuRZgrUJCofVLhaRQ+yoD3isEkKwpLaFZoRB3V5suY1XqWJ0ZyQgdY22CYVzu8oYNwpZ8vXrA7ncr9Vsp4N4YTgZUVSB0SjO3AdOwY99ZJa77+4h9U0S6ygnBaGKRUhXVZCDTRJCqN6YezLc9rQ7AdvN4zT0DS51gHy8g/s0YiNhSQQRT2I0wSfc3LP83hehmFR88s9kZElFHurDThdlo/sv9mryqSTWFkPdsJjDEVjtgDkdue/iAspkUDkm+412joJWCgNXszjTRcodWl1LyAybOyXX9it6qaJaKTh3vB9bq4IjM5ElHUP9BAIYlbO9uXZY4bhzQMStMogW3cBbsuREEpumQZTXG/sF62uxHpcksZY2PwV3ndR89AOLHD8GpVtBfIVOWrggsW7noCjGuE6CaRJNpZrot1l12kE9ErRU6HYGSRIbQ75jdZDQ7JOgsOA0g4ni26/tc7OIbnRl7FhaSKlHkJgjagcSa4Plfk0WVFQrlSqu+nCrDqxD48qDjRSGoma8V0UGabiln6BxtKyjncGocpw8c5zLw2vc2PLMtjNM2yA39lmeSeh0W3it0P7gUAqNBM1wVFJUt7qJ7rT+ba0tqU7iZk4ZyztIJ4Sabpry0LllJltrFIMi1qQ09Dtw/ozmwQfmmV+oKN0ORgk2SYEcFypIAt7B/tDj+oosSd4K7YlVhgomwWPcmKynoxKD/s72OESavbuFjALjfceN/TEvXq0YtKNhLm0Peeh4N2oyH4ApqunDEyEUUFKRiENsdO0H3y8Bggj6gL/pHMWgiMn8UQxRRan9dqpopbBbQ7vb5q5z81x5dZNXV0tY7JC1a1Y3anp1zfRUh7bVzW1YnNKs7ezLqEbVcd8ublkuvJG6EBsNDjtgtMYIefCBVhLI9A5pXjCrYi1tdhbOnZ5icSHFs4WvA3nXUo9rXF2TWI1r2ANeYFxA7XQ83SvI4f520IfW4KIxl6thsBXIepC1DcYahFtArXpjeSDWeUASZAR7O579kebyasXGGCYmgRRubE2o/AydxOIldvTogzIVUYnBVYGiCJgcbCs2QhqjCF4QhCAClaPY9zFuUbFaclTOVwdNliaHnKS63ObUUp9qZ5Mb63BhZcTM2TZOj9ndht3hiOn2wSdMGDrNVmnZ95jKUAQdNlXQaNHyRqUZqwWU0oiOojBBK0S0Lsua2ZlpHn3PEpOV58kqYb5vmep10TgIuyjtI/jhBGugrmPIakXRspGSOCpheyD02prEqkZ0I/YqHNCIDvg8oZE98fswGXhsK2D7rab9q0lCtYlUiNpBragrqKsaj2UY2ry+57g5dJRemJntUU6EjbUdLl9eZ+auLsoN0cFjgj6oixB8bGFOFEgZV6lruAa3sNVwGGjqg7Tj0OM3FXRJIbTxHvp9uP/eRfYvX+HuU1NUbo+NLXjm+pj7TnVZ6JTsjWrGk6Z0ZIQy9azXVjY8SrWT17TWL0eBIi23u6Aj7K+DGMC5Gq21GKOwieGRJx+gvDZmsnqVjlb4ahD3gObEGe/jOJChx9fkqaWT1owVbI1gx6W09yacmmshVXHEtxzsZOpwFUXANf5cjYXCjw9VhiyxCKob6QsXaNqeMopguL4xZGXS5cK6kORwZqnN1qZncwsurDrOnWwxZR06jDhodvG6WTGibvfO32HFJwqs3sLsh5WicHELeOyhs1xnlxe/fZ177z4Gss7GNtQ3hpw/oVnodygGjo6xmAS8zbi2sSNjoHThqzOzrfVh4WyMBN6iOqCUOnxYB9js4fVXNUppQgi35WIHL1dBcA5/0Bgjnk4rYbod9/GNAjadYn2gGY4TtGiM+IM5HEezOYemN8yLwh/47jpqaZmCqJA2UYQiAsbKQ60TxqJ4/dqQvRIu74zYnMATj7R474NTzHbGdDrwyha8suUpdYpGHSmWfm+AZdCBoGMK4xWsDUv2ikgFSHXF/Y8sc2wZrN/n7PEpFudhewxfvhH4ys0R26bLprS5Mc54bd3L+o4YxJaZyf8+WLzSodZH+/ViofdNfEtrE4Cx94Jzcd9SKgpR8xZtP+IiVqx1ZLb7EEgToZvGWTcQ2JOUmaBZ3Zpw+lgefboKR9vR7hgwmiM5mwoqUh9CXC5BWQaFcHVrzEhgowhc3YCZefjYR99NPRnyaj5hMqO5uRF4+rUNzszN0TY53vkjDOzYkPl24ffb6j40D7U0ltXdIZWKjUZGBuTZhB/78AN89vdfQuqCM8dz0m7BpU24tgaTzS16Cbig2BuL1NYosdnf7OTdr40GI+WUDrW2+DfUoN6iHifkeb6bJIbBYKBCCCR5jn2LqFA3kaGvQesMm+ZAoJUoFqZhYSZqPl7b3aciYX235Oa2Y6I6BNPCBdBKsEphlcIgDVNcMEqaCXNAXxS8DvGQgVZOrTtsDB2vXq/YD7Cqujy/GumSH/+pYxybE3rtmtluxXQ/iohe3xGevbjJjs8pbZuJp6kRNvuu/eOrQEpQuKBxtsN+CVc3tigDnDhumGoHKHfJWhVPPblAvwVJVXB+tscTxzV3T8XAbLuC9VJCleVabPv/sTC/+H8pxmPd6bTFaU2toze6vQz0JsMFnKt3tNajsqxUkCAR//OEpgxzsGxpoqtQQ1V7RBTeV7TzhKm2oteJscT2nuPG3hDpTLO2X3BjdcCg0FGNQaU4EWof8I3bFG0QbVDKgDKgM5RNUUmLUQ3b+xXX1gZc3wiE3DJQPV5eH7I6hiefgo/8yD3U1Rb9acvpk326LeHYbA4aruzASytj1saeYFuRIniwctx3I1CoMbbDxKfc2B2xvhfodOH++0+CmWB1Rb1zk2674INPTXHuBNhqwHwWODUDjz4yzcPvWZZ8KtdFoAhKf8Z7RwhOaxuN5rTFHypMhDsL1FRVtW+M2RiO685wMJRWP1HWxG5Rq45uzJGRG3wsjTdUQZJEOLHQ58baHidn4MYaXNkv6XW7LNkW+/tj9qp9+j3DYi+hbZKIrPjAbSVyAmjwtaeqNZWDnd2qSTFAOjlD6XJxbZPX1+DMOfi5T74HxSZBTcCm3HPPaV6/+jynZi3Dbbi6DVnLkyeggmehrUi/aw1XjZGUQam4NnZcWhsznMDpu2H5ZBfCLnUxxIhD45nqp7z/ffNcu7nPKxeivJbujMizNo4Ch97PTbKhtCdQB5THH1lxB/pmqGaP80pT6hSlU4wGX1cj0epCWXJ2Y2sgC3M9TKtFXZUY9dZiKaFyiNUxtQgVS8e6tJM9Ti60KCYT1nfhxdUtOidm6fYMk3JEseMZbHumWtDtVkeMF5rjvGBvz0cVqTpGkUUNSbeFa+Xs1sLzVzZZncCpc/Dv/fsfYXpmiEyGpGlCmIxpt/ucPTPD+KVdlo9pXr0RuLFT0zXgegFxsNDOsFahjYpYKgc8m3AIYr+JptMchCsqZ3NQcmXbc3Mv1igfenCamb6h3NlG+9jdJKFCeY/SjuNLlryTks0cZ+qee7m24uWzX7upggo7aZ5c9wpKEhmQUGhFrWz8viP9GrasPUECIjk968QyUlb5EpVcLGs+emN1Vx58YImk1aUY7OLUAcHVoENz4J0XqCBQk3daoKHTr3nwPs03np1wdqnH2A94fQfKsM25+TZLnS6pn4A4dsbC5iCgk/JgkR2mFyHSMEkkRqlkCXs659o+vL6xy9oOLJ2Gv/qX3s2JYyPqYodMNJQq4ouJ48F3neL1KzssmT6jasjNFc8roUYnOYkXdrcLuj1Dfyqj22phfR0ZbERpYWVu7TG1CyQ27s/DwrG5s8v1kWK17HBzr+TMWfiRp85QF3u4siJXtok+k5gDKsN4OKLycGw5g2MJN1+9zt4A2ln7cneqv31lfdP0zt7vR7bDF770BeqGr3q0s9EedM2UOiXVKT4MdQOgv6wMXL2xBdJCJ3HDivnbLbILDZFVeyGUEjsWxYMecebkNDeubXNzZ8B9Z3tcuDZgZwCTa2P2+nB8JsNnU5isqTkFT9J0lSiJtaeJCCaJ3TWTIKwNJtwc7HB1HwoPy3fBf/QffoDFYyWuWo/gq9iIKwKEkjTVPP7EPXzxS5c4e3IOV2+wtguv3ixIj3VZ7vXZG2yxPhjTy6Bt49kHSQLBHDnIr6HAF9WAYgITB4Ng2KoNF28M8Ap+4ROLzLRGlDsbWKThhOpDQq2UFSKQdoF2pMy/duOGKh1kqXpeFHhlVaFbUUn9qNFua7M6PKS8IaL4wyT4uWCortwYpuOxl3beV+iMEIrbhNLe0LOIq2psbuLF5YFHH5tl9JVtZDDgoaU2N5MxqxtwcROu7pXMzWqmWjnTaYc0OFqJxviDoqHHpylDH9gZlOyMJmzvO0Z1bFW75374pV94mBPHHYPBBrmWeEtim4ZHB4nGFyNOnJjl3F1TvHxhg3vuWUJfWmNrW3h2ZchWrTkzM0vu9wjjmlHT94++xUsJ+gibWkDRolQ5VwYFF1cnVMBf+MU57j3ZYbxxka7lkOsvB8pbAuOyxglk/Ra0u1QD4cIrmyoC+MmXb9vc3wYQsLcloJE2JiIKpeRVUby+ucO9WzuVtOd7SqcpUlZvYtnIkX1gUjh67TRKM/mK6dk2Tz7e5ptPj9neGXP+ZJf5ecXK1pDdoXBtdcKqnpARzzFN7K0ul6Ai82BYR6HroKM46MIiPHhfm5/8iUdo5UNcsUkvs4gPDVp/S/1YigLvhTSf8Mgjp9ne3Wd7a517717iWmvApWtDhjf32R/AydmUuU4HI43CXrOnSFC36nQmxbmU0cCxuT/gypajVPCxj7X5wOMn8ePXSJpL0PpAke8IslHF/vd2twV5m82VkpvXIc/YNcZ8sbFDFDF6G/rim1Yc6KCUMiJyM7H6uXEZ7n3+xWty6ifuodObYb8aolzAqKQRxKjeRPUuJ2OSPMGFiroaM7/Y5/0/Os0LL+5y9eqQtoLzxzLqac1oWDEsPPtlNE7t4mEQIUBqIFPQTqPwQa8Pc/PwwAPHefjhM+RJhXeTCF6jUZjYDt1IW0X5Dk1iA8ENSNOcD77/Pr72tVfZWF/h9NIMvVaPa2sDLu/AzVFFp1Ux3TXMdVqkVsXylOLw3NZJGVhb32E4io2tnTZ88qemeN8TJykHl7G2QGIzKwaLiMIajS9qRvsuypLl0F5agCTjlZfXwt42up2bz/d6vTUvwsmTJ2UD3VRb7tiRelTbXMfciSh7pLT+dFWFX3rpwg3zkx88T9LuY3dTpI7axBIJm2+GwRyo2oFtquBhn06vzXvft8jx5YJrr++xvlqigawDc7OK2kToqpbYp6gw5NZgqjFGPN1exuLxHvfeN8/CQg5uG1V57EHlQNkjLKgjOuOKw5ZnTcHUdM4HnrqPZ75xiRs3dpjr5bRbPTpTE9a3HPsl7I48N8IwNpwkDYba3OhoAkkeJ2h/Gv7MB1u855FZVH2Tdl5T+ShNjCRIiM/UeYdrckSTQNY1kKd4Lzz37deDCmjE/q41lo31dd091gvaJngn72Q4fXszvlIhiGCU+R2TqZ3XXt+bWd3c4cTyFGnepqgmhDrElfwWlnM1KCukBkyqY3Ltxyhdc+Zki+PHe0zGFas3S3a2YDgSJkVFRnQjQTcns6SwfC6jP9Vm8cQc0zNtkBoVBmhjmssPzS0cOX5IaaDV+KkqTrAGm6zH23TaHT70kXu5/PINnn12C1TBfQs5Z6cySqfZGxXsT2oKD0XZNJ80DSjHl2IVYeEYvOvBPvc/kCH+CojFOwgmXlMS4sFIwSjKqo6isw0oPz0zDd0Wqzd35bnntqzR2a536nM+eKqqJoSmXcyHtzOcPuT9e6WpjMV4KwqvvA832u32Z3e3937xWy9cDidOPqSTzjTFZAR1FVuc7BsS8kOGbzSCUoEk0aRKUYca52usgpmZlLydcPddfYJXVKWnqqvYDKk01hiSPKHVsiSdFNKa4DcisUilcSn4BrcUfdjfdnvfuTQk71v5V5IZXDnA6Ann7p5l6dgsr11a5fXLg9hprKAznzGr29Q+EFzDCghRtr+TVizMW86fn2V+AYajdfIWcYL4GNVoMbd0MBs2mNTx+SR9jVlahLrFt55+2RdjbGazzxxbnH95ZW1dZXlbgk6oMYi1d4QGrDTOxitNpS0jyQhSk4coD1XX5a+plF/82revy0c+/B46sydJxmN8uYWN3XC34etNKxrSEGYPyzHWNBWIOPWquoqHdagh2mqsjV2mxhwkKw5wVHWN2xF0osmyRvlAx2NbMDaSRwQIVYNKp01PcaMKYRTqyKlSEnxMLwARR2s64V1PnObeBwNrqztcu7FBWTnGRUlVRbp6YqHbhqkeHFvq0OkI7e4IYUKn1XhiAaUE0whpigIXPOWgpBjGRn5noL04BTNz1Ptd+cbn1kxwkLTUp1ZuroBOzaTGbWxssZUKhc6bM8PCW6+4g9XitKYUSyIpXhxWAnXwX9CGZ66s8Ng3n78efvT9Z7Rpd/H7u4j4Qw3HN3F6JAbCdXVQ+Atoe6AOF45oaZS360uG25v/E5sQPPi6YlKVWGPRRmNsEg1nWtGY5kAMp2lSVw2J8Q20P3UUZVcBmICUJG3LyXN9Tp4/BpVQjgtcVeLLMVb5yLVJAkFXCGUj8cit5v039NL54KkLTzmSwxq5aUO+MA3e8Owza1x6BZVlfDtNzT9zzjKpgncmxakUf4SV8Nb9fvKGZkGlccrilRWnUvuBD354p93t/eO6hi986dtSTIRWbwbTzqgamdy3Rc99DIFd6eIpHWJis3xoFs5b5IKHg4CIR2nBWh0FHFTA+YqyHDEZ7VIXe/hiD+oRuAmECUhxq8ND+yNtkHKbKOnhkALqIZQ71HtX8eNrWDbI032yfETaLlFJSRXGBFdAaKrhTSx0SwFYo8QgTqgLh6uEdqpJbDwGZnZ5Hnp9XJ3y+59+ltJDmrb+59GkrGpfa50lUpiUwqS3NYPcWefkcI/SBCweiyfFE0JVC7Uz/yRvt/6TVy9Ozn/rhcvhqceWdTY9z3i4S35I27oz71F85DGCI21lt1gab8FhfOPhwUoLEqIeWCwH+sOyoFbg6wkeqETQxqAaVVndkFkkKN5Y9j/ab+Z87KQJ3lO7iiw1BMItCRDA6Kb3XTxK3VnPRYvBe6EuHa450MITSbv5jEItHoNklqe/cUW+/UKt8rx1eVy4X4tidWkolKIwllLbZkG8Dcczts7SCEzHAMU3B7t6lYYvffVr5j1PvnfNkf7DiYff+/S3qFyHZHaJ9swcLgT8gVM/srYP3IYOkU0lDqoJ1EXdFEhtpNO9U4XZe0Qct4v03hpGeYzyWB3QUqNCBb4kuAJXjfGuwNdHR3XbUCFimlYbWmmGbmqBVsdCsLWx1CXe3wawH9yfQWOwaDGEOjDad9Rl07asVSNhCJ0TM9DtU+63+J3ffMUHgSRr/bfGpLvaprrSloPVVpk3F07v3Ngo+pCG4pWlVim11rz/R3/EK6Nxgb/Tne5deO119L/64ouC7ZP3ZzBJ9uYzto8akCj8fHCj9SRQjWt85Zsuknfq2HzncadfxUnp0dS3DdTBCIdBUOSD17eq4u+onc9h/qiCxheOycg3k/XWPRfe05rrkSwsQTbNZz77sn/lFWy3pb8WXPW/aAKCllJHo9VaH9nf9HdguIN24GbFxaFx4vjiV76o3/+h9w68qP+zSgz/8jMvhJXVPWxvmv70DNbaQ77+gdEimh4p21HTo5HZ8JGaXRexIVCF760P+0BE7q2GavaJg/HmFVvHgyxUeWhIUbcEu+UQBkwQkgYsvhXMxYZJj5/U1IXgq4O9LvZDBAWhBb27TkPvOC+9sM5v/PprJtf43Oi/+ed/4Wf2Nc4EhVQ6pdJpzHBUiEhN0+74joY75OMqHc/AVmnE5kIQZWFtff9/Tdszv7m2jfmtf/l1h5lDzSwjtoVrcLU3PryDzzxYidJ0q1QVVEWgrkF5gw4JOug43kbp4I9V5pQ3L963Ws1HFdCPBh2H1UaxhwaMPyeNAQ2jfc9kKIQ6KiXF2xREBWojLN61DNPTSD3Db/3G035/HxJj/z+f/PjPf+o3PvUpHdA+HKoPORIpyMOYPIyxUtwxOFFvtOHBX1QRUuMnHj1Jy4/JfDAm4GuvHhE3/GxKPfdX/tzD8uGnzinZvsTe2jV0NSIJvqmlNVP3tkPNb5eqOKBZW6vIsgSbmMZlxVBe9K0OzLdbcYj+vhr41rWaw89WTUSklaKua8rSURexT9AeqSDUOjpfD8ycmia99wykJ/ntX381/KNfu6D7HXNV0frgwszC9ZvbG0pP5VIZTd14uENuiWicyvn9r7z8lieBmDfaUBru8AEQcXp54UDXRBSibZquBgn7IdQ/c/XKupw7c0zNLy1gFYyHeyjlmsP6TIPwS0MrO7r9HQjJR3xLmkPTfXAYo2JLlInK6gd1sDvtY4fW+25G8wnqTY9EHyIu8Zy3eNYbQSiLirqKYqKEqKmlG2WbA7bXKEAyA/27z8PUCZ7/5qr86v/4gkq1kTTr/Edz84tfvba2Zo4tnwxDX+Mb9QojHiuuGTUoxcUbu295VKd5Qxb3Jj96ankZK2DFo/GSGK2Mkm8E7+7e2ZdH19euuUcfeVS3Z1JUGFMU+yjABBtrUerAddxBZsnYhkYeZZwI8Yw2ddD9qnUj8iJvMtrhZ37X4yC3k+Yao4s7HESWdmiaMF3tKIvmOiV2zBxdbU5H2flkKmf+gXOohTPsrfT5lb/1mVBXWgv5f7uwNPfLNzZumrnji94bGLvyjh7Fq4QL72y4t/ajp5ZPHkpBKTyuKrXSQYLI57OMj66thRPb2yv+oYfu0XknYTTcQbxHiUWLbh7CnTcso0yUFQuxQ8a5hh1dHyjhKbSyUV29SXAPxwE7+3trHr9j8KhF4QqPL0MUkiuaM3UPUoEDuWIVjea0Rjo58w8+gJpfZm/H8t//d/8iXLmMSZL27w2Gk7/Wme77YVWj8j7eJBSuvCNt+nsy3MnlMxENiOdsYlQtSkRrrUda2a8mmf2Fi5cGvdJvhQcful/1+j3qsqQqSnwIKB3unLQe9g3c0t8yR4Bq76GuBVf5hlypMCZFYZoO1thkqBoR0e9kkWmlGycd/2dUTJzxwsHRca6MKn/lRA4hUEVUsdJHKpccLdkqkDxj/sHTMDVL7Y/x9/5ff+C+/awzvV7n22VR/dKJ02f2Vrd3VWt6UaR1jAkaX0/ueD7d92A4zanlMxxUEIKKupZWvGhBK1ErSpvnTFr/wisXR2kI+zxw/32q0+ni6gm+HqOCRyFvzvWOzGrdALS3HucRpbqmGcQ5wftAVdax3CEao3RjsLgSNfYQdrrzOCIt7GMLsK8EVwveRYTHueYMDH+HdE5uhaM6iQFJSDXzD9wPi8tMfI//6R982v/RH41sf9rcHA+rXzh16vRraxtbpjd9LOh8hsJ0qQVCPYhNNN9fwylOL59ClKI0NsppSEkiNUkIYnDmE5/4+MULF165lKT87Esv7VthHM6fv0u1+grvx1FKtxGrfKPxYg9K1AU7CAAOciAlOp58oZvyTCMH4l3TP145qspRFwGpQ1RfrUIUhHPqjqOeOEIV4qgFKeOqClXs08NFePNA/O1wG7x93d5qWpFY+pt9+Bwsn2Yy7PEPf/Wz4fN/NDDTfb0yrsKfWz69/M3NtTU9N78UdNqnNi2GJsXrgFT7zZnh31fDCadOnARUQ8qMGpQHp8uJUvLqhRfNz/zMJ59/5dXXL1lT/9y3X9jTpd+Se++7W/Wme0jtqF1F8FHqXh3Rg4wiYwfvmTc8HLl1ftxR+rWK+57RcW8kNMFDJXHUnrq68/BV3D99HSs/jY5oVJg9ogKr3rQX34qIg4ptzs6A6SdMPfwumD3OcFvzt3/ld92XvliZfk+tuEr/ucWl419aW9/S08eWQ60zRmSMVEphEpTV1OU4nnuukjeNSqdcuL71lpncO4I6t2d3gSYFxTR53kcfniX3lTaBgAp/vvTj/6kc0Xv/o63wF3/xx/SxBUex+hrDjRVUXZGEgAQ5rCpoAkoiI/hQqVXVaBxBRel5//1QS7tDEngIEqjb/zxQxTToiFNKdIuVRGnoQsPU8iyde89DZ4G1KxX/w9/7dHjlVXSryxXv9S/OzS1+c39zktQqrUeJZWRTJjqjVDmCRQHfevqbdwS2fDPeCj15RzGtgwb2g1s52Izrxup3Lc2QBo8O2oA8r1LzFWvcT9645vqvvHIhnDp1nMVTJ1VqM4aDId7VDe9SoVRE/A0CYo8cERapebfyyh+UxJ46TCnCkcMEbwe5hcRajBW8hpEDepq5syfJ730Y7DzPfP2a/N2/88Vw7Rqm07LfdD79pbmF2efWN3e0qI4vdM4wTRklCWOT4bQhtrgYrq+s4JADxPS2EQ4Y039cV/lOrwS4Z3ExcuDxghIdgruskN/rWfPenc1w8utPXw1T/T5nzt6lejMzEEp8qEAHTKMeYCSeW3eruHWr0Bp+QEYLbzDYW7kiI5AohXOBIsBEQzKfMn/+LszJ87hJj1//Z8/6f/SrL0nwmG7e+ed1rf78wtyxaztbW2ZqfjFsOximKWOrKU3SoP42BmUobq7cfIcuSvX9N5wCzh1fxqDQwaMRcd6ZPGutu4p/mmTJKR/Co1/9+g3Z29uQ5RPLaubEcjwGvCpxvmyMdvRhBkSpJmT5wb0OEvg31f8OKwuN28w04yCoXkb/xAl6Dz4Gc2e5/PIGv/wrf+j/9Wd3TJ4lhTat/+qVV0d/4+57Tk5W1zf1zNx8cKbFmodRkkSjaQ2NeLeRCCqsrN54h/v8ARgO4PjJkzEfErCiEa3EBaVN2i6v3tj9jf701JU81++7eHmv//S3Lkkrz2T5zFnVX5wj0ZqyLBhPHLaVUdUOdITJROtDHvAP6mWaCn2qNRaFuNgLnlqL94FhDcNMaJ2ZZfb8eeyp+5hst+XX/+mX5H/5tZfZWkd3u/Z5ZbK/Mj03+4/yvsahVNadkmA6TEyLdSeMTRZXmphGekMdpkE3Vm++wx3KW47vecUtnzqFcJCLWYooTCq1EzU13VE/8qEPPXPxwqXfzlr5uVFZ3fv1b62rS69f8K12i1Pn71Wt7jTGGHZHAwIBZVVz9ErsQI0Eo++/8Q5Wear1YadtQAgaJj7gE2gvzbDw4AO07n6YSdXi81942f8Pf/9LPP3MUGtFlZjkl2sn/8Hs/OKLa1s7pj+/FJxt4WybSrcY25ytOuC0adxjNFrsP48i0TdWV76ru/ueDCfAyZMnmq6alEJHel/a7qDqCusdVy69Yj7ykR/dOHfvPf/k+tr6a5UuHtrYYf7p5zZ55dUL0p+e5sTZM6p/6hRGB1xd4YND6oOTQqVRP/j+7nWHELNW1CEw8UKlYayhd3KWqQfvIb37fspimj/67EX5B//4K/Lbf7BjihqVtfTnsjz7qx/7+Mf/5yuXr5X7o0LPLZ7yE59QmA6FaTNJUyqbMqwciniGnBGNFjnMX0XBtdWVW2d4vxWC/jbF4+/p9dRT78WoCI1rAjTUvnY9oR1KPvzkQ3z5i/9aBWPU+z/4VPjiFz8/a/H/icH9x37il0MFjzyIPPXk2fDuh+7SvW6qwvY6w+0NysEeJlSoJgXVEuJpjX/c9EDJG8L8W0HJpI77WKs/Q2dmjnT5LHR67N24Eb7yzQvy2c9v6YuXY9Db7bWfrov6v8nT7FM//VN/pvyd3/sDVdSG3tyyqKxLbTImklIai9Oxrrm1s3s7A0z8kQAp8LWnn/murKC+366HN+R5P/bQMbJQHFSqjZEQjAQxEpY07n9D8H9tPJGTXsHyEvKu+07597z7LnP3ib7qpDVhtE5d7DDc3SFUBVKVZEoOTxQLKJSyhzRBG1XAG7jM472H5rSNSuIQDUkbTKdNvnyK1swiur3AaCvwwvPXwze++ao8/8Ke3t1FmZSQpNk30ckvBxf+eeJ1ISLaK9TIJH7UnmOvNjz3/KtMDlqiuKXmegs4aLg3b3CM4XvYpn5grwT48KNnyUOBDYE0BJIQtPUBKyFWUYxdVFb9hVGx/0tC/VQ5IZlqw4lF5P5z0zxwfklOLc+qqXaGwSldTXCTAeVon6qY4FyJSFR7kCCHBc9IfhV0ohBrybodWr0+WbeNbrXjIUkml6vbezx/8QYvPn+Na1dQG6tIcCij2DK2/Tll7P/bGPu7IqGk9piA8UgoLDJM2vzLF9apm3Yspe9MeFNHJKa+X1HxD+ylgfc+8VA8my44cu9ou4o0OFIflJaglEWyLJHhZL/j6/LRPG19UuriZ6qhf5cEyNrQ7sDigmF5fiqcOXEszPVyFub7aqafKa2GSpkarQ1KKVVXFdpoEpuIsinB5gSdMKmQ0cTLyvqurG8Pef3Kirm+tqnW1mBv2JwJaCjShC8ZY3/TO/m0F/MyygRtExVEKalFlGipDIzSwNDmfOXb6xQ+ihS8ncT0v1GGQ8FjTz6OJpD6QBYcua/InSMNARMCmqAUzigmfqrXllCDVFUr+OJJrc2PF+I+UrvyHrzMiSNTPorctfKoVDg7A1kGrRYhTS1KKQkhELxXlaB2h6jBGPaHcT+bTGIrVwCMYZBZNvKk9UwI7nNpmv7h+vrowoMPnvbOe27cXNViM43NXEWCC5HAUzeGK4zlq9+4/rYr7d9ww4EJISIRIcQGigCZh6VODykH+HpVhXqordKh08pix55RnLnrLC+98sqyCvKwVfoBV9fnVZDTdV2f8N7Pa8tUCLSdI4kV81tn/3lBrKHUVo+UMTtB3JpJzXW0XFFKvQr6hXbWfqHb6Q8uXbiqzp8/LUorVldWtYggJpWKTCJk1aJUSaQvaqiNQxQ8/fWX+IEiBX8qhgPe897H30Cji3Q9JZrcwVLWI/MjErWJllGMTINjOBkrrbUeFSN533vfH6yy1LXHqoTnnv22FVHTQaSXtdK2iE89kqiD5r6DQ6RFOR3SKFgf6pGXau/J9z+2j6oOw4Jrr19lZWXd2EbZf2FhUUIIGGMQk/H66i4j22Y3bTMxKYE0RqQ6fsa3v/bsn4rh/n9Owh6d5L4tZwAAAABJRU5ErkJggg==]=],
    Pink_Pig_Berry = [=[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]=],
    Purple_Jelly = [=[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]=],
    Red_Cherry_Berry = [=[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]=],
    Yellow_Star_Berry = [=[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]=],
    White_Cloud_Berry = [=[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]=],
}
local function berryBase64Decode(data)
    local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local lookup = {}
    for i = 1, #alphabet do lookup[alphabet:sub(i, i)] = i - 1 end
    data = data:gsub("[^A-Za-z0-9+/=]", "")
    local output, buffer, bits = {}, 0, 0
    for i = 1, #data do
        local ch = data:sub(i, i)
        if ch ~= "=" then
            local value = lookup[ch]
            if value then
                buffer = (buffer * 64) + value
                bits = bits + 6
                if bits >= 8 then
                    bits = bits - 8
                    local byte = math.floor(buffer / (2 ^ bits)) % 256
                    output[#output + 1] = string.char(byte)
                    buffer = buffer % (2 ^ bits)
                end
            end
        end
    end
    return table.concat(output)
end
local BerryIconAssets = {}
local function prepareBerryIcons()
    if type(writefile) ~= "function" or type(getcustomasset) ~= "function" then return end
    pcall(function() if type(isfolder) == "function" and not isfolder("NextHub") then makefolder("NextHub") end end)
    pcall(function() if type(isfolder) == "function" and not isfolder("NextHub/BerryIcons") then makefolder("NextHub/BerryIcons") end end)
    for name, payload in pairs(BerryIconFiles) do
        local path = "NextHub/BerryIcons/" .. name .. ".png"
        local ok = pcall(function()
            if type(isfile) ~= "function" or not isfile(path) then
                writefile(path, berryBase64Decode(payload))
            end
            BerryIconAssets[name] = getcustomasset(path)
        end)
        if not ok then BerryIconAssets[name] = nil end
    end
end
prepareBerryIcons()

local BerryDatabase = {
    ["117135831074443"] = { name = "Red Cherry Berry", color = Color3.fromRGB(255, 82, 92), imageKey = "Red_Cherry_Berry" },
    ["125790687262179"] = { name = "Blue Icicle Berry", color = Color3.fromRGB(80, 165, 255) },
    ["131652894743519"] = { name = "Green Toad Berry", color = Color3.fromRGB(100, 220, 125), imageKey = "Green_Toad_Berry" },
    ["107387292961161"] = { name = "Orange Berry", color = Color3.fromRGB(255, 164, 65), imageKey = "Orange_Berry" },
    ["118190114926296"] = { name = "Purple Jelly", color = Color3.fromRGB(190, 125, 255), imageKey = "Purple_Jelly" },
    ["140587346852692"] = { name = "Pink Pig Berry", color = Color3.fromRGB(255, 135, 190), imageKey = "Pink_Pig_Berry" },
    ["136481000458130"] = { name = "Yellow Star Berry", color = Color3.fromRGB(255, 220, 85), imageKey = "Yellow_Star_Berry" },
    ["119189806401079"] = { name = "White Cloud Berry", color = Color3.fromRGB(235, 240, 255), imageKey = "White_Cloud_Berry" },
}
local BerryMarkers = setmetatable({}, { __mode = "k" })
local berryGeneration = 0
local function berryModelFor(part)
    -- Map berries are nested below Workspace.Map...Berries and may have
    -- an intermediate chunk/number folder between the Berries folder and
    -- the berry Model. Do not require the Model's immediate parent to be
    -- named "Berries".
    local node = part.Parent
    local nearestBerryModel = nil
    while node and node ~= workspace do
        if not nearestBerryModel and node:IsA("Model") and node:FindFirstChildWhichIsA("ProximityPrompt", true) then
            nearestBerryModel = node
        end
        if node.Name == "Berries" then
            return nearestBerryModel
        end
        node = node.Parent
    end
    return nil
end
local function removeBerryMarker(model)
    local data = BerryMarkers[model]
    BerryMarkers[model] = nil
    if data and data.gui then pcall(function() data.gui:Destroy() end) end
end
local function createBerryMarker(model, part, berry)
    local gui = Instance.new("BillboardGui")
    gui.Name = "NextHubBerryESP"
    gui.Adornee = part
    gui.AlwaysOnTop = true
    gui.LightInfluence = 0
    gui.Size = UDim2.fromOffset(220, 48)
    gui.StudsOffset = Vector3.new(0, 2.5, 0)
    gui.MaxDistance = CONFIG.BERRY_MAX_DISTANCE
    gui.Enabled = false
    gui.Parent = parentGui
    local frame = Instance.new("Frame")
    frame.Size = UDim2.fromScale(1, 1)
    frame.BackgroundColor3 = Color3.fromRGB(17, 17, 21)
    frame.BackgroundTransparency = 0.12
    frame.BorderSizePixel = 0
    frame.Parent = gui
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
    local outline = Instance.new("UIStroke", frame)
    outline.Color = Color3.fromRGB(105, 108, 118)
    outline.Transparency = 0.25
    outline.Thickness = 1
    local icon = Instance.new("ImageLabel")
    icon.Name = "BerryIcon"
    icon.BackgroundTransparency = 1
    icon.Size = UDim2.fromOffset(34, 34)
    icon.Position = UDim2.fromOffset(7, 7)
    icon.ScaleType = Enum.ScaleType.Fit
    icon.Image = berry.imageKey and BerryIconAssets[berry.imageKey] or ""
    icon.Visible = icon.Image ~= ""
    icon.Parent = frame
    local name = Instance.new("TextLabel")
    name.Name = "BerryName"
    name.BackgroundTransparency = 1
    name.Position = UDim2.fromOffset(47, 5)
    name.Size = UDim2.new(1, -54, 0, 21)
    name.Font = Enum.Font.GothamBold
    name.TextSize = 13
    name.Text = berry.name
    name.TextColor3 = berry.color
    name.TextStrokeTransparency = 0.75
    name.Parent = frame
    local distance = Instance.new("TextLabel")
    distance.Name = "Distance"
    distance.BackgroundTransparency = 1
    distance.Position = UDim2.fromOffset(47, 26)
    distance.Size = UDim2.new(1, -54, 0, 16)
    distance.Font = Enum.Font.GothamMedium
    distance.TextSize = 11
    distance.TextColor3 = Color3.fromRGB(205, 208, 216)
    distance.Text = "-- studs"
    distance.Parent = frame
    BerryMarkers[model] = { gui = gui, part = part, distance = distance }
end
local function scanBerryESP()
    if not CONFIG.BERRY_ESP_ENABLED then
        for model in pairs(BerryMarkers) do removeBerryMarker(model) end
        return
    end
    local map = workspace:FindFirstChild("Map")
    if not map then return end
    local seen = {}
    local ok, descendants = pcall(function() return map:GetDescendants() end)
    if not ok then return end
    for _, item in ipairs(descendants) do
        if item:IsA("MeshPart") then
            local id = tostring(item.MeshId):match("%d+$")
            local berry = id and BerryDatabase[id]
            if berry then
                local model = berryModelFor(item)
                if model then
                    seen[model] = true
                    local marker = BerryMarkers[model]
                    if not marker or not marker.gui.Parent or marker.part ~= item then
                        removeBerryMarker(model)
                        createBerryMarker(model, item, berry)
                    end
                end
            end
        end
    end
    for model in pairs(BerryMarkers) do
        if not seen[model] or not model.Parent then removeBerryMarker(model) end
    end
    local hrp = getHRP()
    for model, marker in pairs(BerryMarkers) do
        if hrp and marker.part and marker.part.Parent then
            local dist = (marker.part.Position - hrp.Position).Magnitude
            marker.gui.Enabled = dist <= CONFIG.BERRY_MAX_DISTANCE
            marker.distance.Visible = CONFIG.BERRY_SHOW_DISTANCE
            marker.distance.Text = string.format("%.0f studs", dist)
        else
            marker.gui.Enabled = false
        end
    end
end
local function stopBerryESP()
    CONFIG.BERRY_ESP_ENABLED = false
    berryGeneration = berryGeneration + 1
    Conns.clear("berryesp")
    for model in pairs(BerryMarkers) do removeBerryMarker(model) end
end
local function startBerryESP()
    berryGeneration = berryGeneration + 1
    local generation = berryGeneration
    Conns.clear("berryesp")
    if not CONFIG.BERRY_ESP_ENABLED or not running then
        for model in pairs(BerryMarkers) do removeBerryMarker(model) end
        return
    end
    local elapsed = 0
    Conns.add("berryesp", RunService.Heartbeat:Connect(function(dt)
        if generation ~= berryGeneration or not running or not CONFIG.BERRY_ESP_ENABLED then return end
        elapsed = elapsed + dt
        if elapsed < 0.5 then return end
        elapsed = 0
        local success, err = pcall(scanBerryESP)
        if not success then warn("[NextHub] Berry ESP update failed: " .. tostring(err)) end
    end))
    pcall(scanBerryESP)
end

--------------------------------------------------------------------------------
-- SECTION 6: IDENTIFY  (which fruit is this?)
--------------------------------------------------------------------------------
-- Spawned fruits have the generic name "Fruit ", so the name is worked out in this order:
--   1. attributes   2. string values   3. mesh numbers (MESH_NAMES)   4. other clues

local function meshKey(id)
    return id and tostring(id):match("%d+")
end

-- all mesh / texture numbers used inside a model
local function meshesOf(root)
    local ids = {}
    local function take(id)
        local k = meshKey(id)
        if k and #k > 4 then ids[k] = true end
    end
    for _, d in ipairs(root:GetDescendants()) do
        if d:IsA("MeshPart") then take(d.MeshId) take(d.TextureID)
        elseif d:IsA("SpecialMesh") then take(d.MeshId) take(d.TextureId) end
    end
    if root:IsA("MeshPart") then take(root.MeshId) take(root.TextureID) end
    return ids
end

-- Optional automatic index of fruit models stored in the game (off by default: slow to build)
local meshIndex, meshReady = {}, not CONFIG.AUTO_MESH_INDEX
if CONFIG.AUTO_MESH_INDEX then
    task.spawn(function()
        pcall(function()
            local n = 0
            for _, d in ipairs(game:GetService("ReplicatedStorage"):GetDescendants()) do
                if not running then break end
                n = n + 1
                if n % 1500 == 0 then
                    task.wait()
                    if not running then break end
                end
                if d:IsA("Model") or d:IsA("Folder") or d:IsA("Tool") then
                    local pn = pairName(d.Name)
                    local k = pn and stripFruit(pn) or stripFruit(d.Name)
                    if #k >= 3 and isKnownKey(k) then
                        local label = pn or (d.Name:gsub("%s*[Ff]ruit$", ""))
                        for id in pairs(meshesOf(d)) do
                            if meshIndex[id] == nil then meshIndex[id] = label
                            elseif meshIndex[id] ~= label then meshIndex[id] = false end
                        end
                    end
                end
            end
        end)
        meshReady = true
    end)
end

local function identifyByMesh(top)
    -- MESH_NAMES hits count double; effect numbers and the index count once.
    -- A fruit needs at least 2 points before it is named.
    local votes, best, bestN = {}, nil, 0
    for id in pairs(meshesOf(top)) do
        local strong = MESH_NAMES[id]
        local weak = EFFECT_MESHES[id] or meshIndex[id]
        local name, weight
        if strong then name, weight = strong, 2
        elseif weak then name, weight = weak, 1 end
        if name then
            votes[name] = (votes[name] or 0) + weight
            if votes[name] > bestN then best, bestN = name, votes[name] end
        end
    end
    if bestN >= 2 then return best end
end

local GENERIC_VALUES = {
    fruit = true, handle = true, idle = true, root = true, rootpart = true, model = true,
    part = true, mesh = true, none = true, default = true, unknown = true, aura = true,
}
local NAME_KEYS = {
    name = true, fruitname = true, fruit = true, displayname = true, fruittype = true,
    type = true, id = true, fruitid = true,
}
local GENERIC_PARTS = { light = true, dark = true, ice = true, gas = true, bomb = true, spin = true, sand = true }

local function plausibleName(v)
    if type(v) ~= "string" then return nil end
    v = (v:gsub("^%s+", ""):gsub("%s+$", ""))
    if #v < 3 or #v > 24 then return nil end
    if not v:match("^[%a%s%-:']+$") then return nil end
    if GENERIC_VALUES[norm(v)] then return nil end
    return v
end

-- a known fruit name, or (under a "name"-style key) any sensible name
local function nameFromValue(key, v)
    if type(v) ~= "string" then return nil end
    local known = nameIdentity(v)
    if known then return known end
    if key and NAME_KEYS[norm(key)] then return plausibleName(v) end
end

local function nameFromAttributes(inst)
    for k, v in pairs(inst:GetAttributes()) do
        local r = nameFromValue(k, v)
        if r then return r end
    end
end

-- last-resort clues: "Name-Name" pieces, text labels, parts named exactly like a fruit
local function deepIdentify(top)
    local descendants = top:GetDescendants()
    for _, d in ipairs(descendants) do
        local r = pairName(d.Name)
        if r then return r end
    end
    for _, d in ipairs(descendants) do
        if d:IsA("TextLabel") or d:IsA("TextButton") then
            local r = nameIdentity(d.Text)
            if r then return r end
        end
    end
    for _, d in ipairs(descendants) do
        local k = stripFruit(d.Name)
        if #k >= 4 and not GENERIC_PARTS[k] and isKnownKey(k) then
            return (d.Name:gsub("%s*[Ff]ruit$", ""))
        end
    end
end

local function resolveFruitName(top, adornee)
    -- 1. attributes on the fruit and its handle
    for _, inst in ipairs({ top, adornee }) do
        if inst then
            local r = nameFromAttributes(inst)
            if r then return r end
        end
    end
    -- 2. string values (and attributes) anywhere inside
    for _, d in ipairs(top:GetDescendants()) do
        if d:IsA("StringValue") then
            local r = nameFromValue(d.Name, d.Value)
            if r then return r end
        end
        local r = nameFromAttributes(d)
        if r then return r end
    end
    -- 3. mesh numbers
    local byMesh = identifyByMesh(top)
    if byMesh then return byMesh end
    -- 4. other clues
    return deepIdentify(top)
end

-- Shown on the label while a fruit has no name yet, so the number can be read off the screen
local function primaryMeshId(top, adornee)
    if adornee and adornee:IsA("MeshPart") then
        local k = meshKey(adornee.MeshId)
        if k and #k > 4 then return k end
    end
    local best, bestSize
    for _, d in ipairs(top:GetDescendants()) do
        if d:IsA("MeshPart") then
            local k = meshKey(d.MeshId)
            if k and #k > 4 then
                local size = d.Size.Magnitude
                if not bestSize or size > bestSize then best, bestSize = k, size end
            end
        end
    end
    return best
end

local function unknownLabel(top, adornee)
    local id = primaryMeshId(top, adornee)
    if id then return "Unknown (mesh " .. id .. ")" end
    return "Unknown Fruit"
end

-- Records what an unnamed fruit is made of and copies it to the clipboard
local debugLog = {}
local SKIP_CLASSES = {
    Bone = true, ParticleEmitter = true, Attachment = true, WeldConstraint = true, Weld = true,
    Motor6D = true, Animation = true, AnimationController = true, Animator = true, Beam = true,
    Trail = true, Sound = true, PointLight = true,
}
local function dumpFruit(top)
    debugLog[#debugLog + 1] = "=== Unknown fruit: " .. top:GetFullName() .. " (" .. top.ClassName .. ") ==="
    local mesh = {}
    for id in pairs(meshesOf(top)) do mesh[#mesh + 1] = id end
    table.sort(mesh)
    debugLog[#debugLog + 1] = "MESHES: " .. (#mesh > 0 and table.concat(mesh, ", ") or "none")

    local lines, hidden = 0, 0
    local function describe(inst, depth)
        if SKIP_CLASSES[inst.ClassName] then hidden = hidden + 1 return end
        local extra = {}
        pcall(function()
            if inst:IsA("MeshPart") then
                extra[#extra + 1] = "MeshId=" .. tostring(inst.MeshId)
                extra[#extra + 1] = "Tex=" .. tostring(inst.TextureID)
            elseif inst:IsA("SpecialMesh") then
                extra[#extra + 1] = "MeshId=" .. tostring(inst.MeshId)
                extra[#extra + 1] = "Tex=" .. tostring(inst.TextureId)
            elseif inst:IsA("TextLabel") or inst:IsA("TextButton") then
                extra[#extra + 1] = "Text=" .. tostring(inst.Text)
            elseif inst:IsA("ValueBase") then
                extra[#extra + 1] = "Value=" .. tostring(inst.Value)
            end
            for k, v in pairs(inst:GetAttributes()) do
                if k ~= "EmitDelay" and k ~= "EmitCount" then
                    extra[#extra + 1] = "attr " .. tostring(k) .. "=" .. tostring(v)
                end
            end
        end)
        lines = lines + 1
        debugLog[#debugLog + 1] = string.rep("  ", depth) .. inst.Name .. " (" .. inst.ClassName .. ")"
            .. (#extra > 0 and (" [" .. table.concat(extra, ", ") .. "]") or "")
        if lines >= 120 then return end
        for _, c in ipairs(inst:GetChildren()) do
            if lines >= 120 then return end
            describe(c, depth + 1)
        end
    end
    describe(top, 0)
    debugLog[#debugLog + 1] = "(left out " .. hidden .. " bones/particles/attachments)"
    debugLog[#debugLog + 1] = ""
    pcall(function() setclipboard(table.concat(debugLog, "\n")) end)
    log("Unknown fruit recorded and copied to the clipboard:", top:GetFullName())
end

--------------------------------------------------------------------------------
-- SECTION 7: ESP  (event driven: ChildAdded / ChildRemoved feed a cached table)
--------------------------------------------------------------------------------
local Fruits = {}      -- top-level fruit object -> info (or a pending reservation)
local rejected = {}    -- objects we looked at and decided are not fruits
-- Fruit Instances are weak keys: removed/replaced drops must not accumulate for the whole session.
local attempted = setmetatable({}, { __mode = "k" })
local espActive = false
local espGeneration = 0 -- invalidates scans and per-fruit workers from an older ESP session
local autoKick = function() end   -- replaced in SECTION 8

-- Things sitting directly in workspace that are never fruits
local SKIP_TOP = { map = true, npcs = true, _worldorigin = true, characters = true, enemies = true }

-- Fruits are direct children of workspace: dropped ones are Tools, spawned ones a Model called "Fruit "
local function looksLikeFruit(o)
    local c = o.ClassName
    if c == "Tool" then return true end
    if c ~= "Model" and c ~= "Part" and c ~= "MeshPart" then return false end
    local lname = o.Name:lower()
    if SKIP_TOP[lname] then return false end
    if c == "Model" and o:FindFirstChildOfClass("Humanoid") then return false end
    return nameIdentity(o.Name) ~= nil or lname:find("fruit", 1, true) ~= nil
end

local function getAdornee(o)
    if o:IsA("BasePart") then return o end
    if o:IsA("Tool") then
        return o:FindFirstChild("Handle") or o:FindFirstChildWhichIsA("BasePart", true)
    end
    if o:IsA("Model") then
        return o.PrimaryPart or o:FindFirstChildWhichIsA("BasePart", true)
    end
end

-- Waits for a fruit's parts to arrive: reacts to DescendantAdded instead of scanning the workspace
local function waitForAdornee(top, timeout, shouldContinue)
    local function active()
        return running and top.Parent ~= nil and (not shouldContinue or shouldContinue())
    end
    if not active() then return nil end
    local a = getAdornee(top)
    if a then return a end
    local conn = top.DescendantAdded:Connect(function()
        if active() and not a then a = getAdornee(top) end
    end)
    local ok, err = pcall(function()
        local t = 0
        while not a and t < timeout and active() do
            task.wait(0.05)
            t = t + 0.05
        end
    end)
    pcall(function() conn:Disconnect() end)
    if not ok then
        if active() and CONFIG.DEBUG then warn("[NextHub] Fruit-part wait failed: " .. tostring(err)) end
        return nil
    end
    if not active() then return nil end
    return a or getAdornee(top)
end

local function makeLabel(parent, textSize, height)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, 0, 0, height)
    l.BackgroundTransparency = 1
    l.Font = CONFIG.TEXT.FONT
    l.TextSize = textSize
    l.TextStrokeTransparency = 0
    l.TextXAlignment = Enum.TextXAlignment.Center
    l.Parent = parent
    return l
end

-- Whether a fruit's label should be visible right now (filter, master switch, render distance)
local function setVisible(info, dist)
    local show = CONFIG.ESP_ENABLED
        and CONFIG.SHOW_TIERS[info.tier] ~= false
        and (dist == nil or dist <= CONFIG.MAX_RENDER_DISTANCE)
    if info.shown ~= show then
        info.shown = show
        info.bb.Enabled = show
    end
end

-- (Re)draw name, colour, picture and layout for whatever the fruit is called now
local function applyIdentity(info)
    local E = CONFIG.ESP
    info.tier = tierOf(info.name, info.unknown)
    info.good = CONFIG.GOOD_TIERS[info.tier] == true

    -- the picture loads in the background; the label shows at once and the picture pops in when ready
    local pic
    if not info.unknown then
        pic = picForName(info.name, function()
            if info.bb and info.bb.Parent then applyIdentity(info) end
        end)
    end
    local picH = pic and E.PIC_SIZE or 0
    local showInfo = CONFIG.SHOW_ISLAND or CONFIG.SHOW_DISTANCE

    info.img.Visible = pic ~= nil
    if pic then info.img.Image = pic end
    info.img.Size = UDim2.fromOffset(E.PIC_SIZE, E.PIC_SIZE)
    info.img.Position = UDim2.new(0.5, -E.PIC_SIZE / 2, 0, 0)

    info.nameLabel.TextSize = CONFIG.TEXT.NAME_SIZE
    info.infoLabel.TextSize = CONFIG.TEXT.INFO_SIZE
    info.nameLabel.Text = info.name
    info.nameLabel.TextColor3 = CONFIG.COLORS[info.tier] or CONFIG.COLORS.Other
    info.nameLabel.Position = UDim2.fromOffset(0, picH)

    info.infoLabel.Visible = showInfo
    info.infoLabel.Position = UDim2.fromOffset(0, picH + E.NAME_HEIGHT)

    info.bb.Size = UDim2.fromOffset(E.WIDTH, picH + E.NAME_HEIGHT + (showInfo and E.INFO_HEIGHT or 0))
    info.lastText = nil -- forces the info line to redraw
end

local function createEsp(top, adornee, name, unknown)
    local E = CONFIG.ESP
    local info = { top = top, adornee = adornee, name = name, unknown = unknown, island = nearestIsland(adornee.Position) }

    local bb = Instance.new("BillboardGui")
    bb.Name = "NextHubESP"
    bb.Adornee = adornee
    bb.AlwaysOnTop = true
    bb.StudsOffset = Vector3.new(0, E.HEIGHT_ABOVE, 0)
    bb.MaxDistance = math.huge
    bb.Enabled = false
    bb.Parent = parentGui

    local img = Instance.new("ImageLabel")
    img.BackgroundTransparency = 1
    img.Parent = bb

    info.bb = bb
    info.img = img
    info.nameLabel = makeLabel(bb, CONFIG.TEXT.NAME_SIZE, E.NAME_HEIGHT)
    info.infoLabel = makeLabel(bb, CONFIG.TEXT.INFO_SIZE, E.INFO_HEIGHT)
    info.infoLabel.TextColor3 = CONFIG.COLORS.Info

    local ok, err = pcall(applyIdentity, info)
    if not ok then
        pcall(function() bb:Destroy() end)
        error(err)
    end
    return info
end

local function removeFruit(top)
    local info = Fruits[top]
    Fruits[top] = nil
    rejected[top] = nil
    attempted[top] = nil -- a re-added fruit instance is eligible again
    if info and info.bb then pcall(function() info.bb:Destroy() end) end
end

local function addFruit(top, generation)
    generation = generation or espGeneration
    if not espActive or generation ~= espGeneration or Fruits[top] or rejected[top] then return end
    local reservation = {} -- unique token; a late worker must not overwrite a newer session's result
    Fruits[top] = reservation

    task.spawn(function()
        local ok, err = pcall(function()
            local function valid()
                return running and espActive and espGeneration == generation
                    and Fruits[top] == reservation and top.Parent ~= nil
                    and top:IsDescendantOf(workspace)
            end

            local adornee = waitForAdornee(top, 2, function()
                return espActive and espGeneration == generation and Fruits[top] == reservation
            end)
            if not valid() or not adornee then
                if Fruits[top] == reservation then Fruits[top] = nil end
                if running and espActive and espGeneration == generation then rejected[top] = true end
                return
            end

            local name = nameIdentity(top.Name)
            if not name then
                local waited = 0
                while not meshReady and waited < 1.5 and valid() do
                    task.wait(0.1)
                    waited = waited + 0.1
                end
                if not valid() then
                    if Fruits[top] == reservation then Fruits[top] = nil end
                    return
                end
                name = resolveFruitName(top, adornee)
            end

            local unknown = false
            if not name then
                -- only things called "...Fruit" get an Unknown label; other dropped items are ignored
                if top.Name:lower():find("fruit", 1, true) then
                    name, unknown = unknownLabel(top, adornee), true
                    if CONFIG.DUMP_UNKNOWN then pcall(dumpFruit, top) end
                else
                    if Fruits[top] == reservation then Fruits[top] = nil end
                    if valid() then rejected[top] = true end
                    return
                end
            end
            if not valid() then
                if Fruits[top] == reservation then Fruits[top] = nil end
                return
            end

            local info = createEsp(top, adornee, canonName(name), unknown)
            if not valid() then
                if info and info.bb then pcall(function() info.bb:Destroy() end) end
                if Fruits[top] == reservation then Fruits[top] = nil end
                return
            end
            Fruits[top] = info
            log("Fruit found:", info.name, "| tier", info.tier, "| near", info.island)
            autoKick()
        end)
        if not ok then
            -- A failed worker must release only its own reservation; never erase a newer scan's result.
            if Fruits[top] == reservation then Fruits[top] = nil end
            if running and espActive and espGeneration == generation then
                warn("[NextHub] Fruit processing failed for " .. tostring(top.Name) .. ": " .. tostring(err))
            end
        end
    end)
end

local function refreshAll()
    local hrp = getHRP()
    for _, info in pairs(Fruits) do
        if info.bb then
            local d = hrp and (info.adornee.Position - hrp.Position).Magnitude or nil
            setVisible(info, d)
        end
    end
end

-- Redraw every label (after a setting that changes how labels look)
local function reapplyAll()
    for _, info in pairs(Fruits) do
        if info.bb then applyIdentity(info) end
    end
    refreshAll()
end

-- The info line: "Island | 842 studs"
local function infoText(info, dist)
    local parts = {}
    if CONFIG.SHOW_ISLAND then parts[#parts + 1] = info.island end
    if CONFIG.SHOW_DISTANCE then parts[#parts + 1] = formatDistance(dist) end
    return table.concat(parts, " | ")
end

-- Runs on the throttled timer (CONFIG.UPDATE_RATE). A label is only touched when its text changes.
local function updateLabels()
    local hrp = getHRP()
    local now = tick()
    for top, info in pairs(Fruits) do
        if info.bb then
            if not top:IsDescendantOf(workspace) or not info.adornee.Parent then
                removeFruit(top)
            else
                -- keep trying to name fruits that are still unknown (once a second, per fruit)
                if info.unknown and now - (info.lastCheck or 0) > 1 then
                    info.lastCheck = now
                    local r = nameIdentity(top.Name) or resolveFruitName(top, info.adornee)
                    if r then
                        info.name, info.unknown = canonName(r), false
                        applyIdentity(info)
                    end
                end
                if hrp then
                    local d = (info.adornee.Position - hrp.Position).Magnitude
                    setVisible(info, d)
                    if info.shown and info.infoLabel.Visible then
                        local text = infoText(info, d)
                        if text ~= info.lastText then
                            info.lastText = text
                            info.infoLabel.Text = text
                        end
                    end
                end
            end
        end
    end
end

-- Turn the ESP on: scan the existing fruits once (in the background), then follow the events
local function startESP()
    if espActive or not running then return end
    espActive = true
    espGeneration = espGeneration + 1
    local generation = espGeneration

    task.spawn(function()
        local kids = workspace:GetChildren()
        for i, o in ipairs(kids) do
            if not espActive or espGeneration ~= generation then return end
            if looksLikeFruit(o) then addFruit(o, generation) end
            if i % 40 == 0 then task.wait() end -- micro-yield
        end
    end)

    Conns.add("esp", workspace.ChildAdded:Connect(function(o)
        if espActive and espGeneration == generation and looksLikeFruit(o) then addFruit(o, generation) end
    end))
    Conns.add("esp", workspace.ChildRemoved:Connect(function(o)
        if espActive and espGeneration == generation and (Fruits[o] or rejected[o]) then removeFruit(o) end
    end))

    -- throttled label updates: not every frame, every CONFIG.UPDATE_RATE seconds
    local acc = 0
    Conns.add("esp", RunService.Heartbeat:Connect(function(dt)
        if not espActive or espGeneration ~= generation then return end
        acc = acc + dt
        if acc < CONFIG.UPDATE_RATE then return end
        acc = 0
        updateLabels()
    end))
end

-- Turn the ESP off: invalidate its workers, disconnect everything it uses and remove every label
local function stopESP()
    espActive = false
    espGeneration = espGeneration + 1
    Conns.clear("esp")
    local tops = {}
    for top in pairs(Fruits) do tops[#tops + 1] = top end
    for _, top in ipairs(tops) do removeFruit(top) end
    rejected = {}
end

--------------------------------------------------------------------------------
-- SECTION 8: TWEEN / WORLD WARP / AUTO COLLECT
--------------------------------------------------------------------------------
local buttons = {} -- the hub fills these in (SECTION 9)
local function setText(btn, text)
    if not btn then return end
    if type(btn) == "table" then btn.set(text) else btn.Text = text end
end

-- ---------- Tween ----------
local tweenState = {}

local function stopTween()
    if tweenState.tween then pcall(function() tweenState.tween:Cancel() end) end
    if tweenState.bv then pcall(function() tweenState.bv:Destroy() end) end
    Conns.clear("tween") -- disconnects the noclip loop and completion listeners
    tweenState = {}
    pcall(function() setText(buttons.tween, "Tween to Fruit") end)
end

-- Is this fruit one the user wants (filter + good-only setting)?
local function wanted(info)
    if not info.bb or not info.adornee or not info.adornee.Parent then return false end
    if CONFIG.AUTO_RESPECT_FILTER and CONFIG.SHOW_TIERS[info.tier] == false then return false end
    if CONFIG.AUTO_ONLY_GOOD and not info.good then return false end
    return true
end

-- good fruits first, then the nearest
local function pickTarget(hrp, skip)
    local bestKey, best, bestD
    for key, info in pairs(Fruits) do
        if wanted(info) and not (skip and skip[key]) then
            local d = (info.adornee.Position - hrp.Position).Magnitude
            local better = not best
                or (info.good and not best.good)
                or (info.good == best.good and d < bestD)
            if better then bestKey, best, bestD = key, info, d end
        end
    end
    return bestKey, best, bestD
end

local function startTween(forced)
    if not running then return false end
    local char = player.Character
    local hrp = getHRP()
    if not char or not hrp then return false end
    local target = forced
    if not target then
        local _, t = pickTarget(hrp)
        target = t
    end
    if not target then
        setText(buttons.tween, "No fruit found")
        task.delay(1.5, function()
            if running and not tweenState.tween then setText(buttons.tween, "Tween to Fruit") end
        end)
        return false
    end

    local bv = Instance.new("BodyVelocity")
    bv.Velocity = Vector3.zero
    bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    bv.Parent = hrp
    -- Store the force immediately so every later failure can clean it up.
    tweenState = { bv = bv }

    local ok, err = pcall(function()
        -- noclip: the character's parts are listed once, new parts are added by event
        local charParts = {}
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then charParts[#charParts + 1] = part end
        end
        Conns.add("tween", char.DescendantAdded:Connect(function(part)
            if part:IsA("BasePart") then charParts[#charParts + 1] = part end
        end))
        Conns.add("tween", RunService.Stepped:Connect(function()
            if not running then return end
            for _, part in ipairs(charParts) do
                if part.Parent then part.CanCollide = false end
            end
        end))

        if not target.adornee or not target.adornee.Parent then error("Fruit target disappeared before tween") end
        local goal = target.adornee.Position + Vector3.new(0, 3, 0)
        local dist = (goal - hrp.Position).Magnitude
        local duration = math.max(dist / CONFIG.TWEEN_SPEED, 0.05)
        local tw = TweenService:Create(hrp, TweenInfo.new(duration, Enum.EasingStyle.Linear),
            { CFrame = CFrame.new(goal) })
        tweenState.tween = tw

        -- Connect completion before Play; very short tweens can finish immediately.
        Conns.add("tween", tw.Completed:Connect(function(state)
            if tweenState.tween ~= tw then return end
            if state == Enum.PlaybackState.Completed and target.adornee and target.adornee.Parent then
                pcall(function()
                    firetouchinterest(hrp, target.adornee, 0)
                    firetouchinterest(hrp, target.adornee, 1)
                end)
            end
            stopTween()
        end))
        Conns.add("tween", target.adornee.AncestryChanged:Connect(function()
            if tweenState.tween == tw and not target.adornee.Parent then stopTween() end
        end))

        setText(buttons.tween, "Stop Tween")
        tw:Play()
    end)

    if not ok then
        warn("[NextHub] Tween setup failed: " .. tostring(err))
        stopTween()
        return false
    end
    return true
end
-- ---------- World Warp (Portal, key C) ----------
local function pressKey(key)
    VIM:SendKeyEvent(true, key, false, game)
    task.wait(0.05)
    VIM:SendKeyEvent(false, key, false, game)
end

local autoOn = CONFIG.AUTO_COLLECT == true
local autoToken = 0
local autoToggleApi

local function waitFor(cond, timeout, step, shouldContinue)
    local t = 0
    step = step or 0.1
    while t < timeout and running and (not shouldContinue or shouldContinue()) do
        local r = cond()
        if r then return r end
        task.wait(step)
        t = t + step
    end
    if not running or (shouldContinue and not shouldContinue()) then return nil end
    return cond()
end

local function equipPortal(shouldContinue)
    if not running or (shouldContinue and not shouldContinue()) then return false end
    local char = player.Character
    if not char then return false end
    for _, t in ipairs(char:GetChildren()) do
        if t:IsA("Tool") and t.Name:find("Portal") then return true end
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local backpack = player:FindFirstChildOfClass("Backpack") or player:FindFirstChild("Backpack")
    if not backpack or not hum then return false end
    for _, t in ipairs(backpack:GetChildren()) do
        if t:IsA("Tool") and t.Name:find("Portal") then
            if shouldContinue and not shouldContinue() then return false end
            hum:EquipTool(t)
            local equipped = waitFor(function()
                local held = char:FindFirstChildWhichIsA("Tool")
                return held ~= nil and held.Name:find("Portal") ~= nil
            end, 1.5, 0.05, shouldContinue)
            return equipped == true
        end
    end
    return false
end

local function guiVisible(g)
    local cur = g
    while cur and cur:IsA("GuiObject") do
        if not cur.Visible then return false end
        cur = cur.Parent
    end
    return g.AbsoluteSize.X > 0
end

local function buttonLabel(b)
    if b:IsA("TextButton") and b.Text ~= "" then return b.Text end
    for _, d in ipairs(b:GetDescendants()) do
        if d:IsA("TextLabel") and d.Text ~= "" then return d.Text end
    end
    return b.Name
end

-- Finds the island's button in the World Warp menu. The PlayerGui is scanned once; after that
-- the wait listens for new buttons (DescendantAdded) instead of rescanning.
local function waitForWarpButton(island, timeout, quiet, shouldContinue)
    local want = norm(CONFIG.WARP_ALIASES[island] or island)
    if not running or (shouldContinue and not shouldContinue()) then return nil end
    local gui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", timeout)
    if not gui then return nil end
    local candidates = {}
    local function consider(d)
        if d:IsA("TextButton") or d:IsA("ImageButton") then candidates[#candidates + 1] = d end
    end
    for _, d in ipairs(gui:GetDescendants()) do consider(d) end
    local conn = gui.DescendantAdded:Connect(consider)

    local found
    local t = 0
    local scanOk, scanErr = pcall(function()
        while not found and running and (not shouldContinue or shouldContinue()) do
            for _, d in ipairs(candidates) do
                if d.Parent and guiVisible(d) then
                    local buttonText, name = norm(buttonLabel(d)), norm(d.Name)
                    if buttonText == want or name == want
                        or (#want > 3 and (buttonText:find(want, 1, true) or name:find(want, 1, true)
                        or (#buttonText > 3 and want:find(buttonText, 1, true)))) then
                        found = d
                        break
                    end
                end
            end
            if found or t >= timeout then break end
            task.wait(0.1)
            t = t + 0.1
        end
    end)
    pcall(function() conn:Disconnect() end)
    if not scanOk then
        if running and CONFIG.DEBUG then warn("[NextHub] World Warp button scan failed: " .. tostring(scanErr)) end
        return nil
    end

    if not found and running and (not shouldContinue or shouldContinue()) and CONFIG.DEBUG and not quiet then
        warn("[NextHub] World Warp button not found for: " .. island .. ". Visible buttons:")
        for _, d in ipairs(candidates) do
            if d.Parent and guiVisible(d) then print(buttonLabel(d) .. " [" .. d.Name .. "]") end
        end
    end
    return found
end

local function clickGui(b)
    local ok = pcall(function()
        firesignal(b.MouseButton1Click)
        firesignal(b.Activated)
    end)
    if ok then return end
    local c = b.AbsolutePosition + b.AbsoluteSize / 2 + GuiService:GetGuiInset()
    VIM:SendMouseButtonEvent(c.X, c.Y, 0, true, game, 0)
    task.wait(0.05)
    VIM:SendMouseButtonEvent(c.X, c.Y, 0, false, game, 0)
end

local lastWarp = 0

-- Returns true when the warp actually moved us. Waits for the menu and for the move
-- instead of using fixed delays, and tries again if the first attempt fails.
local function warpToIsland(island, shouldContinue)
    local function active()
        return running and (not shouldContinue or shouldContinue())
    end
    if not active() or not getHRP() then return false end
    if not equipPortal(active) then
        if active() then warn("[NextHub] Portal fruit could not be equipped; skipping the warp") end
        return false
    end

    local cooldownLeft = lastWarp + CONFIG.WARP_COOLDOWN - tick()
    while cooldownLeft > 0 and active() do
        task.wait(math.min(0.1, cooldownLeft))
        cooldownLeft = lastWarp + CONFIG.WARP_COOLDOWN - tick()
    end
    if not active() then return false end

    for attempt = 1, CONFIG.WARP_TRIES do
        if not active() then return false end
        local hrp = getHRP()
        if not hrp then return false end
        local startPos = hrp.Position
        pressKey(CONFIG.WARP_KEY)                       -- open World Warp
        local b = waitForWarpButton(island, 2.5, attempt < CONFIG.WARP_TRIES, active)
        if not active() then
            -- If cancellation happens while the menu is open, try to close it cleanly.
            pcall(pressKey, CONFIG.WARP_KEY)
            return false
        end
        if b then
            clickGui(b)
            lastWarp = tick()
            local moved = waitFor(function()
                local h = getHRP()
                return h and (h.Position - startPos).Magnitude > 150
            end, 6, 0.1, active)
            if moved and active() then
                task.wait(0.15)
                return active()
            end
        else
            if active() then pressKey(CONFIG.WARP_KEY) end -- close the menu and try again
            task.wait(0.3)
        end
    end
    return false
end

-- ---------- Auto Collect ----------
local autoRunning = false

-- Called whenever a fruit is added; the token cancels stale workers after quick off/on taps.
autoKick = function()
    if not autoOn or autoRunning or not running then return end
    autoRunning = true
    local workerToken = autoToken
    task.spawn(function()
        local ok, err = pcall(function()
            local function active()
                return autoOn and running and autoToken == workerToken
            end
            while active() do
                local hrp = getHRP()
                if not hrp then task.wait(0.5) continue end
                if not active() then break end

                local key, info, dist = pickTarget(hrp, attempted)
                if not info then break end
                attempted[key] = true

                if dist > CONFIG.WARP_MIN_DISTANCE and info.island and info.island ~= "Unknown" then
                    setText(buttons.auto, "Auto: warping...")
                    warpToIsland(info.island, active)
                end
                if not active() then break end
                if info.adornee and info.adornee.Parent then
                    setText(buttons.auto, "Auto: flying...")
                    startTween(info)
                    while tweenState.tween and active() do task.wait(0.1) end
                end
                if active() then task.wait(0.1) end
            end
        end)

        -- Always release the worker lock, even if a fruit, character, or executor call errors.
        autoRunning = false
        if not ok then
            warn("[NextHub] Auto Collect worker stopped after an error: " .. tostring(err))
            if autoOn and running and autoToken == workerToken then
                autoOn = false
                CONFIG.AUTO_COLLECT = false
                autoToken = autoToken + 1
                if autoToggleApi then pcall(function() autoToggleApi.Set(false, true) end) end
                setText(buttons.auto, "Paused after an error · toggle to retry")
                Settings.save()
            end
            return
        end

        if autoOn and running then
            if autoToken ~= workerToken then
                task.defer(autoKick)
            else
                setText(buttons.auto, "Auto Collect: ON")
            end
        end
    end)
end

--------------------------------------------------------------------------------
-- SECTION 8B: NEXT JOINER
--   "age"   mode: hops until a server has been running at least JOIN_MIN_HOURS
--   "fruit" mode: hops until a server has a fruit on the map
-- The server list comes from Roblox's public server API. It has no age or fruit information,
-- so each server is checked on arrival, and the state is saved so the hop continues after
-- every teleport (this needs autoexecute or a reload link, see Settings > Saving).
--------------------------------------------------------------------------------
local Joiner = { status = "Idle" }
local hopping = false
local hopToken = 0        -- identifies the current hop attempt, so timers from old attempts do nothing
local failStreak = 0      -- teleports refused in a row (drives the cooldown)
local cooldownUntil = 0   -- no new hop before this time
local lastTried           -- { jobId, placeId, fromApi } of the teleport that is in flight
local tokenFailures = 0   -- teleports refused with a "teleport token" error in a row

-- The PlaceId for a Sea: the one we actually saw there, otherwise the one in CONFIG.SEA_PLACE_IDS
local function seaPlaceId(sea)
    return CONFIG.SEA_LEARNED[tostring(sea)] or CONFIG.SEA_PLACE_IDS[sea]
end

-- "Sea 1" / "Sea 2" / "Sea 3" for a PlaceId, or nil if it isn't one we know
local function seaName(placeId)
    for sea = 1, 3 do
        if seaPlaceId(sea) == placeId or CONFIG.SEA_PLACE_IDS[sea] == placeId then return "Sea " .. sea end
    end
end

-- Island names that only exist in one Sea. Used to tell which Sea we are in when the PlaceId is unfamiliar.
local SEA_MARKERS = {
    [3] = { "porttown", "hydra", "greattree", "floatingturtle", "castleonthesea", "hauntedcastle", "tikioutpost", "seaoftreats" },
    [2] = { "kingdomofrose", "greenzone", "cursedship", "graveyard", "snowmountain", "hotandcold", "icecastle", "forgottenisland", "usoapp" },
    [1] = { "piratevillage", "marinefort", "middletown", "frozenvillage", "fountaincity", "colosseum", "skylands", "magmavillage", "underwatercity" },
}

local function detectSea()
    local origin = workspace:FindFirstChild("_WorldOrigin")
    local locs = origin and origin:FindFirstChild("Locations")
    if not locs then return nil end
    local names = {}
    for _, part in ipairs(locs:GetChildren()) do names[#names + 1] = norm(part.Name) end
    for _, sea in ipairs({ 3, 2, 1 }) do
        for _, n in ipairs(names) do
            for _, w in ipairs(SEA_MARKERS[sea]) do
                if n:find(w, 1, true) then return sea end
            end
        end
    end
end

-- Which Sea this server is in (1, 2 or 3), or nil if we can't tell
local function currentSea()
    for sea = 1, 3 do
        if seaPlaceId(sea) == game.PlaceId or CONFIG.SEA_PLACE_IDS[sea] == game.PlaceId then return sea end
    end
    return detectSea()
end

-- The PlaceId to use for BOTH the server list and the teleport.
-- Hopping inside the Sea you are in (or when the Sea can't be told) always uses game.PlaceId itself.
-- Only a different Target Sea uses that Sea's PlaceId.
local function targetPlaceId()
    local sea = CONFIG.JOIN_SEA
    if sea == 0 then return game.PlaceId end
    local here = currentSea()
    if not here or sea == here then return game.PlaceId end
    return seaPlaceId(sea) or game.PlaceId
end

-- Remember a JobId (most recent last). Only the last CONFIG.JOIN_VISITED_MAX are kept.
local function noteVisited(id)
    if type(id) ~= "string" or id == "" then return end
    local list = CONFIG.JOIN_VISITED
    for i = #list, 1, -1 do
        if list[i] == id then table.remove(list, i) end
    end
    list[#list + 1] = id
    while #list > CONFIG.JOIN_VISITED_MAX do table.remove(list, 1) end
end

-- PlaceId as plain digits. (tostring turns a 15-digit number into 1.0011733112309e+14, so %d is used.)
local function pidKey(placeId)
    return ("%d"):format(placeId)
end

-- A real JobId looks like 8-4-4-4-12 hex characters (36 in total)
local function validJobId(id)
    return type(id) == "string" and #id >= 30 and #id <= 40 and id:match("^[%x%-]+$") ~= nil
end

-- After a refused teleport (full, closed or invalid server) wait a little longer each time:
-- hop delay x2, x4, x8 ... up to 30 seconds. `minSeconds` raises the floor (Roblox flood limits).
local function startCooldown(minSeconds, fast)
    if fast then -- a full server: try the next one almost at once, and count it as half a failure
        failStreak = failStreak + 0.5
        cooldownUntil = tick() + 0.5
        return 0.5
    end
    failStreak = failStreak + 1
    local wait = math.max(minSeconds or 0, math.min(30, CONFIG.JOIN_HOP_DELAY * 2 ^ failStreak))
    cooldownUntil = tick() + wait
    return wait
end

local function setStatus(text)
    Joiner.status = text
    log("Next Joiner:", text)
    if Joiner.onStatus then pcall(Joiner.onStatus, text) end
end

local function modeChanged()
    if Joiner.onChange then pcall(Joiner.onChange) end
end

local function formatAge(seconds)
    seconds = math.max(0, seconds)
    return math.floor(seconds / 3600) .. "h " .. math.floor((seconds % 3600) / 60) .. "m"
end

local notifyUI
local function notify(text)
    if notifyUI then
        local ok, shown = pcall(notifyUI, text)
        if ok and shown then return end
    end
    pcall(function()
        StarterGui:SetCore("SendNotification", { Title = "Next Joiner", Text = text, Duration = 10 })
    end)
end

local function httpRequest()
    return (syn and syn.request) or (http and http.request) or http_request or request
end

-- GET a URL (headers are optional)
local function httpGet(url, headers)
    local req = httpRequest()
    if req then
        local ok, res = pcall(req, { Url = url, Method = "GET", Headers = headers })
        if ok and res and res.StatusCode == 200 then return res.Body end
        return nil, (ok and res) and res.StatusCode or nil
    end
    local ok, body = pcall(function() return game:HttpGet(url) end)
    if ok then return body end
end

-- POST a table as JSON; true when the server answered 200
local function httpPostJson(url, tbl, headers)
    local req = httpRequest()
    if not req then return false, "no request function" end
    headers = headers or {}
    headers["Content-Type"] = "application/json"
    local ok, res = pcall(req, { Url = url, Method = "POST", Headers = headers, Body = HttpService:JSONEncode(tbl) })
    if ok and res and res.StatusCode == 200 then return true end
    return false, (ok and res) and res.StatusCode or "request failed"
end

-- ---------- the shared server list (worker.js) ----------
local function apiBase()
    return (CONFIG.API_URL:gsub("/+$", ""))
end

local function apiConfigured()
    return CONFIG.API_URL ~= "" and CONFIG.API_KEY ~= ""
end

-- servers that scanner accounts have reported. The answer is reused for 8 seconds, so trying
-- the next candidate after a failed join doesn't download the list again.
local listCache = { key = nil, t = 0, list = nil }

local function apiServers(kind, placeId)
    local key = table.concat({ kind, pidKey(placeId or game.PlaceId), tostring(CONFIG.JOIN_GOOD_ONLY),
        tostring(CONFIG.JOIN_MIN_HOURS) }, "|")
    if listCache.key == key and listCache.list and tick() - listCache.t < 8 then return listCache.list end

    local q = ("/servers?placeId=%d&kind=%s&limit=40&key=%s"):format(
        placeId or game.PlaceId, kind, HttpService:UrlEncode(CONFIG.API_KEY))
    if kind == "fruit" and CONFIG.JOIN_GOOD_ONLY then q = q .. "&tier=good" end
    if kind == "age" then q = q .. "&minAge=" .. math.floor(CONFIG.JOIN_MIN_HOURS * 3600) end
    local body, code = httpGet(apiBase() .. q)
    if not body then return nil, code end
    local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
    if ok and type(data) == "table" and type(data.servers) == "table" then
        listCache = { key = key, t = tick(), list = data.servers }
        return data.servers
    end
    return nil, "bad answer"
end

-- does a listed server match the Target fruit filter? (fruit name, tier or island contains the text)
local function matchesTarget(sv)
    local want = CONFIG.JOIN_TARGET_FRUIT:lower()
    if want == "" then return true end
    if type(sv.fruits) ~= "table" then return false end
    for _, f in ipairs(sv.fruits) do
        local hay = (tostring(f.name) .. " " .. tostring(f.tier) .. " " .. tostring(f.island)):lower()
        if hay:find(want, 1, true) then return true end
    end
    return false
end

-- The newest listed server that passes every filter and that we haven't visited lately
local function apiPick(kind, placeId)
    local list, err = apiServers(kind, placeId)
    if not list then
        setStatus("Server list unavailable (" .. tostring(err) .. ")")
        return nil
    end
    local tried = { [game.JobId] = true }
    for _, id in ipairs(CONFIG.JOIN_VISITED) do tried[id] = true end

    local ok = {}
    for _, sv in ipairs(list) do
        if type(sv.jobId) == "string" and not tried[sv.jobId] then
            local players = type(sv.players) == "number" and sv.players or nil
            local full = players ~= nil and type(sv.max) == "number" and players >= sv.max - 1
            local tooMany = CONFIG.JOIN_MAX_PLAYERS > 0 and players ~= nil and players > CONFIG.JOIN_MAX_PLAYERS
            local tooOld = CONFIG.JOIN_MAX_REPORT_AGE > 0 and type(sv.reportedSecondsAgo) == "number"
                and sv.reportedSecondsAgo > CONFIG.JOIN_MAX_REPORT_AGE
            if not full and not tooMany and not tooOld and (kind ~= "fruit" or matchesTarget(sv)) then
                ok[#ok + 1] = sv
            end
        end
    end
    table.sort(ok, function(a, b) -- newest report first
        return (a.reportedSecondsAgo or 1e9) < (b.reportedSecondsAgo or 1e9)
    end)
    local sv = ok[1]
    if not sv then return nil end
    local first = type(sv.fruits) == "table" and sv.fruits[1]
    local what = first and (tostring(first.name) .. " on " .. tostring(first.island)) or ""
    return sv.jobId, what
end

local SERVER_HOSTS = { "games.roblox.com", "games.roproxy.com" }

-- Picks a random public server we haven't tried yet that still has room
local function pickRandomServer(placeId)
    placeId = placeId or game.PlaceId
    local tried = { [game.JobId] = true }
    for _, id in ipairs(CONFIG.JOIN_VISITED) do tried[id] = true end

    local candidates, cursor = {}, nil
    for _ = 1, 3 do -- up to 3 pages of 100 servers
        local body
        for _, host in ipairs(SERVER_HOSTS) do
            local url = ("https://%s/v1/games/%d/servers/Public?sortOrder=Asc&limit=100"):format(host, placeId)
            if cursor then url = url .. "&cursor=" .. cursor end
            local b, code = httpGet(url)
            if b then body = b break end
            if code == 429 then setStatus("Roblox is rate limiting the server list, waiting...") task.wait(3) end
        end
        if not body then break end
        local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
        if not ok or type(data) ~= "table" or type(data.data) ~= "table" then break end
        for _, sv in ipairs(data.data) do
            if type(sv.id) == "string" and not tried[sv.id]
                and type(sv.playing) == "number" and type(sv.maxPlayers) == "number"
                and sv.playing < sv.maxPlayers - 1
                and (CONFIG.JOIN_MAX_PLAYERS == 0 or sv.playing <= CONFIG.JOIN_MAX_PLAYERS) then
                candidates[#candidates + 1] = sv.id
            end
        end
        cursor = data.nextPageCursor
        if not cursor or #candidates >= 60 then break end
    end
    if #candidates == 0 then return nil end
    return candidates[math.random(#candidates)]
end

-- The server to hop to: the shared list first (when it is set up), otherwise a random one
local function pickServer(placeId)
    placeId = placeId or targetPlaceId()
    local mode = CONFIG.JOIN_MODE
    if CONFIG.JOIN_USE_API and apiConfigured() and (mode == "fruit" or mode == "age" or mode == "best") then
        setStatus("Scanning...")
        local id, what = apiPick(mode == "age" and "age" or "fruit", placeId)
        if id then
            CONFIG.JOIN_FROM_API = true
            if what ~= "" then setStatus("From the list: " .. what) end
            return id
        end
        if not CONFIG.JOIN_API_FALLBACK then
            CONFIG.JOIN_FROM_API = false
            setStatus("Nothing on the list yet, waiting...")
            return nil
        end
        setStatus("Nothing on the list matches your filters, hopping at random...")
    end
    CONFIG.JOIN_FROM_API = false
    return pickRandomServer(placeId)
end

-- Teleports into one specific server. `placeId` must be the Sea that server belongs to
-- (it defaults to the Sea chosen in the hub). Returns ok, error.
-- TeleportToPlaceInstance gets exactly three arguments: placeId, jobId, player (no TeleportOptions).
local function teleportTo(jobId, placeId)
    placeId = placeId or targetPlaceId()
    if type(placeId) ~= "number" then return false, "invalid PlaceId" end
    if not validJobId(jobId) then return false, "invalid server id" end
    print(("[Next Joiner] TeleportToPlaceInstance(%s, \"%s\", %s)"):format(pidKey(placeId), jobId, player.Name))
    return pcall(function()
        TeleportService:TeleportToPlaceInstance(placeId, jobId, player)
    end)
end

-- Joins a server of that place chosen by Roblox: no JobId involved. Exactly two arguments.
local function teleportRandom(placeId)
    placeId = placeId or targetPlaceId()
    print(("[Next Joiner] Teleport(%s, %s)  (Roblox picks the server)"):format(pidKey(placeId), player.Name))
    return pcall(function()
        TeleportService:Teleport(placeId, player)
    end)
end

-- Joining through the game's own remotes. The game's server does the teleport itself, so no
-- client-side teleport token is needed. (Remote names and arguments come from how Blox Fruits scripts
-- usually do it; the console shows exactly what is sent and what the game answers.)
local SEA_TRAVEL = { [1] = "TravelMain", [2] = "TravelDressrosa", [3] = "TravelZou" }
local onTeleportRefused -- defined below; called when any kind of join is refused

local function browserRemote()
    return ReplicatedStorage:FindFirstChild("__ServerBrowser")
end

-- The browser only reaches servers of the Sea we are standing in
local function canUseBrowser(placeId)
    return CONFIG.JOIN_USE_BROWSER and placeId == game.PlaceId and browserRemote() ~= nil
end

-- Join one server through the server browser. Runs on its own thread, because InvokeServer waits
-- for the game's answer and the teleport may start before it arrives.
local function gameJoin(jobId)
    local remote = browserRemote()
    if not remote then return false, "__ServerBrowser not found" end
    if not validJobId(jobId) then return false, "invalid server id" end
    print(("[Next Joiner] __ServerBrowser(\"teleport\", \"%s\")"):format(jobId))
    task.spawn(function()
        local ok, res = pcall(function()
            if remote:IsA("RemoteFunction") then return remote:InvokeServer("teleport", jobId) end
            remote:FireServer("teleport", jobId)
        end)
        print("[Next Joiner] __ServerBrowser answered:", ok, tostring(res))
        local text = tostring(res):lower()
        if not ok then
            if onTeleportRefused then onTeleportRefused(nil, "server browser: " .. tostring(res)) end
        elseif res == false or text:find("full") or text:find("not found") or text:find("invalid") or text:find("unable") then
            -- the game answered, but with a refusal
            if onTeleportRefused then onTeleportRefused(nil, text:find("full") and "server full" or ("server browser: " .. tostring(res))) end
        end
    end)
    return true
end

-- Travel to another Sea with the game's own travel remote (the game signs this teleport too)
local function travelToSea(sea)
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local commF = remotes and remotes:FindFirstChild("CommF_")
    local arg = SEA_TRAVEL[sea]
    if not (commF and arg) then return false, "travel remote not found" end
    print(("[Next Joiner] CommF_(\"%s\")  (travel to Sea %d)"):format(arg, sea))
    task.spawn(function()
        local ok, res = pcall(function() return commF:InvokeServer(arg) end)
        print("[Next Joiner] travel answered:", ok, tostring(res))
        if not ok and onTeleportRefused then onTeleportRefused(nil, "travel: " .. tostring(res)) end
    end)
    return true
end

-- Join a specific server: through the game's server browser when that is possible,
-- otherwise with TeleportToPlaceInstance. Returns ok, error.
local function joinServer(jobId, placeId)
    if canUseBrowser(placeId) then
        local ok, err = gameJoin(jobId)
        if ok then return true end
        print("[Next Joiner] server browser not usable (" .. tostring(err) .. "), using TeleportToPlaceInstance")
    end
    return teleportTo(jobId, placeId)
end

-- the first fruit on this server that matches what the user asked for
local function findFruit()
    local want = CONFIG.JOIN_TARGET_FRUIT:lower()
    for _, info in pairs(Fruits) do
        if info.bb and (not CONFIG.JOIN_GOOD_ONLY or info.good) then
            if want == "" then return info end
            local hay = (info.name .. " " .. info.tier .. " " .. tostring(info.island)):lower()
            if hay:find(want, 1, true) then return info end
        end
    end
end

local function finish(text, keepVisited)
    CONFIG.JOIN_MODE = "off"
    CONFIG.JOIN_HOPS = 0
    CONFIG.JOIN_FROM_API = false
    hopping = false
    failStreak, cooldownUntil, lastTried, tokenFailures = 0, 0, nil, 0
    hopToken = hopToken + 1
    Settings.flush()
    setStatus(text)
    modeChanged()
end

function Joiner.stop(text)
    finish(text or "Stopped")
end

-- if Roblox never answers a teleport, back off and try again
local function armWatchdog()
    hopToken = hopToken + 1
    local my = hopToken
    task.delay(15, function()
        if my == hopToken and running and CONFIG.JOIN_MODE ~= "off" then
            hopping = false
            lastTried = nil
            local wait = startCooldown(0)
            setStatus(("No answer from Roblox. Next try in %ds..."):format(math.ceil(wait)))
            task.delay(wait, Joiner.hop)
        end
    end)
end

-- one hop: pick a server, remember it, save, teleport (with a cooldown when Roblox refuses)
function Joiner.hop()
    if hopping or not running or CONFIG.JOIN_MODE == "off" then return end
    if CONFIG.JOIN_MODE ~= "scan" and CONFIG.JOIN_HOPS >= CONFIG.JOIN_MAX_HOPS then
        finish("Stopped after " .. CONFIG.JOIN_MAX_HOPS .. " hops")
        notify("Next Joiner stopped: reached the hop limit")
        return
    end
    if CONFIG.JOIN_MODE ~= "scan" and not CONFIG.JOIN_KEEP_HOPPING and failStreak >= 5 then
        finish("Couldn't join a server after 5 tries. Click Join to try again")
        return
    end
    hopping = true

    -- still cooling down after a refused teleport
    local left = cooldownUntil - tick()
    if left > 0 then
        setStatus(("Cooling down for %ds..."):format(math.ceil(left)))
        task.wait(left)
        if not running or CONFIG.JOIN_MODE == "off" then
            hopping = false
            return
        end
    end

    local placeId = targetPlaceId() -- game.PlaceId inside the same Sea; the list and the teleport share it

    -- The Target Sea is a different Sea: travel there with the game's own remote first,
    -- then keep hopping inside it once the script starts again over there.
    if CONFIG.JOIN_USE_BROWSER and CONFIG.JOIN_SEA ~= 0 and placeId ~= game.PlaceId then
        local ok, err = travelToSea(CONFIG.JOIN_SEA)
        if ok then
            CONFIG.JOIN_HOPS = CONFIG.JOIN_HOPS + 1
            Settings.flush()
            queueReload()
            lastTried = nil
            setStatus(("Traveling to Sea %d..."):format(CONFIG.JOIN_SEA))
            armWatchdog()
            return
        end
        print("[Next Joiner] can't travel with the game's remote (" .. tostring(err) .. "), using a normal teleport")
    end

    local useBrowser = canUseBrowser(placeId)

    -- This place refused a join-by-JobId before ("teleport token") and the game's browser isn't
    -- available: let Roblox pick the server
    if CONFIG.JOIN_JOBID_BLOCKED[pidKey(placeId)] and not useBrowser then
        CONFIG.JOIN_HOPS = CONFIG.JOIN_HOPS + 1
        CONFIG.JOIN_FROM_API = false
        Settings.flush()
        queueReload()
        lastTried = nil
        setStatus(("Hop %d: joining %s (Roblox picks the server)..."):format(CONFIG.JOIN_HOPS, seaName(placeId) or "this Sea"))
        local ok, err = teleportRandom(placeId)
        if not ok then
            hopping = false
            local wait = startCooldown(0)
            setStatus(("Teleport error (%s). Next try in %ds..."):format(tostring(err), math.ceil(wait)))
            task.delay(wait, Joiner.hop)
            return
        end
        armWatchdog()
        return
    end

    setStatus("Scanning...")
    local jobId = pickServer(placeId)
    if not jobId or not running or CONFIG.JOIN_MODE == "off" then
        hopping = false
        if CONFIG.JOIN_MODE ~= "off" and running then
            setStatus("No servers found, trying again in 5s...")
            task.delay(5, Joiner.hop)
        end
        return
    end

    CONFIG.JOIN_HOPS = CONFIG.JOIN_HOPS + 1
    noteVisited(jobId) -- never picked again while it is among the last 20
    Settings.flush() -- the next server reads this file
    queueReload()

    lastTried = { jobId = jobId, placeId = placeId, fromApi = CONFIG.JOIN_FROM_API, kind = "hop" }
    setStatus(("Joining %s...  (%s%s)"):format(jobId:sub(1, 8), seaName(placeId) or "this Sea",
        CONFIG.JOIN_FROM_API and ", from the list" or ""))

    local ok, err = joinServer(jobId, placeId)
    if not ok then
        -- the call itself failed (bad id, blocked, already teleporting): back off and try another
        hopping = false
        lastTried = nil
        local wait = startCooldown(0)
        setStatus(("Teleport error (%s). Next try in %ds..."):format(tostring(err), math.ceil(wait)))
        task.delay(wait, Joiner.hop)
        return
    end
    armWatchdog()
end

local function hopAfterDelay()
    task.spawn(function()
        task.wait(CONFIG.JOIN_HOP_DELAY)
        Joiner.hop()
    end)
end

-- A server from the list turned out to have nothing (or refused us): tell the list so nobody
-- else wastes a hop. With no arguments it means the server we are standing in.
function Joiner.markGone(jobId, placeId, fromApi)
    if fromApi == nil then fromApi = CONFIG.JOIN_FROM_API end
    if not fromApi or not apiConfigured() then return end
    CONFIG.JOIN_FROM_API = false
    task.spawn(function()
        httpPostJson(apiBase() .. "/gone", { jobId = jobId or game.JobId, placeId = placeId or game.PlaceId },
            { ["x-key"] = CONFIG.API_KEY })
    end)
end

-- Scanner: send what this server has to the shared list
function Joiner.report()
    if CONFIG.API_URL == "" or CONFIG.API_WRITE_KEY == "" then
        setStatus("The scanner needs the API link and the scanner key (Joiner tab)")
        return
    end
    local fruits = {}
    for _, info in pairs(Fruits) do
        if info.bb then fruits[#fruits + 1] = { n = info.name, t = info.tier, i = info.island } end
    end
    local age = workspace.DistributedGameTime
    local base = {
        jobId = game.JobId, placeId = game.PlaceId, age = math.floor(age),
        players = #Players:GetPlayers(), max = Players.MaxPlayers,
    }
    local sent = 0
    local function send(kind, list)
        local body = {}
        for k, v in pairs(base) do body[k] = v end
        body.kind = kind
        body.fruits = list
        local ok, err = httpPostJson(apiBase() .. "/report", body, { ["x-key"] = CONFIG.API_WRITE_KEY })
        if ok then sent = sent + 1 else setStatus("Report failed (" .. tostring(err) .. ")") end
    end
    if #fruits > 0 then send("fruit", fruits) end
    if age >= CONFIG.SCAN_AGE_HOURS * 3600 then send("age", fruits) end
    CONFIG.SCAN_REPORTED = CONFIG.SCAN_REPORTED + sent
    setStatus(("Scanned %d servers, %d reports sent"):format(CONFIG.JOIN_HOPS + 1, CONFIG.SCAN_REPORTED))
end

-- Look at the server we are in right now and decide: stop here, or hop on
function Joiner.evaluate()
    if not running then return end
    local mode = CONFIG.JOIN_MODE
    if mode == "age" then
        local age = workspace.DistributedGameTime
        if age < 5 then
            task.wait(1.5) -- the time can read 0 for a moment right after joining
            if not running or CONFIG.JOIN_MODE ~= mode then return end
            age = workspace.DistributedGameTime
        end
        if age >= CONFIG.JOIN_MIN_HOURS * 3600 then
            local text = "Found a server running " .. formatAge(age)
            finish(text)
            notify(text)
        else
            setStatus("This server is only " .. formatAge(age) .. " old, hopping...")
            Joiner.markGone()
            hopAfterDelay()
        end
    elseif mode == "fruit" or mode == "best" then
        startESP() -- fruit detection has to be running (labels stay hidden if ESP is switched off)
        setStatus("Looking for fruits here...")
        local deadline = tick() + CONFIG.JOIN_FRUIT_WAIT
        repeat
            local info = findFruit()
            if info then
                local text = "Fruit server: " .. info.name .. " | " .. info.island
                finish(text)
                notify(text)
                return
            end
            task.wait(0.4)
        until tick() > deadline or not running or CONFIG.JOIN_MODE ~= mode
        if running and CONFIG.JOIN_MODE == mode then
            setStatus("No fruit here, hopping...")
            Joiner.markGone()
            hopAfterDelay()
        end
    elseif mode == "scan" then
        startESP()
        setStatus("Scanning this server...")
        task.wait(CONFIG.JOIN_FRUIT_WAIT) -- let the fruits on the map register
        if not running or CONFIG.JOIN_MODE ~= "scan" then return end
        Joiner.report()
        hopAfterDelay()
    end
end

-- We arrived in a server we clicked Join for: look at it, report, and stop. No more hopping.
function Joiner.arrived(mode)
    if not running then return end
    if mode == "age" then
        local age = workspace.DistributedGameTime
        if age < 5 then
            task.wait(1.5) -- the time can read 0 for a moment right after joining
            if not running then return end
            age = workspace.DistributedGameTime
        end
        local text = "Joined a server running " .. formatAge(age)
        if age < CONFIG.JOIN_MIN_HOURS * 3600 then
            text = text .. " (under " .. CONFIG.JOIN_MIN_HOURS .. "h)"
            Joiner.markGone()
        end
        finish(text .. ". Click Join for another server")
    elseif mode == "fruit" or mode == "best" then
        startESP() -- fruit detection has to be running (labels stay hidden if ESP is switched off)
        setStatus("Looking for fruits here...")
        local deadline = tick() + CONFIG.JOIN_FRUIT_WAIT
        local info
        repeat
            info = findFruit()
            if info then break end
            task.wait(0.4)
        until tick() > deadline or not running
        if not running then return end
        if info then
            local text = "Fruit server: " .. info.name .. " | " .. info.island
            finish(text)
            notify(text)
        else
            Joiner.markGone() -- tell the shared list this one is empty
            finish("No fruit here (it may be gone). Click Join for another server")
        end
    end
end

function Joiner.start(mode)
    if not running then return end
    if not CONFIG.SAVE_SETTINGS then
        setStatus("Turn on 'Keep settings between servers' first (Settings > Saving)")
        return
    end
    if mode == "scan" and (CONFIG.API_URL == "" or CONFIG.API_WRITE_KEY == "") then
        setStatus("Fill in the API link and the scanner key first")
        return
    end
    CONFIG.JOIN_MODE = mode
    CONFIG.JOIN_HOPS = 0
    hopping = false
    failStreak, cooldownUntil, lastTried, tokenFailures = 0, 0, nil, 0
    Settings.flush()
    queueReload()
    modeChanged()
    if CONFIG.RELOAD_URL == "" then
        setStatus("Started. Hopping needs autoexecute or a reload link to continue after each hop")
    end
    if mode == "best" then
        task.spawn(Joiner.hop) -- Best server: no need to look at this server first, just go
    else
        task.spawn(Joiner.evaluate)
    end
end

-- one random hop, no checking (uses the Target Sea chosen in the hub)
function Joiner.joinRandom()
    if hopping or not running then return end
    task.spawn(function()
        if not running then return end
        hopping = true
        local placeId = targetPlaceId()
        if not running then hopping = false return end
        Settings.flush()
        queueReload()

        -- another Sea: travel there with the game's own remote
        if CONFIG.JOIN_USE_BROWSER and CONFIG.JOIN_SEA ~= 0 and placeId ~= game.PlaceId then
            local ok, err = travelToSea(CONFIG.JOIN_SEA)
            if not running then hopping = false return end
            if ok then
                setStatus(("Traveling to Sea %d..."):format(CONFIG.JOIN_SEA))
                task.delay(15, function() if running then hopping = false end end)
                return
            end
        end

        -- a place that refused JobId joins before, with no game browser to use: let Roblox pick the server
        if CONFIG.JOIN_JOBID_BLOCKED[pidKey(placeId)] and not canUseBrowser(placeId) then
            setStatus("Joining " .. (seaName(placeId) or "a server") .. " (Roblox picks the server)...")
            local ok, err = teleportRandom(placeId)
            if not running then hopping = false return end
            if not ok then setStatus("Teleport error (" .. tostring(err) .. ")") end
            task.delay(15, function() if running then hopping = false end end)
            return
        end

        setStatus("Looking for a server...")
        local jobId = pickServer(placeId)
        if not running then hopping = false return end
        if not jobId then
            hopping = false
            setStatus("No servers found")
            return
        end
        hopToken = hopToken + 1
        local my = hopToken
        lastTried = { jobId = jobId, placeId = placeId, fromApi = false, kind = "random" }
        setStatus("Joining " .. (seaName(placeId) or "a server") .. "...")
        local ok, err = joinServer(jobId, placeId)
        if not ok then
            hopping = false
            lastTried = nil
            setStatus("Teleport error (" .. tostring(err) .. ")")
            return
        end
        task.delay(15, function()
            if running and my == hopToken then hopping = false end
        end)
    end)
end

-- join one exact server; the Job ID has to belong to the Target Sea chosen in the hub
function Joiner.joinJob(id)
    id = tostring(id or ""):gsub("%s", "")
    if not validJobId(id) then
        setStatus("That doesn't look like a Job ID (it has 36 characters with dashes)")
        return
    end
    local placeId = targetPlaceId()
    Settings.flush()
    queueReload()

    -- the server is in another Sea: travel there first; the join happens as soon as the script
    -- starts over there (needs autoexecute or a reload link, like every hop)
    if CONFIG.JOIN_USE_BROWSER and CONFIG.JOIN_SEA ~= 0 and placeId ~= game.PlaceId then
        CONFIG.JOIN_PENDING = id
        Settings.flush()
        local ok, err = travelToSea(CONFIG.JOIN_SEA)
        if ok then
            setStatus(("Traveling to Sea %d, then joining %s..."):format(CONFIG.JOIN_SEA, id:sub(1, 8)))
            return
        end
        CONFIG.JOIN_PENDING = ""
        Settings.flush()
    end

    lastTried = { jobId = id, placeId = placeId, fromApi = false, kind = "job" }
    setStatus("Joining " .. id:sub(1, 8) .. " in " .. (seaName(placeId) or "this Sea") .. "...")
    local ok, err = joinServer(id, placeId)
    if not ok then setStatus("Teleport error (" .. tostring(err) .. ")") end
end

-- Forget which places refused JobId joins, so the next attempt tries a JobId join again
function Joiner.resetBlocked()
    CONFIG.JOIN_JOBID_BLOCKED = {}
    tokenFailures = 0
    Settings.save()
    setStatus("JobId joins will be tried again")
end

-- A join was refused (or its remote call failed). Back off and try another server; on a
-- "teleport token" error, switch to letting Roblox pick the server straight away.
onTeleportRefused = function(result, reason)
    if not running then return end
    hopping = false
    hopToken = hopToken + 1 -- cancels the 15s timer of the attempt that just failed
    local tried = lastTried
    lastTried = nil
    print(("[Next Joiner] Join refused: result=%s message=%s placeId=%s jobId=%s"):format(
        tostring(result), reason, tried and pidKey(tried.placeId) or "?", tried and tried.jobId or "?"))

    if reason:lower():find("token") then
        tokenFailures = tokenFailures + 1
        local pid = tried and tried.placeId or game.PlaceId
        CONFIG.JOIN_JOBID_BLOCKED[pidKey(pid)] = true -- remember it, so later hops skip the failing attempt
        Settings.save()
        if tried and tried.fromApi then Joiner.markGone(tried.jobId, pid, true) end

        -- immediately let Roblox pick a server (but not when the user asked for one exact Job ID)
        local hopMode = CONFIG.JOIN_MODE ~= "off"
        if running and tried and tried.kind ~= "job" and (hopMode or tried.kind == "random") then
            setStatus("Join by JobId was refused (teleport token). Letting Roblox pick the server...")
            local ok, err = teleportRandom(pid)
            if ok then
                if hopMode then
                    hopping = true
                    armWatchdog()
                end
            else
                local wait = startCooldown(0)
                setStatus(("Teleport error (%s). Next try in %ds..."):format(tostring(err), math.ceil(wait)))
                if hopMode then task.delay(wait, Joiner.hop) end
            end
        else
            setStatus("This place refused joining that exact server (teleport token)")
        end
        return
    end
    tokenFailures = 0

    if CONFIG.JOIN_MODE == "off" or not running then
        setStatus("Teleport failed: " .. reason)
        return
    end
    -- the server was full, closed or refused us: take it off the list, back off, try another
    if tried and tried.fromApi then Joiner.markGone(tried.jobId, tried.placeId, true) end
    local flooded = result == Enum.TeleportResult.Flooded or result == Enum.TeleportResult.IsTeleporting
    local full = result == Enum.TeleportResult.GameFull or reason:lower():find("full") ~= nil
    local wait = startCooldown(flooded and 10 or 0, full)
    if full then
        setStatus("Server full, trying next...")
    else
        setStatus(("Teleport refused (%s). Next try in %ds..."):format(reason, math.ceil(wait)))
    end
    task.delay(wait, Joiner.hop)
end

-- Called once at startup: listen for refused teleports
function Joiner.attach()
    if not running then return end
    -- anti-loop memory: what the previous server carried over (queue_on_teleport), plus the server we are in now
    local carried = env.NEXTHUB_VISITED
    if type(carried) == "table" then
        for _, id in ipairs(carried) do
            if validJobId(id) then noteVisited(id) end
        end
    end
    env.NEXTHUB_VISITED = nil
    noteVisited(game.JobId)
    Settings.save()

    Conns.add("joiner", TeleportService.TeleportInitFailed:Connect(function(plr, result, msg)
        if plr ~= player then return end
        onTeleportRefused(result, tostring(msg or result))
    end))
end

-- Forget the recent servers, so the joiner may pick them again (the server we are in stays remembered)
function Joiner.clearHistory()
    CONFIG.JOIN_VISITED = {}
    noteVisited(game.JobId)
    Settings.save()
    setStatus("Recent servers forgotten")
end

-- Remember which PlaceId this Sea really uses, so a wrong ID in CONFIG can never break hopping
function Joiner.learnSea()
    task.spawn(function()
        local sea
        for _ = 1, 20 do -- the island markers can take a moment to load
            sea = currentSea()
            if sea or not running then break end
            task.wait(0.5)
        end
        if not running then return end
        if sea and CONFIG.SEA_LEARNED[tostring(sea)] ~= game.PlaceId then
            CONFIG.SEA_LEARNED[tostring(sea)] = game.PlaceId
            log("Learned PlaceId", game.PlaceId, "for Sea", sea)
            Settings.save()
        end
    end)
end

function Joiner.resume()
    if CONFIG.JOIN_MODE == "off" and CONFIG.JOIN_PENDING == "" then return end
    task.spawn(function()
        task.wait(1.5) -- let the game and the first fruit scan settle
        if not running then return end

        -- a Job ID saved before traveling to this Sea: join it now
        if CONFIG.JOIN_PENDING ~= "" then
            local id = CONFIG.JOIN_PENDING
            CONFIG.JOIN_PENDING = ""
            Settings.flush()
            ReplicatedStorage:WaitForChild("__ServerBrowser", 10) -- the game's remotes can load late
            if not running then return end
            setStatus("Joining the saved server " .. id:sub(1, 8) .. "...")
            lastTried = { jobId = id, placeId = game.PlaceId, fromApi = false, kind = "job" }
            local ok, err = joinServer(id, game.PlaceId)
            if not ok then setStatus("Teleport error (" .. tostring(err) .. ")") end
            return
        end

        local mode = CONFIG.JOIN_MODE
        if mode == "scan" or CONFIG.JOIN_KEEP_HOPPING then
            -- scanner accounts (and "keep hopping") carry on to the next server
            if mode ~= "off" then Joiner.evaluate() end
        elseif mode == "age" or mode == "fruit" or mode == "best" then
            -- one click = one join: look at this server, report, and stop
            Joiner.arrived(mode)
        end
    end)
end

--------------------------------------------------------------------------------

--------------------------------------------------------------------------------
-- SECTION 9: NEXT GENERATION HUB UI - V3 QUANTUM-INSPIRED MONOCHROME LAYOUT
-- The original ESP / collection / Joiner engine above remains intact.
-- V3 refines the Home dashboard proportions, spacing and surface hierarchy.
--------------------------------------------------------------------------------
local hubGui
local activeHub

local function unloadAll(keepJoiner)
    if keepJoiner ~= true then CONFIG.JOIN_MODE = "off" end
    Settings.flush()
    running = false
    autoOn = false
    stopTween()
    stopESP()
    Conns.clear("islandesp")
    stopBerryESP()
    for inst in pairs(IslandMarkers) do removeIslandMarker(inst) end
    Conns.clearAll()

    if activeHub then
        if env.NextHubUI == activeHub then env.NextHubUI = nil end
        pcall(function() activeHub:Destroy() end)
        activeHub = nil
    elseif hubGui then
        pcall(function() hubGui:Destroy() end)
    end
    hubGui = nil

    if env.NextHubUnload == unloadAll then env.NextHubUnload = nil end
    log("Unloaded.")
end
env.NextHubUnload = unloadAll

local function CreateNextHubUI(Env)
Env = Env or {}

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local LocalizationService = game:GetService("LocalizationService")
local player = Players.LocalPlayer

--------------------------------------------------------------------------------
-- Theme
--------------------------------------------------------------------------------
local THEME = {
    -- Layered obsidian shell: avoid a single flat-black surface.
    Window = Color3.fromRGB(17, 17, 21),
    Header = Color3.fromRGB(25, 25, 31),
    Card = Color3.fromRGB(28, 28, 34),
    CardStroke = Color3.fromRGB(86, 88, 98),
    Row = Color3.fromRGB(42, 42, 49),
    RowHover = Color3.fromRGB(55, 55, 64),
    Input = Color3.fromRGB(19, 19, 24),
    Accent = Color3.fromRGB(184, 188, 198),
    AccentSoft = Color3.fromRGB(74, 76, 86),
    AccentBorder = Color3.fromRGB(190, 193, 201),
    Lavender = Color3.fromRGB(246, 247, 249), -- crisp white monochrome highlight
    Text = Color3.fromRGB(246, 247, 249),
    Muted = Color3.fromRGB(163, 166, 175),
    LabelOff = Color3.fromRGB(190, 193, 201),
    Dim = Color3.fromRGB(126, 130, 140),
    Green = Color3.fromRGB(225, 228, 235),
    Amber = Color3.fromRGB(204, 207, 214),
    Red = Color3.fromRGB(190, 193, 201),
    ToggleOff = Color3.fromRGB(48, 49, 57),
    KnobOff = Color3.fromRGB(150, 154, 163),
}
for k, v in pairs(Env.Theme or {}) do THEME[k] = v end

local FONT = {
    Regular = Enum.Font.Gotham,
    Medium = Enum.Font.GothamMedium,
    Bold = Enum.Font.GothamBold,
    Black = Enum.Font.GothamBlack,
}

-- Icons are plain glyphs. To use real icon images, pass Env.Icons = { Home = "rbxassetid://123", ... }
local ICONS = {
    Home = "⌂", ESP = "◎", Collect = "⊙", Teleport = "⇄", Farm = "⌁", ["Sub Farm"] = "⚔", ["Sea Event"] = "≈",
    Player = "◉", ["Dragon Update"] = "◇", Dungeon = "▣", Trials = "◌", Travel = "➤",
    ["Tiktok Shop"] = "▤", Misc = "▦", Webhook = "↗", Settings = "⚙",
    Search = "⌕", Save = "▣", Users = "♙", Gear = "⚙", Pin = "⌖", Eye = "◉", Clock = "◷",
    Shield = "◇", Crown = "♛", Discord = "◉", TikTok = "♪", Grid = "▦", Pulse = "∿", Chevron = "›",
}
for k, v in pairs(Env.Icons or {}) do ICONS[k] = v end

local BASE_W, BASE_H = 760, 440

--------------------------------------------------------------------------------
-- Small helpers
--------------------------------------------------------------------------------
local warnedGuiProperties = {}
local function new(class, props, parent)
    local inst = Instance.new(class)
    for k, v in pairs(props or {}) do
        local ok, err = pcall(function() inst[k] = v end)
        if not ok then
            local key = tostring(class) .. "." .. tostring(k)
            if not warnedGuiProperties[key] then
                warnedGuiProperties[key] = true
                warn("[Next Hub UI] Unsupported UI property " .. key .. ": " .. tostring(err))
            end
        end
    end
    if parent then inst.Parent = parent end
    return inst
end

local function corner(inst, r)
    return new("UICorner", { CornerRadius = UDim.new(0, r) }, inst)
end

local function stroke(inst, color, thickness, transparency)
    return new("UIStroke", { Color = color, Thickness = thickness or 1, Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, inst)
end

local function label(parent, props)
    local p = {
        BackgroundTransparency = 1, Font = FONT.Medium, TextSize = 13, TextColor3 = THEME.Text,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, Text = "",
    }
    for k, v in pairs(props or {}) do p[k] = v end
    return new("TextLabel", p, parent)
end

local function tween(inst, props, time, style)
    if not inst or not inst.Parent then return nil end
    local ok, result = pcall(function()
        local t = TweenService:Create(inst,
            TweenInfo.new(time or 0.18, style or Enum.EasingStyle.Quart, Enum.EasingDirection.Out), props)
        t:Play()
        return t
    end)
    if not ok then warn("[Next Hub UI] Tween failed: " .. tostring(result)) return nil end
    return result
end

local function safe(fn, ...)
    if type(fn) == "function" then
        local ok, err = pcall(fn, ...)
        if not ok then warn("[Next Hub UI] callback error: " .. tostring(err)) end
    end
end

local function noop() end

local function isImageIcon(icon)
    return type(icon) == "string" and (icon:find("rbxassetid://", 1, true) ~= nil or icon:find("rbxasset://", 1, true) ~= nil)
end

-- an icon is either a glyph (text) or an asset id (image); the result is `size` wide and tall
local function makeIcon(parent, icon, size, color, pos)
    icon = icon or ""
    if isImageIcon(icon) then
        return new("ImageLabel", { BackgroundTransparency = 1, Image = icon, ImageColor3 = color or THEME.Lavender,
            Size = UDim2.fromOffset(size, size), Position = pos or UDim2.new() }, parent)
    end
    return label(parent, { Text = icon, TextSize = size - 4, TextColor3 = color or THEME.Lavender, Font = FONT.Bold,
        TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromOffset(size, size), Position = pos or UDim2.new() })
end

-- Small number of large hex outlines: gives the shell texture without hundreds
-- of UI instances or the heavy full-window overlay that can hurt mobile executors.
local function addShellHexPattern(parent)
    local layer = new("Frame", { Name = "ShellTexture", Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1, BorderSizePixel = 0, Active = false }, parent)
    local centers = {
        { 42, 112 }, { 184, 52 }, { 342, 126 }, { 520, 56 }, { 690, 152 },
        { 118, 332 }, { 302, 360 }, { 496, 328 }, { 676, 376 },
    }
    local radius = 30
    for _, center in ipairs(centers) do
        local pts = {}
        for i = 0, 5 do
            local a = math.rad(60 * i - 30)
            pts[#pts + 1] = { center[1] + math.cos(a) * radius, center[2] + math.sin(a) * radius }
        end
        for i = 1, 6 do
            local a, b = pts[i], pts[(i % 6) + 1]
            local dx, dy = b[1] - a[1], b[2] - a[2]
            new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset((a[1] + b[1]) / 2, (a[2] + b[2]) / 2),
                Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), 1), Rotation = math.deg(math.atan2(dy, dx)),
                BackgroundColor3 = Color3.fromRGB(113, 116, 126), BackgroundTransparency = 0.965,
                BorderSizePixel = 0, Active = false }, layer)
        end
    end
    return layer
end

--------------------------------------------------------------------------------
-- Embedded pictures (decoded in the background; only when the executor can load local files)
--------------------------------------------------------------------------------
local function luaDecode(s)
    local B = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local lookup = {}
    for i = 1, #B do lookup[B:byte(i)] = i - 1 end
    s = s:gsub("[^%w%+/]", "")
    local out, n = {}, 0
    for i = 1, #s, 4 do
        local a, b, c, d = s:byte(i, i + 3)
        local v = (lookup[a] or 0) * 262144 + (lookup[b] or 0) * 4096 + (lookup[c] or 0) * 64 + (lookup[d] or 0)
        n = n + 1
        local chunk = string.char(math.floor(v / 65536) % 256)
        if c then chunk = chunk .. string.char(math.floor(v / 256) % 256) end
        if d then chunk = chunk .. string.char(v % 256) end
        out[n] = chunk
        if n % 3000 == 0 then task.wait() end -- micro-yield: never freezes a frame
    end
    return table.concat(out)
end

local decodeFn = Env.Decode or luaDecode
local canFiles = (writefile ~= nil) and (isfile ~= nil) and (getcustomasset ~= nil)
local FOLDER = Env.Folder or "NextHub"

-- calls done(assetId) on its own thread; nothing happens if the picture can't be loaded
local function loadImage(fileName, b64, done)
    if not canFiles or not b64 or b64 == "" then return end
    task.spawn(function()
        local id
        pcall(function()
            if makefolder and isfolder and not isfolder(FOLDER) then makefolder(FOLDER) end
            local path = FOLDER .. "/" .. fileName
            -- Always refresh the cached file: older builds may have left a stale or
            -- incomplete image at this path, which made the Home art disappear.
            writefile(path, decodeFn(b64))
            id = getcustomasset(path)
        end)
        if id then
            pcall(done, id)
        end
    end)
end

local ASSETS = {
    Logo = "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",
    Mascot = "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",
    Title = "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",
    Title = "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",
    Mascot = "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",
}
ASSETS.Logo = Env.Logo or ASSETS.Logo
ASSETS.Title = Env.Title or ASSETS.Title
ASSETS.Mascot = Env.Mascot or ASSETS.Mascot

--------------------------------------------------------------------------------
-- Classes
--------------------------------------------------------------------------------
local Hub, Tab, Section = {}, {}, {}
Hub.__index = Hub
Tab.__index = Tab
Section.__index = Section

local function formatTime(sec)
    sec = math.floor(sec)
    local h, m, s = math.floor(sec / 3600), math.floor((sec % 3600) / 60), sec % 60
    if h > 0 then return ("%dh %dm %ds"):format(h, m, s) end
    return ("%dm %ds"):format(m, s)
end

function Hub:_bind(signal, fn)
    if not self._alive or not signal or type(fn) ~= "function" then return nil end
    local c = signal:Connect(function(...)
        if not self._alive then return end
        local ok, err = pcall(fn, ...)
        if not ok then warn("[Next Hub] guarded callback: " .. tostring(err)) end
    end)
    self.Conns[#self.Conns + 1] = c
    return c
end

function Hub:_unbind(conn)
    if not conn then return end
    pcall(function() conn:Disconnect() end)
    for i = #self.Conns, 1, -1 do
        if self.Conns[i] == conn then table.remove(self.Conns, i) break end
    end
    if self.CameraViewportConn == conn then self.CameraViewportConn = nil end
end

-- Input-end connections are short-lived; remove them from the hub registry as soon as
-- the matching pointer ends so repeated drags/touches do not grow the registry forever.
function Hub:_bindInputEnd(input, fn)
    if not self._alive or not input or type(fn) ~= "function" then return nil end
    local conn
    conn = input.Changed:Connect(function()
        if input.UserInputState ~= Enum.UserInputState.End
            and input.UserInputState ~= Enum.UserInputState.Cancel then return end
        if conn then self:_unbind(conn) end
        if not self._alive then return end
        local ok, err = pcall(fn)
        if not ok then warn("[Next Hub] input-end callback: " .. tostring(err)) end
    end)
    self.Conns[#self.Conns + 1] = conn
    return conn
end

function Hub:_newBindingBucket()
    local bucket = {}
    self.ConnectionBuckets[#self.ConnectionBuckets + 1] = bucket
    return bucket
end

function Hub:_clearBindingBucket(bucket)
    if not bucket then return end
    for i = #bucket, 1, -1 do
        local conn = bucket[i]
        bucket[i] = nil
        pcall(function() conn:Disconnect() end)
    end
end

function Hub:_bindBucket(bucket, signal, fn)
    if not self._alive or not bucket or not signal or type(fn) ~= "function" then return nil end
    local conn = signal:Connect(function(...)
        if not self._alive then return end
        local ok, err = pcall(fn, ...)
        if not ok then warn("[Next Hub] guarded dynamic callback: " .. tostring(err)) end
    end)
    bucket[#bucket + 1] = conn
    return conn
end

-- hover colour for any gui object; dynamic controls may own their hover connections.
function Hub:_hover(inst, prop, normal, over, bucket)
    local bind = bucket and function(signal, fn) return self:_bindBucket(bucket, signal, fn) end
        or function(signal, fn) return self:_bind(signal, fn) end
    bind(inst.MouseEnter, function() tween(inst, { [prop] = over }, 0.14) end)
    bind(inst.MouseLeave, function() tween(inst, { [prop] = normal }, 0.14) end)
end

--------------------------------------------------------------------------------
-- Window: header, tab strip, body, floating button
--------------------------------------------------------------------------------
local function fitScale()
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1000, 600)
    return math.clamp(math.min((vp.X - 24) / BASE_W, (vp.Y - 24) / BASE_H), 0.45, 1.2)
end

function Hub.new(opts)
    opts = opts or {}
    local self = setmetatable({}, Hub)
    self.Opts = opts
    self._alive = true
    self._homeBuildStarted = false
    self._homeBuildComplete = false
    self._homeBuildToken = 0
    self.Callbacks = setmetatable(opts.Callbacks or {}, { __index = function() return noop end })
    self.Conns, self.Tabs, self.TabByName = {}, {}, {}
    self.ConnectionBuckets = {}
    self.TransparencyCache = setmetatable({}, { __mode = "k" })
    self.Registry = {}     -- rows the search box can filter
    self.RealToggles = {}  -- toggles that are real features (listed under "Active Functions")
    self.Pins = {}         -- pinned controls
    self.Started = os.clock()
    self.Visible = true
    self.Title = opts.Title or "Next Hub"

    local parent = opts.Parent
    if not parent then
        local ok, ui = pcall(function() return gethui and gethui() end)
        parent = (ok and ui) or game:GetService("CoreGui")
    end
    local gui = new("ScreenGui", { Name = "NextHubNextGeneration", ResetOnSpawn = false, IgnoreGuiInset = true,
        DisplayOrder = 60, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, parent)
    self.Gui = gui

    -- Use a plain Frame for reliable descendant rendering on mobile executors.
    local root = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(BASE_W, BASE_H), BackgroundColor3 = THEME.Window,
        BackgroundTransparency = 0, BorderSizePixel = 0, Visible = true }, gui)
    corner(root, 18)
    stroke(root, THEME.CardStroke, 1.5, 0.18)
    new("UIGradient", { Rotation = 90, Color = ColorSequence.new(
        Color3.fromRGB(31, 31, 38), Color3.fromRGB(16, 16, 20)) }, root)
    self.ShellPattern = addShellHexPattern(root)
    self.Root = root
    self.BaseScale = fitScale()
    self.Scale = new("UIScale", { Scale = self.BaseScale * 0.94 }, root)

    local function clampFloatingControls(vp)
        -- UIScale changes AbsoluteSize too; use the unscaled design dimensions here
        -- so the scale is applied exactly once when clamping the window.
        local scale = self.BaseScale or fitScale()
        local halfW = (BASE_W * scale) / 2
        local halfH = (BASE_H * scale) / 2
        local x = math.clamp(self.Root.Position.X.Offset + (self.Root.Position.X.Scale * vp.X),
            halfW + 4, math.max(halfW + 4, vp.X - halfW - 4))
        local y = math.clamp(self.Root.Position.Y.Offset + (self.Root.Position.Y.Scale * vp.Y),
            halfH + 4, math.max(halfH + 4, vp.Y - halfH - 4))
        self.Root.Position = UDim2.fromOffset(x, y)

        -- The minimized pill is outside the scaled window, so clamp it separately.
        if self.Fab and self.Fab.Parent then
            local fw, fh = self.Fab.AbsoluteSize.X, self.Fab.AbsoluteSize.Y
            local fx = math.clamp(self.Fab.Position.X.Offset + self.Fab.Position.X.Scale * vp.X,
                4, math.max(4, vp.X - fw - 4))
            local fy = math.clamp(self.Fab.Position.Y.Offset + self.Fab.Position.Y.Scale * vp.Y,
                4, math.max(4, vp.Y - fh - 4))
            self.Fab.Position = UDim2.fromOffset(fx, fy)
        end
    end

    local function bindViewportCamera(cam)
        if self.CameraViewportConn then self:_unbind(self.CameraViewportConn) end
        if not cam then return end
        self.CameraViewportConn = self:_bind(cam:GetPropertyChangedSignal("ViewportSize"), function()
            self.BaseScale = fitScale()
            if self.Scale then self.Scale.Scale = self.Visible and self.BaseScale or self.BaseScale * 0.94 end
            clampFloatingControls(cam.ViewportSize)
        end)
    end
    bindViewportCamera(workspace.CurrentCamera)
    self:_bind(workspace:GetPropertyChangedSignal("CurrentCamera"), function()
        local cam = workspace.CurrentCamera
        bindViewportCamera(cam)
        self.BaseScale = fitScale()
        if self.Scale then self.Scale.Scale = self.Visible and self.BaseScale or self.BaseScale * 0.94 end
        if cam then clampFloatingControls(cam.ViewportSize) end
    end)

    -- header: title + subtitle (left), tab pills (centre), utility icons (right)
    local header = new("Frame", { Size = UDim2.new(1, 0, 0, 55), BackgroundTransparency = 1, Active = true }, root)
    self.Header = header
    local headerRule = new("Frame", { Position = UDim2.new(0, 18, 1, -1), Size = UDim2.new(1, -36, 0, 1),
        BackgroundColor3 = THEME.CardStroke, BackgroundTransparency = 0.72, BorderSizePixel = 0 }, header)

    label(header, { Text = self.Title, Font = FONT.Black, TextSize = 18, Position = UDim2.fromOffset(22, 11),
        Size = UDim2.fromOffset(190, 24) })
    local sub = label(header, { Font = FONT.Regular, TextSize = 12, Position = UDim2.fromOffset(22, 36),
        Size = UDim2.fromOffset(190, 18), RichText = true })
    sub.Text = ('<font color="rgb(220,223,230)">Blox Fruit</font><font color="rgb(150,154,164)"> · </font>'
        .. '<font color="rgb(205,208,215)">v.1.0</font><font color="rgb(150,154,164)"> · </font>'
        .. '<font color="rgb(166,170,180)">%s</font>'):format(os.date("%A"))

    self.TabStrip = new("ScrollingFrame", { Position = UDim2.fromOffset(214, 13), Size = UDim2.fromOffset(318, 38),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X,
        ClipsDescendants = true }, header)
    new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
        VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, self.TabStrip)

    -- search bar (replaces the tab strip while it is open)
    local searchFrame = new("Frame", { Position = UDim2.fromOffset(214, 16), Size = UDim2.fromOffset(318, 32),
        BackgroundColor3 = THEME.Input, Visible = false }, header)
    corner(searchFrame, 10)
    stroke(searchFrame, THEME.AccentBorder, 1, 0.45)
    label(searchFrame, { Text = ICONS.Search, TextSize = 13, Position = UDim2.fromOffset(10, 0),
        Size = UDim2.fromOffset(20, 32), TextXAlignment = Enum.TextXAlignment.Center })
    local searchBox = new("TextBox", { Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, -44, 1, 0),
        BackgroundTransparency = 1, PlaceholderText = "Search controls in this tab...", PlaceholderColor3 = THEME.Dim,
        Text = "", TextColor3 = THEME.Text, Font = FONT.Medium, TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false }, searchFrame)
    self.SearchFrame, self.SearchBox = searchFrame, searchBox
    self:_bind(searchBox:GetPropertyChangedSignal("Text"), function() self:_applySearch() end)

    local function iconButton(glyph, x)
        local b = new("TextButton", { Position = UDim2.fromOffset(x, 17), Size = UDim2.fromOffset(30, 30),
            BackgroundColor3 = THEME.Row, Text = glyph, TextSize = 14, TextColor3 = THEME.Lavender, Font = FONT.Bold,
            AutoButtonColor = false }, header)
        corner(b, 9)
        self:_hover(b, "BackgroundColor3", THEME.Row, THEME.RowHover)
        return b
    end
    local btnSearch = iconButton(ICONS.Search, 540)
    local btnSave = iconButton(ICONS.Save, 576)
    local btnUsers = iconButton(ICONS.Users, 612)
    local btnGear = iconButton(ICONS.Gear, 648)
    local btnMin = new("TextButton", { Position = UDim2.fromOffset(690, 17), Size = UDim2.fromOffset(28, 30),
        BackgroundTransparency = 1, Text = "—", TextSize = 15, TextColor3 = THEME.Muted, Font = FONT.Bold,
        AutoButtonColor = false }, header)
    local btnClose = new("TextButton", { Position = UDim2.fromOffset(722, 17), Size = UDim2.fromOffset(28, 30),
        BackgroundTransparency = 1, Text = "×", TextSize = 22, TextColor3 = THEME.Muted, Font = FONT.Bold,
        AutoButtonColor = false }, header)
    self:_hover(btnMin, "TextColor3", THEME.Muted, THEME.Text)
    self:_hover(btnClose, "TextColor3", THEME.Muted, THEME.Red)

    self:_bind(btnSearch.MouseButton1Click, function() self:_toggleSearch() end)
    self:_bind(btnSave.MouseButton1Click, function() safe(self.Callbacks.Save) end)
    self:_bind(btnUsers.MouseButton1Click, function() safe(self.Callbacks.Users) end)
    self:_bind(btnGear.MouseButton1Click, function()
        if self.TabByName["Settings"] then self:SelectTab("Settings") end
        safe(self.Callbacks.Settings)
    end)
    self:_bind(btnMin.MouseButton1Click, function() self:SetVisible(false) end)
    self:_bind(btnClose.MouseButton1Click, function()
        if opts.Callbacks and opts.Callbacks.Close then safe(opts.Callbacks.Close) else self:Destroy() end
    end)

    -- drag the window by its header (mouse or touch)
    local dragging, dragStart, startPos
    self:_bind(header.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging, dragStart, startPos = true, input.Position, root.Position
            self:_bindInputEnd(input, function() dragging = false end)
        end
    end)
    self:_bind(UIS.InputChanged, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - dragStart
            local camNow = workspace.CurrentCamera
            local vp = camNow and camNow.ViewportSize or Vector2.new(800, 600)
            local halfW, halfH = root.AbsoluteSize.X / 2, root.AbsoluteSize.Y / 2
            local cx = (startPos.X.Scale * vp.X) + startPos.X.Offset + d.X
            local cy = (startPos.Y.Scale * vp.Y) + startPos.Y.Offset + d.Y
            cx = math.clamp(cx, halfW + 4, math.max(halfW + 4, vp.X - halfW - 4))
            cy = math.clamp(cy, halfH + 4, math.max(halfH + 4, vp.Y - halfH - 4))
            root.Position = UDim2.fromOffset(cx, cy)
        end
    end)

    -- body: where the pages live
    self.Body = new("Frame", { Position = UDim2.fromOffset(14, 57), Size = UDim2.new(1, -28, 1, -69),
        BackgroundTransparency = 1, ClipsDescendants = true }, root)

    self:_buildFab()

    -- Scale-only entrance animation; no group-wide transparency dependency.
    tween(self.Scale, { Scale = self.BaseScale }, 0.3, Enum.EasingStyle.Quint)
    return self
end

-- draggable round button: a tap opens or hides the window
function Hub:_buildFab()
    local fab = new("TextButton", { Name = "NextHubToggle", Size = UDim2.fromOffset(204, 44),
        Position = UDim2.new(0, 14, 0.5, -22), BackgroundColor3 = THEME.Window, Text = "",
        AutoButtonColor = false, ZIndex = 50 }, self.Gui)
    corner(fab, 22)
    new("UIGradient", { Rotation = 90, Color = ColorSequence.new(
        Color3.fromRGB(38, 38, 46), Color3.fromRGB(18, 18, 23)) }, fab)
    stroke(fab, THEME.CardStroke, 1.2, 0.18)
    local logo = new("ImageLabel", { Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(7, 7),
        BackgroundTransparency = 1, ImageTransparency = 1, ZIndex = 51, Active = false }, fab)
    corner(logo, 15)
    label(fab, { Text = "NEXT HUB", Font = FONT.Black, TextSize = 10, TextColor3 = THEME.Text,
        Position = UDim2.fromOffset(43, 0), Size = UDim2.fromOffset(54, 44), ZIndex = 51 })
    new("Frame", { Position = UDim2.fromOffset(101, 10), Size = UDim2.fromOffset(1, 24),
        BackgroundColor3 = THEME.CardStroke, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 51 }, fab)
    self.FabFPS = label(fab, { Text = "FPS --", Font = FONT.Bold, TextSize = 9, TextColor3 = THEME.Muted,
        Position = UDim2.fromOffset(108, 0), Size = UDim2.fromOffset(39, 44), ZIndex = 51 })
    self.FabPing = label(fab, { Text = "PING --", Font = FONT.Bold, TextSize = 9, TextColor3 = THEME.Muted,
        Position = UDim2.fromOffset(149, 0), Size = UDim2.fromOffset(51, 44), ZIndex = 51 })
    self.Fab = fab
    loadImage("nh_logo_v1.png", ASSETS.Logo, function(id)
        if not logo.Parent then return end
        logo.Image = id
        tween(logo, { ImageTransparency = 0 }, 0.25)
    end)

    local dragging, moved, dragStart, startPos = false, false, nil, nil
    self:_bind(fab.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging, moved, dragStart, startPos = true, false, input.Position, fab.Position
            self:_bindInputEnd(input, function()
                dragging = false
                if not moved then self:SetVisible(not self.Visible) end
            end)
        end
    end)
    self:_bind(UIS.InputChanged, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - dragStart
            if d.Magnitude > 6 then moved = true end
            if moved then
                local camNow = workspace.CurrentCamera
                local vp = camNow and camNow.ViewportSize or Vector2.new(800, 600)
                local x = (startPos.X.Scale * vp.X) + startPos.X.Offset + d.X
                local y = (startPos.Y.Scale * vp.Y) + startPos.Y.Offset + d.Y
                x = math.clamp(x, 4, math.max(4, vp.X - fab.AbsoluteSize.X - 4))
                y = math.clamp(y, 4, math.max(4, vp.Y - fab.AbsoluteSize.Y - 4))
                fab.Position = UDim2.fromOffset(x, y)
            end
        end
    end)
end

function Hub:SetVisible(on)
    if self.Visible == on or not self.Root then return end
    self.Visible = on
    if on then
        self.Root.Visible = true
        self.Scale.Scale = self.BaseScale * 0.94
        tween(self.Scale, { Scale = self.BaseScale }, 0.25, Enum.EasingStyle.Quint)
    else
        tween(self.Scale, { Scale = self.BaseScale * 0.94 }, 0.2)
        task.delay(0.2, function()
            if self._alive and not self.Visible and self.Root then self.Root.Visible = false end
        end)
    end
end

function Hub:Destroy()
    if not self._alive then return end
    self._alive = false
    self.SwitchToken = (self.SwitchToken or 0) + 1
    self._homeBuildToken = (self._homeBuildToken or 0) + 1
    if self.ActiveUI and self.ActiveUI.MoreConn then
        pcall(function() self.ActiveUI.MoreConn:Disconnect() end)
        self.ActiveUI.MoreConn = nil
    end
    self.ActiveDrag, self.ActiveDragEnd = nil, nil
    for _, bucket in ipairs(self.ConnectionBuckets or {}) do self:_clearBindingBucket(bucket) end
    self.ConnectionBuckets = {}
    for _, c in ipairs(self.Conns) do pcall(function() c:Disconnect() end) end
    self.Conns = {}
    self.CameraViewportConn = nil
    self.TransparencyCache = nil
    if self.Gui then self.Gui:Destroy() end
    self.Gui, self.Root = nil, nil
end

-- Monochrome corner toasts with individual-element fades.
function Hub:Notify(message, title, duration)
    if not self.Gui then return false end
    if not self.ToastHolder or not self.ToastHolder.Parent then
        local holder = new("Frame", { Name = "NextHubToasts", AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -16, 0, 16), Size = UDim2.fromOffset(286, 226),
            BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 80, Active = false }, self.Gui)
        new("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Top, Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, holder)
        self.ToastHolder = holder
    end
    -- Keep the layout-managed slot stationary; animate the surface inside it.
    local existing = {}
    for _, child in ipairs(self.ToastHolder:GetChildren()) do
        if child.Name == "ToastSlot" then existing[#existing + 1] = child end
    end
    table.sort(existing, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
    if #existing >= 3 then existing[1]:Destroy() end

    self.ToastCounter = (self.ToastCounter or 0) + 1
    duration = math.clamp(tonumber(duration) or 4.5, 1.5, 12)
    local slot = new("Frame", { Name = "ToastSlot", Size = UDim2.fromOffset(276, 64),
        BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = self.ToastCounter, ZIndex = 80 }, self.ToastHolder)
    local toast = new("Frame", { Name = "Toast", Size = UDim2.fromOffset(276, 64),
        BackgroundColor3 = THEME.Card, BackgroundTransparency = 1, BorderSizePixel = 0,
        ZIndex = 81, Position = UDim2.fromOffset(24, 0) }, slot)
    corner(toast, 12)
    new("UIGradient", { Rotation = 90, Color = ColorSequence.new(
        Color3.fromRGB(43, 43, 51), Color3.fromRGB(24, 24, 30)) }, toast)
    local outline = stroke(toast, THEME.CardStroke, 1, 1)
    local accent = new("Frame", { Position = UDim2.fromOffset(0, 11), Size = UDim2.fromOffset(3, 42),
        BackgroundColor3 = THEME.AccentBorder, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 82 }, toast)
    local heading = label(toast, { Text = tostring(title or "NEXT HUB"), Font = FONT.Black, TextSize = 10,
        TextColor3 = THEME.Text, TextTransparency = 1, Position = UDim2.fromOffset(13, 8),
        Size = UDim2.new(1, -24, 0, 16), ZIndex = 83 })
    local body = label(toast, { Text = tostring(message or ""), Font = FONT.Regular, TextSize = 11,
        TextColor3 = THEME.Muted, TextTransparency = 1, TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(13, 27),
        Size = UDim2.new(1, -24, 0, 30), ZIndex = 83 })
    tween(toast, { Position = UDim2.fromOffset(0, 0), BackgroundTransparency = 0.04 }, 0.24, Enum.EasingStyle.Quint)
    tween(accent, { BackgroundTransparency = 0.12 }, 0.22)
    tween(outline, { Transparency = 0.40 }, 0.24)
    tween(heading, { TextTransparency = 0 }, 0.22)
    tween(body, { TextTransparency = 0 }, 0.22)
    task.delay(duration, function()
        if not slot.Parent then return end
        tween(toast, { Position = UDim2.fromOffset(24, 0), BackgroundTransparency = 1 }, 0.18, Enum.EasingStyle.Quint)
        tween(accent, { BackgroundTransparency = 1 }, 0.16)
        tween(outline, { Transparency = 1 }, 0.18)
        tween(heading, { TextTransparency = 1 }, 0.16)
        tween(body, { TextTransparency = 1 }, 0.16)
        task.delay(0.20, function() if slot.Parent then slot:Destroy() end end)
    end)
    return true
end

--------------------------------------------------------------------------------
-- Search (filters the controls of the tab you are on)
--------------------------------------------------------------------------------
function Hub:_toggleSearch()
    local open = not self.SearchFrame.Visible
    self.SearchFrame.Visible = open
    self.TabStrip.Visible = not open
    if open then
        self.SearchBox:CaptureFocus()
    else
        self.SearchBox.Text = ""
        self:_applySearch()
    end
end

function Hub:_applySearch()
    local q = (self.SearchBox and self.SearchBox.Text or ""):lower()
    for _, r in ipairs(self.Registry) do
        if r.tab == self.ActiveTab then
            r.frame.Visible = (q == "") or (r.key:find(q, 1, true) ~= nil)
        end
    end
end

--------------------------------------------------------------------------------
-- Tabs
--------------------------------------------------------------------------------
local function makeColumn(parent, order)
    local col = new("Frame", { Size = UDim2.new(0.5, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1, LayoutOrder = order }, parent)
    new("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }, col)
    return col
end

-- opts.Icon, opts.Hidden (no pill in the strip), opts.Custom (a bare page without the two columns)
function Hub:AddTab(name, opts)
    opts = opts or {}
    local tab = setmetatable({ Hub = self, Name = name, Hidden = opts.Hidden == true,
        Icon = opts.Icon or ICONS[name] or "◆", Counter = 0 }, Tab)

    local group = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        BorderSizePixel = 0, Visible = false }, self.Body)
    local scroll = new("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, ScrollBarImageColor3 = THEME.CardStroke, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y }, group)
    tab.Group, tab.Scroll = group, scroll

    if opts.Custom then
        tab.Page = scroll
    else
        local holder = new("Frame", { Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1 }, scroll)
        new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12),
            SortOrder = Enum.SortOrder.LayoutOrder }, holder)
        tab.Left, tab.Right = makeColumn(holder, 1), makeColumn(holder, 2)
        tab.Page = holder
    end

    self.Tabs[#self.Tabs + 1] = tab
    self.TabByName[name] = tab

    if not tab.Hidden then
        local glyph = isImageIcon(tab.Icon) and "" or (tab.Icon .. "  ")
        local pill = new("TextButton", { Size = UDim2.new(0, 0, 0, 32), AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = THEME.AccentSoft, BackgroundTransparency = 1, Text = glyph .. name, Font = FONT.Medium,
            TextSize = 13, TextColor3 = THEME.Muted, AutoButtonColor = false, LayoutOrder = #self.Tabs }, self.TabStrip)
        corner(pill, 10)
        new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, pill)
        local ring = stroke(pill, THEME.AccentBorder, 1, 1)
        local bar = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3),
            Size = UDim2.fromOffset(0, 2), BackgroundColor3 = THEME.Lavender, BackgroundTransparency = 1,
            BorderSizePixel = 0 }, pill)
        corner(bar, 1)
        tab.Pill, tab.Ring, tab.Bar = pill, ring, bar
        self:_bind(pill.MouseButton1Click, function() self:SelectTab(name) end)
        self:_bind(pill.MouseEnter, function()
            if self.ActiveTab ~= tab then tween(pill, { TextColor3 = THEME.Text }, 0.14) end
        end)
        self:_bind(pill.MouseLeave, function()
            if self.ActiveTab ~= tab then tween(pill, { TextColor3 = THEME.Muted }, 0.14) end
        end)
    end
    return tab
end

-- Do not tween every descendant on every tab switch. On mobile this creates
-- hundreds of short-lived Tween objects per transition and can starve UI rendering.
-- SelectTab performs the directional slide on the page container instead.
local function pageTransparencies(hub, page, entering)
    return
end

function Hub:SelectTab(name)
    if not self._alive or not self.Root then return end
    local tab = self.TabByName[name]
    if not tab or self.ActiveTab == tab then return end
    local prev = self.ActiveTab
    self.ActiveTab = tab
    self.SwitchToken = (self.SwitchToken or 0) + 1
    local my = self.SwitchToken
    local prevIndex, nextIndex = 0, 0
    for i, t in ipairs(self.Tabs) do
        if t == prev then prevIndex = i end
        if t == tab then nextIndex = i end
    end
    local direction = (nextIndex >= prevIndex) and 1 or -1

    for _, t in ipairs(self.Tabs) do
        if t.Pill then
            local on = (t == tab)
            tween(t.Pill, { BackgroundTransparency = on and 0.08 or 1,
                TextColor3 = on and THEME.Text or THEME.Muted }, 0.22, Enum.EasingStyle.Quint)
            tween(t.Ring, { Transparency = on and 0.38 or 1 }, 0.22)
            tween(t.Bar, { BackgroundTransparency = on and 0 or 1,
                Size = on and UDim2.fromOffset(22, 2) or UDim2.fromOffset(0, 2) }, 0.22, Enum.EasingStyle.Quint)
        end
    end

    -- Smoothly centre the selected tab, including when the strip is scrolled on mobile.
    task.defer(function()
        local pill, strip = tab.Pill, self.TabStrip
        if self._alive and my == self.SwitchToken and self.Root and pill and strip and pill.Parent and self.Scale then
            local rel = (pill.AbsolutePosition.X - strip.AbsolutePosition.X) / self.Scale.Scale + strip.CanvasPosition.X
            local target = math.max(0, rel - (strip.AbsoluteSize.X / self.Scale.Scale - pill.AbsoluteSize.X / self.Scale.Scale) / 2)
            tween(strip, { CanvasPosition = Vector2.new(target, 0) }, 0.2, Enum.EasingStyle.Quint)
        end
    end)

    if prev and prev.Group then
        tween(prev.Group, { Position = UDim2.fromOffset(-direction * 8, 0) }, 0.13, Enum.EasingStyle.Quint)
        pageTransparencies(self, prev.Group, false)
    end
    task.delay(prev and 0.17 or 0, function()
        if not self._alive or my ~= self.SwitchToken or not self.Root then return end
        for _, t in ipairs(self.Tabs) do
            if t ~= tab then
                t.Group.Visible = false
                t.Group.Position = UDim2.fromOffset(0, 0)
            end
        end
        tab.Group.Position = UDim2.fromOffset(direction * 12, 0)
        tab.Group.Visible = true
        pageTransparencies(self, tab.Group, true)
        tween(tab.Group, { Position = UDim2.fromOffset(0, 0) }, 0.22, Enum.EasingStyle.Quint)
        self:_applySearch()
    end)
end

--------------------------------------------------------------------------------
-- SECTION CONTROLS
--------------------------------------------------------------------------------
-- a pill switch: neutral silver track + crisp knob when ON, graphite track when OFF
local function makeSwitch(parent, state, w, h)
    w, h = w or 46, h or 24
    local sw = new("TextButton", { Size = UDim2.fromOffset(w, h), Text = "", AutoButtonColor = false,
        BackgroundColor3 = state and THEME.Accent or THEME.ToggleOff }, parent)
    corner(sw, h / 2)
    local ring = stroke(sw, THEME.AccentBorder, 1, state and 0.4 or 0.8)
    local k = h - 6
    local knob = new("Frame", { Size = UDim2.fromOffset(k, k), AnchorPoint = Vector2.new(0, 0.5), BorderSizePixel = 0,
        BackgroundColor3 = state and Color3.new(1, 1, 1) or THEME.KnobOff,
        Position = state and UDim2.new(1, -(k + 3), 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, sw)
    corner(knob, k / 2)
    local function set(on, animate)
        local pos = on and UDim2.new(1, -(k + 3), 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
        local track = on and THEME.Accent or THEME.ToggleOff
        local knobColor = on and Color3.new(1, 1, 1) or THEME.KnobOff
        if animate then
            tween(sw, { BackgroundColor3 = track }, 0.2)
            tween(knob, { Position = pos, BackgroundColor3 = knobColor }, 0.2, Enum.EasingStyle.Quint)
            tween(ring, { Transparency = on and 0.4 or 0.8 }, 0.2)
        else
            sw.BackgroundColor3, knob.Position, knob.BackgroundColor3 = track, pos, knobColor
            ring.Transparency = on and 0.4 or 0.8
        end
    end
    return sw, set
end

function Tab:Section(side, title, icon)
    local col = (side == "Right") and self.Right or self.Left
    if not col then error("this tab has no columns") end
    self.Counter = self.Counter + 1
    local card = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = THEME.Card,
        BackgroundTransparency = 0.12, BorderSizePixel = 0, LayoutOrder = self.Counter }, col)
    corner(card, 14)
    new("UIGradient", { Rotation = 90, Color = ColorSequence.new(
        Color3.fromRGB(39, 39, 47), Color3.fromRGB(25, 25, 31)) }, card)
    stroke(card, THEME.CardStroke, 1, 0.34)
    new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 10),
        PaddingBottom = UDim.new(0, 10) }, card)
    new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, card)

    local head = new("Frame", { Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, LayoutOrder = 0 }, card)
    local box = new("Frame", { Size = UDim2.fromOffset(30, 30), BackgroundColor3 = THEME.AccentSoft, BackgroundTransparency = 0.5 }, head)
    corner(box, 9)
    makeIcon(box, icon or "◆", 30, THEME.Lavender)
    label(head, { Text = title, Font = FONT.Bold, TextSize = 14, Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -42, 0, 30) })
    new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 42, 1, -2), Size = UDim2.new(1, -42, 0, 1),
        BackgroundColor3 = THEME.AccentBorder, BackgroundTransparency = 0.45, BorderSizePixel = 0 }, head)

    return setmetatable({ Hub = self.Hub, Tab = self, Body = card, Counter = 0 }, Section)
end

function Section:_next()
    self.Counter = self.Counter + 1
    return self.Counter
end

-- the shared row. opts: Height, RightW (space kept free on the right), Button (make the row clickable)
function Section:_row(text, desc, opts)
    opts = opts or {}
    local hasDesc = desc ~= nil and desc ~= ""
    local h = opts.Height or (hasDesc and 58 or 44)
    local row = new(opts.Button and "TextButton" or "Frame", { Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = THEME.Row,
        BackgroundTransparency = 0.1, BorderSizePixel = 0, LayoutOrder = self:_next() }, self.Body)
    if opts.Button then row.Text, row.AutoButtonColor = "", false end
    corner(row, 11)
    new("UIGradient", { Rotation = 90, Color = ColorSequence.new(
        Color3.fromRGB(44, 44, 53), Color3.fromRGB(33, 33, 40)) }, row)
    stroke(row, THEME.CardStroke, 1, 0.68)
    local rightW = opts.RightW or 0
    local title = label(row, { Text = text, Font = FONT.Bold, TextSize = 13, TextColor3 = opts.TitleColor or THEME.Text,
        Position = UDim2.fromOffset(14, hasDesc and 9 or 0), Size = UDim2.new(1, -(28 + rightW), 0, hasDesc and 18 or h),
        TextTruncate = Enum.TextTruncate.AtEnd })
    local d
    if hasDesc then
        d = label(row, { Text = desc, Font = FONT.Regular, TextSize = 11, TextColor3 = THEME.Muted,
            Position = UDim2.fromOffset(14, 28), Size = UDim2.new(1, -(28 + rightW), 0, 26), TextWrapped = true,
            TextYAlignment = Enum.TextYAlignment.Top })
    end
    self.Hub:_hover(row, "BackgroundColor3", THEME.Row, THEME.RowHover)
    local reg = self.Hub.Registry
    reg[#reg + 1] = { tab = self.Tab, frame = row, key = (text .. " " .. (desc or "")):lower() }
    return row, title, d
end

-- Toggle{ Label, Desc, Default, Callback(on), Stub }  ->  { Set(on, silent), Get(), Row }
function Section:Toggle(o)
    local row, title, descLabel = self:_row(o.Label, o.Desc, { RightW = 62 })
    local state = o.Default == true
    local sw, setVisual = makeSwitch(row, state)
    sw.AnchorPoint, sw.Position = Vector2.new(1, 0.5), UDim2.new(1, -12, 0.5, 0)
    title.TextColor3 = state and THEME.Text or THEME.LabelOff

    local api = { Row = row, Label = o.Label }
    function api.Get() return state end
    function api.SetLabel(t) title.Text = tostring(t) api.Label = tostring(t) end
    function api.SetDesc(t) if descLabel then descLabel.Text = tostring(t) end end
    function api.Set(v, silent)
        v = v == true
        if v == state then return end
        state = v
        setVisual(v, true)
        tween(title, { TextColor3 = v and THEME.Text or THEME.LabelOff }, 0.2)
        if not silent then safe(o.Callback, v) end
        self.Hub:_activeChanged()
        self.Hub:_refreshPins()
    end
    self.Hub:_bind(sw.MouseButton1Click, function() api.Set(not state) end)

    if not o.Stub then
        local list = self.Hub.RealToggles
        list[#list + 1] = api
        self.Hub:_activeChanged()
    end
    self.Hub:_makePinnable(row, { Kind = "toggle", Label = o.Label, Get = api.Get, Set = api.Set })
    return api
end

-- Expandable{Label, Desc, Default, Callback(on)} -> nested compact Section API.
-- The feature row remains a normal toggle; its child panel opens only while enabled.
function Section:Expandable(o)
    local panel
    local toggleApi = self:Toggle({
        Label = o.Label,
        Desc = o.Desc,
        Default = o.Default,
        Callback = function(on)
            if panel then panel.Visible = on end
            safe(o.Callback, on)
        end,
    })
    panel = new("Frame", {
        Name = "Expandable_" .. tostring(o.Label):gsub("%W", ""),
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = THEME.Card,
        BackgroundTransparency = 0.28,
        BorderSizePixel = 0,
        Visible = o.Default == true,
        LayoutOrder = self:_next(),
    }, self.Body)
    corner(panel, 10)
    stroke(panel, THEME.CardStroke, 1, 0.72)
    new("UIPadding", {
        PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8),
        PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8),
    }, panel)
    new("UIListLayout", {
        Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
    }, panel)
    local nested = setmetatable({ Hub = self.Hub, Tab = self.Tab, Body = panel, Counter = 0 }, Section)
    nested.ToggleApi = toggleApi
    return nested
end

-- Action{ Label, Desc, Callback }  (a row with a chevron)
function Section:Action(o)
    local row, title, descLabel = self:_row(o.Label, o.Desc, { RightW = 36, Button = true })
    label(row, { Text = ICONS.Chevron, Font = FONT.Bold, TextSize = 24, TextColor3 = THEME.AccentBorder,
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, -2), Size = UDim2.fromOffset(20, 28),
        TextXAlignment = Enum.TextXAlignment.Center })
    self.Hub:_bind(row.MouseButton1Click, function() safe(o.Callback) end)
    self.Hub:_makePinnable(row, { Kind = "action", Label = o.Label, Run = o.Callback })
    return {
        Row = row, Label = o.Label,
        SetLabel = function(t) title.Text = tostring(t) end,
        SetDesc = function(t) if descLabel then descLabel.Text = tostring(t) end end,
    }
end

-- Slider{ Label, Min, Max, Default, Step, Callback(value) }  ->  { Set(v, silent), Get() }
function Section:Slider(o)
    local min, max, step = o.Min or 0, o.Max or 100, o.Step or 1
    local value = math.clamp(o.Default or min, min, max)
    local row, title = self:_row(o.Label, nil, { Height = 64, RightW = 92 })
    title.Position, title.Size = UDim2.fromOffset(14, 9), UDim2.new(1, -112, 0, 28)

    local box = new("TextBox", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 9), Size = UDim2.fromOffset(70, 28),
        BackgroundColor3 = THEME.Input, Text = tostring(value), TextColor3 = THEME.AccentBorder, Font = FONT.Bold, TextSize = 13,
        ClearTextOnFocus = false }, row)
    corner(box, 9)
    stroke(box, THEME.CardStroke, 1, 0.3)

    local track = new("Frame", { Position = UDim2.fromOffset(14, 46), Size = UDim2.new(1, -28, 0, 10), BackgroundColor3 = THEME.Input,
        BorderSizePixel = 0 }, row)
    corner(track, 5)
    stroke(track, THEME.CardStroke, 1, 0.3)
    local fill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = THEME.Accent, BorderSizePixel = 0 }, track)
    corner(fill, 5)
    new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(160, 165, 176), Color3.fromRGB(225, 228, 235)) }, fill)
    local thumb = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(18, 18), Position = UDim2.new(0, 0, 0.5, 0),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 3 }, track)
    corner(thumb, 9)
    stroke(thumb, THEME.Accent, 4, 0)

    local hit = new("TextButton", { Position = UDim2.fromOffset(8, 36), Size = UDim2.new(1, -16, 0, 30), BackgroundTransparency = 1,
        Text = "", AutoButtonColor = false, ZIndex = 4 }, row)

    local api = { Row = row, Label = o.Label }
    local function paint(animate)
        local pct = (max == min) and 0 or (value - min) / (max - min)
        if animate then
            tween(fill, { Size = UDim2.new(pct, 0, 1, 0) }, 0.08)
            tween(thumb, { Position = UDim2.new(pct, 0, 0.5, 0) }, 0.08)
        else
            fill.Size, thumb.Position = UDim2.new(pct, 0, 1, 0), UDim2.new(pct, 0, 0.5, 0)
        end
        box.Text = tostring(value)
    end
    local function setValue(v, silent, animate)
        v = math.clamp(math.floor((v - min) / step + 0.5) * step + min, min, max)
        if v == value then return end
        value = v
        paint(animate)
        if not silent then safe(o.Callback, value) end
    end
    api.Get = function() return value end
    api.Set = function(v, silent) setValue(v, silent, true) end
    paint(false)

    local function fromX(x)
        local rel = math.clamp((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
        setValue(min + rel * (max - min), false, false)
    end
    local hub = self.Hub
    local scroll = self.Tab.Scroll
    hub:_ensureDrag()
    hub:_bind(hit.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            scroll.ScrollingEnabled = false -- the page must not scroll while the knob is dragged
            hub.ActiveDrag = function(i) fromX(i.Position.X) end
            hub.ActiveDragEnd = function() scroll.ScrollingEnabled = true end
            fromX(input.Position.X)
        end
    end)
    hub:_bind(box.FocusLost, function()
        local n = tonumber(box.Text)
        if n then setValue(n, false, true) else box.Text = tostring(value) end
    end)
    return api
end

function Hub:_ensureDrag()
    if self._dragReady then return end
    self._dragReady = true
    self:_bind(UIS.InputChanged, function(input)
        if self.ActiveDrag and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            self.ActiveDrag(input)
        end
    end)
    self:_bind(UIS.InputEnded, function(input)
        if self.ActiveDrag and (input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch) then
            local finish = self.ActiveDragEnd
            self.ActiveDrag, self.ActiveDragEnd = nil, nil
            if finish then finish() end
        end
    end)
end

-- Dropdown{ Label, Options, Default, Callback(value) }  ->  { Set(v, silent), Get(), SetOptions(list) }
function Section:Dropdown(o)
    local options = o.Options or {}
    local current = o.Default or options[1] or ""
    local holder = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = THEME.Row,
        BackgroundTransparency = 0.1, BorderSizePixel = 0, LayoutOrder = self:_next(), ClipsDescendants = true }, self.Body)
    corner(holder, 11)
    new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, holder)
    self.Hub:_hover(holder, "BackgroundColor3", THEME.Row, THEME.RowHover)

    local head = new("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, LayoutOrder = 1 }, holder)
    label(head, { Text = o.Label, Font = FONT.Bold, TextSize = 13, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -176, 1, 0),
        TextTruncate = Enum.TextTruncate.AtEnd })
    local pill = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(146, 30),
        BackgroundColor3 = THEME.Input, Text = "", AutoButtonColor = false }, head)
    corner(pill, 9)
    stroke(pill, THEME.CardStroke, 1, 0.3)
    local valueLabel = label(pill, { Text = tostring(current), Font = FONT.Bold, TextSize = 12, TextColor3 = THEME.AccentBorder,
        Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -34, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd })
    local arrows = label(pill, { Text = "▴\n▾", Font = FONT.Bold, TextSize = 9, TextColor3 = THEME.Lavender, LineHeight = 0.8,
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(14, 24),
        TextXAlignment = Enum.TextXAlignment.Center })

    local list = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
        LayoutOrder = 2, Visible = false }, holder)
    new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingBottom = UDim.new(0, 8) }, list)
    new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)

    local reg = self.Hub.Registry
    reg[#reg + 1] = { tab = self.Tab, frame = holder, key = o.Label:lower() }

    local api = { Row = holder, Label = o.Label }
    local optionConnections = self.Hub:_newBindingBucket()
    local open = false
    local function setOpen(v)
        open = v
        list.Visible = v
        tween(arrows, { TextColor3 = v and THEME.Text or THEME.Lavender }, 0.14)
    end
    local function choose(v, silent)
        current = v
        valueLabel.Text = tostring(v)
        if not silent then safe(o.Callback, v) end
    end
    local function rebuild()
        self.Hub:_clearBindingBucket(optionConnections)
        for _, c in ipairs(list:GetChildren()) do
            if c:IsA("TextButton") then c:Destroy() end
        end
        for i, opt in ipairs(options) do
            local b = new("TextButton", { Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = THEME.Input, BackgroundTransparency = 0.2,
                Text = tostring(opt), Font = FONT.Medium, TextSize = 12, TextColor3 = (opt == current) and THEME.Text or THEME.Muted,
                AutoButtonColor = false, LayoutOrder = i }, list)
            corner(b, 8)
            self.Hub:_hover(b, "BackgroundColor3", THEME.Input, THEME.AccentSoft, optionConnections)
            self.Hub:_bindBucket(optionConnections, b.MouseButton1Click, function()
                choose(opt)
                setOpen(false)
                rebuild()
            end)
        end
    end
    rebuild()
    self.Hub:_bind(pill.MouseButton1Click, function() setOpen(not open) end)
    function api.Get() return current end
    function api.Set(v, silent) choose(v, silent) rebuild() end
    function api.SetOptions(newList)
        options = newList or {}
        rebuild()
    end
    return api
end

-- Input{ Label, Placeholder, Default, OnConfirm(text), OnClear() }  ->  { GetText(), SetText(t) }
function Section:Input(o)
    local row = self:_row(o.Label, nil, { Height = 132 })
    local title = row:FindFirstChildWhichIsA("TextLabel")
    title.Position, title.Size = UDim2.fromOffset(14, 0), UDim2.new(1, -28, 0, 34)
    new("Frame", { Position = UDim2.fromOffset(14, 34), Size = UDim2.new(1, -28, 0, 1), BackgroundColor3 = THEME.AccentBorder,
        BackgroundTransparency = 0.7, BorderSizePixel = 0 }, row)
    local box = new("TextBox", { Position = UDim2.fromOffset(12, 44), Size = UDim2.new(1, -24, 0, 38), BackgroundColor3 = THEME.Input,
        Text = o.Default or "", PlaceholderText = o.Placeholder or "", PlaceholderColor3 = THEME.Dim, TextColor3 = THEME.Text,
        Font = FONT.Medium, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false }, row)
    corner(box, 11)
    stroke(box, THEME.CardStroke, 1, 0.3)
    new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, box)

    local confirm = new("TextButton", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -10), Size = UDim2.fromOffset(86, 30),
        BackgroundColor3 = THEME.Accent, Text = "Confirm", Font = FONT.Bold, TextSize = 12, TextColor3 = Color3.fromRGB(24, 24, 29),
        AutoButtonColor = false }, row)
    corner(confirm, 9)
    local clear = new("TextButton", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -106, 1, -10), Size = UDim2.fromOffset(72, 30),
        BackgroundColor3 = THEME.Input, Text = "Clear", Font = FONT.Bold, TextSize = 12, TextColor3 = THEME.Lavender,
        AutoButtonColor = false }, row)
    corner(clear, 9)
    stroke(clear, THEME.CardStroke, 1, 0.2)
    self.Hub:_hover(confirm, "BackgroundColor3", THEME.Accent, Color3.fromRGB(232, 235, 241))
    self.Hub:_hover(clear, "BackgroundColor3", THEME.Input, THEME.AccentSoft)
    self.Hub:_bind(confirm.MouseButton1Click, function() safe(o.OnConfirm, box.Text) end)
    self.Hub:_bind(clear.MouseButton1Click, function()
        box.Text = ""
        safe(o.OnClear)
    end)
    return { Row = row, GetText = function() return box.Text end, SetText = function(t) box.Text = tostring(t or "") end }
end

-- Label{ Label, Text }  ->  { SetText(t), SetLabel(t) }   (a status row)
function Section:Label(o)
    local row, title, desc = self:_row(o.Label, (o.Text ~= nil and o.Text ~= "") and o.Text or " ", {})
    return {
        Row = row,
        SetText = function(t) if desc then desc.Text = tostring(t) end end,
        SetLabel = function(t) title.Text = tostring(t) end,
    }
end

-- Info{ Label, Text }  ->  { SetText(t) }   (static text block)
function Section:Info(o)
    local row = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = THEME.Row,
        BackgroundTransparency = 0.1, BorderSizePixel = 0, LayoutOrder = self:_next() }, self.Body)
    corner(row, 11)
    new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 10),
        PaddingBottom = UDim.new(0, 10) }, row)
    new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, row)
    label(row, { Text = o.Label or "", Font = FONT.Bold, TextSize = 13, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 1 })
    local body = label(row, { Text = o.Text or "", Font = FONT.Regular, TextSize = 11, TextColor3 = THEME.Muted,
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 2 })
    return { Row = row, SetText = function(t) body.Text = tostring(t) end }
end

--------------------------------------------------------------------------------
-- Pinning (hover pin, right-click, or long-press) and the Active Functions list
--------------------------------------------------------------------------------
function Hub:_isPinned(key)
    for _, p in ipairs(self.Pins) do
        if p.Key == key then return true end
    end
    return false
end

function Hub:_makePinnable(row, spec)
    spec.Key = spec.Kind .. ":" .. spec.Label
    local pin = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -5, 0, 2), Size = UDim2.fromOffset(18, 18),
        BackgroundTransparency = 1, Text = ICONS.Pin, TextSize = 10, TextTransparency = 1, AutoButtonColor = false, ZIndex = 6 }, row)
    self:_bind(row.MouseEnter, function() tween(pin, { TextTransparency = 0.3 }, 0.14) end)
    self:_bind(row.MouseLeave, function() tween(pin, { TextTransparency = self:_isPinned(spec.Key) and 0.1 or 1 }, 0.14) end)
    self:_bind(pin.MouseButton1Click, function() self:_togglePin(spec) end)
    self:_bind(row.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton2 then
            self:_togglePin(spec)
        elseif input.UserInputType == Enum.UserInputType.Touch then
            local start, held = input.Position, true
            self:_bindInputEnd(input, function() held = false end)
            task.delay(0.6, function()
                if self._alive and row.Parent and held and (input.Position - start).Magnitude < 8 then
                    self:_togglePin(spec)
                end
            end)
        end
    end)
end

function Hub:_togglePin(spec)
    for i, p in ipairs(self.Pins) do
        if p.Key == spec.Key then
            table.remove(self.Pins, i)
            self:_refreshPins()
            return
        end
    end
    if #self.Pins < 12 then self.Pins[#self.Pins + 1] = spec end
    self:_refreshPins()
end

function Hub:_refreshPins()
    if not self.PinList then return end
    self.PinRowConnections = self.PinRowConnections or self:_newBindingBucket()
    self:_clearBindingBucket(self.PinRowConnections)
    for _, c in ipairs(self.PinList:GetChildren()) do
        if c:IsA("GuiObject") then c:Destroy() end
    end
    self.PinCount.Text = tostring(#self.Pins)
    self.PinEmpty.Visible = (#self.Pins == 0)
    for i, spec in ipairs(self.Pins) do
        local r = new("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = THEME.Row, BackgroundTransparency = 0.2,
            BorderSizePixel = 0, LayoutOrder = i }, self.PinList)
        corner(r, 8)
        label(r, { Text = spec.Label, Font = FONT.Medium, TextSize = 11, Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -56, 1, 0),
            TextTruncate = Enum.TextTruncate.AtEnd })
        if spec.Kind == "toggle" then
            local sw, setVisual = makeSwitch(r, spec.Get(), 32, 18)
            sw.AnchorPoint, sw.Position = Vector2.new(1, 0.5), UDim2.new(1, -6, 0.5, 0)
            self:_bindBucket(self.PinRowConnections, sw.MouseButton1Click, function()
                spec.Set(not spec.Get())
                setVisual(spec.Get(), true)
            end)
        else
            local go = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(24, 18),
                BackgroundTransparency = 1, Text = ICONS.Chevron, TextSize = 18, Font = FONT.Bold, TextColor3 = THEME.AccentBorder,
                AutoButtonColor = false }, r)
            self:_bindBucket(self.PinRowConnections, go.MouseButton1Click, function() safe(spec.Run) end)
        end
    end
end

function Hub:_activeChanged()
    if self._activePending then return end
    self._activePending = true
    task.defer(function()
        self._activePending = false
        if self._alive and self.Root then self:_refreshActive() end
    end)
end

--------------------------------------------------------------------------------
-- HOME dashboard (Quantum-inspired premium bento grid)
--------------------------------------------------------------------------------
-- faint honeycomb: each hexagon contributes 3 of its 6 edges, its neighbours supply the rest
local function buildHexPattern(parent, w, h, e)
    local hw, rowH = math.sqrt(3) * e, 1.5 * e
    local function edge(x1, y1, x2, y2)
        local dx, dy = x2 - x1, y2 - y1
        new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2),
            Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), 1), Rotation = math.deg(math.atan2(dy, dx)),
            BackgroundColor3 = THEME.Lavender, BackgroundTransparency = 0.93, BorderSizePixel = 0 }, parent)
    end
    task.spawn(function()
        local row, cy = 0, 0
        while cy < h + e and parent and parent.Parent do
            local cx = -hw + ((row % 2 == 1) and hw / 2 or 0)
            while cx < w + hw and parent and parent.Parent do
                edge(cx - hw / 2, cy - e / 2, cx, cy - e)
                edge(cx, cy - e, cx + hw / 2, cy - e / 2)
                edge(cx - hw / 2, cy - e / 2, cx - hw / 2, cy + e / 2)
                cx = cx + hw
            end
            row, cy = row + 1, cy + rowH
            task.wait() -- one row per frame keeps the boot smooth
        end
    end)
end

local function homeCard(parent, x, y, w, h)
    local shadow = new("Frame", { Position = UDim2.fromOffset(x, y + 3), Size = UDim2.fromOffset(w, h),
        BackgroundColor3 = Color3.fromRGB(0, 0, 0), BackgroundTransparency = 0.48, BorderSizePixel = 0 }, parent)
    corner(shadow, 17)
    local f = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = THEME.Card,
        BackgroundTransparency = 0, BorderSizePixel = 0 }, parent)
    corner(f, 17)
    new("UIGradient", { Rotation = 90, Color = ColorSequence.new(
        Color3.fromRGB(44, 44, 52), Color3.fromRGB(31, 31, 38)) }, f)
    stroke(f, THEME.CardStroke, 1, 0.55)
    new("Frame", { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -28, 0, 1),
        BackgroundColor3 = Color3.fromRGB(190, 193, 201), BackgroundTransparency = 0.90, BorderSizePixel = 0 }, f)
    return f
end

local function cardTitle(card, icon, text)
    makeIcon(card, icon, 22, THEME.Lavender, UDim2.fromOffset(10, 8))
    return label(card, { Text = text, Font = FONT.Bold, TextSize = 13, Position = UDim2.fromOffset(36, 8), Size = UDim2.new(1, -90, 0, 22) })
end

function Hub:_buildHome()
    local tab = self.TabByName["Home"]
    local canvas = new("Frame", { Size = UDim2.new(1, -6, 0, 370), BackgroundTransparency = 1 }, tab.Page)
    -- Subtle full-dashboard honeycomb, behind the bento cards.
    buildHexPattern(canvas, 760, 370, 34)
    local displayName = player and player.DisplayName or "Player"

    ----------------------------------------------------------------------------
    -- left column: Player Info + Credits
    ----------------------------------------------------------------------------
    local info = homeCard(canvas, 0, 0, 190, 176)
    cardTitle(info, ICONS.Player, "Player Info")
    local eye = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 7), Size = UDim2.fromOffset(26, 24),
        BackgroundTransparency = 1, Text = ICONS.Eye, TextSize = 14, TextColor3 = THEME.Muted, AutoButtonColor = false }, info)

    local avatar = new("ImageLabel", { Position = UDim2.fromOffset(12, 42), Size = UDim2.fromOffset(44, 44), BackgroundColor3 = THEME.Row,
        BorderSizePixel = 0 }, info)
    corner(avatar, 12)
    task.spawn(function()
        local ok, img = pcall(function()
            return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
        end)
        if ok and img and avatar.Parent then avatar.Image = img end
    end)
    local nameLabel = label(info, { Text = displayName, Font = FONT.Bold, TextSize = 13, Position = UDim2.fromOffset(64, 42),
        Size = UDim2.fromOffset(96, 20), TextTruncate = Enum.TextTruncate.AtEnd })
    label(info, { Text = "✔", Font = FONT.Bold, TextSize = 12, TextColor3 = THEME.AccentBorder, Position = UDim2.new(1, -26, 0, 42),
        Size = UDim2.fromOffset(16, 20), TextXAlignment = Enum.TextXAlignment.Center })
    label(info, { Text = ICONS.Crown .. "  Member", Font = FONT.Medium, TextSize = 11, TextColor3 = THEME.Amber,
        Position = UDim2.fromOffset(64, 66), Size = UDim2.fromOffset(110, 18) })

    local function statRow(y, icon, name, color)
        local r = new("Frame", { Position = UDim2.fromOffset(10, y), Size = UDim2.fromOffset(170, 24), BackgroundColor3 = THEME.Row,
            BackgroundTransparency = 1, BorderSizePixel = 0 }, info)
        label(r, { Text = icon .. "  " .. name, Font = FONT.Medium, TextSize = 11, TextColor3 = THEME.Muted,
            Position = UDim2.fromOffset(8, 0), Size = UDim2.new(0.5, 0, 1, 0) })
        return label(r, { Text = "", Font = FONT.Bold, TextSize = 11, TextColor3 = color or THEME.Text, TextXAlignment = Enum.TextXAlignment.Right,
            Position = UDim2.new(0.4, 0, 0, 0), Size = UDim2.new(0.6, -8, 1, 0) })
    end
    local playtime = statRow(108, ICONS.Clock, "Playtime", THEME.Text)
    local status = statRow(138, ICONS.Shield, "Status", THEME.Green)
    status.Text = "Ready"

    local hidden = false
    local greeting
    local function refreshName()
        local shown = hidden and "••••••••" or displayName
        nameLabel.Text = shown
        if greeting then
            greeting.Text = ('Welcome back, <font color="rgb(245,246,248)"><b>%s</b></font>'):format(hidden and "•••••••••" or displayName)
        end
        eye.TextColor3 = hidden and THEME.AccentBorder or THEME.Muted
    end
    self:_bind(eye.MouseButton1Click, function()
        hidden = not hidden
        refreshName()
    end)

    local credits = homeCard(canvas, 0, 184, 190, 186)
    cardTitle(credits, ICONS.Users, "Credits")
    local function creditRow(y, icon, title, sub, callback)
        local b = new("TextButton", { Position = UDim2.fromOffset(10, y), Size = UDim2.fromOffset(170, 50), BackgroundColor3 = THEME.Row,
            BackgroundTransparency = 0.1, BorderSizePixel = 0, Text = "", AutoButtonColor = false }, credits)
        corner(b, 11)
        self:_hover(b, "BackgroundColor3", THEME.Row, THEME.RowHover)
        local badge = new("Frame", { Position = UDim2.fromOffset(8, 7), Size = UDim2.fromOffset(36, 36), BackgroundColor3 = THEME.AccentSoft,
            BackgroundTransparency = 0.45, BorderSizePixel = 0 }, b)
        corner(badge, 10)
        makeIcon(badge, icon, 36, THEME.Lavender)
        label(b, { Text = title, Font = FONT.Bold, TextSize = 13, Position = UDim2.fromOffset(52, 7), Size = UDim2.new(1, -58, 0, 18) })
        label(b, { Text = sub, Font = FONT.Regular, TextSize = 11, TextColor3 = THEME.Muted, Position = UDim2.fromOffset(52, 25),
            Size = UDim2.new(1, -58, 0, 16) })
        self:_bind(b.MouseButton1Click, function() safe(callback) end)
    end
    creditRow(38, ICONS.Discord, "Discord", "Join Server", function() self.Callbacks.Discord() end)
    creditRow(94, ICONS.TikTok, "TikTok", "@nexthub", function() self.Callbacks.TikTok() end)
    label(credits, { Text = "Developed by Next Hub", Font = FONT.Medium, TextSize = 10, TextColor3 = THEME.Dim,
        AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -20, 0, 16),
        TextXAlignment = Enum.TextXAlignment.Center })

    ----------------------------------------------------------------------------
    -- right column: hero banner
    ----------------------------------------------------------------------------
    local banner = new("Frame", { Position = UDim2.fromOffset(200, 0), Size = UDim2.fromOffset(526, 95),
        BackgroundColor3 = Color3.fromRGB(32, 32, 39), BorderSizePixel = 0, ClipsDescendants = true }, canvas)
    corner(banner, 17)
    stroke(banner, THEME.CardStroke, 1, 0.35)
    new("UIGradient", { Rotation = 0, Color = ColorSequence.new(
        Color3.fromRGB(48, 48, 57), Color3.fromRGB(27, 27, 33)) }, banner)
    buildHexPattern(banner, 526, 95, 24)

    -- Ayaha custom-font test: install the bundled TTF through Kawaii's local asset API.
    -- The title remains readable in PermanentMarker if any file/font step fails.
    local titleFallback = label(banner, { RichText = true, Font = Enum.Font.PermanentMarker, TextSize = 30, Rotation = 0,
        Position = UDim2.fromOffset(18, 2), Size = UDim2.fromOffset(380, 44),
        Text = '<font color="rgb(245,246,248)">NEXT</font> <font color="rgb(205,208,215)">GENERATION</font>' })

    local AYahaFontBase64 = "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"
    task.spawn(function()
        local ok, result = pcall(function()
            assert(type(writefile) == "function", "writefile unavailable")
            assert(type(getcustomasset) == "function", "getcustomasset unavailable")
            assert(type(Font) == "table" and type(Font.new) == "function", "Font.new unavailable")
            if type(makefolder) == "function" then
                local folderExists = false
                if type(isfolder) == "function" then
                    local folderCheckOk, exists = pcall(isfolder, FOLDER)
                    folderExists = folderCheckOk and exists == true
                end
                if not folderExists then pcall(makefolder, FOLDER) end
            end

            local fontPath = FOLDER .. "/Ayaha.ttf"
            local familyPath = FOLDER .. "/Ayaha.font.json"
            writefile(fontPath, decodeFn(AYahaFontBase64))
            local fontAsset = getcustomasset(fontPath)
            assert(type(fontAsset) == "string" and fontAsset ~= "", "getcustomasset returned no TTF asset URI")

            local familyJson = '{"name":"Ayaha","faces":[{"style":"normal","assetId":"' .. fontAsset .. '","name":"Regular","weight":400}]}'
            writefile(familyPath, familyJson)
            local familyAsset = getcustomasset(familyPath)
            assert(type(familyAsset) == "string" and familyAsset ~= "", "getcustomasset returned no font-family URI")

            local customFace = Font.new(familyAsset, Enum.FontWeight.Regular, Enum.FontStyle.Normal)
            assert(titleFallback and titleFallback.Parent, "title label no longer exists")
            titleFallback.FontFace = customFace
            titleFallback.Font = Enum.Font.Gotham -- keep legacy Font property aligned where supported
            titleFallback.FontFace = customFace
            return familyAsset
        end)
        if ok then
            print("[NextHub] Ayaha custom font loaded:", result)
        else
            warn("[NextHub] Ayaha font load failed; using fallback font:", tostring(result))
        end
    end)

    greeting = label(banner, { RichText = true, Font = FONT.Medium, TextSize = 13, TextColor3 = THEME.Muted,
        Position = UDim2.fromOffset(18, 42), Size = UDim2.fromOffset(340, 20) })
    label(banner, { Text = "Next Hub: Next Generation - Blox Fruit", Font = FONT.Regular, TextSize = 11, TextColor3 = THEME.Dim,
        Position = UDim2.fromOffset(18, 77), Size = UDim2.fromOffset(340, 16) })
    refreshName()

    local mascot = new("ImageLabel", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, 0), Size = UDim2.fromOffset(116, 108),
        BackgroundTransparency = 1, ImageTransparency = 1, ScaleType = Enum.ScaleType.Fit, ImageColor3 = Color3.fromRGB(255, 255, 255) }, banner)
    loadImage("nh_mascot_v1.png", ASSETS.Mascot, function(id)
        if not self._alive or not mascot.Parent then return end
        mascot.Image = id
        tween(mascot, { ImageTransparency = 0 }, 0.35)
    end)

    ----------------------------------------------------------------------------
    -- System Overview
    ----------------------------------------------------------------------------
    local sys = homeCard(canvas, 200, 103, 361, 161)
    cardTitle(sys, ICONS.Grid, "System Overview")
    label(sys, { Text = "Server Players", Font = FONT.Regular, TextSize = 10, TextColor3 = THEME.Muted, TextXAlignment = Enum.TextXAlignment.Right,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -62, 0, 39), Size = UDim2.fromOffset(80, 16) })
    local playersLabel = label(sys, { Text = "", Font = FONT.Bold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 37), Size = UDim2.fromOffset(46, 18) })

    local function statCard(i, title, valueColor)
        local c = new("Frame", { Position = UDim2.fromOffset(12 + (i - 1) * 86, 74), Size = UDim2.fromOffset(78, 76), BackgroundColor3 = THEME.Row,
            BackgroundTransparency = 0.1, BorderSizePixel = 0 }, sys)
        corner(c, 11)
        new("UIGradient", { Rotation = 90, Color = ColorSequence.new(
            Color3.fromRGB(49, 49, 58), Color3.fromRGB(32, 32, 39)) }, c)
        stroke(c, THEME.CardStroke, 1, 0.66)
        local statIcons = { FPS = "◴", Ping = "≋", Region = "◎", Executor = "▣" }
        label(c, { Text = (statIcons[title] or "◦") .. "  " .. title, Font = FONT.Medium, TextSize = 10,
            TextColor3 = THEME.Muted, Position = UDim2.fromOffset(5, 8),
            Size = UDim2.new(1, -10, 0, 14), TextXAlignment = Enum.TextXAlignment.Center })
        local value = label(c, { Text = "-", Font = FONT.Black, TextSize = 17, TextColor3 = valueColor or THEME.Text, Position = UDim2.fromOffset(0, 28),
            Size = UDim2.new(1, 0, 0, 26), TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd })
        local sub = label(c, { Text = "", Font = FONT.Bold, TextSize = 9, TextColor3 = THEME.Muted, Position = UDim2.fromOffset(0, 56),
            Size = UDim2.new(1, 0, 0, 14), TextXAlignment = Enum.TextXAlignment.Center })
        return value, sub
    end
    local fpsValue, fpsSub = statCard(1, "FPS", THEME.Text)
    local pingValue, pingSub = statCard(2, "Ping", THEME.AccentBorder)
    local regionValue, regionSub = statCard(3, "Region", THEME.AccentBorder)
    local execValue, execSub = statCard(4, "Executor", THEME.Text)
    regionValue.Text, regionSub.Text = "--", "your region"
    execSub.Text = "detected"
    local okName, execName = pcall(function() return identifyexecutor and identifyexecutor() end)
    execValue.Text = (okName and type(execName) == "string" and execName ~= "") and execName or "Unknown"
    task.spawn(function()
        local ok, code = pcall(function() return LocalizationService:GetCountryRegionForPlayerAsync(player) end)
        if ok and type(code) == "string" and sys.Parent then regionValue.Text = code end
    end)

    ----------------------------------------------------------------------------
    -- Pinned + quick toggles
    ----------------------------------------------------------------------------
    local pinned = homeCard(canvas, 568, 103, 158, 90)
    cardTitle(pinned, ICONS.Pin, "Pinned")
    local pill = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 9), Size = UDim2.fromOffset(24, 20),
        BackgroundColor3 = THEME.AccentSoft, BackgroundTransparency = 0.3, BorderSizePixel = 0 }, pinned)
    corner(pill, 10)
    self.PinCount = label(pill, { Text = "0", Font = FONT.Bold, TextSize = 11, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
    self.PinEmpty = label(pinned, { Text = ICONS.Pin .. "\nHover or tap a control and press its pin, or right-click it, to pin it here.",
        Font = FONT.Regular, TextSize = 9, TextColor3 = THEME.Dim, TextWrapped = true, Position = UDim2.fromOffset(8, 32),
        Size = UDim2.new(1, -16, 0, 44), TextXAlignment = Enum.TextXAlignment.Center })
    self.PinList = new("ScrollingFrame", { Position = UDim2.fromOffset(8, 34), Size = UDim2.new(1, -16, 1, -40), BackgroundTransparency = 1,
        BorderSizePixel = 0, ScrollBarThickness = 2, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, pinned)
    new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, self.PinList)

    local function quickToggle(y, text, key)
        local r = homeCard(canvas, 568, y, 158, 28)
        label(r, { Text = text, Font = FONT.Medium, TextSize = 11, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -60, 1, 0) })
        local initial = self.Opts.QuickToggles and self.Opts.QuickToggles[key] == true
        local sw, setVisual = makeSwitch(r, initial, 36, 20)
        sw.AnchorPoint, sw.Position = Vector2.new(1, 0.5), UDim2.new(1, -8, 0.5, 0)
        local on = initial
        self:_bind(sw.MouseButton1Click, function()
            on = not on
            setVisual(on, true)
            safe(self.Callbacks[key], on)
        end)
    end
    quickToggle(198, "Auto Save", "AutoSave")
    quickToggle(228, "Performance", "Performance")

    ----------------------------------------------------------------------------
    -- Active Functions
    ----------------------------------------------------------------------------
    local act = homeCard(canvas, 200, 274, 526, 96)
    cardTitle(act, ICONS.Pulse, "Active Functions")
    local badge = new("Frame", { Position = UDim2.fromOffset(142, 10), Size = UDim2.fromOffset(24, 20), BackgroundColor3 = THEME.Accent,
        BackgroundTransparency = 0.15, BorderSizePixel = 0 }, act)
    corner(badge, 10)
    local countLabel = label(badge, { Text = "0", Font = FONT.Bold, TextSize = 11, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
    local viewAll = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(92, 24),
        BackgroundTransparency = 1, Text = "View all  ⤢", Font = FONT.Medium, TextSize = 11, TextColor3 = THEME.Lavender, AutoButtonColor = false }, act)
    local chips = new("ScrollingFrame", { Position = UDim2.fromOffset(10, 34), Size = UDim2.new(1, -20, 1, -40),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, act)
    new("UIGridLayout", { CellSize = UDim2.new(1/3, -5, 0, 24), CellPadding = UDim2.fromOffset(6, 5),
        FillDirection = Enum.FillDirection.Horizontal, FillDirectionMaxCells = 3,
        SortOrder = Enum.SortOrder.LayoutOrder }, chips)
    self.ActiveUI = { Chips = chips, Count = countLabel, Expanded = false }
    self:_bind(viewAll.MouseButton1Click, function()
        self.ActiveUI.Expanded = not self.ActiveUI.Expanded
        self:_refreshActive()
    end)
    self:_refreshActive()

    ----------------------------------------------------------------------------
    -- live numbers: FPS twice a second, everything else once a second
    ----------------------------------------------------------------------------
    local frames, fpsTimer, slowTimer = 0, 0, 1
    self:_bind(RunService.Heartbeat, function(dt)
        if not self._alive or not canvas.Parent then return end
        frames, fpsTimer, slowTimer = frames + 1, fpsTimer + dt, slowTimer + dt
        if fpsTimer >= 0.5 then
            local fps = math.floor(frames / fpsTimer + 0.5)
            frames, fpsTimer = 0, 0
            if fpsValue and fpsValue.Parent then fpsValue.Text = tostring(fps) end
            if self.FabFPS and self.FabFPS.Parent then self.FabFPS.Text = "FPS " .. tostring(fps) end
            local text, color = "LOW", THEME.Amber
            if fps >= 55 then text, color = "EXCELLENT", THEME.Green elseif fps >= 30 then text, color = "GOOD", THEME.Green end
            if fpsSub and fpsSub.Parent then fpsSub.Text, fpsSub.TextColor3 = text, color end
        end
        if slowTimer >= 1 then
            slowTimer = 0
            if playtime and playtime.Parent then playtime.Text = formatTime(os.clock() - self.Started) end
            if playersLabel and playersLabel.Parent then playersLabel.Text = ("%d / %d"):format(#Players:GetPlayers(), Players.MaxPlayers) end
            local ok, ping = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
            if ok and ping then
                if pingValue and pingValue.Parent then pingValue.Text = math.floor(ping + 0.5) .. " ms" end
                if self.FabPing and self.FabPing.Parent then self.FabPing.Text = "PING " .. tostring(math.floor(ping + 0.5)) end
                if pingSub and pingSub.Parent then
                    pingSub.Text = (ping <= 60) and "EXCELLENT" or ((ping <= 120) and "GOOD" or "HIGH")
                    pingSub.TextColor3 = THEME.Amber
                end
            end
        end
    end)
end

-- the chips under "Active Functions": every real toggle that is switched on
function Hub:_refreshActive()
    if not self._alive then return end
    local ui = self.ActiveUI
    if not ui or not ui.Chips or not ui.Chips.Parent then return end
    if ui.MoreConn then
        pcall(function() ui.MoreConn:Disconnect() end)
        ui.MoreConn = nil
    end
    for _, c in ipairs(ui.Chips:GetChildren()) do
        if c:IsA("GuiObject") and not c:IsA("UIGridLayout") then c:Destroy() end
    end
    local names = {}
    for _, t in ipairs(self.RealToggles) do
        if t.Get() then names[#names + 1] = t.Label end
    end
    ui.Count.Text = tostring(#names)

    local function tile(text, order, link)
        local b = new(link and "TextButton" or "TextLabel", {
            Size = UDim2.new(1, 0, 0, 22), BackgroundColor3 = link and THEME.AccentSoft or THEME.Row,
            BackgroundTransparency = link and 0.22 or 0.08, Text = text, Font = FONT.Medium, TextSize = 11,
            TextColor3 = link and THEME.Text or THEME.Text, LayoutOrder = order, BorderSizePixel = 0,
            TextXAlignment = link and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd, AutoButtonColor = false,
        }, ui.Chips)
        corner(b, 8)
        if not link then
            new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8) }, b)
        end
        return b
    end
    if #names == 0 then
        tile("No active functions", 1, false)
        return
    end
    -- Two rows of three tiles by default; View all expands the same grid.
    if ui.Expanded then
        for i, name in ipairs(names) do tile(name, i, false) end
    else
        local visible = math.min(#names, 5)
        for i = 1, visible do tile(names[i], i, false) end
        if #names > visible then
            local more = tile(("+%d more"):format(#names - visible), 6, true)
            ui.MoreConn = more.MouseButton1Click:Connect(function()
                if not self._alive or not more.Parent then return end
                ui.Expanded = true
                self:_refreshActive()
            end)
        end
    end
end

--------------------------------------------------------------------------------
-- STUB TABS: layout only. Every callback is an empty no-op until real code is added.
--------------------------------------------------------------------------------
local function tg(label, desc, on) return { "toggle", label, desc, on } end
local function dd(label, options, default) return { "dropdown", label, options, default } end
local function sl(label, min, max, default) return { "slider", label, min, max, default } end
local function ac(label, desc) return { "action", label, desc } end
local function inp(label, placeholder) return { "input", label, placeholder } end
local function sec(title, icon, ...) return { Title = title, Icon = icon, Items = { ... } } end

local STUBS = {
    { Name = "Farm",
        Left = {
            sec("Main Farm", "◔",
                dd("Weapon", { "Melee", "Sword", "Gun", "Blox Fruit" }, "Melee"),
                dd("Farm Method", { "Quest", "Nearest", "Bones", "Cake Prince" }, "Quest"),
                sl("Nearest (Distance)", 100, 5000, 1500),
                tg("Auto Farm"),
                tg("Take Quest", "Accept Quest for Bones/Cakes"),
                tg("Auto Bones")),
        },
        Right = {
            sec("Farm Settings", "⚙",
                tg("Use Buddha with farming", "Uses Buddha Z while combat farming when the skill is ready."),
                sl("Tweening Speed", 50, 350, 246),
                tg("Use Portal C to teleport", nil, true),
                tg("Instant TP (Gravity F)", "You need atleast 50 mastery for this to work"),
                sl("Farm Distance", 5, 40, 18)),
        } },
    { Name = "Sub Farm",
        Left = {
            sec("Quest Farm", "▤", tg("Complete Citizen Quest", nil, true), tg("Complete Rainbow Haki Quest")),
            sec("Items Farm", "▣", tg("Auto Get Yama (Fully)"), tg("Auto Get Tushita (Fully)"),
                tg("Ignore Get God's Chalice"), tg("Auto Get CDK (Fully)")),
        },
        Right = {
            sec("Timely Farm", "◷", tg("Auto Elite Hunter"), tg("Auto Pirate Raid"), tg("Auto Soul Reaper"),
                tg("Auto Open Colors Plate"), tg("Auto True Form Rip Indra")),
        } },
    { Name = "Sea Event",
        Left = {
            sec("Mirage Event", "⌖", tg("Auto Find Mirage Island"), tg("Teleport to Mirage")),
            sec("Kitsune Event", "◇", tg("Auto Find Kitsune Island"), tg("Teleport to Shrine"), tg("Auto Collect Azure Embers")),
        },
        Right = {
            sec("Sea Farm", "≋",
                dd("Select Boat", { "PirateBrigade", "MarineBrigade", "Sloop", "Beast Hunter" }, "PirateBrigade"),
                dd("Select Zone", { "Level 1", "Level 2", "Level 3", "Level 4", "Level 5", "Level 6" }, "Level 6"),
                sl("Boat Height", 1, 100, 31),
                sl("Boat Speed", 50, 350, 250),
                dd("Sea Event Targets", { "Terror Shark", "Piranha", "Fish Crew", "Sea Beast" }, "Terror Shark"),
                dd("Select Owned Boat", { "My Boat" }, "My Boat")),
        } },
    { Name = "Dragon Update",
        Left = {
            sec("Berry Farm", "◔", tg("Auto Collect Berries"), tg("Hop If No Berries")),
            sec("Belt Obtainment", "▧", ac("Teleport to Dojo Trainer"),
                tg("Auto Dojo Belts", "Orange and Blue require another player; return to the trainer after completing them.")),
        },
        Right = {
            sec("Prehistoric Event", "⌃",
                tg("Fully Auto Afk Prehistoric Island", "Farms materials and crafts a Volcanic Magnet if missing, unless Ignore Magnet is enabled."),
                tg("Ignore Magnet", "Continue Farming Afk Prehistoric without needing the magnet."),
                tg("Auto Find Prehistoric Island"), tg("Teleport to Prehistoric Island"), tg("Auto Complete Volcanic Event"),
                tg("Use Skull Guitar for Volcano", "Uses Skull Guitar custom shoot to patch the volcano", true)),
        } },
    { Name = "Trials",
        Left = {
            sec("Trials", "◎", ac("Go to Race Door"),
                tg("Auto (Activate) Race", "instantly activates the race the moment 2+ accounts are ready there"),
                dd("Select Players Multi", { "None" }, "None"),
                ac("Refresh Multi Trial Players"),
                tg("Multi Trial", "With Auto Complete Trials, activates race when two selected players are near their doors."),
                tg("Auto Reset in Trial", "Resets near the trial PvP forcefield when it appears.")),
        },
        Right = {
            sec("Misc Trial", "▦", tg("Auto Upgrade Gear"), tg("Auto Activate V3"), tg("Auto Activate V4"), tg("Auto Look Moon")),
        } },
    { Name = "Tiktok Shop",
        Left = {
            sec("Selection Shop", "▤",
                dd("Select Melee", { "Black Leg", "Electro", "Fishman Karate", "Dragon Claw", "Superhuman", "Death Step", "Sharkman Karate", "Electric Claw", "Dragon Talon", "Godhuman" }, "Black Leg"),
                tg("Auto Buy Melee"),
                dd("Abilities", { "Geppo", "Buso Haki", "Soru", "Ken Haki" }, "Geppo"),
                ac("Buy Ability"),
                dd("Gun list", { "Slingshot", "Flintlock", "Musket", "Cannon" }, "Slingshot"),
                ac("Buy Gun"),
                dd("Accessories", { "Black Cape", "Pink Coat", "Swordsman Hat" }, "Black Cape")),
        },
        Right = {
            sec("Normal Fruit Dealer", "◉",
                dd("Select Fruit to Buy", { "Buddha-Buddha", "Rocket-Rocket", "Spin-Spin", "Blade-Blade", "Spring-Spring" }, "Buddha-Buddha"),
                tg("Auto Buy Fruit (Normal Dealer)"), ac("Buy Selected Fruit")),
            sec("Race Shop", "◇", ac("Cyborg Race"), ac("Ghoul Race")),
        } },
    { Name = "Misc",
        Left = {
            sec("Team Selection", "♙", ac("Join Marines Team"), ac("Join Pirates Team")),
            sec("Menu Openings", "↗", ac("Open Title Names"), ac("Open Awakenings"), ac("Open Barista / Juice Recipes")),
        },
        Right = {
            sec("Players Clients", "▤", tg("Remove Observation Effect"), sl("Walk Speed", 16, 300, 50), sl("Jump Power", 50, 300, 50),
                tg("X-ray Vision"), tg("Infinite Zoom"), tg("White Screen")),
        } },
}

function Hub:_buildStub(spec)
    local tab = self.TabByName[spec.Name] or self:AddTab(spec.Name)
    for _, side in ipairs({ "Left", "Right" }) do
        for _, s in ipairs(spec[side] or {}) do
            local section = tab:Section(side, s.Title, s.Icon)
            for _, item in ipairs(s.Items) do
                local kind = item[1]
                if kind == "toggle" then
                    section:Toggle({ Label = item[2], Desc = item[3], Default = item[4], Stub = true, Callback = function() end })
                elseif kind == "dropdown" then
                    section:Dropdown({ Label = item[2], Options = item[3], Default = item[4], Callback = function() end })
                elseif kind == "slider" then
                    section:Slider({ Label = item[2], Min = item[3], Max = item[4], Default = item[5], Callback = function() end })
                elseif kind == "action" then
                    section:Action({ Label = item[2], Desc = item[3], Callback = function() end })
                elseif kind == "input" then
                    section:Input({ Label = item[2], Placeholder = item[3], OnConfirm = function() end, OnClear = function() end })
                end
            end
            task.wait() -- one card per frame while the dashboard is being filled in
        end
    end
end

--------------------------------------------------------------------------------
-- Hooks for your own content
--------------------------------------------------------------------------------
function Hub:GetESPTab() return self.TabByName["Player"] end
function Hub:GetTeleportTab() return self.TabByName["Travel"] end
function Hub:GetSettingsTab() return self.TabByName["Settings"] end

function Hub:_mount(tab, builder)
    if type(builder) ~= "function" or not tab then return end
    local ok, err = pcall(builder, tab, self)
    if not ok then warn("[Next Hub UI] content error: " .. tostring(err)) end
end
function Hub:SetESPContent(builder) self:_mount(self:GetESPTab(), builder) end
function Hub:SetTeleportContent(builder) self:_mount(self:GetTeleportTab(), builder) end
function Hub:SetSettingsContent(builder) self:_mount(self:GetSettingsTab(), builder) end

-- The shell opens first. Home and the stub tabs are filled in behind it, one piece per frame.
function Hub:_buildDashboard()
    -- Create the complete visible navigation synchronously so tab order never
    -- depends on the asynchronous dashboard/content build finishing in time.
    self:AddTab("Home", { Custom = true })
    local orderedTabs = { "Farm", "Sub Farm", "Sea Event", "Player", "Dragon Update",
        "Dungeon", "Trials", "Travel", "Tiktok Shop", "Misc" }
    for _, name in ipairs(orderedTabs) do self:AddTab(name) end
    self:AddTab("Settings", { Hidden = true })
    self:SelectTab("Home")
    if self._homeBuildStarted then return end
    self._homeBuildStarted = true
    local buildToken = (self._homeBuildToken or 0) + 1
    self._homeBuildToken = buildToken
    task.spawn(function()
        if not self._alive or not self.Root or self._homeBuildToken ~= buildToken then return end
        local ok, err = pcall(function() self:_buildHome() end)
        if not ok then
            warn("[Next Hub] Home dashboard build failed: " .. tostring(err))
            self._homeBuildStarted = false
            local homeTab = self.TabByName["Home"]
            if self._alive and homeTab and homeTab.Page and homeTab.Page.Parent then
                pcall(function()
                    local diagnostic = new("Frame", {
                        Name = "HomeBuildError", Size = UDim2.new(1, -16, 0, 92),
                        Position = UDim2.fromOffset(8, 8), BackgroundColor3 = THEME.Row,
                        BorderSizePixel = 0,
                    }, homeTab.Page)
                    corner(diagnostic, 12)
                    stroke(diagnostic, THEME.Red, 1, 0.35)
                    label(diagnostic, {
                        Text = "HOME DASHBOARD FAILED TO LOAD",
                        Font = FONT.Bold, TextSize = 13, TextColor3 = THEME.Red,
                        Position = UDim2.fromOffset(14, 12), Size = UDim2.new(1, -28, 0, 22),
                    })
                    label(diagnostic, {
                        Text = tostring(err):sub(1, 240),
                        Font = FONT.Regular, TextSize = 11, TextColor3 = THEME.Muted,
                        TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
                        Position = UDim2.fromOffset(14, 38), Size = UDim2.new(1, -28, 0, 44),
                    })
                end)
            end
            return
        end
        self._homeBuildComplete = true
        for _, spec in ipairs(STUBS) do
            if not self._alive or not self.Root or self._homeBuildToken ~= buildToken then return end
            task.wait()
            local tabOk, tabErr = pcall(function() self:_buildStub(spec) end)
            if not tabOk then warn("[Next Hub] tab build failed (" .. tostring(spec.Name) .. "): " .. tostring(tabErr)) end
        end
    end)
end

return {
    Create = function(opts)
        local hub = Hub.new(opts)
        hub:_buildDashboard()
        return hub
    end,
    Theme = THEME,
}
end -- CreateNextHubUI

local function saveUISettings()
    pcall(function() Settings.save() end)
end

local function trimText(value)
    return tostring(value or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function buildHub()
    local factory = CreateNextHubUI({})
    local hub = factory.Create({
        Title = "Next Hub",
        Parent = parentGui,
        Callbacks = {
            Close = function() unloadAll() end,
        },
    })

    activeHub = hub
    hubGui = hub.Gui
    env.NextHubUI = hub
    notifyUI = function(message)
        if activeHub and activeHub.Notify then return activeHub:Notify(message, "NEXT JOINER", 5) end
        return false
    end

    ------------------------------------------------------------------------
    -- PLAYER TAB: compact expandable ESP rows (one feature per row)
    ------------------------------------------------------------------------
    hub:SetESPContent(function(tab)
        local espMenu = tab:Section("Left", "ESP Menu", "◉")

        local fruit = espMenu:Expandable({
            Label = "Fruit ESP",
            Desc = "Show labels over spawned and dropped fruits",
            Default = CONFIG.ESP_ENABLED,
            Callback = function(on)
                CONFIG.ESP_ENABLED = on
                if on then startESP() else stopESP() end
                saveUISettings()
            end,
        })
        fruit:Toggle({
            Label = "Fruit pictures", Desc = "Display the matching fruit image",
            Default = CONFIG.SHOW_PICTURE,
            Callback = function(on) CONFIG.SHOW_PICTURE = on; reapplyAll(); saveUISettings() end,
        })
        fruit:Toggle({
            Label = "Island name", Desc = "Show the nearest island on fruit labels",
            Default = CONFIG.SHOW_ISLAND,
            Callback = function(on) CONFIG.SHOW_ISLAND = on; reapplyAll(); saveUISettings() end,
        })
        fruit:Toggle({
            Label = "Distance", Desc = "Show distance on fruit labels",
            Default = CONFIG.SHOW_DISTANCE,
            Callback = function(on) CONFIG.SHOW_DISTANCE = on; reapplyAll(); saveUISettings() end,
        })
        fruit:Slider({
            Label = "Maximum render distance", Min = 500, Max = 20000, Step = 500,
            Default = CONFIG.MAX_RENDER_DISTANCE,
            Callback = function(value) CONFIG.MAX_RENDER_DISTANCE = value; refreshAll(); saveUISettings() end,
        })
        fruit:Dropdown({
            Label = "Distance unit", Options = { "studs", "meters" }, Default = CONFIG.DISTANCE_UNIT,
            Callback = function(value) CONFIG.DISTANCE_UNIT = value; reapplyAll(); saveUISettings() end,
        })
        local tiers = {
            { "Mythical", "Show Mythical fruits" },
            { "Legendary", "Show Legendary fruits" },
            { "Other", "Show all other named fruits" },
            { "Unknown", "Show fruits the script cannot identify yet" },
        }
        for _, item in ipairs(tiers) do
            local tier = item[1]
            fruit:Toggle({
                Label = tier, Desc = item[2], Default = CONFIG.SHOW_TIERS[tier] ~= false,
                Callback = function(on) CONFIG.SHOW_TIERS[tier] = on; refreshAll(); saveUISettings() end,
            })
        end

        local island = espMenu:Expandable({
            Label = "Island ESP",
            Desc = "Show island names and live distance markers",
            Default = CONFIG.ISLAND_ESP_ENABLED,
            Callback = function(on)
                CONFIG.ISLAND_ESP_ENABLED = on
                startIslandESP()
                saveUISettings()
            end,
        })
        island:Toggle({
            Label = "Show island names", Desc = "Display the island name above each marker",
            Default = CONFIG.ISLAND_SHOW_NAME,
            Callback = function(on) CONFIG.ISLAND_SHOW_NAME = on; updateIslandMarkers(); saveUISettings() end,
        })
        island:Toggle({
            Label = "Show distance", Desc = "Display distance from your character",
            Default = CONFIG.ISLAND_SHOW_DISTANCE,
            Callback = function(on) CONFIG.ISLAND_SHOW_DISTANCE = on; updateIslandMarkers(); saveUISettings() end,
        })
        island:Slider({
            Label = "Render distance", Min = 1000, Max = 30000, Step = 1000,
            Default = CONFIG.ISLAND_ESP_MAX_DISTANCE,
            Callback = function(value) CONFIG.ISLAND_ESP_MAX_DISTANCE = value; updateIslandMarkers(); saveUISettings() end,
        })
        local berryEsp = espMenu:Expandable({
            Label = "Berry ESP",
            Desc = "Identify all 8 berry types by confirmed MeshId",
            Default = CONFIG.BERRY_ESP_ENABLED,
            Callback = function(on)
                CONFIG.BERRY_ESP_ENABLED = on
                if on then startBerryESP() else stopBerryESP() end
                saveUISettings()
            end,
        })
        berryEsp:Toggle({
            Label = "Show distance", Desc = "Display live distance below each berry name",
            Default = CONFIG.BERRY_SHOW_DISTANCE,
            Callback = function(on) CONFIG.BERRY_SHOW_DISTANCE = on; pcall(scanBerryESP); saveUISettings() end,
        })
        berryEsp:Slider({
            Label = "Render distance", Min = 250, Max = 10000, Step = 250,
            Default = CONFIG.BERRY_MAX_DISTANCE,
            Callback = function(value) CONFIG.BERRY_MAX_DISTANCE = value; pcall(scanBerryESP); saveUISettings() end,
        })
    end)

    ------------------------------------------------------------------------
    -- DUNGEON TAB: preserve the original tween and Auto Collect functions
    ------------------------------------------------------------------------
    local collectTab = hub.TabByName["Dungeon"]
    if collectTab then
        local actions = collectTab:Section("Left", "Collection Actions", "⊙")
        local tweenAction = actions:Action({
            Label = "Tween to best fruit",
            Desc = "Move to the best available fruit using the configured tween speed",
            Callback = function()
                if tweenState.tween then stopTween() else startTween() end
            end,
        })
        buttons.tween = {
            set = function(text)
                tweenAction.SetLabel(tostring(text))
            end,
        }

        local autoSection = collectTab:Section("Right", "Auto Collect", "◌")
        local autoStatus = autoSection:Label({
            Label = "Status",
            Text = autoOn and "Enabled · waiting for a fruit" or "Disabled",
        })
        buttons.auto = {
            set = function(text)
                autoStatus.SetText(tostring(text))
            end,
        }
        autoToggleApi = autoSection:Toggle({
            Label = "Auto Collect",
            Desc = "Use the original Portal world-warp and tween collection flow",
            Default = autoOn,
            Callback = function(on)
                autoOn = on
                CONFIG.AUTO_COLLECT = on
                autoToken = autoToken + 1
                if on then
                    attempted = {}
                    startESP()
                    autoKick()
                    autoStatus.SetText("Enabled · waiting for a fruit")
                else
                    stopTween()
                    autoStatus.SetText("Disabled")
                end
                saveUISettings()
            end,
        })
        autoSection:Toggle({
            Label = "Only good fruits",
            Desc = "Collect Mythical and Legendary fruits only",
            Default = CONFIG.AUTO_ONLY_GOOD,
            Callback = function(on)
                CONFIG.AUTO_ONLY_GOOD = on
                saveUISettings()
            end,
        })
        autoSection:Toggle({
            Label = "Follow rarity filter",
            Desc = "Skip categories hidden in the Dungeon tab",
            Default = CONFIG.AUTO_RESPECT_FILTER,
            Callback = function(on)
                CONFIG.AUTO_RESPECT_FILTER = on
                saveUISettings()
            end,
        })

        local options = collectTab:Section("Left", "Movement Options", "↗")
        options:Slider({
            Label = "Tween speed",
            Min = 100, Max = 500, Step = 25,
            Default = CONFIG.TWEEN_SPEED,
            Callback = function(value)
                CONFIG.TWEEN_SPEED = value
                saveUISettings()
            end,
        })
        options:Slider({
            Label = "Warp minimum distance",
            Min = 0, Max = 3000, Step = 100,
            Default = CONFIG.WARP_MIN_DISTANCE,
            Callback = function(value)
                CONFIG.WARP_MIN_DISTANCE = value
                saveUISettings()
            end,
        })
    end

    ------------------------------------------------------------------------
    -- TRAVEL TAB: original Next Joiner / server browser controls
    ------------------------------------------------------------------------
    hub:SetTeleportContent(function(tab)
        local overview = tab:Section("Left", "Next Joiner", "⇄")
        local statusRow = overview:Label({
            Label = "Status",
            Text = Joiner.status or "Idle",
        })
        local serverRow = overview:Label({
            Label = "Current server",
            Text = "Reading server information...",
        })

        local function setJoinerStatus(text)
            if statusRow then statusRow.SetText(tostring(text)) end
        end

        Joiner.onStatus = setJoinerStatus

        overview:Action({
            Label = "Copy current Job ID",
            Desc = "Copy this server's identifier",
            Callback = function()
                local ok = pcall(function()
                    if not setclipboard then error("Clipboard is unavailable") end
                    setclipboard(game.JobId)
                end)
                setJoinerStatus(ok and "Current Job ID copied" or "Clipboard is unavailable")
            end,
        })

        local quick = tab:Section("Right", "Quick Join", "⚡")
        local bestAction = quick:Action({
            Label = "Find best server",
            Desc = "Choose the newest listed server matching the selected filters",
            Callback = function()
                if CONFIG.JOIN_MODE == "best" then
                    Joiner.stop("Stopped")
                else
                    Joiner.start("best")
                end
            end,
        })
        local ageAction = quick:Action({
            Label = "Join long-running server",
            Desc = "Search for a server at least the configured age",
            Callback = function()
                if CONFIG.JOIN_MODE == "age" then
                    Joiner.stop("Stopped")
                else
                    Joiner.start("age")
                end
            end,
        })
        local fruitAction = quick:Action({
            Label = "Join fruit server",
            Desc = "Find a server containing a fruit that matches your filters",
            Callback = function()
                if CONFIG.JOIN_MODE == "fruit" then
                    Joiner.stop("Stopped")
                else
                    Joiner.start("fruit")
                end
            end,
        })
        local scanAction = quick:Action({
            Label = "Scanner mode",
            Desc = "Report servers to the shared list (use an account intended for scanning)",
            Callback = function()
                if CONFIG.JOIN_MODE == "scan" then
                    Joiner.stop("Stopped")
                else
                    Joiner.start("scan")
                end
            end,
        })
        quick:Action({
            Label = "Stop Joiner",
            Desc = "Stop the active search or scanner loop",
            Callback = function()
                Joiner.stop("Stopped by user")
            end,
        })

        local function paintJoinButtons()
            bestAction.SetLabel(CONFIG.JOIN_MODE == "best" and "Stop best-server search" or "Find best server")
            ageAction.SetLabel(CONFIG.JOIN_MODE == "age" and "Stop age search" or "Join long-running server")
            fruitAction.SetLabel(CONFIG.JOIN_MODE == "fruit" and "Stop fruit search" or "Join fruit server")
            scanAction.SetLabel(CONFIG.JOIN_MODE == "scan" and "Stop scanner mode" or "Scanner mode")
        end
        Joiner.onChange = paintJoinButtons
        paintJoinButtons()

        local filters = tab:Section("Left", "Server Filters", "⛃")
        filters:Dropdown({
            Label = "Target Sea",
            Options = { "Here", "Sea 1", "Sea 2", "Sea 3" },
            Default = CONFIG.JOIN_SEA == 0 and "Here" or ("Sea " .. tostring(CONFIG.JOIN_SEA)),
            Callback = function(value)
                CONFIG.JOIN_SEA = value == "Here" and 0 or tonumber(value:match("%d+")) or 0
                saveUISettings()
            end,
        })
        filters:Input({
            Label = "Target fruit",
            Placeholder = "Fruit name, rarity or island · blank = any",
            Default = CONFIG.JOIN_TARGET_FRUIT,
            OnConfirm = function(value)
                CONFIG.JOIN_TARGET_FRUIT = trimText(value):sub(1, 30)
                saveUISettings()
            end,
            OnClear = function()
                CONFIG.JOIN_TARGET_FRUIT = ""
                saveUISettings()
            end,
        })
        filters:Slider({
            Label = "Maximum players (0 = any)",
            Min = 0, Max = 30, Step = 1,
            Default = CONFIG.JOIN_MAX_PLAYERS,
            Callback = function(value)
                CONFIG.JOIN_MAX_PLAYERS = value
                saveUISettings()
            end,
        })
        filters:Slider({
            Label = "Maximum report age (0 = any)",
            Min = 0, Max = 600, Step = 15,
            Default = CONFIG.JOIN_MAX_REPORT_AGE,
            Callback = function(value)
                CONFIG.JOIN_MAX_REPORT_AGE = value
                saveUISettings()
            end,
        })
        filters:Toggle({
            Label = "Only good fruits",
            Desc = "Only treat Mythical and Legendary fruits as a match",
            Default = CONFIG.JOIN_GOOD_ONLY,
            Callback = function(on)
                CONFIG.JOIN_GOOD_ONLY = on
                saveUISettings()
            end,
        })
        filters:Slider({
            Label = "Minimum server age (hours)",
            Min = 1, Max = 24, Step = 1,
            Default = CONFIG.JOIN_MIN_HOURS,
            Callback = function(value)
                CONFIG.JOIN_MIN_HOURS = value
                saveUISettings()
            end,
        })

        local options = tab:Section("Right", "Joiner Options", "⚙")
        options:Slider({
            Label = "Hop delay (seconds)",
            Min = 1, Max = 10, Step = 1,
            Default = CONFIG.JOIN_HOP_DELAY,
            Callback = function(value)
                CONFIG.JOIN_HOP_DELAY = value
                saveUISettings()
            end,
        })
        options:Slider({
            Label = "Maximum hops",
            Min = 10, Max = 500, Step = 10,
            Default = CONFIG.JOIN_MAX_HOPS,
            Callback = function(value)
                CONFIG.JOIN_MAX_HOPS = value
                saveUISettings()
            end,
        })
        options:Toggle({
            Label = "Keep hopping until match",
            Desc = "Continue through servers until the selected condition is met",
            Default = CONFIG.JOIN_KEEP_HOPPING,
            Callback = function(on)
                CONFIG.JOIN_KEEP_HOPPING = on
                saveUISettings()
            end,
        })
        options:Toggle({
            Label = "Use game's server browser",
            Desc = "Prefer the in-game server browser when it is available",
            Default = CONFIG.JOIN_USE_BROWSER,
            Callback = function(on)
                CONFIG.JOIN_USE_BROWSER = on
                saveUISettings()
            end,
        })
        options:Toggle({
            Label = "Use shared server list",
            Desc = "Use the configured shared API for matching servers",
            Default = CONFIG.JOIN_USE_API,
            Callback = function(on)
                CONFIG.JOIN_USE_API = on
                saveUISettings()
            end,
        })
        options:Toggle({
            Label = "Random fallback",
            Desc = "Try a random server when the shared list has no match",
            Default = CONFIG.JOIN_API_FALLBACK,
            Callback = function(on)
                CONFIG.JOIN_API_FALLBACK = on
                saveUISettings()
            end,
        })
        options:Action({
            Label = "Forget recent servers",
            Desc = "Clear the recently visited server history",
            Callback = function()
                Joiner.clearHistory()
            end,
        })
        options:Action({
            Label = "Retry JobId joins",
            Desc = "Clear remembered places that refused JobId joins",
            Callback = function()
                Joiner.resetBlocked()
            end,
        })

        local shared = tab:Section("Left", "Shared Server List", "◎")
        shared:Input({
            Label = "API link",
            Placeholder = "https://your-worker.example",
            Default = CONFIG.API_URL,
            OnConfirm = function(value)
                CONFIG.API_URL = trimText(value)
                saveUISettings()
            end,
            OnClear = function()
                CONFIG.API_URL = ""
                saveUISettings()
            end,
        })
        shared:Input({
            Label = "Read key",
            Placeholder = "Shared-list read key",
            Default = CONFIG.API_KEY,
            OnConfirm = function(value)
                CONFIG.API_KEY = trimText(value)
                saveUISettings()
            end,
            OnClear = function()
                CONFIG.API_KEY = ""
                saveUISettings()
            end,
        })
        shared:Input({
            Label = "Scanner key",
            Placeholder = "Server-list write key",
            Default = CONFIG.API_WRITE_KEY,
            OnConfirm = function(value)
                CONFIG.API_WRITE_KEY = trimText(value)
                saveUISettings()
            end,
            OnClear = function()
                CONFIG.API_WRITE_KEY = ""
                saveUISettings()
            end,
        })

        local direct = tab:Section("Right", "Direct Join", "↗")
        local jobInput = direct:Input({
            Label = "Server Job ID",
            Placeholder = "Paste a server Job ID",
            Default = "",
            OnConfirm = function(value)
                if #trimText(value) > 40 then
                    setJoinerStatus("Job ID is too long")
                end
            end,
            OnClear = function() end,
        })
        direct:Action({
            Label = "Join this Job ID",
            Desc = "Join the exact server identified above",
            Callback = function()
                Joiner.joinJob(jobInput.GetText())
            end,
        })
        direct:Action({
            Label = "Join a random server",
            Desc = "Make one server hop without checking its age or fruit",
            Callback = function()
                Joiner.joinRandom()
            end,
        })

        local serverClock = 0
        Conns.add("ui", RunService.Heartbeat:Connect(function(dt)
            serverClock = serverClock + dt
            if serverClock < 1 then return end
            serverClock = 0
            local sea = currentSea()
            local details = ("%s · %s · Running %s · %d/%d players"):format(
                sea and ("Sea " .. sea) or "Unknown Sea",
                browserRemote() and "browser available" or "browser unavailable",
                formatAge(workspace.DistributedGameTime),
                #Players:GetPlayers(),
                Players.MaxPlayers)
            serverRow.SetText(details)
        end))
    end)

    ------------------------------------------------------------------------
    -- HIDDEN SETTINGS TAB: persistent settings and ESP display preferences
    ------------------------------------------------------------------------
    hub:SetSettingsContent(function(tab)
        local saving = tab:Section("Left", "Saving", "▣")
        saving:Toggle({
            Label = "Keep settings between servers",
            Desc = "Save feature settings for the next server",
            Default = CONFIG.SAVE_SETTINGS,
            Callback = function(on)
                CONFIG.SAVE_SETTINGS = on
                if on then Settings.flush() else Settings.reset() end
            end,
        })
        saving:Toggle({
            Label = "Reload after server hop",
            Desc = "Queue the script for the next server when supported",
            Default = CONFIG.RELOAD_ON_TELEPORT,
            Callback = function(on)
                CONFIG.RELOAD_ON_TELEPORT = on
                if on then queueReload() end
                saveUISettings()
            end,
        })
        saving:Input({
            Label = "Reload URL",
            Placeholder = "Raw script URL (optional)",
            Default = CONFIG.RELOAD_URL,
            OnConfirm = function(value)
                CONFIG.RELOAD_URL = trimText(value)
                queueReload()
                saveUISettings()
            end,
            OnClear = function()
                CONFIG.RELOAD_URL = ""
                saveUISettings()
            end,
        })
        saving:Action({
            Label = "Reset saved settings",
            Desc = "Delete the saved configuration file",
            Callback = function()
                Settings.reset()
            end,
        })

        local display = tab:Section("Right", "Display & Debug", "⚙")
        display:Slider({
            Label = "Fruit name text size",
            Min = 10, Max = 28, Step = 1,
            Default = CONFIG.TEXT.NAME_SIZE,
            Callback = function(value)
                CONFIG.TEXT.NAME_SIZE = value
                reapplyAll()
                saveUISettings()
            end,
        })
        display:Slider({
            Label = "Fruit info text size",
            Min = 9, Max = 24, Step = 1,
            Default = CONFIG.TEXT.INFO_SIZE,
            Callback = function(value)
                CONFIG.TEXT.INFO_SIZE = value
                reapplyAll()
                saveUISettings()
            end,
        })
        display:Toggle({
            Label = "Debug messages",
            Desc = "Print detection and Joiner status details",
            Default = CONFIG.DEBUG,
            Callback = function(on)
                CONFIG.DEBUG = on
                saveUISettings()
            end,
        })
        display:Toggle({
            Label = "Copy unknown fruit details",
            Desc = "Copy the structure of unidentified fruit objects when supported",
            Default = CONFIG.DUMP_UNKNOWN,
            Callback = function(on)
                CONFIG.DUMP_UNKNOWN = on
                saveUISettings()
            end,
        })
    end)
end

--------------------------------------------------------------------------------
-- SECTION 10: START  (non-blocking: the window opens first, the rest loads behind it)
--------------------------------------------------------------------------------
-- 1. the window appears and animates open straight away
if CONFIG.SHOW_PANEL then buildHub() end

-- before a server hop: write the settings file and queue this script for the next server
Conns.add("core", player.OnTeleport:Connect(function()
    Settings.flush()
    queueReload()
end))
queueReload()

-- 2. everything else starts on its own thread after the first frames have rendered
task.spawn(function()
    task.wait()
    if not running then return end
    startIslands()                       -- cache the islands, then follow them with events
    if not running then return end
    if CONFIG.ISLAND_ESP_ENABLED then startIslandESP() end
    if not running then return end
    if CONFIG.ESP_ENABLED then startESP() end   -- scan existing fruits once, then follow ChildAdded/Removed
    if not running then return end
    Joiner.attach()
    if not running then return end
    Joiner.learnSea()
    Joiner.resume()                      -- if a hop was in progress, check this server and carry on
    if running then log("Ready. Fruits are detected as they appear.") end
end)

print("[NextHub] Loaded V4 - Berry ESP with 7 supplied berry icons")
