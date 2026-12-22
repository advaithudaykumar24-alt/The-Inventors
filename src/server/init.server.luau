--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local Simulation = require(ReplicatedStorage.Shared.Simulation)
local CarryService = require(script.CarryService)
local FighterPictures = require(script.FighterPictures)
local HouseService = require(script.HouseService)
local IslandService = require(script.IslandService)
local MapBuilder = require(script.MapBuilder)
local PlayerData = require(script.PlayerData)
local Requests = require(script.Requests)

local map = MapBuilder.build(Fighters.RookieNinja)
FighterPictures.start()
PlayerData.start()
HouseService.start(map.Plots)
IslandService.start()
CarryService.start(map)
Requests.start()
Simulation.Start()

print(`[{Config.GameName}] Server started`)
