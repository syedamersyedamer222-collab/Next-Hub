--==============================================================================
--  NEXT HUB: NEXT GENERATION  |  UI LIBRARY + DASHBOARD
--  Only the ESP tab and the Teleport (Next Joiner) tab are meant to be active.
--  Every other tab is a visual stub whose callbacks are empty no-ops.
--
--  Hooks for your own content:
--      Hub:GetESPTab()        -> the ESP tab        Hub:SetESPContent(function(tab, hub) ... end)
--      Hub:GetTeleportTab()   -> the Teleport tab   Hub:SetTeleportContent(function(tab, hub) ... end)
--      Hub:GetSettingsTab()   -> hidden Settings tab (opened by the gear icon)   Hub:SetSettingsContent(...)
--  A tab has :Section(side, title, icon) where side is "Left" or "Right".
--  A section has :Toggle :Slider :Dropdown :Action :Input :Label :Info
--==============================================================================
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
    Window = Color3.fromRGB(12, 6, 26),
    Header = Color3.fromRGB(22, 10, 48),
    Card = Color3.fromRGB(17, 10, 36),
    CardStroke = Color3.fromRGB(52, 34, 104),
    Row = Color3.fromRGB(23, 15, 48),
    RowHover = Color3.fromRGB(31, 21, 64),
    Input = Color3.fromRGB(11, 6, 24),
    Accent = Color3.fromRGB(108, 58, 255),
    AccentSoft = Color3.fromRGB(74, 42, 168),
    AccentBorder = Color3.fromRGB(132, 96, 255),
    Lavender = Color3.fromRGB(172, 146, 255),
    Text = Color3.fromRGB(240, 236, 255),
    Muted = Color3.fromRGB(150, 138, 196),
    LabelOff = Color3.fromRGB(184, 166, 240),
    Dim = Color3.fromRGB(112, 100, 156),
    Green = Color3.fromRGB(52, 211, 153),
    Amber = Color3.fromRGB(251, 191, 36),
    Red = Color3.fromRGB(248, 113, 113),
    ToggleOff = Color3.fromRGB(30, 24, 52),
    KnobOff = Color3.fromRGB(152, 130, 204),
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
    Home = "🏠", ESP = "👁", Teleport = "🛰", Farm = "🌾", ["Sub Farm"] = "⚔", ["Sea Event"] = "⛵",
    Player = "👤", ["Dragon Update"] = "🐉", Dungeon = "🗝", Trials = "🌀", Travel = "🧭",
    ["Tiktok Shop"] = "🛒", Misc = "🧩", Webhook = "🔗", Settings = "⚙",
    Search = "🔍", Save = "💾", Users = "👥", Gear = "⚙", Pin = "📌", Eye = "👁", Clock = "⏱",
    Shield = "🛡", Crown = "♛", Discord = "💬", TikTok = "🎵", Grid = "▦", Pulse = "〰", Chevron = "›",
}
for k, v in pairs(Env.Icons or {}) do ICONS[k] = v end

local BASE_W, BASE_H = 760, 440

--------------------------------------------------------------------------------
-- Small helpers
--------------------------------------------------------------------------------
local function new(class, props, parent)
    local inst = Instance.new(class)
    for k, v in pairs(props or {}) do inst[k] = v end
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
    local t = TweenService:Create(inst,
        TweenInfo.new(time or 0.18, style or Enum.EasingStyle.Quart, Enum.EasingDirection.Out), props)
    t:Play()
    return t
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
            if not isfile(path) then writefile(path, decodeFn(b64)) end
            id = getcustomasset(path)
        end)
        if id then done(id) end
    end)
end

