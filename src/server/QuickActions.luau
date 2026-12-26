--!strict
-- Shortcuts: a button on every island that buys the next stage, and "Place best" in the House
-- menu, which fills the house with the best earners. PlayerData still decides and charges.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Economy)
local SignLook = require(ReplicatedStorage.Shared.SignLook)
local Surfaces = require(ReplicatedStorage.Shared.Surfaces)
local UiStyle = require(ReplicatedStorage.Shared.UiStyle)
local HouseService = require(script.Parent.HouseService)
local MapBuilder = require(script.Parent.MapBuilder)
local PlayerData = require(script.Parent.PlayerData)

local equipEvent = ReplicatedStorage.Shared:WaitForChild("EquipBest") :: RemoteEvent
local notify = ReplicatedStorage.Shared:WaitForChild("Notify") :: RemoteEvent

local EQUIP_COOLDOWN = 1.5 -- seconds. It can rebuild every hero in the house.
local BUY_COOLDOWN = 0.5
-- From the island's spawn, in the space Decorations keeps clear around the odds board.
local PLACE = Vector3.new(18, 0, -16)
local STONE, WOOD = Color3.fromRGB(150, 146, 148), Color3.fromRGB(106, 76, 54)
local BRASS = Color3.fromRGB(190, 150, 84)

type Stand = { Model: Model, Cap: BasePart, Label: TextLabel, Prompt: ProximityPrompt }

local QuickActions = {}

local stands: { [MapBuilder.Plot]: Stand } = {}
local lastEquip: { [Player]: number } = {}
local lastBuy: { [Player]: number } = {}

