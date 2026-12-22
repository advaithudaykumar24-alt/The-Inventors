--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local CarryService = require(script.CarryService)
local HouseService = require(script.HouseService)
local IslandService = require(script.IslandService)
local MapBuilder = require(script.MapBuilder)
local PlayerData = require(script.PlayerData)
local Requests = require(script.Requests)

local fighter = Fighters.RookieNinja
local map = MapBuilder.build(fighter)
PlayerData.start()
HouseService.start(map.Plots)
IslandService.start()
CarryService.start(map, fighter)
Requests.start()

print(`[{Config.GameName}] Server started`)