local ASSETS = {
    Logo = "iVBORw0KGgoAAAANSUhEUgAAAIAAAACACAIAAABMXPacAABRwElEQVR42rW9d5xcV3k3fp5zbpu2O1u1Xb13yZbk3gsQaoKpDjGY3kIIvwABXhLCCxhICAkvhGaMe++9SLaxLVmSbfW2u9reppd757Zznt8fd8qd3dnV2oFBHzMaTbn3nOc85ft8n+cBSVYIEEIQkCAhhAAhQLynhBBCAAgB7y0ES09K/yFAfA+ovFD1+pt5oPdJ9H8rVn0fVP/SX+BR/XsEAPBN3lT5/d5XIeK0b/b+joiS9wJg+QNQ/CzUWm9CkAAQJDMusbhOWFrB6kWc/6Ny0ZWfgKof+ss9ir8KQLD0hLxFeSotM1S2EMt/9X+hRNBbOt++Afr2sPih8mICzlhXAISZP/1m5MW/0hURmL40f7bVh2oRnb76pHTk3/oPAEGsliYofSeWjgMUN6AkuSV141tuKL4LSG2hBt/ST3vP/NfKO2aVa6i1XvC/XZEZp6codFh+ERHf6gajd7dQpV08HVJcB6xSqVAWYgCQivdeUjXFrSuuCc6lTGhp13B2LVgt41UCh6XX8YzyCv97gZ+5tvDnUG7Fla/Wx9MtVensIk6/YyQoFd+CQIBA8VIRq7V8eScrH6Xg13Hz0TBlM1N1Azi7kv2ziH2VYfuz2ouqDSspkOpdhNKDEEAUAgURIFAUlxxLNoAQWra06FM/fvuMhFAAT30BkPl4BeV1B3zrd/ZmP4eI1YIP+Bfwl6ov0dNdMO3qAYBSyhhjTEJCJEkSghu6jhz9hkKaJo6zqQQgxDItWZaZxAQKQs6wrH6pn+Xy8c9lV/1fUv2Ff2ZvtebVAlC/K+idWm/1JVnWNE1TAy2trYahj42N4gylS6v8jyr/v9oPB7p6zVpFUcyCyajkd1SKpwxI6bTNIvj+A0mKb//frIX38b+sY1oSGO/P3KsPQCgBSsETe0WRZVkJBsNf+NIXr7rqqmQy6bou+BwA7ymdYT2qjlhxiSlw7hICH732Y5s3bykYhhBCkqTSkvtNJUBlpaHi1P251snbv/KP/sVWv3jhQCoCQ6CWBIiy5AGlTJIkWVEUWdM0LjASqfurd76HAHvqqadMy0QURQ+nvDJIQJKVstcEhCASoLUcBiSEQEdHzzUf/ICez95x+62JRCIYDCIiYsXHQCR/eXmc56K/ReXv+/7ZvqFobrxd8TappO6ZqgXC4XA8Flu1es3lV1zV19d37NiRocEBgdwyTe7ySlSMSAhhlLGSrkQCJV9o5r0gAiUC8cTxExs2bXr/NdcUDONU7ylCiKIonhNdvBbik/0/x3JXnafZXSOY9fGWdxdq/rvf9QRa/A0mMVlWNC0QCASXLl26cuXqSy69/I3XXxsZHpqcmtTzWe5yzvnM3ypvABYdVjrdTax4sEIgYnt718mTJ3N5/aJLLlm2dPnQ0GAqlVRVtfjJ0gZULvath/M1hH2O1fdkilI699bMx4+a5W3lzQefqiWe9CuKHNCCqqqtWr36o9deW9/Y/Nq+vcPDQ0BhcOA0QeScY7V+8P7ibUDZLlC/9vdbUUQkBBzHJkB6ehYlE4nRkdHmlpbzz78AKB0cGhScy4o6zUIWv7G8FfORRpj+DfM9KITIiuK4riRJ6NuqmcjazN/z2/PZVr8Md/ktEQAFoLIsM0liVNqx45xrPvCBiy66IJtN792z1+X89Ok+s2AIIYQQWEtBM8oY+KM6mBVRQERCwSwY4VBdZ2fXB97/17phHDt2fOXK1UtXrEgmE8lEXJEVSZI8rQgUKAAhtGTI5ue0vHn1BQCEoCQpn7j++lw2PTE+WaUVq3cBi7tVuluYe90rin7GbhFCgFLqOfh1kborrrh685az2tvbNm/aIElsbGIymUwODp4mBF3u1vrukg3wthM9sYHpLrQfzwMCQnCXu+FI/dKlS77ylS8ZBXP37ldlSd62fUckEhkbHbUtW1FVSkvyAUChKkg8g3TX+re5t4RSikK0tXU0NDRt3XrW/tf2VTlg1T9YWUlf+DSnGa+6WqgEvEApBQDHcZYsWfq2t/1VMBiyHfuySy+mjN5y8+29p3pfe21vPpcRAlHM6pwwJlEffDRdSZS8MajgTpTalhkORxLJzMKenr9537tXr151/MTJvt6+JUuWrVy12jAKiXhMkiRFUQh4So0CLR9bmHUb3qLtBkKIpmktrW0Csad7YWNjw+HDBzUtQIqHoCK1b/KbKdQGF4oLxwUnQLZtP2fbtnOSiWR7e9unPvnxnp7um2++dd/e/UNDAwMDfYQQLnh1iD5tAyirhBtlK1NOAfjPBBThPc455zwUrnM4X71q1coVyy679CIuxJ69+1zH2bhpU2tbWzwRNwxD0wKUebdBi1qIkgp2WPk9eMs+PaUgBG9paZUVrbW11XGcFStXjY2NpZJJRZZnZHDelF2ZjtZ5V+h5nKZlNTU2X3rpFU1NrcPDQ5dedskXvvDZhobooUOHf/Pb3xcs8+iRg4WCgVjEn2tKFxLCGJOqgy6YlneixFs9H8YAYFtmMBRGJEuXLo5EIoGAtnXL5k0b158eGDrZ29vR0bll61ZZkicmJihQLRAgUA5qfIoUK/bT51nPIuVQM0AFAkSSle6eRYWCvmrV6ksuueSNA4eWr1x57NiRqlDRg3nnucv+mL5aCVJGBQrHddasWXveeRfq+bzrul/60heuef/7OHdd7t55170vv/KKkc8NDp6mlArEObYdCGFUYlVLXm0DoByh+Q8xACI6rhOJ1AOBzZs26kYhoKkLFrRefunF4XD49QMHk4nUuvUb1m/YYJlmMplSVZVJMhJB5vJJ4MwplGrxBAquy9sWtNfV1auqsmBB2xe/+LlTJ0/phtnQ2DB4+rSqqsKLE7GIflWEYN5mqKgbCFLGLMsKBoPnnntBT8/i0/39q1ev/t6/fnfDhnWWbRVMc3Rs4r//6xeWZQ0N9RcKBQBKzoRbMkoZlDO/hMzYAH+uwYOrEQgBCrZlBwIhxxULe3o6OzsLBSMYDBCCq1et3L7trPHxiTcOHAyFwpdccmnPwoVTsZhpWoqiVhJCJVT1rWOfQAgQRllbe2d9fd3mTZtNx7n66ivWrF61a9eLi5cujcdjhq4ziaE/44fTEidnNPieIWGEEMsyFy5act75FzqOOzY6du1HP/KNb/x/9fV1nPNMJhMIhm677c7nX3iRc3tsdKQk2ZUc+0wzgIiMMVptcKehQiVhQ1LxUtFLTQrXsYPBsMvd7du3ua4rBAaDAcdxotH6Cy84t6O9/eix4ydP9S1esuiqK6+UGOs/PUAQGWOIwu8c+hPJ8zG6JWUMjuO2tXUSpNt37AiFIrlc5uKLLuzsaNcCgSNHjy1etGjgdD9QhkRgKS+F/oTTvMSfUsocx6aUbj1r++pVawcHB8Oh0L/+63ff9953e75kPp8HQuPx+H/8+88sqzAxMVooGEXJPpOAVccBMF3rAvGRAsqGoWSLbNtWVVUQ6OnpXrZsaTabo0CDwYDrukKIxYsXnnvOdkQcHR1zOV+/fv3ypUsHBoYSiYSqqkCIEPimM8hlT6AIBNBly1cahv531338+LEThULhqiuvCIdCixcvGhoeKRSsUCg8MTHOqCQEx9LDW7W5g2q/02OaZkvrgvMvuCQYCPaeOnXRhRf++Mc/WrVyheM4ksQKBVPP6/XR+rvvuve553aicEdHRxiTpv8A4kyICQAYZVLFPYRZodHpStEjRyDalh0IhYHSs7dulRU5rxcYY5qmIBIuRDAYWL9uzYb1ayN19bv37DOMwmWXXhIOhft6+1zOZUVBIQgR6Edo57X+QCg4tr1o0WJV0ZYvXXrdJ67f+dxOXdevfttVdZEwAPR0dx85dqKtvV3P5fO5rBBCoMCiU4KzZLWgKhhnlAvOOV+9dt3GjVvGR0ez6fRXvvL3//iPXwkGg47jyLJsWU4un1c1LR5L/Md//GfBMCYnxw1DlyQGFQZJkWWBMyk2hDDKJAo1cgA+YkgVAFbMNaOnA6jj2IqsmJbT3rZgxfLltmUZhqmqiqLIpHizGAqFOtvb2tvb3zh4+I0DBzZt3LjjnB0TExOjoyOqolCgAsWbUkJlB33L1rMmxse+9rV/3Lx50xNPPpXP6+94x9vrImEhRDgcamluTmeyHR2do6MjjuvYti0E9xCtan2MZAYTg1JqWVY4HN6247ymxuajRw4vXLjwZz/7jyuuuMw737IkuZzncjnuupFI3R133PXMs88J4Y6NjbASvklK/l15/WdSGBhlrLjcMD21PGvGGsteCBAgjm0raiCTyW3dujkYDLquqxtmMBiQJOZZMIGCIGluatyyeZNlOc88tzOvG1dccUVb24JTvX2GYSiKiuiFi+KMjqIXVNiW3d3dEwgEow3Rb33rn2VFfva5Xbqhv/3tV4WCAQ8ZbG5ubG5qbGpuyeSyfb2nOOeu6yJ6gSkWU+Qw/XY9WpBtW4uXLNt69nY9lx8aGvjABz7w7//+k+7uLsdxKGWMUUSSyeZdx1U1NZ5I/OQnPy0YxtTUmK7rjLEy5OFjZVW5X2UBoJVMCs6SjCyhENOhr6I2oIWCnk4mjh8//thjT8iSTAC5EJNTcS4EAC2n4jnnDdG6j//dR/7pa18ViHfde39dtPGrX/3Hbdu267qOKCSZwTQ8qhakiUAAAQB6Fi7q7+//8Ic+FAgEGKXhUCgYDBBCLMsWQnifampqOHjwQGdXV2NjCyFEYpIHn5XvYZpjQin1AMetZ29fuWptX2+v6zo//vGP//Vf/084HHRdl3nIDSG5fN51bIEiHA4/+uhjQ0NDLrdTqSSTWDnwmiMA9ntBRSOMQKAWG20mVQmqHFSCBBzbCgaCE1OxrVs3e26Z63DbdsLhUNH+AACAhwh2d3VecP55tuM++cRTY+MTl1xyycoVK/r6etPplKKoBEXNoMt/PY5tt7V3RBuaFFn6wAc/NDo+EYvF9u1/PRgMXnn5pZbjAIAiy56i6O07vXffaz0Le04dP8EF566LQiAROCP76tnbpubms87aTkE6efL4li1bfv5f/3nOju2u6yASD+umlOq6YRZMJETT1GQiccMNPzYtc2pqQjd0D1kASmHOdfdBEaUNAB8v0x8GAgCp7U8hACAiUOo6DpOY5bgSk3bs2GaZFmXUsmzX5ZFwqCp7TIFzHgoFd2w7a82a1QcPHnryqaebW1re9vZ3AJDT/f2MsWlSA1VYJCEUuOtu2Xq2YeiKou7cueuOO+96/IknuRCmaa1bu6a5pcm2LU1TgVICZMniRU8++bQkSaqqDPT3AxAu3CI8UE2u4i5fu27D2nUbJiYmE4nEpz/9qR/+4PutLc2O4zDmnU6klBVMS9d1QlAIEY3W33zLLc8+txMIGRsb8eC5MqxfdSMwGxhXOlPTvMyy7S16oTCTh+u/emJbdjAcnozFNm3cuGBBi23bjFKjUOCCh8Mh/6V4R0EI0dPTffVVl1PKnnzy6b7+/vMvvAiAnDpxQlHVae/3P7cdu6O9c+HCJRMTE8lkStXUC84/70Mf/MDHr/vYnj17d+164YrLLgMGhACjlAuhqkprS+tdd9+zsGfh0NCgUTCK8IzPElNKDaNw7nnnd/UsPnHseHNz049+9INrP/phxijnnLESXEYpd0U+nxeCewhgMpH6wQ9+aDvO1OR4Xs8ziZW15WzKZ9rrjJWhCEKmUTwrCZlS2AkzklNQdLSAc5cC5Qhmwbzoggts2wZCKIW8bgCFUDAoUACpgkI556qq7ti+7fzzzn3ppZdfevnlZctXJJOJTDotSdJsDC1ElGUlnck4tv2db33rm9/8p3e9651Lly4NhcKrVq38/U03FczC+eeda5omEiKEEJwvXNg9ODS0c9fzoVAwNjUJhHj4cNkj5S6PRCJnbduxf+++9evX3XTT79etXeO4rrc3fjnQDd1xbCBUCNHY1HjTH256+ulnKIWxsRFazk/OD3Dyfpv6qVh+LY9VNhlr86uwiHB5UUYmneSOtXPXrld2746EQy53kRBFlsYnYqlMltEaugWRWJa1cGHP//zyvxvq6o4fO7Zh01ZJkn2uelXI6lmtdCZtWRYBmslmujo7jUKhYBayuezq1Su/+LnP3nzzbbue/1MwGHIc23Ec07JM0/zcZz7ZGK0jBLp6ehzHAQI+8QfbsZcuW55JpXQ9f8EF54WCIcdx5CohACQkl89bpukdnkBAGx0ZuePOO7SgFo9NcZfDTDbDPBKuTGLMzwX3qSOoYYqrd7CSbwJCCHDXJQiUSZNTscsuvYQQIgQCBUpJKpkJBQOapgohSpwCZJQ6rptMJpFgW9uCrq6uu+64q6W1pa6ufnhowMtqVcEkJRRBCEQUnR3dyWR627az2traCCGMAUFct27NwODQzbfefuklFzc2NriOA5QKFNH6aH199OGHH21oiMamJtHHgUJExqQVK1aOjo7XRULXf+J6XTd1XQ+FQ7IsCyG8zF42k/FOFRAQQjQ1Nfz6f37z3HO7VFkeHx8tpogpUKBndH78CB3FaRFALbMxO0ZcTO95IAsByGZTnLuvvfbao48+Xldf53KXu5xRyhjtPT1UKJhlG0uBWraTzqTDkVBAC6RSmauvuuK66/72+LEj7R2dnV0LLcsEqFFrgAIppYahU4ptbW2nTw8wSgOBgKYFmCQhwS98/tMShe9+93uIRJZlChCbiu/b//obbxzgrjM6PIwoiixMREKIEEJVA1OTsXQ6deFFF/X0LCRALMvp7T2dy+UZY0BJNpstmGYRREcRDAZGRkbuvueeukgkFptyXbeY/JsL58PqfwKfDcCZ6zp3IrtqW4pWGrHoaAqhBoIDAwOXX35pMKi53BUCFZlZppXM5Joa6hljBMB1nLye17QAEIpIKAXu8nPO2fH0M88MDQ0uW75ydGS4fFymY2dAGGUyk7aevZ1RBpQ1Nze5jqNpmuCCC7Fs6bL/+u9f1NXVnX32WUePnRwaHnFs55ZbbolNxbLZlBACfGEPIgkEAkySVVX+4he+2NzSikLIikwpJJIpWZYFFzk9Rxn1XG+B2NTU+Otf/2bnzl2KrIyNjXh633OBZpd9qOatznBDyezAPMyTzYCEEGK7djAQTCVT4VD4/PPP1XWdAkWCmqrm8/lsXm9pbCAECwVLkiV/KtTlTiQSWbJ06c033xKpq2tubhkaOi3LMqlRokRkWZZkOTY1NTox+exzz3V2dCqqappWXSScyWQWLVokydKvfvWbPXtePXz4CAIZHBp84fkXLKuQy2WL9SolKiYAqa9vdFx369Ytf/d3H7Msk0mMUqrIUjgctCzLcV3KWJE8jqhp2tRU7Nvf/o4kyfFYTNfznpM6W85rpiLxM19KbijMnoeCUmabUlbyc2fVSIQIRMGFFgj1n+6/+KKLotF623E8AVFVJZ5I2Y4brY8I9BOxkQChlBUK5orly3TdePLxx5evXOU6TiIekxW5ymtHQgAEQdMsjI4NW5aVSWWOHT+2bdu2qXgcCIk2RDVN7ejouPOuuynBdCr9p5f+dOjgYc7dVCrhcg5Qif9RcFUJNDU3O45z/Sc+sWbNWsdxNE1VNUVVFUmSi6m7UkaPcxFtjP7ql//z3M6dmhoYnxjDEjQFtEbEBD5EDUkNRiUtEd9mtxZF3A0kxigFSimlFCgQmM4TKKH0tGDqnDvDwyO/v/EPAS3g3YBAIcssWheejMWNglVyNJGAAEDPkWKM5XX9a1/76qZNm44fP7Zm/cZwJOK6zrTiFoKIXHCXM8ZGRgZRuK/t3/+Hm24CYLFYnLsuBVowC8lk/IMfuubJpx/7t3/9l3w+6zqOZZkAhBBRNpOIJBKJEMTly5edf8H5DndC4aCsKJRSJERwwbkoZy0EoqIpo6Njd99zd319NB6fch2HUVrOttbSPz4+Q21c0fe22RBJ7wckSWpoaAiHwx6cMrMip0QBIYgkn8sEA9oD9z944OChSDiMQhCCnItwKFgfDun5vMeoIQSJIFisVhAECHe5Isv/9n+/XzAKyWRi69nnuK4oeaPCb54QUQjkrjs+MRoOh++/975DBw+4Ag3DRBRmwXQdx7Is07D27tuv67plm47rFEt/kJRkQolE6mzbuvqqqzo62iktFTUi8ewzhUqhKOc8Eorcfdfd4xMTAJDJZIrZcgBSXfhSy+nHmuaB+tX39GpMrEKpTMvctn3HV/7hH2zbqgF1VAgsQAEKZsHlTj6fu+kPf/R0PSJBgQLRQ7Wy2awsSwAUCaIALOlkKtFsLrd188avfOXvjx85EqmLrF67rmAYlLIaeSwUlNJcLpvNpgHgzjtut0wzr+uEENu2ORcAdGxs/JmnnwqHQtlMmgL1FrfoCAsMh+uEEE1NTVe/7SrBOS3SxREJokDE8t4TIYiiKBMT47fffkd9fUMymXAcm1Hmc35mDbhw9lovijNfxplPAREp0NHRMVkJ9CxcaJlmDeJm6SXvgnLZbDAYfPqZZ/bt3R8Jh4UQSAgKFFy4XOTzeV3Pq4pSiugICoKCEIGSxHK53Oc//5lzzzv38KEDa9dtbGpqtW3bz+3yJ5oYZYn4lKoop0717dq1y3W5bZuO6yAKIfDJp56ZmJhgjBmGUWYiIyFCcEVVo9FoLp+/4MILly1ballWsfANSdGfqWTKUXA3Eg7fecedw8NDEmWZdMrHQ8XZdHjNtEMtFTSnYS3JrpiYmNi7d/+ates5F3NyOwkFatuW49qmaf7Pr38rRKn81jvanHOOqXTWtCxZlj3dQrD4BkQiUDBGf/ijHxKEsbHRc847H32h+TSeAFBAJJNT48FQ4IH77z91ss9xBOdICTi2++ijj8iynMtlSyyx4jcILhqjTUKIUCj0nne/y6Mue6lvSqngwrZtgCJrDQXKkjw1Gbv9jjs98bdtm3oKa/ZICcvnupb+KUER8+HZo2eCSDabGR8fq6uLdnV12ZY1S3xQqfbT87lAMLBz585nnnm2vq6OC04IcsE9MI67IpVKcZdTiSERBEq/hIRSphvGmlUr/+nr/3TixPFAKLRl6zajUKBlGlmlIocQJIyxgmHkcplYInHX3XdzjkIISZbHxkZOn+5TFCWdSUlMKu+hEELRtLr6aDKZvPCCCzZu3GDohifRgIQB6LrhpW08cXC5G4lE7n/ggZHhEVVR05kUpWU+PtTW94jltZv5Pl9CZn6lDh6Ubxg6IZBKZ5evXMOFAKjNUvZsFgVq2aZZMCjAb3/7O9M0JUa9zBcWr1I4Dk+l00CAUurzxhARGWW5fP76T1z39quvfm3/vrXrN3Z0dFr+XYdKnsZzqGNTkxKjf/rTCy/+6U+KohJCdu9+hTFqWqZjO35YzeVuS3OLUdAlSXrv+94jyVIFfaLUcd18Xi+6v0CQoCTJyWTy1ltvq49Gs7mMbVuUsjmjo4pnOTcoQeez+sXybkTLsoDCVCwWDIebm5sdxyUzCGT+kIQC1fM5LRB4/Y3XPXCCV3jCKBAR0TItPa/Lklz1VaUz6zjO9//te9H6+oHBvosuvYIyWlmpSjVIccMJIfH4FAD86le/TqfSAU0dGhoOh+tS6aSnLry3e3hqXX10Ynx80+Yt27dvN3SDMkoIEYiU0XQmKzgvE3a4EHWR8P333997qldTtXQqCWQG5Xi62awUNsGcLDA6nwi30sNAoG2atmWNj46tWbfedV0KtKKaARzHRkRSqQegruuYpiHL8u9+97tUMiXJnh4o8uUpBVVTCRDGqCTJ/mI4L41mWmZHR/sNP/phOpUGSnacc36hUCgdF+IrDvSqTaih64ahnzp16vbbb1U1LdrQ4Dp2NpORZKnMhHQcp6Wl1XZs23Hf+c6/qouEXNctNscAwrlIpTOyIpetEmMsk8necsutoXA4l8sUCoVyhqCWvJ6Z3+Hr3YHzQ1B9+6fr+XA4PDIyvKCts6GhsRwlAVDHcdraOjRNQxTlwAwoNQxdVdXDR47cffc99fV1rusCgKKooVAgGAwoiowEC6apKDIt+dXlQ+ApoksuvuhTn7r+5MkTy1euWrRosWn6jEG5JooAEmCMpZJxzt3du/cYhtHY1JhOp1DgNM5TW3v75OTkipUrr7zy8oJRAEo9rcgoTafTtuXIsuxZT+7yunD4qaeeOnnqVCgcSqWT3j7V0v4VPwHnl48kOD8b4P++fD4bbWgw9Hw6k126fIWnhYCC49jNLa2btm6TFdm74dIJpJy7hYIeCARuvuXWWCze1NgQCoUCAdVDRlEIT7nZtqMoClacN0SBQghKwSgUPv6xj23dsuV0f9/5F16saRrn3AMJoFxFWrKJiJhMxiRJkmWZUTYxOe5F3R4c4jhOc3MzYzSdTr/rne/s7u40i3YFgQAXIplMe+V2RfYypYZRuPmW2wKBoGNbhm54YOL0tAhWuTxzr77fKXpzOQRCSKFQaGluBqDDgwONTS2BQIAg4a4bjtQvXb56YmLC5QKgmlkK4B2CwaHBe+6+r6GxUQguBPcKvstXZhYKKIQsy36CpHetnHNJkv7+i190Xdd0nAsvvsw0TT9v3p/DYIyZZiGTTTU3tyQTcbNgMsbKB4Bz3t7RNT421trS+u53v8ux7fLvMInlcnnHcSmlEmNEoHB5OBx+6qmn9u3bH41Gs5l0MT1Q/kwpu1kWf/R7uzNcI78wz9sNrUAUCACGrkuSpGna2Oiw4KK7Z5FpmqoWXLNu49TkhOM4Vb0OihgR5YIXCnooGLr9tjtGBkdUVUWsyvggQS6EYZgSk1RN86HQIARSAN3QV61a+fG/+9jp/v4F7R2r16zVDQN8ishv/BlluUwmmYgPDAywYhEceImUQDAguBgbHbvssivWrVujGwV/XV8mk5UkiRDhNQQAANO0bvzDHyUmERSZTHWulFQXtiNBRKjRH2DGmYA3Y4QrEAUSoGDZ1sT4mMQkPZ83dH3R4mVbtmz92HWfDIcjU5MTjY0NjNKq3/NKZCg1DF2S6MDQ4H333x+J1KEQFc5eUZIEIuZyOSBEUVSgnioSBJGjoECNQuEjH/7Q2WdtOXT40KatZ0ejDa7j+LWqv2afABkaGtAN3ZdSB9d1Gxqa0qmkLCsf/MD7KQXvFCISxphhFBzb9QBHRil3eCQS2bXr+VdffbV1QUs6nfIOx3xS7VXeqBd+Vtpe4TQvCM5stH1epus4qVSSMgYAmUyqsbHx4kuvjNTXn+4/JctKc1OLqqpC8HJRZInHD4hC1/OhYODW224bGBjUAhrx5MX3O5SyZCpz+MgxVVUkJlVowQIFEk/v/8Pff1mmdHJyatv2cx2n7ALA9CcEGJOYb708f6YuUjc5OXn22dvPO++8fC5f3B5EoDSXy0uy5DquJDGvutC27T/cdBNjUiCgxeMxSZJmLDRWt3eDWZCgsrLCadgznUdnMT9ZHbjgjm0riiLLSiIeP3TowB133HHLTTeOjYxoqiorChc+TilU/Eqg1LIsxmg8Hh8eGlEU1UfJrbQrch3n9TcO5nVd0zSP4V28cMEBSF7Xly9b9oXPf66/96SmBdasXW8YBi2l+8tLD74wmZSyta7j1tXVO47tuO6HPvTBYCjgepXTSCiltmnZtg1AXNeVJFkIDIVCO3fuev75F7u7u9OppG07pcRLrR2AGfxNP/wA/4tAjPj7zAF4OT9FUQlBXdf7+3oz6UQ6lfAEFiixbauayVMqz0OUJdm27Z6FPYsWL4rHk1ygB7t7jVOQICIHwFOnel94cTfnQlVVD3bFUuxAKWRzuQ998JqLLrzg0MEDS5evbGpqdhy7uvavZBIo+HwjQggJh+tisfiqVWve9rar8vk8Y9TbYI9PKMuSbTsC0YvYHdv53e9/T4CGQ8HR0VEmSX7zVq2h8cz1ljPqEIvX+KYLEglRVVXRNCzmiUDTNAAqAD2iQ9lBrKL1ACAhsqw4jrNyxYqm5gaXu/mcUSiYRa1aPJtIACanJl/avful3XsoBUlWgIKH/QuPWMu57bjf/tY/q5o6cLp/67YdFW+qiM9RgFLaiHqpC8IFVzWNAMnl8n/9vve1tS+wbauY7KIgBNqOw7mwbc+JwGAw8Kc/vfTiCy8uWtgdT8Qsy5I8FjPMIP0jUjIzIsBpiUWYXu9XlOo36YYCEEKCIS0YChJCbMtqXdDes3ipF+Bzzi3LLic8/BLihe2yLCOB9Rs2SIxJjCoyKxTMbDaPxdI/j4JHHdueGh97bucLe/e/oakqBUo8xw8RhQBK9Xx+6dKl//yNrw8NDJimuX7j5mJ4XC1oQCvFdkJgIBDMZrML2ha8933vKRgFL4YXAmVZjscTU1NxPa+jEEgIZcxx3D/efDMAjUbrR4aGSpb8LdZT+SvCp+0PffPrTwq6HgwEbdtuXdC245xzCRd19VGPaWwUCkUQHad/jFJKKdM0bd26tR7fj0lM0xQUmM3mHZczxhzXZZQqspJOp4eHhp565rne/tOhUIhgRdxQCMZYIpn86Ec/8u73vOv1/Xu7uha2d3RallmOo0siVnTYBSJlTJHVdCp1xRVXrlq1QjeMYq0HBdcVU1Mx27Yt2/FaSEXCkZdffuXZZ59dvGRJOpUsmGYplCs3SqnUfNVEQ/02AEiF9TyjMuTNqKBycJROZ5jE6qPR1evWnzhx5NDB14LBkEfo5I4L05p+lh4Sk7nAtra2xYsXOY7NSt6eokmSxCzLzuXyKITEGFCGSNKp5ODp0/c/8Eg8kQwGtGJwXMKsATCv57///e91d3UfeP21NWs3MEn2CIfecUevsg3QC740VXMcS1WVa675GyFEKSMvFEVJJpKO42IJh/VcoN/f+HvHcZuaGgcGBoqwhy/rWyTWzU5ARzJjb6oNRTlFRt/CiTIKRigY6ujo7j914vV9e13XyWbSrQvakCBQKnmFx9XRCKKQFMV13VWrVrW2trqOSyljFCijEmWqKjNGx8cmE/GUd4OqqgkhpqYmjxw+8uDDjyGSKqIgQaDMKBQ6Ojp++MP/OzkxkU4lV69eZ1kmpVDxS8rIGICiaJlMdseOc885Z0c+ly8aHgBCSCKZVGTFC3ERRTQafe21159++tklixdn0kld1yWZ1aTqwExwrez5YM1WLzWev7kN8G6oYBiWacanJvt6T1LGgEI8PhWNRqP1DYLzumi9mAZ+EUIIKJIsOF+3do2qqQKJZx49SynLskeaMwwzkUg2NTUEQyFJkrnLM+nkK6+88tgTTweCQYAqPqEkSbF4/J3vfOenPnX9oYMHg8FgS8sCx3EIEEQERC/O4ILLsgIArutec801wWDQ8z4FoqIo6XTGcdxyqx3KqKaqd9xxh+s4bW0L+vr6ZkZeNVvU+RN2cwCiM/P29M21uEJkEksm4m+8ti+emPK6jQKlrmNn0qn29nY9n29paZmlvoVJElu/fr3golJ/CZQyhkgs05IVKRjSxicmMul0T083ITQYChEk2XTmqaeffW3/G5FIRAj0MzwYY5ls5l+++39Wrlze19u7eMnSMgW4hI0BChEIBHU9v2TJ0quuulzX8+XojFIWjyUkRgUXFCgBjIQjhw8fefyxJ1asWKHrei6XKzZ/8VF6hBC0mA/zhxs1WM44g/ED/6sTUOI9cM7Hx0dQCFqOtYGMjA65ghcKRiQUmZaN9tivXPCWlpY1a1fbtkVLLh0ASBIzjIIQQmJMU9W+/v7du3enEollS5cQAC0Y8GCP+x56eGxsIhQKFjV4yf+zLLsuGv3pT3+s6/lsNrt02QovfV/ifXLKJMYkXc+9613v7OjoMAtWMSejyOl0OpfLlWBzAKCqqt522+25XG7hokWnek9Na7JCKSBiXV1dOdSgsxDiwNdWa07P6U3FAcV8bbFJVMXHR0IpzWUy8akpRJQUGaobZSGiLMuO465avbqzo9O2bfAJEHLQ8waTJEVREsnU4OCg6zhPPPFYXSTc0tysaoFQJCzJUjKZfODBRx3HlSTJQ7A98EtiLJFIXHHFlZ/73GdPnjhRH21oa+soE3u54Kqq2bZZVxd9z3vebdk2LTKzEABGRsYoY0IgZRSARMLhU6dOPfH4o4uXLsnns6lkUlbksgtPGbMdp6ur+z9+9vMFbe0ud4swX/U5mI2OOwvnCim8OTe0mGjxqFleqOMx8xAxkZjirivLMsC0ul+UJFlwcdbWrVpAQ4ElhIIyJhkFkwsuy4wA9Pb1ZdIZBBweHnrgwfuXL10Sra8Lh8N1kbpwKDg4PPT0s7uCgYAP3SKEoMRoMpX852998+yztx07enTR4iWBQNCr0wNCZEnJZjKXXHLpxk0b9XzeS2rKkpRKprLZvKwoHgZFAILBwCOPPJTN5RYtXnjs6FE/qF5sfESpqgX3v35ww8bNiiR7vvVc52AahwPeKhQxgy86/Qh63YsymbQHeFHmMy1YrPaXFXnzls1cuCWAqHjFup6XGFMUZSoWS8STuXzO0A1Zlo8fP/bK7t1LliwNhiLRhsZwKBKJhI8dO/H6gUPhUFgIQYAgIAIhlDmuq2mB//jZTx3XTSTiK1audl0HESVZdblLKbv22o9KHjMeiCCCUjoyPKqpGgoBjBIgoUBgZGToscceX758uW1b8XhcVuRiTEGLwKIsyZZlHzlyWFW1VavX2LbNPADGtxgzUTqsgdpValff/AbMaIDnXRxjzHUcx3VC4bDrur4WYUiZ5HLR2tq8fPkyy7QJFL10SWKmWXAdR1YkwXlsKm5aZiIe975ZC2hPPf3U6dN9ixb1BEOh+oamSDgaCoV379k3PDoWCAREsQmh169MSqVSO7Zv/+dvfv3UqVOEkK6uHsuyZFnR87lNm7ZcdOGFuXyOMopIJCan0+lMNqdqCiIyoAQxFArdd9/94+Pjq9esPnHseJnsWmoJSgkhiqpGIpFQQD09cHrNuo2RSB0AMCZV2+QS/9l/AnDWss+3EgeUmcD+BxKklA6e7nt+57O00qaFCCHC4TAAbNy4saeni3MuMUYZyLLEGMukM5IsSbKUTKZty9LzeiaTkRjL5TK2ZQW0wMMPPWToucbGhlBADYeCWkBTFfWlP+02TVOSpXL0RDyvNBH/+7//0kUXXXjy5Inm1hZVU4XgLucfvfYjkfqI63IggCgkiQ4ODquq5rECACAYCIyPj991992LFi9yHGt8fFySpfIIgHLfso6Obsqkb33rmwu7uwuGefbZ21yXy4pCKaOUAqnqMjRHhqDCNMH5B2IwvbgG/GePAiFAGTXNwvj4KC0ROrxIUZFlj+qdzxd0XfdoWShIIp6wbUfVNO6KZCrtujyby1qm5XLXC+4kRvN5/a477wwFVE3TZFlSZVlRlIJp/eml3apXX48lQIxQwQkX+O8//UkwGB4aHAoGw6ZZWLJ4ybve+U5d1yllhCBjLJvNpdPZUCjkwauIWFcXefjhhyYnxlesWH7o4CECFUDDEzfXdZtbFjREG1euWL550+aP/e21p0/3b9lyVmdXh8SoLMvlQwC+3r44D+bEPHlBvqCyuPzFJnC0WDVQRB8pkxRF9RGYCQBNJBOqqjzz9FNPPvlULmtMTsQSidTY2MSRo8fr6usZZZblWLZt2XYqkXK5yzn3fmwqNhHQtN5TfU889li0vt6jZAvuKooyPDL2+usHPWNQ8koJYyyby2/ctPE73/lWPDaFCK7jvP/913R0tNu2xRgVSCSJDQ0Na6oGXrIOQdXUyanJe+69t6OzixAyMjIiSTLxNfaiACjEsmXLHce+6srLC4XCVVdduXjRwvHJqXe/+73BUEjVVElSqAedzzJIp0KXQ3xzzLhy/30o9SvzQGwghFKGBLnrMsZYsXAAwFfe7SlC2zILBd123LvuuotzwTlXFSUWj4+MjamqKjHmuq4Q3DbNiYlxgkRwx3MwbMtKpuLhcOiJJ5488MbrTY1RIbjjOpZlypK059X9IyOjgUCAC1H2t2VJnpqKfeqT13/gAx9JpxJdXT0f/siHTMtkjAEBL+8YjyXDoYgQwvOIIuHwfffdf7q/b+OGjSdPnPCyqICV/rO2Y7e0tqpqIBDQtmzZnM/nJUn6xCeu6+vv27Rpy/btOxrqo7IsUyr5+nNO4yj+7xIyVXSvUojBGLNs64ILLz7v/AtNy/SKGkr7QCsNx5EAZZlMJhQKvfzSSwcPHgRCLcvu7T9NmYwEJVlyORecW5YVi08xRoyCQUptcLPZtFHIS0y69bbb0qlUKBxCREPX9bwuuHjq6edsy2FUri7spqZl/uSnP4rWRy+99PJVq1balk0ZQ4KKooyPTTBJoQw8nREIaCMjI7feetuCtg5FVQYGBmSpyEgsF7E6jrtixarxsbFNmzZFInWO4yLiZZddunr16kw+e+21fxuuq2cSq6DfMJ00h4izlX+9mYxY2SfwInIUkUhECLJx89ltCzqE68qKQhlj3s1VslGEAlimybkthLjvvnsJwKm+vkwm297WxiiVmCQxiVKW0/VMJksZ0/N5v4sVj8dkRYrFYn/4w42hYFDTNFeIdDZdKBgjI2NPPvVMMKChN5bCuyVGjUKhvb3tl7/65TXv/2vBuXc0KQXHsSenYpFQSAhOKUXEUDj04IMPjo0Ob9y48djRo4hYKncsgr+u6zZEo40NTalk8rLLLy17jpLErvvYtYl4srW1ZcGCBY7jFHtzzt5vZFp05tHuzoQFQXVeq9jiG7xeqS2tCzKZzNTE+Pv+5kOSojJKZUn2TEKxU2XRQSJAaTabqa+PvrL7ld179hw9eiwSiSxobQ1omqzIsqJKsjw1NWnZphDctm3KaJlTxF03Fpusq697de++x594vLGxSZIkgpjOZITge/fu37f/9XA4VGmNjSBJUjqdfsdfvWP1mjUF02SMEiSSJMfjCddFKjHvqjRNGx4euffee5uaWxRFPnXqZDntXlaklmmtXLU6kUisWLninHPOkWXmNWNExG1nb6VA7rjzntbWBa7r+qQO5g6j/PQ5euY8D/i5sFhuMSkral19AyKOjo0yiV7/iU9zgbKsSFLRIBRDE1K0Y2bBdFybANx44+9PDwzV1UWCoYCqqpIkefjSxMQ4ANF1nVT3jaSMGoaez2WiDdG77rq7r/dUS1MTALUdJ5vNWZZ13wMPTU3FtGKHCSQgSKmniVEolBEZ13Ut01q8uJsQIpAgQU0L3HPv/cPDg9vO3nbs2BGv8YgfwRFCKKrSUN/Y19v33ve+p6EhqqgqowxLjaCvuuKyvfv2GaYVrY8KgR42PBOn81fsldhZxcCMzuouwfSqbl+2iXIhGpuaJEnWdb29re3Uqd6exYs/+7nPW7ajKBqTmP8clK8pnU7Jsjw2NpLNpG3LogCSJDHKLNvK53OTk5OqouVzOX+45/kAlNFUMoHcFYL/4Y83UUo1LUAIKZiGbhiTExO333G31yMSoVRHhsSTBK/KjlLqdVBsaW7s7m4PBFRFloeHhu+/956enkXBYKC/r1+S5UqzXSQEiGM7rS0LxsbHg6HAlVddkc/niywCr4hDiC1bNq9etXJ0dLSjs4sAkSTJu+saUg3lCMAHW+McJ2BahStWNW2nQJsaWwCFLCsLe3q++51vPPTQw5u3bP3ABz9oFExVDZTiw6J7SgAoY4WC7jq2bdux2FQ8kTQty3PDbceempqKxWKyJOl6vohkVPagmHiKxaYi4XBfb+8DD9zf1rZAYgyRFAqGQL57z6uPPPpYOBwSrqiUHFJgjHLX9W7HNK2Aptq2oyhye1tre3vbQw89NDExun79un379yIirVS6Q5nLpWqB3r6+t7396q7OTsPQXe4iCq9rmefhfPIT1wEhrW1t3d09qqoqqiIxVmxvAzPrXHCakLMycWxmFhFL645luw5AKROCNzU3BwLhxUuXyLISCYeuv/7jTQ3Rn//XLz/04Q/run66r8+jZ1Va5HnRkkCBIhiM6Lnc4sVLOzrampoaXdcdGRt/bf9rBw+8AQCx2CRjEgChVWPWCFDqug5BrI82Hj16ZNmyZc3NLYlEwnEc27KR4NEjx1YsW97V3WlbVjmL4pF5FEUxLUs3dEVRSn30oK4ucuONN546dVIIHBoc9EdSpdUAROSuKwSuWbP6yiuvLBQMzwXhnFuWJYRQVZUy2tXZdfZZZ/X09AwMDAnOkWAx1PStOM5Cmp5hhKEWm6W64xIhpLWlTdfzO7bvEAJDoXA+n3/HO972N3/93t/+7vfXXffxzVu3ui731CWjrOyYMsoMQxecp9PpUydPxGLxTDabzeVzufzY6CgQKBQMD0WpJjqBh2l7eJ/rWJoWuP222xiFaEOUMYlz5I5r6Pqvf/3bZDKtKKoo5QUZY4ILCqDnSxVI3kgc183n84qsEIBMJlPKB1SmDRYreFAUTKOxqXHPnlfHx8c9M1PsFyG4pmmPPf7ET37yM8dxDh89ms/rI8ND6XTa0A3HcYr1JxX4AWumZuj0V3B6zIxQAUMAgLtOe0enJMlLFi1at26dZVmyJJmmWTALn//sJy+64Pw77rjrs5/9XFt7O+dCkqUiN6fkFBECuVxalqXDhw+OjI4ZuuHatp7PT0yMMybl8zlfXTnx9Ycu0+sgkYgFglosHnvk4Ye7OjoDiiox6kFMff19v/7N7xiTy86e1yXBcRzbtjwPx6t2NwoFgsK7OQ84gRk9MrzCUMu0mpubbdveu3dvMBDyCsdc4YbC4dtuv+Pf/u3/btiwwXHs1/a/MTExkctl5oKBZrR1KG7AHL09SiMXiyX3Hvdm7dp12Wz6/df8dbSxQXgEWkTX5Yj4/33tK42N0Xvuve/Tn/mMKitAaKlPXnEpGaOGoSPBiYmJY0ePZHN5JMQqFDLpDKVgGDqltbo3+qifruMkErHm5ua9+/YeP3a0s6vL22HbthVZ2bVz16OPPhaJ1HHOvS5vjLF8Xi860RQ454VCAVEUz7JvOt007MVLPiEi505jU9PTzzznCpcQIRAjkbo//vHmH/7gR+9+97uu/eiHXnn5Zcuyjx8/bjsO564oHSAsDy+cXvFVfQJmabEyfaye1yq3s7s7FAy3tLT89fveF9Q0RVaQoNdIz5Of73/vu6lUavfuvZ/6zGdcl3sohW8LvM5HWUWW9+/bl81kgZB0KlUoGJy7xQigumuaH3YlSChjei5nGHp9ff0DDz6AKBoaG4FRQdCyLUlit9xy65EjxwKhIOeCUkKAWLbtQRGcC9Myi52OPEgXEQj1x64VJkVJ/IYGByPh8MEDByYnp+rr6+vrIjfeeNMPfnDDdddd9+UvfSGXyx05cjQYDPb19QIhLnf9A0uw6LpjbVCzbANKmreKzTX9CYBt21u3bDl2/Nh73vOuaENDKBxiEhOIjFLTtLwcYSQS/vWvfnHi1Il4Kv2Ra6/V9UIxa0GLTRUYpYaeZxIbHBx4443XKJOGhga9JC0pj0YrN3gGUjWayVsyRhPxKVmWDEN/5OGHFnZ3qYrqMWpd101n0r/61a9Nw6RSETHUVAWACkSvFqw8y6B0Bmb1wpEQJknJZGJycjKdzjz4wEPxeOLGG/9www03fPnLX/7Upz7JOe891TsxOSlJdGJ8lDJaWnpvvFexQcAcBGgKtXjVOEMbAQXLspYtW1Zf32iahcsuv3xwcKhQKKiq6i0u565pWkJwy7a6Ojtu/O3/vPzSy5KiXXTxJblcVpIk6sNqCSG5XAYAHnnkkVwuPzg0rAWCpmXWBG0RKv0DSYlpK4SITU02NTUfOnzwwIEDS5YuYYzJEnNdlwE9cfz4PffeFwqGCCGSLGvBAKUEhSgmUwn1SHOeE+yNmJhR51x8KjgPBkOpdFII9xe/+MXb3/HOn/3nz7/xzW986tPXpzPZYDD48isvI5JkMm4UDABAIarwN6hqO1YLjKtu44vVwS+pdHsFl7uLFi3q6+sPhyM//69f/tPXv/XL//erdDIe0IKSLAlE3dBz+bxlWoZhrFm9+oYffP+Rhx5q71q4YeMWx9MttExTZLqelyV24MDBV1/dk89nJVlKp9JQGeVaHIbo61UH4FscylihYOj5XHNz8+OPP2qbZlvbAsYkWZY5F7KiPPnkkwcPHWxqapQl2ftDCAFCvXmD5fkwXjlNrYoIrymwEw5HWlvbUGA2l+VCcMG3bN36tx/9aDKeVGQJAF7Z/YoW0AZO95NSNTX6p9vhNJ7K9Eexe/q01pyVQKCsupFQSlPJTC6X50KMjY7ati3LcktLy8DAwMYN65saGyzTQeQeNUoIsWLF8vr6+gcffOicc84dGhrU9TwAKRGZi9C4LKljoyPZTFaW5YGBfsYokNpjCkvKAstuKQApFArRaINlWqNjo1u3nqXrugdkSrLc0BCVmLRl8yZPzIUQtmOXHAoPh9Cefvrpw4cPR6ONuVy2xJUr9vUBAkLgkqXL6+saBLoSk1oXtH7zm994/bXXL7v00o2bNptWob6+zrHtG37842Aocrq/t9zaoNIhf64mEdUFGjNLyCrBcrGQCBHRsk2Xu52dHT/+8Q1f/vKXrr/++k9/+pOKLH/vez/QjYIkA+cCKC0Y5vDw2P79B9atXSMxunfvq7Zl0nKWtVgTwQxDZwwOHTpimAXOXVFupTQ7ngXE35wECCHx2GRjY+PgwOk9u19ZtGiRpmnBYJBSAGBT8eTI6FhACxACkiT7PlukwpfHEFZhNQQIUC54XV39iuWr1q1f89WvftWy7a9//Z90vTAxObl9+w49r1PKwqFQb29vLJ5AgplMxo8RYWkgdpnCVDO1Pt0NrbUHlQ97vdJlRXFdsXjRwu3bzlq8uFuRlU9+8vpUKvXLX/0mEAi5jtvXd/qFF1954fmXxscnHnjwoanJyXQyns/nACipmu1FCIG8npdluamxKZvNzAsVLLorxUpFzzJls+kFC9p2v/JyLDbV0dHhNS9PZzN5XY/H4x4cJUsSZQyFKE6fIIgeYRskWk2h9RaHu7ylpTWTTl980YWXXHqpJMnj4xNPPP7E5s2burq6TcuSZQkAXn31VYJg6LrrupUSc6iurZulpqxSJQk1i2FmkHsppa7rtrQ0h8NhSmHhwp7Ghoa6+vCy5Uv+5bvfPnz48Hf+z7/c98DDR44ct21HC2imWXjxxRcZY7HYZPFg+oJcQEIpWFbBde1IJJJIxEsSMNtloy8lUcHGvfBYIA+FI089+YSiyPX1UUVWCRIjnx8YGDYKBVlRAECWixRz31hwVmk17yORACKlNBgITUyObdmylQIVQpzu75+amtyxY4eiSIxSTVUc133p5VdULZBKJgiZOQ64PEFprofkicPMfnIzKiuBSgxct7urY8WqtYahE0I0TVuwoNV13GXLl7W2tDz15FOWZQvBFyxo27hxQ0tz0/j4OBeuVz0hsDwpHUp9qgFR2I597OiRVDJZKWeEWi2MfFYK/alXRAAaj8XaOzqnYrGdO5+74sqrHcd1Bc/mcidOnup6vXP7tq1IUJaVAjGLehUJEJAkBpRVaslKHggXIlJXZxSMSCS8ctWqVCoVjdbv27dP141NmzZbllVXF2GMDQ8PHzxwQFWV2NRYuXsCQq14t1r5+NeWTt+4mezeUjWCcLlA7Ovtm5iYuOX2u1Cg50dzITKZrKqqruNeffXbzj33PInBzp3P/eGmm0zLdhynmCrxm5lSgztKqWUVRkaGkGBRq9R0FqAmOamUH6WEczeZiDc3NR09euTE8WM9Pd2aqgmOU1OTu3Y9PzY+Icuyl6zz8cVIEaGS/JXvAIRw7kajjclE4pJLL6mvr5Mk1tjQePTo8QVtrQt7ekzLCgQ0x3WPHz8xPj6BiHo+700Dq7Tlw9p4hL+Us2IDZnLXwV/HBMXA2iv+On26P5fL7dm95+U9r1KgXt0dIi5evGR8Yqy1tfk73/n2DT/+yb//9N//5m/en81kVFXbsHFzecGKtADA8hyYIj2GUr/PO48caUmb0WJ4bBi6ZRYaGhpeeH6XrufbFrRqmmpb1vDw4KuvvqooCgAwSS4Pn/Dqk7jgZSoBlplklAGA61pbt56VyWSbm5vb2ts4d84797xAQJMkyXYcx3YOHz7MubAKRqksjpDZx/b4jV9V+3qPqFxsWV+D/1465UC8/oyFQqGxqSmTTiuqVl8fbW9fkE5nTdMMBLQnn3hSVqT3ve89gUCgZUHzimUrXNfdvfuV888//+KLLtqzZzdQWtJCpNSMComPXnQGPo0/uPE7q8VB1FAoGHX1Ucs2x8ZGzzrrLFLMxpBcLrdly2ZZll3X9UqLEXkgoD27c+cbBw42NTam0klSqngBIIhC0zTXdSllyZSeSqYnJ8ZPDwx+/vOf6ejsaGpsMHSdC/zjH2+amJzS9ZxRMBijpNr2zj7pfnrbSqxUYMH0WgP/GKyyDpmYHEcCRw4fPnb85PHjJyWJCcG7urrWrlt74uRJ3dBVVZElqa2t+Wtf+4fr/u66J598yrSdJUuXFQpGuc0gFhGGkt6hs/Bp5iCXVajClSLEZDJeXx8dGRl+7rlnW1tbguFIMBSJx5OHjxwNBAKSxCgt04g8L4ig4JXJTMWcLeqGHgpG9u/fu3rl0u6ujnPOO6eldYHt8Pr6Om96diIeO3rkaCgUyuVzvlFgtWmcVen46ilCZTGsareCBGcrPAOAyfEJ0yz09/cJzsfHJ23bCoVCgWBg/Yb1o6OjQ4NDmqZ4v6dq6je/+fWLLr74N7/5TV1dNFof5Q4nAFWtBTysjpDK6zhvDVQqAC7rVtuystl0Y2PTq6/uOXn8eE93VzgcDgRDe1/d7ziOFggU5xuW+qgCUMd1q6q3BFLKMulUd3e3JKmWbW7evGHF8uWO4P39/ZRSwbksKydPnozF44xRyzQZZeWMI8zu+sAsJ2BGtgyqu3tUfxtl1NDzmXQ6EU/YphUMBjKZjKoqwUBg44YNpmkeO35ClmSPHe4NLrrhh9/fumXLiRPHl61YJckyisoUN+rv7kCKFXhnLNrBSkBbadpEPH4qo/l8znGdUDD42GOPmIbe2trS3NySSKQGBofC4bCsqFAV6FPXcat7loPEpHAoHAgG1m3YeO+99zqOE4tNZpLJsbExIIQLIUns8OHDlDLTLHjVetMaU9YEmGtWVdK5WkPMkloQiLZd0PN6PBELBDRKqZ7Pq6q8bNmySDh89MgRWVZkWVJkOaBpiNjY2HDLzTctWbxkbHSsq6unzDyEYt6vFP/jmeYu1swdgV95FOthM6mkqmn5fP6+e+6JhEKNDY3t7e3j45MMaDgSZrLk2XwvRvPGzfqZ3l57kN17Xk6nEi+88MIzzzzd090tuDMyPCwEEkTHdo4eO15XV5/NZMq9jcs0YZihSnEOMK4yzA4ImXP0p48tQzxrNjgwENCKhzqVSnZ3dy5ZsvTkiZOKogQDQdO04onE+MTE8eMnLdv+whc+Z9sWd3l310IPmPTh5GdS/jjn6wDewMdilIVEoEink9H66MFDB595+pmWlqaOjva2BQsQMRIKaWrA57SgENxnBxERXdfljmsYxtEjhxyH//d//yIarW9rax0dG7NtR5blsfHx3t7eUCiUzWaKDfl99WBYVYtX1YHKX0/pvVOajtPNPtO+FEUQIOA6DmNyb28fUCpLksRooWBqWuD8886/66473/GOv0qm0oVCQdXUSKSOu242m7Usq62tg7uupqmTU+MV121mES05YxwwY7gqJSi82cJe1xVqmaau56LR6COPPbxh04ZNmzYlU6mpWHxBa4uPzEwJUM6Lucnif0ppMkbZyPBwS0vrrudfOHmyd9OmTS+++FKhUGhqajp06GAinmhd0GpappeSIlDzBBeBp/K4l+lD/JBItXGKOQdQe1AJpWR4eDCXzXZ2ttuOQyk1C5Zh6JTSUCjc0NjU3d21fds2o2Du2fOqLEl9/f3PPft0Z2dnX9+g47iMMTKPIUNn6H1Rur9yOqvYmh4JpTSbywSCQQC4++671qxeRSmc6u1vaIhqmlr8HIAky16XYmBQzEqVmmEBIS7nhmE4jvPAAw+sWb3m4Ycfzedzra2t+/btkxU5l82WeuxW5Q9nqBrAUqeFqjUmhEDNDSgfmWpP1t98BQmiEIlEcmDg9PLlS+10mjE5m83u3r179Zo1//lfP3dcx3Vc0zT1vL5mzZqhwaHHH39s/YYNoyPDuXzOq8yakfSZtZ5kDtmvhP4UiPAsMZQxj0Qi1tnZfaq39+577v3IRz88Pj4+cHpw2bIlXtaQEMIkVp76VutgUV3PhyORxx57/OOfuE4IEY8n2trbDx481NDQMDhw2iOY+mZTT+dV1T7YpcSwR8zC2cR8tvYfntfhcNey7YMHD0myJFAwiY2NjY+OjS1ZulQIjpyHQoHm5sbly5c0tzT+8le/6uzqdhx7aGhQlhVvvGy5Zbu/nAdn1nZCVXbIewOW/lRdbalup9wcw3XdeDzWEI0+8cQTr+7eG9S0EydOcs6ZJHHX9WhOpQ65vu0scwAocM4F5xMTUwcOHNA0dXJqcmR4aGRkJBgMZbIZr4cEQm01WXNJEasmJ9CZMAvCnNSKUrjoOg4AOXjosDcyjDHW29urG/qatWtkiTFJCoVCTY2N9fX13//+DbbjAMV9e19VVEWg8DX1rVkJO8OBg6qiZ5wREEwb91MmllLK9Hw+l8swmd16+22pVDqXzw8Pj4RDYZdzb95dGSMkPjoEKaEwAGAYBpPY3r37M5lMOp06euyY6wrbtpxyP3GcrmHmqVmxmA+oHl8F5AzDxUvl2oIx1t/fPzU1pSgqCnGqr1dT1VUrV3q15IxSWZJ++KOf9vb319WFX9j1XCAQQIFQo+lXDeyq6mTMZQugRsoGytPUBKU0EY9RQmLx2N333CMx6cTJU17mknMuuFsqWSkNra52ZLxD4Dh2NpvLZnJTU7GjR4/V10dTqaRfJufTcGD2+QE1K4vLwNksZwBREBSJeOLUyd5gMGg7TiwW6+zs7O7qMk1LcBEKBv/z5/9v567nO9sXvPD8TllRscK2mlGy5rW7mdFSrepvWKv6H3GaF1cZ/Q1FeiEiTk2Oh4LBV17ds/+1fblcPp3JKrLsWBZ33fIsjWIwilWFcN6WmgWDEFRU9cSJkyeOn4hEwvHYFGMMiS+HBXP5zBUH1K8/EWnt+SXob1NWi7YLhCCRFVmR5ddef4MAhEJB13FWr15dX1+fz+t1dZFf/L//+eMtt/R0dz7z1OPcdZGI4ght8FcpYNWylpsMCvS9p3q5cUa4jL6GW1XeQ8kYUGrbdjqVkCXpoUceGR4aHhkdkxXFdmwh3NKIGKgq/y59DSWEAriuaxYK4XB4//79J06elBjLZDKMsUqn1lLlPpIaUot+hij6uu5My4jNrAEmXll/9VkvM5Ycx2lubd2/b7/jOLblDA0Obdm82bKsUDB4x+133nDDTzasX//sM09mMhkkKFzhk1aomSmdkYgo/6kGS7znlU1CqEayihgrlsJjj1eaTrm2GYvFH3zowdN9/a7DGZUEojfgHmfQZ6HkFHgLYhQMRZEHTw9YlpPXdS+OwRkf8Ubtzkw9VqS5umEHreAwMFtjlSqYA0v6jjKWy+WiDQ39p0/nc7mJyYmx8fFly5cCkNdee/273/2Xc84995WXXxwbHQVKHdsVQlSsG4raqz+Tz10l+LNWfOIcKfxSGTMAJBNxRZYOHD782GOPWZYdCocF5yUa8+wVLYQAUNdxbMuijDU2NCbLCdSqlp4w+6R6n5tbVlr+zrllWN2nkX05hKII+j0owhgVnLuubVnW8PDw0NAQ5253V09fb/+3v/2t7Tu2nzhx5MTxY5Is27YlBK9kJGf1r958zXjNYzTDky5bZdd1M6lkQFOfefaZ55/fVVcf5VzMgb9AtTuu63kEDIYCiUSsNIzMlwH2IpBask+qMRe/oSvygqolECpQmW9zyTTGDoDgIhAIqGqgq6tzdHRsYnz8Xe9+9+c++7mGpibLKry6+xVZVbjLfYlegNlXalo/x5rNEd7UuFLfN1fWybFtWZIEwcHBwYJlne7vA6AudypzMQnM5vi5rtvU1CRLcn9/H5OYH3TDyshymPUgYSWXVI43QZJlmP7DtUHJaW1IkRDuuNGGhhUr1y5Z1GPZVjAYtixr3/79HR3tL//pBSZLKEQJbvbwmqpufuXoGuY+ubM7FWUMG0ogVu0ObkXCP8FS0Nvc0uq4XHAOAK7LLVOfWc/lc7KKHpIQIhgKWpYteHG2XvVOIxAQiKRqlLyf8VCFNRfzeF63clJjD2AuBxYQvcZ1ArectSOVSDBGJVnmQkQi4X2v7qaMlZgPtEi5Be9DM41ttUjMeyuKK+5DRNFXiFWRzqJn4sEnSAgKgYqqRurqXZdLlHLB87ns9FlxZcnGsiPi9doXxdIrAoQWnd7SAAVqW1ZnZ6dXbq+qarGlywy+efkweCOgGMyILqctBNQaFuO9LjgnBFyXF8yC4zhaQDt88PXycSzFRKwSrEDN1iHEN8TsTaqXcna/VHxUzpRVphAS33gtJECI67pAQVW84R2yaRo+Bejj9cz4wdJyQaUnVun9tm1JTDr77LNbWlqGhoa8QejVYQ/OVEuMFidqg1+bVRMbEUitWWWefAjhOHYoFGJMEsIdGjwtUNCi1BdLKglQAqLEB5pzKbEYAM5fy/tgUazqj+rfVVL1ovdwHCegBRmFYCiczWaqitxnrD6U/1ehCVfRAhCxo73j7LPPjkQiqqp2dHRYljd6fuYg0qrn1JeHhVqWoEKEqrkoQKllW7ZtO44Vj02WUf5KoSxAcUxYeUzVmarI3+zqT9dkPidkWljlsWHKybNsNiVJSjTa4BkP9E+YhJlgIOCcfibWyLfMjPene9rM15S3ZjoTptVoTM+MI6IQkqzo+Vy5bXd5tiihdLpygzOr+dqjiWDuTZv3FnnoPBJCQAguhDBNs2Dosw0G8HtlgDV80/J70un00NBQe0e7Zdu7du3KZDKsjJXOmN9QPpplFYQ1tRBWNyCdraTSti1vNI9f8QPQWXmes4hSzWqRM7YmLzYKndfQ46peggDguLZpFijMUlxd7R/7znSN65Rl2XEdy7JisVgmm/FaCfsd+5pLB7IiVyL4Gks9XS9Vpew9F0OgQD+QDpUmy1UOV1W8MUfipXafkdkXuCbbYFY4vTS2kgj0wmPPRZvNFa5QxWpRzKtCLSin1avx0bJ2Lz/zYQtSRd1N4xrUTunADFMOSJB6sT4px/0A/g4HOJNtAcRXPzLbrN0Zfi/UXPfZ2mf7l6nCOAZfkpDMVpoy10bO3aES/L04fDm+WvtRpYIqookEqv2iyj9WTWspKtLpLme1c1bF9phuDPxx9yxNTmuan2nrOzcHdqaoQqUZlq8D0jwtP1T6QtcczQNnBFmgam/KkfCZGREzlXEpF41FouAZmGzoY56jH1wtKyUks6SFa932m3WWKpVDWEO0awVitS5jFs2JMxU21sQXp/8/o+UpNmXUcNbmHTMCNFJxUeeFJwBUN58riSPMKTUwL39pLkeplpGYlTwLM/SEz3PFWpJecVpgmpIG8Icp1SBf8XuYLENJNIDALEMJaqf4z1j+MT+GG1SZBqxyiasQMqziYvk3stpxn7dBnmXRgcxQ2TUcQSTV7XCrOGY442OzXALz86pnV6w17MHMwPqtaIbaCBjMSxXAtIZeZG5rMZd2gjMQkCq+3DxV0gw8b5ZEA2HA6Ew+O6nJdJkH4eXP84DZbg9mVUr4Fq8Ga9/aGcV/GiljdqnCM9wmo2xe/buhesrsbDHLX2AbzvjP6HdBYH7+AxIya/E01kAGkNRCCkuVNrUvbX7qmb7l9cGS3YbZR6nMvSvTyFW1sl0VptDMioVpSctZNS1MZxMhzABoamVi/etYAQlgHvm4N2MZgckSzOiTMz3Ugj+DuiknTCpeOZzpimcTpdn0Yk2WNdSILUsLB7Oqovlo+DP22oMz35o03Q+psgBk/jHBvLOD5f/6nH7A6Q175mM8scYa1QxSobbbBbM7Azh7mv5M64vzOwqlf/r/AW2aG2Q0LUukAAAAAElFTkSuQmCC",
    Mascot = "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",
    Title = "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",
}
ASSETS.Logo = Env.Logo or ASSETS.Logo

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
    local c = signal:Connect(fn)
    self.Conns[#self.Conns + 1] = c
    return c
end

-- hover colour for any gui object
function Hub:_hover(inst, prop, normal, over)
    self:_bind(inst.MouseEnter, function() tween(inst, { [prop] = over }, 0.14) end)
    self:_bind(inst.MouseLeave, function() tween(inst, { [prop] = normal }, 0.14) end)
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
    self.Callbacks = setmetatable(opts.Callbacks or {}, { __index = function() return noop end })
    self.Conns, self.Tabs, self.TabByName = {}, {}, {}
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

    -- root window: a CanvasGroup, so the whole window can fade as one piece
    local root = new("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(BASE_W, BASE_H), BackgroundColor3 = THEME.Window, BorderSizePixel = 0,
        GroupTransparency = 1 }, gui)
    corner(root, 18)
    stroke(root, THEME.CardStroke, 1.5, 0.15)
    new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(28, 12, 60), Color3.fromRGB(10, 5, 22)) }, root)
    self.Root = root
    self.BaseScale = fitScale()
    self.Scale = new("UIScale", { Scale = self.BaseScale * 0.94 }, root)

    local cam = workspace.CurrentCamera
    if cam then
        self:_bind(cam:GetPropertyChangedSignal("ViewportSize"), function()
            self.BaseScale = fitScale()
            if self.Visible then self.Scale.Scale = self.BaseScale end
        end)
    end

    -- header: title + subtitle (left), tab pills (centre), utility icons (right)
    local header = new("Frame", { Size = UDim2.new(1, 0, 0, 64), BackgroundTransparency = 1, Active = true }, root)
    self.Header = header

    label(header, { Text = self.Title, Font = FONT.Black, TextSize = 18, Position = UDim2.fromOffset(22, 11),
        Size = UDim2.fromOffset(190, 24) })
    local sub = label(header, { Font = FONT.Regular, TextSize = 12, Position = UDim2.fromOffset(22, 36),
        Size = UDim2.fromOffset(190, 18), RichText = true })
    sub.Text = ('<font color="rgb(176,150,255)">Blox Fruit</font><font color="rgb(120,108,170)"> · </font>'
        .. '<font color="rgb(52,211,153)">v.1.0</font><font color="rgb(120,108,170)"> · </font>'
        .. '<font color="rgb(150,138,196)">%s</font>'):format(os.date("%A"))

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
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    self:_bind(UIS.InputChanged, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - dragStart
            root.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)

    -- body: where the pages live
    self.Body = new("Frame", { Position = UDim2.fromOffset(14, 70), Size = UDim2.new(1, -28, 1, -82),
        BackgroundTransparency = 1, ClipsDescendants = true }, root)

    self:_buildFab()

    tween(root, { GroupTransparency = 0 }, 0.3, Enum.EasingStyle.Quint)
    tween(self.Scale, { Scale = self.BaseScale }, 0.3, Enum.EasingStyle.Quint)
    return self
