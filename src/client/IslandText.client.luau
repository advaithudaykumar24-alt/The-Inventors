--!strict
-- Hides the writing on other players' islands, such as signs, boards and hero names, so only
-- the player's own is on screen. It only changes what this device draws.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local map = Workspace:WaitForChild("Map")

-- Islands load and unload as the player travels, so this runs for every new piece of text.
local function update(item: Instance)
	if not item:IsA("TextLabel") then
		return
	end
	local gui = item:FindFirstAncestorWhichIsA("LayerCollector")
	local island: Instance? = item
	while island and island.Parent ~= map do
		island = island.Parent
	end
	if gui and island and string.match(island.Name, "^Island%d+$") then
		gui.Enabled = island.Name == player:GetAttribute("Island")
	end
end

local function updateAll()
	for _, item in map:GetDescendants() do
		update(item)
	end
end

map.DescendantAdded:Connect(update)
player:GetAttributeChangedSignal("Island"):Connect(updateAll)
updateAll()