local function addPart(parent: Instance, name: string, size: Vector3, place: CFrame, color: Color3, material: Enum.Material, isRound: boolean?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = place
	part.Color = color
	if isRound then
		Surfaces.round(part)
	end
	Surfaces.apply(part, material)
	part.Parent = parent
	return part
end

local function buildStand(plot: MapBuilder.Plot): Stand
	local ground = plot.Spawn.Position - Vector3.new(0, plot.Spawn.Size.Y / 2, 0)
	local place = CFrame.new(ground + PLACE)
	local model = Instance.new("Model")
	model.Name = "LevelButton"
	-- A round button on a stone foot, and a board on two old posts behind it.
	local M = Enum.Material
	addPart(model, "Base", Vector3.new(5.6, 0.7, 5.6), place * CFrame.new(0, 0.35, 0), STONE, M.Slate, true)
	addPart(model, "Base", Vector3.new(4.8, 0.7, 4.8), place * CFrame.new(0, 1.05, 0), STONE, M.Limestone, true)
	addPart(model, "Rim", Vector3.new(4, 0.5, 4), place * CFrame.new(0, 1.6, 0), BRASS, M.Metal, true)
	local cap = addPart(model, "Cap", Vector3.new(1, 3.2, 3.2), place * CFrame.new(0, 2.2, 0) * CFrame.Angles(0, 0, math.pi / 2), UiStyle.Colors.Grey, M.SmoothPlastic)
	cap.Shape = Enum.PartType.Cylinder
	for _, side in { -4.2, 4.2 } do
		addPart(model, "Post", Vector3.new(0.7, 9.2, 0.7), place * CFrame.new(side, 4.6, -3.2), WOOD, M.Wood, true)
		addPart(model, "Foot", Vector3.new(1.3, 0.6, 1.3), place * CFrame.new(side, 0.3, -3.2), STONE, M.Slate, true)
		addPart(model, "Ring", Vector3.new(0.9, 0.3, 0.9), place * CFrame.new(side, 8.3, -3.2), BRASS, M.Metal, true)
	end
	addPart(model, "Frame", Vector3.new(8.6, 4.9, 0.4), place * CFrame.new(0, 6.6, -3.15), WOOD, M.WoodPlanks)
	local board = addPart(model, "Board", Vector3.new(8, 4.4, 0.6), place * CFrame.new(0, 6.6, -3), UiStyle.Colors.Purple, M.SmoothPlastic)

	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sign"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.94, 0.94)
	label.Position = UDim2.fromScale(0.03, 0.03)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.RichText = true
	SignLook.paint(label, board.Color, true) -- the price is yellow
	label.Parent = gui
	gui.Parent = board
	SignLook.frame(board, "Unlock", board.CFrame * CFrame.Angles(0, math.pi, 0))
	board.Color = board.Color:Lerp(Color3.new(), 0.45) -- dark inside the frame, like the signs in town

	local point = Instance.new("Attachment")
	point.Name = "PromptPoint"
	point.Parent = model:FindFirstChild("Base")
	point.WorldPosition = (place * CFrame.new(0, 3.4, 0)).Position
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BuyLevel"
	prompt.ActionText = "Unlock"
	prompt.HoldDuration = 0.6 -- so nobody spends their Yen by accident
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = point

	return { Model = model, Cap = cap, Label = label, Prompt = prompt }
end

-- 6,000 rather than 6000
local function withCommas(value: number): string
	local text = tostring(value)
	local count
	repeat
		text, count = string.gsub(text, "^(%d+)(%d%d%d)", "%1,%2")
	until count == 0
	return text
end

local function getYen(player: Player): number
	local stats = player:FindFirstChild("leaderstats")
	local yen = stats and stats:FindFirstChild("Yen")
	return if yen and yen:IsA("IntValue") then yen.Value else 0
end

-- Shows the next stage's price. The button is taken away once every stage is unlocked.
local function show(player: Player)
	local plot = HouseService.getPlot(player)
	local stand = plot and stands[plot]
	if not plot or not stand or not PlayerData.isLoaded(player) then
		return
	end
	local info = Economy.Stages[PlayerData.getUpgrades(player).Progress + 1]
	stand.Model.Parent = if info then plot.Folder else nil
	if not info then
		return
	end
	local canBuy = getYen(player) >= info.Price
	stand.Prompt.Enabled = true
	stand.Prompt.ObjectText = `{info.World}, Stage {info.Stage}`
	stand.Cap.Color = if canBuy then UiStyle.Colors.Green else UiStyle.Colors.Red
	stand.Label.Text = `UNLOCK STAGE {info.Stage}\n{info.World}\n<font color="#{UiStyle.Colors.Yellow:ToHex()}">¥{withCommas(info.Price)}</font>`
end

local function buyLevel(player: Player, plot: MapBuilder.Plot)
	local now = os.clock()
	if HouseService.getPlot(player) ~= plot or now - (lastBuy[player] or 0) < BUY_COOLDOWN then
		return
	end
	lastBuy[player] = now
	local info = Economy.Stages[PlayerData.getUpgrades(player).Progress + 1]
	if not info then
		return
	end
	if PlayerData.buy(player, "Level") then
		-- The course never changes in the middle of a run.
		local later = if player:GetAttribute("Carrying") then " It starts after this run." else ""
		notify:FireClient(player, "Success", `{info.World}, Stage {info.Stage} unlocked!{later}`)
	else
		notify:FireClient(player, "Fail", `You need ¥{withCommas(math.max(info.Price - getYen(player), 0))} more.`)
	end
end

-- Puts the best earners in the house. Only the ones that change are moved.
local function equipBest(player: Player)
	local now = os.clock()
	if now - (lastEquip[player] or 0) < EQUIP_COOLDOWN or not PlayerData.isLoaded(player) then
		return
	end
	lastEquip[player] = now

	local fighters = PlayerData.getFighters(player)
	if #fighters == 0 then
		notify:FireClient(player, "Fail", "Deliver a hero first!")
		return
	end
	local income: { [string]: number } = {}
	for _, fighter in fighters do
		income[fighter.Key] = Economy.getIncome(fighter)
	end
	table.sort(fighters, function(a, b)
		if income[a.Key] ~= income[b.Key] then
			return income[a.Key] > income[b.Key]
		elseif (a.Spot ~= nil) ~= (b.Spot ~= nil) then
			return a.Spot ~= nil -- between equals, keep the one already in the house
		end
		return (tonumber(a.Key) or 0) < (tonumber(b.Key) or 0)
	end)

	local spots = Economy.getHouseSpots(PlayerData.getUpgrades(player).House)
	local before, after, moved = 0, 0, 0
	-- Out first, to make room. Never waits, so nothing can change in between.
	for index, fighter in fighters do
		if fighter.Spot then
			before += income[fighter.Key]
			if index > spots then
				PlayerData.removeFighter(player, fighter.Key)
			end
		end
	end
	for index = 1, math.min(spots, #fighters) do
		local fighter = fighters[index]
		after += income[fighter.Key]
		if not fighter.Spot and PlayerData.placeFighter(player, fighter.Key) then
			moved += 1
		end
	end
	if moved == 0 then
		notify:FireClient(player, "Success", "Your best heroes are already in the house!")
	else
		notify:FireClient(player, "Success", `Best heroes placed! +¥{withCommas(math.floor((after - before) * Economy.getLegacyYen(player)))}/s`)
	end
end

function QuickActions.start(map: MapBuilder.Map)
	for _, plot in map.Plots do
		local stand = buildStand(plot)
		stands[plot] = stand
		stand.Prompt.Triggered:Connect(function(player)
			buyLevel(player, plot)
		end)
	end
	equipEvent.OnServerEvent:Connect(equipBest)
	PlayerData.onChanged(show) -- a save loaded, or something was bought

	local function onPlayerAdded(player: Player)
		local stats = player:WaitForChild("leaderstats", 30)
		local yen = stats and stats:WaitForChild("Yen", 30)
		if not yen or not yen:IsA("IntValue") then
			return
		end
		local couldBuy: boolean? = nil
		yen.Changed:Connect(function()
			-- Yen changes every second, but the button only when it becomes affordable or not.
			local info = Economy.Stages[PlayerData.getUpgrades(player).Progress + 1]
			local canBuy = info ~= nil and yen.Value >= info.Price
			if canBuy ~= couldBuy then
				couldBuy = canBuy
				show(player)
			end
		end)
		show(player)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		lastEquip[player] = nil
		lastBuy[player] = nil
	end)
end

return QuickActions