end

-- draggable round button: a tap opens or hides the window
function Hub:_buildFab()
    local fab = new("TextButton", { Name = "NextHubToggle", Size = UDim2.fromOffset(48, 48),
        Position = UDim2.new(0, 14, 0.5, -24), BackgroundColor3 = THEME.Window, Text = "N", TextColor3 = THEME.Lavender,
        Font = FONT.Black, TextSize = 20, AutoButtonColor = false, ZIndex = 50 }, self.Gui)
    corner(fab, 24)
    stroke(fab, THEME.Accent, 2, 0.05)
    local logo = new("ImageLabel", { Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4),
        BackgroundTransparency = 1, ImageTransparency = 1, ZIndex = 51 }, fab)
    corner(logo, 20)
    self.Fab = fab
    loadImage("nh_logo_v1.png", ASSETS.Logo, function(id)
        if not logo.Parent then return end
        logo.Image = id
        fab.Text = ""
        tween(logo, { ImageTransparency = 0 }, 0.25)
    end)

    local dragging, moved, dragStart, startPos = false, false, nil, nil
    self:_bind(fab.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging, moved, dragStart, startPos = true, false, input.Position, fab.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    if not moved then self:SetVisible(not self.Visible) end
                end
            end)
        end
    end)
    self:_bind(UIS.InputChanged, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - dragStart
            if d.Magnitude > 6 then moved = true end
            if moved then
                fab.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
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
        tween(self.Root, { GroupTransparency = 0 }, 0.25, Enum.EasingStyle.Quint)
        tween(self.Scale, { Scale = self.BaseScale }, 0.25, Enum.EasingStyle.Quint)
    else
        tween(self.Root, { GroupTransparency = 1 }, 0.2)
        tween(self.Scale, { Scale = self.BaseScale * 0.94 }, 0.2)
        task.delay(0.2, function()
            if not self.Visible and self.Root then self.Root.Visible = false end
        end)
    end
end

function Hub:Destroy()
    for _, c in ipairs(self.Conns) do pcall(function() c:Disconnect() end) end
    self.Conns = {}
    if self.Gui then self.Gui:Destroy() end
    self.Gui, self.Root = nil, nil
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

    local group = new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        GroupTransparency = 1, Visible = false }, self.Body)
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

