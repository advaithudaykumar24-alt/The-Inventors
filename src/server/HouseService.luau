--!strict
-- Gives each player a house plot, stands their placed fighters in it, and pays income.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local FighterModels = require(script.Parent.FighterModels)
local FighterPictures = require(script.Parent.FighterPictures)
local MapBuilder = require(script.Parent.MapBuilder)
local PassService = require(script.Parent.PassService)
local PlayerData = require(script.Parent.PlayerData)

local inventoryEvent = ReplicatedStorage.Shared:WaitForChild("Inventory") :: RemoteEvent

type House = {
	Plot: MapBuilder.Plot?,
	Models: { [number]: { Key: string, Model: Model } },
	Income: number,
	Unpaid: number, -- the part of a Yen left over from the last payment
}

local EMPTY_SIGN = "Empty house"
local FEET_TO_BODY = 3 -- from the ground to the middle of a fighter's body

local HouseService = {}

local plots: { MapBuilder.Plot } = {}
local houses: { [Player]: House } = {}

local function findFreePlot(): MapBuilder.Plot?
	for _, plot in plots do
		local taken = false
		for _, house in houses do
			if house.Plot == plot then
				taken = true
				break
			end
		end
		if not taken then
			return plot
		end
	end
	return nil
end

-- Makes the house match the player's saved fighters, and sends them to their screen.
local function refresh(player: Player)
	local house = houses[player]
	if not house or not PlayerData.isLoaded(player) then
		return
	end

	-- The house grows first, so there is a spot for every placed fighter.
	local houseSize = PlayerData.getUpgrades(player).House
	if house.Plot then
		MapBuilder.setHouse(house.Plot, houseSize)
	end

	local yen = PassService.getYen(player) -- a gamepass makes every hero earn more
	local slots = PassService.getAbilitySlots(player)
	local owned = PlayerData.getFighters(player)
	local placed: { [number]: PlayerData.OwnedFighter } = {}
	local placedCount, waitingCount, income = 0, 0, 0
	local pets: { string } = {}
	local petIncomes: { number } = {}
	local abilities: { [number]: PlayerData.OwnedFighter } = {}
	for _, fighter in owned do
		FighterPictures.add(fighter.Id, fighter.Modifier)
		if fighter.Pet then
			table.insert(pets, FighterPictures.getName(fighter.Id, fighter.Modifier))
			table.insert(petIncomes, Economy.getIncome(fighter) * yen)
		end
		if fighter.Ability and fighter.Ability <= slots then
			abilities[fighter.Ability] = fighter
		end
		if fighter.Spot then
			placed[fighter.Spot] = fighter
			placedCount += 1
			income += Economy.getIncome(fighter) * yen
		else
			waitingCount += 1
		end
	end
	house.Income = income

	for spot, shown in house.Models do
		local fighter = placed[spot]
		if not fighter or fighter.Key ~= shown.Key then
			shown.Model:Destroy()
			house.Models[spot] = nil
		end
	end
	local plot = house.Plot
	if plot then
		for spot, fighter in placed do
			local part = plot.Spots[spot]
			local design = Fighters[fighter.Id]
			if part and design and not house.Models[spot] then
				local model = FighterModels.create(design, true, fighter.Modifier)
				model:PivotTo(part.CFrame * CFrame.new(0, part.Size.Y / 2 + FEET_TO_BODY, 0))
				model.Parent = part
				house.Models[spot] = { Key = fighter.Key, Model = model }
				model:AddTag("IncomeTag") -- Client/IncomeTags shows the attribute above their head
			end
		end
		for spot, shown in house.Models do
			shown.Model:SetAttribute("Income", Economy.getIncome(placed[spot]) * yen) -- relics change it
		end
	end

	-- Copies for display only.
	player:SetAttribute("Income", income)
	-- Every player's device draws these. One attribute each, because Roblox allows only 50
	-- characters in an attribute while Server Authority is on.
	for index = 1, Config.MaxPets do
		player:SetAttribute(`Pet{index}`, pets[index])
		player:SetAttribute(`PetIncome{index}`, petIncomes[index])
	end
	-- Simulation/PlayerMovement and CarryService use these too.
	for slot = 1, Config.MaxAbilitySlots do
		local hero = abilities[slot]
		player:SetAttribute(`AbilityPower{slot}`, if hero then Economy.getAbilityPower(hero) else nil)
		player:SetAttribute(`Ability{slot}`, if hero and Fighters[hero.Id] then Fighters[hero.Id].Class else nil)
	end
	player:SetAttribute("CanEquip", #owned > 0 and next(abilities) == nil)
	player:SetAttribute("CanPlace", waitingCount > 0 and placedCount < Economy.getHouseSpots(houseSize))
	inventoryEvent:FireClient(player, owned, PlayerData.getRelics(player), PlayerData.getIndex(player))
end

local function onPlayerAdded(player: Player)
	if houses[player] then
		return
	end
	local plot = findFreePlot()
	if plot then
		plot.Sign.Text = player.DisplayName
	else
		warn("No free house. The server size is bigger than Config.ServerSize.")
	end
	houses[player] = { Plot = plot, Models = {}, Income = 0, Unpaid = 0 }
	refresh(player)
end

local function onPlayerRemoving(player: Player)
	local house = houses[player]
	if not house then
		return
	end
	houses[player] = nil
	if house.Plot then
		house.Plot.Sign.Text = EMPTY_SIGN
	end
	for _, shown in house.Models do
		shown.Model:Destroy()
	end
end

-- The player's own island. Nil until they get one, or if the server is over full.
function HouseService.getPlot(player: Player): MapBuilder.Plot?
	local house = houses[player]
	return house and house.Plot
end

-- Every island, also the ones without an owner.
function HouseService.getPlots(): { MapBuilder.Plot }
	return plots
end

function HouseService.start(housePlots: { MapBuilder.Plot })
	plots = housePlots

	PlayerData.onChanged(refresh)
	PassService.onChanged(refresh)
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end

	task.spawn(function()
		while true do
			local elapsed = task.wait(1)
			for player, house in houses do
				house.Unpaid += house.Income * elapsed
				local whole = math.floor(house.Unpaid)
				if whole > 0 then
					house.Unpaid -= whole
					PlayerData.addYen(player, whole)
				end
			end
		end
	end)
end

return HouseService
