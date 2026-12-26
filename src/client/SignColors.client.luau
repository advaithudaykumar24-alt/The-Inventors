--!strict
-- Keeps the 3D signs in the colour of their board. PortalWorlds gives the signs of the portals the colour of the
-- world that the player is on, on this device only, and the letters, panel and light have to follow.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SignLook = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SignLook"))

local TAG = "SignBoard"

local connections: { [Instance]: { RBXScriptConnection } } = {}

local function add(board: Instance)
	if not board:IsA("BasePart") or connections[board] then
		return
	end
	local isWaiting = false
	local function update()
		if isWaiting then
			return
		end
		isWaiting = true -- the pieces arrive one by one
		task.defer(function()
			isWaiting = false
			if connections[board] then
				SignLook.recolor(board)
			end
		end)
	end
	connections[board] = {
		board:GetPropertyChangedSignal("Color"):Connect(update),
		board.ChildAdded:Connect(update),
	}
	update()
end

CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(board)
	for _, connection in connections[board] or {} do
		connection:Disconnect()
	end
	connections[board] = nil
end)
for _, board in CollectionService:GetTagged(TAG) do
	add(board)
end