function Hub:SelectTab(name)
    local tab = self.TabByName[name]
    if not tab or self.ActiveTab == tab then return end
    local prev = self.ActiveTab
    self.ActiveTab = tab
    self.SwitchToken = (self.SwitchToken or 0) + 1
    local my = self.SwitchToken

    for _, t in ipairs(self.Tabs) do
        if t.Pill then
            local on = (t == tab)
            tween(t.Pill, { BackgroundTransparency = on and 0.15 or 1, TextColor3 = on and THEME.Text or THEME.Muted }, 0.2)
            tween(t.Ring, { Transparency = on and 0.35 or 1 }, 0.2)
            tween(t.Bar, { BackgroundTransparency = on and 0 or 1,
                Size = on and UDim2.fromOffset(20, 2) or UDim2.fromOffset(0, 2) }, 0.2)
        end
    end

    -- bring the pill into view
    task.defer(function()
        local pill, strip = tab.Pill, self.TabStrip
        if pill and strip and pill.Parent and self.Scale then
            local rel = (pill.AbsolutePosition.X - strip.AbsolutePosition.X) / self.Scale.Scale + strip.CanvasPosition.X
            strip.CanvasPosition = Vector2.new(math.max(0, rel - 60), 0)
        end
    end)

    task.spawn(function()
        if prev then
            tween(prev.Group, { GroupTransparency = 1 }, 0.1)
            task.wait(0.1)
        end
        if my ~= self.SwitchToken or not self.Root then return end
        for _, t in ipairs(self.Tabs) do
            if t ~= tab then t.Group.Visible = false end
        end
        tab.Group.Position = UDim2.fromOffset(0, 10)
        tab.Group.GroupTransparency = 1
        tab.Group.Visible = true
        tween(tab.Group, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) }, 0.22, Enum.EasingStyle.Quint)
        self:_applySearch()
    end)
