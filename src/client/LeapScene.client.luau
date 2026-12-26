--!strict
-- For show only: the short film of the big leap over a gorge in the Ninja Village, as one calm shot from the side. It
-- begins beside the gate that the player bursts out of, flies along with them, comes closer while time is slow, and
-- goes back after the landing to where the player looked before, also with shift lock, so it never turns them. The menus
-- are away until then.
-- Only on the device of the player who leaps. Simulation/Parkour moves them, so the film can never change where they
-- land.
--
-- "Leap cutscenes" in the settings turns it off, and so does reduced motion. PlainLeapAction tells Simulation/Parkour,
-- also on the server, and then the leap is short, without slow motion and spins.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Parkour = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Simulation"):WaitForChild("Parkour")) :: any
local FilmTurn = require(script.Parent:WaitForChild("FilmTurn"))
local Settings = require(script.Parent:WaitForChild("Settings"))
local TravelScreen = require(script.Parent:WaitForChild("TravelScreen"))

local UP = Vector3.yAxis
-- Where the camera is during the leap, which goes from 0 to 1. Angle: 0 is in front of the player, 90 on their right,
-- and 180 behind them. Far and High are studs from the middle of the player, and View is in degrees.
type Key = { At: number, Angle: number, Far: number, High: number, View: number }
local SHOT: { Key } = {
	{ At = 0, Angle = 46, Far = 16, High = -3, View = 62 },
	{ At = 0.3, Angle = 88, Far = 11.5, High = -1, View = 54 },
	{ At = 0.6, Angle = 82, Far = 9.5, High = 0.4, View = 50 },
	{ At = 0.86, Angle = 72, Far = 14, High = 1.4, View = 56 },
	{ At = 1, Angle = 70, Far = 12.5, High = -1.2, View = 56 },
}
local LAG = 0.024 -- how far the camera is behind the player, as a share of the leap. So they pull away when they are fast
local SWINGS = 0.42 -- seconds after the landing when the camera starts to go behind the player
local SHAKE, SHAKES = 0.4, 0.3 -- studs and seconds
local BAR = 0.1 -- how much of the screen each black bar covers
local BARS_IN, BARS_OUT = 0.14, 0.3 -- seconds
local LEAST_BACK, MOST_BACK = 10, 22 -- studs behind the player when it is over, whatever their zoom was
local AIM = 1.6 -- studs above the middle of the player, where the normal camera looks
local MOST_AIM = 6 -- studs. When it looks farther away than this from the player, AIM counts
local GROUND = 2.3 -- studs below the middle of the player, as low as the camera goes when it is over
-- What is away during the film. The buttons of a phone stay, or a thumb on the stick would lose it.
local HUD = { "Dock", "Hotbar", "Dash", "Moves", "Sprint", "ParkourHud", "EventBanner", "FoodTiles", "LuckTimer", "FriendLuck", "Tutorial" }

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "LeapScene"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = -10 -- under the prompts, above the grey of QuickFocus
gui.Enabled = false
local bars: { Frame } = {}
for side = 0, 1 do
	local bar = Instance.new("Frame")
	bar.Name = if side == 0 then "Top" else "Bottom"
	bar.AnchorPoint = Vector2.new(0, side)
	bar.Position = UDim2.fromScale(0, side)
	bar.Size = UDim2.fromScale(1, 0)
	bar.BackgroundColor3 = Color3.new()
	bar.BorderSizePixel = 0
	bar.Active = false
	bar.Parent = gui
	bars[side + 1] = bar
end
gui.Parent = playerGui

-- A soft light from beside the camera, because players look dark in front of the bright village. Not in low graphics.
local LIGHT_ABOVE = 5
local lamp = Instance.new("Attachment")
lamp.Name = "LeapLight"
local light = Instance.new("PointLight")
light.Color = Color3.fromRGB(255, 238, 214)
light.Range, light.Brightness, light.Shadows = 26, 1.5, false
light.Enabled = false
light.Parent = lamp
lamp.Parent = Workspace.Terrain

local function smooth(from: number, to: number, now: number): number
	local share = math.clamp((now - from) / (to - from), 0, 1)
	return share * share * (3 - 2 * share)
end

