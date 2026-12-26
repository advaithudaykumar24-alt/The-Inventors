--!strict
-- For show only: what the hero abilities do to the player's own screen. One black and white impact frame, lines that
-- rush in from the edges, and a colour over everything during a cutscene. PowerEffects and PowerScene use it.
-- Nothing of it in low graphics or with reduced motion.

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Settings = require(script.Parent:WaitForChild("Settings"))

local COUNT = 34 -- lines
local MOVES = 0.05 -- seconds until the lines jump to other places
local FRAME = 0.055 -- seconds for each half of an impact frame
local LEAST = 0.8 -- seconds between two impact frames, so the screen never flickers

local PowerScreen = {}

local random = Random.new()
local gui = Instance.new("ScreenGui")
gui.Name = "PowerScreen"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = -11
gui.Enabled = false
local lines: { Frame } = {}
for index = 1, COUNT do
	local line = Instance.new("Frame")
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.BorderSizePixel = 0
	line.Active = false
	local fade = Instance.new("UIGradient") -- solid at the edge of the screen, gone towards the middle
	fade.Transparency = NumberSequence.new(1, 0)
	fade.Parent = line
	line.Parent = gui
	lines[index] = line
end
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "PowerScreen"
grade.Enabled = false
grade.Parent = Lighting

type Rush = { Until: number, Long: number, Strength: number }
type Mood = { Color: Color3, Dark: number }
local rush: Rush? = nil
local mood: Mood? = nil
local shown = 0 -- how much of the mood is there, from 0 to 1
local lastMood: Mood = { Color = Color3.new(1, 1, 1), Dark = 0 }
local hit = -math.huge -- when the last impact frame began
local moved = 0
local running: RBXScriptConnection? = nil

local function isOff(): boolean
	return Settings.get("LowGraphics") or GuiService.ReducedMotionEnabled
end

local function place(strength: number)
	local size = gui.AbsoluteSize
	local far = size.Magnitude / 2
	for _, line in lines do
		local angle = random:NextNumber(0, 2 * math.pi)
		local long = far * random:NextNumber(0.35, 0.75) * strength
		local away = far * 1.02 - long / 2
		line.Position = UDim2.new(0.5, math.cos(angle) * away, 0.5, math.sin(angle) * away)
		line.Size = UDim2.fromOffset(long, random:NextNumber(0.002, 0.009) * size.Y)
		line.Rotation = math.deg(angle)
	end
end

local function step(deltaTime: number)
	local now = os.clock()
	if rush then
		if now >= rush.Until or isOff() then
			rush = nil
		elseif now - moved > MOVES then
			moved = now
			place(math.min((rush.Until - now) / rush.Long * 2, 1) * rush.Strength)
		end
	end
	gui.Enabled = rush ~= nil

	shown = math.clamp(shown + (if mood then deltaTime / 0.16 else -deltaTime / 0.4), 0, 1)
	local color, dark, contrast, gray = Color3.new(1, 1, 1):Lerp(lastMood.Color, shown), -lastMood.Dark * shown, 0.18 * shown, 0
	local since = now - hit
	if since < FRAME then -- white, with everything in it black
		color, dark, contrast, gray = Color3.new(1, 1, 1), 0.35, 2.6, -1
	elseif since < FRAME * 2 then -- and the other way round
		dark, contrast, gray = -0.32, 1.7, -1
	elseif since < FRAME * 2 + 0.22 then
		local left = 1 - (since - FRAME * 2) / 0.22
		dark, contrast, gray = dark + 0.1 * left, contrast + 0.5 * left, -0.4 * left
	end
	grade.TintColor, grade.Brightness, grade.Contrast, grade.Saturation = color, dark, contrast, gray
	grade.Enabled = shown > 0 or since < FRAME * 2 + 0.22
	if not rush and not grade.Enabled and running then
		running:Disconnect()
		running = nil
	end
end

local function run()
	if not running then
		running = RunService.PreRender:Connect(step)
	end
end

-- One impact frame, as in an anime when something hits.
function PowerScreen.impact()
	if not isOff() and os.clock() - hit > LEAST then
		hit = os.clock()
		run()
	end
end

-- Lines that rush in from the edges for some seconds. Strength goes up to 1.
function PowerScreen.rush(seconds: number, color: Color3, strength: number)
	if isOff() then
		return
	end
	for index, line in lines do
		line.BackgroundColor3 = if index % 3 == 0 then color else Color3.new(1, 1, 1)
		line.BackgroundTransparency = if index % 3 == 0 then 0.2 else 0.45
	end
	rush = { Until = os.clock() + seconds, Long = seconds, Strength = strength }
	moved = 0
	run()
end

-- A colour over everything until this is called without one.
function PowerScreen.setMood(color: Color3?, dark: number?)
	if color and not isOff() then
		mood = { Color = color, Dark = dark or 0 }
		lastMood = mood :: Mood
		run()
	else
		mood = nil
	end
end

return PowerScreen