end

--------------------------------------------------------------------------------
-- SECTION CONTROLS
--------------------------------------------------------------------------------
-- a pill switch: purple track + white knob when ON, dark track + muted knob when OFF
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
    stroke(card, THEME.CardStroke, 1, 0.4)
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
    new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(70, 36, 190), Color3.fromRGB(128, 84, 255)) }, fill)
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
        for _, c in ipairs(list:GetChildren()) do
            if c:IsA("TextButton") then c:Destroy() end
        end
        for i, opt in ipairs(options) do
            local b = new("TextButton", { Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = THEME.Input, BackgroundTransparency = 0.2,
                Text = tostring(opt), Font = FONT.Medium, TextSize = 12, TextColor3 = (opt == current) and THEME.Text or THEME.Muted,
                AutoButtonColor = false, LayoutOrder = i }, list)
            corner(b, 8)
            self.Hub:_hover(b, "BackgroundColor3", THEME.Input, THEME.AccentSoft)
            self.Hub:_bind(b.MouseButton1Click, function()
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
        BackgroundColor3 = THEME.Accent, Text = "Confirm", Font = FONT.Bold, TextSize = 12, TextColor3 = Color3.new(1, 1, 1),
        AutoButtonColor = false }, row)
    corner(confirm, 9)
    local clear = new("TextButton", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -106, 1, -10), Size = UDim2.fromOffset(72, 30),
        BackgroundColor3 = THEME.Input, Text = "Clear", Font = FONT.Bold, TextSize = 12, TextColor3 = THEME.Lavender,
        AutoButtonColor = false }, row)
    corner(clear, 9)
    stroke(clear, THEME.CardStroke, 1, 0.2)
    self.Hub:_hover(confirm, "BackgroundColor3", THEME.Accent, Color3.fromRGB(132, 92, 255))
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
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then held = false end
            end)
            task.delay(0.6, function()
                if held and (input.Position - start).Magnitude < 8 then self:_togglePin(spec) end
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
            self:_bind(sw.MouseButton1Click, function()
                spec.Set(not spec.Get())
                setVisual(spec.Get(), true)
            end)
        else
            local go = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(24, 18),
                BackgroundTransparency = 1, Text = ICONS.Chevron, TextSize = 18, Font = FONT.Bold, TextColor3 = THEME.AccentBorder,
                AutoButtonColor = false }, r)
            self:_bind(go.MouseButton1Click, function() safe(spec.Run) end)
        end
    end
