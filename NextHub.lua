--[[
NEXT HUB + QUANTUM ONYX INTEGRATION
The Next Hub purple interface is the only UI. Quantum Onyx gameplay modules
are mounted into its tabs through a compatibility bridge.

Original Quantum Onyx: flazhy
Deobfuscation / reconstruction / rebuild: MooNard Dev - Arena Team
See the supplied BloxFruits-source archive NOTICE.md and CREDITS.md.
The archive notes this is reverse-engineering study material and that use of a
third-party executor violates Roblox Terms of Use. API keys removed from the
supplied reconstruction have not been restored.
This merged file has not been tested inside a live Roblox server.
]]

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
    Logo = [=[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]=],
    Mascot = [=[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]=],
    Title = [=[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]=],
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

    -- root window: a standard Frame for reliable mobile rendering
    local root = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(BASE_W, BASE_H), BackgroundColor3 = THEME.Window, BorderSizePixel = 0 }, gui)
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
        tween(self.Scale, { Scale = self.BaseScale }, 0.25, Enum.EasingStyle.Quint)
    else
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
            task.wait(0.1)
        end
        if my ~= self.SwitchToken or not self.Root then return end
        for _, t in ipairs(self.Tabs) do
            if t ~= tab then t.Group.Visible = false end
        end
        tab.Group.Position = UDim2.fromOffset(0, 10)
        tab.Group.Visible = true
        tween(tab.Group, { Position = UDim2.fromOffset(0, 0) }, 0.22, Enum.EasingStyle.Quint)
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
    self.Hub:_bind(sw.MouseButton1Click, function() if not o.Locked then api.Set(not state) end end)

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
        if o.Locked then return end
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
                if o.Locked then return end
                choose(opt)
                setOpen(false)
                rebuild()
            end)
        end
    end
    rebuild()
    self.Hub:_bind(pill.MouseButton1Click, function() if not o.Locked then setOpen(not open) end end)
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
    -- Next Hub remains the only UI. The source engine populates these tabs
    -- through BridgeLibrary; no duplicate placeholder cards are built.
    self:AddTab("Home", { Custom = true })
    self:AddTab("Farm")
    self:AddTab("Sub Farm")
    self:AddTab("Sea Event")
    self:AddTab("Player")
    self:AddTab("ESP")
    self:AddTab("Dragon Update")
    self:AddTab("Dungeon")
    self:AddTab("Trials")
    self:AddTab("Teleport")
    self:AddTab("Tiktok Shop")
    self:AddTab("Misc")
    self:AddTab("Webhook")
    self:AddTab("Settings", { Hidden = true })
    self:SelectTab("Home")
    task.spawn(function()
        if self.Root then self:_buildHome() end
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


-- Create the Next Hub shell first. The Quantum Onyx engine below writes its
-- original controls into these tabs through a compatibility adapter.
local NextHubUILibrary = CreateNextHubUI({})
local NextHubHub = NextHubUILibrary.Create({ Title = "NEXT HUB" })

local BridgeLibrary = {}
local BridgeWindow, BridgeTab, BridgeSection, BridgeMenu = {}, {}, {}, {}
BridgeWindow.__index = BridgeWindow
BridgeTab.__index = BridgeTab
BridgeSection.__index = BridgeSection
BridgeMenu.__index = BridgeMenu

local BRIDGE_TAB_MAP = {
    Home = "Farm",
    Sub = "Sub Farm",
    SeaEvents = "Sea Event",
    Player = "Player",
    Dragon = "Dragon Update",
    Raid = "Dungeon",
    Trial = "Trials",
    Travel = "Teleport",
    Shop = "Tiktok Shop",
    Misc = "Misc",
    Web = "Webhook",
    ESP = "ESP",
    Status = "Status",
    Console = "Settings",
}

local function bridgeLabel(control)
    local value = {}
    function value:RefreshDesc(text)
        if control and control.SetText then control.SetText(tostring(text or "")) end
    end
    function value:Refresh(text)
        self:RefreshDesc(text)
    end
    return value
end

function BridgeLibrary.new(title, version)
    return setmetatable({ Hub = NextHubHub, Tabs = {} }, BridgeWindow)
end

function BridgeWindow:addTab(name)
    local target = BRIDGE_TAB_MAP[name] or name
    local tab = self.Hub.TabByName[target]
    if not tab then
        tab = self.Hub:AddTab(target, target == "Settings" and { Hidden = true } or nil)
    end
    local proxy = setmetatable({
        Hub = self.Hub,
        NativeTab = tab,
        Name = name,
        SectionCount = 0,
    }, BridgeTab)
    self.Tabs[name] = proxy
    return proxy
end

function BridgeWindow:selectTab(name)
    local target = BRIDGE_TAB_MAP[name] or name
    self.Hub:SelectTab(target)
end

function BridgeWindow:destroy()
    if self.Hub then self.Hub:Destroy() end
end

function BridgeTab:addSection()
    self.SectionCount = self.SectionCount + 1
    local side = (self.SectionCount % 2 == 1) and "Left" or "Right"
    return setmetatable({ Tab = self, Side = side }, BridgeSection)
end

function BridgeSection:_card(title)
    return self.Tab.NativeTab:Section(self.Side, title or "Controls", "◆")
end

function BridgeSection:addMenu(name)
    local card = self:_card(tostring(name or "Controls"))
    return setmetatable({ NativeSection = card }, BridgeMenu)
end

function BridgeSection:addLabel(text, value)
    local control = self:_card("Info"):Label({
        Label = tostring(text or "Info"),
        Text = tostring(value or ""),
    })
    return bridgeLabel(control)
end

function BridgeSection:addButton(text, callback)
    return self:_card("Actions"):Action({
        Label = tostring(text or "Action"),
        Callback = callback,
    })
end

function BridgeMenu:addLabel(text, value)
    local control = self.NativeSection:Label({
        Label = tostring(text or "Info"),
        Text = tostring(value or ""),
    })
    return bridgeLabel(control)
end

function BridgeMenu:addButton(text, callback)
    return self.NativeSection:Action({
        Label = tostring(text or "Action"),
        Callback = callback,
    })
end

function BridgeMenu:addButtonGrid(title, grid)
    for name, callback in pairs(grid or {}) do
        self.NativeSection:Action({
            Label = tostring(name),
            Desc = tostring(title or ""),
            Callback = callback,
        })
    end
end

function BridgeMenu:addToggle(text, default, callback, locked, description, saveKey)
    return self.NativeSection:Toggle({
        Label = tostring(text or "Toggle"),
        Desc = description,
        Default = default == true,
        Callback = callback,
        Locked = locked == true,
    })
end

function BridgeMenu:addDropdown(text, default, options, callback, locked, multi, saveKey)
    local control = self.NativeSection:Dropdown({
        Label = tostring(text or "Select"),
        Default = default,
        Options = options or {},
        Callback = callback,
        Locked = locked == true,
        Multi = multi == true,
    })
    local proxy = {}
    function proxy:Refresh(nextOptions)
        if control and control.SetOptions then control.SetOptions(nextOptions or {}) end
    end
    function proxy:Get()
        return control and control.Get and control.Get() or nil
    end
    function proxy:Set(value, silent)
        if control and control.Set then control.Set(value, silent) end
    end
    return proxy
end

function BridgeMenu:addSlider(text, minimum, maximum, default, callback, locked, step, saveKey)
    return self.NativeSection:Slider({
        Label = tostring(text or "Slider"),
        Min = minimum,
        Max = maximum,
        Default = default,
        Step = step,
        Callback = callback,
        Locked = locked == true,
    })
end

function BridgeMenu:addTextbox(text, callback, confirmText, saveKey)
    return self.NativeSection:Input({
        Label = tostring(text or "Input"),
        Placeholder = tostring(confirmText or text or ""),
        OnConfirm = callback,
        OnClear = function()
            if type(callback) == "function" then callback("") end
        end,
    })
end



local __modules = {{}}
local __cache = {{}}

local function __require(name)
	local cached = __cache[name]
	if cached ~= nil then
		return cached
	end
	local factory = __modules[name]
	if not factory then
		error("module not found: " .. tostring(name))
	end
	local value = factory()
	__cache[name] = value
	return value
end

__modules["abilities"] = function()
local Services = __require("services")

local Abilities = {}
Abilities.__index = Abilities

local SKILL_KEYS = { Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V, Enum.KeyCode.F }
local RACE_KEY = Enum.KeyCode.Y
local HAKI_KEY = Enum.KeyCode.G

local COOLDOWNS = {
	[Enum.KeyCode.Z] = 6,
	[Enum.KeyCode.X] = 8,
	[Enum.KeyCode.C] = 10,
	[Enum.KeyCode.V] = 12,
	[Enum.KeyCode.F] = 16,
	[Enum.KeyCode.Y] = 45,
	[Enum.KeyCode.G] = 6,
}

function Abilities.new(state, remotes, combat, movement)
	local self = setmetatable({}, Abilities)
	self.state = state
	self.remotes = remotes
	self.combat = combat
	self.movement = movement
	self.ready = {}
	self.index = 1
	self.lastCast = 0
	self.lastHaki = 0
	for _, key in ipairs(SKILL_KEYS) do
		self.ready[key] = 0
	end
	return self
end

function Abilities:press(key, holdTime)
	local manager = game:GetService("VirtualInputManager")
	local held = holdTime or 0.06
	local ok = pcall(function()
		manager:SendKeyEvent(true, key, false, game)
		task.wait(held)
		manager:SendKeyEvent(false, key, false, game)
	end)
	return ok
end

function Abilities:onCooldown(key)
	local ready = self.ready[key] or 0
	return os.clock() < ready
end

function Abilities:startCooldown(key)
	self.ready[key] = os.clock() + (COOLDOWNS[key] or 8)
end

function Abilities:cast(key)
	if self:onCooldown(key) then
		return false
	end
	local ok = self:press(key)
	if ok then
		self:startCooldown(key)
		self.state:increment("attacks")
	end
	return ok
end

function Abilities:rotation(target)
	if not self.state:enabled("AutoSkill") then
		return false
	end
	local delay = self.state:get("SkillDelay") or 0.35
	if os.clock() - self.lastCast < delay then
		return false
	end
	self.lastCast = os.clock()
	for _ = 1, #SKILL_KEYS do
		local key = SKILL_KEYS[self.index]
		self.index = (self.index % #SKILL_KEYS) + 1
		if not self:onCooldown(key) then
			if target then
				local origin = Services.originOf(target)
				if origin then
					self.movement:faceToward(origin)
				end
			end
			return self:cast(key)
		end
	end
	return false
end

function Abilities:haki()
	if os.clock() - self.lastHaki < 2 then
		return false
	end
	self.lastHaki = os.clock()
	return self:press(HAKI_KEY)
end

function Abilities:raceAbility()
	if self:onCooldown(RACE_KEY) then
		return false
	end
	local ok = self:press(RACE_KEY)
	if ok then
		self:startCooldown(RACE_KEY)
		self.state:record("race ability used")
	end
	return ok
end

function Abilities:shoot()
	local gun = self.combat:equipBestGun()
	if not gun then
		return false
	end
	self.remotes:fire("LeftClickRemote")
	return pcall(function()
		Services.VirtualUser:CaptureController()
		Services.VirtualUser:ClickButton1(Vector2.new(0, 0))
	end)
end

function Abilities:gunLoop()
	if not self.state:enabled("AutoAttackGun") then
		return false
	end
	local target = self.combat:nearestTarget(260)
	if not target then
		return false
	end
	local origin = Services.originOf(target)
	if origin then
		self.combat:aimAt(origin)
	end
	return self:shoot()
end

function Abilities:hakiLoop()
	if not self.state:enabled("AutoHaki") then
		return false
	end
	return self:haki()
end

function Abilities:remaining()
	local parts = {}
	for _, key in ipairs(SKILL_KEYS) do
		local left = math.max(0, math.floor((self.ready[key] or 0) - os.clock()))
		parts[#parts + 1] = string.format("%s:%ds", key.Name, left)
	end
	return table.concat(parts, " ")
end

function Abilities:reset()
	for _, key in ipairs(SKILL_KEYS) do
		self.ready[key] = 0
	end
	self.index = 1
end

return Abilities
end

__modules["actions"] = function()
local Services = __require("services")
local Data = __require("data")

local Actions = {}
Actions.__index = Actions

function Actions.new(app)
	local self = setmetatable({}, Actions)
	self.app = app
	self.boatCache = nil
	return self
end

function Actions:player()
	return Services.LocalPlayer
end

function Actions:record(message)
	if self.app and self.app.state then
		self.app.state:record(message)
	end
end

function Actions:JoinAPI()
	local url = self.app.config.identity.ApiUrl
	self:record("api " .. url)
	if setclipboard then
		pcall(setclipboard, url)
	end
	return url
end

function Actions:BuyItem(name)
	if type(name) ~= "string" then
		return false
	end
	local ok = self.app.remotes:invoke("CommF", "BuyItem", name)
	self:record("buy " .. name)
	return ok ~= nil
end

function Actions:TPTrialArea(area)
	if not area then
		return false
	end
	local position = nil
	if type(area) == "table" and area.Position then
		position = area.Position
	elseif type(area) == "string" then
		for _, sea in pairs(Data.Islands) do
			if sea[area] then
				position = sea[area].Position
				break
			end
		end
	end
	if position then
		self.app.movement:teleportTo(position)
		return true
	end
	return self.app.remotes:invoke("CommF", "teleport", tostring(area)) ~= nil
end

function Actions:CraftPrehistoricItem(item)
	local ok = self.app.remotes:craft(item or "Prehistoric")
	self:record("crafted " .. tostring(item or "Prehistoric"))
	return ok ~= nil
end

function Actions:StatusServer()
	return string.format("%s | %d players", tostring(game.JobId), #Services.Players:GetPlayers())
end

function Actions:GetAllBoats()
	if self.boatCache then
		return self.boatCache
	end
	local list = {}
	for _, name in ipairs(Data.BoatsList or {}) do
		list[#list + 1] = name
	end
	if #list == 0 then
		for _, boat in ipairs({ "Sloop", "Speed Boat", "Fishing Boat", "Pirate Ship" }) do
			list[#list + 1] = boat
		end
	end
	self.boatCache = list
	return list
end

function Actions:RemoveEffects()
	for _, child in ipairs(Services.Lighting:GetChildren()) do
		if child:IsA("BlurEffect") or child:IsA("ColorCorrectionEffect") or child:IsA("SunRaysEffect") then
			child.Enabled = false
		end
	end
	self:record("effects removed")
	return true
end

function Actions:PlayerStatus()
	return self.app.state:summary()
end

function Actions:InitTempleOfTime()
	local ok = self.app.awakenings:templeClock("Start", 1)
	self:record("temple of time initialised")
	return ok ~= nil
end

function Actions:GetStatsInfo()
	return string.format("level %d points %d", Services.level(), self.app.inventory:statPoints())
end

function Actions:GetPlayerList()
	local names = {}
	for _, player in ipairs(Services.Players:GetPlayers()) do
		if player ~= Services.LocalPlayer then
			names[#names + 1] = string.format("%s (%d)", player.Name, Services.distanceTo(Services.originOf(player.Character) or Services.position()))
		end
	end
	return table.concat(names, "\n")
end

function Actions:GetFruitStock()
	local stock = self.app.remotes:invoke("CommF", "GetFruitStock")
	if type(stock) == "table" then
		local names = {}
		for _, entry in ipairs(stock) do
			names[#names + 1] = type(entry) == "table" and tostring(entry.Name) or tostring(entry)
		end
		return table.concat(names, ", ")
	end
	return "stock unavailable"
end

function Actions:GetFruitSpawnStatus()
	local fruit = self.app.farm:nearbyFruit(2000)
	if fruit then
		return string.format("%s at %d studs", fruit.Name, Services.distanceTo(Services.originOf(fruit) or Services.position()))
	end
	return "no fruit nearby"
end

function Actions:AutoStats()
	return self.app.inventory:statsLoop()
end

function Actions:BribeLeviathan()
	local ok = self.app.remotes:invoke("CommF", "Leviathan", "Bribe")
	self:record("leviathan bribe")
	return ok ~= nil
end

function Actions:TeleportJobID(jobId)
	if type(jobId) ~= "string" or #jobId < 8 then
		return false
	end
	pcall(function()
		Services.TeleportService:TeleportToPlaceInstance(game.PlaceId, jobId, Services.LocalPlayer)
	end)
	self:record("teleport to job " .. jobId)
	return true
end

function Actions:TeleportQuantumPremium()
	local url = self.app.config.identity.Cdn .. "QuantumPremium.json"
	local ok, payload = pcall(function()
		return Services.HttpService:JSONDecode(game:HttpGet(url))
	end)
	if not ok or type(payload) ~= "table" or not payload.jobId then
		Services.notify("premium server list unavailable")
		return false
	end
	return self:TeleportJobID(payload.jobId)
end

function Actions:HopToFruit()
	local fruit = self.app.farm:nearbyFruit(2000)
	if fruit then
		self.app.movement:tweenTo(Services.originOf(fruit) or Services.position(), 320)
		return true
	end
	return self.app.movement:hopServer()
end

function Actions:StopAll()
	self.app:stop()
	return true
end

function Actions:ServerHop()
	return Services.serverHop()
end

function Actions:RejoinServer()
	pcall(function()
		Services.TeleportService:Teleport(game.PlaceId, Services.LocalPlayer)
	end)
	return true
end

function Actions:CleanMemory()
	pcall(collectgarbage)
	self:record("memory cleaned")
	return true
end

function Actions:ForceFPSBoost()
	if self.app.fx then
		self.app.fx:boost()
	end
	for _, child in ipairs(Services.Lighting:GetChildren()) do
		if child:IsA("BlurEffect") or child:IsA("DepthOfFieldEffect") or child:IsA("SunRaysEffect") then
			child.Enabled = false
		end
	end
	self:record("fps boost applied")
	return true
end

function Actions:SetWalkSpeed()
	local value = self.app.state:get("WalkSpeed") or 32
	local humanoid = Services.humanoid()
	if humanoid then
		humanoid.WalkSpeed = value
	end
	return value
end

function Actions:SetJumpPower()
	local value = self.app.state:get("JumpPower") or 50
	local humanoid = Services.humanoid()
	if humanoid then
		humanoid.JumpPower = value
		humanoid.UseJumpPower = true
	end
	return value
end

function Actions:ResetCharHead()
	local humanoid = Services.humanoid()
	if humanoid then
		pcall(function()
			humanoid.Health = 0
		end)
	end
	self:record("character reset")
	return true
end

local TOGGLE_ACTIONS = {
	ToggleAntiAFK = "AntiAFK",
	ToggleBlackScreen = "BlackScreen",
	ToggleWhiteScreen = "White_Screen",
	ToggleXray = "XrayVision",
	ToggleInfiniteZoom = "InfiniteZoom",
	ToggleDamageCounter = "DisableDamageCounter",
	ToggleNotifications = "DisableNotifications",
	ToggleHopAdmin = "HopWhenAdmin",
	ToggleWalkInWater = "WalkInWater",
	ToggleUpgradeDragonTalon = "AutoUpgradeDragonTalon",
}

function Actions:Toggle(key)
	local toggle = TOGGLE_ACTIONS[key]
	if not toggle then
		return false
	end
	local value = not self.app.state:enabled(toggle)
	self.app.state:set(toggle, value)
	return value
end

function Actions:ToggleAntiAFK()
	return self:Toggle("ToggleAntiAFK")
end

function Actions:ToggleBlackScreen()
	return self:Toggle("ToggleBlackScreen")
end

function Actions:ToggleWhiteScreen()
	return self:Toggle("ToggleWhiteScreen")
end

function Actions:ToggleXray()
	return self:Toggle("ToggleXray")
end

function Actions:ToggleInfiniteZoom()
	return self:Toggle("ToggleInfiniteZoom")
end

function Actions:ToggleDamageCounter()
	return self:Toggle("ToggleDamageCounter")
end

function Actions:ToggleNotifications()
	return self:Toggle("ToggleNotifications")
end

function Actions:ToggleHopAdmin()
	return self:Toggle("ToggleHopAdmin")
end

function Actions:ToggleWalkInWater()
	return self:Toggle("ToggleWalkInWater")
end

function Actions:ToggleUpgradeDragonTalon()
	return self:Toggle("ToggleUpgradeDragonTalon")
end

function Actions:OnCamLockToggle(value)
	self.app.state:set("CamLock", value ~= false)
	return true
end

function Actions:OnFastModeToggle(value)
	self.app.state:set("AutoFastMode", value ~= false)
	return true
end

function Actions:OnSpectateToggle(value)
	self.app.state:set("SpectatePlayer", value ~= false)
	return true
end

function Actions:OnTPPlayerToggle(value)
	self.app.state:set("TeleporttoPlayer", value ~= false)
	return true
end

function Actions:OnAutoHop30Mins(value)
	self.app.state:set("AutoHopwhen30mins", value ~= false)
	return true
end

function Actions:OnAutoLoadScript(value)
	self:record("auto load " .. tostring(value))
	return true
end

function Actions:SendDataLogNow()
	local url = self.app.state:get("DataLogWebhookUrl")
	if type(url) == "string" and #url > 8 then
		self.app.state:setWebhook(url)
	end
	self.app.state:enqueueWebhook(self.app.state:summary())
	self.app.state:flushWebhook()
	return true
end

function Actions:SendTestWebhook()
	local url = self.app.state:get("Webhook") or ""
	if #url > 8 then
		self.app.state:setWebhook(url)
	end
	self.app.state:enqueueWebhook("test webhook from Quantum Onyx")
	self.app.state:flushWebhook()
	self:record("test webhook queued")
	return true
end

function Actions:BuyCyborgRace()
	return self:BuyItem("Cyborg")
end

function Actions:BuyGhoulRace()
	return self:BuyItem("Ghoul")
end

function Actions:BuyNewBoat()
	return self.app.shop:buyBoat()
end

function Actions:BuyTrinket()
	return self:BuyItem("Trinket")
end

function Actions:BuySelectedFruit()
	local choice = self.app.state:get("SelectFruitDealerFruit")
	local list = Data.DealerFruitList or {}
	local name = type(choice) == "string" and choice or list[1]
	if not name then
		return false
	end
	return self:BuyItem(name)
end

function Actions:CraftScroll()
	local choice = self.app.state:get("SelectScrollType")
	local list = Data.ScrollList or {}
	local name = type(choice) == "string" and choice or list[1]
	if not name then
		return false
	end
	return self:CraftPrehistoricItem(name)
end

function Actions:FuseTrinket()
	self.app.remotes:invoke("CommF", "Trinket", "Fuse")
	self:record("trinket fused")
	return true
end

function Actions:FuseTrinkets()
	return self:FuseTrinket()
end

function Actions:RefineTrinket()
	self.app.remotes:invoke("CommF", "Trinket", "Refine")
	self:record("trinket refined")
	return true
end

function Actions:ChangeDracoRace()
	self.app.remotes:invoke("CommF", "ChangeRace", "Draco")
	self:record("draco race change requested")
	return true
end

function Actions:GetPlayerHunterQuest()
	self.app.remotes:invoke("CommF", "EliteHunter")
	return true
end

function Actions:JoinRaidBossServer()
	return Services.serverHop()
end

function Actions:UnlockDungeonDifficulty()
	return self.app.awakenings:raiseDifficulty()
end

function Actions:OpenAwakenings()
	return self.app.awakenings:loop()
end

function Actions:RedeemAllCodes()
	local codes = { "Sub2Flame", "Sub2Daigrock", "Sub2Fer999", "Enyu_is_Pro", "Magicbus", "THECLOWN" }
	for _, code in ipairs(codes) do
		self.app.remotes:invoke("CommF", "RedeemCode", code)
	end
	self:record("codes redeemed")
	return true
end

function Actions:OpenDevConsole()
	self.app.state:record("dev console requested")
	Services.notify("dev console: check Status tab")
	return true
end

local PLACES = {
	TPDojoTrainer = { Island = "Kingdom of Rose", Npc = "Dojo" },
	TPDragonHunter = { Island = "Haunted Castle", Npc = "Dragon Hunter" },
	TPDragonWizard = { Island = "Haunted Castle", Npc = "Dragon Wizard" },
	TPRaceDoor = { Island = "Kingdom of Rose", Npc = "Race" },
	TPDungeonBack = { Island = "Castle on the Sea", Npc = "Dungeon" },
	TPDungeonHub = { Island = "Castle on the Sea", Npc = "Dungeon" },
	TPAdvFruitDealer = { Island = "Kingdom of Rose", Npc = "Fruit" },
	OpenFishIndex = { Island = "Port Town", Npc = "Fishing" },
	OpenHakiColors = { Island = "Kingdom of Rose", Npc = "Haki" },
	OpenTitleNames = { Island = "Kingdom of Rose", Npc = "Title" },
	OpenNormalFruitShop = { Island = "Kingdom of Rose", Npc = "Fruit" },
	OpenAdvFruitShop = { Island = "Castle on the Sea", Npc = "Fruit" },
	OpenTrinketMergeGUI = { Island = "Hydra Island", Npc = "Trinket" },
	OpenTrinketRefineGUI = { Island = "Hydra Island", Npc = "Trinket" },
	OpenTrinketScrapGUI = { Island = "Hydra Island", Npc = "Trinket" },
}

for actionName, place in pairs(PLACES) do
	Actions[actionName] = function(self)
		local position = self.app.farm:islandPosition(place.Island)
		if position then
			self.app.movement:tweenTo(position, 340)
		end
		local npcs = Services.Workspace:FindFirstChild("NPCs")
		if npcs then
			for _, npc in ipairs(npcs:GetChildren()) do
				if string.find(npc.Name, place.Npc, 1, true) then
					local origin = Services.originOf(npc)
					if origin then
						self.app.movement:tweenTo(origin, 300)
					end
					for _, prompt in ipairs(npc:GetDescendants()) do
						if prompt:IsA("ProximityPrompt") then
							pcall(function()
								fireproximityprompt(prompt)
							end)
							break
						end
					end
					break
				end
			end
		end
		self:record(actionName .. " -> " .. place.Npc)
		return true
	end
end

return Actions
end

__modules["autobuy"] = function()
local Services = __require("services")

local AutoBuy = {}
AutoBuy.__index = AutoBuy

local STYLES = {
	{ Name = "Black Leg", Setting = "BuyBlackLeg", Price = 1500000, Npc = "Black Leg Dealer" },
	{ Name = "Electro", Setting = "BuyElectro", Price = 500000, Npc = "Electro Dealer" },
	{ Name = "Fishman Karate", Setting = "BuyFishmanKarate", Price = 750000, Npc = "Fishman Karate Teacher" },
	{ Name = "Superhuman", Setting = "BuySuperhuman", Price = 3000000, Npc = "Martial Arts Teacher" },
	{ Name = "Death Step", Setting = "BuyDeathStep", Price = 2500000, Npc = "Death Step Dealer" },
	{ Name = "Sharkman Karate", Setting = "BuySharkmanKarate", Price = 2500000, Npc = "Sharkman Karate Teacher" },
	{ Name = "Electric Claw", Setting = "BuyElectricClaw", Price = 3000000, Npc = "Electric Claw Dealer" },
	{ Name = "Dragon Talon", Setting = "BuyDragonTalon", Price = 5000000, Npc = "Dragon Talon Teacher" },
	{ Name = "Sanguine Art", Setting = "BuySanguineArt", Price = 5000000, Npc = "Sanguine Art Master" },
	{ Name = "Godhuman", Setting = "BuyGodhuman", Price = 5000000, Npc = "Ancient Monk" },
}

local SCROLLS = {
	{ Name = "Raid Scroll", Price = 100000, Requirement = "Microchip" },
	{ Name = "Race Scroll", Price = 250000, Requirement = "Awakening" },
}

local SWORDS = {
	{ Name = "Legendary Sword", Dealer = "Legendary Sword Dealer", Island = "Kingdom of Rose" },
	{ Name = "Shark Saw", Dealer = "Sword Dealer", Island = "Underwater City" },
	{ Name = "Rengoku", Dealer = "Sword Dealer", Island = "Kingdom of Rose" },
}

function AutoBuy.new(state, remotes, movement, inventory)
	local self = setmetatable({}, AutoBuy)
	self.state = state
	self.remotes = remotes
	self.movement = movement
	self.inventory = inventory
	self.owned = {}
	self.lastAction = 0
	self.pending = nil
	return self
end

function AutoBuy:beli()
	local data = Services.LocalPlayer and Services.LocalPlayer:FindFirstChild("Data")
	local beli = data and data:FindFirstChild("Beli")
	return beli and beli.Value or 0
end

function AutoBuy:has(name)
	local character = Services.character()
	local backpack = Services.LocalPlayer:FindFirstChild("Backpack")
	for _, container in ipairs({ character, backpack }) do
		if container then
			for _, item in ipairs(container:GetChildren()) do
				if string.find(item.Name, name, 1, true) then
					return item
				end
			end
		end
	end
	return nil
end

function AutoBuy:npcs()
	return Services.Workspace:FindFirstChild("NPCs")
end

function AutoBuy:findNpc(name)
	local npcs = self:npcs()
	if not npcs then
		return nil
	end
	for _, npc in ipairs(npcs:GetChildren()) do
		if string.find(npc.Name, name, 1, true) then
			return npc
		end
	end
	return nil
end

function AutoBuy:talkTo(npc)
	local origin = Services.originOf(npc)
	if origin and Services.distanceTo(origin) > 20 then
		self.movement:tweenTo(origin, 300)
		task.wait(0.3)
	end
	for _, descendant in ipairs(npc:GetDescendants()) do
		if descendant:IsA("ProximityPrompt") then
			pcall(function()
				fireproximityprompt(descendant)
			end)
			return true
		end
		if descendant:IsA("ClickDetector") then
			pcall(function()
				fireclickdetector(descendant)
			end)
			return true
		end
	end
	return false
end

function AutoBuy:chooseOption(keyword)
	local playerGui = Services.LocalPlayer and Services.LocalPlayer:FindFirstChild("PlayerGui")
	if not playerGui then
		return false
	end
	for _, gui in ipairs(playerGui:GetDescendants()) do
		if gui:IsA("TextButton") and gui.Visible then
			if string.find(gui.Text or gui.Name, keyword, 1, true) then
				pcall(function()
					gui:Activate()
				end)
				return true
			end
		end
	end
	return false
end

function AutoBuy:buyStyle(entry)
	if self.owned[entry.Name] then
		return false
	end
	if self:beli() < entry.Price then
		return false
	end
	local npc = self:findNpc(entry.Npc) or self:findNpc("Dealer") or self:findNpc("Teacher")
	if not npc then
		return false
	end
	self:talkTo(npc)
	task.wait(0.4)
	self:chooseOption(entry.Name)
	if self.remotes:invoke("CommF", "BuyItem", entry.Name) then
		self.owned[entry.Name] = true
		self.state:record("bought " .. entry.Name)
		return true
	end
	return false
end

function AutoBuy:buyScroll(entry)
	if self:beli() < entry.Price then
		return false
	end
	if not self:has(entry.Requirement) and entry.Requirement ~= "Microchip" then
		return false
	end
	local npc = self:findNpc("Scroll") or self:findNpc("Merchant")
	if not npc then
		return self.remotes:invoke("CommF", "BuyItem", entry.Name) ~= nil
	end
	self:talkTo(npc)
	task.wait(0.3)
	self:chooseOption(entry.Name)
	self.state:record("bought " .. entry.Name)
	return true
end

function AutoBuy:buySword(entry)
	local npc = self:findNpc(entry.Dealer)
	if not npc then
		self.remotes:invoke("CommF", "teleport", entry.Island)
		return false
	end
	self:talkTo(npc)
	task.wait(0.4)
	self:chooseOption(entry.Name)
	self.state:record("checked sword dealer for " .. entry.Name)
	return true
end

function AutoBuy:loop()
	if os.clock() - self.lastAction < 2.5 then
		return false
	end
	for _, entry in ipairs(STYLES) do
		if self.state:enabled(entry.Setting) and not self.owned[entry.Name] then
			self.lastAction = os.clock()
			return self:buyStyle(entry)
		end
	end
	if self.state:enabled("AutoCraftScrolls") then
		for _, scroll in ipairs(SCROLLS) do
			if (self.state:get("CraftScrollAmount") or 0) > 0 then
				self.lastAction = os.clock()
				return self:buyScroll(scroll)
			end
		end
	end
	if self.state:enabled("SelectLegendarySword") then
		self.lastAction = os.clock()
		return self:buySword(SWORDS[1])
	end
	if self.state:enabled("AutoBuyChip") then
		if not self:has("Microchip") and self:beli() >= 100000 then
			self.lastAction = os.clock()
			return self.remotes:invoke("CommF", "BuyItem", "Microchip") ~= nil
		end
	end
	if self.state:enabled("AutoBuyTrinkets") and self:beli() >= 250000 then
		self.lastAction = os.clock()
		return self.remotes:invoke("CommF", "BuyItem", "Trinket") ~= nil
	end
	if self.state:enabled("AutoBuyEnchancementColor") and self:beli() >= 500000 then
		self.lastAction = os.clock()
		return self.remotes:invoke("CommF", "BuyItem", "Enhancement Color") ~= nil
	end
	return false
end

function AutoBuy:ownedList()
	local names = {}
	for name, value in pairs(self.owned) do
		if value then
			names[#names + 1] = name
		end
	end
	table.sort(names)
	return table.concat(names, ", ")
end

return AutoBuy
end

__modules["awakenings"] = function()
local Services = __require("services")

local Awakenings = {}
Awakenings.__index = Awakenings

local PIECES = { "Right Arm", "Left Arm", "Right Leg", "Left Leg", "Torso" }
local AWAKENER = "Awakener"

function Awakenings.new(state, remotes, movement)
	local self = setmetatable({}, Awakenings)
	self.state = state
	self.remotes = remotes
	self.movement = movement
	self.unlocked = {}
	self.difficulty = nil
	self.lastAttempt = 0
	return self
end

function Awakenings:awakener()
	local npcs = Services.Workspace:FindFirstChild("NPCs")
	if not npcs then
		return nil
	end
	for _, child in ipairs(npcs:GetChildren()) do
		if string.find(child.Name, AWAKENER, 1, true) or string.find(child.Name, "Mysterious", 1, true) then
			return child
		end
	end
	return nil
end

function Awakenings:approach()
	local npc = self:awakener()
	if not npc then
		return false
	end
	local origin = Services.originOf(npc)
	if not origin then
		return false
	end
	if Services.distanceTo(origin) > 20 then
		self.movement:tweenTo(origin, 300)
		task.wait(0.4)
	end
	local prompt = npc:FindFirstChildWhichIsA("ProximityPrompt", true)
	if prompt then
		pcall(function()
			fireproximityprompt(prompt)
		end)
	end
	return true
end

function Awakenings:refreshUnlockables()
	local data = self.remotes:unlockables()
	if type(data) ~= "table" then
		return self.unlocked
	end
	for _, entry in ipairs(data) do
		local name = type(entry) == "table" and entry.Name or tostring(entry)
		if name then
			self.unlocked[name] = true
		end
	end
	return self.unlocked
end

function Awakenings:unlockPiece(piece)
	if self.unlocked[piece] then
		return false
	end
	if os.clock() - self.lastAttempt < 2 then
		return false
	end
	self.lastAttempt = os.clock()
	self:approach()
	local ok = self.remotes:invoke("CommF", "Awaken", piece)
	if ok then
		self.unlocked[piece] = true
		self.state:record("awakened " .. piece)
		return true
	end
	return false
end

function Awakenings:loop()
	if not self.state:enabled("OpenAwakenings") then
		return false
	end
	self:refreshUnlockables()
	for _, piece in ipairs(PIECES) do
		if not self.unlocked[piece] then
			return self:unlockPiece(piece)
		end
	end
	if not self.difficulty then
		self.difficulty = self.remotes:unlockDifficulty("Simulation", "Challenge")
		if self.difficulty then
			self.state:record("challenge difficulty unlocked")
			return true
		end
	end
	return false
end

function Awakenings:raiseDifficulty()
	local ok = self.remotes:invoke("CommF", "UnlockNext")
	if ok then
		self.state:record("difficulty raised")
	end
	return ok ~= nil
end

function Awakenings:progress()
	local total = 0
	for _, piece in ipairs(PIECES) do
		if self.unlocked[piece] then
			total = total + 1
		end
	end
	return string.format("%d/%d pieces", total, #PIECES)
end

function Awakenings:templeClock(action, value)
	return self.remotes:templeClock(action, value)
end

return Awakenings
end

__modules["bosses"] = function()
local Services = __require("services")
local Data = __require("data")

local Bosses = {}
Bosses.__index = Bosses

local SPAWNS = {}

for seaName, list in pairs(Data.BossList) do
	for _, row in ipairs(list) do
		SPAWNS[#SPAWNS + 1] = {
			Level = row[1],
			Name = row[2],
			Quest = row[3],
			Part = row[4],
			Position = row[5] and row[5].Position or nil,
			Timer = 300,
			Priority = math.clamp(math.floor(row[1] / 150) + 1, 1, 7),
			Sea = seaName,
		}
	end
end

table.sort(SPAWNS, function(a, b)
	return a.Level < b.Level
end)

function Bosses.new(state, remotes, movement, combat)
	local self = setmetatable({}, Bosses)
	self.state = state
	self.remotes = remotes
	self.movement = movement
	self.combat = combat
	self.seen = {}
	self.killed = {}
	self.lastSweep = 0
	return self
end

function Bosses:hopNames()
	local names = {}
	for _, name in ipairs(Data.BossHopNames or {}) do
		names[#names + 1] = name
	end
	if #names == 0 then
		for name in pairs(Data.BossMap or {}) do
			names[#names + 1] = name
		end
	end
	return names
end

function Bosses:knownNames()
	local names = {}
	for _, name in ipairs(Data.BossNames or {}) do
		names[#names + 1] = name
	end
	return names
end

function Bosses:present(name)
	for _, mob in ipairs(Services.enemies()) do
		if string.find(mob.Name, name, 1, true) then
			return mob
		end
	end
	local npcs = Services.Workspace:FindFirstChild("NPCs")
	if npcs then
		for _, npc in ipairs(npcs:GetChildren()) do
			if string.find(npc.Name, name, 1, true) and Services.isAlive(npc) then
				return npc
			end
		end
	end
	return nil
end

function Bosses:available()
	local list = {}
	for _, spawn in ipairs(SPAWNS) do
		local boss = self:present(spawn.Name)
		if boss then
			list[#list + 1] = { spawn = spawn, boss = boss }
		end
	end
	table.sort(list, function(a, b)
		return a.spawn.Priority > b.spawn.Priority
	end)
	return list
end

function Bosses:hunt(entry)
	local origin = Services.originOf(entry.boss)
	if not origin then
		return false
	end
	if Services.distanceTo(origin) > 400 then
		if entry.spawn.Quest then
			self.remotes:startQuest(entry.spawn.Quest, entry.spawn.Part)
		end
		return true
	end
	self.combat:fight(entry.boss, 120)
	if not Services.isAlive(entry.boss) then
		self.killed[entry.spawn.Name] = os.clock()
		self.state:increment("bosses")
		self.state:record("killed " .. entry.spawn.Name)
	end
	return true
end

function Bosses:loop()
	if os.clock() - self.lastSweep < 1.2 then
		return false
	end
	self.lastSweep = os.clock()
	if not (self.state:enabled("AutoFarmBoss") or self.state:enabled("AutoKillAllBosses")) then
		return false
	end
	local list = self:available()
	for _, entry in ipairs(list) do
		local killedAt = self.killed[entry.spawn.Name]
		if not killedAt or os.clock() - killedAt > entry.spawn.Timer then
			return self:hunt(entry)
		end
	end
	return false
end

function Bosses:timers()
	local parts = {}
	for _, spawn in ipairs(SPAWNS) do
		local killedAt = self.killed[spawn.Name]
		local left = killedAt and math.max(0, math.floor(spawn.Timer - (os.clock() - killedAt))) or spawn.Timer
		parts[#parts + 1] = string.format("%s:%ds", spawn.Name, left)
		if #parts >= 8 then
			break
		end
	end
	return table.concat(parts, " ")
end

function Bosses:priorityList()
	local names = {}
	for index = #SPAWNS, 1, -1 do
		local spawn = SPAWNS[index]
		if spawn.Priority >= 5 then
			names[#names + 1] = spawn.Name
			if #names >= 10 then
				break
			end
		end
	end
	return table.concat(names, ", ")
end

function Bosses:forLevel()
	local level = Services.level()
	local list = {}
	for _, spawn in ipairs(SPAWNS) do
		if spawn.Level >= level - 50 and spawn.Level <= level + 100 then
			list[#list + 1] = spawn.Name
		end
	end
	return table.concat(list, ", ")
end

function Bosses:count()
	return #SPAWNS
end

return Bosses
end

__modules["combat"] = function()
local Services = __require("services")

local Combat = {}
Combat.__index = Combat

local MELEE = {
	"Superhuman", "Godhuman", "Sanguine Art", "Dragon Talon", "Electric Claw",
	"Sharkman Karate", "Death Step", "Fishman Karate", "Black Leg", "Electro",
}

local SWORDS = { "Cursed Dual Katana", "Dark Blade", "True Triple Katana", "Legendary Sword", "Saber" }

function Combat.new(state, remotes, movement)
	local self = setmetatable({}, Combat)
	self.state = state
	self.remotes = remotes
	self.movement = movement
	self.lastAttack = 0
	self.lastSkill = 0
	self.skillIndex = 1
	self.target = nil
	return self
end

function Combat:backpack()
	return Services.LocalPlayer and Services.LocalPlayer:FindFirstChild("Backpack")
end

function Combat:findTool(name)
	local character = Services.character()
	local container = character and character:FindFirstChildOfClass("Tool")
	if container and container.Name == name then
		return container
	end
	local backpack = self:backpack()
	if backpack then
		local tool = backpack:FindFirstChild(name)
		if tool then
			return tool
		end
	end
	if character then
		local tool = character:FindFirstChild(name)
		if tool and tool:IsA("Tool") then
			return tool
		end
	end
	return nil
end

function Combat:equip(name)
	local tool = self:findTool(name)
	if not tool then
		return nil
	end
	local humanoid = Services.humanoid()
	if humanoid then
		pcall(function()
			humanoid:EquipTool(tool)
		end)
	end
	return tool
end

function Combat:equipBestMelee()
	for _, name in ipairs(MELEE) do
		local tool = self:equip(name)
		if tool then
			return tool
		end
	end
	return nil
end

function Combat:equipBestSword()
	for _, name in ipairs(SWORDS) do
		local tool = self:equip(name)
		if tool then
			return tool
		end
	end
	return nil
end

function Combat:equipBestGun()
	local gunNames = { "Tyrant", "Serpent Bow", "Dragonstorm", "Kabucha", "Cannon" }
	if self.state:enabled("SelectGunTyrant") then
		table.insert(gunNames, 1, "Tyrant")
	end
	for _, name in ipairs(gunNames) do
		local tool = self:equip(name)
		if tool then
			return tool
		end
	end
	return nil
end

function Combat:equippedTool()
	local character = Services.character()
	return character and character:FindFirstChildOfClass("Tool")
end

function Combat:activate(tool, key)
	if not tool then
		return false
	end
	local virtualUser = Services.VirtualUser
	if self.state:enabled("FastAttack") then
		local remote = self.remotes:resolve("RegisterAttack")
		if remote then
			self.remotes:fire("RegisterAttack", tool.Name)
		end
	end
	return pcall(function()
		virtualUser:CaptureController()
		virtualUser:ClickButton1(Vector2.new(0, 0))
		key = key or Enum.KeyCode.E
		virtualUser:Button1Down(Vector2.new(0, 0))
		virtualUser:Button1Up(Vector2.new(0, 0))
	end)
end

function Combat:attackOnce(target)
	local delay = self.state:get("FastAttackDelay") or 0.12
	local now = os.clock()
	if now - self.lastAttack < delay then
		return false
	end
	self.lastAttack = now
	local tool = self:equippedTool() or self:equipBestMelee()
	self:activate(tool, Enum.KeyCode.E)
	self.remotes:registerAttack()
	self.state:increment("attacks")
	if target then
		self.target = target
		local origin = Services.originOf(target)
		if origin then
			self.movement:faceToward(origin)
			if Services.distanceTo(origin) > 40 then
				self.movement:dashTo(origin)
			end
		end
	end
	return true
end

function Combat:useSkill()
	local delay = self.state:get("SkillDelay") or 0.35
	local now = os.clock()
	if now - self.lastSkill < delay then
		return false
	end
	self.lastSkill = now
	local keycodes = { Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V }
	local key = keycodes[self.skillIndex]
	self.skillIndex = (self.skillIndex % #keycodes) + 1
	local virtualUser = Services.VirtualUser
	return pcall(function()
		virtualUser:CaptureController()
		game:GetService("VirtualInputManager"):SendKeyEvent(true, key, false, game)
		task.wait(0.05)
		game:GetService("VirtualInputManager"):SendKeyEvent(false, key, false, game)
	end)
end

function Combat:aimAt(position)
	local camera = Services.Workspace.CurrentCamera
	if camera and position then
		camera.CFrame = CFrame.new(camera.CFrame.Position, position)
	end
end

function Combat:nearestTarget(maxDistance)
	local best, bestDistance = nil, maxDistance or 200
	for _, mob in ipairs(Services.enemies()) do
		local origin = Services.originOf(mob)
		if origin then
			local distance = Services.distanceTo(origin)
			if distance < bestDistance then
				best, bestDistance = mob, distance
			end
		end
	end
	return best, bestDistance
end

function Combat:fight(target, maxDistance)
	if not target or not Services.isAlive(target) then
		return false
	end
	local origin = Services.originOf(target)
	if not origin then
		return false
	end
	self.target = target
	self:aimAt(origin)
	if Services.distanceTo(origin) > (maxDistance or 40) then
		self.movement:dashTo(origin)
	end
	self:attackOnce(target)
	if self.state:enabled("AutoSkill") then
		self:useSkill()
	end
	return true
end

function Combat:bringMobs(radius)
	local root = Services.rootPart()
	if not root then
		return 0
	end
	local limit = self.state:get("BringMobsDistance") or 30
	local pulled = 0
	for _, mob in ipairs(Services.enemies()) do
		local origin = Services.originOf(mob)
		if origin and Services.distanceTo(origin) > limit then
			local direction = (root.Position - origin).Unit
			local mobRoot = Services.rootOf(mob)
			if mobRoot then
				pcall(function()
					mobRoot.CFrame = CFrame.new(origin + direction * math.max(limit - 2, 2))
				end)
				pulled = pulled + 1
			end
		end
	end
	return pulled
end

function Combat:bossPresent(names)
	for _, mob in ipairs(Services.enemies()) do
		for _, name in ipairs(names) do
			if string.find(mob.Name, name, 1, true) then
				return mob
			end
		end
	end
	return nil
end

return Combat
end

__modules["config"] = function()
local Config = {}

Config.identity = {
	Name = "Quantum Onyx",
	Version = "3.0.0",
	ApiUrl = "https://api.quantumonyx.cc",
	Cdn = "https://raw.githubusercontent.com/flazhy/QuantumOnyx/main/",
	DataModule = "Util/BloxFruitModule/Preload/Data.lua",
	VisualsModule = "Util/BloxFruitModule/Preload/Visuals.lua",
	SettingsFile = "QuantumOnyx.json",
}

Config.defaults = {
	AutoFarmLevel = false,
	AutoFarmBoss = false,
	AutoKillAllBosses = false,
	AutoChest = false,
	AutoHopChest = false,
	AutoFarmPirateRaid = false,
	AutoFactoryRaid = false,
	AutoSeaBeast = false,
	AutoSoulReaper = false,
	AutoBartiloQuest = false,
	AutoQuestBlaze = false,
	AutoCompleteSecretQuests = false,
	AutoTaskEliteHunter = false,
	AutoTrickOrTreat = false,
	AutoCollectPumpkin = false,
	AutoCraftScrolls = false,
	AutoRollFruit = false,
	AutoStoreFruit = false,
	AutoUnstoreBelowFruit = false,
	AutoBuyMelee = false,
	AutoBuyChip = false,
	AutoBuyEnchancementColor = false,
	AutoBuyNewBoatWhendies = false,
	AutoBuyTrinkets = false,
	AutoMasterySwords = false,
	AutoStats = false,
	AutoSetSpawnPoint = false,
	AutoBoatSail = false,
	AutoFindKitsuneIsland = false,
	AutoFindMirageIsland = false,
	AutoTeleportKitsune = false,
	AutoTeleportMirage = false,
	AutoGetAnglerQuest = false,
	AutoSellFish = false,
	AutoAttack = false,
	AutoAttackGun = false,
	AutoHaki = false,
	AutoSkill = false,
	FastAttack = false,
	BringMobs = false,
	BoatProtect = false,
	OpenAwakenings = false,
	ESPPlayer = false,
	ESPIsland = false,
	ESPMyBoat = false,
	ChestESP = false,
	ESPChest = false,
	FruitESP = false,
	ESP_Berries = false,
	ESP_Pumpkins = false,
	ESP_RealFruits = false,
	ESP_CursedSnowman = false,
	ESP_HalloweenBossesPortal = false,
	HopIfNoBerries = false,
	HopIfNoFruit = false,
	HopWhenAdmin = false,
	LogToWebhook = false,
	FastAttackDelay = 0.12,
	SkillDelay = 0.35,
	HopDelay = 6,
	ChestTargetTime = 12,
	ChestNearTime = 3,
	ChestHopCount = 8,
	BringMobsDistance = 30,
	CraftScrollAmount = 1,
	PointsSlider = 100,
	StatTarget = "Melee",
	FruitCheck = "All",
	ChestFilterType = "All",
	ChestType = "All",
	Chest = "All",
	BoatSelected = 1,
	Sea1 = true,
	Sea2 = false,
	Sea3 = false,
	SelectGunTyrant = false,
	SelectLegendarySword = false,
	BuyBlackLeg = false,
	BuyDeathStep = false,
	BuyDragonTalon = false,
	BuyElectricClaw = false,
	BuyElectro = false,
	BuyFishmanKarate = false,
	BuyGodhuman = false,
	BuySanguineArt = false,
	BuySharkmanKarate = false,
	BuySuperhuman = false,
}

Config.uiGenerated = {
	AcceptQuests = false,
	AntiAFK = false,
	AutoActivateObservationHaki = false,
	AutoActiveRaceV4 = false,
	AutoActiveRacenear = false,
	AutoAfkJoinBossRaid = false,
	AutoAfkJoinCastleRaid = false,
	AutoAfkJoinEliteHunter = false,
	AutoAfkJoinFactoryRaid = false,
	AutoAgility = false,
	AutoAwaken = false,
	AutoBerrySafe = false,
	AutoBlueMoonFarm = false,
	AutoBuyFruitDealer = false,
	AutoCDKQuest = false,
	AutoCardsDungeon = false,
	AutoChooseGear = false,
	AutoCleanMemory = false,
	AutoCollectBones = false,
	AutoCollectEgg = false,
	AutoCollectFireFlowers = false,
	AutoCompleteDracoTrial = false,
	AutoCraftBait = false,
	AutoCursedCaptain = false,
	AutoDarkbeard = false,
	AutoDeathStep = false,
	AutoDoughKing = false,
	AutoDragonTalon = false,
	AutoDungeonFull = false,
	AutoDungeonShrine = false,
	AutoElectricClaw = false,
	AutoFarm = false,
	AutoFarmBones = false,
	AutoFarmObservation = false,
	AutoFarmPrince = false,
	AutoFarmSeaEvents = false,
	AutoFastMode = false,
	AutoFindLeviatan = false,
	AutoFindPrehistoricIsland = false,
	AutoFinishTrial = false,
	AutoFullyPullLever = false,
	AutoFuseTrinkets = false,
	AutoGetChest = false,
	AutoGetCyborgRace = false,
	AutoGetDBV2 = false,
	AutoGetGhoulRace = false,
	AutoGetSkullGuitar = false,
	AutoGreybeard = false,
	AutoHopwhen30mins = false,
	AutoIgnoreSeaEventsLeviathan = false,
	AutoKenV2 = false,
	AutoKillLeviathan = false,
	AutoKillPlayerinTrial = false,
	AutoLawRaid = false,
	AutoLoadScriptonLoad = false,
	AutoLookMoon = false,
	AutoMaterial = false,
	AutoOpenColorsTask = false,
	AutoPray = false,
	AutoPurpleBelt = false,
	AutoRaidFull = false,
	AutoRefineTrinkets = false,
	AutoRengoku = false,
	AutoRipIndra = false,
	AutoSail = false,
	AutoSailbacktoTiki = false,
	AutoScrapTrinkets = false,
	AutoSecondSea = false,
	AutoSharkAnchor = false,
	AutoSharkmanKarate = false,
	AutoSkills = false,
	AutoSlap = false,
	AutoStartRaceV2 = false,
	AutoStartRaceV3 = false,
	AutoTTK = false,
	AutoTeleportPrehistoric = false,
	AutoThirdSea = false,
	AutoTrainGear = false,
	AutoTrialDracoTP = false,
	AutoTryLuck = false,
	AutoTushita = false,
	AutoTyrantOfTheSkies = false,
	AutoUnlockDifficulties = false,
	AutoUnlockSaber = false,
	AutoUpgradeDragonTalon = false,
	AutoUseRodSkill = false,
	AutoVolcanicEvent = false,
	AutoWebhook = false,
	AutoWhiteBelt = false,
	AutoYama = false,
	Auto_Fishing = false,
	Auto_Random_Surprise = false,
	Autostopraid = false,
	BlackScreen = false,
	BloxFruitDelay = 0,
	BloxFruitKeys = "Z",
	BoatPosY = 0,
	BringMonster = false,
	BringMonsterRadius = 150,
	BuyAbility = "Geppo",
	BuyAccessories = "",
	BuyGear = false,
	BuyLegendSword = false,
	BuyTTK = false,
	BypassGetQuest = false,
	BypassTP = false,
	CamLock = false,
	CardsSelection = "",
	CollectAzure = false,
	CompleteCitizenQuest = false,
	DataLogInterval = 1,
	DataLogWebhookUrl = "",
	Defense = false,
	DemonFruit = false,
	DisableDamageCounter = false,
	DisableNotifications = false,
	DodgeTerror = false,
	DodgefSeabeast = false,
	DragonstormMode = "Spread Damage",
	DummyTraining = false,
	EnableAimbot = false,
	FarmMode = "Quest",
	FastSettings = "Fast Attack",
	ForceAnchoredY = false,
	FragsCap = 1000,
	GetBossQuest = false,
	GetRainbowHaki = false,
	Gun = false,
	GunDelay = 0,
	GunKeys = "Z",
	GunSelect = "Slingshot",
	HealthMob = 15,
	HoldTime_C = 0,
	HoldTime_F = 0,
	HoldTime_V = 0,
	HoldTime_X = 0,
	HoldTime_Z = 0,
	IgnoreCakePrince = false,
	IgnoreDoughChaliceFarm = false,
	IgnoreMaterialFarmGuitar = false,
	InfiniteZoom = false,
	InstantKillLateIslands = false,
	JobID = "",
	JumpPower = 50,
	ManualBoatSpeed = 20,
	ManualIncreaseBoatSpeed = false,
	MasteryFarm = false,
	Melee = false,
	MeleeDelay = 0,
	MeleeKeys = "Z",
	NoFog = false,
	NpcTween = "",
	PosMethod = "Above",
	PosY = 0,
	ProtectBoat = false,
	QuantumAttack = false,
	QuantumPremium = "",
	QuestDebounce = false,
	QuestFarmMode = "Double Quest",
	Random_Auto = false,
	RemoveAnimationFast = false,
	RemoveObservationEffect = false,
	ResetPlayerdestroyboat = false,
	SailTargetBoat = "My Boat",
	ScrollCraftAmount = 1,
	SeaEventTargets = "",
	SeaLevelSelected = "",
	SelectBoss = "",
	SelectBosstoHop = "",
	SelectFruitDealerFruit = "Buddha-Buddha",
	SelectGunBlaze = "",
	SelectMaterial = "",
	SelectMelee = "",
	SelectPlayer = "",
	SelectRaid = "",
	SelectScrollType = "Common Scroll",
	SelectSkills = "Blox Fruit",
	SelectSwordMastery = 100,
	SelectWeapon = "Melee",
	SelectedBait = "",
	SelectedRod = "",
	SendWebhookDataLog = false,
	SendWebhookFarmsAll = false,
	SendWebhookInventory = false,
	SendWebhookKitsune = false,
	SendWebhookLevelUp = false,
	SendWebhookMirage = false,
	SendWebhookPrehistoric = false,
	SendWebhookRolledFruit = false,
	SendWebhookStoreFruit = false,
	SetAzureEmber = 1,
	ShootAmount = 1,
	ShootGunBlaze = false,
	ShootGunTyrant = false,
	ShootGunVolcano = false,
	SpectatePlayer = false,
	SpeedBoat = 10,
	StartObsHop = false,
	StopChest = false,
	StopHopChestIfChalice = false,
	StopHopEliteIfChalice = false,
	Sword = false,
	SwordDelay = 0,
	SwordKeys = "Z",
	TPtoNPC = false,
	TeamSelectLoad = "",
	TeleportIslandSelect = "walang kayo sorry",
	TeleportToIsland = false,
	TeleporttoPlayer = false,
	TradeAzureEmber = false,
	TrainMethod = "Bones",
	TweenMGear = false,
	TweenSpeed = 10,
	Tweenfruit = false,
	UseDragonSforSeabeasts = false,
	WalkSpeed = 50,
	Water = false,
	Webhook = "",
	WebhookPingId = "",
	WebhookPingOnEvents = false,
	WebhookPingOnMythical = false,
	White_Screen = false,
	XrayVision = false,
	attackmobs = false,
	attackplayers = false,
	checknearestdist = 1000,
}

for key, value in pairs(Config.uiGenerated) do
	if Config.defaults[key] == nil then
		Config.defaults[key] = value
	end
end

Config.statOrder = { "Melee", "Defense", "Sword", "Gun", "Demon Fruit" }

Config.chestBlacklist = {}

Config.islands = {
	Sea1 = { "Starter Island", "Marine Ford", "Pirate Village", "Desert", "Snow Island", "Frozen Village", "Sky Island", "Prison", "Colosseum" },
	Sea2 = { "Kingdom of Rose", "Green Zone", "Graveyard", "Snow Mountain", "Hot and Cold", "Cursed Ship", "Ice Castle", "Forgotten Island", "Underwater City" },
	Sea3 = { "Port Town", "Hydra Island", "Great Tree", "Haunted Castle", "Sea of Treats", "Castle on the Sea", "Tiki Outpost", "Floating Turtle" },
}

Config.bosses = {
	"Cyborg", "Saber Expert", "The Gorilla King", "Bobby", "The Saw", "Yeti", "Mob Leader",
	"Vice Admiral", "Warden", "Chief Warden", "Swan", "Magma Admiral", "Fishman Lord",
	"Wysper", "Thunder God", "Cyborg Trainer", "Diamond", "Jeremy", "Fajita", "Don Swan",
	"Smoke Admiral", "Cursed Captain", "Darkbeard", "Order", "Awakened Ice Admiral",
	"Tide Keeper", "Kaido", "Kitsune", "Longma", "Soul Reaper", "Rip Indra", "Stone",
}

Config.secretQuests = {
	{ Name = "Trial of the Forgotten", Island = "Forgotten Island", Npc = "Ancient One" },
	{ Name = "Whispers of the Deep", Island = "Underwater City", Npc = "Drowned Scholar" },
	{ Name = "Ashes of the Castle", Island = "Haunted Castle", Npc = "Cursed Knight" },
	{ Name = "Frostbound Oath", Island = "Ice Castle", Npc = "Frost Sentinel" },
	{ Name = "Ember Vow", Island = "Castle on the Sea", Npc = "Ember Priest" },
	{ Name = "Silent Tide", Island = "Tiki Outpost", Npc = "Tide Herald" },
}

return Config
end

__modules["cursedship"] = function()
local Services = __require("services")

local CursedShip = {}
CursedShip.__index = CursedShip

local HAUNTS = {
	{ Name = "Cursed Ship", Island = "Cursed Ship", Chests = 6 },
	{ Name = "Ice Castle", Island = "Ice Castle", Chests = 5 },
	{ Name = "Graveyard", Island = "Graveyard", Chests = 4 },
	{ Name = "Haunted Castle", Island = "Haunted Castle", Chests = 7 },
	{ Name = "Forgotten Island", Island = "Forgotten Island", Chests = 3 },
}

local DOOR_NAMES = { "SkippedDoor", "SkipDoor", "Door", "Portal" }

function CursedShip.new(state, remotes, movement, combat)
	local self = setmetatable({}, CursedShip)
	self.state = state
	self.remotes = remotes
	self.movement = movement
	self.combat = combat
	self.visited = {}
	self.index = 1
	self.lastDoor = 0
	return self
end

function CursedShip:doors()
	local found = {}
	for _, object in ipairs(Services.Workspace:GetDescendants()) do
		for _, name in ipairs(DOOR_NAMES) do
			if string.find(object.Name, name, 1, true) and (object:IsA("BasePart") or object:IsA("Model")) then
				found[#found + 1] = object
				break
			end
		end
	end
	return found
end

function CursedShip:openDoor(door)
	if os.clock() - self.lastDoor < 0.8 then
		return false
	end
	self.lastDoor = os.clock()
	local origin = Services.originOf(door) or (door:IsA("BasePart") and door.Position)
	if not origin then
		return false
	end
	if Services.distanceTo(origin) > 20 then
		self.movement:tweenTo(origin, 300)
	end
	for _, descendant in ipairs(door:GetDescendants()) do
		if descendant:IsA("ProximityPrompt") then
			pcall(function()
				fireproximityprompt(descendant)
			end)
			return true
		end
	end
	local part = door:IsA("BasePart") and door or door.PrimaryPart
	if part then
		pcall(function()
			part.CanCollide = false
		end)
	end
	self.state:record("opened " .. door.Name)
	return true
end

function CursedShip:doorLoop()
	if not self.state:enabled("AutoFarmLevel") then
		return false
	end
	local doors = self:doors()
	local root = Services.rootPart()
	if not root then
		return false
	end
	local nearest, bestDistance = nil, 160
	for _, door in ipairs(doors) do
		local origin = Services.originOf(door) or (door:IsA("BasePart") and door.Position)
		if origin then
			local distance = Services.distanceTo(origin)
			if distance < bestDistance then
				nearest, bestDistance = door, distance
			end
		end
	end
	if nearest then
		return self:openDoor(nearest)
	end
	return false
end

function CursedShip:haunt()
	local haunt = HAUNTS[self.index]
	if not haunt then
		self.index = 1
		return nil
	end
	return haunt
end

function CursedShip:sweep(haunt)
	local chestFolder = Services.Workspace:FindFirstChild("Chests")
	if not chestFolder then
		return false
	end
	local best, bestDistance = nil, math.huge
	for _, chest in ipairs(chestFolder:GetChildren()) do
		local origin = Services.originOf(chest)
		if origin then
			local distance = Services.distanceTo(origin)
			if distance < bestDistance then
				best, bestDistance = chest, distance
			end
		end
	end
	if best then
		self.movement:tweenTo(Services.originOf(best), 320)
		task.wait(0.3)
		return true
	end
	return false
end

function CursedShip:loop()
	if not (self.state:enabled("AutoChest") or self.state:enabled("AutoFarmLevel")) then
		return false
	end
	if self:doorLoop() then
		return true
	end
	local haunt = self:haunt()
	if not haunt then
		return false
	end
	if not self.visited[haunt.Name] then
		self.visited[haunt.Name] = true
		self.remotes:invoke("CommF", "teleport", haunt.Island)
		self.state:record("sweeping " .. haunt.Name)
		self.index = self.index + 1
		return true
	end
	if self:sweep(haunt) then
		return true
	end
	self.index = self.index + 1
	return false
end

function CursedShip:collectMaterials()
	local names = { "Bones", "Ectoplasm", "Archaeologist's Tablet" }
	local collected = {}
	for _, name in ipairs(names) do
		local remaining = self.remotes:invoke("CommF", "GetUnlockables", name)
		collected[name] = remaining ~= nil
	end
	return collected
end

function CursedShip:status()
	local parts = {}
	for _, haunt in ipairs(HAUNTS) do
		parts[#parts + 1] = string.format("%s:%s", haunt.Name, self.visited[haunt.Name] and "done" or "open")
	end
	return table.concat(parts, " ")
end

return CursedShip
end

__modules["data"] = function()
return {
	QUESTS = {
		Sea_1 = {
			{1, 9, "Team-dependent", "Team-dependent", 1},
			{10, 14, "Monkey", "JungleQuest", 1},
			{15, 29, "Gorilla", "JungleQuest", 2, "The Gorilla King", 20},
			{30, 39, "Pirate", "BuggyQuest1", 1},
			{40, 59, "Brute", "BuggyQuest1", 2, "Chef", 55},
			{60, 74, "Desert Bandit", "DesertQuest", 1},
			{75, 89, "Desert Officer", "DesertQuest", 2},
			{90, 99, "Snow Bandit", "SnowQuest", 1},
			{100, 119, "Snowman", "SnowQuest", 2, "Yeti", 105},
			{120, 149, "Chief Petty Officer", "MarineQuest2", 1, "Vice Admiral", 130},
			{150, 174, "Sky Bandit", "SkyQuest", 1},
			{175, 189, "Dark Master", "SkyQuest", 2},
			{190, 209, "Prisoner", "PrisonerQuest", 1},
			{210, 224, "Dangerous Prisoner", "PrisonerQuest", 2},
			{225, 249, "Ruthless Prisoner", "ImpelQuest", 1, "Warden", 230},
			{250, 274, "Toga Warrior", "ColosseumQuest", 1},
			{275, 299, "Gladiator", "ColosseumQuest", 2},
			{300, 324, "Military Soldier", "MagmaQuest", 1},
			{325, 374, "Military Spy", "MagmaQuest", 2, "Magma Admiral", 350},
			{375, 399, "Fishman Warrior", "FishmanQuest", 1},
			{400, 449, "Fishman Commando", "FishmanQuest", 2, "Fishman Lord", 425},
			{450, 474, "God's Guard", "SkyExp1Quest", 1},
			{475, 524, "Shanda", "SkyExp1Quest", 2, "Wysper", 500},
			{525, 549, "Royal Squad", "SkyExp2Quest", 1},
			{550, 624, "Royal Soldier", "SkyExp2Quest", 2, "Thunder God", 575},
			{625, 649, "Galley Pirate", "FountainQuest", 1},
			{650, 9999, "Galley Captain", "FountainQuest", 2, "Cyborg", 675},
		},
		Sea_2 = {
			{700, 724, "Raider", "Area1Quest", 1},
			{725, 774, "Mercenary", "Area1Quest", 2, "Diamond", 750},
			{775, 799, "Swan Pirate", "Area2Quest", 1},
			{800, 874, "Factory Staff", "Area2Quest", 2, "Jeremy", 850},
			{875, 899, "Marine Lieutenant", "MarineQuest3", 1},
			{900, 949, "Marine Captain", "MarineQuest3", 2, "Orbitus", 925},
			{950, 974, "Zombie", "ZombieQuest", 1},
			{975, 999, "Vampire", "ZombieQuest", 2},
			{1000, 1049, "Snow Trooper", "SnowMountainQuest", 1},
			{1050, 1099, "Winter Warrior", "SnowMountainQuest", 2},
			{1100, 1124, "Lab Subordinate", "IceSideQuest", 1},
			{1125, 1174, "Horned Warrior", "IceSideQuest", 2, "Smoke Admiral", 1150},
			{1175, 1199, "Magma Ninja", "FireSideQuest", 1},
			{1200, 1249, "Lava Pirate", "FireSideQuest", 2},
			{1250, 1274, "Ship Deckhand", "ShipQuest1", 1},
			{1275, 1299, "Ship Engineer", "ShipQuest1", 2},
			{1300, 1324, "Ship Steward", "ShipQuest2", 1},
			{1325, 1349, "Ship Officer", "ShipQuest2", 2},
			{1350, 1374, "Arctic Warrior", "FrostQuest", 1},
			{1375, 1424, "Snow Lurker", "FrostQuest", 2, "Awakened Ice Admiral", 1400},
			{1425, 1449, "Sea Soldier", "ForgottenQuest", 1},
			{1450, 9999, "Water Fighter", "ForgottenQuest", 2, "Tide Keeper", 1475},
		},
		Sea_3 = {
			{1500, 1524, "Pirate Millionaire", "PiratePortQuest", 1},
			{1525, 1574, "Pistol Billionaire", "PiratePortQuest", 2, "Stone", 1550},
			{1575, 1599, "Dragon Crew Warrior", "DragonCrewQuest", 1},
			{1600, 1624, "Dragon Crew Archer", "DragonCrewQuest", 2},
			{1625, 1649, "Hydra Enforcer", "VenomCrewQuest", 1},
			{1650, 1699, "Venomous Assailant", "VenomCrewQuest", 2, "Hydra Leader", 1675},
			{1700, 1724, "Marine Commodore", "MarineTreeIsland", 1},
			{1725, 1774, "Marine Rear Admiral", "MarineTreeIsland", 2, "Kilo Admiral", 1750},
			{1775, 1799, "Fishman Raider", "DeepForestIsland3", 1},
			{1800, 1824, "Fishman Captain", "DeepForestIsland3", 2},
			{1825, 1849, "Forest Pirate", "DeepForestIsland", 1},
			{1850, 1899, "Mythological Pirate", "DeepForestIsland", 2, "Captain Elephant", 1875},
			{1900, 1924, "Jungle Pirate", "DeepForestIsland2", 1},
			{1925, 1974, "Musketeer Pirate", "DeepForestIsland2", 2, "Beautiful Pirate", 1950},
			{1975, 1999, "Reborn Skeleton", "HauntedQuest1", 1},
			{2000, 2024, "Living Zombie", "HauntedQuest1", 2},
			{2025, 2049, "Demonic Soul", "HauntedQuest2", 1},
			{2050, 2074, "Posessed Mummy", "HauntedQuest2", 2},
			{2075, 2099, "Peanut Scout", "NutsIslandQuest", 1},
			{2100, 2124, "Peanut President", "NutsIslandQuest", 2},
			{2125, 2149, "Ice Cream Chef", "IceCreamIslandQuest", 1},
			{2150, 2199, "Ice Cream Commander", "IceCreamIslandQuest", 2, "Cake Queen", 2175},
			{2200, 2224, "Cookie Crafter", "CakeQuest1", 1},
			{2225, 2249, "Cake Guard", "CakeQuest1", 2},
			{2250, 2274, "Baking Staff", "CakeQuest2", 1},
			{2275, 2299, "Head Baker", "CakeQuest2", 2},
			{2300, 2324, "Cocoa Warrior", "ChocQuest1", 1},
			{2325, 2349, "Chocolate Bar Battler", "ChocQuest1", 2},
			{2350, 2374, "Sweet Thief", "ChocQuest2", 1},
			{2375, 2399, "Candy Rebel", "ChocQuest2", 2},
			{2400, 2424, "Candy Pirate", "CandyQuest1", 1},
			{2425, 2449, "Snow Demon", "CandyQuest1", 2},
			{2450, 2474, "Isle Outlaw", "TikiQuest1", 1},
			{2475, 2499, "Island Boy", "TikiQuest1", 2},
			{2500, 2524, "Sun-kissed Warrior", "TikiQuest2", 1},
			{2525, 2549, "Isle Champion", "TikiQuest2", 2},
			{2550, 2574, "Serpent Hunter", "TikiQuest3", 1},
			{2575, 2599, "Skull Slayer", "TikiQuest3", 2},
			{2600, 2624, "Reef Bandit", "SubmergedQuest1", 1},
			{2625, 2649, "Coral Pirate", "SubmergedQuest1", 2},
			{2650, 2674, "Sea Chanter", "SubmergedQuest2", 1},
			{2675, 2699, "Ocean Prophet", "SubmergedQuest2", 2},
			{2700, 2724, "High Disciple", "SubmergedQuest3", 1},
			{2725, 9999, "Grand Devotee", "SubmergedQuest3", 2},
		}
	},
	BossList = {
		Sea_1 = {
			{20, "The Gorilla King", "JungleQuest", 3, CFrame.new(-1602, 37, 153)},
			{55, "Chef", "BuggyQuest1", 3, CFrame.new(-1140, 5, 3827)},
			{105, "Yeti", "SnowQuest", 3, CFrame.new(1387, 87, -1298)},
			{130, "Vice Admiral", "MarineQuest2", 2, CFrame.new(-5036, 29, 4325)},
			{230, "Warden", "ImpelQuest", 2, CFrame.new(5192, 3, 686)},
			{230, "Chief Warden", "ImpelQuest", 2, CFrame.new(5192, 3, 686)},
			{240, "Swan", "ImpelQuest", 2, CFrame.new(5192, 3, 686)},
			{350, "Magma Admiral", "MagmaQuest", 3, CFrame.new(-5315, 12, 8517)},
			{425, "Fishman Lord", "FishmanQuest", 3, CFrame.new(61123, 18, 1569)},
			{500, "Wysper", "SkyExp1Quest", 3, CFrame.new(-7862, 5546, -380)},
			{575, "Thunder God", "SkyExp2Quest", 3, CFrame.new(-7903, 5636, -1411)},
			{675, "Cyborg", "FountainQuest", 3, CFrame.new(5258, 39, 4050)},
		},
		Sea_2 = {
			{750, "Diamond", "Area1Quest", 3, CFrame.new(-428, 73, 1835)},
			{850, "Jeremy", "Area2Quest", 3, CFrame.new(637, 73, 918)},
			{925, "Orbitus", "MarineQuest3", 3, CFrame.new(-2442, 73, -3218)},
			{1150, "Smoke Admiral", "IceSideQuest", 3, CFrame.new(-5429, 16, -5298)},
			{1400, "Awakened Ice Admiral", "FrostQuest", 3, CFrame.new(5669, 29, -6483)},
			{1475, "Tide Keeper", "ForgottenQuest", 3, CFrame.new(-3054, 237, -10145)},
		},
		Sea_3 = {
			{1550, "Stone", "PiratePortQuest", 3, CFrame.new(-290, 44, 5580)},
			{1675, "Hydra Leader", "VenomCrewQuest", 3, CFrame.new(5230, 604, 345)},
			{1750, "Kilo Admiral", "MarineTreeIsland", 3, CFrame.new(2179, 29, -6740)},
			{1875, "Captain Elephant", "DeepForestIsland", 3, CFrame.new(-13233, 332, -7626)},
			{1950, "Beautiful Pirate", "DeepForestIsland2", 3, CFrame.new(-12682, 391, -9902)},
			{2175, "Cake Queen", "IceCreamIslandQuest", 3, CFrame.new(-819, 65, -10967)},
		}
	},
	MaterialEnemies = {
		Sea_1 = {
			["Angel Wings"] = { "Shanda", "Royal Squad", "Royal Soldier", "Wysper", "Thunder God" },
			["Leather + Scrap Metal"] = { "Brute", "Pirate" },
			["Magma Ore"] = { "Military Soldier", "Military Spy", "Magma Admiral" },
			["Fish Tail"] = { "Fishman Warrior", "Fishman Commando", "Fishman Lord" },
		},
		Sea_2 = {
			["Leather + Scrap Metal"] = { "Marine Captain" },
			["Magma Ore"] = { "Magma Ninja", "Lava Pirate" },
			["Ectoplasm"] = { "Ship Deckhand", "Ship Engineer", "Ship Steward", "Ship Officer" },
			["Mystic Droplet"] = { "Water Fighter" },
			["Radioactive Material"] = { "Factory Staff" },
			["Vampire Fang"] = { "Vampire" },
		},
		Sea_3 = {
			["Leather + Scrap Metal"] = { "Jungle Pirate" },
			["Demonic Wisp"] = { "Demonic Soul" },
			["Fish Tail"] = { "Fishman Raider", "Fishman Captain" },
			["Conjured Cocoa"] = { "Chocolate Bar Battler", "Cocoa Warrior" },
			["Dragon Scale"] = { "Dragon Crew Archer", "Dragon Crew Warrior" },
			["Gunpowder"] = { "Pistol Billionaire" },
			["Mini Tusk"] = { "Mythological Pirate" },
			["Nightmare Catcher"] = { "Reborn Skeleton", "Living Zombie" },
			["Volt Capsule"] = { "Sea Chanter", "Ocean Prophet" },
		}
	},
	Materials = {
		Sea_1 = { "Leather + Scrap Metal", "Angel Wings", "Magma Ore", "Fish Tail" },
		Sea_2 = { "Leather + Scrap Metal", "Radioactive Material", "Ectoplasm", "Mystic Droplet", "Magma Ore", "Vampire Fang" },
		Sea_3 = { "Leather + Scrap Metal", "Demonic Wisp", "Conjured Cocoa", "Dragon Scale", "Gunpowder", "Fish Tail", "Mini Tusk", "Nightmare Catcher", "Volt Capsule" }
	},
	BossNames = {
		Sea_1 = { "The Gorilla King", "Chef", "Yeti", "Vice Admiral", "Warden", "Chief Warden", "Swan", "Magma Admiral", "Fishman Lord", "Wysper", "Thunder God", "Cyborg", "Saw" },
		Sea_2 = { "Diamond", "Jeremy", "Orbitus", "Smoke Admiral", "Awakened Ice Admiral", "Tide Keeper", "Don Swan" },
		Sea_3 = { "Stone", "Hydra Leader", "Kilo Admiral", "Captain Elephant", "Beautiful Pirate", "Cake Queen" }
	},
	MeleeNames = {
		Sea_1 = { "Black Leg", "Electro", "Fishman Karate" },
		Sea_2 = { "Death Step", "Dragon Claw", "Sharkman Karate", "Superhuman" },
		Sea_3 = { "Dragon Talon", "Electric Claw", "Godhuman", "Sanguine Art" }
	},
	Melees = {
		["Black Leg"] = {
			Model = "Dark Step Teacher",
			Npc = "Dark Step Teacher",
			npc = "Dark Step Teacher",
			CFrame = CFrame.new(-1147.284, 4.752, 3816.326),
			cframe = CFrame.new(-1147.284, 4.752, 3816.326),
			Remote = { "BuyBlackLeg" },
			remote = { "BuyBlackLeg" },
			Sea = 1
		},
		["Electro"] = {
			Model = "Mad Scientist",
			Npc = "Mad Scientist",
			npc = "Mad Scientist",
			CFrame = CFrame.new(-4842.112, 717.670, -2623.149),
			cframe = CFrame.new(-4842.112, 717.670, -2623.149),
			Remote = { "BuyElectro" },
			remote = { "BuyElectro" },
			Sea = 1
		},
		["Fishman Karate"] = {
			Model = "Water Kung-fu Teacher",
			Npc = "Water Kung-fu Teacher",
			npc = "Water Kung-fu Teacher",
			CFrame = CFrame.new(61122.652, 18.497, 1568.351),
			cframe = CFrame.new(61122.652, 18.497, 1568.351),
			Remote = { "BuyFishmanKarate" },
			remote = { "BuyFishmanKarate" },
			Sea = 1
		},
		["Dragon Claw"] = {
			Model = "Sabi",
			Npc = "Sabi",
			npc = "Sabi",
			CFrame = CFrame.new(699.029, 185.661, 654.895),
			cframe = CFrame.new(699.029, 185.661, 654.895),
			CFrames = {
				Sea_2 = CFrame.new(699.029, 185.661, 654.895),
			},
			cframes = {
				Sea_2 = CFrame.new(699.029, 185.661, 654.895),
			},
			Remote = { { "BlackbeardReward", "DragonClaw", "1" }, { "BlackbeardReward", "DragonClaw", "2" } },
			remote = { { "BlackbeardReward", "DragonClaw", "1" }, { "BlackbeardReward", "DragonClaw", "2" } },
			Sea = 2
		},
		["Superhuman"] = {
			Model = "Martial Arts Master",
			Npc = "Martial Arts Master",
			npc = "Martial Arts Master",
			CFrame = CFrame.new(1377.125, 246.542, -5189.951),
			cframe = CFrame.new(1377.125, 246.542, -5189.951),
			CFrames = {
				Sea_2 = CFrame.new(1377.125, 246.542, -5189.951),
			},
			cframes = {
				Sea_2 = CFrame.new(1377.125, 246.542, -5189.951),
			},
			Remote = { "BuySuperhuman" },
			remote = { "BuySuperhuman" },
			Sea = 2
		},
		["Death Step"] = {
			Model = "Phoeyu, the Reformed",
			Npc = "Phoeyu, the Reformed",
			npc = "Phoeyu, the Reformed",
			CFrame = CFrame.new(6356.472, 296.100, -6762.771),
			cframe = CFrame.new(6356.472, 296.100, -6762.771),
			CFrames = {
				Sea_2 = CFrame.new(6356.472, 296.100, -6762.771),
			},
			cframes = {
				Sea_2 = CFrame.new(6356.472, 296.100, -6762.771),
			},
			Remote = { "BuyDeathStep" },
			remote = { "BuyDeathStep" },
			Sea = 2
		},
		["Sharkman Karate"] = {
			Model = "Sharkman Teacher",
			Npc = "Sharkman Teacher",
			npc = "Sharkman Teacher",
			CFrame = CFrame.new(-2599.622, 238.198, -10315.998),
			cframe = CFrame.new(-2599.622, 238.198, -10315.998),
			CFrames = {
				Sea_2 = CFrame.new(-2599.622, 238.198, -10315.998),
			},
			cframes = {
				Sea_2 = CFrame.new(-2599.622, 238.198, -10315.998),
			},
			Remote = { "BuySharkmanKarate" },
			remote = { "BuySharkmanKarate" },
			Sea = 2
		},
		["Electric Claw"] = {
			Model = "Previous Hero",
			Npc = "Previous Hero",
			npc = "Previous Hero",
			CFrame = CFrame.new(-10368.514, 331.788, -10134.120),
			cframe = CFrame.new(-10368.514, 331.788, -10134.120),
			CFrames = {
				Sea_3 = CFrame.new(-10368.514, 331.788, -10134.120),
			},
			cframes = {
				Sea_3 = CFrame.new(-10368.514, 331.788, -10134.120),
			},
			Remote = { "BuyElectricClaw" },
			remote = { "BuyElectricClaw" },
			Sea = 3
		},
		["Dragon Talon"] = {
			Model = "Uzoth",
			Npc = "Uzoth",
			npc = "Uzoth",
			CFrame = CFrame.new(-9515.372, 142.130, 5535.089),
			cframe = CFrame.new(-9515.372, 142.130, 5535.089),
			CFrames = {
				Sea_3 = CFrame.new(-9515.372, 142.130, 5535.089),
			},
			cframes = {
				Sea_3 = CFrame.new(-9515.372, 142.130, 5535.089),
			},
			Remote = { "BuyDragonTalon" },
			remote = { "BuyDragonTalon" },
			Sea = 3
		},
		["Godhuman"] = {
			Model = "Ancient Monk",
			Npc = "Ancient Monk",
			npc = "Ancient Monk",
			CFrame = CFrame.new(-12463.870, 374.910, -7523.770),
			cframe = CFrame.new(-12463.870, 374.910, -7523.770),
			CFrames = {
				Sea_3 = CFrame.new(-12463.870, 374.910, -7523.770),
			},
			cframes = {
				Sea_3 = CFrame.new(-12463.870, 374.910, -7523.770),
			},
			Remote = { "BuyGodhuman" },
			remote = { "BuyGodhuman" },
			Sea = 3
		},
		["Sanguine Art"] = {
			Model = "Shafi",
			Npc = "Shafi",
			npc = "Shafi",
			CFrame = CFrame.new(-16548.800, 12.000, 412.300),
			cframe = CFrame.new(-16548.800, 12.000, 412.300),
			CFrames = {
				Sea_3 = CFrame.new(-16548.800, 12.000, 412.300),
			},
			cframes = {
				Sea_3 = CFrame.new(-16548.800, 12.000, 412.300),
			},
			Remote = { { "BuySanguineArt", true }, { "BuySanguineArt" } },
			remote = { { "BuySanguineArt", true }, { "BuySanguineArt" } },
			Sea = 3
		},
	},
	ItemsToBuy = {
		["Frags"] = {
			["Race Rerol"] = { "BlackbeardReward", "Reroll", "2" },
			["Reset Stats"] = { "BlackbeardReward", "Refund", "2" }
		},
		["Ability"] = {
			["Geppo"] = { "BuyHaki", "Geppo" },
			["Buso Haki"] = { "BuyHaki", "Buso" },
			["Soru"] = { "BuyHaki", "Soru" },
			["Observation Haki"] = { "KenTalk", "Buy" }
		},
		["Gun"] = {
			["Slingshot"] = { "BuyItem", "Slingshot" },
			["Musket"] = { "BuyItem", "Musket" },
			["Flintlock"] = { "BuyItem", "Flintlock" },
			["Refined Slingshot"] = { "BuyItem", "Refined Flintlock" },
			["Refined Flintlock"] = { "BuyItem", "Refined Flintlock" },
			["Cannon"] = { "BuyItem", "Cannon" },
			["Kabucha"] = { "BlackbeardReward", "Slingshot", "1" },
			["Bizarre Rifle"] = { "Ectoplasm", "Buy", 1 }
		},
		["Accessory"] = {
			["Black Cape"] = { "Black Cape" },
			["Swordsman Hat"] = { "Swordsman Hat" },
			["Tomoe Ring"] = { "Tomoe Ring" }
		},
		["Sword"] = {
			["Cutlass"] = { "Cutlass" },
			["Katana"] = { "Katana" },
			["Iron Mace"] = { "Iron Mace" },
			["Dual Katana"] = { "Duel Katana" },
			["Triple Katana"] = { "Triple Katana" },
			["Pipe"] = { "Pipe" },
			["Dual-Headed Blade"] = { "Dual-Headed Blade" },
			["Bisento"] = { "Bisento" },
			["Soul Cane"] = { "Soul Cane" },
			["Pole v.2"] = { "ThunderGodTalk" }
		}
	},
	Islands = {
		["Sea 1"] = {
			["Pirate Starter"] = CFrame.new(1047, 15, 1506),
			["Marine Starter"] = CFrame.new(-2728, 25, 2056),
			["Middle Town"] = CFrame.new(-688, 15, 1585),
			["Jungle"] = CFrame.new(-1614, 37, 146),
			["Pirate Village"] = CFrame.new(-1173, 45, 3837),
			["Desert"] = CFrame.new(944, 21, 4373),
			["Frozen Village"] = CFrame.new(1298, 87, -1344),
			["Marine Fortress"] = CFrame.new(-4810, 21, 4359),
			["Colosseum"] = CFrame.new(-1535, 7, -3014),
			["Lower Skylands"] = CFrame.new(-4814, 718, -2551),
			["Skylands"] = CFrame.new(-4652, 873, -1754),
			["Upper Skylands"] = CFrame.new(-7895, 5547, -380),
			["Prison"] = CFrame.new(4870, 6, 736),
			["Magma Village"] = CFrame.new(-5290, 9, 8349),
			["Underwater City"] = CFrame.new(61164, 5, 1820),
			["Fountain City"] = CFrame.new(5757, 91, 4017),
			["Jean-Luc Island"] = CFrame.new(-2850, 7, 5355),
		},
		["Sea 2"] = {
			["The Cafe"] = CFrame.new(-382, 73, 290),
			["First Spot"] = CFrame.new(-11, 29, 2771),
			["Dark Arena"] = CFrame.new(3494, 13, -3259),
			["Don Swan Mansion"] = CFrame.new(-317, 331, 597),
			["Don Swan Room"] = CFrame.new(2285, 15, 905),
			["Green Zone"] = CFrame.new(-2258, 73, -2696),
			["Graveyard"] = CFrame.new(-5552, 194, -776),
			["Snow Mountain"] = CFrame.new(752, 408, -5277),
			["Hot and Cold"] = CFrame.new(-6008, 29, -5018),
			["Cursed Ship"] = CFrame.new(919, 125, 32869),
			["Ice Castle"] = CFrame.new(5505, 40, -6178),
			["Forgotten Island"] = CFrame.new(-3050, 240, -10178),
			["Remote Island"] = CFrame.new(4816, 8, 2863),
		},
		["Sea 3"] = {
			["Mansion"] = CFrame.new(-12471, 374, -7551),
			["Port Town"] = CFrame.new(-340, 21, 5524),
			["Great Tree"] = CFrame.new(2205, 22, -6766),
			["Castle On The Sea"] = CFrame.new(-4980, 314, -3018),
			["Hydra Island"] = CFrame.new(5294, 1005, 391),
			["Floating Turtle"] = CFrame.new(-12528, 332, -8658),
			["Haunted Castle"] = CFrame.new(-9517, 142, 5528),
			["Ice Cream Land"] = CFrame.new(-843, 66, -10944),
			["Peanut Land"] = CFrame.new(-2082, 38, -10190),
			["Cake Land"] = CFrame.new(-1897, 14, -11576),
			["Candy Cane Land"] = CFrame.new(-1094, 64, -14519),
			["Chocolate Land"] = CFrame.new(219, 127, -12604),
			["Tiki Outpost"] = CFrame.new(-16224, 9, 439),
		}
	},
	PortalLocations = {
		Sea_1 = {
			Vector3.new(-7894.62, 5545.49, -380.25),
			Vector3.new(-4607.82, 872.54, -1667.56),
			Vector3.new(61163.85, 11.76, 1819.78),
			Vector3.new(3876.28, 35.11, -1939.32)
		},
		Sea_2 = {
			Vector3.new(-288.46, 306.13, 598),
			Vector3.new(2284.91, 15.15, 905.48),
			Vector3.new(923.21, 126.98, 32852.83),
			Vector3.new(-6508.56, 89.03, -132.84)
		},
		Sea_3 = {
			Vector3.new(-5058.77, 314.52, -3155.88),
			Vector3.new(-12463.87, 374.91, -7523.77),
			Vector3.new(28282.57, 14896.85, 105.1),
			Vector3.new(5661.53, 1013.09, -334.96),
			Vector3.new(5319, 23, -93),
			Vector3.new(5651, 1018, -350),
			Vector3.new(28286, 14897, 103)
		}
	},
	SwordData = {
		["Dark Blade"] = { Rarity = "Mythical", Order = 1 },
		["True Triple Katana"] = { Rarity = "Mythical", Order = 1 },
		["Cursed Dual Katana"] = { Rarity = "Mythical", Order = 1 },
		["Hallow Scythe"] = { Rarity = "Mythical", Order = 1 },
		["Triple Dark Blade"] = { Rarity = "Mythical", Order = 1 },
		["Dog Blade"] = { Rarity = "Mythical", Order = 1 },

		["Rengoku"] = { Rarity = "Legendary", Order = 2 },
		["Yama"] = { Rarity = "Legendary", Order = 2 },
		["Tushita"] = { Rarity = "Legendary", Order = 2 },
		["Buddy Sword"] = { Rarity = "Legendary", Order = 2 },
		["Shark Anchor"] = { Rarity = "Legendary", Order = 2 },
		["Fox Lamp"] = { Rarity = "Legendary", Order = 2 },
		["Dragon Trident"] = { Rarity = "Legendary", Order = 2 },
		["Saber"] = { Rarity = "Legendary", Order = 2 },
		["Canvander"] = { Rarity = "Legendary", Order = 2 },
		["Dark Dagger"] = { Rarity = "Legendary", Order = 2 },
		["Dragonheart"] = { Rarity = "Legendary", Order = 2 },
		["Koko"] = { Rarity = "Legendary", Order = 2 },
		["Midnight Blade"] = { Rarity = "Legendary", Order = 2 },
		["Oroshi"] = { Rarity = "Legendary", Order = 2 },
		["Pole (1st Form)"] = { Rarity = "Legendary", Order = 2 },
		["Pole (2nd Form)"] = { Rarity = "Legendary", Order = 2 },
		["Saishi"] = { Rarity = "Legendary", Order = 2 },
		["Shizu"] = { Rarity = "Legendary", Order = 2 },
		["Longsword"] = { Rarity = "Legendary", Order = 2 },
		["Pipe"] = { Rarity = "Legendary", Order = 2 },
		["Soul Cane"] = { Rarity = "Legendary", Order = 2 },
		["Trident"] = { Rarity = "Legendary", Order = 2 },
		["Wardens Sword"] = { Rarity = "Legendary", Order = 2 },
		["Bisento"] = { Rarity = "Legendary", Order = 2 },
		["Triple Katana"] = { Rarity = "Legendary", Order = 2 },
		["Twin Hooks"] = { Rarity = "Legendary", Order = 2 },
		["Dual-Headed Blade"] = { Rarity = "Legendary", Order = 2 },
		["Flail"] = { Rarity = "Legendary", Order = 2 },
		["Gravity Blade"] = { Rarity = "Legendary", Order = 2 },

		["Spikey Trident"] = { Rarity = "Rare", Order = 3 },
		["Fishing Trophy"] = { Rarity = "Rare", Order = 3 },
		["Shark Saw"] = { Rarity = "Rare", Order = 3 },

		["Iron Mace"] = { Rarity = "Uncommon", Order = 4 },

		["Cutlass"] = { Rarity = "Common", Order = 5 },
		["Katana"] = { Rarity = "Common", Order = 5 },
		["Dual Katana"] = { Rarity = "Common", Order = 5 },
	},
	BoatsList = {
		'Dinghy',
		'PirateSloop',
		'PirateBrigade',
		'PirateGrandBrigade',
		'MarineSloop',
		'MarineBrigade',
		'MarineGrandBrigade',
		'Beast Hunter',
		'Lantern',
		'Guardian',
		'Grand Brigade',
		'Sloop',
		'The Sentinel'
	},
	ZoneList = {
		'Level 1',
		'Level 2',
		'Level 3',
		'Level 4',
		'Level 5',
		'Level 6',
		'Infinite'
	},
	SeaEventTargets = {
		"Terror Shark",
		"Sea Beast",
		"Shark",
		"Piranha",
		"Fish Crew Member",
		"Pirate Brigade",
		"Pirate Grand Brigade",
		"Ghost Ship"
	},
	RodsList = {
		"Fishing Rod",
		"Gold Rod",
		"Shark Rod",
		"Shell Rod",
		"Treasure Rod",
		"Shark (Corrupted)",
		"Shell (Celestial)"
	},
	BaitsList = {
		"Basic Bait",
		"Kelp Bait",
		"Good Bait",
		"Abyssal Bait",
		"Frozen Bait",
		"Epic Bait",
		"Carnivore Bait"
	},
	DungeonCards = {
		"Hyper",
		"Overflow",
		"Fortress",
		"Shadow",
		"Sniper",
		"Lifesteal",
		"Unbreakable",
		"Health",
		"Defense",
		"Armor",
		"Melee",
		"Sword",
		"Fruit",
		"Gun"
	},
	TrainMethods = {
		"Bones",
		"Cakes"
	},
	LegendarySwordNames = {
		"Shizu",
		"Oroshi",
		"Saishi"
	},
	BossHopNames = {
		"Greybeard",
		"Darkbeard",
		"Cursed Captain",
		"rip_indra True Form",
		"Soul Reaper",
		"Cake Prince",
		"Dough King",
		"Tyrant of the Skies"
	},
	BossMap = {
		["Greybeard"] = "Greybeard",
		["Darkbeard"] = "Darkbeard",
		["Cursed Captain"] = "CursedCaptain",
		["rip_indra True Form"] = "Ripindra",
		["Soul Reaper"] = "SoulReaper",
		["Cake Prince"] = "CakePrince",
		["Dough King"] = "DoughKing",
		["Tyrant of the Skies"] = "Tyrant"
	},
	ScrollList = {
		"Common Scroll",
		"Rare Scroll",
		"Legendary Scroll",
		"Mythical Scroll"
	},
	ChestTiers = {
		"Diamond",
		"Gold",
		"Silver"
	},
	IgnoreNPC = {
		"Quest",
		"Boat",
		"Home"
	},
	DracoSequence = {
		"Relic1",
		"EndRelic1",
		"Relic2",
		"EndRelic2",
		"Relic3",
		"EndRelic3"
	},
	SwordList = {
		"Shizu",
		"Saishi",
		"Oroshi"
	},
	DealerFruitList = {
		"Rocket-Rocket",
		"Spin-Spin",
		"Blade-Blade",
		"Spring-Spring",
		"Bomb-Bomb",
		"Smoke-Smoke",
		"Spike-Spike",
		"Flame-Flame",
		"Ice-Ice",
		"Sand-Sand",
		"Dark-Dark",
		"Eagle-Eagle",
		"Diamond-Diamond",
		"Light-Light",
		"Rubber-Rubber",
		"Ghost-Ghost",
		"Magma-Magma",
		"Quake-Quake",
		"Buddha-Buddha",
		"Love-Love",
		"Creation-Creation",
		"Spider-Spider",
		"Sound-Sound",
		"Phoenix-Phoenix",
		"Portal-Portal",
		"Lightning-Lightning",
		"Pain-Pain",
		"Blizzard-Blizzard",
		"Gravity-Gravity",
		"Mammoth-Mammoth",
		"T-Rex-T-Rex",
		"Dough-Dough",
		"Shadow-Shadow",
		"Venom-Venom",
		"Gas-Gas",
		"Spirit-Spirit",
		"Tiger-Tiger",
		"Yeti-Yeti",
		"Kitsune-Kitsune",
		"Control-Control",
		"Dragon-Dragon"
	}
}
end

__modules["esp"] = function()
local Services = __require("services")

local Esp = {}
Esp.__index = Esp

local COLORS = {
	player = Color3.fromRGB(90, 170, 255),
	chest = Color3.fromRGB(255, 200, 80),
	fruit = Color3.fromRGB(255, 100, 140),
	island = Color3.fromRGB(140, 255, 160),
	berry = Color3.fromRGB(200, 120, 255),
	snowman = Color3.fromRGB(120, 220, 255),
	boat = Color3.fromRGB(255, 150, 60),
}

function Esp.new(state)
	local self = setmetatable({}, Esp)
	self.state = state
	self.objects = {}
	self.camera = Services.Workspace.CurrentCamera
	return self
end

function Esp:drawing(kind, properties)
	if not Drawing then
		return nil
	end
	local object = Drawing.new(kind)
	for key, value in pairs(properties or {}) do
		object[key] = value
	end
	table.insert(self.objects, object)
	return object
end

function Esp:box(color)
	local outline = self:drawing("Square", { Thickness = 1, Color = color, Filled = false, Visible = false })
	local fill = self:drawing("Square", { Thickness = 1, Color = color, Filled = true, Transparency = 0.85, Visible = false })
	local label = self:drawing("Text", { Size = 14, Center = true, Outline = true, Color = color, Visible = false })
	return { outline = outline, fill = fill, label = label }
end

function Esp:clear()
	for _, object in ipairs(self.objects) do
		pcall(function()
			object:Remove()
		end)
	end
	self.objects = {}
end

function Esp:screenPosition(position)
	local screen, onScreen = self.camera:WorldToViewportPoint(position)
	if not onScreen then
		return nil
	end
	return Vector2.new(screen.X, screen.Y)
end

function Esp:render(entry, position, text, color, size)
	local screen = self:screenPosition(position)
	if not screen then
		entry.outline.Visible = false
		entry.fill.Visible = false
		entry.label.Visible = false
		return
	end
	local height = size or 60
	local width = height * 0.55
	entry.outline.Visible = true
	entry.outline.Size = Vector2.new(width, height)
	entry.outline.Position = Vector2.new(screen.X - width / 2, screen.Y - height / 2)
	entry.outline.Color = color
	entry.fill.Visible = true
	entry.fill.Size = entry.outline.Size
	entry.fill.Position = entry.outline.Position
	entry.fill.Color = color
	entry.label.Visible = true
	entry.label.Text = text
	entry.label.Position = Vector2.new(screen.X, screen.Y - height / 2 - 16)
	entry.label.Color = Color3.new(1, 1, 1)
end

function Esp:players()
	if not self.state:enabled("ESPPlayer") then
		return
	end
	for _, player in ipairs(Services.Players:GetPlayers()) do
		if player ~= Services.LocalPlayer then
			local character = player.Character
			local head = character and (character:FindFirstChild("Head") or Services.rootOf(character))
			if head then
				local entry = self.entries[player] or self:box(COLORS.player)
				self.entries[player] = entry
				local distance = math.floor(Services.distanceTo(head.Position))
				self:render(entry, head.Position, string.format("%s [%d]", player.Name, distance), COLORS.player, 64)
			end
		end
	end
end

function Esp:parts(folderName, enabledFlag, color, labelPrefix, size)
	if not self.state:enabled(enabledFlag) then
		return
	end
	local folder = Services.Workspace:FindFirstChild(folderName)
	if not folder then
		return
	end
	for _, item in ipairs(folder:GetChildren()) do
		local origin = Services.originOf(item) or (item:IsA("BasePart") and item.Position)
		if origin then
			local entry = self.entries[item] or self:box(color)
			self.entries[item] = entry
			local distance = math.floor(Services.distanceTo(origin))
			self:render(entry, origin, string.format("%s%s [%d]", labelPrefix or "", item.Name, distance), color, size or 40)
		end
	end
end

function Esp:islands()
	if not self.state:enabled("ESPIsland") then
		return
	end
	local map = Services.Workspace:FindFirstChild("Map")
	if not map then
		return
	end
	for _, island in ipairs(map:GetChildren()) do
		local origin = Services.originOf(island) or (island:IsA("BasePart") and island.Position)
		if origin then
			local entry = self.entries[island] or self:box(COLORS.island)
			self.entries[island] = entry
			self:render(entry, origin, island.Name, COLORS.island, 30)
		end
	end
end

function Esp:update()
	if not self.entries then
		self.entries = {}
	end
	self:players()
	self:parts("Chests", "ChestESP", COLORS.chest, "Chest ", 34)
	self:parts("Chests", "ESPChest", COLORS.chest, "Chest ", 34)
	self:parts("Pumpkins", "ESP_Pumpkins", Color3.fromRGB(255, 140, 40), "Pumpkin ", 30)
	self:parts("HalloweenPumpkin", "ESP_Pumpkins", Color3.fromRGB(255, 140, 40), "Pumpkin ", 30)
	self:parts("HalloweenBossPortal", "ESP_HalloweenBossesPortal", Color3.fromRGB(200, 60, 255), "Portal ", 60)
	self:parts("Fruits", "FruitESP", COLORS.fruit, "Fruit ", 40)
	self:parts("_Fruits", "ESP_RealFruits", COLORS.fruit, "Fruit ", 40)
	self:parts("Berries", "ESP_Berries", COLORS.berry, "Berry ", 30)
	self:parts("CursedSnowman", "ESP_CursedSnowman", COLORS.snowman, "Snowman ", 40)
	self:parts("Boat", "ESPMyBoat", COLORS.boat, "Boat ", 40)
	self:islands()
end

function Esp:destroy()
	self:clear()
	self.entries = nil
end

return Esp
end

__modules["events"] = function()
local Services = __require("services")

local Events = {}
Events.__index = Events

local KINDS = {
	{
		Name = "Kitsune",
		Setting = "AutoFindKitsuneIsland",
		Islands = { "Kitsune Island", "Great Tree" },
		Targets = { "Kitsune", "Kitsune Shrine" },
	},
	{
		Name = "CastleRaid",
		Setting = "CastleRaid",
		Islands = { "Castle on the Sea" },
		Targets = { "Castle", "Raid" },
	},
	{
		Name = "Prehistoric",
		Setting = "Prehistoric",
		Islands = { "Prehistoric Island", "Ancient Island" },
		Targets = { "Prehistoric", "Dinosaur" },
	},
	{
		Name = "Factory",
		Setting = "Factory",
		Islands = { "Factory", "Prison" },
		Targets = { "Factory", "Core" },
	},
	{
		Name = "BlueMoon",
		Setting = "BlueMoon",
		Islands = { "Great Tree", "Haunted Castle" },
		Targets = { "Blue Moon", "Moon" },
	},
	{
		Name = "Halloween",
		Setting = "AutoCollectPumpkin",
		Islands = { "Sea of Treats", "Haunted Castle" },
		Targets = { "HalloweenPumpkin", "PumpkinPatch", "HalloweenBossPortal" },
	},
	{
		Name = "DapperJack",
		Setting = "AutoTrickOrTreat",
		Islands = { "Sea of Treats" },
		Targets = { "DapperJackGateway", "Dapper Jack" },
	},
}

function Events.new(state, remotes, movement, combat)
	local self = setmetatable({}, Events)
	self.state = state
	self.remotes = remotes
	self.movement = movement
	self.combat = combat
	self.active = nil
	self.lastCheck = 0
	return self
end

function Events:findTarget(names)
	for _, name in ipairs(names) do
		for _, instance in ipairs(Services.Workspace:GetDescendants()) do
			if string.find(instance.Name, name, 1, true) then
				local origin = Services.originOf(instance) or (instance:IsA("BasePart") and instance.Position)
				if origin and Services.distanceTo(origin) < 900 then
					return instance, origin
				end
			end
		end
	end
	return nil
end

function Events:detect()
	local found = {}
	for _, kind in ipairs(KINDS) do
		local target = self:findTarget(kind.Targets)
		if target then
			found[#found + 1] = { kind = kind, target = target }
		end
	end
	return found
end

function Events:attend(kind)
	local target, origin = self:findTarget(kind.Targets)
	if not target or not origin then
		for _, island in ipairs(kind.Islands) do
			if self.remotes:invoke("CommF", "teleport", island) then
				return true
			end
		end
		return false
	end
	self.movement:tweenTo(origin, 320)
	local prompt = target:FindFirstChildWhichIsA("ProximityPrompt", true)
	if prompt then
		pcall(function()
			fireproximityprompt(prompt)
		end)
	end
	for _, descendant in ipairs(target:GetDescendants()) do
		if descendant:IsA("ClickDetector") then
			pcall(function()
				fireclickdetector(descendant)
			end)
			break
		end
	end
	self.state:record("attended the " .. kind.Name .. " event")
	return true
end

function Events:fightEventBosses()
	local boss = self.combat:bossPresent({ "Kitsune", "Dough King", "Order", "Longma", "Soul Reaper" })
	if boss then
		self.combat:fight(boss, 140)
		return true
	end
	return false
end

function Events:trickOrTreat()
	local houses = Services.Workspace:FindFirstChild("Houses") or Services.Workspace:FindFirstChild("TrickOrTreat")
	if not houses then
		return false
	end
	for _, house in ipairs(houses:GetChildren()) do
		local origin = Services.originOf(house)
		if origin and Services.distanceTo(origin) > 30 then
			self.movement:tweenTo(origin, 300)
		end
		for _, prompt in ipairs(house:GetDescendants()) do
			if prompt:IsA("ProximityPrompt") then
				pcall(function()
					fireproximityprompt(prompt)
				end)
				self.state:increment("candies")
				return true
			end
		end
	end
	return false
end

function Events:loop()
	if os.clock() - self.lastCheck < 5 then
		return false
	end
	self.lastCheck = os.clock()
	if self.state:enabled("AutoTrickOrTreat") then
		if self:trickOrTreat() then
			return true
		end
	end
	for _, kind in ipairs(KINDS) do
		if self.state:enabled(kind.Setting) then
			if self:findTarget(kind.Targets) then
				return self:attend(kind)
			end
			if self:fightEventBosses() then
				return true
			end
		end
	end
	return false
end

function Events:summary()
	local lines = {}
	for _, found in ipairs(self:detect()) do
		lines[#lines + 1] = found.kind.Name
	end
	if #lines == 0 then
		return "no active events"
	end
	return "active: " .. table.concat(lines, ", ")
end

return Events
end

__modules["farm"] = function()
local Services = __require("services")
local Data = __require("data")

local Farm = {}
Farm.__index = Farm


function Farm.new(state, remotes, movement, combat)
	local self = setmetatable({}, Farm)
	self.state = state
	self.remotes = remotes
	self.movement = movement
	self.combat = combat
	self.currentChest = nil
	self.chestStarted = 0
	self.questName = nil
	return self
end

function Farm:chestFolder()
	return Services.Workspace:FindFirstChild("Chests") or Services.Workspace:FindFirstChild("_Chests")
end

function Farm:chests()
	local folder = self:chestFolder()
	if not folder then
		return {}
	end
	local list = {}
	for _, chest in ipairs(folder:GetChildren()) do
		if chest:IsA("Model") or chest:IsA("BasePart") then
			list[#list + 1] = chest
		end
	end
	return list
end

function Farm:chestTier(chest)
	local name = string.lower(chest.Name)
	for _, tier in ipairs(self:chestTiers()) do
		if string.find(name, string.lower(tier), 1, true) then
			return tier
		end
	end
	return nil
end

function Farm:chestTiers()
	local tiers = {}
	for _, name in ipairs(Data.ChestTiers or {}) do
		tiers[#tiers + 1] = name
	end
	return tiers
end

function Farm:chestAllowed(chest)
	local filters = { self.state:get("ChestFilterType"), self.state:get("ChestType"), self.state:get("Chest") }
	local name = string.lower(chest.Name)
	local checked = false
	for _, filter in ipairs(filters) do
		if type(filter) == "string" and filter ~= "All" then
			checked = true
			if string.find(name, string.lower(filter), 1, true) then
				return true
			end
		end
	end
	return not checked
end

function Farm:nearestChest()
	local best, bestDistance = nil, math.huge
	local blacklist = self.state.config.chestBlacklist
	for _, chest in ipairs(self:chests()) do
		local origin = Services.originOf(chest)
		if origin and not (blacklist and blacklist[chest.Name]) and self:chestAllowed(chest) then
			local distance = Services.distanceTo(origin)
			if distance < bestDistance then
				best, bestDistance = chest, distance
			end
		end
	end
	return best, bestDistance
end

function Farm:collectChest(chest)
	if not chest then
		return false
	end
	local origin = Services.originOf(chest)
	if not origin then
		return false
	end
	self.state.flags.chest = true
	self.chestStarted = self.chestStarted or os.clock()
	self.movement:tweenTo(origin, 300)
	local started = os.clock()
	local limit = self.state:get("ChestNearTime") or 3
	while os.clock() - started < limit do
		if not chest.Parent then
			break
		end
		task.wait(0.1)
	end
	self.state.flags.chest = false
	self.chestStarted = nil
	if not chest.Parent then
		self.state:increment("chests")
		return true
	end
	self.remotes:invoke("CommF", "LoadItem", chest.Name)
	return false
end

function Farm:chestLoop()
	if not self.state:enabled("AutoChest") then
		return false
	end
	if self.chestStarted then
		local target = self.state:get("ChestTargetTime") or 12
		if os.clock() - self.chestStarted > target then
			self.chestStarted = nil
			if self.state:enabled("AutoHopChest") then
				local delay = self.state:get("HopDelay") or 6
				if os.clock() - (self.lastHop or 0) > delay then
					self.lastHop = os.clock()
					self.movement:hopServer()
				end
			end
			return true
		end
	end
	local chest, distance = self:nearestChest()
	if not chest then
		if self.state:enabled("AutoHopChest") then
			local count = self.state:get("ChestHopCount") or 8
			if self.state.counters.chests >= count then
				self.state.counters.chests = 0
				self.movement:hopServer()
				return true
			end
		end
		return false
	end
	if distance > 400 then
		self.movement:tweenTo(Services.originOf(chest), 320)
	else
		self:collectChest(chest)
	end
	return true
end

function Farm:seaIslands()
	local islands = self.state.config.islands
	local list = {}
	if self.state:enabled("Sea1") then
		for _, name in ipairs(islands.Sea1) do
			list[#list + 1] = name
		end
	end
	if self.state:enabled("Sea2") then
		for _, name in ipairs(islands.Sea2) do
			list[#list + 1] = name
		end
	end
	if self.state:enabled("Sea3") then
		for _, name in ipairs(islands.Sea3) do
			list[#list + 1] = name
		end
	end
	return list
end

function Farm:roamSea()
	local list = self:seaIslands()
	if #list == 0 then
		return false
	end
	self.seaIndex = (self.seaIndex or 0) % #list + 1
	return self.remotes:invoke("CommF", "teleport", list[self.seaIndex]) ~= nil
end

function Farm:ignoredNpc(name)
	for _, ignored in ipairs(Data.IgnoreNPC or {}) do
		if string.find(name, ignored, 1, true) then
			return true
		end
	end
	return false
end

function Farm:questFolder()
	local playerGui = Services.LocalPlayer and Services.LocalPlayer:FindFirstChild("PlayerGui")
	return playerGui and playerGui:FindFirstChild("Main") and playerGui.Main:FindFirstChild("Quest")
end

function Farm:activeQuest()
	local questFrame = self:questFolder()
	if not questFrame then
		return nil
	end
	local title = questFrame:FindFirstChild("Title", true)
	if title and title:IsA("TextLabel") and #title.Text > 0 then
		return title.Text
	end
	return self.questName
end

function Farm:questForLevel()
	local level = Services.level()
	for _, sea in ipairs({ "Sea_1", "Sea_2", "Sea_3" }) do
		for _, row in ipairs(Data.QUESTS[sea] or {}) do
			if level >= row[1] and level <= row[2] then
				return { quest = row[4], part = row[5], mob = row[3], boss = row[6], bossLevel = row[7] }
			end
		end
	end
	return nil
end

function Farm:islandPosition(name)
	for _, sea in pairs(Data.Islands) do
		local known = sea[name]
		if known then
			return known.Position
		end
	end
	return nil
end

function Farm:travelTo(name)
	local position = self:islandPosition(name)
	if position then
		return self.movement:tweenTo(position, 340)
	end
	return self.remotes:invoke("CommF", "teleport", name) ~= nil
end

function Farm:startLevelQuest()
	local entry = self:questForLevel()
	if not entry then
		return nil
	end
	local result = self.remotes:startQuest(entry.quest, entry.part)
	if result then
		self.questName = entry.quest
		self.questMob = entry.mob
		self.questEntry = entry
		self.state:increment("quests")
		return entry.quest
	end
	return nil
end

function Farm:levelLoop()
	if not self.state:enabled("AutoFarmLevel") then
		return false
	end
	if not Services.alive() then
		self.movement:awaitRespawn()
		return true
	end
	local target = self.combat:nearestTarget(220)
	if target then
		self.combat:fight(target)
		if self.state:enabled("BringMobs") then
			self.combat:bringMobs()
		end
		return true
	end
	if not self.questName then
		self:startLevelQuest()
	end
	local entry = self:questForLevel()
	if entry and entry.mob then
		for _, mob in ipairs(Services.enemies()) do
			if string.find(mob.Name, entry.mob, 1, true) then
				local origin = Services.originOf(mob)
				if origin and Services.distanceTo(origin) > 200 then
					self.movement:tweenTo(origin, 340)
					return true
				end
			end
		end
	end
	if self:roamSea() then
		return true
	end
	local npc = Services.Workspace:FindFirstChild("NPCs")
	if npc then
		for _, model in ipairs(npc:GetChildren()) do
			local origin = Services.originOf(model)
			if origin and Services.distanceTo(origin) > 40 then
				self.movement:tweenTo(origin, 300)
				break
			end
		end
	end
	return true
end

function Farm:bossLoop()
	if not self.state:enabled("AutoFarmBoss") then
		return false
	end
	local boss = self.combat:bossPresent(self.state.config.bosses)
	if boss then
		self.combat:fight(boss, 60)
		return true
	end
	if self.state:enabled("AutoKillAllBosses") then
		local origin = Services.position()
		for _, name in ipairs(self.state.config.bosses) do
			local result = self.remotes:invoke("CommF", "teleport", name)
			if result then
				break
			end
		end
		if origin then
			self.movement:tweenTo(origin, 320)
		end
	end
	return false
end

function Farm:nearbyFruit(radius)
	local folder = Services.Workspace:FindFirstChild("Fruits") or Services.Workspace:FindFirstChild("_Fruits")
	if not folder then
		return nil
	end
	local limit = radius or 300
	for _, fruit in ipairs(folder:GetChildren()) do
		local origin = Services.originOf(fruit) or (fruit:IsA("BasePart") and fruit.Position)
		if origin and Services.distanceTo(origin) <= limit then
			return fruit
		end
	end
	return nil
end

function Farm:berriesNearby()
	local folder = Services.Workspace:FindFirstChild("Berries")
	if not folder then
		return 0
	end
	local count = 0
	for _, berry in ipairs(folder:GetChildren()) do
		local origin = Services.originOf(berry) or (berry:IsA("BasePart") and berry.Position)
		if origin and Services.distanceTo(origin) <= 400 then
			count = count + 1
		end
	end
	return count
end

function Farm:firstChest()
	return self:nearestChest()
end

function Farm:fruitLoop()
	if self.state:enabled("HopIfNoBerries") and self:berriesNearby() == 0 then
		local delay = self.state:get("HopDelay") or 6
		if os.clock() - (self.lastBerryHop or 0) > delay then
			self.lastBerryHop = os.clock()
			self.movement:hopServer()
		end
		return true
	end
	local fruit = self:nearbyFruit(400)
	if not fruit then
		if self.state:enabled("HopIfNoFruit") then
			self.movement:hopServer()
		end
		return false
	end
	local origin = Services.originOf(fruit) or fruit.Position
	self.movement:tweenTo(origin, 320)
	self.remotes:invoke("CommF", "LoadItem", fruit.Name)
	return true
end

function Farm:seaBeastLoop()
	if not self.state:enabled("AutoSeaBeast") then
		return false
	end
	local beasts = Services.Workspace:FindFirstChild("SeaBeasts")
	if not beasts then
		return false
	end
	for _, beast in ipairs(beasts:GetChildren()) do
		local origin = Services.originOf(beast)
		if origin and Services.isAlive(beast) then
			self.combat:fight(beast, 120)
			return true
		end
	end
	return false
end

function Farm:raidLoop()
	local places = { "Castle on the Sea", "Sea of Treats", "Great Tree" }
	if not (self.state:enabled("AutoFarmPirateRaid") or self.state:enabled("AutoFactoryRaid")) then
		return false
	end
	local chest, distance = self:nearestChest()
	if chest and distance < 600 then
		self:collectChest(chest)
		return true
	end
	local target = self.combat:nearestTarget(200)
	if target then
		self.combat:fight(target)
		return true
	end
	for _, place in ipairs(places) do
		if self.remotes:invoke("CommF", "teleport", place) then
			return true
		end
	end
	return false
end

function Farm:sellFish()
	self.remotes:invoke("CommF", "FishingNPC", "Sell")
	self.state:record("sold fish")
end

function Farm:secretQuestLoop()
	if not self.state:enabled("AutoCompleteSecretQuests") then
		return false
	end
	for _, quest in ipairs(self.state.config.secretQuests) do
		local reached = self.remotes:invoke("CommF", "teleport", quest.Island)
		if reached then
			self.state:record("running secret quest " .. quest.Name)
			return true
		end
	end
	return false
end

return Farm
end

__modules["features"] = function()
local Services = __require("services")
local Data = __require("data")

local Features = {}
Features.__index = Features

local TARGETS = {
	AutoUnlockSaber = { Island = "Jungle", Npc = "Saber Expert", Quest = "SaberExpert" },
	AutoTushita = { Island = "Castle on the Sea", Npc = "Tushita", Quest = "TushitaQuest" },
	AutoYama = { Island = "Haunted Castle", Npc = "Yama", Quest = "YamaQuest" },
	AutoTTK = { Island = "Hydra Island", Npc = "True Triple Katana", Quest = "TTKQuest" },
	AutoCDKQuest = { Island = "Castle on the Sea", Npc = "Cursed Dual Katana", Quest = "CDKQuest" },
	AutoKenV2 = { Island = "Kingdom of Rose", Npc = "Ken", Quest = "KenTalk2" },
	AutoGetDBV2 = { Island = "Haunted Castle", Npc = "Dragon Ball", Quest = "DBV2" },
	AutoGetSkullGuitar = { Island = "Haunted Castle", Npc = "Skull Guitar", Item = "Skull Guitar" },
	AutoRengoku = { Island = "Kingdom of Rose", Npc = "Sword Dealer", Item = "Rengoku" },
	AutoGetChest = { Island = "Prison", Npc = "Chest", Item = "Chest" },
	AutoCollectBones = { Island = "Graveyard", Npc = "Bones", Item = "Bones" },
	AutoMaterialFarm = { Island = "Haunted Castle", Npc = "Ectoplasm", Item = "Ectoplasm" },
	AutoFarmBones = { Island = "Graveyard", Npc = "Bones", Item = "Bones" },
	AutoMaterial = { Island = "Haunted Castle", Npc = "Ectoplasm", Item = "Ectoplasm" },
	AutoCollectEctoplasm = { Island = "Haunted Castle", Npc = "Ectoplasm", Item = "Ectoplasm" },
	AutoCollectEgg = { Island = "Sea of Treats", Npc = "Egg", Item = "Egg" },
	AutoCollectFireFlowers = { Island = "Haunted Castle", Npc = "Fire Flower", Item = "Fire Flower" },
	AutoDoughKing = { Island = "Sea of Treats", Npc = "Dough King", Quest = "DoughKing" },
	AutoDeathStep = { Island = "Kingdom of Rose", Npc = "Death Step Dealer", Item = "Death Step" },
	AutoDragonTalon = { Island = "Great Tree", Npc = "Dragon Talon Teacher", Item = "Dragon Talon" },
	AutoElectricClaw = { Island = "Great Tree", Npc = "Electric Claw Dealer", Item = "Electric Claw" },
	AutoSharkmanKarate = { Island = "Underwater City", Npc = "Sharkman Karate Teacher", Item = "Sharkman Karate" },
	AutoFarmPrince = { Island = "Sea of Treats", Npc = "Cake Prince", Quest = "CakePrinceSpawner" },
	AutoDarkbeard = { Island = "Graveyard", Npc = "Darkbeard", Quest = "Darkbeard" },
	AutoCursedCaptain = { Island = "Cursed Ship", Npc = "Cursed Captain", Quest = "CursedCaptain" },
	AutoGreybeard = { Island = "Haunted Castle", Npc = "Greybeard", Quest = "Greybeard" },
	AutoRipIndra = { Island = "Great Tree", Npc = "Rip Indra", Quest = "RipIndra" },
	AutoTyrantOfTheSkies = { Island = "Sky Island", Npc = "Tyrant", Quest = "TyrantOfTheSkies" },
	AutoGetCyborgRace = { Island = "Prison", Npc = "Cyborg", Quest = "UpgradeRace" },
	AutoGetGhoulRace = { Island = "Graveyard", Npc = "Ghoul", Quest = "UpgradeRace" },
	AutoStartRaceV2 = { Island = "Kingdom of Rose", Npc = "Race Dealer", Quest = "UpgradeRace" },
	AutoStartRaceV3 = { Island = "Kingdom of Rose", Npc = "Race Dealer", Quest = "UpgradeRace" },
	AutoPray = { Island = "Haunted Castle", Npc = "Pray", Quest = "Pray" },
	AutoSlap = { Island = "Sea of Treats", Npc = "Slap", Quest = "Slap" },
	CompleteCitizenQuest = { Island = "Kingdom of Rose", Npc = "Citizen", Quest = "CitizenQuestProgress" },
	GetBossQuest = { Island = "Kingdom of Rose", Npc = "Boss Quest", Quest = "BossQuest" },
	AutoFindPrehistoricIsland = { Island = "Prehistoric Island", Npc = "Prehistoric", Quest = "Prehistoric" },
	AutoTeleportPrehistoric = { Island = "Prehistoric Island", Npc = "Prehistoric", Quest = "Prehistoric" },
	AutoLawRaid = { Island = "Castle on the Sea", Npc = "Law", Quest = "LawRaid" },
	AutoDungeonShrine = { Island = "Castle on the Sea", Npc = "Shrine", Quest = "DungeonShrine" },
	AutoFuseTrinkets = { Island = "Hydra Island", Npc = "Trinket", Item = "Fuse" },
	AutoRefineTrinkets = { Island = "Hydra Island", Npc = "Trinket", Item = "Refine" },
	AutoScrapTrinkets = { Island = "Hydra Island", Npc = "Trinket", Item = "Scrap" },
	AutoTrainGear = { Island = "Hydra Island", Npc = "Gear", Item = "Train" },
	AutoFarmMaterials = { Island = "Haunted Castle", Npc = "Material", Item = "Bones" },
	AutoCraftBait = { Island = "Port Town", Npc = "Bait", Item = "Craft" },
	AutoBuyFruitDealer = { Island = "Kingdom of Rose", Npc = "Fruit Dealer", Item = "Fruit" },
	AutoChooseGear = { Island = "Hydra Island", Npc = "Gear", Item = "Gear" },
	SetAzureEmber = { Island = "Castle on the Sea", Npc = "Azure Ember", Item = "Azure Ember" },
	CollectAzure = { Island = "Castle on the Sea", Npc = "Azure Ember", Item = "Azure Ember" },
	TradeAzureEmber = { Island = "Castle on the Sea", Npc = "Azure Ember", Item = "Azure Ember" },
	AutoTryLuck = { Island = "Haunted Castle", Npc = "Luck", Item = "Luck" },
	AutoGetChest_Unused = { Island = "Prison", Npc = "Chest", Item = "Chest" },
}

local SELF_HANDLERS = {
	AntiAFK = function(self)
		self.app.state.flags.antiAfk = true
		if self.app.ui and self.app.ui.keepAlive then
			self.app.ui:keepAlive()
		end
	end,
	AutoCleanMemory = function(self)
		pcall(collectgarbage)
	end,
	NoFog = function(self)
		local fog = Services.Lighting:FindFirstChildOfClass("Atmosphere")
		if fog then
			fog.Density = 0
			fog.Haze = 0
		end
	end,
	BlackScreen = function(self)
		self:tint(Color3.new(0, 0, 0), "BlackScreen")
	end,
	White_Screen = function(self)
		self:tint(Color3.new(1, 1, 1), "WhiteScreen")
	end,
	XrayVision = function(self)
		local map = Services.Workspace:FindFirstChild("Map")
		if not map then
			return
		end
		for _, part in ipairs(map:GetDescendants()) do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = 0.92
			end
		end
	end,
	InfiniteZoom = function(self)
		local camera = Services.Workspace.CurrentCamera
		if camera then
			camera.FieldOfView = self.app.state:get("FovValue") or 70
		end
	end,
	CamLock = function(self)
		local target = self.app.combat.target
		if target then
			local origin = Services.originOf(target)
			if origin then
				Services.Workspace.CurrentCamera.CFrame = CFrame.new(Services.position(), origin)
			end
		end
	end,
	WalkSpeed = function(self)
		local humanoid = Services.humanoid()
		if humanoid then
			humanoid.WalkSpeed = self.app.state:get("WalkSpeed") or 32
		end
	end,
	JumpPower = function(self)
		local humanoid = Services.humanoid()
		if humanoid then
			humanoid.JumpPower = self.app.state:get("JumpPower") or 50
		end
	end,
	AutoHopwhen30mins = function(self)
		self.hopAt = self.hopAt or (os.clock() + 1800)
		if os.clock() >= self.hopAt then
			self.hopAt = os.clock() + 1800
			self.app.movement:hopServer()
		end
	end,
	AcceptQuests = function(self)
		local playerGui = Services.LocalPlayer:FindFirstChild("PlayerGui")
		if not playerGui then
			return
		end
		for _, button in ipairs(playerGui:GetDescendants()) do
			if button:IsA("TextButton") and (button.Text == "Accept" or button.Name == "Accept") then
				pcall(function()
					button:Activate()
				end)
				return
			end
		end
	end,
	AutoSail = function(self)
		local target = self.app.state:get("SailTarget")
		if type(target) == "string" then
			local position = self.app.farm:islandPosition(target)
			if position then
				self.app.movement:tweenTo(position, 400)
				return
			end
		end
		local zones = self:zones()
		if #zones > 0 then
			local position = self.app.farm:islandPosition(zones[1])
			if position then
				self.app.movement:tweenTo(position, 400)
			end
		end
	end,
	AutoSailbacktoTiki = function(self)
		local position = self.app.farm:islandPosition("Tiki Outpost") or self.app.farm:islandPosition("Floating Turtle")
		if position then
			self.app.movement:tweenTo(position, 400)
		end
	end,
	AutoSharkAnchor = function(self)
		local character = Services.character()
		if character then
			local boat = character:FindFirstChild("Boat")
			if boat then
				local part = boat:IsA("BasePart") and boat or boat.PrimaryPart
				if part then
					part.Anchored = true
				end
			end
		end
	end,
	AutoFindLeviatan = function(self)
		for _, model in ipairs(Services.Workspace:GetChildren()) do
			if model:IsA("Model") and string.find(model.Name, "Leviatan", 1, true) then
				local origin = Services.originOf(model)
				if origin then
					self.app.movement:tweenTo(origin, 380)
					return
				end
			end
		end
	end,
	AutoKillLeviathan = function(self)
		local target = self.app.combat:bossPresent({ "Leviatan", "Leviathan" })
		if target then
			self.app.combat:fight(target, 200)
		end
	end,
	AutoFarmSeaEvents = function(self)
		local targets = Data.SeaEventTargets or {}
		for _, name in ipairs(targets) do
			local model = Services.Workspace:FindFirstChild(name, true)
			if model then
				local origin = Services.originOf(model)
				if origin and Services.distanceTo(origin) > 60 then
					self.app.movement:tweenTo(origin, 380)
					return
				end
			end
		end
	end,
	AutoVolcanicEvent = function(self)
		local model = Services.Workspace:FindFirstChild("Volcano", true)
		if model then
			local origin = Services.originOf(model)
			if origin then
				self.app.movement:tweenTo(origin, 400)
			end
		end
	end,
	AutoBlueMoonFarm = function(self)
		for _, target in ipairs({ "Blue Moon", "BlueMoon" }) do
			local model = Services.Workspace:FindFirstChild(target, true)
			if model then
				local origin = Services.originOf(model)
				if origin then
					self.app.movement:tweenTo(origin, 380)
					return
				end
			end
		end
	end,
	AutoDungeonFull = function(self)
		self.app.raids.stage = 6
	end,
	AutoRaidFull = function(self)
		self.app.raids.stage = 4
	end,
	Autostopraid = function(self)
		self.app.raids.stage = 1
		self.app.state:set("AutoFarmPirateRaid", false)
	end,
	AutoCardsDungeon = function(self)
		local cards = Data.DungeonCards or {}
		if #cards > 0 then
			self.app.remotes:invoke("CommF", "SelectCard", cards[1])
		end
	end,
	AutoCompleteDracoTrial = function(self)
		return self:dracoStep()
	end,
	AutoFinishTrial = function(self)
		self.app.remotes:invoke("CommF", "FinishTrial")
	end,
	AutoTrialDracoTP = function(self)
		local position = self.app.farm:islandPosition("Haunted Castle")
		if position then
			self.app.movement:teleportTo(position)
		end
	end,
	AutoKillPlayerinTrial = function(self)
		local target = self.app.pvp:pickTarget(0)
		if target then
			self.app.pvp:engage(target)
		end
	end,
	AutoUnlockDifficulties = function(self)
		self.app.awakenings:loop()
	end,
	AutoActiveRaceV4 = function(self)
		self.app.abilities:raceAbility()
	end,
	AutoActiveRacenear = function(self)
		local target = self.app.combat:nearestTarget(120)
		if target then
			self.app.abilities:raceAbility()
		end
	end,
	AutoAgility = function(self)
		local humanoid = Services.humanoid()
		if humanoid then
			humanoid.WalkSpeed = 60
		end
	end,
	QuantumAttack = function(self)
		local target = self.app.combat:nearestTarget(220)
		if target then
			self.app.combat:fight(target)
		end
	end,
	attackmobs = function(self)
		local target = self.app.combat:nearestTarget(200)
		if target then
			self.app.combat:fight(target)
		end
	end,
	attackplayers = function(self)
		self.app.pvp:loop()
	end,
	EnableAimbot = function(self)
		local target = self.app.combat:nearestTarget(300)
		if target then
			local origin = Services.originOf(target)
			if origin then
				self.app.combat:aimAt(origin)
			end
		end
	end,
	DragonstormMode = function(self)
		self.app.abilities:shoot()
	end,
	ShootGunTyrant = function(self)
		self.app.combat:equip("Tyrant")
		self.app.abilities:shoot()
	end,
	ShootGunBlaze = function(self)
		self.app.combat:equip("Blaze")
		self.app.abilities:shoot()
	end,
	ShootGunVolcano = function(self)
		self.app.combat:equip("Volcano")
		self.app.abilities:shoot()
	end,
	DodgeTerror = function(self)
		self:dodge({ "Terror", "Terror Shark" })
	end,
	DodgefSeabeast = function(self)
		self:dodge({ "Sea Beast", "Sea King" })
	end,
	UseDragonSforSeabeasts = function(self)
		self.app.abilities:rotation(self.app.combat:nearestTarget(200))
	end,
	InstantKillLateIslands = function(self)
		local target = self.app.combat:nearestTarget(160)
		if target then
			self.app.combat:fight(target, 160)
		end
	end,
	TrainMethod = function(self)
		local methods = Data.TrainMethods or {}
		local chosen = self.app.state:get("TrainMethod")
		local needle = type(chosen) == "string" and chosen or ""
		if #needle > 0 then
			for _, method in ipairs(methods) do
				if string.find(tostring(method), needle, 1, true) then
					self.app.inventory:masteryLoop()
					return
				end
			end
		end
		self.app.inventory:masteryLoop()
	end,
	TPtoNPC = function(self)
		local npcs = Services.Workspace:FindFirstChild("NPCs")
		if not npcs then
			return
		end
		for _, npc in ipairs(npcs:GetChildren()) do
			local origin = Services.originOf(npc)
			if origin then
				self.app.movement:teleportToModel(npc)
				return
			end
		end
	end,
	TeleportToIsland = function(self)
		local name = self.app.state:get("TeleportIslandSelect")
		local position = type(name) == "string" and self.app.farm:islandPosition(name)
		if position then
			self.app.movement:teleportTo(position)
		end
	end,
	TeleporttoPlayer = function(self)
		local name = self.app.state:get("SelectPlayer")
		if type(name) ~= "string" then
			return
		end
		for _, player in ipairs(Services.Players:GetPlayers()) do
			if player.Name == name and player.Character then
				self.app.movement:teleportToModel(player.Character)
				return
			end
		end
	end,
	SpectatePlayer = function(self)
		local name = self.app.state:get("SelectPlayer")
		if type(name) ~= "string" then
			return
		end
		for _, player in ipairs(Services.Players:GetPlayers()) do
			if player.Name == name and player.Character then
				local origin = Services.originOf(player.Character)
				if origin then
					Services.Workspace.CurrentCamera.CFrame = CFrame.new(origin + Vector3.new(0, 12, 24), origin)
				end
				return
			end
		end
	end,
	AutoSecondSea = function(self)
		self.app.farm:travelTo("Kingdom of Rose")
	end,
	AutoThirdSea = function(self)
		self.app.farm:travelTo("Port Town")
	end,
	BypassGetQuest = function(self)
		local entry = self.app.farm:questForLevel()
		if entry then
			self.app.remotes:startQuest(entry.quest, entry.part)
		end
	end,
	BypassTP = function(self)
		local entry = self.app.farm:questForLevel()
		if entry and entry.mob then
			for _, mob in ipairs(Services.enemies()) do
				if string.find(mob.Name, entry.mob, 1, true) then
					local origin = Services.originOf(mob)
					if origin then
						self.app.movement:teleportTo(origin + Vector3.new(0, 4, 0))
					end
					return
				end
			end
		end
	end,
	AutoAfkJoinBossRaid = function(self)
		self.app.raids:loop()
	end,
	AutoAfkJoinCastleRaid = function(self)
		self.app.remotes:invoke("CommF", "teleport", "Castle on the Sea")
	end,
	AutoAfkJoinEliteHunter = function(self)
		self.app.remotes:invoke("CommF", "EliteHunter")
	end,
	AutoAfkJoinFactoryRaid = function(self)
		self.app.remotes:invoke("CommF", "teleport", "Factory")
	end,
	AutoLoadScriptonLoad = function(self)
		self.app.state:record("loaded hook acknowledged")
	end,
	DisableNotifications = function(self)
		self.app.state.flags.muteNotifications = true
	end,
	RemoveAnimationFast = function(self)
		local character = Services.character()
		if not character then
			return
		end
		local humanoid = Services.humanoid()
		local animator = character:FindFirstChildOfClass("Animator")
		if not animator and humanoid then
			animator = humanoid:FindFirstChildOfClass("Animator")
		end
		if animator then
			local ok, tracks = pcall(function()
				return animator:GetPlayingAnimationTracks()
			end)
			if ok and type(tracks) == "table" then
				for _, track in ipairs(tracks) do
					pcall(function()
						track:Stop(0)
					end)
				end
			end
		end
	end,
	StopHopChestIfChalice = function(self)
		local inventory = self.app.inventory
		local found = inventory.hasItem and inventory:hasItem("Chalice")
		if found then
			self.app.state:set("AutoHopChest", false)
		end
	end,
	BringMonster = function(self)
		self.app.combat:bringMobs()
	end,
	AutoAwaken = function(self)
		return self.app.awakenings:loop()
	end,
	AutoActivateObservationHaki = function(self)
		return self.app.abilities:haki()
	end,
	AutoFarmObservation = function(self)
		local entry = self.app.farm:questForLevel()
		if entry and entry.mob then
			for _, mob in ipairs(Services.enemies()) do
				if string.find(mob.Name, entry.mob, 1, true) then
					self.app.combat:fight(mob)
					return
				end
			end
		end
	end,
	AutoBerrySafe = function(self)
		local berries = self.app.farm:berriesNearby()
		if berries > 0 then
			for _, berry in ipairs((Services.Workspace:FindFirstChild("Berries") or { GetChildren = function() return {} end }):GetChildren()) do
				local origin = Services.originOf(berry) or (berry:IsA("BasePart") and berry.Position)
				if origin and Services.distanceTo(origin) < 500 then
					self.app.movement:tweenTo(origin, 320)
					return
				end
			end
		end
	end,
	AutoFullyPullLever = function(self)
		for _, model in ipairs(Services.Workspace:GetDescendants()) do
			if model:IsA("ProximityPrompt") and string.find(string.lower(model.ActionText or ""), "pull", 1, true) then
				pcall(function()
					fireproximityprompt(model)
				end)
				return
			end
		end
		self.app.remotes:invoke("CommF", "Lever", "Pull")
	end,
	AutoLookMoon = function(self)
		local moon = Services.Lighting:FindFirstChild("Moon") or Services.Workspace:FindFirstChild("Moon")
		local position = moon and (Services.originOf(moon) or (moon:IsA("BasePart") and moon.Position))
		if position then
			self.app.combat:aimAt(position)
		end
	end,
	AutoOpenColorsTask = function(self)
		self.app.remotes:invoke("CommF", "HakiColors", "Open")
		self:record("haki colours opened")
	end,
	FruitCheck = function(self)
		self:checkFruitSpawns()
	end,
	AutoPurpleBelt = function(self)
		self.app.remotes:invoke("CommF", "BuyItem", "Purple Belt")
	end,
	AutoWhiteBelt = function(self)
		self.app.remotes:invoke("CommF", "BuyItem", "White Belt")
	end,
	AutoUpgradeDragonTalon = function(self)
		self.app.remotes:invoke("CommF", "Upgrade", "Dragon Talon")
	end,
	AutoUseRodSkill = function(self)
		local rod = self.app.fishing:equipRod()
		if rod then
			self.app.abilities:press(Enum.KeyCode.Z)
		end
	end,
	Auto_Random_Surprise = function(self)
		self:buyRandomMaterial()
	end,
	AutoRandomSurprise = function(self)
		self:buyRandomMaterial()
	end,
	Random_Auto = function(self)
		self.app.state:set("AutoRandomSurprise", true)
		self:buyRandomMaterial()
		self:record("random surprise armed")
	end,
	GetRainbowHaki = function(self)
		self.app.remotes:invoke("CommF", "HakiColors", "Rainbow")
		self:record("rainbow haki requested")
	end,
	RemoveObservationEffect = function(self)
		pcall(function()
			for _, child in ipairs(Services.Lighting:GetChildren()) do
				if child:IsA("ColorCorrectionEffect") then
					child.Enabled = false
				end
			end
		end)
	end,
	ResetPlayerdestroyboat = function(self)
		local character = Services.character()
		local boat = character and character:FindFirstChild("Boat")
		if boat then
			pcall(function()
				boat:Destroy()
			end)
		end
		self.app.shop:buyBoat()
	end,
	StartObsHop = function(self)
		if self.app.farm:berriesNearby() == 0 then
			self.app.movement:hopServer()
		end
	end,
	StopChest = function(self)
		self.app.state:set("AutoChest", false)
	end,
	StopHopEliteIfChalice = function(self)
		local inventory = self.app.inventory
		if inventory.hasItem and inventory:hasItem("Chalice") then
			self.app.state:set("AutoTaskEliteHunter", false)
		end
	end,
	TweenMGear = function(self)
		local position = self.app.state:get("GearPosition")
		if type(position) == "table" and position.Position then
			self.app.movement:tweenTo(position.Position, 320)
		end
	end,
	Tweenfruit = function(self)
		local fruit = self.app.farm:nearbyFruit(600)
		local origin = fruit and (Services.originOf(fruit) or (fruit:IsA("BasePart") and fruit.Position))
		if origin then
			self.app.movement:tweenTo(origin, 320)
		end
	end,
	DummyTraining = function(self)
		local dummy = Services.Workspace:FindFirstChild("Dummy", true)
		if dummy and Services.isAlive(dummy) then
			self.app.combat:fight(dummy, 60)
		end
	end,
	BuyGear = function(self)
		self.app.remotes:invoke("CommF", "BuyItem", self.app.state:get("SelectGear") or "Gear")
	end,
	BuyLegendSword = function(self)
		for _, name in ipairs(Data.LegendarySwordNames or {}) do
			self.app.remotes:invoke("CommF", "BuyItem", name)
			return
		end
	end,
	BuyTTK = function(self)
		self.app.remotes:invoke("CommF", "BuyItem", "True Triple Katana")
	end,
	ReduceEffects = function(self)
		self.app.state.flags.reduceEffects = true
	end,
}

function Features.new(app)
	local self = setmetatable({}, Features)
	self.app = app
	self.lastStep = {}
	self.unhandled = {}
	self.runs = 0
	return self
end

function Features:checkFruitSpawns()
	local folder = Services.Workspace:FindFirstChild("Fruits") or Services.Workspace:FindFirstChild("_Fruits")
	if not folder then
		return false
	end
	local current = {}
	local fresh = {}
	for _, child in ipairs(folder:GetChildren()) do
		local position = child.Position
		local key = child.Name .. "@" .. tostring(math.floor(position and position.X or 0))
		current[key] = true
		if not (self.seenFruits and self.seenFruits[key]) then
			fresh[#fresh + 1] = child.Name
		end
	end
	self.seenFruits = current
	if #fresh == 0 then
		return false
	end
	Services.notify("fruit spawned: " .. table.concat(fresh, ", "))
	self:record("fruit spawned: " .. table.concat(fresh, ", "))
	return true
end

function Features:buyRandomMaterial()
	local targets = self:materialTargets()
	if #targets == 0 then
		return false
	end
	local choice = targets[math.random(1, #targets)]
	local ok = self.app.remotes:invoke("CommF", "BuyItem", choice)
	self:record("bought random material " .. tostring(choice))
	return ok ~= nil
end

function Features:materialTargets()
	local names = {}
	for _, entry in ipairs(Data.Materials or {}) do
		if type(entry) == "table" then
			names[#names + 1] = entry[1] or entry.Name or entry.Material
		elseif type(entry) == "string" then
			names[#names + 1] = entry
		end
	end
	for _, entry in ipairs(Data.MaterialEnemies or {}) do
		local name = type(entry) == "table" and (entry[1] or entry.Name) or entry
		if name then
			names[#names + 1] = name
		end
	end
	return names
end

function Features:zones()
	local names = {}
	for _, entry in ipairs(Data.ZoneList or {}) do
		names[#names + 1] = type(entry) == "table" and entry[1] or entry
	end
	for name in pairs(Data.PortalLocations or {}) do
		names[#names + 1] = name
	end
	return names
end

function Features:dracoStep()
	local sequence = Data.DracoSequence or {}
	local index = self.dracoIndex or 1
	local step = sequence[index]
	if not step then
		self.dracoIndex = 1
		return false
	end
	if type(step) == "table" and step[1] then
		self.app.remotes:invoke("CommF", step[1], step[2])
	elseif type(step) == "string" then
		self.app.remotes:invoke("CommF", step)
	end
	self.dracoIndex = index + 1
	return true
end

function Features:record(message)
	if self.app and self.app.state then
		self.app.state:record(message)
	end
	return message
end

function Features:tint(color, name)
	local existing = Services.Lighting:FindFirstChild(name)
	if not existing then
		existing = Instance.new("ColorCorrectionEffect")
		existing.Name = name
		existing.Parent = Services.Lighting
	end
	existing.TintColor = color
end

function Features:dodge(names)
	local root = Services.rootPart()
	if not root then
		return
	end
	for _, name in ipairs(names) do
		local model = Services.Workspace:FindFirstChild(name, true)
		if model and Services.isAlive(model) then
			local origin = Services.originOf(model)
			if origin and Services.distanceTo(origin) < 60 then
				self.app.movement:dashTo(root.Position + (root.Position - origin).Unit * 80)
				return
			end
		end
	end
end

function Features:runTarget(key, entry)
	if entry.Island and not self.movedToIsland then
		local position = self.app.farm:islandPosition(entry.Island)
		if position and Services.distanceTo(position) > 150 then
			self.app.movement:tweenTo(position, 360)
			return true
		end
	end
	if entry.Quest then
		local result = self.app.remotes:invoke("CommF", entry.Quest)
		if result ~= nil then
			return true
		end
	end
	if entry.Item then
		local position = entry.Island and self.app.farm:islandPosition(entry.Island)
		if position then
			for _, model in ipairs(Services.Workspace:GetDescendants()) do
				if string.find(model.Name, entry.Item, 1, true) then
					local origin = Services.originOf(model) or (model:IsA("BasePart") and model.Position)
					if origin and Services.distanceTo(origin) < 400 then
						self.app.movement:tweenTo(origin, 320)
						local prompt = model:FindFirstChildWhichIsA("ProximityPrompt", true)
						if prompt then
							pcall(function()
								fireproximityprompt(prompt)
							end)
						end
						return true
					end
				end
			end
		end
	end
	return false
end

function Features:step()
	self.runs = self.runs + 1
	local values = self.app.state.values
	local now = os.clock()
	for key, value in pairs(values) do
		if value == true then
			local handler = SELF_HANDLERS[key]
			local target = TARGETS[key]
			if handler or target then
				local last = self.lastStep[key] or 0
				local interval = (key == "AntiAFK" or key == "AutoCleanMemory") and 30 or 0.6
				if now - last >= interval then
					self.lastStep[key] = now
					local fn = handler and function()
						return handler(self)
					end or function()
						return self:runTarget(key, target)
					end
					local ok = pcall(fn)
					if not ok then
						self.failures = self.failures or {}
						self.failures[key] = (self.failures[key] or 0) + 1
					end
				end
			elseif self:isFeatureKey(key) then
				self.unhandled[key] = true
			end
		end
	end
	return true
end

local HANDLED_ELSEWHERE = {
	AutoAttack = true, AutoAttackGun = true, AutoFarmLevel = true, AutoChest = true,
	AutoFarmBoss = true, AutoSkill = true, AutoHaki = true, AutoStats = true,
	AutoMasterySwords = true, AutoFarmPirateRaid = true, AutoFactoryRaid = true,
	AutoFindMirageIsland = true, AutoTeleportMirage = true, AutoFindKitsuneIsland = true,
	AutoTeleportKitsune = true, AutoCollectPumpkin = true, AutoTrickOrTreat = true,
	AutoSeaBeast = true, AutoGetAnglerQuest = true, AutoSellFish = true,
	AutoRollFruit = true, AutoStoreFruit = true, AutoUnstoreBelowFruit = true,
	AutoBuyMelee = true, AutoBuyChip = true, AutoBuyTrinkets = true,
	AutoBuyEnchancementColor = true, SelectLegendarySword = true, OpenAwakenings = true,
	HopIfNoFruit = true, HopIfNoBerries = true, HopWhenAdmin = true, HopAfterChests = true,
	AutoSetSpawnPoint = true, AutoCompleteSecretQuests = true, AutoBartiloQuest = true,
	AutoTaskEliteHunter = true, AutoQuestBlaze = true, AutoSoulReaper = true,
	AutoCraftScrolls = true, AutoBoatSail = true, BoatProtect = true,
	AutoBuyNewBoatWhendies = true, LogToWebhook = true,
	ESPPlayer = true, ChestESP = true, FruitESP = true, ESPIsland = true,
	ESPMyBoat = true, ESP_Pumpkins = true, ESP_HalloweenBossesPortal = true,
	FastAttack = true, BringMobs = true, Sea1 = true, Sea2 = true, Sea3 = true,
	BuyBlackLeg = true, BuyDeathStep = true, BuyDragonTalon = true, BuyElectricClaw = true,
	BuyElectro = true, BuyFishmanKarate = true, BuyGodhuman = true, BuySanguineArt = true,
	BuySharkmanKarate = true, BuySuperhuman = true,
	ESPChest = true, ESP_Berries = true, ESP_CursedSnowman = true, ESP_RealFruits = true,
	AutoFarm = true, AutoSkills = true, MasteryFarm = true, AutoKillAllBosses = true,
	AutoHopChest = true, ProtectBoat = true, Auto_Fishing = true, QuestDebounce = true,
	Melee = true, Sword = true, Gun = true, Water = true, DemonFruit = true, Defense = true,
}

function Features:isFeatureKey(key)
	if HANDLED_ELSEWHERE[key] then
		return false
	end
	local parameters = {
		Delay = true, Time = true, Radius = true, Distance = true, Speed = true,
		Select = true, Selected = true, Mode = true, Webhook = true, JobID = true,
		Amount = true, Count = true, Level = true, Value = true, Keys = true,
		Pos = true, Y = true, PosY = true, BoatPosY = true, Team = true,
		Interval = true, Cap = true, Slider = true, Pid = true, Url = true,
	}
	for pattern in pairs(parameters) do
		if string.find(key, pattern, 1, true) then
			return false
		end
	end
	if string.find(key, "Disable", 1, true) or string.find(key, "Ignore", 1, true) then
		return false
	end
	return true
end

function Features:implemented()
	local list = {}
	for key in pairs(SELF_HANDLERS) do
		list[#list + 1] = key
	end
	for key in pairs(TARGETS) do
		list[#list + 1] = key
	end
	table.sort(list)
	return list
end

function Features:pending()
	local list = {}
	for key in pairs(self.unhandled) do
		list[#list + 1] = key
	end
	table.sort(list)
	return list
end

function Features:coverage()
	local enabled = self.app.state:enabledCount()
	return string.format("%d handlers, %d pending, %d enabled", #self:implemented(), #self:pending(), enabled)
end

function Features:report()
	local pending = self:pending()
	if #pending == 0 then
		return string.format("features: %d implemented, none pending", #self:implemented())
	end
	return string.format("features: %d implemented, %d pending (%s)", #self:implemented(), #pending, table.concat(pending, ", ", 1, math.min(#pending, 6)))
end

function Features:failureReport()
	local parts = {}
	for key, count in pairs(self.failures or {}) do
		parts[#parts + 1] = string.format("%s x%d", key, count)
	end
	table.sort(parts)
	return #parts == 0 and "no handler failures" or table.concat(parts, ", ")
end

return Features
end

__modules["fishing"] = function()
local Services = __require("services")
local Data = __require("data")

local Fishing = {}
Fishing.__index = Fishing

local SEA_BEASTS = { "Sea Beast", "Terror Shark", "Sea King", "Island Empress" }

function Fishing.new(state, remotes, movement, combat)
	local self = setmetatable({}, Fishing)
	self.state = state
	self.remotes = remotes
	self.movement = movement
	self.combat = combat
	self.rodName = "Fishing Rod"
	self.casting = false
	return self
end

function Fishing:npcFolder()
	local npcs = Services.Workspace:FindFirstChild("NPCs")
	if not npcs then
		return nil
	end
	for _, child in ipairs(npcs:GetChildren()) do
		if string.find(child.Name, "Fishing", 1, true) or string.find(child.Name, "Angler", 1, true) then
			return child
		end
	end
	return nil
end

function Fishing:npcPosition()
	local npc = self:npcFolder()
	if not npc then
		return nil
	end
	return Services.originOf(npc) or (npc:IsA("BasePart") and npc.Position) or nil
end

function Fishing:bestRod()
	local list = Data.RodsList or {}
	local chosen = self.state:get("SelectedRod")
	if type(chosen) == "string" then
		return chosen
	end
	return list[#list] or self.rodName
end

function Fishing:bestBait()
	local list = Data.BaitsList or {}
	local chosen = self.state:get("SelectedBait")
	if type(chosen) == "string" then
		return chosen
	end
	return list[#list]
end

function Fishing:craftBait()
	local bait = self:bestBait()
	if not bait then
		return false
	end
	self.remotes:invoke("CommF", "Craft", bait)
	self.state:record("crafted bait " .. bait)
	return true
end

function Fishing:equipRod()
	local character = Services.character()
	local backpack = Services.LocalPlayer:FindFirstChild("Backpack")
	local rodName = self:bestRod()
	local rod = (character and character:FindFirstChild(rodName))
		or (backpack and backpack:FindFirstChild(rodName))
	if not rod then
		for _, tool in ipairs((backpack and backpack:GetChildren()) or {}) do
			if tool:IsA("Tool") and string.find(tool.Name, "Rod", 1, true) then
				rod = tool
				break
			end
		end
	end
	if not rod then
		return nil
	end
	local humanoid = Services.humanoid()
	if humanoid then
		pcall(function()
			humanoid:EquipTool(rod)
		end)
	end
	return rod
end

function Fishing:waterNearby(radius)
	local root = Services.rootPart()
	if not root then
		return nil
	end
	local limit = radius or 70
	for _, child in ipairs(Services.Workspace:GetChildren()) do
		if child:IsA("BasePart") and (string.find(child.Name, "Water", 1, true) or string.find(child.Name, "Sea", 1, true)) then
			local distance = (child.Position - root.Position).Magnitude
			if distance <= limit then
				return child
			end
		end
	end
	return nil
end

function Fishing:cast()
	if self.casting then
		return false
	end
	self.casting = true
	local rod = self:equipRod()
	if not rod then
		self.casting = false
		return false
	end
	local water = self:waterNearby()
	if water then
		self.movement:tweenTo(water.Position + Vector3.new(0, 12, 0), 240)
	end
	local activated = false
	for _, descendant in ipairs(rod:GetDescendants()) do
		if descendant:IsA("ProximityPrompt") or descendant:IsA("ClickDetector") then
			pcall(function()
				if descendant:IsA("ProximityPrompt") then
					fireproximityprompt(descendant)
				else
					fireclickdetector(descendant)
				end
			end)
			activated = true
			break
		end
	end
	if not activated then
		self.remotes:fire("CommF", "Fishing", "Cast")
	end
	self.state:record("cast the fishing rod")
	self.casting = false
	return true
end

function Fishing:waitForBite(timeout)
	local started = os.clock()
	local limit = timeout or 20
	local character = Services.character()
	while os.clock() - started < limit do
		local tool = character and character:FindFirstChildOfClass("Tool")
		if tool and string.find(tool.Name, "Rod", 1, true) then
			for _, track in ipairs(tool:GetChildren()) do
				if track:IsA("StringValue") and string.find(track.Name, "Bite", 1, true) then
					return true
				end
			end
		end
		if not Services.alive() then
			return false
		end
		task.wait(0.3)
	end
	return false
end

function Fishing:reel()
	local rod = self:equipRod()
	if not rod then
		return false
	end
	local virtualUser = Services.VirtualUser
	return pcall(function()
		virtualUser:CaptureController()
		virtualUser:ClickButton1(Vector2.new(0, 0))
	end)
end

function Fishing:catchLoop()
	if not self.state:enabled("AutoGetAnglerQuest") then
		return false
	end
	self:cast()
	if self:waitForBite() then
		self:reel()
		self.state:increment("fishes")
		return true
	end
	return false
end

function Fishing:sellAll()
	local position = self:npcPosition()
	if position then
		self.movement:tweenTo(position, 280)
		task.wait(0.6)
	end
	self.remotes:invoke("CommF", "FishingNPC", "Sell")
	self.state:record("sold the fishing haul")
	return true
end

function Fishing:seaBeasts()
	local found = {}
	for _, child in ipairs(Services.Workspace:GetChildren()) do
		if child:IsA("Model") and Services.isAlive(child) then
			for _, name in ipairs(SEA_BEASTS) do
				if string.find(child.Name, name, 1, true) then
					found[#found + 1] = child
					break
				end
			end
		end
	end
	return found
end

function Fishing:defendLoop()
	local beasts = self:seaBeasts()
	if #beasts == 0 then
		return false
	end
	local root = Services.rootPart()
	for _, beast in ipairs(beasts) do
		local origin = Services.originOf(beast)
		if origin and Services.distanceTo(origin) < 220 then
			self.combat:fight(beast, 120)
			if root then
				self.state:record("fighting " .. beast.Name)
			end
			return true
		end
	end
	return false
end

return Fishing
end

__modules["funcs"] = function()
local FuncsModule = {}

function FuncsModule.Init(Context)
	Context = Context or {}
	local Settings = Context.Settings or (getgenv and getgenv().Settings) or _G.Settings or {}
	local Module = Context.Module or (getgenv and getgenv().Module) or _G.Module or {}
	local Tween = Context.Tween or (Module and Module.TweenManager)

	local Funcs = {}

	function Funcs:CreateToggle(Section, Label, Key, Default, Options)
		Options = Options or {}
		if Options.global then Settings[Key] = Default end
		Module.FunctionDisplayNames = Module.FunctionDisplayNames or {}
		Module.FunctionDisplayNames[Key] = Label
		local SaveKey = (Options.save ~= false) and Key or nil
		return Section:addToggle(Label, Default, function(Value)
			if Options.global then Settings[Key] = Value end
			Settings[Key] = Value
			if Value then
				if Module.Functions and Module.Functions[Key] and Module.Functions[Key].Start then
					Module.Functions[Key].Start()
				end
				if Module.Loops and Module.Loops[Key] and Module.Loops[Key].Start then
					Module.Loops[Key].Start()
				end
			else
				if Module.Functions and Module.Functions[Key] and Module.Functions[Key].Stop then
					Module.Functions[Key].Stop()
				elseif Module.Functions and Module.Functions[Key] then
					Module.Functions[Key].Running = false
				end
				if Module.Loops and Module.Loops[Key] and Module.Loops[Key].Stop then
					Module.Loops[Key].Stop()
				elseif Module.Loops and Module.Loops[Key] then
					Module.Loops[Key].Running = false
				end
				if Module.ActiveFunction == Key then
					Module.ActiveFunction = nil
				end
				if Options.stop ~= false then
					if Tween and Tween.StopTween then
						Tween:StopTween()
					end
					if not (Settings.AutoSharkAnchor or Settings.AutoFindLeviatan or Settings.AutoSailbacktoTiki or Settings.AutoSail) then
						if Tween and Tween.StopBoatTween then
							Tween:StopBoatTween()
						end
					end
				end
			end
			if type(Options.callback) == "function" then
				Options.callback(Value)
			end
		end, Options.locked, Options.description, SaveKey)
	end

	function Funcs:CreateDropdown(Section, Name, Key, Default, Options, Config, MultiMode)
		Config = Config or {}
		if Config.global then Settings[Key] = Default end
		local SaveKey = (Config.save ~= false) and Key or nil
		return Section:addDropdown(Name, Default, Options, function(Value)
			if Config.global then Settings[Key] = Value end
			Settings[Key] = Value
			if type(Config.callback) == "function" then
				Config.callback(Value)
			end
		end, Config.locked, MultiMode, SaveKey)
	end

	function Funcs:CreateSlider(Section, Label, Key, Min, Max, Default, Options)
		Options = Options or {}
		if Options.global then Settings[Key] = Default end
		local SaveKey = (Options.save ~= false) and Key or nil
		return Section:addSlider(Label, Min, Max, Default, function(Value)
			if Options.global then Settings[Key] = Value end
			Settings[Key] = Value
			if type(Options.callback) == "function" then
				Options.callback(Value)
			end
		end, Options.locked, Options.step, SaveKey)
	end

	function Funcs:CreateTextbox(Section, Label, Key, Options)
		Options = Options or {}
		if Options.global then Settings[Key] = Options.default or "" end
		local SaveKey = (Options.save ~= false) and Key or nil
		return Section:addTextbox(Label, function(Value)
			if Options.global then Settings[Key] = Value end
			Settings[Key] = Value
			if type(Options.callback) == "function" then
				Options.callback(Value)
			end
		end, Options.confirmText, SaveKey)
	end

	return Funcs
end

setmetatable(FuncsModule, {
	__call = function(_, Context)
		return FuncsModule.Init(Context)
	end
})

if getgenv then getgenv().FuncsModule = FuncsModule end
_G.FuncsModule = FuncsModule

return FuncsModule
end

__modules["humanize"] = function()
local Services = __require("services")

local Humanize = {}
Humanize.__index = Humanize

local ADMINS = { "Admin", "Owner", "Moderator", "Mod" }
local BASE_DELAY = 0.09

function Humanize.new(state, movement, remotes)
	local self = setmetatable({}, Humanize)
	self.state = state
	self.movement = movement
	self.remotes = remotes
	self.enabled = true
	self.budget = 12
	self.calls = {}
	self.lastCamera = 0
	return self
end

function Humanize:gaussian()
	local first = math.random()
	local second = math.random()
	local value = math.sqrt(-2 * math.log(first + 1e-9)) * math.cos(2 * math.pi * second)
	return math.clamp(value / 3, -1, 1)
end

function Humanize:delay(base)
	local spread = self:gaussian() * BASE_DELAY
	return math.max(0.02, (base or 0.15) + spread)
end

function Humanize:reaction()
	local value = 0.18 + math.random() * 0.22 + self:gaussian() * 0.05
	return math.max(0.08, value)
end

function Humanize:pause(minimum, maximum)
	local low = minimum or 0.6
	local high = maximum or 2.4
	return low + math.random() * (high - low)
end

function Humanize:canCall(key)
	local now = os.clock()
	local entry = self.calls[key]
	if not entry then
		self.calls[key] = { count = 1, window = now }
		return true
	end
	if now - entry.window > 1 then
		entry.count = 0
		entry.window = now
	end
	if entry.count >= self.budget then
		return false
	end
	entry.count = entry.count + 1
	return true
end

function Humanize:smoothCamera(target)
	if type(target) ~= "table" and typeof(target) ~= "Vector3" then
		return false
	end
	if os.clock() - self.lastCamera < 0.05 then
		return false
	end
	self.lastCamera = os.clock()
	local camera = Services.Workspace.CurrentCamera
	if not camera or not camera.CFrame then
		return false
	end
	local ok = pcall(function()
		local goal = CFrame.new(camera.CFrame.Position, target)
		camera.CFrame = camera.CFrame:Lerp(goal, 0.35)
	end)
	return ok
end

function Humanize:microMove()
	if math.random() > 0.35 then
		return false
	end
	local humanoid = Services.humanoid()
	if not humanoid or not Services.alive() then
		return false
	end
	local position = Services.position()
	local offset = Vector3.new((math.random() - 0.5) * 6, 0, (math.random() - 0.5) * 6)
	humanoid:MoveTo(position + offset)
	return true
end

function Humanize:adminNearby()
	for _, player in ipairs(Services.Players:GetPlayers()) do
		if player ~= Services.LocalPlayer then
			for _, tag in ipairs(ADMINS) do
				if string.find(player.Name, tag, 1, true) or string.find(player.DisplayName, tag, 1, true) then
					return player
				end
			end
		end
	end
	return nil
end

function Humanize:safetyLoop()
	if not self.state:enabled("HopWhenAdmin") then
		return false
	end
	local admin = self:adminNearby()
	if admin then
		self.state:record("admin detected: " .. admin.Name .. ", hopping")
		self.movement:hopServer()
		return true
	end
	return false
end

function Humanize:keepAlive()
	local virtualUser = Services.VirtualUser
	pcall(function()
		virtualUser:CaptureController()
		virtualUser:ClickButton2(Vector2.new(0, 0))
	end)
end

function Humanize:loop()
	if not self.enabled then
		return false
	end
	if math.random() < 0.12 then
		pcall(function()
			self:microMove()
		end)
	end
	if self.state.flags.farming then
		local target = nil
		if self.app and self.app.combat and self.app.combat.target then
			target = Services.originOf(self.app.combat.target)
		end
		if target then
			self:smoothCamera(target)
		end
	end
	return true
end

function Humanize:profile()
	return string.format("budget %d/s, delay %.2fs, reaction %.2fs", self.budget, self:delay(0.15), self:reaction())
end

return Humanize
end

__modules["inventory"] = function()
local Services = __require("services")
local Data = __require("data")

local Inventory = {}
Inventory.__index = Inventory

local RARITY_ORDER = {
	"Common", "Uncommon", "Rare", "Legendary", "Mythical", "Mythical Fruit", "Secret",
}

function Inventory.new(state, remotes, movement, combat)
	local self = setmetatable({}, Inventory)
	self.state = state
	self.remotes = remotes
	self.movement = movement
	self.combat = combat
	self.fruits = {}
	self.lastCheck = 0
	return self
end

function Inventory:backpack()
	return Services.LocalPlayer and Services.LocalPlayer:FindFirstChild("Backpack")
end

function Inventory:tools()
	local list = {}
	local backpack = self:backpack()
	if not backpack then
		return list
	end
	for _, item in ipairs(backpack:GetChildren()) do
		if item:IsA("Tool") then
			list[#list + 1] = item
		end
	end
	return list
end

function Inventory:fruitsInBackpack()
	local list = {}
	for _, tool in ipairs(self:tools()) do
		if string.find(tool.Name, "Fruit", 1, true) or tool:GetAttribute("Fruit") then
			list[#list + 1] = tool
		end
	end
	return list
end

function Inventory:rarityOf(fruitName)
	local data = self.remotes:invoke("CommF", "GetAllItemValues")
	if type(data) ~= "table" then
		return "Common"
	end
	local value = data[fruitName]
	if type(value) ~= "number" then
		return "Common"
	end
	if value >= 1000000 then
		return "Secret"
	elseif value >= 250000 then
		return "Mythical"
	elseif value >= 100000 then
		return "Legendary"
	elseif value >= 25000 then
		return "Rare"
	elseif value >= 5000 then
		return "Uncommon"
	end
	return "Common"
end

function Inventory:storeFruit(fruitTool)
	if not fruitTool then
		return false
	end
	local ok = self.remotes:invoke("CommF", "StoreFruit", fruitTool.Name)
	if ok then
		self.state:record("stored fruit " .. fruitTool.Name)
	end
	return ok ~= nil
end

function Inventory:unstoreBelow(threshold)
	local data = self.remotes:invoke("CommF", "GetAllItemValues")
	if type(data) ~= "table" then
		return false
	end
	for _, fruit in ipairs(self:fruitsInBackpack()) do
		local value = data[fruit.Name] or 0
		if value < threshold then
			return self:storeFruit(fruit)
		end
	end
	return false
end

function Inventory:rollFruit()
	local ok = self.remotes:invoke("CommF", "RollFruit")
	if ok then
		self.state:increment("rolls")
		self.state:record("rolled a fruit")
	end
	return ok ~= nil
end

function Inventory:fruitLoop()
	if os.clock() - self.lastCheck < 2 then
		return false
	end
	self.lastCheck = os.clock()
	if self.state:enabled("AutoRollFruit") then
		return self:rollFruit()
	end
	if self.state:enabled("AutoStoreFruit") then
		local fruits = self:fruitsInBackpack()
		if #fruits > 0 then
			return self:storeFruit(fruits[1])
		end
	end
	if self.state:enabled("AutoUnstoreBelowFruit") then
		return self:unstoreBelow(100000)
	end
	return false
end

function Inventory:statPoints()
	local data = Services.LocalPlayer and Services.LocalPlayer:FindFirstChild("Data")
	local points = data and data:FindFirstChild("Points")
	return points and points.Value or 0
end

function Inventory:spendStat(stat, amount)
	if self:statPoints() <= 0 then
		return false
	end
	local ok = self.remotes:invoke("CommF", "SpendPoint", stat, amount or 1)
	if ok then
		self.state:increment("statPoints", amount or 1)
	end
	return ok ~= nil
end

function Inventory:statsLoop()
	if not self.state:enabled("AutoStats") then
		return false
	end
	local order = self.state.config.statOrder
	local target = self.state:get("StatTarget") or order[1]
	local amount = 1
	local cap = self.state:get("PointsSlider") or 100
	while self:statPoints() > 0 and amount <= cap do
		if not self:spendStat(target, amount) then
			break
		end
		amount = amount + 1
	end
	return true
end

function Inventory:swordTargets()
	local names = {}
	for _, name in ipairs(Data.LegendarySwordNames or {}) do
		names[#names + 1] = name
	end
	for _, name in ipairs(Data.SwordList or {}) do
		names[#names + 1] = name
	end
	if #names == 0 then
		for name in pairs(Data.SwordData or {}) do
			names[#names + 1] = name
		end
	end
	return names
end

function Inventory:equipSwordForMastery()
	for _, name in ipairs(self:swordTargets()) do
		local tool = self.combat:equip(name)
		if tool then
			return tool
		end
	end
	return self.combat:equipBestSword()
end

function Inventory:masteryLoop()
	if not self.state:enabled("AutoMasterySwords") then
		return false
	end
	local target = self.combat:nearestTarget(120)
	if not target then
		return false
	end
	local tool = self:equipSwordForMastery() or self.combat:equipBestMelee()
	if not tool then
		return false
	end
	self.combat:fight(target, 40)
	return true
end

function Inventory:report()
	local counts = {}
	for _, fruit in ipairs(self:fruitsInBackpack()) do
		local rarity = self:rarityOf(fruit.Name)
		counts[rarity] = (counts[rarity] or 0) + 1
	end
	local parts = {}
	for _, rarity in ipairs(RARITY_ORDER) do
		if counts[rarity] then
			parts[#parts + 1] = string.format("%s=%d", rarity, counts[rarity])
		end
	end
	if #parts == 0 then
		return "inventory: no fruits"
	end
	return "inventory: " .. table.concat(parts, " ")
end

return Inventory
end

__modules["islands"] = function()
local Services = __require("services")

local Islands = {}
Islands.__index = Islands

local MIRAGE_MODEL = "MysticIsland"
local MIRAGE_ALIASES = { "Mirage Island", "MirageIsland", "MysticIsland" }
local KITSUNE_ALIASES = { "Kitsune Island", "Kitsune-Kitsune", "KitsuneIsland" }
local RARE_ISLANDS = {
	{ Name = "Prehistoric Island", Aliases = { "Prehistoric Island", "PrehistoricIsland" }, Setting = "AutoFindPrehistoricIsland" },
	{ Name = "Indra Island", Aliases = { "IndraIsland", "Indra Island" }, Setting = "AutoFindPrehistoricIsland" },
}

function Islands.new(state, remotes, movement, esp)
	local self = setmetatable({}, Islands)
	self.state = state
	self.remotes = remotes
	self.movement = movement
	self.esp = esp
	self.found = {}
	self.lastScan = 0
	self.lastPing = 0
	self.scan = { mirage = false, kitsune = false, rare = nil }
	return self
end

function Islands:holders()
	local holders = { Services.Workspace }
	local map = Services.Workspace:FindFirstChild("Map")
	if map then
		table.insert(holders, map)
		local active = map:FindFirstChild("ActiveIslands")
		if active then
			table.insert(holders, active)
		end
	end
	for _, name in ipairs({ "ActiveIslands", "IslandChunks" }) do
		local folder = Services.Workspace:FindFirstChild(name)
		if folder then
			table.insert(holders, folder)
		end
	end
	return holders
end

function Islands:search(aliases)
	for _, holder in ipairs(self:holders()) do
		if holder then
			for _, alias in ipairs(aliases) do
				local match = holder:FindFirstChild(alias)
				if match then
					return match
				end
			end
			for _, child in ipairs(holder:GetChildren()) do
				for _, alias in ipairs(aliases) do
					if string.find(child.Name, alias, 1, true) then
						return child
					end
				end
			end
		end
	end
	return nil
end

function Islands:originOf(instance)
	return Services.originOf(instance) or (instance:IsA("BasePart") and instance.Position) or nil
end

function Islands:scanOnce()
	self.scan.mirage = self:search(MIRAGE_ALIASES) or self:search({ MIRAGE_MODEL })
	self.scan.kitsune = self:search(KITSUNE_ALIASES)
	self.scan.rare = nil
	for _, entry in ipairs(RARE_ISLANDS) do
		local found = self:search(entry.Aliases)
		if found then
			self.scan.rare = { entry = entry, instance = found }
			break
		end
	end
	self.lastScan = os.clock()
	return self.scan
end

function Islands:ping(kind, position)
	if os.clock() - self.lastPing < 20 then
		return false
	end
	self.lastPing = os.clock()
	local message = string.format("%s spawned at %s", kind, tostring(position))
	self.state:record(message)
	Services.notify(kind .. " spawned", 8)
	if self.state:enabled("LogToWebhook") then
		self.state:enqueueWebhook(message)
	end
	return true
end

function Islands:travel(instance)
	local origin = self:originOf(instance)
	if not origin then
		return false
	end
	if Services.distanceTo(origin) > 500 then
		return self.movement:tweenTo(origin, 340)
	end
	self.movement:dashTo(origin)
	return true
end

function Islands:mirageLoop()
	if not self.state:enabled("AutoFindMirageIsland") then
		return false
	end
	local mirage = self.scan.mirage or self:scanOnce().mirage
	if not mirage then
		if self.state:enabled("AutoTeleportMirage") and self.state:enabled("HopIfNoFruit") then
			self.movement:hopServer()
		end
		return false
	end
	self.found.mirage = os.clock()
	if self.state:enabled("AutoTeleportMirage") then
		self:ping("Mirage Island", self:originOf(mirage))
		return self:travel(mirage)
	end
	self:ping("Mirage Island", self:originOf(mirage))
	return true
end

function Islands:kitsuneLoop()
	if not self.state:enabled("AutoFindKitsuneIsland") then
		return false
	end
	local kitsune = self.scan.kitsune or self:scanOnce().kitsune
	if not kitsune then
		return false
	end
	self.found.kitsune = os.clock()
	self:ping("Kitsune Island", self:originOf(kitsune))
	if self.state:enabled("AutoTeleportKitsune") then
		return self:travel(kitsune)
	end
	return true
end

function Islands:rareLoop()
	local rare = self.scan.rare or self:scanOnce().rare
	if not rare then
		return false
	end
	self:ping(rare.entry.Name, self:originOf(rare.instance))
	return self:travel(rare.instance)
end

function Islands:hopFor(kind)
	local started = os.clock()
	while os.clock() - started < 30 do
		local scan = self:scanOnce()
		local target = kind == "mirage" and scan.mirage or scan.kitsune
		if target then
			return target
		end
		if not self.movement:hopServer() then
			break
		end
		task.wait(6)
	end
	return nil
end

function Islands:loop()
	if os.clock() - self.lastScan > 3 then
		self:scanOnce()
	end
	if self:mirageLoop() then
		return true
	end
	if self:kitsuneLoop() then
		return true
	end
	return self:rareLoop()
end

function Islands:report()
	local parts = {}
	for _, kind in ipairs({ "mirage", "kitsune" }) do
		local seen = self.found[kind]
		parts[#parts + 1] = string.format("%s:%s", kind, seen and string.format("%ds ago", math.floor(os.clock() - seen)) or "not seen")
	end
	if self.scan.rare then
		parts[#parts + 1] = "rare:" .. self.scan.rare.entry.Name
	end
	return table.concat(parts, " ")
end

return Islands
end

__modules["library"] = function()
    return BridgeLibrary
end

__modules["module"] = function()
local Services = __require("services")

local Module = {}

Module.Functions = {}
Module.Loops = {}
Module.FunctionDisplayNames = {}
Module.ActiveFunction = nil
Module.TweenManager = nil
Module._TravelToggle = nil
Module._ServerInfo = nil
Module._FindPrehistoricIsland = nil
Module._FindLeviathan = nil
Module._BlueMoonState = nil
Module._AutoTrialDracoToggle = nil
Module._AutoRaidToggle = nil
Module._ActiveIslands = nil

local app = nil

function Module.bind(instance)
	app = instance
	return Module
end

function Module.register(key, start, stop)
	Module.Functions[key] = { Start = start, Stop = stop, Running = false }
	return Module.Functions[key]
end

function Module.registerLoop(key, start, stop)
	Module.Loops[key] = { Start = start, Stop = stop, Running = false }
	return Module.Loops[key]
end

function Module.IsMultiFunction(key)
	local entry = Module.Functions[key]
	return entry ~= nil and entry.Multi == true
end

function Module.GetEnabledFunctionNames()
	local names = {}
	if not app then
		return names
	end
	for key, value in pairs(app.state.values) do
		if value == true then
			local display = Module.FunctionDisplayNames[key]
			table.insert(names, display or key)
		end
	end
	table.sort(names)
	return names
end

function Module.IsRunning(key)
	local entry = Module.Functions[key] or Module.Loops[key]
	if entry then
		return entry.Running == true
	end
	if app then
		return app.state:enabled(key)
	end
	return false
end

function Module.Set(key, value)
	if app then
		app.state:set(key, value)
	end
	local entry = Module.Functions[key] or Module.Loops[key]
	if entry then
		if value and entry.Start then
			pcall(entry.Start)
			entry.Running = true
		elseif not value and entry.Stop then
			pcall(entry.Stop)
			entry.Running = false
		end
	end
	return value
end

function Module.Get(key)
	if app then
		return app.state:get(key)
	end
	return nil
end

function Module.Toggle(key)
	return Module.Set(key, not Module.Get(key))
end

function Module.PlayerStatus()
	if not app then
		return "not loaded"
	end
	return string.format(
		"level %d | beli %d | health %d",
		Services.level(),
		Services.beli(),
		math.floor((Services.humanoid() and Services.humanoid().Health) or 0)
	)
end

function Module.ServerInfo()
	local players = Services.Players:GetPlayers()
	local count = 0
	for _ = 1, #players do
		count = count + 1
	end
	local ping = 0
	pcall(function()
		ping = math.floor(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue())
	end)
	return string.format("job %s | players %d | ping %d", tostring(game.JobId), count, ping)
end

function Module.EnabledCount()
	return #Module.GetEnabledFunctionNames()
end

return Module
end

__modules["movement"] = function()
local Services = __require("services")

local Movement = {}
Movement.__index = Movement

function Movement.new(state, remotes)
	local self = setmetatable({}, Movement)
	self.state = state
	self.remotes = remotes
	self.tween = nil
	return self
end

function Movement:isNear(position, radius)
	return Services.distanceTo(position) <= (radius or 4)
end

function Movement:stop()
	local humanoid = Services.humanoid()
	if humanoid then
		humanoid:MoveTo(Services.position())
	end
	self:cancelTween()
end

function Movement:cancelTween()
	if self.tween then
		pcall(function()
			self.tween:Cancel()
		end)
		self.tween = nil
	end
end

function Movement:walkTo(position, timeout)
	local humanoid = Services.humanoid()
	if not humanoid or not position then
		return false
	end
	self:cancelTween()
	humanoid:MoveTo(position)
	local started = os.clock()
	local limit = timeout or 8
	while os.clock() - started < limit do
		if not Services.alive() then
			return false
		end
		if self:isNear(position, 6) then
			humanoid:MoveTo(position)
			return true
		end
		task.wait(0.15)
	end
	return false
end

function Movement:tweenTo(position, speed)
	local root = Services.rootPart()
	if not root or not position then
		return false
	end
	self:cancelTween()
	local distance = (root.Position - position).Magnitude
	local duration = math.clamp(distance / (speed or 260), 0.12, 3)
	local goal = CFrame.new(position)
	self.tween = Services.TweenService:Create(root, TweenInfo.new(duration, Enum.EasingStyle.Linear), { CFrame = goal })
	self.tween:Play()
	self.tween.Completed:Wait()
	self.tween = nil
	return true
end

function Movement:dashTo(position, speed)
	local root = Services.rootPart()
	local humanoid = Services.humanoid()
	if not root or not humanoid or not position then
		return false
	end
	self:cancelTween()
	local direction = (position - root.Position)
	if direction.Magnitude < 1 then
		return true
	end
	direction = direction.Unit
	humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	local started = os.clock()
	while Services.distanceTo(position) > 4 and os.clock() - started < 0.8 do
		if not Services.alive() then
			return false
		end
		root.AssemblyLinearVelocity = direction * (speed or 320)
		task.wait(0.05)
	end
	root.AssemblyLinearVelocity = Vector3.zero
	humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	return true
end

function Movement:travelTo(position, useDash)
	if self.state:enabled("FastAttack") or useDash then
		if Services.distanceTo(position) < 420 then
			return self:dashTo(position)
		end
	end
	if Services.distanceTo(position) < 90 then
		return self:walkTo(position)
	end
	return self:tweenTo(position)
end

function Movement:teleportTo(position)
	local root = Services.rootPart()
	if not root or not position then
		return false
	end
	self:cancelTween()
	root.CFrame = CFrame.new(position)
	return true
end

function Movement:teleportToModel(model)
	local origin = Services.originOf(model)
	if origin then
		return self:teleportTo(origin + Vector3.new(0, 4, 0))
	end
	return false
end

function Movement:faceToward(position)
	local root = Services.rootPart()
	if root and position then
		local flat = Vector3.new(position.X, root.Position.Y, position.Z)
		if (flat - root.Position).Magnitude > 0.5 then
			root.CFrame = CFrame.lookAt(root.Position, flat)
		end
	end
end

function Movement:awaitRespawn(timeout)
	self.state.flags.awaitingRespawn = true
	local humanoid = Services.humanoid()
	if humanoid then
		humanoid.Died:Wait()
	end
	local started = os.clock()
	while not Services.alive() and os.clock() - started < (timeout or 12) do
		task.wait(0.4)
	end
	self.state.flags.awaitingRespawn = false
	return Services.alive()
end

function Movement:sailTo(position)
	local character = Services.character()
	local boat = character and character:FindFirstChild("Boat") or Services.Workspace:FindFirstChild("Boat")
	if boat then
		local seat = boat:FindFirstChild("VehicleSeat") or boat:FindFirstChildOfClass("VehicleSeat")
		if seat then
			return self:teleportTo(position)
		end
	end
	return self:tweenTo(position, 400)
end

function Movement:hopServer()
	if self.state.flags.hopping then
		return false
	end
	self.state.flags.hopping = true
	self.state:record("hopping to a new server")
	local ok = Services.serverHop()
	if not ok then
		self.state.flags.hopping = false
		Services.notify("no available server to hop to")
	end
	return ok
end

return Movement
end

__modules["pvp"] = function()
local Services = __require("services")

local Pvp = {}
Pvp.__index = Pvp

local SAFE_ZONES = { "Kingdom of Rose", "Port Town", "Starter Island", "Marine Ford" }
local TARGET_RANGE = 260

function Pvp.new(state, remotes, combat, movement, abilities)
	local self = setmetatable({}, Pvp)
	self.state = state
	self.remotes = remotes
	self.combat = combat
	self.movement = movement
	self.abilities = abilities
	self.target = nil
	self.kills = 0
	self.deaths = 0
	self.lastSwitch = 0
	return self
end

function Pvp:bounty(player)
	local leaderstats = player:FindFirstChild("leaderstats")
	local bounty = leaderstats and leaderstats:FindFirstChild("Bounty")
	if bounty then
		return bounty.Value
	end
	local data = player:FindFirstChild("Data")
	local value = data and data:FindFirstChild("Bounty")
	return value and value.Value or 0
end

function Pvp:inSafeZone()
	local root = Services.rootPart()
	if not root then
		return false
	end
	local map = Services.Workspace:FindFirstChild("Map")
	if not map then
		return false
	end
	for _, island in ipairs(map:GetChildren()) do
		for _, name in ipairs(SAFE_ZONES) do
			if string.find(island.Name, name, 1, true) then
				local origin = Services.originOf(island) or (island:IsA("BasePart") and island.Position)
				if origin and (origin - root.Position).Magnitude < 120 then
					return true
				end
			end
		end
	end
	return false
end

function Pvp:pickTarget(minimumBounty)
	local best, bestScore = nil, -math.huge
	for _, player in ipairs(Services.Players:GetPlayers()) do
		if player ~= Services.LocalPlayer and Services.isAlive(player.Character) then
			local bounty = self:bounty(player)
			local origin = Services.originOf(player.Character)
			if origin and bounty >= (minimumBounty or 0) then
				local distance = Services.distanceTo(origin)
				if distance <= TARGET_RANGE then
					local score = bounty - distance
					if score > bestScore then
						best, bestScore = player, score
					end
				end
			end
		end
	end
	return best
end

function Pvp:engage(player)
	if not player or not player.Character then
		return false
	end
	local origin = Services.originOf(player.Character)
	if not origin then
		return false
	end
	self.target = player
	self.combat:aimAt(origin)
	if Services.distanceTo(origin) > 40 then
		self.movement:dashTo(origin)
	end
	self.combat:attackOnce(player.Character)
	self.abilities:rotation(player.Character)
	return true
end

function Pvp:combatLog()
	if os.clock() - self.lastSwitch > 3 then
		return false
	end
	local target = self:pickTarget(0)
	if not target then
		self.target = nil
		return false
	end
	return self:engage(target)
end

function Pvp:loop()
	if not self.state:enabled("AutoAttack") then
		return false
	end
	if self:inSafeZone() then
		return false
	end
	local target = self:pickTarget(100000)
	if not target then
		return false
	end
	return self:engage(target)
end

function Pvp:onDeath()
	self.deaths = self.deaths + 1
	self.target = nil
	self.state:record("died in pvp")
end

function Pvp:report()
	local target = self.target and self.target.Name or "none"
	return string.format("pvp: target %s kills %d deaths %d", target, self.kills, self.deaths)
end

return Pvp
end

__modules["quests"] = function()
local Services = __require("services")

local Quests = {}
Quests.__index = Quests

local CHAINS = {
	{
		Name = "Bartilo",
		Setting = "AutoBartiloQuest",
		Actions = { "BartiloQuestProgress", "TalkTrevor", "StartQuest" },
		Islands = { "Kingdom of Rose", "Green Zone" },
		Npcs = { "Bartilo", "Trevor" },
	},
	{
		Name = "EliteHunter",
		Setting = "AutoTaskEliteHunter",
		Actions = { "EliteHunter", "ProQuestProgress" },
		Islands = { "Great Tree", "Haunted Castle" },
		Npcs = { "Elite Hunter", "Hunter" },
	},
	{
		Name = "Blaze",
		Setting = "AutoQuestBlaze",
		Actions = { "StartQuest", "ProQuestProgress", "ClaimReward" },
		Islands = { "Haunted Castle", "Sea of Treats" },
		Npcs = { "Blaze", "Fire Spirit" },
	},
	{
		Name = "SoulReaper",
		Setting = "AutoSoulReaper",
		Actions = { "StartQuest", "gravestoneEvent", "ClaimReward" },
		Islands = { "Haunted Castle", "Graveyard" },
		Npcs = { "Soul Reaper", "Reaper" },
	},
	{
		Name = "Citizen",
		Setting = "AutoCraftScrolls",
		Actions = { "CitizenQuestProgress", "StartQuest" },
		Islands = { "Kingdom of Rose", "Port Town" },
		Npcs = { "Citizen", "Mayor" },
	},
	{
		Name = "Zipline",
		Setting = "AutoBoatSail",
		Actions = { "Zipline Repair", "ZQuestProgress" },
		Islands = { "Green Zone", "Great Tree" },
		Npcs = { "Zipline", "Mechanic" },
	},
	{
		Name = "Alcatraz",
		Setting = "AutoFarmLevel",
		Actions = { "Escape from Alcatraz", "Rescue Hasan" },
		Islands = { "Prison", "Underwater City" },
		Npcs = { "Hasan", "Prisoner" },
	},
	{
		Name = "Race",
		Setting = "AutoTaskEliteHunter",
		Actions = { "UpgradeRace" },
		Islands = { "Colosseum", "Kingdom of Rose" },
		Npcs = { "Race Dealer", "Race Master" },
	},
	{
		Name = "Dressrosa",
		Setting = "AutoFarmLevel",
		Actions = { "TravelDressrosa", "DressrosaQuestProgress" },
		Islands = { "Green Zone", "Dressrosa" },
		Npcs = { "Dressrosa", "King Riku" },
	},
	{
		Name = "Zou",
		Setting = "AutoFarmLevel",
		Actions = { "TravelZou" },
		Islands = { "Zou", "Great Tree" },
		Npcs = { "Zou", "Carrot" },
	},
	{
		Name = "CakePrince",
		Setting = "AutoFarmBoss",
		Actions = { "CakePrinceSpawner", "ClaimReward" },
		Islands = { "Sea of Treats", "Whole Cake" },
		Npcs = { "Cake Prince", "Big Mom" },
	},
	{
		Name = "Blackbeard",
		Setting = "AutoFarmBoss",
		Actions = { "BlackbeardReward", "ClaimReward" },
		Islands = { "Haunted Castle", "Marine Ford" },
		Npcs = { "Blackbeard", "Mysterious Man" },
	},
}

function Quests.new(state, remotes, movement, combat)
	local self = setmetatable({}, Quests)
	self.state = state
	self.remotes = remotes
	self.movement = movement
	self.combat = combat
	self.progress = {}
	self.current = nil
	self.lastStep = 0
	return self
end

function Quests:npc(name)
	local npcs = Services.Workspace:FindFirstChild("NPCs")
	if not npcs then
		return nil
	end
	for _, child in ipairs(npcs:GetChildren()) do
		if string.find(child.Name, name, 1, true) then
			return child
		end
	end
	return nil
end

function Quests:goToNpc(name)
	local npc = self:npc(name)
	if not npc then
		return false
	end
	local origin = Services.originOf(npc)
	if not origin then
		return false
	end
	if Services.distanceTo(origin) > 25 then
		self.movement:tweenTo(origin, 300)
		task.wait(0.4)
	end
	local prompt = npc:FindFirstChildWhichIsA("ProximityPrompt", true)
	if prompt then
		pcall(function()
			fireproximityprompt(prompt)
		end)
	end
	local detector = npc:FindFirstChildWhichIsA("ClickDetector", true)
	if detector then
		pcall(function()
			fireclickdetector(detector)
		end)
	end
	return true
end

function Quests:island(name)
	return self.remotes:invoke("CommF", "teleport", name) ~= nil
end

function Quests:tryActions(chain)
	for _, action in ipairs(chain.Actions) do
		local result = self.remotes:invoke("CommF", action)
		if result ~= nil then
			self.progress[chain.Name] = action
			return true
		end
	end
	return false
end

function Quests:step(chain)
	if os.clock() - self.lastStep < 1.5 then
		return false
	end
	self.lastStep = os.clock()
	for _, npcName in ipairs(chain.Npcs) do
		if self:goToNpc(npcName) then
			self.state:record(string.format("%s: talked to %s", chain.Name, npcName))
			return self:tryActions()
		end
	end
	if self:tryActions(chain) then
		return true
	end
	for _, island in ipairs(chain.Islands) do
		if self:island(island) then
			self.state:record(string.format("%s: travelled to %s", chain.Name, island))
			return true
		end
	end
	return false
end

function Quests:fightAlongTheWay()
	local target = self.combat:nearestTarget(160)
	if target then
		self.combat:fight(target)
		return true
	end
	return false
end

function Quests:loop()
	for _, chain in ipairs(CHAINS) do
		if self.state:enabled(chain.Setting) then
			self.current = chain.Name
			if self:step(chain) then
				return true
			end
			if self:fightAlongTheWay() then
				return true
			end
		end
	end
	self.current = nil
	return false
end

function Quests:reward(npcName)
	local ok = self:goToNpc(npcName)
	if ok then
		self.remotes:invoke("CommF", "ClaimReward")
		self.state:record("claimed reward from " .. npcName)
	end
	return ok
end

function Quests:status()
	if not self.current then
		return "no quest chain running"
	end
	return string.format("%s: %s", self.current, self.progress[self.current] or "searching")
end

function Quests:list()
	local names = {}
	for _, chain in ipairs(CHAINS) do
		names[#names + 1] = string.format("%s(%s)", chain.Name, self.state:enabled(chain.Setting) and "on" or "off")
	end
	return table.concat(names, " ")
end

return Quests
end

__modules["raids"] = function()
local Services = __require("services")

local Raids = {}
Raids.__index = Raids

local STAGES = {
	{ Name = "Microchip", Kind = "buy" },
	{ Name = "Head to Raid", Kind = "travel" },
	{ Name = "Open the dungeon", Kind = "interact" },
	{ Name = "Fight the waves", Kind = "combat" },
	{ Name = "Defeat the boss", Kind = "boss" },
	{ Name = "Claim reward", Kind = "claim" },
}

local RAID_ISLANDS = { "Castle on the Sea", "Sea of Treats", "Great Tree", "Haunted Castle" }
local MICROCHIP_PRICE = 100000

function Raids.new(state, remotes, movement, combat)
	local self = setmetatable({}, Raids)
	self.state = state
	self.remotes = remotes
	self.movement = movement
	self.combat = combat
	self.stage = 1
	self.startedAt = 0
	self.microchip = false
	return self
end

function Raids:beli()
	local data = Services.LocalPlayer and Services.LocalPlayer:FindFirstChild("Data")
	local beli = data and data:FindFirstChild("Beli")
	return beli and beli.Value or 0
end

function Raids:ownMicrochip()
	local backpack = Services.LocalPlayer:FindFirstChild("Backpack")
	local character = Services.character()
	for _, container in ipairs({ character, backpack }) do
		if container then
			for _, item in ipairs(container:GetChildren()) do
				if string.find(item.Name, "Microchip", 1, true) then
					return item
				end
			end
		end
	end
	return nil
end

function Raids:buyMicrochip()
	if self:ownMicrochip() then
		return true
	end
	if self:beli() < MICROCHIP_PRICE then
		self.state:record("not enough beli for a microchip")
		return false
	end
	local shop = Services.Workspace:FindFirstChild("Raids") or Services.Workspace:FindFirstChild("Dungeon")
	if shop then
		for _, child in ipairs(shop:GetDescendants()) do
			if child:IsA("ProximityPrompt") and string.find(child.ActionText or "", "Buy", 1, true) then
				pcall(function()
					fireproximityprompt(child)
				end)
				self.microchip = true
				return true
			end
		end
	end
	self.remotes:invoke("CommF", "BuyItem", "Microchip")
	self.microchip = true
	return true
end

function Raids:travelToRaid()
	for _, island in ipairs(RAID_ISLANDS) do
		if self.remotes:invoke("CommF", "teleport", island) then
			self.state:record("sailed to raid island " .. island)
			return true
		end
	end
	return false
end

function Raids:openDungeon()
	local root = Services.rootPart()
	if not root then
		return false
	end
	for _, child in ipairs(Services.Workspace:GetDescendants()) do
		if child:IsA("ProximityPrompt") and string.find(string.lower(child.ActionText or ""), "open", 1, true) then
			if (child.Parent.Position - root.Position).Magnitude < 40 then
				pcall(function()
					fireproximityprompt(child)
				end)
				return true
			end
		end
	end
	self.microchip = false
	return false
end

function Raids:claim()
	for _, pattern in ipairs({ "Claim", "Reward", "Collect" }) do
		for _, child in ipairs(Services.Workspace:GetDescendants()) do
			if child:IsA("ProximityPrompt") and string.find(child.ActionText or "", pattern, 1, true) then
				pcall(function()
					fireproximityprompt(child)
				end)
				self.state:record("claimed the raid reward")
				return true
			end
		end
	end
	self.remotes:invoke("CommF", "ClaimReward")
	return true
end

function Raids:stageStep()
	local stage = STAGES[self.stage]
	if not stage then
		self.stage = 1
		return true
	end
	if stage.Kind == "buy" then
		if self:buyMicrochip() then
			self.stage = self.stage + 1
		end
	elseif stage.Kind == "travel" then
		if self:travelToRaid() then
			self.stage = self.stage + 1
		end
	elseif stage.Kind == "interact" then
		if self:openDungeon() then
			self.stage = self.stage + 1
		end
	elseif stage.Kind == "combat" then
		local target = self.combat:nearestTarget(220)
		if target then
			self.combat:fight(target)
		else
			self.stage = self.stage + 1
		end
	elseif stage.Kind == "boss" then
		local boss = self.comfortBoss()
		if boss then
			self.combat:fight(boss, 120)
		else
			self.stage = self.stage + 1
		end
	elseif stage.Kind == "claim" then
		if self:claim() then
			self.state:increment("raids")
			self.stage = 1
			self.startedAt = os.clock()
		end
	end
	return true
end

function Raids:comfortBoss()
	for _, mob in ipairs(Services.enemies()) do
		local health = Services.healthOf(mob)
		if health > 2000 then
			return mob
		end
	end
	return nil
end

function Raids:loop()
	if not self.state:enabled("AutoFarmPirateRaid") then
		return false
	end
	if not Services.alive() then
		self.movement:awaitRespawn()
		return true
	end
	if self.startedAt == 0 then
		self.startedAt = os.clock()
	end
	if os.clock() - self.startedAt > 600 then
		self.stage = 1
		self.startedAt = os.clock()
	end
	return self:stageStep()
end

function Raids:remaining()
	local stage = STAGES[self.stage]
	return stage and stage.Name or "idle"
end

return Raids
end

__modules["remotes"] = function()
local Services = __require("services")

local Remotes = {}
Remotes.__index = Remotes

local PATHS = {
	Kitsune = "RE/Kitsune",
	RegisterAttack = "RE/RegisterAttack",
	RegisterHit = "RE/RegisterHit",
	CommF = "CommF_",
	CommE = "CommE",
	JobsRemoteFunction = "RF/JobsRemoteFunction",
	JobToolAbilities = "RF/JobToolAbilities",
	Craft = "RF/Craft",
	DragonHunter = "RF/DragonHunter",
	AccessoryMerge = "RF/AccessoryMerge",
	ChooseTeam = "ChooseTeam",
	Validator = "Validator2",
	AuraEvent = "RE/AuraEvent",
	CombatRemote = "RE/CombatRemote",
}

function Remotes.new(state)
	local self = setmetatable({}, Remotes)
	self.cache = {}
	self.lastFire = {}
	self.minimumInterval = 0.05
	self.resolved = {}
	self.state = state or nil
	self.failures = {}
	self.throttledCalls = 0
	return self
end

function Remotes:note(name, reason)
	local entry = self.failures[name]
	if not entry then
		entry = { count = 0, reason = reason }
		self.failures[name] = entry
		if self.state then
			self.state:record(string.format("remote %s failed: %s", name, reason))
		end
	end
	entry.count = entry.count + 1
	entry.reason = reason
end

function Remotes:report()
	local lines = {}
	for name, entry in pairs(self.failures) do
		lines[#lines + 1] = string.format("%s x%d %s", name, entry.count, entry.reason)
	end
	table.sort(lines)
	if #lines == 0 then
		return "remotes ok"
	end
	return "remotes: " .. table.concat(lines, " | ")
end

function Remotes:resolve(name)
	local cached = self.cache[name]
	if cached and cached.Parent then
		return cached
	end
	local path = PATHS[name] or name
	local instance = Services.fromReplicated(path)
	if not instance then
		instance = Services.ReplicatedStorage:FindFirstChild(name, true)
	end
	self.cache[name] = instance
	return instance
end

function Remotes:waitFor(name, timeout)
	local instance = self:resolve(name)
	if instance then
		return instance
	end
	local path = PATHS[name] or name
	local parent = Services.ReplicatedStorage
	for segment in string.gmatch(path, "[^/]+") do
		parent = parent and parent:WaitForChild(segment, timeout or 5)
	end
	self.cache[name] = parent
	return parent
end

function Remotes:throttled(name)
	local now = os.clock()
	local last = self.lastFire[name] or 0
	if now - last < self.minimumInterval then
		return true
	end
	self.lastFire[name] = now
	return false
end

function Remotes:invoke(name, ...)
	if self:throttled(name) then
		self.throttledCalls = self.throttledCalls + 1
		return nil
	end
	local remote = self:resolve(name)
	if not remote then
		self:note(name, "not found")
		return nil
	end
	local arguments = table.pack(...)
	local success, result = pcall(function()
		return remote:InvokeServer(table.unpack(arguments, 1, arguments.n))
	end)
	if not success then
		self:note(name, tostring(result))
		return nil
	end
	return result
end

function Remotes:fire(name, ...)
	if self:throttled(name) then
		self.throttledCalls = self.throttledCalls + 1
		return false
	end
	local remote = self:resolve(name)
	if not remote then
		self:note(name, "not found")
		return false
	end
	local arguments = table.pack(...)
	local ok, message = pcall(function()
		remote:FireServer(table.unpack(arguments, 1, arguments.n))
	end)
	if not ok then
		self:note(name, tostring(message))
	end
	return ok
end

function Remotes:startQuest(questName, level)
	return self:invoke("CommF", "StartQuest", questName, level)
end

function Remotes:abandonQuest(questName)
	return self:invoke("CommF", "AbandonQuest", questName)
end

function Remotes:setSpawnPoint()
	return self:invoke("CommF", "SetSpawnPoint")
end

function Remotes:loadItem(item)
	return self:invoke("CommF", "LoadItem", item)
end

function Remotes:templeClock(action, value)
	return self:invoke("CommF", "TempleClock", action, value)
end

function Remotes:unlockables()
	return self:invoke("CommF", "GetUnlockables")
end

function Remotes:questProgress(questName)
	return self:invoke("CommF", "ProQuestProgress", questName)
end

function Remotes:teleport(target)
	return self:invoke("CommF", "teleport", target)
end

function Remotes:unlockNext()
	return self:invoke("CommF", "UnlockNext")
end

function Remotes:unlockDifficulty(mode, difficulty)
	return self:invoke("CommF", "TryUnlockDifficulty", mode or "Simulation", difficulty or "Challenge")
end

function Remotes:registerAttack()
	return self:fire("RegisterAttack")
end

function Remotes:registerHit(target)
	return self:fire("RegisterHit", target)
end

function Remotes:craft(recipe)
	return self:invoke("Craft", recipe)
end

function Remotes:jobAbility(tool, ability)
	return self:fire("JobToolAbilities", tool, ability)
end

return Remotes
end

__modules["scheduler"] = function()
local Scheduler = {}
Scheduler.__index = Scheduler

local spawn = task.spawn

function Scheduler.new(state)
	local self = setmetatable({}, Scheduler)
	self.tasks = {}
	self.threads = {}
	self.running = false
	self.state = state or nil
	return self
end

function Scheduler:log(message)
	if self.state then
		self.state:record(message)
	end
end

function Scheduler:every(name, interval, callback)
	self.tasks[name] = {
		name = name,
		interval = interval,
		callback = callback,
		last = 0,
		runs = 0,
		errors = 0,
		enabled = true,
		running = false,
	}
	return self.tasks[name]
end

function Scheduler:cancel(name)
	self.tasks[name] = nil
end

function Scheduler:pause(name)
	local entry = self.tasks[name]
	if entry then
		entry.enabled = false
	end
end

function Scheduler:resume(name)
	local entry = self.tasks[name]
	if entry then
		entry.enabled = true
	end
end

function Scheduler:runTask(entry)
	entry.running = true
	local ok, message = pcall(entry.callback)
	entry.running = false
	if ok then
		entry.runs = entry.runs + 1
		entry.lastError = nil
		return true
	end
	entry.errors = entry.errors + 1
	entry.lastError = tostring(message)
	if entry.errors == 3 then
		self:log(string.format("task %s failing: %s", entry.name, tostring(message)))
	end
	if entry.errors > 12 then
		entry.enabled = false
		self:log(string.format("task %s disabled after %d errors: %s", entry.name, entry.errors, tostring(message)))
	end
	return false
end

function Scheduler:step()
	local now = os.clock()
	local due = {}
	for _, entry in pairs(self.tasks) do
		if entry.enabled and not entry.running and now - entry.last >= entry.interval then
			entry.last = now
			entry.running = true
			due[#due + 1] = entry
		end
	end
	for _, entry in ipairs(due) do
		spawn(function()
			self:runTask(entry)
		end)
	end
	return #due
end

function Scheduler:start()
	if self.running then
		return
	end
	self.running = true
	self.threads.heartbeat = spawn(function()
		while self.running do
			self:step()
			task.wait(0.03)
		end
	end)
end

function Scheduler:stop()
	self.running = false
	if self.threads.heartbeat then
		pcall(task.cancel, self.threads.heartbeat)
		self.threads.heartbeat = nil
	end
	for _, entry in pairs(self.tasks) do
		entry.enabled = false
	end
end

function Scheduler:report()
	local lines = {}
	for name, entry in pairs(self.tasks) do
		lines[#lines + 1] = string.format(
			"%s runs=%d errors=%d %s",
			name,
			entry.runs,
			entry.errors,
			entry.enabled and "on" or "off"
		)
	end
	table.sort(lines)
	return table.concat(lines, "\n")
end

return Scheduler
end

__modules["services"] = function()
local Services = {}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")
local VirtualUser = game:GetService("VirtualUser")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local GuiService = game:GetService("GuiService")

Services.Players = Players
Services.RunService = RunService
Services.Workspace = Workspace
Services.ReplicatedStorage = ReplicatedStorage
Services.HttpService = HttpService
Services.TeleportService = TeleportService
Services.TweenService = TweenService
Services.VirtualUser = VirtualUser
Services.Lighting = Lighting
Services.StarterGui = StarterGui
Services.GuiService = GuiService

Services.LocalPlayer = Players.LocalPlayer

function Services.character()
	return Services.LocalPlayer and Services.LocalPlayer.Character
end

function Services.humanoid()
	local character = Services.character()
	return character and character:FindFirstChildOfClass("Humanoid")
end

function Services.rootPart()
	local character = Services.character()
	return character and character:FindFirstChild("HumanoidRootPart")
end

function Services.alive()
	local humanoid = Services.humanoid()
	return humanoid ~= nil and humanoid.Health > 0
end

function Services.waitFor(parent, name, timeout)
	if not parent then
		return nil
	end
	local existing = parent:FindFirstChild(name)
	if existing then
		return existing
	end
	return parent:WaitForChild(name, timeout or 5)
end

function Services.position()
	local root = Services.rootPart()
	return root and root.Position or Vector3.zero
end

function Services.distanceTo(position)
	local root = Services.rootPart()
	if not root or not position then
		return math.huge
	end
	return (root.Position - position).Magnitude
end

function Services.distanceBetween(a, b)
	if not a or not b then
		return math.huge
	end
	return (a - b).Magnitude
end

function Services.isAlive(instance)
	if not instance then
		return false
	end
	local humanoid = instance:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

function Services.healthOf(instance)
	local humanoid = instance and instance:FindFirstChildOfClass("Humanoid")
	return humanoid and humanoid.Health or 0
end

function Services.humanoidOf(instance)
	return instance and instance:FindFirstChildOfClass("Humanoid")
end

function Services.rootOf(instance)
	if not instance then
		return nil
	end
	local root = instance:FindFirstChild("HumanoidRootPart") or instance:FindFirstChild("UpperTorso") or instance.PrimaryPart
	if root then
		return root
	end
	if instance:IsA("Model") then
		local part = instance:FindFirstChildWhichIsA("BasePart", true)
		if part then
			return part
		end
		local ok, pivot = pcall(function()
			return instance:GetPivot()
		end)
		if ok and pivot then
			return { Position = pivot.Position }
		end
	end
	if instance:IsA("BasePart") then
		return instance
	end
	return nil
end

function Services.originOf(instance)
	local root = Services.rootOf(instance)
	return root and root.Position or nil
end

function Services.level()
	local stats = Services.LocalPlayer and Services.LocalPlayer:FindFirstChild("Data")
	local level = stats and stats:FindFirstChild("Level")
	return level and level.Value or 0
end

function Services.beli()
	local stats = Services.LocalPlayer and Services.LocalPlayer:FindFirstChild("Data")
	local beli = stats and stats:FindFirstChild("Beli")
	return beli and beli.Value or 0
end

function Services.fragments()
	local stats = Services.LocalPlayer and Services.LocalPlayer:FindFirstChild("Data")
	local fragments = stats and stats:FindFirstChild("Fragments")
	return fragments and fragments.Value or 0
end

function Services.fromReplicated(path)
	local node = ReplicatedStorage
	for segment in string.gmatch(path, "[^/]+") do
		node = node and node:FindFirstChild(segment)
	end
	return node
end

function Services.enemies()
	local folder = Workspace:FindFirstChild("Enemies")
	local list = {}
	if not folder then
		return list
	end
	for _, mob in ipairs(folder:GetChildren()) do
		if Services.isAlive(mob) then
			list[#list + 1] = mob
		end
	end
	return list
end

function Services.nearestEnemy(maxDistance, ignored)
	local best, bestDistance = nil, maxDistance or math.huge
	for _, mob in ipairs(Services.enemies()) do
		if not ignored or not ignored[mob] then
			local origin = Services.originOf(mob)
			if origin then
				local distance = Services.distanceTo(origin)
				if distance < bestDistance then
					best, bestDistance = mob, distance
				end
			end
		end
	end
	return best, bestDistance
end

function Services.notify(message, duration)
	pcall(function()
		StarterGui:SetCore("SendNotification", { Title = "Quantum Onyx", Text = message, Duration = duration or 4 })
	end)
end

function Services.serverHop()
	local success, result = pcall(function()
		return HttpService:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"))
	end)
	if not success or not result or not result.data then
		return false
	end
	for _, server in ipairs(result.data) do
		if server.playing < server.maxPlayers and server.id ~= game.JobId then
			pcall(function()
				TeleportService:TeleportToPlaceInstance(game.PlaceId, server.id, Services.LocalPlayer)
			end)
			return true
		end
	end
	return false
end

return Services
end

__modules["shop"] = function()
local Services = __require("services")
local Data = __require("data")

local Shop = {}
Shop.__index = Shop

local MELEE = {
	{ Name = "Black Leg", Setting = "BuyBlackLeg", Price = 1500000 },
	{ Name = "Electro", Setting = "BuyElectro", Price = 500000 },
	{ Name = "Fishman Karate", Setting = "BuyFishmanKarate", Price = 750000 },
	{ Name = "Superhuman", Setting = "BuySuperhuman", Price = 3000000 },
	{ Name = "Death Step", Setting = "BuyDeathStep", Price = 2500000 },
	{ Name = "Sharkman Karate", Setting = "BuySharkmanKarate", Price = 2500000 },
	{ Name = "Electric Claw", Setting = "BuyElectricClaw", Price = 3000000 },
	{ Name = "Dragon Talon", Setting = "BuyDragonTalon", Price = 5000000 },
	{ Name = "Sanguine Art", Setting = "BuySanguineArt", Price = 5000000 },
	{ Name = "Godhuman", Setting = "BuyGodhuman", Price = 5000000 },
}

local GEAR = {
	{ Name = "Microchip", Setting = "AutoBuyChip", Price = 100000 },
	{ Name = "Enhancement Color", Setting = "AutoBuyEnchancementColor", Price = 500000 },
	{ Name = "Trinket", Setting = "AutoBuyTrinkets", Price = 250000 },
}

local BOATS = {
	{ Name = "Speed Boat", Price = 500000 },
	{ Name = "Sloop", Price = 10000 },
	{ Name = "Fishing Boat", Price = 250000 },
	{ Name = "Pirate Ship", Price = 1000000 },
}

function Shop.new(state, remotes, movement)
	local self = setmetatable({}, Shop)
	self.state = state
	self.remotes = remotes
	self.movement = movement
	self.ownedStyles = {}
	self.lastPurchase = 0
	return self
end

function Shop:beli()
	local data = Services.LocalPlayer and Services.LocalPlayer:FindFirstChild("Data")
	local beli = data and data:FindFirstChild("Beli")
	return beli and beli.Value or 0
end

function Shop:hasItem(name)
	local character = Services.character()
	local backpack = Services.LocalPlayer:FindFirstChild("Backpack")
	for _, container in ipairs({ character, backpack }) do
		if container then
			for _, item in ipairs(container:GetChildren()) do
				if string.find(item.Name, name, 1, true) then
					return item
				end
			end
		end
	end
	return nil
end

function Shop:prompts()
	local list = {}
	for _, child in ipairs(Services.Workspace:GetDescendants()) do
		if child:IsA("ProximityPrompt") and (child.Parent:IsA("BasePart") or child.Parent:IsA("Model")) then
			list[#list + 1] = child
		end
	end
	return list
end

function Shop:interactWith(npcName)
	local npcs = Services.Workspace:FindFirstChild("NPCs")
	if not npcs then
		return false
	end
	for _, npc in ipairs(npcs:GetChildren()) do
		if string.find(npc.Name, npcName, 1, true) then
			local origin = Services.originOf(npc)
			if origin then
				self.movement:tweenTo(origin, 280)
			end
			for _, prompt in ipairs(npc:GetDescendants()) do
				if prompt:IsA("ProximityPrompt") then
					pcall(function()
						fireproximityprompt(prompt)
					end)
					return true
				end
			end
			for _, detector in ipairs(npc:GetDescendants()) do
				if detector:IsA("ClickDetector") then
					pcall(function()
						fireclickdetector(detector)
					end)
					return true
				end
			end
		end
	end
	return false
end

function Shop:buyMelee(entry)
	if self:hasItem(entry.Name) then
		self.ownedStyles[entry.Name] = true
		return false
	end
	if self:beli() < entry.Price then
		return false
	end
	if self.remotes:invoke("CommF", "BuyItem", entry.Name) then
		self.state:record("bought melee style " .. entry.Name)
		return true
	end
	local bought = self:interactWith("Fighting Style Dealer")
	if bought then
		self.state:record("requested melee style " .. entry.Name)
	end
	return bought
end

function Shop:buyFromDealer(itemName, price)
	if type(itemName) ~= "string" then
		return false
	end
	if self:hasItem(itemName) then
		return false
	end
	if price and self:beli() < price then
		return false
	end
	local ok = self.remotes:invoke("CommF", "BuyItem", itemName)
	if ok then
		self.state:record("bought " .. itemName)
	end
	return ok ~= nil
end

function Shop:itemsToBuy()
	local list = {}
	for _, entry in ipairs(Data.ItemsToBuy or {}) do
		if type(entry) == "table" then
			list[#list + 1] = { Name = entry[1] or entry.Name, Price = entry[2] or entry.Price }
		elseif type(entry) == "string" then
			list[#list + 1] = { Name = entry }
		end
	end
	return list
end

function Shop:loop()
	if os.clock() - self.lastPurchase < 2 then
		return false
	end
	for _, entry in ipairs(self:meleeList()) do
		local wanted = self.state:enabled(entry.Setting or "") or self.state:enabled("AutoBuyMelee")
		if wanted and not self.ownedStyles[entry.Name] then
			self.lastPurchase = os.clock()
			if self:buyMelee(entry) then
				return true
			end
		end
	end
	for _, entry in ipairs(GEAR) do
		if self.state:enabled(entry.Setting) then
			local owned = self:hasItem(entry.Name)
			if not owned and self:beli() >= entry.Price then
				self.lastPurchase = os.clock()
				self.remotes:invoke("CommF", "BuyItem", entry.Name)
				self.state:record("bought " .. entry.Name)
				return true
			end
		end
	end
	return false
end

function Shop:meleeList()
	local list = {}
	local bySea = Data.MeleeNames or {}
	for _, sea in ipairs({ "Sea_1", "Sea_2", "Sea_3" }) do
		for _, name in ipairs(bySea[sea] or {}) do
			local details = (Data.Melees or {})[name] or {}
			local price = 0
			for _, entry in ipairs(MELEE) do
				if entry.Name == name then
					price = entry.Price
				end
			end
			list[#list + 1] = {
				Name = name,
				Price = price,
				Npc = details.Npc or details.npc or details.Model,
				Position = details.CFrame and details.CFrame.Position or details.cframe and details.cframe.Position,
			}
		end
	end
	if #list == 0 then
		for _, entry in ipairs(MELEE) do
			list[#list + 1] = entry
		end
	end
	return list
end

function Shop:boatList()
	local list = {}
	for _, name in ipairs(Data.BoatsList or {}) do
		list[#list + 1] = { Name = name, Price = 0 }
	end
	if #list == 0 then
		for _, entry in ipairs(BOATS) do
			list[#list + 1] = entry
		end
	end
	return list
end

function Shop:buyBoat()
	local list = self:boatList()
	local index = self.state:get("BoatSelected") or 1
	local boat = list[index] or list[1]
	if not boat then
		return false
	end
	local npc = self:interactWith("Boat Dealer") or self:interactWith("Boat Seller")
	if npc then
		self.state:record("bought boat " .. boat.Name)
	end
	return npc
end

function Shop:buySpawnPoint()
	local ok = self.remotes:setSpawnPoint()
	if ok then
		self.state:record("spawn point set")
	end
	return ok
end

function Shop:protectBoat()
	local character = Services.character()
	local boat = character and (character:FindFirstChild("Boat") or Services.Workspace:FindFirstChild("Boat"))
	if not boat then
		if self.state:enabled("AutoBuyNewBoatWhendies") and Services.alive() then
			return self:buyBoat()
		end
		return false
	end
	local origin = Services.originOf(boat)
	if origin and Services.distanceTo(origin) > 60 then
		self.movement:teleportToModel(boat)
		return true
	end
	return false
end

function Shop:available()
	local list = {}
	for _, entry in ipairs(MELEE) do
		if self:beli() >= entry.Price and not self.ownedStyles[entry.Name] then
			list[#list + 1] = entry.Name
		end
	end
	return list
end

return Shop
end

__modules["state"] = function()
local Services = __require("services")

local State = {}
State.__index = State

function State.new(config)
	local self = setmetatable({}, State)
	self.config = config
	self.values = {}
	self.flags = {
		farming = false,
		chest = false,
		combat = false,
		hopping = false,
		awaitingRespawn = false,
	}
	self.counters = {
		chests = 0,
		bosses = 0,
		quests = 0,
		attacks = 0,
		sessions = 1,
		fishes = 0,
		candies = 0,
		rolls = 0,
		raids = 0,
		statPoints = 0,
	}
	self.startClock = os.clock()
	self.webhook = { queue = {}, sending = false, url = "" }
	self.log = {}
	for key, value in pairs(config.defaults) do
		self.values[key] = value
	end
	return self
end

function State:get(key)
	return self.values[key]
end

function State:set(key, value)
	self.values[key] = value
	return value
end

function State:enabled(key)
	return self.values[key] == true
end

function State:increment(counter, amount)
	self.counters[counter] = (self.counters[counter] or 0) + (amount or 1)
end

function State:enabledCount()
	local count = 0
	for _, value in pairs(self.values) do
		if value == true then
			count = count + 1
		end
	end
	return count
end

function State:uptime()
	local seconds = math.floor(os.clock() - self.startClock)
	local hours = math.floor(seconds / 3600)
	local minutes = math.floor((seconds % 3600) / 60)
	return string.format("%02d:%02d:%02d", hours, minutes, seconds % 60)
end

function State:settingsSnapshot()
	local snapshot = {}
	for key, value in pairs(self.values) do
		local kind = type(value)
		if kind == "boolean" or kind == "number" or kind == "string" then
			snapshot[key] = value
		end
	end
	return snapshot
end

function State:save()
	if not (writefile and isfile) then
		return false
	end
	local encoded = Services.HttpService:JSONEncode(self:settingsSnapshot())
	local ok = pcall(function()
		writefile(self.config.identity.SettingsFile, encoded)
	end)
	if not ok and not self.saveWarned then
		self.saveWarned = true
		self:record("settings could not be saved (writefile blocked)")
	end
	return ok
end

function State:load()
	if not (readfile and isfile) then
		return false
	end
	local filename = self.config.identity.SettingsFile
	if select(2, pcall(isfile, filename)) ~= true then
		return false
	end
	local ok, decoded = pcall(function()
		return Services.HttpService:JSONDecode(readfile(filename))
	end)
	if not ok or type(decoded) ~= "table" then
		self:record("settings file unreadable, using defaults")
		return false
	end
	local applied, rejected = 0, 0
	for key, value in pairs(decoded) do
		local current = self.values[key]
		if current ~= nil and type(value) == type(current) then
			self.values[key] = value
			applied = applied + 1
		elseif current ~= nil then
			rejected = rejected + 1
		end
	end
	self:record(string.format("settings loaded: %d applied, %d rejected", applied, rejected))
	return true
end

function State:record(message)
	local entry = string.format("[%s] %s", self:uptime(), message)
	table.insert(self.log, entry)
	if #self.log > 200 then
		table.remove(self.log, 1)
	end
	if self.values.LogToWebhook and #self.webhook.url > 0 then
		self:enqueueWebhook(message)
	end
	return entry
end

function State:enqueueWebhook(message)
	if #self.webhook.url == 0 then
		return
	end
	table.insert(self.webhook.queue, {
		content = string.format("**Quantum Onyx** `%s` %s", self:uptime(), message),
	})
	if #self.webhook.queue > 60 then
		table.remove(self.webhook.queue, 1)
	end
end

function State:setWebhook(url)
	self.webhook.url = url or ""
end

function State:flushWebhook()
	if self.webhook.sending or #self.webhook.queue == 0 or #self.webhook.url == 0 then
		return
	end
	self.webhook.sending = true
	local payload = table.remove(self.webhook.queue, 1)
	task.spawn(function()
		pcall(function()
			Services.HttpService:PostAsync(self.webhook.url, Services.HttpService:JSONEncode(payload), Enum.HttpContentType.ApplicationJson)
		end)
		self.webhook.sending = false
	end)
end

function State:summary()
	return string.format(
		"uptime %s | level %d | beli %d | chests %d | bosses %d | quests %d | attacks %d",
		self:uptime(), Services.level(), Services.beli(), self.counters.chests,
		self.counters.bosses, self.counters.quests, self.counters.attacks
	)
end

return State
end

__modules["trade"] = function()
local Services = __require("services")

local Trade = {}
Trade.__index = Trade

local CONFIRM_BUTTONS = { "Accept", "Confirm", "Ready" }

function Trade.new(state, remotes, movement)
	local self = setmetatable({}, Trade)
	self.state = state
	self.remotes = remotes
	self.movement = movement
	self.partner = nil
	self.offered = {}
	self.sending = false
	return self
end

function Trade:hub()
	return Services.Workspace:FindFirstChild("TradeHub") or Services.Workspace:FindFirstChild("TradingPlaza")
end

function Trade:hubPosition()
	local hub = self:hub()
	if not hub then
		return nil
	end
	return Services.originOf(hub) or (hub:IsA("BasePart") and hub.Position) or nil
end

function Trade:openHub()
	local position = self:hubPosition()
	if not position then
		return false
	end
	self.movement:tweenTo(position, 300)
	return true
end

function Trade:invite(player)
	if not player or player == Services.LocalPlayer then
		return false
	end
	self.remotes:invoke("CommF", "Trade", "Invite", player.Name)
	self.state:record("trade invite sent to " .. player.Name)
	return true
end

function Trade:findPartner(name)
	for _, player in ipairs(Services.Players:GetPlayers()) do
		if player ~= Services.LocalPlayer and (not name or string.find(player.Name, name, 1, true)) then
			return player
		end
	end
	return nil
end

function Trade:tradeGui()
	local playerGui = Services.LocalPlayer and Services.LocalPlayer:FindFirstChild("PlayerGui")
	if not playerGui then
		return nil
	end
	for _, gui in ipairs(playerGui:GetDescendants()) do
		if gui:IsA("ScreenGui") and string.find(gui.Name, "Trade", 1, true) then
			return gui
		end
	end
	return nil
end

function Trade:offerItem(itemName)
	local gui = self:tradeGui()
	if not gui then
		return false
	end
	local backpack = Services.LocalPlayer:FindFirstChild("Backpack")
	local tool = backpack and backpack:FindFirstChild(itemName)
	if not tool then
		return false
	end
	for _, button in ipairs(gui:GetDescendants()) do
		if button:IsA("TextButton") and button.Name == "Add" then
			pcall(function()
				button:Activate()
			end)
			table.insert(self.offered, itemName)
			return true
		end
	end
	return false
end

function Trade:confirm()
	local gui = self:tradeGui()
	if not gui then
		return false
	end
	for _, button in ipairs(gui:GetDescendants()) do
		if button:IsA("TextButton") then
			for _, name in ipairs(CONFIRM_BUTTONS) do
				if string.find(button.Name, name, 1, true) then
					pcall(function()
						button:Activate()
					end)
					return true
				end
			end
		end
	end
	return false
end

function Trade:waitForGui(timeout)
	local started = os.clock()
	while os.clock() - started < (timeout or 8) do
		local gui = self:tradeGui()
		if gui then
			return gui
		end
		task.wait(0.25)
	end
	return nil
end

function Trade:run(partnerName, items)
	self.sending = true
	self.offered = {}
	local partner = self:findPartner(partnerName)
	if not partner then
		self.sending = false
		return false
	end
	self.partner = partner
	self.remotes:invoke("CommF", "Trade", "Invite", partner.Name)
	if not self:waitForGui(8) then
		self.sending = false
		return false
	end
	for _, item in ipairs(items or {}) do
		self:offerItem(item)
		task.wait(0.2)
	end
	self:confirm()
	task.wait(1)
	self:confirm()
	self.sending = false
	self.state:record(string.format("trade with %s finished (%d items)", partner.Name, #self.offered))
	return true
end

function Trade:dropTrade(name)
	self.partner = nil
	self.offered = {}
	self.sending = false
	self.state:record("trade cancelled" .. (name and (" for " .. name) or ""))
end

function Trade:valueOf(itemName)
	local values = self.remotes:invoke("CommF", "GetAllItemValues")
	if type(values) ~= "table" then
		return 0
	end
	return values[itemName] or 0
end

return Trade
end

__modules["ui"] = function()
local Services = __require("services")
local Data = __require("data")
local Library = __require("library")
local FuncsModule = __require("funcs")
local UITabs = __require("ui_tabs")
local Module = __require("module")
local ActionsModule = __require("actions")

local Ui = {}
Ui.__index = Ui

local TAB_ORDER = { "Home", "Sub", "SeaEvents", "Player", "Dragon", "Raid", "Trial", "Travel", "Shop", "Misc", "Web" }

local TAB_ALIASES = { Sevent = "SeaEvents" }

local ACTION_NAMES = {
	"AutoStats",
	"BribeLeviathan",
	"BuyCyborgRace",
	"BuyGhoulRace",
	"BuyItem",
	"BuyNewBoat",
	"BuySelectedFruit",
	"BuyTrinket",
	"ChangeDracoRace",
	"CleanMemory",
	"CraftPrehistoricItem",
	"CraftScroll",
	"ForceFPSBoost",
	"FuseTrinket",
	"GetAllBoats",
	"GetFruitSpawnStatus",
	"GetFruitStock",
	"GetPlayerHunterQuest",
	"GetPlayerList",
	"GetStatsInfo",
	"HopToFruit",
	"InitTempleOfTime",
	"JoinAPI",
	"JoinRaidBossServer",
	"OnAutoHop30Mins",
	"OnAutoLoadScript",
	"OnCamLockToggle",
	"OnFastModeToggle",
	"OnSpectateToggle",
	"OnTPPlayerToggle",
	"OpenAdvFruitShop",
	"OpenAwakenings",
	"OpenDevConsole",
	"OpenFishIndex",
	"OpenHakiColors",
	"OpenNormalFruitShop",
	"OpenTitleNames",
	"OpenTrinketMergeGUI",
	"OpenTrinketRefineGUI",
	"OpenTrinketScrapGUI",
	"PlayerStatus",
	"RedeemAllCodes",
	"RefineTrinket",
	"RejoinServer",
	"RemoveEffects",
	"ResetCharHead",
	"SendDataLogNow",
	"SendTestWebhook",
	"ServerHop",
	"SetJumpPower",
	"SetWalkSpeed",
	"StatusServer",
	"StopAll",
	"TPAdvFruitDealer",
	"TPDojoTrainer",
	"TPDragonHunter",
	"TPDragonWizard",
	"TPDungeonBack",
	"TPDungeonHub",
	"TPRaceDoor",
	"TPTrialArea",
	"TeleportJobID",
	"TeleportQuantumPremium",
	"ToggleAntiAFK",
	"ToggleBlackScreen",
	"ToggleDamageCounter",
	"ToggleHopAdmin",
	"ToggleInfiniteZoom",
	"ToggleNotifications",
	"ToggleUpgradeDragonTalon",
	"ToggleWalkInWater",
	"ToggleWhiteScreen",
	"ToggleXray",
	"UnlockDungeonDifficulty",
}

function Ui.new(state, config, app)
	local self = setmetatable({}, Ui)
	self.state = state
	self.config = config
	self.app = app
	self.window = nil
	self.tabs = {}
	self.status = nil
	self.actions = nil
	self.extraTabs = {}
	return self
end

function Ui:bindActions()
	local actions = ActionsModule.new(self.app)
	local bound = {}
	for _, name in ipairs(ACTION_NAMES) do
		bound[name] = function(...)
			return actions[name](actions, ...)
		end
	end
	self.actions = bound
	return bound
end

function Ui:build()
	if self.window then
		return self.window
	end
	self.window = Library.new(self.config.identity.Name, self.config.identity.Version)

	for _, name in ipairs(TAB_ORDER) do
		self.tabs[name] = self.window:addTab(name)
	end
	self.tabs.ESP = self.window:addTab("ESP")
	for alias, target in pairs(TAB_ALIASES) do
		self.tabs[alias] = self.tabs[target]
	end

	local actions = self:bindActions()
	local funcs = FuncsModule.Init({
		Settings = self.state.values,
		Module = Module,
		Tween = nil,
	})

	local ctx = {
		Funcs = funcs,
		Settings = self.state.values,
		Module = Module,
		Data = Data,
		Actions = actions,
	}
	self.ctx = ctx

	local ok, err = pcall(UITabs.BuildAll, self.tabs, ctx)
	self.tabsBuilt = ok
	if not ok then
		self.state:record("UI tabs failed: " .. tostring(err))
		Services.notify("UI tabs failed: " .. tostring(err))
	end

	local statusTab = self.window:addTab("Status")
	local section = statusTab:addSection()
	local menu = section:addMenu("Runtime")
	self.status = menu:addLabel("Summary", self.state:summary())
	self.coverage = menu:addLabel("Coverage", self.app.features:report())
	menu:addLabel("Server", self.actions.StatusServer())
	menu:addLabel("Player", self.actions.PlayerStatus())
	menu:addLabel("Fruits", self.actions.GetFruitSpawnStatus())
	self.extraTabs.Status = statusTab

	local settingsTab = self.window:addTab("Console")
	local consoleSection = settingsTab:addSection()
	local consoleMenu = consoleSection:addMenu("Control")
	consoleMenu:addButton("Save Settings", function()
		self.state:save()
		Services.notify("settings saved")
	end)
	consoleMenu:addButton("Hop Server", function()
		self.state:record("manual hop")
		Services.serverHop()
	end)
	consoleMenu:addButton("Rejoin", function()
		pcall(function()
			Services.TeleportService:Teleport(game.PlaceId, Services.LocalPlayer)
		end)
	end)
	consoleMenu:addButton("Stop Everything", function()
		self.app:stop()
	end)
	self.log = consoleMenu:addLabel("Log", "ready")
	self.extraTabs.Console = settingsTab

	return self
end

function Ui:refresh()
	if not self.status then
		return
	end
	self.status:RefreshDesc(self.state:summary())
	if self.coverage then
		self.coverage:RefreshDesc(self.app.features:report())
	end
	if self.log and #self.state.log > 0 then
		self.log:RefreshDesc(self.state.log[#self.state.log])
	end
	if self.app and self.app.islands then
		local serverInfo = Module._ServerInfo
		if serverInfo then
			serverInfo:RefreshDesc(self.actions.StatusServer())
		end
	end
end

function Ui:destroy()
	if self.window then
		self.window:destroy()
	end
end

return Ui
end

__modules["ui_tabs"] = function()
local UITabs = {}

function UITabs.BuildHome(Tab, ctx)
	local Funcs = ctx.Funcs
	local Settings = ctx.Settings
	local Module = ctx.Module
	local Data = ctx.Data or {}
	local Actions = ctx.Actions or {}

	local Home_Left = Tab.Home:addSection()
	local Home_Menu = Home_Left:addMenu("Main Farm")
	local EnabledFunctionsLabel = Home_Menu:addLabel("Debug Functions", "None")
	task.spawn(function()
		local Initialized = false
		while true do
			task.wait(1)
			local List = Module.GetEnabledFunctionNames()
			local MultiEnabled = false
			for _, v in ipairs(List) do
				if Module.IsMultiFunction(v) then
					MultiEnabled = true
					break
				end
			end
			if MultiEnabled and not Initialized and Module.ActiveFunction == nil then
				EnabledFunctionsLabel:RefreshDesc('<font color="#FFAA00"><b>Initializing Multifunctions, wait...</b></font>')
			else
				if MultiEnabled then Initialized = true end
				local Count = 0
				for _, v in ipairs(List) do
					local fn = Module.Functions[v]
					if fn and not fn.NoLock and not Module.IsMultiFunction(v) then Count = Count + 1 end
				end
				local Parts = {}
				for _, v in ipairs(List) do
					local fn = Module.Functions[v]
					if fn and not fn.NoLock then
						local title = (Module.FunctionDisplayNames and Module.FunctionDisplayNames[v]) or v
						local color = (Module.IsMultiFunction(v) or Count < 2) and "#00FF00" or "#FF0000"
						table.insert(Parts, '<font color="' .. color .. '"><b>' .. title .. '</b></font>')
					end
				end
				EnabledFunctionsLabel:RefreshDesc(#Parts > 0 and table.concat(Parts, "\n") or "None")
			end
		end
	end)

	Funcs:CreateDropdown(Home_Menu, "Weapon", "SelectWeapon", "Melee", { "Melee", "Sword", "Blox Fruit", "Gun" }, { global = true })
	Funcs:CreateDropdown(Home_Menu, "Farm Method", "FarmMode", "Quest", { "Quest", "No Quest", "Nearest" }, { global = true })
	Funcs:CreateDropdown(Home_Menu, "Quest Farm Mode", "QuestFarmMode", "Double Quest", { "Single Quest", "Double Quest", "Triple Quest" }, { global = true, save = true })
	Funcs:CreateSlider(Home_Menu, "Nearest (Distance)", "checknearestdist", 1000, 5000, 1500, { global = true })
	Funcs:CreateToggle(Home_Menu, "Auto Farm", "AutoFarm", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(Home_Menu, "Take Quest", "AcceptQuests", false, { global = true, save = true, description = "Accept Quest for Bones/Cakes" })
	Funcs:CreateToggle(Home_Menu, "Auto Bones", "AutoFarmBones", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(Home_Menu, "Enable Mastery", "MasteryFarm", false, { global = true, save = true })
	Funcs:CreateSlider(Home_Menu, "Health Mob%", "HealthMob", 15, 100, 25, { global = true })
	Funcs:CreateToggle(Home_Menu, "Auto Random Surprise", "Auto_Random_Surprise", false, { global = true, save = true })
	Funcs:CreateToggle(Home_Menu, "Auto Pray", "AutoPray", false, { global = true })
	Funcs:CreateToggle(Home_Menu, "Auto Try Luck", "AutoTryLuck", false, { global = true })
	Funcs:CreateToggle(Home_Menu, "Auto Katakuri", "AutoFarmPrince", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(Home_Menu, "Ignore Katakuri", "IgnoreCakePrince", false, { global = true })
	Funcs:CreateToggle(Home_Menu, "Auto Dough King", "AutoDoughKing", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(Home_Menu, "Ignore Farm Dough King Item", "IgnoreDoughChaliceFarm", false, { global = true, save = true, description = "this function will make the Auto Dough King only focus on boss and will not try to get chalice" })

	Funcs:CreateDropdown(Home_Menu, "Select Material", "SelectMaterial", (Data.Materials and Data.Materials[1]) or "Leather + Scrap Metal", Data.Materials or {}, { global = true })
	Funcs:CreateToggle(Home_Menu, "Auto Farm Material", "AutoMaterial", false, { global = true, stop = true })

	local Boss_Menu = Home_Left:addMenu("Boss Farm")
	Funcs:CreateDropdown(Boss_Menu, "Select Boss", "SelectBoss", 1, Data.BossNames or {}, { global = true })
	Funcs:CreateToggle(Boss_Menu, "Auto Farm Boss", "AutoFarmBoss", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(Boss_Menu, "Auto Kill All Bosses", "AutoKillAllBosses", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(Boss_Menu, "Get Boss Quest", "GetBossQuest", false, { global = true, save = true, description = "Automatically takes the boss quest before attacking" })

	local Tyrant_Menu = Home_Left:addMenu("Tyrant Farm")
	Funcs:CreateToggle(Tyrant_Menu, "Auto Summon Kill Tyrant Of The Skies", "AutoTyrantOfTheSkies", false, { global = true, save = true, stop = true, description = "turn on auto skill or gun shooting for destroying vases" })
	Funcs:CreateToggle(Tyrant_Menu, "Use Skull Guitar for Vases", "ShootGunTyrant", true, { global = true, save = true, description = "Uses Skull Guitar custom shoot to destroy Tyrant vases" })

	local Chest_Menu = Home_Left:addMenu("Chest Farm")
	Funcs:CreateToggle(Chest_Menu, "Start Farming Chest", "AutoChest", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(Chest_Menu, "Stop If Items", "StopChest", false, { global = true, save = true })
	Funcs:CreateToggle(Chest_Menu, "Auto Hop Server On Chests", "AutoHopChest", false, { global = true, save = true })
	Funcs:CreateSlider(Chest_Menu, "Chest Hop Target Count", "ChestHopCount", 1, 50, 10, { global = true, save = true })
	Funcs:CreateToggle(Chest_Menu, "Stop Hop If Chalice / Fist", "StopHopChestIfChalice", true, { global = true, save = true })

	local Home_Right = Tab.Home:addSection()
	local Settings_Menu = Home_Right:addMenu("Farm Settings")
	Funcs:CreateSlider(Settings_Menu, "Tweening Speed", "TweenSpeed", 10, 250, 230, { global = true })
	Funcs:CreateToggle(Settings_Menu, "Lock Anchored Y", "ForceAnchoredY", false, { locked = true, save = true, global = true })
	Funcs:CreateToggle(Settings_Menu, "Bypass TP ", "BypassTP", false, { locked = true, save = true, global = true })
	Funcs:CreateSlider(Settings_Menu, "Farm Distance", "PosY", 0, 30, 18, { global = true })
	Funcs:CreateSlider(Settings_Menu, "Bring Radius", "BringMonsterRadius", 150, 400, 350, { global = true })
	Funcs:CreateDropdown(Settings_Menu, "Pos Method", "PosMethod", "Above", { "Above", "Orbit" }, { global = true })
	Funcs:CreateToggle(Settings_Menu, "Start Bring", "BringMonster", true, { global = true, save = true })
	Funcs:CreateDropdown(Settings_Menu, "Attack Method", "FastSettings", "Fast Attack", { "Fast Attack", "Legit Attack" }, { global = true })
	Funcs:CreateSlider(Settings_Menu, "Fast Attack Delay", "FastAttackDelay", 0, 1, 0, { global = true, step = 0.01 })
	Funcs:CreateToggle(Settings_Menu, "Fast Attack", "AutoAttack", true, { global = true, save = true })
	Funcs:CreateToggle(Settings_Menu, "Quantum Attack", "QuantumAttack", false, { global = true })
	Funcs:CreateToggle(Settings_Menu, "Auto Attack Gun", "AutoAttackGun", true, { global = true, save = true })
	Funcs:CreateDropdown(Settings_Menu, "Dragonstorm Mode", "DragonstormMode", "Spread Damage", { "Spread Damage", "Single Damage" }, { global = true, save = true, description = "Choose between Spread Damage or Single Damage for Dragonstorm gun" })
	Funcs:CreateSlider(Settings_Menu, "Gun Shoot Amount", "ShootAmount", 1, 10, 1, { global = true, save = true, description = "Number of shots to fire per attack cycle" })
	Funcs:CreateToggle(Settings_Menu, "Remove Fast Attack Animation", "RemoveAnimationFast", true, { global = true, save = true })
	Funcs:CreateToggle(Settings_Menu, "attack mobs", "attackmobs", true, { global = true, save = true })
	Funcs:CreateToggle(Settings_Menu, "attack players", "attackplayers", true, { global = true, save = true })
	Funcs:CreateToggle(Settings_Menu, "Auto Activate Observation Haki", "AutoActivateObservationHaki", false, { global = true, save = true })
	Funcs:CreateToggle(Settings_Menu, "Auto Set Spawn Point", "AutoSetSpawnPoint", false, { global = true, save = true })
	Funcs:CreateToggle(Settings_Menu, "Debounce Quests", "QuestDebounce", false, { global = true })
	Funcs:CreateToggle(Settings_Menu, "Bypass Get Quest", "BypassGetQuest", false, { global = true, save = true, description = "Gets the quest without teleporting to the quest NPC" })
	Funcs:CreateDropdown(Settings_Menu, "Select Team", "TeamSelectLoad", 1, { "Pirates", "Marines" }, { global = true })
	Funcs:CreateToggle(Settings_Menu, "Auto Load Script on Load", "AutoLoadScriptonLoad", false, { global = true, save = true, description = "Works on higher unc executors", callback = Actions.OnAutoLoadScript })
	Funcs:CreateToggle(Settings_Menu, "Disable Damage Counter", "DisableDamageCounter", false, { callback = Actions.ToggleDamageCounter })
	Funcs:CreateToggle(Settings_Menu, "Disable Notifications", "DisableNotifications", false, { callback = Actions.ToggleNotifications })
	Funcs:CreateToggle(Settings_Menu, "Walk in Water", "Water", true, { callback = Actions.ToggleWalkInWater })
	Funcs:CreateSlider(Settings_Menu, "Server Hop Delay (s)", "HopDelay", 1, 60, 10, { global = true, save = true, description = "Delay in seconds before hopping servers" })
	Funcs:CreateToggle(Settings_Menu, "Auto Hop when 30mins", "AutoHopwhen30mins", false, { locked = true, global = true, save = true, callback = Actions.OnAutoHop30Mins })
	Funcs:CreateToggle(Settings_Menu, "Auto Hop When Admin Joined", "HopWhenAdmin", true, { callback = Actions.ToggleHopAdmin })
	Funcs:CreateToggle(Settings_Menu, "Anti Afk", "AntiAFK", true, { callback = Actions.ToggleAntiAFK })
	if Actions.RemoveEffects then
		Settings_Menu:addButton("Remove Effects", Actions.RemoveEffects)
	end

	local Skills_Menu = Home_Right:addMenu("Farm Settings")
	Funcs:CreateDropdown(Skills_Menu, "Select Skills", "SelectSkills", "Blox Fruit", { "Blox Fruit", "Melee", "Sword", "Gun" }, { global = true }, true)
	Funcs:CreateDropdown(Skills_Menu, "Blox Fruit Skills", "BloxFruitKeys", "Z", { "Z", "X", "C", "V", "F" }, { global = true }, true)
	Funcs:CreateDropdown(Skills_Menu, "Melee Skills", "MeleeKeys", "Z", { "Z", "X", "C" }, { global = true }, true)
	Funcs:CreateDropdown(Skills_Menu, "Sword Skills", "SwordKeys", "Z", { "Z", "X" }, { global = true }, true)
	Funcs:CreateDropdown(Skills_Menu, "Gun Skills", "GunKeys", "Z", { "Z", "X" }, { global = true }, true)
	Funcs:CreateToggle(Skills_Menu, "Auto Use Skills", "AutoSkills", false, { global = true, save = true })

	local SkillsTime_Menu = Home_Right:addMenu("Skills Settings")
	Funcs:CreateSlider(SkillsTime_Menu, "Z Hold Time (ms)", "HoldTime_Z", 0, 5, 0, { global = true, save = true, step = 0.1 })
	Funcs:CreateSlider(SkillsTime_Menu, "X Hold Time (ms)", "HoldTime_X", 0, 5, 0, { global = true, save = true, step = 0.1 })
	Funcs:CreateSlider(SkillsTime_Menu, "C Hold Time (ms)", "HoldTime_C", 0, 5, 0, { global = true, save = true, step = 0.1 })
	Funcs:CreateSlider(SkillsTime_Menu, "V Hold Time (ms)", "HoldTime_V", 0, 5, 0, { global = true, save = true, step = 0.1 })
	Funcs:CreateSlider(SkillsTime_Menu, "F Hold Time (ms)", "HoldTime_F", 0, 5, 0, { global = true, save = true, step = 0.1 })
	Funcs:CreateSlider(SkillsTime_Menu, "Blox Fruit Skill Delay (ms)", "BloxFruitDelay", 0, 5, 0, { global = true, save = true, step = 0.1 })
	Funcs:CreateSlider(SkillsTime_Menu, "Melee Skill Delay (ms)", "MeleeDelay", 0, 5, 0, { global = true, save = true, step = 0.1 })
	Funcs:CreateSlider(SkillsTime_Menu, "Sword Skill Delay (ms)", "SwordDelay", 0, 5, 0, { global = true, save = true, step = 0.1 })
	Funcs:CreateSlider(SkillsTime_Menu, "Gun Skill Delay (ms)", "GunDelay", 0, 5, 0, { global = true, save = true, step = 0.1 })
end

function UITabs.BuildSub(Tab, ctx)
	local Funcs = ctx.Funcs

	local Sub_Left = Tab.Sub:addSection()
	local WorldFarm_Menu = Sub_Left:addMenu("World Farm")
	Funcs:CreateToggle(WorldFarm_Menu, "Auto Second Sea Quest", "AutoSecondSea", false, { global = true, stop = true })
	Funcs:CreateToggle(WorldFarm_Menu, "Auto Third Sea Quest", "AutoThirdSea", false, { global = true, stop = true })

	local QuestFarm_Menu = Sub_Left:addMenu("Quest Farm")
	Funcs:CreateToggle(QuestFarm_Menu, "Complete Saber Quest", "AutoUnlockSaber", false, { global = true, stop = true })
	Funcs:CreateToggle(QuestFarm_Menu, "Complete Bartilo Quest", "AutoBartiloQuest", false, { global = true, stop = true })
	Funcs:CreateToggle(QuestFarm_Menu, "Complete Citizen Quest", "CompleteCitizenQuest", false, { global = true, stop = true })
	Funcs:CreateToggle(QuestFarm_Menu, "Complete Rainbow Haki Quest", "GetRainbowHaki", false, { global = true, stop = true })

	local SubItem_Menu = Sub_Left:addMenu("Items Farm")
	Funcs:CreateToggle(SubItem_Menu, "Auto Get Yama (Fully)", "AutoYama", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(SubItem_Menu, "Auto Get Tushita (Fully)", "AutoTushita", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(SubItem_Menu, "Auto Get CDK (Fully)", "AutoCDKQuest", false, { global = true, locked = true, stop = true, save = true, description = "don't turn on remove fog while using this function" })
	Funcs:CreateToggle(SubItem_Menu, "Auto Get Rengoku (Fully)", "AutoRengoku", false, { global = true, stop = true })
	Funcs:CreateToggle(SubItem_Menu, "Auto Get TTK (Fully)", "AutoTTK", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(SubItem_Menu, "Auto Evolve DarkBlade (V2)", "AutoGetDBV2", false, { locked = true, global = true, stop = true })
	Funcs:CreateToggle(SubItem_Menu, "Auto Shark Anchor (Fully)", "AutoSharkAnchor", false, { locked = true, global = true, stop = true })
	Funcs:CreateToggle(SubItem_Menu, "Auto Get Skull Guitar (Fully)", "AutoGetSkullGuitar", false, { global = true, locked = true, save = true, stop = true })
	Funcs:CreateToggle(SubItem_Menu, "Ignore Material Farm for Skull Guitar", "IgnoreMaterialFarmGuitar", false, { global = true, locked = true, stop = true })

	local SwordMastery_Menu = Sub_Left:addMenu("Sword Mastery")
	Funcs:CreateSlider(SwordMastery_Menu, "Select Sword Mastery", "SelectSwordMastery", 100, 600, 600, { locked = true, global = true })
	Funcs:CreateToggle(SwordMastery_Menu, "Auto Mastery Swords (Fully)", "AutoMasterySwords", false, { global = true, save = true })

	local FightStyle_Menu = Sub_Left:addMenu("Fight Style Obtainment")
	Funcs:CreateToggle(FightStyle_Menu, "Auto Death Step", "AutoDeathStep", false, { global = true, stop = true })
	Funcs:CreateToggle(FightStyle_Menu, "Auto Sharkman Karate", "AutoSharkmanKarate", false, { global = true, stop = true })
	Funcs:CreateToggle(FightStyle_Menu, "Auto Electric Claw", "AutoElectricClaw", false, { global = true, stop = true })
	Funcs:CreateToggle(FightStyle_Menu, "Auto Dragon Talon", "AutoDragonTalon", false, { global = true, stop = true })

	local Sub_Right = Tab.Sub:addSection()
	local RaidFarm_Menu = Sub_Right:addMenu("Timely Farm")
	Funcs:CreateToggle(RaidFarm_Menu, "Auto Elite Hunter", "AutoTaskEliteHunter", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(RaidFarm_Menu, "Auto Factory Raid", "AutoFactoryRaid", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(RaidFarm_Menu, "Auto Pirate Raid", "AutoFarmPirateRaid", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(RaidFarm_Menu, "Auto Soul Reaper", "AutoSoulReaper", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(RaidFarm_Menu, "Auto Darkbeard", "AutoDarkbeard", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(RaidFarm_Menu, "Auto Greybeard", "AutoGreybeard", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(RaidFarm_Menu, "Auto Cursed Captain", "AutoCursedCaptain", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(RaidFarm_Menu, "Auto Open Colors Plate", "AutoOpenColorsTask", false, { global = true, save = false, stop = true })
	Funcs:CreateToggle(RaidFarm_Menu, "Auto True Form Rip Indra", "AutoRipIndra", false, { global = true, save = true, stop = true })

	local TasksFarm_Menu = Sub_Right:addMenu("Other Farm")
	Funcs:CreateToggle(TasksFarm_Menu, "Start Farm Observation", "AutoFarmObservation", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(TasksFarm_Menu, "Auto Get Observation V2", "AutoKenV2", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(TasksFarm_Menu, "Farm Observation Hopping", "StartObsHop", false, { global = true, save = true })
	Funcs:CreateToggle(TasksFarm_Menu, "Auto Dummy Training", "DummyTraining", false, { global = true, save = true, stop = true })
end

function UITabs.BuildSeaEvents(Tab, ctx)
	local Funcs = ctx.Funcs
	local Module = ctx.Module
	local Data = ctx.Data or {}
	local Actions = ctx.Actions or {}

	local SEvent_Left = Tab.Sevent:addSection()
	local Mirage_Menu = SEvent_Left:addMenu("Mirage Event")
	Funcs:CreateToggle(Mirage_Menu, "Auto Find Mirage Island", "AutoFindMirageIsland", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(Mirage_Menu, "Teleport to Mirage", "AutoTeleportMirage", false, { global = true, save = true, stop = true })

	local Kitsune_Menu = SEvent_Left:addMenu("Kitsune Event")
	Funcs:CreateToggle(Kitsune_Menu, "Auto Find Kitsune Island", "AutoFindKitsuneIsland", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(Kitsune_Menu, "Teleport to Shrine", "AutoTeleportKitsune", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(Kitsune_Menu, "Auto Collect Azure Embers", "CollectAzure", false, { global = true, save = true, stop = true })
	Module._BlueMoonState = "FIND_ISLAND"
	Funcs:CreateToggle(Kitsune_Menu, "Auto Kitsune Farm", "AutoBlueMoonFarm", false, { global = true, lock = true, save = true, stop = true })
	Funcs:CreateSlider(Kitsune_Menu, "Set Azure Ember", "SetAzureEmber", 1, 25, 1, { global = true })
	Funcs:CreateToggle(Kitsune_Menu, "Auto Trade Azure Ember", "TradeAzureEmber", false, { global = true, save = true })

	local Leviatan_Menu = SEvent_Left:addMenu("Leviathan Hunt")
	Leviatan_Menu:addButton("Bribe", Actions.BribeLeviathan or function() end)
	local FindLeviathan = Funcs:CreateToggle(Leviatan_Menu, "Auto Find Leviathan", "AutoFindLeviatan", false, { locked = true, global = true, stop = true })
	Module._FindLeviathan = FindLeviathan
	Funcs:CreateToggle(Leviatan_Menu, "Ignore Sea Events While Finding", "AutoIgnoreSeaEventsLeviathan", false, { global = true, save = true, description = "Ignores sea beasts, sharks, and ships so boat sails uninterrupted to Leviathan" })
	Funcs:CreateToggle(Leviatan_Menu, "Auto Kill Leviathan", "AutoKillLeviathan", false, { locked = true, global = true, stop = true })
	Funcs:CreateToggle(Leviatan_Menu, "Auto Sail back to Tiki", "AutoSailbacktoTiki", false, { locked = true, global = true, stop = true })

	local SEvent_Right = Tab.Sevent:addSection()
	local SeaFarm_Menu = SEvent_Right:addMenu("Sea Farm")
	Funcs:CreateDropdown(SeaFarm_Menu, "Select Boat", "BoatSelected", "PirateBrigade", Data.BoatsList or {}, { global = true, save = true })
	Funcs:CreateDropdown(SeaFarm_Menu, "Select Zone", "SeaLevelSelected", 6, Data.ZoneList or {}, { global = true })
	Funcs:CreateSlider(SeaFarm_Menu, "Boat Height", "BoatPosY", 0, 150, 31, { locked = true, global = true })
	Funcs:CreateSlider(SeaFarm_Menu, "Boat Speed", "SpeedBoat", 10, 250, 230, { global = true })
	Funcs:CreateDropdown(SeaFarm_Menu, "Sea Event Targets", "SeaEventTargets", 1, Data.SeaEventTargets or {}, { global = true }, true)

	local BoatTargetList = Actions.GetAllBoats and Actions.GetAllBoats() or { "My Boat" }
	local BoatTargetDropdown = Funcs:CreateDropdown(SeaFarm_Menu, "Select Owned Boat", "SailTargetBoat", "My Boat", BoatTargetList, { global = true })
	SeaFarm_Menu:addButton("Refresh Boats", function()
		if Actions.GetAllBoats then
			BoatTargetList = Actions.GetAllBoats()
			BoatTargetDropdown:Refresh(BoatTargetList)
		end
	end)
	Funcs:CreateToggle(SeaFarm_Menu, "Auto Drive", "AutoSail", false, { global = true, stop = true })
	SeaFarm_Menu:addButton("Buy New Boat", Actions.BuyNewBoat or function() end)
	Funcs:CreateToggle(SeaFarm_Menu, "Auto Farm Sea Events", "AutoFarmSeaEvents", false, { global = true, description = "don't turn off Auto Drive when farming sea events, it's connected" })
	Funcs:CreateToggle(SeaFarm_Menu, "Protect Boat (Float in Combat)", "ProtectBoat", true, { global = true, save = true, description = "Floats your boat high in the air when fighting sea events to prevent damage" })
	Funcs:CreateToggle(SeaFarm_Menu, "Auto Buy New Boat When dies", "AutoBuyNewBoatWhendies", false, { global = true })
	Funcs:CreateToggle(SeaFarm_Menu, "Auto Reset Charater if boat destroyed", "ResetPlayerdestroyboat", false, { global = true })
	Funcs:CreateToggle(SeaFarm_Menu, "Auto Dodge Terror Shark", "DodgeTerror", true, { global = true, save = true })
	Funcs:CreateToggle(SeaFarm_Menu, "Auto Dodge Seabeast", "DodgefSeabeast", true, { global = true, save = true })
	Funcs:CreateToggle(SeaFarm_Menu, "Use M1 DragonStorm for Seabeast/ships", "UseDragonSforSeabeasts", false, { global = true })
	Funcs:CreateSlider(SeaFarm_Menu, "Manual Speed", "ManualBoatSpeed", 20, 250, 150, { global = true, save = true })
	Funcs:CreateToggle(SeaFarm_Menu, "Manual Increase Boat Speed", "ManualIncreaseBoatSpeed", false, { global = true, save = true })

	local Fishing_Menu = SEvent_Right:addMenu("Fishing")
	Funcs:CreateDropdown(Fishing_Menu, "Fishing Rods", "SelectedRod", 1, Data.RodsList or {}, { global = true })
	Funcs:CreateDropdown(Fishing_Menu, "Baits", "SelectedBait", 1, Data.BaitsList or {}, { global = true })
	Fishing_Menu:addButton("Open Fish Index", Actions.OpenFishIndex or function() end)
	Funcs:CreateToggle(Fishing_Menu, "Auto Fishing", "Auto_Fishing", false, { global = true })
	Funcs:CreateToggle(Fishing_Menu, "Auto Catch Chest", "AutoGetChest", false, { global = true })
	Funcs:CreateToggle(Fishing_Menu, "Auto Craft Bait", "AutoCraftBait", false, { global = true })
	Funcs:CreateToggle(Fishing_Menu, "Auto Get / Complete Angler Quest", "AutoGetAnglerQuest", false, { global = true, save = true })
	Funcs:CreateToggle(Fishing_Menu, "Auto Sell Fish", "AutoSellFish", false, { global = true })
	Funcs:CreateToggle(Fishing_Menu, "Auto Use Rod Skill", "AutoUseRodSkill", false, { global = true })

	local Slap_Menu = SEvent_Right:addMenu("FishSlap Minigame")
	Funcs:CreateToggle(Slap_Menu, "Auto Fish Slap", "AutoSlap", false, { global = true })
end

function UITabs.BuildPlayer(Tab, ctx)
	local Funcs = ctx.Funcs
	local Settings = ctx.Settings
	local Module = ctx.Module
	local Actions = ctx.Actions or {}

	local Player_Left = Tab.Player:addSection()
	local PlayerStats_Menu = Player_Left:addMenu("Player Stats")
	local PlayerStat = PlayerStats_Menu:addLabel("Player Status", "Scanning for Information...")
	task.spawn(function()
		while task.wait(0.5) do
			if Actions.GetStatsInfo then
				PlayerStat:RefreshDesc(Actions.GetStatsInfo())
			end
		end
	end)

	Funcs:CreateSlider(PlayerStats_Menu, "Select Points", "PointsSlider", 0, 1000, 10, { global = true })
	Funcs:CreateToggle(PlayerStats_Menu, "Melee", "Melee", false, { global = true })
	Funcs:CreateToggle(PlayerStats_Menu, "Defense", "Defense", false, { global = true })
	Funcs:CreateToggle(PlayerStats_Menu, "Sword", "Sword", false, { global = true })
	Funcs:CreateToggle(PlayerStats_Menu, "Gun", "Gun", false, { global = true })
	Funcs:CreateToggle(PlayerStats_Menu, "Devil Fruit", "DemonFruit", false, { global = true })
	Funcs:CreateToggle(PlayerStats_Menu, "Start Adding Stats", "AutoStats", false, { global = true, callback = function(Value)
		if Value and Actions.AutoStats then Actions.AutoStats() end
	end })

	local ESP_Right = Tab.ESP:addSection()
	local ESP_Menu = ESP_Right:addMenu("ESP Menu")
	local Player_Right = Tab.Player:addSection()
	for _, esp in next, {
		{ "Players ESP", "ESPPlayer", "Player", ctx.PlayerESP },
		{ "Islands ESP", "ESPIsland", "Island", ctx.IslandESP },
		{ "Fruits ESP", "DevilFruitESP", "Fruit", ctx.FruitESP },
		{ "Chests ESP", "ESPChest", "Chest", ctx.ChestESP },
		{ "Berries ESP", "ESP_Berries", "Berry", ctx.BerryESP },
		{ "Natural Fruits ESP (Pineapple, etc.)", "ESP_RealFruits", "RealFruit", ctx.RealFruitESP }
	} do
		Funcs:CreateToggle(ESP_Menu, esp[1], esp[2], false, { callback = function(Value)
			Settings[esp[2]] = Value
			if not Value then
				if ctx.ClearESP then ctx.ClearESP(esp[3]) end
			else
				if esp[4] then esp[4]() end
			end
		end })
	end

	local PVP_Menu = Player_Right:addMenu("PVP Menu")
	local PlayerDropdown
	local function GetPList() return Actions.GetPlayerList and Actions.GetPlayerList() or { "Nearest" } end
	PlayerDropdown = Funcs:CreateDropdown(PVP_Menu, "Select Player", "SelectPlayer", 1, GetPList(), { global = true })
	PVP_Menu:addButton("Refresh Player List", function()
		if PlayerDropdown and PlayerDropdown.Refresh then
			PlayerDropdown:Refresh(GetPList())
		end
	end)

	Funcs:CreateToggle(PVP_Menu, "Cam Lock", "CamLock", false, { global = true, callback = Actions.OnCamLockToggle })
	Funcs:CreateToggle(PVP_Menu, "Spectate Player", "SpectatePlayer", false, { global = true, callback = Actions.OnSpectateToggle })
	Funcs:CreateToggle(PVP_Menu, "Teleport to Player", "TeleporttoPlayer", false, { global = true, stop = true, callback = Actions.OnTPPlayerToggle })
	Funcs:CreateToggle(PVP_Menu, "Enable Aimbot ", "EnableAimbot", false, { global = true })
	PVP_Menu:addButton("Get Player Quest", Actions.GetPlayerHunterQuest or function() end)

	local Server_Menu = Player_Right:addMenu("Server Menu")
	local ServerInfo = Server_Menu:addLabel("Server Status", "Loading..."); Module._ServerInfo = ServerInfo
	Server_Menu:addButton("Refresh Server Info", function()
		pcall(function()
			if Actions.StatusServer then ServerInfo:RefreshDesc(Actions.StatusServer()) end
		end)
	end)
	local PlayerInfo = Server_Menu:addLabel("Player Status", "Loading...")
	Server_Menu:addButton("Refresh Player Info", function()
		if Actions.PlayerStatus then PlayerInfo:RefreshDesc(Actions.PlayerStatus()) end
	end)
	local FruitStock = Server_Menu:addLabel("Fruit Stock", "Loading fruit stock...")
	Server_Menu:addButton("Refresh Fruit Stock", function()
		if Actions.GetFruitStock then FruitStock:RefreshDesc(Actions.GetFruitStock()) end
	end)
	task.spawn(function()
		task.wait(0.5)
		pcall(function()
			if Actions.StatusServer and ServerInfo then
				ServerInfo:RefreshDesc(Actions.StatusServer())
			end
		end)
	end)
end

function UITabs.BuildDragon(Tab, ctx)
	local Funcs = ctx.Funcs
	local Settings = ctx.Settings
	local Module = ctx.Module
	local Actions = ctx.Actions or {}

	local Dragon_Left = Tab.Dragon:addSection()
	local Berry_Menu = Dragon_Left:addMenu("Berry Farm")
	Funcs:CreateToggle(Berry_Menu, "Auto Collect Berries", "AutoBerrySafe", false, { global = true, stop = true })
	Funcs:CreateToggle(Berry_Menu, "Hop If No Berries", "HopIfNoBerries", false, { global = true, save = true })

	local Belt_Menu = Dragon_Left:addMenu("Belt Obtainment")
	Belt_Menu:addButton("Teleport to Dojo Trainer", Actions.TPDojoTrainer or function() end)
	Funcs:CreateToggle(Belt_Menu, "Auto White Belt", "AutoWhiteBelt", false, { global = true, stop = true })
	Funcs:CreateToggle(Belt_Menu, "Auto Purple Belt", "AutoPurpleBelt", false, { global = true, stop = true })

	local Dragon_Right = Tab.Dragon:addSection()
	local Prehistoric_Menu = Dragon_Right:addMenu("Prehistoric Event")
	local FindPrehistoricIsland = Funcs:CreateToggle(Prehistoric_Menu, "Auto Find Prehistoric Island", "AutoFindPrehistoricIsland", false, { global = true, save = true, stop = true })
	Module._FindPrehistoricIsland = FindPrehistoricIsland
	Funcs:CreateToggle(Prehistoric_Menu, "Teleport to Prehistoric Island", "AutoTeleportPrehistoric", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(Prehistoric_Menu, "Auto Complete Volcanic Event", "AutoVolcanicEvent", false, { global = true, stop = true })
	Funcs:CreateToggle(Prehistoric_Menu, "Use Skull Guitar for Volcano", "ShootGunVolcano", true, { global = true, save = true, description = "Uses Skull Guitar custom shoot to patch the volcano" })
	Funcs:CreateToggle(Prehistoric_Menu, "Auto Collect Bones", "AutoCollectBones", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(Prehistoric_Menu, "Auto Collect Dragon Eggs", "AutoCollectEgg", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(Prehistoric_Menu, "Auto Farm Blaze Ember", "AutoQuestBlaze", false, { global = true, save = true, stop = true })
	Funcs:CreateDropdown(Prehistoric_Menu, "Select Gun", "SelectGunBlaze", 1, { "Skull Guitar", "Bazooka" }, { global = true })
	Funcs:CreateToggle(Prehistoric_Menu, "Use Shoot Gun for tree quest", "ShootGunBlaze", false, { global = true, save = true })
	Prehistoric_Menu:addButton("Teleport to Dragon Hunter", Actions.TPDragonHunter or function() end)
	Prehistoric_Menu:addButton("Teleport to Dragon Wizard", Actions.TPDragonWizard or function() end)
	Funcs:CreateToggle(Prehistoric_Menu, "Auto Upgrade Dragon Talon", "AutoUpgradeDragonTalon", false, { callback = Actions.ToggleUpgradeDragonTalon })
	Prehistoric_Menu:addButton("Craft Volcanic Magnet", function() Actions.CraftPrehistoricItem("Volcanic Magnet") end)
	Prehistoric_Menu:addButton("Craft Dragonheart", function() Actions.CraftPrehistoricItem("Dragonheart") end)
	Prehistoric_Menu:addButton("Craft Dragonstorm", function() Actions.CraftPrehistoricItem("Dragonstorm") end)
	Prehistoric_Menu:addButton("Craft Dino Hood", function() Actions.CraftPrehistoricItem("DinoHood") end)
	Prehistoric_Menu:addButton("Craft T-Rex Skull", function() Actions.CraftPrehistoricItem("TRexSkull") end)

	local Draco_Menu = Dragon_Right:addMenu("Draco Race")
	local AutoTrialDracoToggle = Funcs:CreateToggle(Draco_Menu, "Teleport to Draco Trial", "AutoTrialDracoTP", false, { global = true, stop = true })
	Module._AutoTrialDracoToggle = AutoTrialDracoToggle
	Draco_Menu:addButton("Change to Draco Race", Actions.ChangeDracoRace or function() end)
	Funcs:CreateToggle(Draco_Menu, "Auto Draco Race V2 ", "AutoCollectFireFlowers", false, { global = true, stop = true })
	Funcs:CreateToggle(Draco_Menu, "Auto Complete Draco Trial", "AutoCompleteDracoTrial", false, { locked = true, global = true, stop = true })
end

function UITabs.BuildRaid(Tab, ctx)
	local Funcs = ctx.Funcs
	local Settings = ctx.Settings
	local Module = ctx.Module
	local Data = ctx.Data or {}
	local Actions = ctx.Actions or {}

	local Raid_Left = Tab.Raid:addSection()
	local Raid_Menu = Raid_Left:addMenu("Raid Menu")
	Funcs:CreateDropdown(Raid_Menu, "Raid Chip", "SelectRaid", 1, Data.Raids_Chip or {}, { global = true })
	Funcs:CreateToggle(Raid_Menu, "Auto Buy Chip", "AutoBuyChip", false, { global = true, save = true })
	local AutoRaidToggle = Funcs:CreateToggle(Raid_Menu, "Auto Complete Raid", "AutoRaidFull", false, { global = true, stop = true })
	Module._AutoRaidToggle = AutoRaidToggle
	Funcs:CreateToggle(Raid_Menu, "Instant Kill Islands 4-5 ", "InstantKillLateIslands", false, { locked = true, global = true })
	Funcs:CreateToggle(Raid_Menu, "Auto Unstore Below 1m Fruit", "AutoUnstoreBelowFruit", false, { global = true, save = true, description = "this will ignore fruit skins" })
	Funcs:CreateToggle(Raid_Menu, "Auto Awaken", "AutoAwaken", false, { global = true, save = true })
	Funcs:CreateSlider(Raid_Menu, "Frags Cap", "FragsCap", 1000, 1000000, 1000, { global = true })
	Funcs:CreateToggle(Raid_Menu, "Auto stop raid when fragments reach cap", "Autostopraid", false, { global = true, save = true })

	local Dungeon_Menu = Raid_Left:addMenu("Dungeon Menu")
	Funcs:CreateToggle(Dungeon_Menu, "Auto Unlock Difficulties", "AutoUnlockDifficulties", false, { global = true, save = true, description = "Automatically unlocks Hard and Challenge difficulties using Simulation Data" })
	Funcs:CreateToggle(Dungeon_Menu, "Auto Complete Dungeon", "AutoDungeonFull", false, { global = true, stop = true })
	Funcs:CreateToggle(Dungeon_Menu, "Auto Destroy Shrines and Vents", "AutoDungeonShrine", false, { global = true, stop = true })
	Funcs:CreateDropdown(Dungeon_Menu, "Select Cards", "CardsSelection", 1, Data.DungeonCards or {}, { global = true }, true)
	Funcs:CreateToggle(Dungeon_Menu, "Auto Select Cards", "AutoCardsDungeon", false, { global = true })
	Dungeon_Menu:addButton("Unlock Next Difficulty", Actions.UnlockDungeonDifficulty or function() end)
	Dungeon_Menu:addButton("Teleport to Dungeon Map", Actions.TPDungeonHub or function() end)
	Dungeon_Menu:addButton("Return to Previous Sea", Actions.TPDungeonBack or function() end)

	local Law_Menu = Raid_Left:addMenu("Law Menu")
	Funcs:CreateToggle(Law_Menu, "Start Law Raid Farm", "AutoLawRaid", false, { global = true, stop = true, save = true })

	local Raid_Right = Tab.Raid:addSection()
	local Fruit_Menu = Raid_Right:addMenu("Fruit Menu")
	Fruit_Menu:addButton("Open Normal Shop", Actions.OpenNormalFruitShop or function() end)
	Fruit_Menu:addButton("Open Advanced Shop", Actions.OpenAdvFruitShop or function() end)
	Funcs:CreateToggle(Fruit_Menu, "Auto Roll Fruit", "Random_Auto", false, { global = true, save = true })
	Funcs:CreateToggle(Fruit_Menu, "Auto Store Fruit", "AutoStoreFruit", false, { global = true, save = true })
	local FruitInfo = Fruit_Menu:addLabel("Fruit Spawn Status", "Scanning for fruit...")
	task.spawn(function()
		while task.wait(1.5) do
			if Actions.GetFruitSpawnStatus then
				FruitInfo:RefreshDesc(Actions.GetFruitSpawnStatus())
			end
		end
	end)
	Funcs:CreateToggle(Fruit_Menu, "Teleport to Fruit", "Tweenfruit", false, { global = true, save = true, stop = true })
	Funcs:CreateToggle(Fruit_Menu, "Hop If No Fruit In Server", "HopIfNoFruit", false, { global = true, save = true })
	Funcs:CreateSlider(Fruit_Menu, "Server Hop Delay (Fruit)", "HopDelay", 1, 60, 10, { global = true, save = true, description = "Delay in seconds before hopping when no fruit is found" })
	Funcs:CreateToggle(Fruit_Menu, "Fruit Notification", "FruitCheck", false, { global = true, save = true })
	Fruit_Menu:addButton("Teleport To Advanced Fruit Dealer", Actions.TPAdvFruitDealer or function() end)

	local Trinket_Menu = Raid_Right:addMenu("Trinkets & Refiner")
	Trinket_Menu:addButton("Buy Trinket", Actions.BuyTrinket or function() end)
	Funcs:CreateToggle(Trinket_Menu, "Auto Buy Trinkets", "AutoBuyTrinkets", false, { global = true, save = true, description = "Automatically buys trinkets when fragments/currency available" })
	Trinket_Menu:addButton("Fuse / Merge 3 Trinkets", Actions.FuseTrinkets or function() end)
	Funcs:CreateToggle(Trinket_Menu, "Auto Fuse / Merge Trinkets", "AutoFuseTrinkets", false, { global = true, save = true, description = "Automatically merges 3 matching trinkets to upgrade grade" })
	Trinket_Menu:addButton("Reforge / Refine Trinket", Actions.RefineTrinket or function() end)
	Funcs:CreateToggle(Trinket_Menu, "Auto Refine Trinket", "AutoRefineTrinkets", false, { global = true, save = true, description = "Automatically rerolls/refines trinket stats" })
	Trinket_Menu:addButton("Open Trinket Merge GUI", Actions.OpenTrinketMergeGUI or function() end)
	Trinket_Menu:addButton("Open Trinket Refiner GUI", Actions.OpenTrinketRefineGUI or function() end)
	Trinket_Menu:addButton("Open Trinket Scrap / Trash GUI", Actions.OpenTrinketScrapGUI or function() end)
	Funcs:CreateToggle(Trinket_Menu, "Auto Scrap Junk Trinkets", "AutoScrapTrinkets", false, { global = true, save = true, description = "Automatically scraps surplus trinkets for simulation data" })
end

function UITabs.BuildTrial(Tab, ctx)
	local Funcs = ctx.Funcs
	local Data = ctx.Data or {}
	local Actions = ctx.Actions or {}

	local Trial_Left = Tab.Trial:addSection()
	local Trial = Trial_Left:addMenu("Trials")
	if Actions.InitTempleOfTime then Actions.InitTempleOfTime() end
	Trial:addButton("Go to Race Door", Actions.TPRaceDoor or function() end)
	Funcs:CreateToggle(Trial, "Auto (Activate) Race", "AutoActiveRacenear", false, { global = true, description = "instantly activates the race the moment 2+ accounts are ready there" })
	Funcs:CreateToggle(Trial, "Auto Complete Trials", "AutoFinishTrial", false, { global = true, stop = true })
	Funcs:CreateToggle(Trial, "Kill Players after Trial", "AutoKillPlayerinTrial", false, { global = true, stop = true })
	Trial:addButton("Reset Character", Actions.ResetCharHead or function() end)
	Funcs:CreateToggle(Trial, "Auto Choose Gear", "AutoChooseGear", false, { global = true, stop = true, description = "Automatically selects and places your gear in the Ancient Clock upon winning the trial" })
	Funcs:CreateDropdown(Trial, "Train Method", "TrainMethod", "Bones", Data.TrainMethods or { "Bones", "Cakes" }, { global = true })
	Funcs:CreateToggle(Trial, "Start Auto Train", "AutoTrainGear", false, { global = true, stop = true })
	Funcs:CreateToggle(Trial, "Auto Pull Lever (Fully)", "AutoFullyPullLever", false, { locked = true, global = true, save = true, stop = true })
	Funcs:CreateToggle(Trial, "Teleport To Blue Gear", "TweenMGear", false, { global = true })

	local Tp = Trial_Left:addMenu("Area")
	Tp:addButton("Teleport to Top of Great Tree", function() Actions.TPTrialArea("GreatTree") end)
	Tp:addButton("Teleport to Temple of Time", function() Actions.TPTrialArea("TempleOfTime") end)
	Tp:addButton("Teleport to Ancient One", function() Actions.TPTrialArea("AncientOne") end)
	Tp:addButton("Teleport to Lever Pull", function() Actions.TPTrialArea("LeverPull") end)
	Tp:addButton("Teleport to Safe Zone", function() Actions.TPTrialArea("SafeZone") end)
	Tp:addButton("Teleport back to Pvp Zone", function() Actions.TPTrialArea("PvpZone") end)
	Tp:addButton("Teleport to Clock", function() Actions.TPTrialArea("Clock") end)

	local Trial_Right = Tab.Trial:addSection()
	local MTrial = Trial_Right:addMenu("Misc Trial")
	Funcs:CreateToggle(MTrial, "Auto Upgrade Gear", "BuyGear", false, { global = true })
	Funcs:CreateToggle(MTrial, "Auto Activate V3", "AutoAgility", false, { global = true, save = true })
	Funcs:CreateToggle(MTrial, "Auto Activate V4", "AutoActiveRaceV4", false, { global = true, save = true })
	Funcs:CreateToggle(MTrial, "Auto Look Moon", "AutoLookMoon", false, { global = true })

	local Upgrades = Trial_Right:addMenu("Upgrades")
	Funcs:CreateToggle(Upgrades, "Auto Race Evolve V2", "AutoStartRaceV2", false, { global = true, stop = true })
	Funcs:CreateToggle(Upgrades, "Auto Race Evolve V3", "AutoStartRaceV3", false, { global = true, stop = true })

	local raceobt = Trial_Right:addMenu("Race Obtainment")
	Funcs:CreateToggle(raceobt, "Auto Get Ghoul Race [Fully]", "AutoGetGhoulRace", false, { global = true, stop = true })
	Funcs:CreateToggle(raceobt, "Auto Get Cyborg Race [Fully]", "AutoGetCyborgRace", false, { global = true, stop = true })
end

function UITabs.BuildTravel(Tab, ctx)
	local Funcs = ctx.Funcs
	local Settings = ctx.Settings
	local Module = ctx.Module
	local Data = ctx.Data or {}
	local Actions = ctx.Actions or {}

	local Travel_Left = Tab.Travel:addSection()
	local World = Travel_Left:addMenu("World Travel")
	World:addButton("Teleport to World 1", function() Module:FireInvoke("TravelMain") end)
	World:addButton("Teleport to World 2", function() Module:FireInvoke("TravelDressrosa") end)
	World:addButton("Teleport to World 3", function() Module:FireInvoke("TravelZou") end)

	local Island = Travel_Left:addMenu("Island Travel")
	Module._ActiveIslands = Data.ActiveIslands or {}
	Funcs:CreateDropdown(Island, "Select Island", "TeleportIslandSelect", "walang kayo sorry", Data.IslandsList or {}, { global = true })
	local TravelToggle = Funcs:CreateToggle(Island, "Start Traveling", "TeleportToIsland", false, { global = true, stop = true })
	Module._TravelToggle = TravelToggle

	local NPCT = Travel_Left:addMenu("NPC Travel")
	Funcs:CreateDropdown(NPCT, "Select Npc", "NpcTween", 1, Data.NPCList or {}, { global = true })
	Funcs:CreateToggle(NPCT, "Start Traveling", "TPtoNPC", false, { global = true, stop = true })

	local Travel_Right = Tab.Travel:addSection()
	local Server = Travel_Right:addMenu("Server Travel")
	Funcs:CreateTextbox(Server, "JobID [" .. game.PlaceId .. "]", "JobID", { save = false, callback = Actions.TeleportJobID })
	Funcs:CreateTextbox(Server, "Quantum Premium [" .. game.PlaceId .. "]", "QuantumPremium", { save = false, callback = Actions.TeleportQuantumPremium })
	Server:addButton("Copy Current Job ID", function() setclipboard(tostring(game.JobId)) end)

	local MServer = Travel_Right:addMenu("Misc Travel")
	MServer:addButton("Rejoin Server", Actions.RejoinServer or function() end)
	MServer:addButton("Server Hop, Random Server", Actions.ServerHop or function() end)

	local QJoiner = Travel_Right:addMenu("Quantum Joiner")
	QJoiner:addButton("Join Full Moon Server", function() Actions.JoinAPI("FullMoon") end)
	QJoiner:addButton("Join Near Full Moon Server", function() Actions.JoinAPI("NearFullMoon") end)
	QJoiner:addButton("Join Mirage Island Server", function() Actions.JoinAPI("mirage") end)
	QJoiner:addButton("Join Elite Hunter Server", function() Actions.JoinAPI("elites") end)
	QJoiner:addButton("Join Kitsune Island Server", function() Actions.JoinAPI("kitsune") end)
	QJoiner:addButton("Join Prehistoric Island Server", function() Actions.JoinAPI("prehistoric") end)
	QJoiner:addButton("Join Factory Raid Server", function() Actions.JoinAPI("factory") end)
	QJoiner:addButton("Join 4 Hours Server", function() Actions.JoinAPI("fourhours") end)
	QJoiner:addButton("Join Castle Raid Server", function() Actions.JoinAPI("pirate") end)
	Funcs:CreateDropdown(QJoiner, "Select Legendary Sword", "SelectLegendarySword", 1, Data.LegendarySwordNames or { "Shizu", "Oroshi", "Saishi" }, { global = true })
	QJoiner:addButton("Join Legendary Sword Server", function() Actions.JoinAPI("legendarysword") end)
	QJoiner:addButton("Join Fruit Server", function() Actions.JoinAPI("fruit") end)
	Funcs:CreateDropdown(QJoiner, "Select Boss", "SelectBosstoHop", 1, Data.BossHopNames or {}, { global = true })
	QJoiner:addButton("Join Raid Boss Server", Actions.JoinRaidBossServer or function() end)

	local AFKQJoiner = Travel_Right:addMenu("AFK Quantum Joiner")
	Funcs:CreateToggle(AFKQJoiner, "Auto Afk Join Castle Raid", "AutoAfkJoinCastleRaid", false, { locked = true, save = true, global = true })
	Funcs:CreateToggle(AFKQJoiner, "Auto Afk Join Factory Raid", "AutoAfkJoinFactoryRaid", false, { locked = true, global = true, save = true })
	Funcs:CreateToggle(AFKQJoiner, "Auto Afk Join Boss Raid", "AutoAfkJoinBossRaid", false, { locked = true, global = true, save = true })
	Funcs:CreateToggle(AFKQJoiner, "Auto Afk Join Elite Hunter", "AutoAfkJoinEliteHunter", false, { locked = true, global = true, save = true })
	Funcs:CreateToggle(AFKQJoiner, "Stop Hop If Chalice / Fist", "StopHopEliteIfChalice", true, { global = true, save = true })
end

function UITabs.BuildShop(Tab, ctx)
	local Funcs = ctx.Funcs
	local Settings = ctx.Settings
	local Data = ctx.Data or {}
	local Actions = ctx.Actions or {}

	local Shop_Left = Tab.Shop:addSection()
	local Selection = Shop_Left:addMenu("Selection Shop")
	Funcs:CreateDropdown(Selection, "Select Melee", "SelectMelee", 1, Data.MeleeNames or {}, { global = true })
	Funcs:CreateToggle(Selection, "Auto Buy Melee", "AutoBuyMelee", false, { global = true, stop = true })
	Funcs:CreateDropdown(Selection, "Abilities", "BuyAbility", "Geppo", Data.AbilityNames or {}, { global = true })
	Selection:addButton("Buy Ability", function() if Settings.BuyAbility and Actions.BuyItem then Actions.BuyItem(Settings.BuyAbility, "Ability") end end)
	Funcs:CreateDropdown(Selection, "Gun list", "GunSelect", "Slingshot", Data.GunNames or {}, { global = true })
	Selection:addButton("Buy Gun", function() if Settings.GunSelect and Actions.BuyItem then Actions.BuyItem(Settings.GunSelect, "Gun") end end)
	Funcs:CreateDropdown(Selection, "Accessories", "BuyAccessories", 1, Data.AccessoryNames or {}, { global = true })
	Selection:addButton("Buy Accessory", function() if Settings.BuyAccessories and Actions.BuyItem then Actions.BuyItem(Settings.BuyAccessories, "Accessory") end end)

	local ItemShop = Shop_Left:addMenu("Item Shop")
	Funcs:CreateToggle(ItemShop, "Buy Haki Color", "AutoBuyEnchancementColor", false, { global = true, save = true })
	Funcs:CreateToggle(ItemShop, "Buy Legendary Sword", "BuyLegendSword", false, { global = true, save = true })
	Funcs:CreateToggle(ItemShop, "Buy True Triple Katana", "BuyTTK", false, { global = true, save = true })

	local Shop_Right = Tab.Shop:addSection()
	local FruitDealerShop = Shop_Right:addMenu("Normal Fruit Dealer")
	Funcs:CreateDropdown(FruitDealerShop, "Select Fruit to Buy", "SelectFruitDealerFruit", "Buddha-Buddha", Data.DealerFruitList or {}, { global = true, save = true })
	Funcs:CreateToggle(FruitDealerShop, "Auto Buy Fruit (Normal Dealer)", "AutoBuyFruitDealer", false, { global = true, save = true })
	FruitDealerShop:addButton("Buy Selected Fruit", Actions.BuySelectedFruit or function() end)

	local RaceShop = Shop_Right:addMenu("Race Shop")
	RaceShop:addButton("Cyborg Race", Actions.BuyCyborgRace or function() end)
	RaceShop:addButton("Ghoul Race", Actions.BuyGhoulRace or function() end)

	local FragShop = Shop_Right:addMenu("Fragment Shop")
	FragShop:addButton("Reroll Race", function() if Actions.BuyItem then Actions.BuyItem("Race Rerol", "Frags") end end)
	FragShop:addButton("Reset Player Stats", function() if Actions.BuyItem then Actions.BuyItem("Reset Stats", "Frags") end end)

	local ScrollShop = Shop_Right:addMenu("Scroll Crafting & Trade")
	Funcs:CreateDropdown(ScrollShop, "Select Scroll", "SelectScrollType", "Common Scroll", { "Common Scroll", "Rare Scroll", "Legendary Scroll", "Mythical Scroll" }, { global = true, save = true })
	Funcs:CreateSlider(ScrollShop, "Craft Amount", "ScrollCraftAmount", 1, 10, 1, { global = true })
	ScrollShop:addButton("Craft Selected Scroll", Actions.CraftScroll or function() end)
	Funcs:CreateToggle(ScrollShop, "Auto Craft Selected Scroll", "AutoCraftScrolls", false, { global = true, save = true, description = "Automatically crafts scrolls when you have sufficient materials" })
end

function UITabs.BuildMisc(Tab, ctx)
	local Funcs = ctx.Funcs
	local Settings = ctx.Settings
	local Module = ctx.Module
	local Data = ctx.Data or {}
	local Actions = ctx.Actions or {}

	local Misc_Left = Tab.Misc:addSection()
	local TeamSelection = Misc_Left:addMenu("Team Selection")
	TeamSelection:addButton("Join Marines Team", function() Module:FireInvoke("SetTeam", "Marines") end)
	TeamSelection:addButton("Join Pirates Team", function() Module:FireInvoke("SetTeam", "Pirates") end)

	local OpenGuis = Misc_Left:addMenu("Menu Openings")
	OpenGuis:addButton("Open Title Names", Actions.OpenTitleNames or function() end)
	OpenGuis:addButton("Open Awakenings", Actions.OpenAwakenings or function() end)
	OpenGuis:addButton("Open Haki Colors", Actions.OpenHakiColors or function() end)

	local FakeAdmin = Misc_Left:addMenu("Fake Admin")
	FakeAdmin:addButtonGrid("Admin Panel", Data.AdminPanelGrid or {})

	local Misc_Right = Tab.Misc:addSection()
	local Client_Menu = Misc_Right:addMenu("Players Clients")
	Funcs:CreateToggle(Client_Menu, "Remove Observation Effect", "RemoveObservationEffect", false, { global = true, save = true })
	Funcs:CreateSlider(Client_Menu, "Walk Speed", "WalkSpeed", 50, 500, 50, { callback = Actions.SetWalkSpeed })
	Funcs:CreateSlider(Client_Menu, "Jump Power", "JumpPower", 50, 500, 50, { callback = Actions.SetJumpPower })
	Funcs:CreateToggle(Client_Menu, "X-ray Vision", "XrayVision", false, { callback = Actions.ToggleXray })
	Funcs:CreateToggle(Client_Menu, "Infinite Zoom", "InfiniteZoom", false, { callback = Actions.ToggleInfiniteZoom })
	Funcs:CreateToggle(Client_Menu, "White Screen", "White_Screen", false, { callback = Actions.ToggleWhiteScreen })
	Funcs:CreateToggle(Client_Menu, "Black Screen", "BlackScreen", false, { callback = Actions.ToggleBlackScreen })
	Client_Menu:addButton("Redeem all Codes", Actions.RedeemAllCodes or function() end)
	Funcs:CreateToggle(Client_Menu, "Remove Fog", "NoFog", false, { global = true, save = true })
	Client_Menu:addButton("Force FPS BOOST", Actions.ForceFPSBoost or function() end)
	Client_Menu:addButton("Developer Console", Actions.OpenDevConsole or function() end)
	Client_Menu:addButton("Clean Memory / Free RAM (GC)", Actions.CleanMemory or function() end)
	Funcs:CreateToggle(Client_Menu, "Auto Memory Cleaner (60s)", "AutoCleanMemory", true, { global = true, save = true })
	Funcs:CreateToggle(Client_Menu, "Auto Turn On Fast Mode", "AutoFastMode", false, { global = true, save = true, description = "Automatically enables the game's built-in Fast Mode setting to maximize FPS", callback = Actions.OnFastModeToggle })
end

function UITabs.BuildWeb(Tab, ctx)
	local Funcs = ctx.Funcs
	local Actions = ctx.Actions or {}

	local Web_Left = Tab.Web:addSection()
	local Weboe = Web_Left:addMenu("General Webhook")
	Funcs:CreateTextbox(Weboe, "Main Webhook Url", "Webhook", { save = true, global = true })
	Funcs:CreateToggle(Weboe, "Enable Send Webhook", "AutoWebhook", false, { global = true, save = true })
	Weboe:addButton("Send Test Webhook", Actions.SendTestWebhook or function() end)

	local Web_Events = Web_Left:addMenu("World & Fruit Events")
	Funcs:CreateToggle(Web_Events, "Send Webhook Prehistoric", "SendWebhookPrehistoric", false, { global = true, save = true })
	Funcs:CreateToggle(Web_Events, "Send Webhook Kitsune", "SendWebhookKitsune", false, { global = true, save = true })
	Funcs:CreateToggle(Web_Events, "Send Webhook Mirage", "SendWebhookMirage", false, { global = true, save = true })
	Funcs:CreateToggle(Web_Events, "Send Webhook Rolled Fruit", "SendWebhookRolledFruit", false, { global = true, save = true })
	Funcs:CreateToggle(Web_Events, "Send Webhook Store Fruit", "SendWebhookStoreFruit", false, { global = true, save = true })

	local Web_Right = Tab.Web:addSection()
	local Web_DataLog = Web_Right:addMenu("Data Log & Farm Tracker")
	Funcs:CreateToggle(Web_DataLog, "Enable Data Log Webhook", "SendWebhookDataLog", false, { global = true, save = true })
	Funcs:CreateTextbox(Web_DataLog, "DataLog Webhook URL (Optional)", "DataLogWebhookUrl", { save = true, global = true })
	Funcs:CreateSlider(Web_DataLog, "Data Log Interval (Minutes)", "DataLogInterval", 1, 60, 5, { global = true, save = true })
	Funcs:CreateToggle(Web_DataLog, "Send on Level Up", "SendWebhookLevelUp", false, { global = true, save = true })
	Funcs:CreateToggle(Web_DataLog, "Include Inventory in Data Log", "SendWebhookInventory", true, { global = true, save = true })
	Funcs:CreateToggle(Web_DataLog, "Include Farms All Summary", "SendWebhookFarmsAll", true, { global = true, save = true })
	Web_DataLog:addButton("Send Data Log Now", Actions.SendDataLogNow or function() end)

	local Web_Settings = Web_Right:addMenu("Webhook Ping & Settings")
	Funcs:CreateTextbox(Web_Settings, "Discord User ID (For Ping)", "WebhookPingId", { save = true, global = true })
	Funcs:CreateToggle(Web_Settings, "Ping on Mirage / Kitsune", "WebhookPingOnEvents", false, { global = true, save = true })
	Funcs:CreateToggle(Web_Settings, "Ping on Mythical Fruit", "WebhookPingOnMythical", false, { global = true, save = true })
end

function UITabs.BuildAll(Tab, ctx)
	UITabs.BuildHome(Tab, ctx)
	UITabs.BuildSub(Tab, ctx)
	UITabs.BuildSeaEvents(Tab, ctx)
	UITabs.BuildPlayer(Tab, ctx)
	UITabs.BuildDragon(Tab, ctx)
	UITabs.BuildRaid(Tab, ctx)
	UITabs.BuildTrial(Tab, ctx)
	UITabs.BuildTravel(Tab, ctx)
	UITabs.BuildShop(Tab, ctx)
	UITabs.BuildMisc(Tab, ctx)
	UITabs.BuildWeb(Tab, ctx)
end

setmetatable(UITabs, {
	__call = function(_, Tab, ctx)
		return UITabs.BuildAll(Tab, ctx)
	end
})

if getgenv then getgenv().UI_TabsModule = UITabs end
_G.UI_TabsModule = UITabs

return UITabs
end

__modules["init"] = function()
local Config = __require("config")
local Services = __require("services")
local Remotes = __require("remotes")
local State = __require("state")
local Scheduler = __require("scheduler")
local Movement = __require("movement")
local Combat = __require("combat")
local Farm = __require("farm")
local Esp = __require("esp")
local Trade = __require("trade")
local Fishing = __require("fishing")
local Raids = __require("raids")
local Events = __require("events")
local Shop = __require("shop")
local Inventory = __require("inventory")
local Quests = __require("quests")
local Awakenings = __require("awakenings")
local Abilities = __require("abilities")
local AutoBuy = __require("autobuy")
local CursedShip = __require("cursedship")
local Humanize = __require("humanize")
local Pvp = __require("pvp")
local Bosses = __require("bosses")
local Islands = __require("islands")
local Module = __require("module")
local Features = __require("features")
local Ui = __require("ui")

local App = {}
App.__index = App

local instance = nil

function App.new()
	if instance then
		return instance
	end
	local self = setmetatable({}, App)
	self.config = Config
	self.state = State.new(Config)
	self.state:load()
	self.remotes = Remotes.new(self.state)
	self.scheduler = Scheduler.new(self.state)
	self.movement = Movement.new(self.state, self.remotes)
	self.combat = Combat.new(self.state, self.remotes, self.movement)
	self.farm = Farm.new(self.state, self.remotes, self.movement, self.combat)
	self.esp = Esp.new(self.state)
	self.trade = Trade.new(self.state, self.remotes, self.movement)
	self.fishing = Fishing.new(self.state, self.remotes, self.movement, self.combat)
	self.raids = Raids.new(self.state, self.remotes, self.movement, self.combat)
	self.events = Events.new(self.state, self.remotes, self.movement, self.combat)
	self.shop = Shop.new(self.state, self.remotes, self.movement)
	self.inventory = Inventory.new(self.state, self.remotes, self.movement, self.combat)
	self.quests = Quests.new(self.state, self.remotes, self.movement, self.combat)
	self.awakenings = Awakenings.new(self.state, self.remotes, self.movement)
	self.abilities = Abilities.new(self.state, self.remotes, self.combat, self.movement)
	self.autobuy = AutoBuy.new(self.state, self.remotes, self.movement, self.inventory)
	self.cursedShip = CursedShip.new(self.state, self.remotes, self.movement, self.combat)
	self.humanize = Humanize.new(self.state, self.movement, self.remotes)
	self.humanize.app = self
	self.pvp = Pvp.new(self.state, self.remotes, self.combat, self.movement, self.abilities)
	self.bosses = Bosses.new(self.state, self.remotes, self.movement, self.combat)
	self.islands = Islands.new(self.state, self.remotes, self.movement, self.esp)
	self.features = Features.new(self)
	self.ui = Ui.new(self.state, Config, self)
	self.antiafk = nil
	instance = self
	return self
end

function App:bindModule()
	Module.bind(self)
	Module.register("AutoFarmLevel", function()
		self.state:set("AutoFarmLevel", true)
	end, function()
		self.state:set("AutoFarmLevel", false)
	end)
	Module.register("AutoChest", function()
		self.state:set("AutoChest", true)
	end, function()
		self.state:set("AutoChest", false)
	end)
	Module.register("FastAttack", function()
		self.state:set("FastAttack", true)
	end, function()
		self.state:set("FastAttack", false)
	end)
	for _, key in ipairs({ "AutoAttack", "AutoSkill", "AutoFarmBoss", "AutoFarmPirateRaid", "AutoFindMirageIsland" }) do
		local name = key
		Module.register(name, function()
			self.state:set(name, true)
		end, function()
			self.state:set(name, false)
		end)
	end
end

function App:bindTasks()
	local scheduler = self.scheduler
	local farm = self.farm
	local combat = self.combat
	local state = self.state
	local fishing = self.fishing
	local raids = self.raids
	local events = self.events
	local shop = self.shop
	local inventory = self.inventory
	local quests = self.quests
	local awakenings = self.awakenings
	local abilities = self.abilities
	local autobuy = self.autobuy
	local cursedShip = self.cursedShip
	local humanize = self.humanize
	local pvp = self.pvp
	local bosses = self.bosses
	local islands = self.islands

	scheduler:every("level", 0.2, function()
		farm:levelLoop()
	end)

	scheduler:every("chest", 0.25, function()
		farm:chestLoop()
	end)

	scheduler:every("boss", 0.5, function()
		farm:bossLoop()
	end)

	scheduler:every("combat", 0.1, function()
		if not state:enabled("AutoAttack") then
			return
		end
		if not Services.alive() then
			return
		end
		local target = combat:nearestTarget(200)
		if target then
			combat:fight(target)
		end
	end)

	scheduler:every("fruit", 1, function()
		if state:enabled("AutoRollFruit") or state:enabled("AutoStoreFruit") then
			farm:fruitLoop()
		end
	end)

	scheduler:every("seaBeast", 1, function()
		farm:seaBeastLoop()
	end)

	scheduler:every("raid", 1.5, function()
		farm:raidLoop()
	end)

	scheduler:every("secret", 4, function()
		farm:secretQuestLoop()
	end)

	scheduler:every("features", 0.6, function()
		self.features:step()
	end)

	scheduler:every("islands", 3, function()
		islands:loop()
	end)

	scheduler:every("boat", 4, function()
		if state:enabled("BoatProtect") or state:enabled("AutoBuyNewBoatWhendies") then
			shop:protectBoat()
		end
	end)

	scheduler:every("autobuy", 2.5, function()
		autobuy:loop()
	end)

	scheduler:every("cursedShip", 1.5, function()
		cursedShip:loop()
	end)

	scheduler:every("humanize", 0.5, function()
		humanize:loop()
	end)

	scheduler:every("safety", 5, function()
		humanize:safetyLoop()
	end)

	scheduler:every("pvp", 0.35, function()
		pvp:loop()
	end)

	scheduler:every("bosses", 1.2, function()
		bosses:loop()
	end)

	scheduler:every("quests", 1.5, function()
		quests:loop()
	end)

	scheduler:every("awakenings", 2, function()
		awakenings:loop()
	end)

	scheduler:every("abilities", 0.2, function()
		local target = combat:nearestTarget(200)
		abilities:rotation(target)
	end)

	scheduler:every("gun", 0.3, function()
		abilities:gunLoop()
	end)

	scheduler:every("haki", 1, function()
		abilities:hakiLoop()
	end)

	scheduler:every("fishing", 1.5, function()
		if state:enabled("AutoGetAnglerQuest") then
			fishing:catchLoop()
		end
		if state:enabled("AutoSeaBeast") then
			fishing:defendLoop()
		end
		if state:enabled("AutoSellFish") then
			fishing:sellAll()
		end
	end)

	scheduler:every("raids", 2, function()
		raids:loop()
	end)

	scheduler:every("events", 5, function()
		events:loop()
	end)

	scheduler:every("shop", 2.5, function()
		shop:loop()
		if state:enabled("AutoSetSpawnPoint") then
			shop:buySpawnPoint()
		end
	end)

	scheduler:every("inventory", 2, function()
		inventory:fruitLoop()
	end)

	scheduler:every("stats", 3, function()
		inventory:statsLoop()
	end)

	scheduler:every("mastery", 0.5, function()
		inventory:masteryLoop()
	end)

	scheduler:every("esp", 0.2, function()
		self.esp:update()
	end)

	scheduler:every("webhook", 2, function()
		state:flushWebhook()
	end)

	scheduler:every("save", 60, function()
		state:save()
	end)

	scheduler:every("ui", 1, function()
		self.ui:refresh()
	end)

	scheduler:every("antiAfk", 5, function()
		local player = Services.LocalPlayer
		local idled = player and player.Idled
		if not idled then
			return
		end
		if self.antiafk and self.antiafk.Connected then
			return
		end
		local virtualUser = Services.VirtualUser
		self.antiafk = idled:Connect(function()
			pcall(function()
				virtualUser:CaptureController()
				virtualUser:ClickButton2(Vector2.new(0, 0))
			end)
		end)
	end)
end

function App:start()
	if self.started then
		self.scheduler:start()
		Services.notify("Quantum Onyx already running")
		return self
	end
	self.started = true
	self:bindModule()
	self:bindTasks()
	self.scheduler:start()
	self.ui:build()
	self.state:record("started")
	Services.notify("Quantum Onyx loaded")
	return self
end

function App:stop()
	self.scheduler:stop()
	if self.antiafk then
		pcall(function()
			self.antiafk:Disconnect()
		end)
		self.antiafk = nil
	end
	for key, entry in pairs(Module.Functions) do
		if entry.Running and entry.Stop then
			pcall(entry.Stop)
			entry.Running = false
		end
	end
	for key, entry in pairs(Module.Loops) do
		if entry.Running and entry.Stop then
			pcall(entry.Stop)
			entry.Running = false
		end
	end
	self.esp:destroy()
	for key, value in pairs(self.state.values) do
		if type(value) == "boolean" then
			self.state.values[key] = false
		end
	end
	self.state:save()
	self.state:record("stopped")
	Services.notify("Quantum Onyx stopped")
end

function App:toggle(key)
	local value = not self.state:enabled(key)
	self.state:set(key, value)
	self.state:record(string.format("%s = %s", key, tostring(value)))
	return value
end

function App:report()
	return table.concat({
		self.state:summary(),
		self.inventory:report(),
		self.events:summary(),
		"raid stage: " .. self.raids:remaining(),
		"quest: " .. self.quests:status(),
		"awakening: " .. self.awakenings:progress(),
		"skills: " .. self.abilities:remaining(),
		self.pvp:report(),
		"bosses: " .. self.bosses:timers(),
		"haunts: " .. self.cursedShip:status(),
		"humanize: " .. self.humanize:profile(),
		"islands: " .. self.islands:report(),
		self.features:report(),
		self.scheduler:report(),
	}, "\n")
end

local app = App.new()
app:start()

_G.QuantumOnyx = {
	App = app,
	Config = Config,
	start = function()
		return app:start()
	end,
	stop = function()
		return app:stop()
	end,
	toggle = function(key)
		return app:toggle(key)
	end,
	report = function()
		return app:report()
	end,
}

return _G.QuantumOnyx
end

return __require("init")
