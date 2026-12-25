--!strict
-- For show only: the short film of the big leap over a gorge in the Ninja Village. Black bars slide in, the camera
-- looks up at the player as they burst out of the gate, circles around them while time is slow, and swings behind
-- them for the landing. Only on the device of the player who leaps. Simulation/Parkour moves them, so the film can
-- never change where they land. With reduced motion the camera stays as it is.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Parkour = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Simulation"):WaitForChild("Parkour")) :: any
local TravelScreen = require(script.Parent:WaitForChild("TravelScreen"))

local UP = Vector3.yAxis
local FIRST, SECOND = 0.27, 0.68 -- when the first and the second shot end. The whole leap goes from 0 to 1
local BAR = 0.11 -- how much of the screen each black bar covers
local BARS_IN, BARS_OUT = 0.16, 0.3 -- seconds
local LEAST_BACK, MOST_BACK = 10, 22 -- studs behind the player when it is over, whatever their zoom was
local AIM = 1.6 -- studs above the middle of the player, where the normal camera looks

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "LeapScene"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = -10 -- under the prompts and the timer, above the grey of QuickFocus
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
gui.Parent = player:WaitForChild("PlayerGui")

local function smooth(from: number, to: number, now: number): number
	local share = math.clamp((now - from) / (to - from), 0, 1)
	return share * share * (3 - 2 * share)
end

type Film = { From: Vector3, To: Vector3, Way: Vector3, Side: Vector3, Back: number, View: number }
local film: Film? = nil
local isFilming = false -- whether the camera is ours
local cover = 0 -- how far the bars are in, from 0 to 1

-- Gives the camera back to the player, looking the way it looks now.
local function stop()
	local camera = Workspace.CurrentCamera
	if isFilming and camera then
		camera.CameraType = Enum.CameraType.Custom
		if film then
			camera.FieldOfView = film.View
		end
	end
	isFilming, film = false, nil
end

local function begin(from: Vector3, to: Vector3)
	local camera = Workspace.CurrentCamera
	local way = ((to - from) * Vector3.new(1, 0, 1)).Unit
	-- From the side that is closer to where the camera already is.
	local right = way:Cross(UP)
	local side = if camera and (camera.CFrame.Position - from):Dot(right) < 0 then -right else right
	local back = if camera then (camera.CFrame.Position - camera.Focus.Position).Magnitude else LEAST_BACK
	film = { From = from, To = to, Way = way, Side = side, Back = math.clamp(back, LEAST_BACK, MOST_BACK), View = if camera then camera.FieldOfView else 70 }
	isFilming = camera ~= nil and camera.CameraType == Enum.CameraType.Custom and not GuiService.ReducedMotionEnabled
	if isFilming and camera then
		camera.CameraType = Enum.CameraType.Scriptable
	end
end

-- Where the camera is at a moment of the leap, and how wide its view is.
local function getShot(now: Film, place: Vector3, share: number): (CFrame, number)
	local way, side = now.Way, now.Side
	if share < FIRST then
		-- Low in front of the gate. The player flies up and past.
		local at = now.From + way * 19 + side * 8.5 - UP * 1.5
		return CFrame.lookAt(at, place + way * 1.5) * CFrame.Angles(0, 0, math.rad(-5)), 64 - 8 * smooth(0, FIRST, share)
	end
	-- Around the player: from the front, over the side, to behind them.
	local part = smooth(FIRST, SECOND, share) * 0.5 + 0.5 * math.clamp((share - FIRST) / (SECOND - FIRST), 0, 1)
	local angle = math.rad(28 + 92 * part)
	local around = place + (way * math.cos(angle) + side * math.sin(angle)) * (11 - 2.5 * part) + UP * (-2.8 + 4 * part)
	local circle = CFrame.lookAt(around, place + UP * 0.5) * CFrame.Angles(0, 0, math.rad(4 * (1 - part)))
	if share < SECOND then
		return circle, 54 - 10 * part
	end
	-- And back to where the normal camera goes on from.
	local aim = place + UP * AIM
	local look = CFrame.lookAt(aim, aim + way * 4 - UP * 1.1)
	local home = look * CFrame.new(0, 0, now.Back)
	local swing = smooth(SECOND, 0.95, share)
	return circle:Lerp(home, swing), 44 + (now.View - 44) * swing
end

local function step(deltaTime: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local isOn = false
	if humanoid and root and root:IsA("BasePart") and humanoid.Health > 0 and humanoid:GetAttribute("PkMove") == Parkour.Moves.Soar and not TravelScreen.isUp() then
		isOn = true
		local state = Parkour.look(humanoid)
		if not film then
			begin(state.A, state.B)
		end
		local camera = Workspace.CurrentCamera
		if film and isFilming and camera then
			local share = math.clamp((time() - state.At) / math.max(state.D.X, 0.1), 0, 1)
			camera.CFrame, camera.FieldOfView = getShot(film, root.Position, share)
			camera.Focus = root.CFrame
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
