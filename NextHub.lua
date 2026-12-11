--==============================================================================
--  NEXT HUB: OBSIDIAN QUANTUM-STYLE REBUILD
--  Monochrome UI rebuild; original ESP / Collect / Teleport engine retained.
--  NEXT HUB: NEXT GENERATION  |  UI LIBRARY + DASHBOARD
--  ESP + Collect are wired to the fruit detection and collection engine.
--  Other dashboard tabs remain visual placeholders until implemented.
--
--  Hooks for your own content:
--      Hub:GetESPTab()        -> the ESP tab        Hub:SetESPContent(function(tab, hub) ... end)
--      Hub:GetCollectTab()    -> the Collect tab    Hub:SetCollectContent(function(tab, hub) ... end)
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
    Window = Color3.fromRGB(24, 24, 29),
    Header = Color3.fromRGB(20, 20, 25),
    Card = Color3.fromRGB(13, 13, 16),
    CardStroke = Color3.fromRGB(46, 46, 54),
    Row = Color3.fromRGB(26, 26, 32),
    RowHover = Color3.fromRGB(36, 36, 44),
    Input = Color3.fromRGB(18, 18, 23),
    Accent = Color3.fromRGB(250, 250, 253),
    AccentSoft = Color3.fromRGB(48, 48, 58),
    AccentBorder = Color3.fromRGB(214, 214, 224),
    Lavender = Color3.fromRGB(214, 214, 224),
    Text = Color3.fromRGB(245, 245, 248),
    Muted = Color3.fromRGB(157, 162, 172),
    LabelOff = Color3.fromRGB(180, 184, 192),
    Dim = Color3.fromRGB(112, 117, 126),
    Green = Color3.fromRGB(52, 211, 153),
    Amber = Color3.fromRGB(251, 191, 36),
    Red = Color3.fromRGB(248, 113, 113),
    ToggleOff = Color3.fromRGB(48, 50, 58),
    KnobOff = Color3.fromRGB(160, 162, 172),
}
for k, v in pairs(Env.Theme or {}) do THEME[k] = v end

local FONT = {
    Regular = Enum.Font.Gotham,
    Medium = Enum.Font.GothamMedium,
    Bold = Enum.Font.GothamBold,
    Black = Enum.Font.GothamBold,
}

-- Icons are plain glyphs. To use real icon images, pass Env.Icons = { Home = "rbxassetid://123", ... }
-- Monochrome text glyphs: intentionally no emoji so the UI stays consistent on mobile.
local ICONS = {
    Home = "⌂", ESP = "◉", Teleport = "⌖", Farm = "⚒", ["Sub Farm"] = "⌁",
    ["Sea Event"] = "≋", Player = "♙", ["Dragon Update"] = "◇", Dungeon = "▦",
    Trials = "✧", Travel = "➤", ["Tiktok Shop"] = "♪", Misc = "⋯",
    Webhook = "↗", Settings = "⚙",
    Search = "⌕", Save = "▣", Users = "♧", Gear = "⚙",
    Pin = "⌖", Eye = "◉", Clock = "◷", Shield = "⬡", Crown = "♛",
    Discord = "◉", TikTok = "♪", Grid = "▦", Pulse = "∿", Chevron = "›",
    Gauge = "◴", Wifi = "⌁", Globe = "◎", CPU = "▤",
}
for k, v in pairs(Env.Icons or {}) do ICONS[k] = v end

local BASE_W, BASE_H = 860, 500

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

local function copyText(text)
    if type(text) ~= "string" or text == "" then return false end
    local fn = setclipboard or toclipboard
    if type(fn) == "function" then
        local ok = pcall(fn, text)
        return ok
    end
    return false
