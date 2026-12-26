--!strict
-- A gold VIP tag over the head of every player with the VIP gamepass. For show only. The server's
-- PassService sets the attribute PassVIP.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))

local SIZE = Vector2.new(3, 0.9) -- studs
local HEIGHT = 2.6 -- studs above the middle of the head, over the player's name
local DISTANCE = 80 -- studs. Further away it is hidden.
local GOLD = ColorSequence.new(Color3.fromRGB(255, 240, 160), Color3.fromRGB(255, 160, 40))

local gui = Instance.new("ScreenGui") -- a Folder would be cleared when the player dies
gui.Name = "VipTags"
gui.ResetOnSpawn = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local tags: { [Player]: BillboardGui } = {}

local function createTag(): BillboardGui
	local board = Instance.new("BillboardGui")
	board.Name = "VIP"
	board.Size = UDim2.fromScale(SIZE.X, SIZE.Y)
	board.StudsOffsetWorldSpace = Vector3.new(0, HEIGHT, 0)
	board.LightInfluence = 0
	board.MaxDistance = DISTANCE
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	UiStyle.text(label, 0.1)
	label.Text = "VIP"
	local outline = label:FindFirstChildOfClass("UIStroke")
	if outline then
		outline.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize -- it shrinks with the letters
	end
	local shine = Instance.new("UIGradient")
	shine.Rotation = 90
	shine.Color = GOLD
	shine.Parent = label
	label.Parent = board
	board.Parent = gui
	return board
end

local function update(player: Player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local tag = tags[player]
	if player.Parent and player:GetAttribute("PassVIP") == true and head and head:IsA("BasePart") then
		tag = tag or createTag()
		tags[player] = tag
		tag.Adornee = head
	elseif tag then
		tags[player] = nil
		tag:Destroy()
	end
end

local function onPlayerAdded(player: Player)
	player:GetAttributeChangedSignal("PassVIP"):Connect(function()
		update(player)
	end)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Head", 10)
		update(player)
	end)
	update(player)
end
Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(function(player)
	local tag = tags[player]
	if tag then
		tags[player] = nil
		tag:Destroy()
	end
end)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end
