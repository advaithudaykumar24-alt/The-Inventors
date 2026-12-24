--!strict
-- Spawns everyone as an R15 character with their own avatar, whatever rig they use. All of them are
-- equally tall and bump into things with the same box, so the parkour is the same for everyone.
-- Roblox's own spawning is turned off, because it would follow the place's Avatar Settings.

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")

local HEIGHT = 5.5 -- studs
local COLLIDER = Vector3.new(2, 3.5, 1) -- the only part of a player that bumps into things
-- Roblox aims the camera 5.55 studs above the floor because of that tall box. This makes it 4.4, which is about
-- where it was with R6. Any higher, and the curtain on the house gate covers the whole screen at home.
local CAMERA_OFFSET = Vector3.new(0, -1.15, 0)
local NORMAL, NONE = NumberRange.new(1), NumberRange.new(0)
local AVATAR_RULES = {
	AvatarRules = {
		AvatarBodyRules = {
			AvatarType = Enum.GameAvatarType.R15,
			BuildMode = Enum.AvatarSettingsBuildMode.CustomBuild,
			CustomBuildHeight = NORMAL,
			CustomBuildWidth = NORMAL,
			CustomBuildHead = NORMAL,
			CustomBuildBodyType = NONE,
			CustomBuildProportions = NONE,
			ScaleMode = Enum.AvatarSettingsScaleMode.CustomScale,
			CustomWorldHeight = NumberRange.new(HEIGHT),
		},
		AvatarCollisionRules = {
			CollisionMode = Enum.AvatarSettingsCollisionMode.SingleCollider,
			SingleColliderSize = COLLIDER,
		},
	},
}
local RETRY_DELAY = 2

-- Players walk through each other. With Server Authority, a device shows other players a
-- moment late, so bumping into one felt like an invisible block, then threw you sideways.
local GROUP = "Players"
PhysicsService:RegisterCollisionGroup(GROUP)
PhysicsService:CollisionGroupSetCollidable(GROUP, GROUP, false)

-- Set as soon as this loads, before anyone can spawn the usual way.
Players.CharacterAutoLoads = false

local Characters = {}

local running: { [Player]: boolean } = {}

local function isAlive(player: Player): boolean
	local character = player.Character
	local humanoid = character and character.Parent and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and (humanoid :: Humanoid).Health > 0
end

local function isR15(player: Player): boolean
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and (humanoid :: Humanoid).RigType == Enum.HumanoidRigType.R15
end

-- Roblox joins these bodies with AnimationConstraints, which scripts can't pose while a frame is drawn.
-- The older Motor6D can, so every joint becomes one. Client/PlayerAnimator moves them. Without the
-- BallSocketConstraints, players who die fall apart, as they always did in this game.
local function useMotors(character: Model, humanoid: Humanoid)
	humanoid.RequiresNeck = false -- or they would die while it is being replaced
	for _, item in character:GetDescendants() do
		if item:IsA("AnimationConstraint") then
			local from, to = item.Attachment0, item.Attachment1
			if from and to then
				local motor = Instance.new("Motor6D")
				motor.Name = item.Name
				motor.Part0, motor.Part1 = from.Parent :: BasePart, to.Parent :: BasePart
				motor.C0, motor.C1 = from.CFrame, to.CFrame
				local home = item.Parent
				item:Destroy()
				motor.Parent = home
			end
		elseif item:IsA("BallSocketConstraint") then
			item:Destroy()
		end
	end
	humanoid.RequiresNeck = true
end

local function passThroughOthers(character: Model)
	local function add(item: Instance)
		if item:IsA("BasePart") then
			item.CollisionGroup = GROUP
		end
	end
	character.DescendantAdded:Connect(add)
	for _, item in character:GetDescendants() do
		add(item)
	end
end

-- Keeps one player spawned until they leave.
local function run(player: Player)
	if running[player] then
		return
	end
	running[player] = true
	player.CharacterAdded:Connect(passThroughOthers)
	if player.Character then
		passThroughOthers(player.Character)
	end
	while player.Parent do
		if not isAlive(player) or not isR15(player) then
			local ok, problem = pcall(function()
				player:LoadCharacterWithAvatarRulesAsync(AVATAR_RULES)
				local character = player.Character
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if character and humanoid then
					humanoid.CameraOffset = CAMERA_OFFSET
					useMotors(character, humanoid)
				end
			end)
			if not ok then
				if player.Parent then
					warn(`Could not spawn {player.UserId}: {problem}`)
				end
				task.wait(RETRY_DELAY)
				continue
			end
		end
		while player.Parent and isAlive(player) do
			task.wait(0.2)
		end
		task.wait(Players.RespawnTime)
	end
	running[player] = nil
end

-- Gives a body that wasn't spawned here the same joints and collisions, for the computer racers. Their
-- height is 5.5 studs too.
function Characters.prepare(character: Model, humanoid: Humanoid)
	useMotors(character, humanoid)
	passThroughOthers(character)
end

function Characters.start()
	Players.PlayerAdded:Connect(run)
	for _, player in Players:GetPlayers() do
		task.spawn(run, player)
	end
end

return Characters