-- Puts the menus away, or back. Some of them switch themselves on again in every frame, so this is called in every one.
local hidden: { [ScreenGui]: boolean } = {}
local function setHud(isShown: boolean)
	if isShown then
		for item in hidden do
			item.Enabled = true
		end
		table.clear(hidden)
		return
	end
	for _, name in HUD do
		local item = playerGui:FindFirstChild(name)
		if item and item:IsA("ScreenGui") and item.Enabled then
			hidden[item] = true
			item.Enabled = false
		end
	end
end

-- One value of the shot. It goes smoothly through all keys, without a stop at any of them.
local function getSlope(index: number, name: string): number
	local before, after = SHOT[math.max(index - 1, 1)] :: any, SHOT[math.min(index + 1, #SHOT)] :: any
	return (after[name] - before[name]) / (after.At - before.At)
end
local function getValue(share: number, name: string): number
	local index = 1
	while index < #SHOT - 1 and share >= SHOT[index + 1].At do
		index += 1
	end
	local from, to = SHOT[index] :: any, SHOT[index + 1] :: any
	local long = to.At - from.At
	local t = math.clamp((share - from.At) / long, 0, 1)
	local t2, t3 = t * t, t * t * t
	return (2 * t3 - 3 * t2 + 1) * from[name] + (t3 - 2 * t2 + t) * long * getSlope(index, name) + (3 * t2 - 2 * t3) * to[name] + (t3 - t2) * long * getSlope(index + 1, name)
end

type Film = { From: Vector3, To: Vector3, Way: Vector3, Side: Vector3, High: number, Slow: number, Seconds: number, Back: number, View: number, Look: Vector3, Aim: Vector3, HasLanded: boolean }
local film: Film? = nil
local isFilming = false -- whether the camera is ours
local cover = 0 -- how far the bars are in, from 0 to 1

-- Gives the camera back to the player, looking the way they looked before the leap.
local function stop()
	local camera = Workspace.CurrentCamera
	if isFilming and camera then
		camera.CameraType = Enum.CameraType.Custom
		FilmTurn.release()
		if film then
			camera.FieldOfView = film.View
			local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if film.HasLanded or (humanoid and humanoid.Health <= 0) then
				camera.CFrame = CFrame.lookAlong(camera.CFrame.Position, film.Look)
			end
		end
	end
	isFilming, film = false, nil
	light.Enabled = false
	setHud(true)
end

local function begin(state: any, place: Vector3)
	local camera = Workspace.CurrentCamera
	local way = ((state.B - state.A) * Vector3.new(1, 0, 1)).Unit
	local back = if camera then (camera.CFrame.Position - camera.Focus.Position).Magnitude else LEAST_BACK
	local aim = if camera then camera.Focus.Position - place else UP * AIM -- with shift lock it is beside the player
	film = {
		From = state.A, To = state.B, Way = way, Side = way:Cross(UP), High = state.C.X, Slow = state.D.Y, Seconds = math.max(state.D.X, 0.1),
		Back = math.clamp(back, LEAST_BACK, MOST_BACK), View = if camera then camera.FieldOfView else 70,
		Look = if camera then camera.CFrame.LookVector else way, Aim = if aim.Magnitude > MOST_AIM then UP * AIM else aim, HasLanded = false,
	}
	isFilming = camera ~= nil and camera.CameraType == Enum.CameraType.Custom
	if isFilming and camera then
		camera.CameraType = Enum.CameraType.Scriptable
		FilmTurn.hold()
	end
end

-- How far the camera is behind the player. share goes on after the landing, so it also stops softly.
local function getLag(now: Film, share: number): Vector3
	local function at(moment: number): Vector3
		return Parkour.getSoar(now.From, now.To, now.High, now.Slow, math.clamp(moment, 0, 1))
	end
	return at(share - LAG) - at(share)
end

-- A place around the player, by the same numbers as in SHOT.
local function getPlace(now: Film, angle: number, far: number, high: number): Vector3
	return (now.Way * math.cos(angle) + now.Side * math.sin(angle)) * far + UP * high
end

-- Where the camera is at a moment of the leap, and how wide its view is.
local function getShot(now: Film, place: Vector3, share: number): (CFrame, number)
	local center = place + getLag(now, share)
	return CFrame.lookAt(center + getPlace(now, math.rad(getValue(share, "Angle")), getValue(share, "Far"), getValue(share, "High")), center), getValue(share, "View")
end

-- After the landing, this many seconds ago. It ends where the normal camera goes on.
local function getLanding(now: Film, place: Vector3, since: number, length: number): (CFrame, number)
	local last = SHOT[#SHOT]
	local swing = smooth(SWINGS, length, since)
	local back = now.Back
	if now.Look.Y > 0.01 then -- they looked up, so the camera is low
		back = math.min(back, math.max(now.Aim.Y + GROUND, 0.5) / now.Look.Y)
	end
	local goal = now.Aim - now.Look * back
	-- Around the player on a circle, because a straight line would go through them.
	local from = math.rad(last.Angle)
	local turn = (math.atan2(goal:Dot(now.Side), goal:Dot(now.Way)) - from + math.pi) % (2 * math.pi) - math.pi
	local angle = from + turn * swing
	local far, high = math.lerp(last.Far, (goal * Vector3.new(1, 0, 1)).Magnitude, swing), math.lerp(last.High, goal.Y, swing)
	local center = place + getLag(now, 1 + since / now.Seconds) * (1 - swing)
	local rough = SHAKE * math.max(1 - since / SHAKES, 0) ^ 2
	local at = CFrame.lookAt(center + getPlace(now, angle, far, high), center + now.Aim * swing)
	return at * CFrame.new(math.sin(since * 83) * rough, math.sin(since * 97 + 1) * rough, 0), math.lerp(last.View, now.View, swing)
end

local function step(deltaTime: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local isOn = false
	local move = if humanoid then humanoid:GetAttribute("PkMove") else nil
	local hasLanded = move == Parkour.Moves.HeroLand and film ~= nil
	if humanoid and root and root:IsA("BasePart") and humanoid.Health > 0 and (move == Parkour.Moves.Soar or hasLanded) and not TravelScreen.isUp() then
		local state = Parkour.look(humanoid)
		if not film and state.D.Y > 0 then
			begin(state, root.Position)
		end
		local camera = Workspace.CurrentCamera
		if film and isFilming and camera then
			isOn = not hasLanded -- the bars go away while they land
			setHud(false)
			FilmTurn.hold()
			local since = math.max(time() - state.At, 0)
			if hasLanded then
				film.HasLanded = true
				camera.CFrame, camera.FieldOfView = getLanding(film, root.Position, since, Parkour.Numbers.HeroLand.Time - 0.04)
			else
				camera.CFrame, camera.FieldOfView = getShot(film, root.Position, math.clamp(since / film.Seconds, 0, 1))
			end
			camera.Focus = root.CFrame
			light.Enabled = not Settings.get("LowGraphics")
			lamp.WorldPosition = camera.CFrame.Position + UP * LIGHT_ABOVE
			-- In first person the camera scripts hide the body.
			for _, part in (character :: Model):GetDescendants() do
				if part:IsA("BasePart") and part.LocalTransparencyModifier > 0 then
					part.LocalTransparencyModifier = 0
				end
			end
		end
	elseif film then
		stop()
	end
	if not isOn and cover == 0 then
		return
	end
	cover = math.clamp(cover + (if isOn then deltaTime / BARS_IN else -deltaTime / BARS_OUT), 0, 1)
	gui.Enabled = cover > 0
	for _, bar in bars do
		bar.Size = UDim2.fromScale(1, BAR * smooth(0, 1, cover))
	end
end

-- After the camera scripts and everything that moves the player.
RunService:BindToRenderStep("LeapScene", Enum.RenderPriority.Last.Value, step)

-- The server makes this once its map is built, so a slow start needs a long wait.
local context = player:WaitForChild("GameplayContext", 600) :: InputContext
local action = context:WaitForChild("PlainLeapAction") :: InputAction
local switch = Instance.new("InputBinding")
switch.Name = "Setting"
switch.Type = Enum.InputBindingType.Scriptable
switch.Parent = action
RunService.PreRender:Connect(function()
	local wanted = not Settings.get("LeapScenes") or GuiService.ReducedMotionEnabled
	if action:GetState() ~= wanted then
		switch:Fire(wanted)
	end
end)
