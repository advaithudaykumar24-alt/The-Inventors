--!strict
-- Turns the camera the way the character faces after a long teleport, so players arrive in
-- town looking at the shops, and get home looking at their course. It only moves the camera.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local FAR = 1000 -- studs in one frame. Only the portals to and from town are this far apart.
local DISTANCE, HEIGHT = 14, 6 -- behind and above the character

local last: Vector3? = nil

RunService:BindToRenderStep("ArrivalCamera", Enum.RenderPriority.Camera.Value - 1, function()
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local camera = Workspace.CurrentCamera
	if not root or not root:IsA("BasePart") or not camera then
		return
	end
	local position = root.Position
	if last and (position - last).Magnitude > FAR then
		-- The camera script keeps the player's own zoom, and only takes the direction from this.
		camera.CFrame = CFrame.lookAt((root.CFrame * CFrame.new(0, HEIGHT, DISTANCE)).Position, position)
	end
	last = position
end)
