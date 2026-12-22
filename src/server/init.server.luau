--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local CarryService = require(script.CarryService)
local HouseService = require(script.HouseService)
local MapBuilder = require(script.MapBuilder)
local PlayerData = require(script.PlayerData)
local Requests = require(script.Requests)

local fighter = Fighters.RookieNinja
local map = MapBuilder.build(fighter)
PlayerData.start()
CarryService.start(map, fighter)
-- Until MapBuilder returns Plots, fighters still earn but aren't shown in a house.
HouseService.start((map :: any).Plots or {})
Requests.start()

print(`[{Config.GameName}] Server started`)