end

function Hub:_activeChanged()
    if self._activePending then return end
    self._activePending = true
    task.defer(function()
        self._activePending = false
        self:_refreshActive()
    end)
end

--------------------------------------------------------------------------------
-- HOME dashboard (bento grid)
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
        while cy < h + e do
            local cx = -hw + ((row % 2 == 1) and hw / 2 or 0)
            while cx < w + hw do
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
    local f = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = THEME.Card,
        BackgroundTransparency = 0.12, BorderSizePixel = 0 }, parent)
    corner(f, 14)
    stroke(f, THEME.CardStroke, 1, 0.4)
    return f
end

local function cardTitle(card, icon, text)
    makeIcon(card, icon, 22, THEME.Lavender, UDim2.fromOffset(10, 8))
    return label(card, { Text = text, Font = FONT.Bold, TextSize = 13, Position = UDim2.fromOffset(36, 8), Size = UDim2.new(1, -90, 0, 22) })
end

function Hub:_buildHome()
    local tab = self.TabByName["Home"]
    local canvas = new("Frame", { Size = UDim2.new(1, -6, 0, 350), BackgroundTransparency = 1 }, tab.Page)
    local displayName = player and player.DisplayName or "Player"

    ----------------------------------------------------------------------------
    -- left column: Player Info + Credits
    ----------------------------------------------------------------------------
    local info = homeCard(canvas, 0, 0, 190, 148)
    cardTitle(info, ICONS.Pin and "👤" or "👤", "Player Info")
    local eye = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 7), Size = UDim2.fromOffset(26, 24),
        BackgroundTransparency = 1, Text = ICONS.Eye, TextSize = 14, TextColor3 = THEME.Muted, AutoButtonColor = false }, info)

    local avatar = new("ImageLabel", { Position = UDim2.fromOffset(12, 38), Size = UDim2.fromOffset(44, 44), BackgroundColor3 = THEME.Row,
        BorderSizePixel = 0 }, info)
    corner(avatar, 12)
    task.spawn(function()
        local ok, img = pcall(function()
            return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
        end)
        if ok and img and avatar.Parent then avatar.Image = img end
    end)
    local nameLabel = label(info, { Text = displayName, Font = FONT.Bold, TextSize = 13, Position = UDim2.fromOffset(64, 38),
        Size = UDim2.fromOffset(96, 20), TextTruncate = Enum.TextTruncate.AtEnd })
    label(info, { Text = "✔", Font = FONT.Bold, TextSize = 12, TextColor3 = THEME.AccentBorder, Position = UDim2.new(1, -26, 0, 38),
        Size = UDim2.fromOffset(16, 20), TextXAlignment = Enum.TextXAlignment.Center })
    label(info, { Text = ICONS.Crown .. "  Member", Font = FONT.Medium, TextSize = 11, TextColor3 = THEME.Amber,
        Position = UDim2.fromOffset(64, 62), Size = UDim2.fromOffset(110, 18) })

    local function statRow(y, icon, name, color)
        local r = new("Frame", { Position = UDim2.fromOffset(10, y), Size = UDim2.fromOffset(170, 24), BackgroundColor3 = THEME.Row,
            BackgroundTransparency = 0.1, BorderSizePixel = 0 }, info)
        corner(r, 8)
        label(r, { Text = icon .. "  " .. name, Font = FONT.Medium, TextSize = 11, TextColor3 = THEME.Muted,
            Position = UDim2.fromOffset(8, 0), Size = UDim2.new(0.5, 0, 1, 0) })
        return label(r, { Text = "", Font = FONT.Bold, TextSize = 11, TextColor3 = color or THEME.Text, TextXAlignment = Enum.TextXAlignment.Right,
            Position = UDim2.new(0.4, 0, 0, 0), Size = UDim2.new(0.6, -8, 1, 0) })
    end
    local playtime = statRow(92, ICONS.Clock, "Playtime", THEME.Text)
    local status = statRow(120, ICONS.Shield, "Status", THEME.Green)
    status.Text = "Ready"

    local hidden = false
    local greeting
    local function refreshName()
        local shown = hidden and "••••••••" or displayName
        nameLabel.Text = shown
        if greeting then
            greeting.Text = ('Welcome back, <font color="rgb(240,236,255)"><b>%s</b></font>'):format(hidden and "•••••••••" or displayName)
        end
        eye.TextColor3 = hidden and THEME.AccentBorder or THEME.Muted
    end
    self:_bind(eye.MouseButton1Click, function()
        hidden = not hidden
        refreshName()
    end)

    local credits = homeCard(canvas, 0, 156, 190, 192)
    cardTitle(credits, "👥", "Credits")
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
    local banner = new("Frame", { Position = UDim2.fromOffset(200, 0), Size = UDim2.fromOffset(526, 104),
        BackgroundColor3 = Color3.fromRGB(26, 17, 44), BorderSizePixel = 0, ClipsDescendants = true }, canvas)
    corner(banner, 14)
    stroke(banner, THEME.CardStroke, 1, 0.35)
    new("UIGradient", { Rotation = 0, Color = ColorSequence.new(Color3.fromRGB(34, 20, 62), Color3.fromRGB(22, 15, 36)) }, banner)
    buildHexPattern(banner, 526, 104, 24)

    -- the cursive title is a picture; a brush-style font stands in until it has loaded
    local titleFallback = label(banner, { RichText = true, Font = Enum.Font.PermanentMarker, TextSize = 30, Rotation = -3,
        Position = UDim2.fromOffset(18, 10), Size = UDim2.fromOffset(330, 42),
        Text = '<font color="rgb(176,148,255)">NEXT</font> <font color="rgb(244,241,252)">GENERATION</font>' })
    local titleImg = new("ImageLabel", { Position = UDim2.fromOffset(16, 12), Size = UDim2.fromOffset(300, 38), BackgroundTransparency = 1,
        ImageTransparency = 1, ScaleType = Enum.ScaleType.Fit }, banner)
    loadImage("nh_title_v1.png", ASSETS.Title, function(id)
        if not titleImg.Parent then return end
        titleImg.Image = id
        tween(titleImg, { ImageTransparency = 0 }, 0.3)
        tween(titleFallback, { TextTransparency = 1 }, 0.3)
    end)

    greeting = label(banner, { RichText = true, Font = FONT.Medium, TextSize = 13, TextColor3 = THEME.Muted,
        Position = UDim2.fromOffset(18, 58), Size = UDim2.fromOffset(330, 18) })
    label(banner, { Text = "Next Hub: Next Generation - Blox Fruit", Font = FONT.Regular, TextSize = 11, TextColor3 = THEME.Dim,
        Position = UDim2.fromOffset(18, 78), Size = UDim2.fromOffset(330, 16) })
    refreshName()

    local mascot = new("ImageLabel", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -2), Size = UDim2.fromOffset(120, 100),
        BackgroundTransparency = 1, ImageTransparency = 1, ScaleType = Enum.ScaleType.Fit }, banner)
    loadImage("nh_mascot_v1.png", ASSETS.Mascot, function(id)
        if not mascot.Parent then return end
        mascot.Image = id
        tween(mascot, { ImageTransparency = 0 }, 0.35)
    end)

    ----------------------------------------------------------------------------
    -- System Overview
    ----------------------------------------------------------------------------
    local sys = homeCard(canvas, 200, 112, 346, 140)
    cardTitle(sys, ICONS.Grid, "System Overview")
    label(sys, { Text = "Server Players", Font = FONT.Regular, TextSize = 10, TextColor3 = THEME.Muted, TextXAlignment = Enum.TextXAlignment.Right,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -62, 0, 12), Size = UDim2.fromOffset(80, 16) })
    local playersLabel = label(sys, { Text = "", Font = FONT.Bold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(46, 18) })

    local function statCard(i, title, valueColor)
        local c = new("Frame", { Position = UDim2.fromOffset(12 + (i - 1) * 82, 44), Size = UDim2.fromOffset(76, 84), BackgroundColor3 = THEME.Row,
            BackgroundTransparency = 0.1, BorderSizePixel = 0 }, sys)
        corner(c, 11)
        label(c, { Text = title, Font = FONT.Medium, TextSize = 10, TextColor3 = THEME.Muted, Position = UDim2.fromOffset(0, 8),
            Size = UDim2.new(1, 0, 0, 14), TextXAlignment = Enum.TextXAlignment.Center })
        local value = label(c, { Text = "-", Font = FONT.Black, TextSize = 17, TextColor3 = valueColor or THEME.Text, Position = UDim2.fromOffset(0, 26),
            Size = UDim2.new(1, 0, 0, 26), TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd })
        local sub = label(c, { Text = "", Font = FONT.Bold, TextSize = 9, TextColor3 = THEME.Muted, Position = UDim2.fromOffset(0, 58),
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
    local pinned = homeCard(canvas, 554, 112, 172, 80)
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
        local r = homeCard(canvas, 554, y, 172, 26)
        label(r, { Text = text, Font = FONT.Medium, TextSize = 11, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -60, 1, 0) })
        local initial = self.Opts.QuickToggles and self.Opts.QuickToggles[key] == true
        local sw, setVisual = makeSwitch(r, initial, 32, 18)
        sw.AnchorPoint, sw.Position = Vector2.new(1, 0.5), UDim2.new(1, -8, 0.5, 0)
        local on = initial
        self:_bind(sw.MouseButton1Click, function()
            on = not on
            setVisual(on, true)
            safe(self.Callbacks[key], on)
        end)
    end
    quickToggle(198, "Auto Save", "AutoSave")
    quickToggle(226, "Performance", "Performance")

    ----------------------------------------------------------------------------
    -- Active Functions
    ----------------------------------------------------------------------------
    local act = homeCard(canvas, 200, 260, 526, 88)
    cardTitle(act, ICONS.Pulse, "Active Functions")
    local badge = new("Frame", { Position = UDim2.fromOffset(142, 10), Size = UDim2.fromOffset(24, 20), BackgroundColor3 = THEME.Accent,
        BackgroundTransparency = 0.15, BorderSizePixel = 0 }, act)
    corner(badge, 10)
    local countLabel = label(badge, { Text = "0", Font = FONT.Bold, TextSize = 11, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
    local viewAll = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(92, 24),
        BackgroundTransparency = 1, Text = "View all  ⤢", Font = FONT.Medium, TextSize = 11, TextColor3 = THEME.Lavender, AutoButtonColor = false }, act)
    local chips = new("ScrollingFrame", { Position = UDim2.fromOffset(10, 38), Size = UDim2.new(1, -20, 1, -46), BackgroundTransparency = 1,
        BorderSizePixel = 0, ScrollBarThickness = 2, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, act)
    new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 6),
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
        frames, fpsTimer, slowTimer = frames + 1, fpsTimer + dt, slowTimer + dt
        if fpsTimer >= 0.5 then
            local fps = math.floor(frames / fpsTimer + 0.5)
            frames, fpsTimer = 0, 0
            fpsValue.Text = tostring(fps)
            local text, color = "LOW", THEME.Amber
            if fps >= 55 then text, color = "EXCELLENT", THEME.Green elseif fps >= 30 then text, color = "GOOD", THEME.Green end
            fpsSub.Text, fpsSub.TextColor3 = text, color
        end
        if slowTimer >= 1 then
            slowTimer = 0
            playtime.Text = formatTime(os.clock() - self.Started)
            playersLabel.Text = ("%d / %d"):format(#Players:GetPlayers(), Players.MaxPlayers)
            local ok, ping = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
            if ok and ping then
                pingValue.Text = math.floor(ping + 0.5) .. " ms"
                pingSub.Text = (ping <= 60) and "EXCELLENT" or ((ping <= 120) and "GOOD" or "HIGH")
                pingSub.TextColor3 = THEME.Amber
            end
        end
    end)
end

-- the chips under "Active Functions": every real toggle that is switched on
function Hub:_refreshActive()
    local ui = self.ActiveUI
    if not ui or not ui.Chips.Parent then return end
    for _, c in ipairs(ui.Chips:GetChildren()) do
        if c:IsA("GuiObject") then c:Destroy() end
    end
    local names = {}
    for _, t in ipairs(self.RealToggles) do
        if t.Get() then names[#names + 1] = t.Label end
    end
    ui.Count.Text = tostring(#names)

    local function chip(text, order, link)
        local b = new(link and "TextButton" or "TextLabel", { Size = UDim2.new(0, 0, 0, 24), AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = link and THEME.AccentSoft or THEME.Row, BackgroundTransparency = link and 0.4 or 0.1, Text = text,
            Font = FONT.Medium, TextSize = 11, TextColor3 = link and THEME.Lavender or THEME.Text, LayoutOrder = order, BorderSizePixel = 0 }, ui.Chips)
        corner(b, 12)
        new("UIPadding", { PaddingLeft = UDim.new(0, 11), PaddingRight = UDim.new(0, 11) }, b)
        return b
    end
    if #names == 0 then
        chip("No active functions", 1)
        return
    end
    local limit = ui.Expanded and #names or 5
    for i = 1, math.min(limit, #names) do chip(names[i], i) end
    if #names > limit then
        local more = chip(("+%d more"):format(#names - limit), limit + 1, true)
        self:_bind(more.MouseButton1Click, function()
            ui.Expanded = true
            self:_refreshActive()
        end)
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
            sec("Quest Farm", "📋", tg("Complete Citizen Quest", nil, true), tg("Complete Rainbow Haki Quest")),
            sec("Items Farm", "🧰", tg("Auto Get Yama (Fully)"), tg("Auto Get Tushita (Fully)"),
                tg("Ignore Get God's Chalice"), tg("Auto Get CDK (Fully)")),
        },
        Right = {
            sec("Timely Farm", "⏳", tg("Auto Elite Hunter"), tg("Auto Pirate Raid"), tg("Auto Soul Reaper"),
                tg("Auto Open Colors Plate"), tg("Auto True Form Rip Indra")),
        } },
    { Name = "Sea Event",
        Left = {
            sec("Mirage Event", "🏝", tg("Auto Find Mirage Island"), tg("Teleport to Mirage")),
            sec("Kitsune Event", "🦊", tg("Auto Find Kitsune Island"), tg("Teleport to Shrine"), tg("Auto Collect Azure Embers")),
        },
        Right = {
            sec("Sea Farm", "🌊",
                dd("Select Boat", { "PirateBrigade", "MarineBrigade", "Sloop", "Beast Hunter" }, "PirateBrigade"),
                dd("Select Zone", { "Level 1", "Level 2", "Level 3", "Level 4", "Level 5", "Level 6" }, "Level 6"),
                sl("Boat Height", 1, 100, 31),
                sl("Boat Speed", 50, 350, 250),
                dd("Sea Event Targets", { "Terror Shark", "Piranha", "Fish Crew", "Sea Beast" }, "Terror Shark"),
                dd("Select Owned Boat", { "My Boat" }, "My Boat")),
        } },
    { Name = "Player",
        Left = {
            sec("Player Stats", "👥", sl("Select Points", 1, 100, 10), tg("Melee"), tg("Defense"), tg("Sword"), tg("Gun"),
                tg("Demon Fruit")),
        },
        Right = {} },
    { Name = "Dragon Update",
        Left = {
            sec("Berry Farm", "◔", tg("Auto Collect Berries"), tg("Hop If No Berries")),
            sec("Belt Obtainment", "🥋", ac("Teleport to Dojo Trainer"),
                tg("Auto Dojo Belts", "Orange and Blue require another player; return to the trainer after completing them.")),
        },
        Right = {
            sec("Prehistoric Event", "🌋",
                tg("Fully Auto Afk Prehistoric Island", "Farms materials and crafts a Volcanic Magnet if missing, unless Ignore Magnet is enabled."),
                tg("Ignore Magnet", "Continue Farming Afk Prehistoric without needing the magnet."),
                tg("Auto Find Prehistoric Island"), tg("Teleport to Prehistoric Island"), tg("Auto Complete Volcanic Event"),
                tg("Use Skull Guitar for Volcano", "Uses Skull Guitar custom shoot to patch the volcano", true)),
        } },
    { Name = "Dungeon",
        Left = {
            sec("Raid Menu", "🛡",
                dd("Raid Chip", { "Flame", "Ice", "Quake", "Light", "Dark", "Spider", "Rumble", "Magma", "Buddha", "Sand", "Phoenix", "Dough" }, "Flame"),
                tg("Auto Buy Chip"), tg("Auto Complete Raid"), tg("Instant Kill Islands 4-5"),
                tg("Auto Unstore Below 1m Fruit", "this will ignore fruit skins"), tg("Auto Awaken"),
                sl("Frags Cap", 0, 10000, 1000)),
        },
        Right = {
            sec("Fruit Menu", "🍎", ac("Open Normal Shop"), ac("Open Advanced Shop"), tg("Auto Roll Fruit"),
                tg("Auto Store Fruit", nil, true), tg("Teleport to Fruit", nil, true), tg("Ignore Fruits")),
        } },
    { Name = "Trials",
        Left = {
            sec("Trials", "🎯", ac("Go to Race Door"),
                tg("Auto (Activate) Race", "instantly activates the race the moment 2+ accounts are ready there"),
                dd("Select Players Multi", { "None" }, "None"),
                ac("Refresh Multi Trial Players"),
                tg("Multi Trial", "With Auto Complete Trials, activates race when two selected players are near their doors."),
                tg("Auto Reset in Trial", "Resets near the trial PvP forcefield when it appears.")),
        },
        Right = {
            sec("Misc Trial", "🧩", tg("Auto Upgrade Gear"), tg("Auto Activate V3"), tg("Auto Activate V4"), tg("Auto Look Moon")),
        } },
    { Name = "Travel",
        Left = {
            sec("World Travel", "🌐", ac("Teleport to World 1"), ac("Teleport to World 2"), ac("Teleport to World 3")),
            sec("Island Travel", "📍",
                dd("Select Island", { "Tiki Outpost", "Hydra Island", "Great Tree", "Floating Turtle", "Castle on the Sea", "Haunted Castle", "Port Town" }, "Tiki Outpost"),
                tg("Start Traveling")),
        },
        Right = {
            sec("Server Travel", "🖥", inp("JobID", "JobID"), ac("Copy Current Job ID")),
        } },
    { Name = "Tiktok Shop",
        Left = {
            sec("Selection Shop", "🛍",
                dd("Select Melee", { "Black Leg", "Electro", "Fishman Karate", "Dragon Claw", "Superhuman", "Death Step", "Sharkman Karate", "Electric Claw", "Dragon Talon", "Godhuman" }, "Black Leg"),
                tg("Auto Buy Melee"),
                dd("Abilities", { "Geppo", "Buso Haki", "Soru", "Ken Haki" }, "Geppo"),
                ac("Buy Ability"),
                dd("Gun list", { "Slingshot", "Flintlock", "Musket", "Cannon" }, "Slingshot"),
                ac("Buy Gun"),
                dd("Accessories", { "Black Cape", "Pink Coat", "Swordsman Hat" }, "Black Cape")),
        },
        Right = {
            sec("Normal Fruit Dealer", "🍎",
                dd("Select Fruit to Buy", { "Buddha-Buddha", "Rocket-Rocket", "Spin-Spin", "Blade-Blade", "Spring-Spring" }, "Buddha-Buddha"),
                tg("Auto Buy Fruit (Normal Dealer)"), ac("Buy Selected Fruit")),
            sec("Race Shop", "🏁", ac("Cyborg Race"), ac("Ghoul Race")),
        } },
    { Name = "Misc",
        Left = {
            sec("Team Selection", "👥", ac("Join Marines Team"), ac("Join Pirates Team")),
            sec("Menu Openings", "↗", ac("Open Title Names"), ac("Open Awakenings"), ac("Open Barista / Juice Recipes")),
        },
        Right = {
            sec("Players Clients", "🖥", tg("Remove Observation Effect"), sl("Walk Speed", 16, 300, 50), sl("Jump Power", 50, 300, 50),
                tg("X-ray Vision"), tg("Infinite Zoom"), tg("White Screen")),
        } },
    { Name = "Webhook",
        Left = {
            sec("General Webhook", "🔗", inp("Main Webhook Url", "Main Webhook Url"), tg("Enable Send Webhook"), ac("Send Test Webhook")),
            sec("World & Fruit Events", "🌐", tg("Send Webhook Prehistoric")),
        },
        Right = {
            sec("Data Log & Farm Tracker", "📋", tg("Enable Data Log Webhook"),
                inp("DataLog Webhook URL (Optional)", "DataLog Webhook URL (Optional)"),
                sl("Data Log Interval (Minutes)", 1, 60, 5), tg("Send on Level Up"), tg("Include Inventory in Data Log", nil, true)),
        } },
}

function Hub:_buildStub(spec)
    local tab = self:AddTab(spec.Name)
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
function Hub:GetESPTab() return self.TabByName["ESP"] end
function Hub:GetTeleportTab() return self.TabByName["Teleport"] end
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
    self:AddTab("Home", { Custom = true })
    self:AddTab("ESP")           -- your ESP goes here        (Hub:SetESPContent)
    self:AddTab("Teleport")      -- your Next Joiner goes here (Hub:SetTeleportContent)
    self:AddTab("Settings", { Hidden = true })
    self:SelectTab("Home")
    task.spawn(function()
        self:_buildHome()
        for _, spec in ipairs(STUBS) do
            if not self.Root then return end
            task.wait()
            self:_buildStub(spec)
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

--------------------------------------------------------------------------------
-- Run it
--------------------------------------------------------------------------------
local env = (getgenv and getgenv()) or _G
if env.NextHubUI and env.NextHubUI.Destroy then pcall(function() env.NextHubUI:Destroy() end) end -- one copy at a time

local NextHubUI = CreateNextHubUI({})
local Hub = NextHubUI.Create({
    Title = "Next Hub",
    Callbacks = {
        -- Every callback is an empty no-op until you add your own code. Examples:
        -- Save = function() end, Users = function() end, Discord = function() end, TikTok = function() end,
        -- AutoSave = function(on) end, Performance = function(on) end,
        -- Close = function() Hub:Destroy() end,
    },
})
env.NextHubUI = Hub

-- Mount your own content here. Both tabs stay empty until you do.
-- Hub:SetESPContent(function(tab, hub)
--     local s = tab:Section("Left", "Fruit ESP", "👁")
--     s:Toggle({ Label = "Fruits ESP", Default = false, Callback = function(on) end })
-- end)
-- Hub:SetTeleportContent(function(tab, hub)
--     local s = tab:Section("Left", "Next Joiner", "🛰")
--     s:Action({ Label = "Join server", Callback = function() end })
-- end)

return Hub