end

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
    Logo = [=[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] =],
    Title = [=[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hg0bPlksr8vpdD53//33QzE/LApJBoZhNIEV34sDBw70zQQQgiDA6tWrf41pLBwO3xOJREoy0aVLl9oBVbi49957X8XPn4km2traPouFCY7jcgjECFyQU+F70/RfbNu2bT4AGD0ez088Hg+Mj4/DY489tgwHH4RCoYzX6zV+/etf9zmdzpeKndecOXMgFAq9W2SOt3Z1dSWqqqoYnuel48ePj3d1dfHf+MY3eorN7b/9t//2XktLiyUej0srVqwwIE1YtlqtksPhKOTBFft+f39/f1tb220dHR2RaDSaBwC5srKS2bZt24L29vbOYue2bt26GxoaGso4jsvFYjHJ5/MxjY2NnZjm58+f/6MSgtNXA4EAv2LFCkssFhNhKi1DHBsbg1gslputmToUCuWdTiej1uJxB3LkF5sRlAiKogpBDS6Xa67ZbNafP3/+j/v375dnUwWhv78ftm3bVnX77bfbURQZNjtRAEAzDEN4PJ45999//4GZnvP66683ezwevaJqsIQILF1VVeVYu3btr6+kMsPVGuFwGHbs2PF3119/fVk2mxVRrhLd19fHP/744ydKgW4ul4NMJlMAmFwuB//zf/7PZWfOnJkoLy9nenp6Uv/4j/9Yt3bt2pc+yhyff/75hqeeeupNs9nMZjIZDhfN1ev1IAgC1krmwlQyJlNZWWno6OjInj59uqFYpe+PMpqbm29A3WUzoVCoEOljMpnIZ599lj927Fh1Y2PjAfgrGV6vd8mmTZts8GFYONbMKafTqYvFYrlSBU7x+Pa3v7164cKFc3iez0qShLV0AAB5YGBg4qc//emJj1Im6E89UHmf2+68887XSlUff+6559ZWV1fbtIJCtEZnZ+cXent7P3A6nXoUGacEYBKmatRJe/fuPXY58+3t7d30+OOPnwMAqaWlxYtbuX+U9W/duvV6AKDnzZun++d//ucTs2HMgiDABx98AM8880y9olEhAAAVCATGDx8+3H+1zmhwcBA2b95c09jYaEfARx44cCCpZWUoNteKiorFmzZtsqvpHZswDQaDTsukrRbiHnroofprr72WicViQjKZzKbT6Ww8Hs8BQG50dDQHU4nvIgCIkUgkqpWXJIri9Ggls9lMnT9//o/79u2bFRiFw2HYtm3bQpQZLQiCkBUEIScIQm5iYiI7MTGRzWazcldXFzdTkcfR0dF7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] =],
    Mascot = [=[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] =],
}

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

    -- root window: use a regular Frame for compatibility with executors that mishandle CanvasGroup
    local root = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(BASE_W, BASE_H), BackgroundColor3 = THEME.Window, BorderSizePixel = 0 }, gui)
    corner(root, 16)
    stroke(root, THEME.CardStroke, 1.5, 0.15)
    new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(24, 24, 29), Color3.fromRGB(16, 16, 20)) }, root)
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

    label(header, { Text = self.Title, Font = FONT.Bold, TextSize = 16, Position = UDim2.fromOffset(22, 11),
        Size = UDim2.fromOffset(190, 24) })
    local sub = label(header, { Font = FONT.Regular, TextSize = 10, Position = UDim2.fromOffset(22, 35),
        Size = UDim2.fromOffset(190, 18), RichText = true })
    sub.Text = ('<font color="rgb(220,224,232)">Blox Fruit</font><font color="rgb(130,135,145)"> · </font>'
        .. '<font color="rgb(52,211,153)">v.1.0</font><font color="rgb(130,135,145)"> · </font>'
        .. '<font color="rgb(157,162,172)">%s</font>'):format(os.date("%A"))

    self.TabStrip = new("ScrollingFrame", { Position = UDim2.fromOffset(214, 13), Size = UDim2.fromOffset(410, 38),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X,
        ClipsDescendants = true }, header)
    new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
        VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, self.TabStrip)

    -- search bar (replaces the tab strip while it is open)
    local searchFrame = new("Frame", { Position = UDim2.fromOffset(214, 16), Size = UDim2.fromOffset(410, 32),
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
    local btnSearch = iconButton(ICONS.Search, 632)
    local btnSave = iconButton(ICONS.Save, 668)
    local btnUsers = iconButton(ICONS.Users, 704)
    local btnGear = iconButton(ICONS.Gear, 740)
    local btnMin = new("TextButton", { Position = UDim2.fromOffset(782, 17), Size = UDim2.fromOffset(28, 30),
        BackgroundTransparency = 1, Text = "—", TextSize = 15, TextColor3 = THEME.Muted, Font = FONT.Bold,
        AutoButtonColor = false }, header)
    local btnClose = new("TextButton", { Position = UDim2.fromOffset(814, 17), Size = UDim2.fromOffset(28, 30),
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

    -- Compact top-left mini pill shown when the main window is minimized.
    local mini = new("Frame", { Name = "NextHubMiniPill", Position = UDim2.fromOffset(14, 14),
        Size = UDim2.fromOffset(300, 44), BackgroundColor3 = THEME.Card, BorderSizePixel = 0,
        Visible = false, ZIndex = 80 }, gui)
    corner(mini, 22)
    stroke(mini, THEME.CardStroke, 1, 0.08)
    label(mini, { Text = "Next Hub", Font = FONT.Bold, TextSize = 12, Position = UDim2.fromOffset(14, 4),
        Size = UDim2.fromOffset(84, 17), ZIndex = 81 })
    label(mini, { Text = "Blox Fruit · v.1.0 · " .. os.date("%A"), Font = FONT.Regular, TextSize = 9,
        TextColor3 = THEME.Muted, Position = UDim2.fromOffset(14, 21), Size = UDim2.fromOffset(128, 14), ZIndex = 81 })
    local fpsBadge = label(mini, { Text = "-- FPS", Font = FONT.Bold, TextSize = 10, TextColor3 = THEME.Green,
        Position = UDim2.fromOffset(148, 0), Size = UDim2.fromOffset(48, 44), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 81 })
    local pingBadge = label(mini, { Text = "-- ms", Font = FONT.Bold, TextSize = 10, TextColor3 = THEME.AccentBorder,
        Position = UDim2.fromOffset(196, 0), Size = UDim2.fromOffset(48, 44), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 81 })
    local expand = new("TextButton", { Position = UDim2.fromOffset(254, 7), Size = UDim2.fromOffset(32, 30),
        BackgroundColor3 = THEME.Row, Text = "⤢", TextColor3 = THEME.Text, Font = FONT.Bold, TextSize = 17,
        AutoButtonColor = false, ZIndex = 82 }, mini)
    corner(expand, 10)
    self.MiniPill, self.MiniFPS, self.MiniPing = mini, fpsBadge, pingBadge
    self:_bind(expand.MouseButton1Click, function() self:SetVisible(true) end)
    self:_bind(RunService.Heartbeat, function(dt)
        self._miniFrames = (self._miniFrames or 0) + 1
        self._miniElapsed = (self._miniElapsed or 0) + dt
        if self._miniElapsed >= 0.5 then
            local fps = math.floor(self._miniFrames / self._miniElapsed + 0.5)
            self._miniFrames, self._miniElapsed = 0, 0
            if self.MiniFPS then self.MiniFPS.Text = tostring(fps) .. " FPS" end
            local ok, ping = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
            if ok and ping and self.MiniPing then self.MiniPing.Text = tostring(math.floor(ping + 0.5)) .. " ms" end
        end
    end)

    -- Non-blocking top-right toast layer.
    self.ToastLayer = new("Frame", { Name = "NextHubToastLayer", AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -14, 0, 14), Size = UDim2.fromOffset(280, 300),
        BackgroundTransparency = 1, ZIndex = 100, ClipsDescendants = false }, gui)

    self:_buildFab()

    tween(self.Scale, { Scale = self.BaseScale }, 0.3, Enum.EasingStyle.Quint)
    return self
end

-- draggable round button: a tap opens or hides the window
function Hub:_buildFab()
    local fab = new("TextButton", { Name = "NextHubToggle", Size = UDim2.fromOffset(48, 48),
        Position = UDim2.new(0, 14, 0.5, -24), BackgroundColor3 = THEME.Window, Text = "N", TextColor3 = THEME.Text,
        Font = FONT.Black, TextSize = 20, AutoButtonColor = false, ZIndex = 50 }, self.Gui)
    corner(fab, 24)
    stroke(fab, THEME.Accent, 2, 0.05)
    self.Fab = fab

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
        if self.MiniPill then self.MiniPill.Visible = false end
        self.Root.Visible = true
        self.Scale.Scale = self.BaseScale * 0.93
        tween(self.Scale, { Scale = self.BaseScale }, 0.28, Enum.EasingStyle.Back)
    else
        tween(self.Scale, { Scale = self.BaseScale * 0.93 }, 0.2, Enum.EasingStyle.Quint)
        task.delay(0.2, function()
            if not self.Visible and self.Root then
                self.Root.Visible = false
                if self.MiniPill then self.MiniPill.Visible = true end
            end
        end)
    end
end

function Hub:Notify(title, description, duration, actionText, actionCallback)
    if not self.ToastLayer then return end
    duration = math.max(1, tonumber(duration) or 4)
    local card = new("Frame", { Size = UDim2.fromOffset(280, actionText and 104 or 82),
        Position = UDim2.fromOffset(300, 0), BackgroundColor3 = THEME.Card, BorderSizePixel = 0,
        ZIndex = 101 }, self.ToastLayer)
    corner(card, 12)
    stroke(card, THEME.CardStroke, 1, 0.05)
    local titleLabel = label(card, { Text = tostring(title or "Next Hub"), Font = FONT.Bold, TextSize = 12,
        Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -54, 0, 18), ZIndex = 102 })
    local timer = label(card, { Text = "(" .. tostring(duration) .. "s)", Font = FONT.Medium, TextSize = 10,
        TextColor3 = THEME.Muted, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8),
        Size = UDim2.fromOffset(38, 18), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 102 })
    label(card, { Text = tostring(description or ""), Font = FONT.Regular, TextSize = 10, TextColor3 = THEME.Muted,
        Position = UDim2.fromOffset(12, 29), Size = UDim2.new(1, -24, 0, actionText and 28 or 32),
        TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 102 })
    if actionText then
        local action = new("TextButton", { Position = UDim2.fromOffset(12, 64), Size = UDim2.new(1, -24, 0, 25),
            BackgroundColor3 = THEME.Accent, Text = tostring(actionText), TextColor3 = Color3.fromRGB(12, 12, 16),
            Font = FONT.Bold, TextSize = 10, AutoButtonColor = false, ZIndex = 102 }, card)
        corner(action, 8)
        self:_bind(action.MouseButton1Click, function()
            safe(actionCallback)
            if card.Parent then card:Destroy() end
        end)
    end
    local bar = new("Frame", { Position = UDim2.new(0, 0, 1, -3), Size = UDim2.new(1, 0, 0, 3),
        BackgroundColor3 = THEME.Accent, BorderSizePixel = 0, ZIndex = 103 }, card)
    corner(bar, 2)
    tween(card, { Position = UDim2.fromOffset(0, 0) }, 0.28, Enum.EasingStyle.Quint)
    task.spawn(function()
        local started = os.clock()
        while card.Parent and os.clock() - started < duration do
            local remain = math.max(0, duration - (os.clock() - started))
            timer.Text = "(" .. tostring(math.ceil(remain)) .. "s)"
            bar.Size = UDim2.new(remain / duration, 0, 0, 3)
            task.wait(0.08)
        end
        if card.Parent then
            tween(card, { Position = UDim2.fromOffset(300, 0) }, 0.2, Enum.EasingStyle.Quint)
            task.wait(0.21)
            if card.Parent then card:Destroy() end
        end
    end)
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
local function fadePageElements(page, show, duration)
    if not page then return end
    local function fadeObject(obj)
        local props = {}
        if obj:IsA("GuiObject") then
            local ok, value = pcall(function() return obj.BackgroundTransparency end)
            if ok then
                local key = "NH_OrigBackgroundTransparency"
                if obj:GetAttribute(key) == nil then obj:SetAttribute(key, value) end
                props.BackgroundTransparency = show and obj:GetAttribute(key) or 1
                if show then obj.BackgroundTransparency = 1 end
            end
        end
        if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
            for _, prop in ipairs({"TextTransparency", "TextStrokeTransparency"}) do
                local ok, value = pcall(function() return obj[prop] end)
                if ok then
                    local key = "NH_Orig" .. prop
                    if obj:GetAttribute(key) == nil then obj:SetAttribute(key, value) end
                    props[prop] = show and obj:GetAttribute(key) or 1
                    if show then obj[prop] = 1 end
                end
            end
        elseif obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
            local key = "NH_OrigImageTransparency"
            if obj:GetAttribute(key) == nil then obj:SetAttribute(key, obj.ImageTransparency) end
            props.ImageTransparency = show and obj:GetAttribute(key) or 1
            if show then obj.ImageTransparency = 1 end
        elseif obj:IsA("UIStroke") then
            local key = "NH_OrigStrokeTransparency"
            if obj:GetAttribute(key) == nil then obj:SetAttribute(key, obj.Transparency) end
            props.Transparency = show and obj:GetAttribute(key) or 1
            if show then obj.Transparency = 1 end
        end
        if next(props) then tween(obj, props, duration or 0.16, Enum.EasingStyle.Quint) end
    end
    fadeObject(page)
    for _, obj in ipairs(page:GetDescendants()) do fadeObject(obj) end
end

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
        Icon = opts.Icon or ICONS[name] or "", Counter = 0 }, Tab)

    local group = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        Visible = false }, self.Body)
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
        local glyph = ""
        local pill = new("TextButton", { Size = UDim2.new(0, 0, 0, 32), AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = THEME.AccentSoft, BackgroundTransparency = 1, Text = glyph .. name, Font = FONT.Medium,
            TextSize = 12, TextColor3 = THEME.Muted, AutoButtonColor = false, LayoutOrder = #self.Tabs }, self.TabStrip)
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
            tween(t.Pill, { BackgroundTransparency = on and 0.08 or 1, TextColor3 = on and THEME.Text or THEME.Muted }, 0.24)
            tween(t.Ring, { Transparency = on and 0.55 or 1 }, 0.24)
            tween(t.Bar, { BackgroundTransparency = on and 0 or 1,
                Size = on and UDim2.fromOffset(20, 2) or UDim2.fromOffset(0, 2) }, 0.24)
        end
    end

    -- bring the pill into view
    task.defer(function()
        local pill, strip = tab.Pill, self.TabStrip
        if pill and strip and pill.Parent and self.Scale then
            local rel = (pill.AbsolutePosition.X - strip.AbsolutePosition.X) / self.Scale.Scale + strip.CanvasPosition.X
            tween(strip, { CanvasPosition = Vector2.new(math.max(0, rel - 60), 0) }, 0.22, Enum.EasingStyle.Quint)
        end
    end)

    task.spawn(function()
        if prev then
            fadePageElements(prev.Group, false, 0.11)
            tween(prev.Group, { Position = UDim2.fromOffset(-14, 6) }, 0.11, Enum.EasingStyle.Quint)
            task.wait(0.11)
            prev.Group.Visible = false
            prev.Group.Position = UDim2.fromOffset(0, 0)
        end
        if my ~= self.SwitchToken or not self.Root then return end
        for _, t in ipairs(self.Tabs) do
            if t ~= tab then t.Group.Visible = false end
        end
        tab.Group.Position = UDim2.fromOffset(14, 6)
        tab.Group.Visible = true
        fadePageElements(tab.Group, true, 0.26)
        tween(tab.Group, { Position = UDim2.fromOffset(0, 0) }, 0.26, Enum.EasingStyle.Quint)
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
        BackgroundColor3 = state and Color3.fromRGB(12, 12, 16) or THEME.KnobOff,
        Position = state and UDim2.new(1, -(k + 3), 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, sw)
    corner(knob, k / 2)
    local function set(on, animate)
        local pos = on and UDim2.new(1, -(k + 3), 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
        local track = on and THEME.Accent or THEME.ToggleOff
        local knobColor = on and Color3.fromRGB(12, 12, 16) or THEME.KnobOff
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
        BackgroundTransparency = 0.02, BorderSizePixel = 0, LayoutOrder = self.Counter }, col)
    corner(card, 12)
    stroke(card, THEME.CardStroke, 1, 0.4)
    new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 9),
        PaddingBottom = UDim.new(0, 9) }, card)
    new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, card)

    local head = new("Frame", { Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, LayoutOrder = 0 }, card)
    label(head, { Text = title, Font = FONT.Bold, TextSize = 12, Position = UDim2.fromOffset(2, 0), Size = UDim2.new(1, -4, 0, 30) })
    new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -2), Size = UDim2.new(1, -12, 0, 1),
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
    local title = label(row, { Text = text, Font = FONT.Bold, TextSize = 12, TextColor3 = opts.TitleColor or THEME.Text,
        Position = UDim2.fromOffset(14, hasDesc and 9 or 0), Size = UDim2.new(1, -(28 + rightW), 0, hasDesc and 18 or h),
        TextTruncate = Enum.TextTruncate.AtEnd })
    local d
    if hasDesc then
        d = label(row, { Text = desc, Font = FONT.Regular, TextSize = 10, TextColor3 = THEME.Muted,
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
    local row, title = self:_row(o.Label, o.Desc, { RightW = 62 })
    local state = o.Default == true
    local sw, setVisual = makeSwitch(row, state)
    sw.AnchorPoint, sw.Position = Vector2.new(1, 0.5), UDim2.new(1, -12, 0.5, 0)
    title.TextColor3 = state and THEME.Text or THEME.LabelOff

    local api = { Row = row, Label = o.Label }
    function api.Get() return state end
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
    local row = self:_row(o.Label, o.Desc, { RightW = 36, Button = true })
    label(row, { Text = ICONS.Chevron, Font = FONT.Bold, TextSize = 24, TextColor3 = THEME.AccentBorder,
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, -2), Size = UDim2.fromOffset(20, 28),
        TextXAlignment = Enum.TextXAlignment.Center })
    self.Hub:_bind(row.MouseButton1Click, function() safe(o.Callback) end)
    self.Hub:_makePinnable(row, { Kind = "action", Label = o.Label, Run = o.Callback })
    return { Row = row, Label = o.Label }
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
    new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(125, 131, 142), Color3.fromRGB(205, 210, 220)) }, fill)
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
    local holder = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = THEME.Row, BackgroundTransparency = 0.1, BorderSizePixel = 0,
        LayoutOrder = self:_next(), ClipsDescendants = true }, self.Body)
    corner(holder, 11)
    local head = new("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1 }, holder)
    label(head, { Text = o.Label, Font = FONT.Bold, TextSize = 13, Position = UDim2.fromOffset(14, 0),
        Size = UDim2.new(1, -176, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd })
    local pill = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.fromOffset(146, 30), BackgroundColor3 = THEME.Input, Text = "", AutoButtonColor = false }, head)
    corner(pill, 9)
    stroke(pill, THEME.CardStroke, 1, 0.3)
    local valueLabel = label(pill, { Text = tostring(current), Font = FONT.Bold, TextSize = 12,
        TextColor3 = THEME.AccentBorder, Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(1, -34, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd })
    label(pill, { Text = "⌄", Font = FONT.Bold, TextSize = 17, TextColor3 = THEME.Lavender,
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
        Size = UDim2.fromOffset(14, 24), TextXAlignment = Enum.TextXAlignment.Center })

    local reg = self.Hub.Registry
    reg[#reg + 1] = { tab = self.Tab, frame = holder, key = tostring(o.Label):lower() }
    local api = { Row = holder, Label = o.Label }
    local overlay
    local function closeModal()
        if overlay then overlay:Destroy(); overlay = nil end
    end
    local function choose(v, silent)
        current = v
        valueLabel.Text = tostring(v)
        if not silent then safe(o.Callback, v) end
    end
    local function openModal()
        closeModal()
        overlay = new("Frame", { Name = "DropdownBackdrop", Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.38,
            ZIndex = 200 }, self.Hub.Gui)
        local backdrop = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
            Text = "", AutoButtonColor = false, ZIndex = 200 }, overlay)
        local modal = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(300, 300), BackgroundColor3 = THEME.Card, BorderSizePixel = 0,
            ZIndex = 201 }, overlay)
        corner(modal, 14)
        stroke(modal, THEME.CardStroke, 1, 0.02)
        label(modal, { Text = tostring(o.Label or "Choose"), Font = FONT.Bold, TextSize = 14,
            Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -56, 0, 22), ZIndex = 202 })
        label(modal, { Text = "Choose one option", Font = FONT.Regular, TextSize = 10,
            TextColor3 = THEME.Muted, Position = UDim2.fromOffset(16, 36),
            Size = UDim2.new(1, -32, 0, 18), ZIndex = 202 })
        local close = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 9),
            Size = UDim2.fromOffset(28, 28), BackgroundColor3 = THEME.Row, Text = "×",
            TextColor3 = THEME.Text, Font = FONT.Bold, TextSize = 18, AutoButtonColor = false, ZIndex = 203 }, modal)
        corner(close, 8)
        close.MouseButton1Click:Connect(closeModal)
        backdrop.MouseButton1Click:Connect(closeModal)
        local list = new("ScrollingFrame", { Position = UDim2.fromOffset(12, 62), Size = UDim2.new(1, -24, 1, -74),
            BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
            CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 202 }, modal)
        new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, list)
        for i, option in ipairs(options) do
            local active = option == current
            local row = new("TextButton", { Size = UDim2.new(1, -4, 0, 34),
                BackgroundColor3 = active and THEME.AccentSoft or THEME.Row, Text = tostring(option),
                TextColor3 = active and THEME.Text or THEME.Muted, Font = active and FONT.Bold or FONT.Medium,
                TextSize = 12, AutoButtonColor = false, LayoutOrder = i, ZIndex = 203 }, list)
            corner(row, 9)
            row.MouseButton1Click:Connect(function()
                choose(option)
                closeModal()
            end)
        end
        modal.Size = UDim2.fromOffset(288, 280)
        tween(modal, { Size = UDim2.fromOffset(300, 300) }, 0.18, Enum.EasingStyle.Quint)
    end
    self.Hub:_bind(pill.MouseButton1Click, openModal)
    function api.Get() return current end
    function api.Set(v, silent) choose(v, silent) end
    function api.SetOptions(newList) options = newList or {} end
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
    self.Hub:_hover(confirm, "BackgroundColor3", THEME.Accent, Color3.fromRGB(214, 214, 224))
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
    local body = label(row, { Text = o.Text or "", Font = FONT.Regular, TextSize = 10, TextColor3 = THEME.Muted,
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
            BackgroundColor3 = THEME.Lavender, BackgroundTransparency = 0.96, BorderSizePixel = 0 }, parent)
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
        BackgroundTransparency = 0.02, BorderSizePixel = 0 }, parent)
    corner(f, 14)
    stroke(f, THEME.CardStroke, 1, 0.08)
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
    cardTitle(info, "", "Player Info")
    local eye = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 7), Size = UDim2.fromOffset(26, 24),
        BackgroundTransparency = 1, Text = ICONS.Eye, TextSize = 14, TextColor3 = THEME.Muted, AutoButtonColor = false }, info)

    local avatar = new("ImageLabel", { Position = UDim2.fromOffset(12, 38), Size = UDim2.fromOffset(48, 48), BackgroundColor3 = THEME.Row,
        BorderSizePixel = 0 }, info)
    corner(avatar, 24)
    task.spawn(function()
        local ok, img = pcall(function()
            return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
        end)
        if ok and img and avatar.Parent then avatar.Image = img end
    end)
    local nameLabel = label(info, { Text = displayName, Font = FONT.Bold, TextSize = 13, Position = UDim2.fromOffset(64, 38),
        Size = UDim2.fromOffset(96, 20), TextTruncate = Enum.TextTruncate.AtEnd })
    label(info, { Text = "✓", Font = FONT.Bold, TextSize = 12, TextColor3 = THEME.Green, Position = UDim2.new(1, -26, 0, 38),
        Size = UDim2.fromOffset(16, 20), TextXAlignment = Enum.TextXAlignment.Center })
    label(info, { Text = ICONS.Crown .. "  Member", Font = FONT.Medium, TextSize = 11, TextColor3 = THEME.AccentBorder,
        Position = UDim2.fromOffset(64, 62), Size = UDim2.fromOffset(110, 18) })

    local function statRow(y, icon, name, color)
        local r = new("Frame", { Position = UDim2.fromOffset(10, y), Size = UDim2.fromOffset(170, 24), BackgroundColor3 = THEME.Row,
            BackgroundTransparency = 0.1, BorderSizePixel = 0 }, info)
        corner(r, 8)
        makeIcon(r, icon, 15, THEME.AccentBorder, UDim2.fromOffset(7, 4))
        label(r, { Text = name, Font = FONT.Medium, TextSize = 10, TextColor3 = THEME.Muted,
            Position = UDim2.fromOffset(27, 0), Size = UDim2.new(0.5, -18, 1, 0) })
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
    cardTitle(credits, ICONS.Users, "Credits")
    local function creditRow(y, icon, title, sub, callback)
        local b = new("TextButton", { Position = UDim2.fromOffset(10, y), Size = UDim2.fromOffset(170, 50), BackgroundColor3 = THEME.Row,
            BackgroundTransparency = 0.1, BorderSizePixel = 0, Text = "", AutoButtonColor = false }, credits)
        corner(b, 11)
        self:_hover(b, "BackgroundColor3", THEME.Row, THEME.RowHover)
        local badge = new("Frame", { Position = UDim2.fromOffset(8, 10), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = THEME.AccentSoft,
            BackgroundTransparency = 0.45, BorderSizePixel = 0 }, b)
        corner(badge, 10)
        makeIcon(badge, icon, 18, THEME.Text, UDim2.fromOffset(6, 6))
        label(b, { Text = title, Font = FONT.Bold, TextSize = 13, Position = UDim2.fromOffset(52, 7), Size = UDim2.new(1, -58, 0, 18) })
        label(b, { Text = sub, Font = FONT.Regular, TextSize = 10, TextColor3 = THEME.Muted, Position = UDim2.fromOffset(52, 25),
            Size = UDim2.new(1, -58, 0, 16) })
        self:_bind(b.MouseButton1Click, function() safe(callback) end)
    end
    creditRow(38, ICONS.Discord, "Discord", "Join Server", function()
        local copied = copyText(self.Opts.DiscordInvite or "")
        safe(self.Callbacks.Discord)
        self:Notify("Discord", copied and "Invite link copied to clipboard." or "Discord action triggered.", 3)
    end)
    creditRow(94, ICONS.TikTok, "TikTok", "@nexthub", function()
        local copied = copyText(self.Opts.TikTokUrl or "")
        safe(self.Callbacks.TikTok)
        self:Notify("TikTok", copied and "Profile link copied to clipboard." or "TikTok action triggered.", 3)
    end)
    label(credits, { Text = "Developed by Next Hub", Font = FONT.Medium, TextSize = 10, TextColor3 = THEME.Dim,
        AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -20, 0, 16),
        TextXAlignment = Enum.TextXAlignment.Center })

    ----------------------------------------------------------------------------
    -- right column: hero banner
    ----------------------------------------------------------------------------
    local banner = new("Frame", { Position = UDim2.fromOffset(200, 0), Size = UDim2.fromOffset(526, 104),
        BackgroundColor3 = Color3.fromRGB(18, 18, 23), BorderSizePixel = 0, ClipsDescendants = true }, canvas)
    corner(banner, 14)
    stroke(banner, THEME.CardStroke, 1, 0.35)
    new("UIGradient", { Rotation = 0, Color = ColorSequence.new(Color3.fromRGB(27, 27, 33), Color3.fromRGB(15, 15, 19)) }, banner)
    buildHexPattern(banner, 526, 104, 24)

    -- the cursive title is a picture; a brush-style font stands in until it has loaded
    local titleFallback = label(banner, { RichText = true, Font = FONT.Black, TextSize = 22, Rotation = 0,
        Position = UDim2.fromOffset(18, 10), Size = UDim2.fromOffset(330, 42),
        Text = '<font color="rgb(250,250,253)">NEXT</font> <font color="rgb(214,214,224)">GENERATION</font>' })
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

    local function statCard(i, title, icon, valueColor)
        local c = new("Frame", { Position = UDim2.fromOffset(12 + (i - 1) * 82, 44), Size = UDim2.fromOffset(76, 84), BackgroundColor3 = THEME.Row,
            BackgroundTransparency = 0.1, BorderSizePixel = 0 }, sys)
        corner(c, 11)
        makeIcon(c, icon, 14, THEME.AccentBorder, UDim2.new(0.5, -7, 0, 4))
        label(c, { Text = title, Font = FONT.Medium, TextSize = 9, TextColor3 = THEME.Muted, Position = UDim2.fromOffset(0, 19),
            Size = UDim2.new(1, 0, 0, 12), TextXAlignment = Enum.TextXAlignment.Center })
        local value = label(c, { Text = "-", Font = FONT.Black, TextSize = 16, TextColor3 = valueColor or THEME.Text, Position = UDim2.fromOffset(0, 33),
            Size = UDim2.new(1, 0, 0, 25), TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd })
        local sub = label(c, { Text = "", Font = FONT.Bold, TextSize = 8, TextColor3 = THEME.Muted, Position = UDim2.fromOffset(0, 62),
            Size = UDim2.new(1, 0, 0, 12), TextXAlignment = Enum.TextXAlignment.Center })
        return value, sub
    end
    local fpsValue, fpsSub = statCard(1, "FPS", ICONS.Gauge, THEME.Text)
    local pingValue, pingSub = statCard(2, "Ping", ICONS.Wifi, THEME.AccentBorder)
    local regionValue, regionSub = statCard(3, "Region", ICONS.Globe, THEME.AccentBorder)
    local execValue, execSub = statCard(4, "Executor", ICONS.CPU, THEME.Text)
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
        local initial = (self.Opts.QuickToggles and self.Opts.QuickToggles[key] ~= nil) and self.Opts.QuickToggles[key] == true or (key == "AutoSave")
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
            sec("Main Farm", "",
                dd("Weapon", { "Melee", "Sword", "Gun", "Blox Fruit" }, "Melee"),
                dd("Farm Method", { "Quest", "Nearest", "Bones", "Cake Prince" }, "Quest"),
                sl("Nearest (Distance)", 100, 5000, 1500),
                tg("Auto Farm"),
                tg("Take Quest", "Accept Quest for Bones/Cakes"),
                tg("Auto Bones")),
        },
        Right = {
            sec("Farm Settings", "",
                tg("Use Buddha with farming", "Uses Buddha Z while combat farming when the skill is ready."),
                sl("Tweening Speed", 50, 350, 246),
                tg("Use Portal C to teleport", nil, true),
                tg("Instant TP (Gravity F)", "You need atleast 50 mastery for this to work"),
                sl("Farm Distance", 5, 40, 18)),
        } },
    { Name = "Sub Farm",
        Left = {
            sec("Quest Farm", "", tg("Complete Citizen Quest", nil, true), tg("Complete Rainbow Haki Quest")),
            sec("Items Farm", "", tg("Auto Get Yama (Fully)"), tg("Auto Get Tushita (Fully)"),
                tg("Ignore Get God's Chalice"), tg("Auto Get CDK (Fully)")),
        },
        Right = {
            sec("Timely Farm", "", tg("Auto Elite Hunter"), tg("Auto Pirate Raid"), tg("Auto Soul Reaper"),
                tg("Auto Open Colors Plate"), tg("Auto True Form Rip Indra")),
        } },
    { Name = "Sea Event",
        Left = {
            sec("Mirage Event", "", tg("Auto Find Mirage Island"), tg("Teleport to Mirage")),
            sec("Kitsune Event", "", tg("Auto Find Kitsune Island"), tg("Teleport to Shrine"), tg("Auto Collect Azure Embers")),
        },
        Right = {
            sec("Sea Farm", "",
                dd("Select Boat", { "PirateBrigade", "MarineBrigade", "Sloop", "Beast Hunter" }, "PirateBrigade"),
                dd("Select Zone", { "Level 1", "Level 2", "Level 3", "Level 4", "Level 5", "Level 6" }, "Level 6"),
                sl("Boat Height", 1, 100, 31),
                sl("Boat Speed", 50, 350, 250),
                dd("Sea Event Targets", { "Terror Shark", "Piranha", "Fish Crew", "Sea Beast" }, "Terror Shark"),
                dd("Select Owned Boat", { "My Boat" }, "My Boat")),
        } },
    { Name = "Player",
        Left = {
            sec("Player Stats", "", sl("Select Points", 1, 100, 10), tg("Melee"), tg("Defense"), tg("Sword"), tg("Gun"),
                tg("Demon Fruit")),
        },
        Right = {} },
    { Name = "Dragon Update",
        Left = {
            sec("Berry Farm", "", tg("Auto Collect Berries"), tg("Hop If No Berries")),
            sec("Belt Obtainment", "", ac("Teleport to Dojo Trainer"),
                tg("Auto Dojo Belts", "Orange and Blue require another player; return to the trainer after completing them.")),
        },
        Right = {
            sec("Prehistoric Event", "",
                tg("Fully Auto Afk Prehistoric Island", "Farms materials and crafts a Volcanic Magnet if missing, unless Ignore Magnet is enabled."),
                tg("Ignore Magnet", "Continue Farming Afk Prehistoric without needing the magnet."),
                tg("Auto Find Prehistoric Island"), tg("Teleport to Prehistoric Island"), tg("Auto Complete Volcanic Event"),
                tg("Use Skull Guitar for Volcano", "Uses Skull Guitar custom shoot to patch the volcano", true)),
        } },
    { Name = "Dungeon",
        Left = {
            sec("Raid Menu", "",
                dd("Raid Chip", { "Flame", "Ice", "Quake", "Light", "Dark", "Spider", "Rumble", "Magma", "Buddha", "Sand", "Phoenix", "Dough" }, "Flame"),
                tg("Auto Buy Chip"), tg("Auto Complete Raid"), tg("Instant Kill Islands 4-5"),
                tg("Auto Unstore Below 1m Fruit", "this will ignore fruit skins"), tg("Auto Awaken"),
                sl("Frags Cap", 0, 10000, 1000)),
        },
        Right = {
            sec("Fruit Menu", "", ac("Open Normal Shop"), ac("Open Advanced Shop"), tg("Auto Roll Fruit"),
                tg("Auto Store Fruit", nil, true), tg("Teleport to Fruit", nil, true), tg("Ignore Fruits")),
        } },
    { Name = "Trials",
        Left = {
            sec("Trials", "", ac("Go to Race Door"),
                tg("Auto (Activate) Race", "instantly activates the race the moment 2+ accounts are ready there"),
                dd("Select Players Multi", { "None" }, "None"),
                ac("Refresh Multi Trial Players"),
                tg("Multi Trial", "With Auto Complete Trials, activates race when two selected players are near their doors."),
                tg("Auto Reset in Trial", "Resets near the trial PvP forcefield when it appears.")),
        },
        Right = {
            sec("Misc Trial", "", tg("Auto Upgrade Gear"), tg("Auto Activate V3"), tg("Auto Activate V4"), tg("Auto Look Moon")),
        } },
    { Name = "Travel",
        Left = {
            sec("World Travel", "", ac("Teleport to World 1"), ac("Teleport to World 2"), ac("Teleport to World 3")),
            sec("Island Travel", "",
                dd("Select Island", { "Tiki Outpost", "Hydra Island", "Great Tree", "Floating Turtle", "Castle on the Sea", "Haunted Castle", "Port Town" }, "Tiki Outpost"),
                tg("Start Traveling")),
        },
        Right = {
            sec("Server Travel", "", inp("JobID", "JobID"), ac("Copy Current Job ID")),
        } },
    { Name = "Tiktok Shop",
        Left = {
            sec("Selection Shop", "",
                dd("Select Melee", { "Black Leg", "Electro", "Fishman Karate", "Dragon Claw", "Superhuman", "Death Step", "Sharkman Karate", "Electric Claw", "Dragon Talon", "Godhuman" }, "Black Leg"),
                tg("Auto Buy Melee"),
                dd("Abilities", { "Geppo", "Buso Haki", "Soru", "Ken Haki" }, "Geppo"),
                ac("Buy Ability"),
                dd("Gun list", { "Slingshot", "Flintlock", "Musket", "Cannon" }, "Slingshot"),
                ac("Buy Gun"),
                dd("Accessories", { "Black Cape", "Pink Coat", "Swordsman Hat" }, "Black Cape")),
        },
        Right = {
            sec("Normal Fruit Dealer", "",
                dd("Select Fruit to Buy", { "Buddha-Buddha", "Rocket-Rocket", "Spin-Spin", "Blade-Blade", "Spring-Spring" }, "Buddha-Buddha"),
                tg("Auto Buy Fruit (Normal Dealer)"), ac("Buy Selected Fruit")),
            sec("Race Shop", "", ac("Cyborg Race"), ac("Ghoul Race")),
        } },
    { Name = "Misc",
        Left = {
            sec("Team Selection", "", ac("Join Marines Team"), ac("Join Pirates Team")),
            sec("Menu Openings", "", ac("Open Title Names"), ac("Open Awakenings"), ac("Open Barista / Juice Recipes")),
        },
        Right = {
            sec("Players Clients", "", tg("Remove Observation Effect"), sl("Walk Speed", 16, 300, 50), sl("Jump Power", 50, 300, 50),
                tg("X-ray Vision"), tg("Infinite Zoom"), tg("White Screen")),
        } },
    { Name = "Webhook",
        Left = {
            sec("General Webhook", "", inp("Main Webhook Url", "Main Webhook Url"), tg("Enable Send Webhook"), ac("Send Test Webhook")),
            sec("World & Fruit Events", "", tg("Send Webhook Prehistoric")),
        },
        Right = {
            sec("Data Log & Farm Tracker", "", tg("Enable Data Log Webhook"),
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
function Hub:GetCollectTab() return self.TabByName["Collect"] end
function Hub:GetSettingsTab() return self.TabByName["Settings"] end

function Hub:_mount(tab, builder)
    if type(builder) ~= "function" or not tab then return end
    local ok, err = pcall(builder, tab, self)
    if not ok then warn("[Next Hub UI] content error: " .. tostring(err)) end
end
function Hub:SetESPContent(builder) self:_mount(self:GetESPTab(), builder) end
function Hub:SetCollectContent(builder) self:_mount(self:GetCollectTab(), builder) end
function Hub:SetSettingsContent(builder) self:_mount(self:GetSettingsTab(), builder) end

-- The shell opens first. Home and the stub tabs are filled in behind it, one piece per frame.
function Hub:_buildDashboard()
    self:AddTab("Home", { Custom = true })
    self:AddTab("ESP")           -- your ESP goes here        (Hub:SetESPContent)
    self:AddTab("Collect")      -- fruit collection controls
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

    -- Toggles (the panel buttons flip these while the script runs)
    ESP_ENABLED = true,          -- show the fruit labels
    SHOW_PICTURE = true,         -- fruit picture on the label
    SHOW_ISLAND = true,          -- island name on the label
    SHOW_DISTANCE = true,        -- distance on the label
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
        Mythical = Color3.fromRGB(255, 85, 85),
        Legendary = Color3.fromRGB(255, 160, 40),
        Other = Color3.fromRGB(255, 255, 255),
        Unknown = Color3.fromRGB(255, 220, 60),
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
        SUBTITLE = "Fruit ESP + Auto Collect",
        VERSION = "1.0",
        LOGO = true,             -- show the logo image (falls back to the letters "NH" if it can't load)
        LOGO_VERSION = 1,        -- bump this if you replace the logo image
        WIDTH = 540,             -- window size in pixels (shrinks to fit small screens)
        HEIGHT = 340,
        TRANSPARENCY = 0.06,     -- window see-through amount (0 = solid black, 1 = invisible)
        ROW_TRANSPARENCY = 0.15, -- same for the rows and cards inside it
        THEME = {
            WINDOW = Color3.fromRGB(9, 11, 17),
            ROW = Color3.fromRGB(19, 22, 30),
            ICON = Color3.fromRGB(28, 32, 43),
            ACTIVE = Color3.fromRGB(27, 31, 42),
            BORDER = Color3.fromRGB(33, 37, 49),
            TEXT = Color3.fromRGB(240, 242, 248),
            MUTED = Color3.fromRGB(118, 125, 142),
            ACCENT = Color3.fromRGB(33, 150, 243),
            OFF = Color3.fromRGB(62, 66, 78),
            ROW_HOVER = Color3.fromRGB(26, 30, 40),
            ICON_HOVER = Color3.fromRGB(40, 45, 60),
            ACCENT_HOVER = Color3.fromRGB(70, 175, 255),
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
    rocket = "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",
    rubber = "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",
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
    venom = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAATGklEQVR42u1bW2wc13n+zszuzuzsLpdLckmtKIlcqiJoirRurI1IcQTJNRRTjuqHPLRImlh+CAoIMGwUtWEHTuCHGLm0tdHAQdFL7MRx2wBBYSgSYyG1XBeQU9ekLpa0oilbpERTK3FJLpfkzs7szszpw/AcntkbRV2KFOgBCO7lnNnzf///f//lzAD3YBy+xc9+Hwb5fdhEQu4CHAeQJKTtK6t+fjeHdLcuRNmmSSeS8haakLs8giRIJxKks7pVOA6iskxVyFRcEyWERmWZwnHumRVJd9uUVMlPFeJAFAYAorLsClNlqJKf9vp8UIgDDpzjoNfnQ6/Pd0+tT7oXF60lDLOQeusYcKrkpyJA/ycASMhdUIiz8oHjghCVZSqF9eVflCrM2XBKBACSWhQ7/BKS8hYqXkchDhKkE6/fAze4qwCokKlosqrkp1FCaDUzfn35j4GSsixYZomD4HNmMVa8uWIZkp8m5K6VNf9bABxeBfXDNbTvc2axwy/hgNKApBaFs6TBpC6bHy5bv+h/FCaVMGnrGNdzSGpRHGjsdjcY1iGFdYRoxhsd7tJYlWFWQ/wduQuwr7h+rigAgLHiTXQH2pDUorDMEsb1HMaKN2GQJlL1+sZriJBOkrJcC7LMEnyKH92BNozO3fS4FICaITEhd3EOMWCTRf+jWDJeu708IKweQaT0G6iQqeGUyHU6DlInbWB+29dYxOjcIg40dsMySy7Kih8n5scwSxtJmk5U1WKUEHqwoRnjeg4AsFHWMGnrnjm/M00CSXL3BJuUA5GUt9AXD/fCcEZx8qiOkayKavNqusBhIZZvsN6hzXSOvni4F3uabbqeJCtMUIz5CnGZ3lnS0B1ow7iew6StYyo4AwA40NiNPc02TcpbaFLeQr/g9/O/ZjpHDzY0ezbG1jEXkMI6VMlPVch0h19Cec4gumDivj689sER/M33768Ix3Vd4HUhAXnrzX5s3afgN29aGHx8J0ZeT9GE00lYVsbmAQ5AZQo44EwPwFnS+OurUhrOkoakloDjdzUsRQYwGHLnH7sBrnmmfRQ0TML9fvDxnbj4b2m+lkeGZZPfFTPQsTuE40Ml/PCNC/A5s3gJE+jcsHHtHJC2r2BPi7vwpy+cxU/ecH1wV1NkOeGzcWq2k4g+72rKwP5DrtAnj+quEABQ0DAVnMFY8eYyQBqksI52PYUhyrQMjM4tAgC6A23wKX7uPgAw9PZp7JDb0RSJAQDO0Cn0LmlIWRZ96hsSnnx5NwBg8wtn8aOfOcjRRvIvP5img49vuP0ocO5dip+8cROzpIlYUjNefYXiFxd24xcXdmNPs82zOikyACmsYzA8gJNHdZw8qldci1nD6NwiD21TwRkO2ODjO9HjAgwAXPikFuXrztApLvz+Qxq/zpMvb3cFyY7g0L48dsUMAIAZDWDo7dM8x1gDABSnZmUy9PZp5EkcKmTa11jkPwIAr75CV+I0/U9XS0vDcJY0jM4twlnS4FP8AOAhMktq9giqSj3ui3+X0OEkuM+La5wlDT1NEQ7C1557AJ/NuDI99Q0fpOwI3xcA7D+kYU+zTYcnKPnVzCQn3duqBhOkE3uabfrqKy6PtA6o7qZiu/Dtb53DiWM3cOCxdfjiQ1vx4nPvAgB6miJcGObXUljnJs6+vyqlAQDbnU3ImDp8ih/jeg4bZRc8xhsirwBAx+4Qnv2rJxBtOONRCgBMD7vaP/peCH/7cwsmlWA4pbog+GqFNEY0+w8pAPJes8mO4Ht/vwvPLjyBKx8b+Os//yf0NEWwg7RjznY8hJbUorAKGtC0otGrkS0ATaPDSSBj6h7yY5bT4SRwNZzG6Nyix2pOHLuBLz70ER79s9opzMmjOkyqMnegp2Y7SZpO4HCVvEaqpvVdMQO7YgZMKlX1aXH86uf/yl+foVNcs0z4GPzwKX44SxraCy1IalG06yk4S5oHKMssVcR9Zv4AMBgeQIeTQE9TBG/94L/x9b4PMPPbU575rQMqWgdUzi0du0P42nMPYE+zTcPqkapJnVSeSe1ptunzP94FMxrgPsUuLI7jb36Kvb3/gKsf5D0kJ5IXAGRR4trdFu/E1oZ2bIuvVIQ+xc+1vlHWYJklnj0ySxgMDwAAtja0YzA8gPZCi8fs//FHMqaHDTixXXBiu3iY3NxCuaVEzOOglNYGgFIKFTLt2B3C1n0Kurf6oRAHh/bl+UXFH3tw3U30NRYB8iXs1FrQ4STwcDDp0SwTxjJLXOhzmQkM5TUktSiksJv7M6vZFu/Etngn4oqGx9b1IqlF0SS7W0znVyxrW7wTO0g7AOCmz40+R98LAQAuvmfi5FEdPmcWDz5yH6TsCCfG9VKyohLljrReSmJPs43NLa42dz8Uwoljn+HpZyJ4/scmtu7bhaPvncXJozoO7QMmTgXQXojCp1wG4MfWBndD2wBcXJhCDH6sb2itQHwqOIMO+zI38XKSA8DXsWuey7gkNq1PeCzn6WcIgBGMZFXgqA7A3d+F+QCeeqIN/dsv8FD54CMmvvr1ixS2l/gJAHz3uxS//N4f8OxPyo5wpj8+VAILg+LYQdoxsphFUovyjV5fmK4qdE9sJSEZzX6Oc5kJj78z91jrOHYjhbHiTeRJHIZTIs1knvY0RbD/kIYnX96Omd+eQuuAymX5518bFWRIROb/y29KePLl7ZCyI5geNtDyyB789AUX1dG5RXQH2nhYA/kSBkM6hpaG0V5oQVzROKO3agqoLVeA0RPbgNHs5ytZZz6NRCjhAUn8ns2Z1s2qAJ3LTLghU94CZ3HYzVgjMcS+kuXk/eorFB/eaMO3n59HjtKKwoiUNyHferMfbdYwnn6GoGN3CJtbaAUADARGThcXpjypqzjEjTNTrqftcpCuL0yDyLZnzrRu8nTZp6y431BeQ4d9GTH4cVp30++epkjdqpCUR4EoIbSvseguWk4jVclPd/grk0YprKPDSfANlGuH+WoMfk+8rzdaNYVbhWgh7HqeJEYQno8/cnD//AP4eNi1iB9+/nFVzdfMBMU6nS1itX611hYjsWpAMPMtF0z8nmm0VXMLK2rLHCxRwHOZiTXzxP0DA/j+f/wdTs3KJP2db+LwSy9V5AKrHowkSCeayTxl5s+qvEnbrdFZDsDS3e5AGx5b11tBfOVkyIa/eSXLO//pJS7spK3zRAoAMqZeAUA912MAjus5nCk5GLcvk4TchZocUEv4LygKfWxdb00WFkEod40/3f/HoPN5LtjFhSnPPNFiyoVhUYK11SZtocRercYX6oqp4AxGsirG7ctkTcVQgnQiKsv02Q33VxCTSFYsFIkEKYIglrdralaW9QTuZO0Jc6EmD5BazcU9sRJlLH8rflbeBfJ0d+6icGsBYErrRYd9GccXZjFqfUaq8ZtUq79fLozovz2xDfz9x8PD6HAStyy8aBFiHbAW4SZtHe8WxvFuYRyTtl7zGh32ZVyV0jCpK6Yc2EKbQn9Ib7ktfuxGqoLQRFJjoam8iruVMWnrGJu/ydtgrICqZRnMr9kaS2rmLXhWRpevHddzSFkBGE6JJOQu+ItXoBfr9APYcbTbXZU4CLfKutWELLcCpq2x+ZtciJRlYWx+zNMwYUkO+39VSmOsuAhLaobPmYXPmeVATNo6kohW3YOrfXvlvKCsQVLhAuUnuFJYx7EbKZzLTNQUvh47VzNPsQ9QLszo3CKuSukKjY7OrQgvttjKkygAvAeRsiwYsAkktzOkEPcYXuSCChfI2TYRQXCWtAoTK4/HopWsdYhCsf+jc4twAhoHlgEmCu9931bztPl3pRI/fzSpBC20E2r+NGUBwFfeEgeAKDYjZVmezK9c+OsL0zxBqStgFauRwjowt0q7OqwDBe2WgYzBD2oDcUXj78eXj9OYyff4NkNRWmHrTv2WGBspy6pa2JzLTCBj6siidFsEWC1i3M4csfVW63N2qpyUt1Ap0Fe7KcpOWYJKL9TQJgCAnh1aBsEVcvJGirvDuJ5jH9/xYL7sc2a5S7AMkAkihd1GR7kr9DRFAOGWhCxKaJIlJEIJnM1rUMh/AVSmWmgnFKVVIMYyAFR4Jxn5a8jZNgGAMWeW9jRF4CwtH1jegeDsHgB2sMGEFvngQGM3P1EGgJ7gcqu9Mc37jmLEYPUCM/1pXUciBAyGdDiLPpwpuQiZ5jRsfRgGKKmbBxj5ayiYKaTpBMLqEUStdzA6N4vugHbH2mZRoTvQ5gGBjYeDSR7fGSCjc4voaEygw0mgPdiyEl4LQKxGEnQuM4Epza1hDKdEjPxHVe844wAYTokELYNC8eYFaeM1wLcZltTMNyyabHegjZfEa/HbjbKGjcEk55DVCp1xPYedWguyCnjMFzUv9hMzywlah30Zxy3LK7RdgwPSdAIogDT5VEp8KpSiA4O6IEiBPjjFC56FsjYAxzKQKl5A7xoEF6OCT/EjiShPdjypd1MEo3OzFURXTWhxXF+Y5hwlSe4BCWBzclclPxWTIW8YpBNIL0yQBOnkqCVIJ9TQJpg+FbOLH5KoLFMtNgg10A+jeB4GADijVW9oqJUFlg8WukQiay+0oD3Y4ukq3erY2tCOcT3nNkLoZU9TB3AAyc+7w1J5CEzIXa41OA42BA9QVfJTI38NitJa9XY1NbQJUmTgtsJhvZgeVzT+Jx6wVJSzZf1Cz97K9itrA8jZNjFgk7B6xJsHJOUttCnyIFXhpoqq5Kfh0qcIKr2cGLXQTs6mayW+Wtq/Fc2Kc5jAWZSQMXVM6yZPxsQudFKLQiEO2B0pbO/Mstm9QxVRwHBKbu4Mm4xbV5CkEg0qvSA+FbY+vDKveJ6DkbIM9KzR9+sJzrRdHt6IbIPaMidFKeL2K5zFYcAE1lcDr+nLK9ede6f20ZjhlIieP80RYv7PEiNFaYWsuT9ILYNbAcsbxAZpveqwXsmbRQmn9RlclbdgXM/htD6DLEpcs0z4s3InpMgAFhq+iqy6l7ug2Dke13OQAn2Iqf0wzWlk597BuH25oivkjQI2eNckIXchpvTTRPNBZI3zXFjD6uOv1UD/StqcXYkGteoIKTKAKQDtegoZU+f+vb6hFUN5DZdMC/dFfMiqewF1L2LG+7gK4GoegLySomfVvSg4QBiAHIgji72IAZhcHMakruO0PoOUZaEvFkaWKRh21e5XRS3AEFIhUzW0iQtfQTDLwjNX0GKDSFkWRqUeaLHBCg6Y0npdwao0UIbyLhDrog/jemAv5EAcciDONeyxEtX9PigBdjEDu5jhc3Pxv/Ds4Xpg7+r8JL4Jq0ewZLyGBOn0EJ6itFYQn1E877EABgL77JPANFA866IsDyy3pOK47uxFLmC535nL7fVIJ9dq+Sg4AJZBkANxyIzRA3E3rylmsGRklvcfhxToQ28ojKzaz69HLePWAKh2V6Xo47xSK14AQpu49sXIoAZccBSlFZ9gOxSlFTHVBaWwvNH2+J8gV3wYkvE+cssaLRgZBCV4QGCCMSDCy6+Z1hkQwWIGcrAbsF2DT+WXgPxxqKFNCKr9UEOboJopWq0JXLMtLoYOahluMmROg1oGzwoZKYp8IIJSbiFsBCWvBguOq73ywQAQgWHzlowMwmqc/2fj8/QbKJgpGLCJCpnGmr6MmNqPrHEe00tj+LxwgriPd5D6TVFWGxTMFAynRGIAJT4VxKdC9g3A1odh68MQs0I10A810I/c4rvcckRhPYIJ2i0Xviooy/NFq2DXr95QcGDAIUb+Gs1yZYxV6H3Vu8WZFTCtM8GkQB+kQB+M/DUuPNO+6DZywNWS6KvVhl3MeNbUG2E1zsERXYZdQwvtRKLlKzQW3EbV0CZ0Yc5jmXWjgBgWC6bb64sFt1Ep0OchQ+JTPeVz+Q+weWxTciBeYbJhNc41KAfiHhBE7Yufi1bAPmf/WcS6T/FBDfQj0XwQAHDJtGq33uohXR47WU3AtCyCoGeHPECweWLIqmW6S4ZrHbUIkIHHABNBY/wws3ASRv4aF3g+exzp2eO8CWKa07CNTwiLdrd8OiyeF7BuMeuulhOkrQ9DCvTxllotEqxGeNU4oDztZgJ6opHQ/w8qvUg0H0R69jiyhXNElfxUC+0EtQxOjGs6Ha4WGRTi8FYZK43FjbFNSYE+NMYO1hSeabiWcLUG8ancFW19mB96JkgnYsFttDcUxiXTwsWFX5IE6ayo/+vmAasNAzZRQCoefyM+FXOLHxJV8tOg0seBmM+634mJyPwqgrHRVaVvLmaFMbyPlNUH1UzRDcEDaCAq1NAmXDKnMZf/iFAAZDm9rwvo7dTrDFkxZDKEy/OHWkKWC3jJtLg7sbhtmtPIleZhF3xElceoQhxosUHE1H6kZ4/DKV7guQgA6PnTVe4DoHXFvCuPzorPBzK3qGlF+WucI8RoMbf4Id9LU+RBygQSiZglNgCQnvk1SdOJO3689q4+O8xuqpACfTxCUMvgvYSc7Z7TsYefPJVoFdIVrUwhDth15xY/JN/6zgReeunO93xPHp4WLULswtzRtcqq1f8fd2n8D9t5+mF22Q9MAAAAAElFTkSuQmCC",
    yeti = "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",
    blade = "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",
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
    ice = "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",
    kitsune = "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",
    light = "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",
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
local player = Players.LocalPlayer

if not game:IsLoaded() then game.Loaded:Wait() end

local parentGui = (gethui and gethui()) or game:GetService("CoreGui")

-- Only one copy runs at a time: if the script is executed again (autoexecute + reload link, or a
-- second manual run), the old copy is shut down first so there are no double windows or labels.
local env = (getgenv and getgenv()) or _G
if env.NextHubUnload then pcall(env.NextHubUnload) end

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

function Conns.add(group, conn)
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
    local t = TweenService:Create(inst,
        TweenInfo.new(time or CONFIG.ANIM.TIME, style or Enum.EasingStyle.Quart, Enum.EasingDirection.Out), props)
    t:Play()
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
    local ok = pcall(q, ("loadstring(game:HttpGet(%q))()"):format(CONFIG.RELOAD_URL))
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
        n = n + 1
        if n % 800 == 0 then task.wait() end -- micro-yield on big models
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
    end
end

-- an island that only exists as a model in workspace.Map (Cake Land, Chocolate, Ice Cream, Peanut)
local function addMapModel(m)
    if not m:IsA("Model") then return end
    local key = norm(m.Name)
    if not isWantedIsland(key) then return end
    for k in pairs(islandNames) do
        if k:find(key, 1, true) or key:find(k, 1, true) then return end
    end
    islandNames[key] = true -- reserve now so it isn't added twice while the centre is computed
    task.spawn(function()
        local pos = modelCenter(m)
        if pos and m.Parent then
            Islands[m] = { name = ISLAND_DISPLAY[key] or m.Name, pos = pos }
        else
            islandNames[key] = nil
        end
    end)
end

local function dropIsland(inst)
    if Islands[inst] then
        Islands[inst] = nil
        islandNames[norm(inst.Name)] = nil
    end
end

local function startIslands()
    task.spawn(function()
        local origin = workspace:FindFirstChild("_WorldOrigin") or workspace:WaitForChild("_WorldOrigin", 10)
        local locs = origin and (origin:FindFirstChild("Locations") or origin:WaitForChild("Locations", 10))
        if locs then
            for i, part in ipairs(locs:GetChildren()) do
                addLocationPart(part)
                if i % 25 == 0 then task.wait() end
            end
            Conns.add("islands", locs.ChildAdded:Connect(addLocationPart))
            Conns.add("islands", locs.ChildRemoved:Connect(dropIsland))
        end
        local map = workspace:FindFirstChild("Map") or workspace:WaitForChild("Map", 10)
        if map then
            for _, m in ipairs(map:GetChildren()) do addMapModel(m) end
            Conns.add("islands", map.ChildAdded:Connect(addMapModel))
            Conns.add("islands", map.ChildRemoved:Connect(dropIsland))
        end
        local count = 0
        for _ in pairs(Islands) do count = count + 1 end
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
                n = n + 1
                if n % 1500 == 0 then task.wait() end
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
local Fruits = {}      -- top-level fruit object -> info (the cache)
local rejected = {}    -- objects we looked at and decided are not fruits
local running = true   -- false once the hub is closed
local espActive = false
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
local function waitForAdornee(top, timeout)
    local a = getAdornee(top)
    if a then return a end
    local conn = top.DescendantAdded:Connect(function()
        a = a or getAdornee(top)
    end)
    local t = 0
    while not a and t < timeout and running do
        task.wait(0.05)
        t = t + 0.05
    end
    conn:Disconnect()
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

    applyIdentity(info)
    return info
end

local function removeFruit(top)
    local info = Fruits[top]
    Fruits[top] = nil
    rejected[top] = nil
    if info and info.bb then info.bb:Destroy() end
end

local function addFruit(top)
    if Fruits[top] or rejected[top] then return end
    Fruits[top] = {} -- reserve the slot so it isn't added twice

    task.spawn(function()
        local adornee = waitForAdornee(top, 2)
        if not running or not espActive or not adornee or not top:IsDescendantOf(workspace) then
            Fruits[top] = nil
            if running and espActive then rejected[top] = true end
            return
        end

        local name = nameIdentity(top.Name)
        if not name then
            local waited = 0
            while not meshReady and waited < 1.5 do task.wait(0.1) waited = waited + 0.1 end
            name = resolveFruitName(top, adornee)
        end

        local unknown = false
        if not name then
            -- only things called "...Fruit" get an Unknown label; other dropped items are ignored
            if top.Name:lower():find("fruit", 1, true) then
                name, unknown = unknownLabel(top, adornee), true
                if CONFIG.DUMP_UNKNOWN then pcall(dumpFruit, top) end
            else
                Fruits[top] = nil
                rejected[top] = true
                return
            end
        end
        if not espActive or not top:IsDescendantOf(workspace) then
            Fruits[top] = nil
            return
        end

        local info = createEsp(top, adornee, canonName(name), unknown)
        Fruits[top] = info
        log("Fruit found:", info.name, "| tier", info.tier, "| near", info.island)
        autoKick()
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

    task.spawn(function()
        local kids = workspace:GetChildren()
        for i, o in ipairs(kids) do
            if not espActive then return end
            if looksLikeFruit(o) then addFruit(o) end
            if i % 40 == 0 then task.wait() end -- micro-yield
        end
    end)

    Conns.add("esp", workspace.ChildAdded:Connect(function(o)
        if looksLikeFruit(o) then addFruit(o) end
    end))
    Conns.add("esp", workspace.ChildRemoved:Connect(function(o)
        if Fruits[o] or rejected[o] then removeFruit(o) end
    end))

    -- throttled label updates: not every frame, every CONFIG.UPDATE_RATE seconds
    local acc = 0
    Conns.add("esp", RunService.Heartbeat:Connect(function(dt)
        acc = acc + dt
        if acc < CONFIG.UPDATE_RATE then return end
        acc = 0
        updateLabels()
    end))
end

-- Turn the ESP off: disconnect everything it uses and remove every label
local function stopESP()
    espActive = false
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
    if tweenState.bv then tweenState.bv:Destroy() end
    Conns.clear("tween") -- disconnects the noclip loop
    tweenState = {}
    setText(buttons.tween, "Tween to Fruit")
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
    local char = player.Character
    local hrp = getHRP()
    if not hrp then return end
    local target = forced
    if not target then
        local _, t = pickTarget(hrp)
        target = t
    end
    if not target then
        setText(buttons.tween, "No fruit found")
        task.delay(1.5, function()
            if not tweenState.tween then setText(buttons.tween, "Tween to Fruit") end
        end)
        return
    end

    local bv = Instance.new("BodyVelocity")
    bv.Velocity = Vector3.zero
    bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    bv.Parent = hrp
    -- noclip: the character's parts are listed once, new parts are added by event
    local charParts = {}
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then charParts[#charParts + 1] = p end
    end
    Conns.add("tween", char.DescendantAdded:Connect(function(p)
        if p:IsA("BasePart") then charParts[#charParts + 1] = p end
    end))
    Conns.add("tween", RunService.Stepped:Connect(function()
        for _, p in ipairs(charParts) do
            if p.Parent then p.CanCollide = false end
        end
    end))

    local goal = target.adornee.Position + Vector3.new(0, 3, 0)
    local dist = (goal - hrp.Position).Magnitude
    local tw = TweenService:Create(hrp, TweenInfo.new(dist / CONFIG.TWEEN_SPEED, Enum.EasingStyle.Linear),
        { CFrame = CFrame.new(goal) })
    tweenState = { tween = tw, bv = bv }
    setText(buttons.tween, "Stop Tween")
    tw:Play()

    Conns.add("tween", tw.Completed:Connect(function(state)
        if tweenState.tween ~= tw then return end
        if state == Enum.PlaybackState.Completed and target.adornee.Parent then
            pcall(function()
                firetouchinterest(hrp, target.adornee, 0)
                firetouchinterest(hrp, target.adornee, 1)
            end)
        end
        stopTween()
    end))

    -- stop if the fruit disappears on the way (event: its parent changes)
    Conns.add("tween", target.adornee.AncestryChanged:Connect(function()
        if tweenState.tween == tw and not target.adornee.Parent then stopTween() end
    end))
end

-- ---------- World Warp (Portal, key C) ----------
local function pressKey(key)
    VIM:SendKeyEvent(true, key, false, game)
    task.wait(0.05)
    VIM:SendKeyEvent(false, key, false, game)
end

local function waitFor(cond, timeout, step)
    local t = 0
    step = step or 0.1
    while t < timeout and running do
        local r = cond()
        if r then return r end
        task.wait(step)
        t = t + step
    end
    return cond()
end

local function equipPortal()
    local char = player.Character
    if not char then return false end
    for _, t in ipairs(char:GetChildren()) do
        if t:IsA("Tool") and t.Name:find("Portal") then return true end
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    for _, t in ipairs(player.Backpack:GetChildren()) do
        if t:IsA("Tool") and t.Name:find("Portal") and hum then
            hum:EquipTool(t)
            waitFor(function()
                local held = char:FindFirstChildWhichIsA("Tool")
                return held ~= nil and held.Name:find("Portal") ~= nil
            end, 1.5, 0.05)
            return true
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
local function waitForWarpButton(island, timeout, quiet)
    local want = norm(CONFIG.WARP_ALIASES[island] or island)
    local gui = player:WaitForChild("PlayerGui")
    local candidates = {}
    local function consider(d)
        if d:IsA("TextButton") or d:IsA("ImageButton") then candidates[#candidates + 1] = d end
    end
    for _, d in ipairs(gui:GetDescendants()) do consider(d) end
    local conn = gui.DescendantAdded:Connect(consider)

    local found
    local t = 0
    while not found and running do
        for _, d in ipairs(candidates) do
            if d.Parent and guiVisible(d) then
                local label, name = norm(buttonLabel(d)), norm(d.Name)
                if label == want or name == want
                    or (#want > 3 and (label:find(want, 1, true) or name:find(want, 1, true)
                    or (#label > 3 and want:find(label, 1, true)))) then
                    found = d
                    break
                end
            end
        end
        if found or t >= timeout then break end
        task.wait(0.1)
        t = t + 0.1
    end
    conn:Disconnect()

    if not found and CONFIG.DEBUG and not quiet then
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
local function warpToIsland(island)
    if not getHRP() then return false end
    if not equipPortal() then
        warn("[NextHub] Portal fruit not found in your backpack, skipping the warp")
        return false
    end
    local cooldownLeft = lastWarp + CONFIG.WARP_COOLDOWN - tick()
    if cooldownLeft > 0 then task.wait(math.min(cooldownLeft, CONFIG.WARP_COOLDOWN)) end

    for attempt = 1, CONFIG.WARP_TRIES do
        local hrp = getHRP()
        if not hrp or not running then return false end
        local startPos = hrp.Position
        pressKey(CONFIG.WARP_KEY)                       -- open World Warp
        local b = waitForWarpButton(island, 2.5, attempt < CONFIG.WARP_TRIES)
        if b then
            clickGui(b)
            lastWarp = tick()
            local moved = waitFor(function()
                local h = getHRP()
                return h and (h.Position - startPos).Magnitude > 150
            end, 6, 0.1)
            if moved then
                task.wait(0.15)
                return true
            end
        else
            pressKey(CONFIG.WARP_KEY)                   -- close the menu and try again
            task.wait(0.3)
        end
    end
    return false
end

-- ---------- Auto Collect ----------
local autoOn = CONFIG.AUTO_COLLECT == true   -- restored from the saved settings
local autoRunning = false
local attempted = {}

-- Called whenever a fruit is added; does nothing unless Auto Collect is on
autoKick = function()
    if not autoOn or autoRunning or not running then return end
    autoRunning = true
    task.spawn(function()
        while autoOn and running do
            local hrp = getHRP()
            if not hrp then task.wait(0.5) continue end

            local key, info, dist = pickTarget(hrp, attempted)
            if not info then break end
            attempted[key] = true

            if dist > CONFIG.WARP_MIN_DISTANCE and info.island and info.island ~= "Unknown" then
                setText(buttons.auto, "Auto: warping...")
                pcall(warpToIsland, info.island)
            end
            if not autoOn then break end
            if info.adornee and info.adornee.Parent then
                setText(buttons.auto, "Auto: flying...")
                startTween(info)
                while tweenState.tween and autoOn and running do task.wait(0.1) end
            end
            task.wait(0.1)
        end
        autoRunning = false
        if autoOn then setText(buttons.auto, "Auto Collect: ON") end
    end)
end


--------------------------------------------------------------------------------
-- SECTION 9: NEXT HUB UI INTEGRATION
--------------------------------------------------------------------------------
local hub

local function unloadAll()
    if not running then return end
    Settings.flush()
    running = false
    autoOn = false
    stopTween()
    stopESP()
    Conns.clearAll()
    if hub then
        local old = hub
        hub = nil
        old:Destroy()
    end
    if env.NextHubUnload == unloadAll then env.NextHubUnload = nil end
    log("Unloaded.")
end
env.NextHubUnload = unloadAll

local function makeSection(tab, side, title, icon)
    return tab:Section(side, title, icon)
end

hub = CreateNextHubUI().Create({
    Title = "Next Hub",
    Callbacks = {
        Close = function() unloadAll() end,
        Save = function() Settings.flush() end,
    },
})

-- Fruit ESP tab: the controls are wired directly to the existing ESP engine.
hub:SetESPContent(function(tab)
    local left = makeSection(tab, "Left", "Fruit ESP", "")
    left:Toggle({ Label = "Enable Fruit ESP", Desc = "Show labels over spawned and dropped fruits.",
        Default = CONFIG.ESP_ENABLED, Callback = function(v)
            CONFIG.ESP_ENABLED = v
            if v then startESP() else stopESP() end
            Settings.save()
        end })
    left:Toggle({ Label = "Fruit pictures", Desc = "Show the fruit image on each label.",
        Default = CONFIG.SHOW_PICTURE, Callback = function(v)
            CONFIG.SHOW_PICTURE = v; reapplyAll(); Settings.save()
        end })
    left:Toggle({ Label = "Island name", Desc = "Show the nearest island name.",
        Default = CONFIG.SHOW_ISLAND, Callback = function(v)
            CONFIG.SHOW_ISLAND = v; reapplyAll(); Settings.save()
        end })
    left:Toggle({ Label = "Distance", Desc = "Show distance to each fruit.",
        Default = CONFIG.SHOW_DISTANCE, Callback = function(v)
            CONFIG.SHOW_DISTANCE = v; reapplyAll(); Settings.save()
        end })

    local right = makeSection(tab, "Right", "Rarity Filter", "")
    for _, tier in ipairs({ "Mythical", "Legendary", "Other", "Unknown" }) do
        right:Toggle({ Label = tier, Desc = "Show " .. tier .. " fruits.",
            Default = CONFIG.SHOW_TIERS[tier] ~= false, Callback = function(v)
                CONFIG.SHOW_TIERS[tier] = v; refreshAll(); Settings.save()
            end })
    end
    right:Info({ Label = "Identification", Text = "Fruit names are resolved from object names, attributes and known mesh/texture IDs. Unknown objects can be logged for later mapping." })
end)

-- Collection tab: reuses the original target picker, tween and Portal World Warp code.
hub:SetCollectContent(function(tab)
    local left = makeSection(tab, "Left", "Collection", "")
    local tweenStatus = left:Label({ Label = "Tween status", Text = "Idle" })
    buttons.tween = { set = function(t) tweenStatus.SetText(t) end }
    left:Action({ Label = "Tween to best fruit / Stop", Desc = "Selects the best eligible fruit; click again while moving to stop.",
        Callback = function()
            if tweenState.tween then stopTween() else startTween() end
        end })

    local autoStatus = left:Label({ Label = "Auto Collect status", Text = autoOn and "Enabled" or "Disabled" })
    buttons.auto = { set = function(t) autoStatus.SetText(t) end }
    left:Toggle({ Label = "Auto Collect", Desc = "Optionally World Warps with Portal, then tweens to the selected fruit.",
        Default = autoOn, Callback = function(v)
            autoOn = v
            CONFIG.AUTO_COLLECT = v
            if v then attempted = {}; autoKick() else stopTween() end
            autoStatus.SetText(v and "Enabled — waiting for fruit" or "Disabled")
            Settings.save()
        end })

    local right = makeSection(tab, "Right", "Target Options", "")
    right:Toggle({ Label = "Only Mythical / Legendary", Desc = "Skip lower rarity fruits.",
        Default = CONFIG.AUTO_ONLY_GOOD, Callback = function(v)
            CONFIG.AUTO_ONLY_GOOD = v; Settings.save()
        end })
    right:Toggle({ Label = "Follow rarity filter", Desc = "Skip tiers hidden in the Fruit ESP tab.",
        Default = CONFIG.AUTO_RESPECT_FILTER, Callback = function(v)
            CONFIG.AUTO_RESPECT_FILTER = v; Settings.save()
        end })
    right:Slider({ Label = "Tween speed", Min = 100, Max = 500, Step = 25, Default = CONFIG.TWEEN_SPEED,
        Callback = function(v) CONFIG.TWEEN_SPEED = v; Settings.save() end })
    right:Slider({ Label = "Warp minimum distance", Min = 0, Max = 3000, Step = 100, Default = CONFIG.WARP_MIN_DISTANCE,
        Callback = function(v) CONFIG.WARP_MIN_DISTANCE = v; Settings.save() end })
    right:Info({ Label = "Portal requirement", Text = "World Warp requires a Portal tool/fruit and the game's World Warp menu. If unavailable, the collector falls back to tweening." })
end)

-- Hidden Settings tab is opened by the gear icon in the window header.
hub:SetSettingsContent(function(tab)
    local left = makeSection(tab, "Left", "Display", "")
    left:Dropdown({ Label = "Distance unit", Options = { "studs", "meters" }, Default = CONFIG.DISTANCE_UNIT,
        Callback = function(v) CONFIG.DISTANCE_UNIT = v; reapplyAll(); Settings.save() end })
    left:Slider({ Label = "Maximum ESP distance", Min = 500, Max = 20000, Step = 500, Default = CONFIG.MAX_RENDER_DISTANCE,
        Callback = function(v) CONFIG.MAX_RENDER_DISTANCE = v; refreshAll(); Settings.save() end })
    left:Slider({ Label = "Fruit name text size", Min = 10, Max = 28, Step = 1, Default = CONFIG.TEXT.NAME_SIZE,
        Callback = function(v) CONFIG.TEXT.NAME_SIZE = v; reapplyAll(); Settings.save() end })
    left:Slider({ Label = "Info text size", Min = 9, Max = 24, Step = 1, Default = CONFIG.TEXT.INFO_SIZE,
        Callback = function(v) CONFIG.TEXT.INFO_SIZE = v; reapplyAll(); Settings.save() end })

    local right = makeSection(tab, "Right", "Saving & Diagnostics", "")
    right:Toggle({ Label = "Keep settings between servers", Default = CONFIG.SAVE_SETTINGS,
        Callback = function(v) CONFIG.SAVE_SETTINGS = v; if v then Settings.flush() else Settings.reset() end end })
    right:Toggle({ Label = "Reload after server hop", Default = CONFIG.RELOAD_ON_TELEPORT,
        Callback = function(v) CONFIG.RELOAD_ON_TELEPORT = v; if v then queueReload() end; Settings.save() end })
    right:Input({ Label = "Raw script URL for reloading", Placeholder = "https://.../raw.lua", Default = CONFIG.RELOAD_URL,
        OnConfirm = function(v) CONFIG.RELOAD_URL = (tostring(v):gsub("^%s+", ""):gsub("%s+$", "")); queueReload(); Settings.save() end,
        OnClear = function() CONFIG.RELOAD_URL = ""; Settings.save() end })
    right:Toggle({ Label = "Debug messages", Default = CONFIG.DEBUG,
        Callback = function(v) CONFIG.DEBUG = v; Settings.save() end })
    right:Toggle({ Label = "Copy unknown fruit details", Default = CONFIG.DUMP_UNKNOWN,
        Callback = function(v) CONFIG.DUMP_UNKNOWN = v; Settings.save() end })
    right:Action({ Label = "Reset saved settings", Desc = "Delete the saved settings file.", Callback = function() Settings.reset() end })
end)

--------------------------------------------------------------------------------
-- SECTION 10: START
--------------------------------------------------------------------------------
Conns.add("core", player.OnTeleport:Connect(function()
    Settings.flush()
    queueReload()
end))
queueReload()

task.spawn(function()
    task.wait()
    startIslands()
    if CONFIG.ESP_ENABLED then startESP() end
    log("Ready. Fruit ESP and collection controls are connected to Next Hub.")
end)
