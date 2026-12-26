--!strict
-- Things about a player that are only shown on a screen, as attributes of the folder Display in the player:
-- followers, the boss, style points and music settings.
--
-- They aren't on the player, because Roblox allows only 1,024 bytes of attributes on each instance. On 2026-12-26 a
-- player with several followers had none left when a boss chase began. Setting an attribute was an error then, and
-- that stopped the loop that sends players home after a fall. So put new attributes for show here.

local RunService = game:GetService("RunService")

local NAME = "Display"

local Display = {}

-- The folder. On a device it can take a moment to arrive, so this waits. nil if the player left.
function Display.of(player: Player): Folder?
	if not RunService:IsServer() then
		return player:WaitForChild(NAME, 60) :: Folder?
	end
	local folder = player:FindFirstChild(NAME)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = NAME
		folder.Parent = player
	end
	return folder :: Folder
end

-- Only for the server.
function Display.set(player: Player, name: string, value: any)
	local folder = Display.of(player)
	if folder then
		folder:SetAttribute(name, value)
	end
end

return Display
