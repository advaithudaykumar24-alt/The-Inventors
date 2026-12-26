--!strict
-- The path of roots of Deep Forest Emergence. Every player who has that ability gets their own pieces, which wait
-- far below the map. Using it gives each piece its place (Spot) and when it comes and goes (Grows and Ends, in time()).
-- Where a piece is depends only on those, so the server and the device agree, as in Crumble.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Numbers = require(script.Parent.Numbers).DeepForest

local TAG = "RootStep"
local AWAY = CFrame.new(0, -400, 0)
local RISE, UNDER = 0.3, 7 -- seconds, and studs below its place where a piece begins

local Roots = {}

local function getNumber(item: Instance, name: string): number
	local value = item:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

local function getPieces(player: Player): { BasePart }
	local folder = Workspace:FindFirstChild(`Roots{player.UserId}`)
	local pieces: { BasePart } = {}
	for index = 1, Numbers.Pieces do
		local piece = folder and folder:FindFirstChild(`Root{index}`)
		if not piece or not piece:IsA("BasePart") then
			return {}
		end
		pieces[index] = piece
	end
	return pieces
end

-- Lays the path along these places. False if the pieces aren't there yet.
function Roots.grow(player: Player, path: { Vector3 }, now: number, seconds: number): boolean
	local pieces = getPieces(player)
	if #pieces == 0 then
		return false
	end
	for index, piece in pieces do
		local from, to = path[index], path[index + 1]
		if from and to and (to - from).Magnitude > 0.5 then
			piece:SetAttribute("Spot", CFrame.lookAt((from + to) / 2 - Vector3.yAxis * (Numbers.Thick / 2), to - Vector3.yAxis * (Numbers.Thick / 2)))
			piece:SetAttribute("Grows", now + (index - 1) * Numbers.Grow)
			piece:SetAttribute("Ends", now + seconds)
		else
			piece:SetAttribute("Ends", 0)
		end
	end
	return true
end

-- How much of a piece is there, from 0 to 1. Client/PowerEffects draws with it too.
function Roots.getShare(piece: Instance): number
	local now, grows, ends = time(), getNumber(piece, "Grows"), getNumber(piece, "Ends")
	if now < grows or now >= ends then
		return 0
	end
	local share = math.min((now - grows) / RISE, 1)
	return 1 - (1 - share) ^ 3
end

function Roots.step()
	for _, piece in CollectionService:GetTagged(TAG) do
		if not piece:IsA("BasePart") or RunService:GetPredictionStatus(piece) == Enum.PredictionStatus.None then
			continue
		end
		local spot, share = piece:GetAttribute("Spot"), Roots.getShare(piece)
		local place = if share > 0 and typeof(spot) == "CFrame" then spot - Vector3.yAxis * UNDER * (1 - share) else AWAY
		if piece.CFrame ~= place then
			piece.CFrame = place
		end
	end
end

local function hasAbility(player: Player): boolean
	for slot = 1, 5 do
		if player:GetAttribute(`Ability{slot}`) == "DeepForest" then
			return true
		end
	end
	return false
end

-- Pieces for whoever has the ability.
local function update(player: Player)
	local name = `Roots{player.UserId}`
	if not hasAbility(player) or Workspace:FindFirstChild(name) then
		return
	end
	local folder = Instance.new("Model")
	folder.Name = name
	folder.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer -- the device needs them before the first use
	for index = 1, Numbers.Pieces do
		local piece = Instance.new("Part")
		piece.Name = `Root{index}`
		piece.Anchored = true
		piece.CanTouch = false
		piece.Transparency = 1 -- Client/PowerEffects draws the roots
		piece.CastShadow = false
		piece.Size = Vector3.new(Numbers.Wide, Numbers.Thick, Numbers.Long * 1.25)
		piece.CFrame = AWAY
		piece:SetAttribute("NoParkour", true)
		piece:SetAttribute("Owner", player.UserId)
		CollectionService:AddTag(piece, TAG)
		piece.Parent = folder
	end
	folder.Parent = Workspace
	folder:AddPersistentPlayer(player)
end

function Roots.start()
	if RunService:IsClient() then
		local function predict(piece: Instance)
			RunService:SetPredictionMode(piece, Enum.PredictionMode.On)
		end
		CollectionService:GetInstanceAddedSignal(TAG):Connect(predict)
		for _, piece in CollectionService:GetTagged(TAG) do
			predict(piece)
		end
		return
	end
	local function add(player: Player)
		for slot = 1, 5 do
			player:GetAttributeChangedSignal(`Ability{slot}`):Connect(function()
				update(player)
			end)
		end
		update(player)
	end
	Players.PlayerAdded:Connect(add)
	for _, player in Players:GetPlayers() do
		add(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		local folder = Workspace:FindFirstChild(`Roots{player.UserId}`)
		if folder then
			folder:Destroy()
		end
	end)
end

return Roots
