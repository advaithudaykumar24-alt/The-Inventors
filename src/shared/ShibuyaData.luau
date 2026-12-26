--!strict
-- Where everything in Shibuya (World 5) stands. Written by ruinscene.py, from Crisp1237's Blender file: don't edit it by hand.
-- Studs from the middle of the island's front edge: X to the side, Along the course, Up from the start.

local V, CF = Vector3.new, CFrame.new

export type Step = { Model: string, X: number, Along: number, Up: number, Turn: number, Scale: number, Pitch: number?, Roll: number? } -- Pitch lifts its far end, and Roll its left side

local ShibuyaData = {}

ShibuyaData.Start = V(0, 60, -25) -- the middle of an island's front edge
-- Simulation/Parkour works as far as the course of DuneData goes, so keep this one as long.
ShibuyaData.Finish = { Along = 276, Up = 7, Length = 40 }
ShibuyaData.Hub = { Along = 147, Up = 4 }

-- What each part of a model is made of: a model called SlabA has a part SlabAConc of concrete, and so on. Parts of Neon glow.
ShibuyaData.Looks = {
	Conc = { Material = Enum.Material.Concrete, Color = Color3.fromRGB(128, 130, 136) },
	Soot = { Material = Enum.Material.Concrete, Color = Color3.fromRGB(62, 64, 73) },
	Pale = { Material = Enum.Material.Pavement, Color = Color3.fromRGB(156, 155, 152) },
	Rock = { Material = Enum.Material.Slate, Color = Color3.fromRGB(86, 85, 90) },
	Road = { Material = Enum.Material.Asphalt, Color = Color3.fromRGB(60, 64, 73) },
	Line = { Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(198, 198, 194) },
	Brick = { Material = Enum.Material.Brick, Color = Color3.fromRGB(116, 66, 54) },
	Rust = { Material = Enum.Material.CorrodedMetal, Color = Color3.fromRGB(122, 86, 66) },
	Metal = { Material = Enum.Material.Metal, Color = Color3.fromRGB(104, 108, 118) },
	Win = { Material = Enum.Material.Glass, Color = Color3.fromRGB(18, 24, 36), Reflectance = 0.12 },
	Glass = { Material = Enum.Material.Glass, Color = Color3.fromRGB(150, 200, 226), Transparency = 0.5, Reflectance = 0.08 },
	Red = { Material = Enum.Material.Metal, Color = Color3.fromRGB(132, 36, 36) },
	Green = { Material = Enum.Material.Metal, Color = Color3.fromRGB(46, 94, 74) },
	Tact = { Material = Enum.Material.Plastic, Color = Color3.fromRGB(170, 130, 42) },
	Wood = { Material = Enum.Material.Wood, Color = Color3.fromRGB(62, 48, 40) },
	Gold = { Material = Enum.Material.Neon, Color = Color3.fromRGB(176, 108, 44) },
	Pink = { Material = Enum.Material.Neon, Color = Color3.fromRGB(190, 40, 104) },
	Cyan = { Material = Enum.Material.Neon, Color = Color3.fromRGB(26, 124, 150) },
} :: { [string]: { Material: Enum.Material, Color: Color3, Transparency: number?, Reflectance: number? } }

-- Size is the model's own size, and Middle is where its middle is from the point it stands on.
ShibuyaData.Models = {
	BldAConc = { Size = V(44.02, 113.93, 33.87), Middle = V(0, 56.96, -16.68) },
	BldACyan = { Size = V(20.12, 15.62, 0.01), Middle = V(8.38, 63.13, 0.6) },
	BldAGold = { Size = V(26.87, 17.87, 0.01), Middle = V(5, 62, 0.6) },
	BldAMetal = { Size = V(36.5, 44, 1.15), Middle = V(1.25, 50, 0.32) },
	BldAPale = { Size = V(4.38, 17.57, 0.01), Middle = V(-14.05, 44.38, 1.03) },
	BldAPink = { Size = V(24.62, 17.87, 0.01), Middle = V(3.88, 62, 0.6) },
	BldARust = { Size = V(43.22, 81.23, 32.06), Middle = V(0.27, 75.69, -15.53) },
	BldASoot = { Size = V(44, 108.8, 33.6), Middle = V(0, 54.4, -16.8) },
	BldAWin = { Size = V(43.3, 106.24, 33.85), Middle = V(0, 54.66, -16.32) },
	BldBConc = { Size = V(39.92, 85.94, 36.26), Middle = V(0, 42.97, -17.88) },
	BldBMetal = { Size = V(24, 16, 0.8), Middle = V(-7, 50, 0.15) },
	BldBRust = { Size = V(38.92, 76.62, 31.56), Middle = V(0.21, 55.66, -17.55) },
	BldBSoot = { Size = V(39.92, 91.56, 36.02), Middle = V(0, 45.78, -18) },
	BldBWin = { Size = V(39.2, 83.16, 36.25), Middle = V(0, 43.16, -17.53) },
	BldCConc = { Size = V(27.52, 156, 27.52), Middle = V(0, 78, -13.75) },
	BldCRust = { Size = V(16.24, 93.4, 25.19), Middle = V(0, 109.34, -13.45) },
	BldCSoot = { Size = V(27.52, 156, 27.52), Middle = V(0, 78, -13.75) },
	BldCWin = { Size = V(26.8, 153.4, 26.8), Middle = V(0, 78.26, -13.75) },
	BldDBrick = { Size = V(46.42, 57.27, 31.02), Middle = V(0, 28.64, -15.5) },
	BldDConc = { Size = V(46.42, 52.96, 31.02), Middle = V(0, 26.48, -15.5) },
	BldDMetal = { Size = V(31.97, 32.17, 0.8), Middle = V(-3.52, 23.92, 0.5) },
	BldDPale = { Size = V(29.58, 21.93, 0.01), Middle = V(-3.92, 24.5, 1.03) },
	BldDRust = { Size = V(45.59, 49.29, 29.4), Middle = V(0.53, 35.38, -14.2) },
	BldDSoot = { Size = V(46.4, 52.52, 31), Middle = V(0, 26.26, -15.5) },
	BldDWin = { Size = V(45.7, 50.16, 30.3), Middle = V(0, 26.66, -15.5) },
	BldEConc = { Size = V(36.42, 125.4, 30.12), Middle = V(0, 62.7, -14.95) },
	BldECyan = { Size = V(6.08, 41.7, 0.15), Middle = V(-11.5, 63, 0.95) },
	BldEMetal = { Size = V(6.2, 42, 0.8), Middle = V(-11.5, 63, 0.5) },
	BldEPale = { Size = V(36.42, 125.4, 30.02), Middle = V(0, 62.7, -15) },
	BldERust = { Size = V(37.03, 95.81, 28.57), Middle = V(-1.04, 79.18, -13.78) },
	BldESoot = { Size = V(36.4, 125.13, 30), Middle = V(0, 62.57, -15) },
	BldEWin = { Size = V(35.7, 122.76, 29.3), Middle = V(0, 62.96, -15) },
	BldEndConc = { Size = V(96.02, 129.42, 39.96), Middle = V(0, 64.71, -19.97) },
	BldEndCyan = { Size = V(53.87, 37.87, 0.01), Middle = V(0, 76, 0.7) },
	BldEndGold = { Size = V(25.84, 30.78, 0.01), Middle = V(0, 76.57, 0.8) },
	BldEndMetal = { Size = V(57, 41, 0.8), Middle = V(0, 76, 0.25) },
	BldEndPink = { Size = V(21.22, 10.13, 0.01), Middle = V(0.03, 106.87, 0.98) },
	BldEndRust = { Size = V(93.79, 108.07, 36.54), Middle = V(-0.24, 77.92, -19.14) },
	BldEndSoot = { Size = V(96, 125.4, 39.6), Middle = V(0, 62.7, -19.8) },
	BldEndWin = { Size = V(95.3, 122.76, 40.17), Middle = V(0, 62.96, -19.16) },
	BldFConc = { Size = V(53.6, 119.59, 34.32), Middle = V(9.54, 52.54, -16.86) },
	BldFRust = { Size = V(35, 52.06, 30.84), Middle = V(13.15, 84.6, -16.29) },
	BldFSoot = { Size = V(51.03, 111.39, 33.6), Middle = V(9.54, 48.44, -16.8) },
	BldFWin = { Size = V(51.85, 110.98, 32.9), Middle = V(9.32, 49.83, -16.8) },
	BldGConc = { Size = V(58.02, 66.18, 36.02), Middle = V(0, 33.09, -18) },
	BldGMetal = { Size = V(40.8, 39, 1.15), Middle = V(-5.6, 29.5, 0.32) },
	BldGPale = { Size = V(58.02, 71.63, 37.04), Middle = V(0, 35.82, -17.49) },
	BldGRust = { Size = V(57.33, 55.7, 34.65), Middle = V(0.02, 45.55, -16.82) },
	BldGSoot = { Size = V(58, 64.99, 36), Middle = V(0, 32.49, -18) },
	BldGWin = { Size = V(57.3, 63.36, 36.25), Middle = V(0, 33.26, -17.53) },
	BldHConc = { Size = V(37.22, 193.24, 37.22), Middle = V(0, 96.62, -18.6) },
	BldHRust = { Size = V(36.19, 120.81, 35.29), Middle = V(0.4, 140.74, -18.73) },
	BldHSoot = { Size = V(37.22, 198.65, 37.22), Middle = V(0, 99.32, -18.6) },
	BldHWin = { Size = V(36.5, 190.44, 36.5), Middle = V(0, 96.88, -18.6) },
	BlockBrick = { Size = V(5, 8.4, 5), Middle = V(0, -5.2, 0) },
	BlockConc = { Size = V(7.68, 15.83, 7.66), Middle = V(-0.1, -8.27, -0.03) },
	BlockMetal = { Size = V(4.4, 6.72, 4.4), Middle = V(0, -5.03, 0) },
	BlockPale = { Size = V(7.57, 0.58, 7.82), Middle = V(-0.22, -0.29, 0) },
	BlockRock = { Size = V(7.02, 7.47, 6.89), Middle = V(-0.09, -13.49, -0.05) },
	BlockRust = { Size = V(8.83, 10.29, 9.77), Middle = V(0, -5.9, -0.19) },
	BlockSoot = { Size = V(5.42, 9.43, 5.25), Middle = V(-0.37, -4.68, 0.13) },
	BlockWin = { Size = V(4.3, 6.72, 4.3), Middle = V(0, -5.03, 0) },
	BoardBConc = { Size = V(1.74, 1.17, 3.28), Middle = V(-2.6, -5.42, 0.38) },
	BoardBCyan = { Size = V(3.13, 0.98, 3.9), Middle = V(1.61, 0.29, -1.05) },
	BoardBGlass = { Size = V(4.69, 0.56, 2.13), Middle = V(0.48, -5.06, -2.94) },
	BoardBGold = { Size = V(4.68, 1.12, 3.9), Middle = V(-0.66, -0.65, 0.96) },
	BoardBMetal = { Size = V(7.35, 4.05, 6.63), Middle = V(0.33, -1.19, -0.1) },
	BoardBPink = { Size = V(2.95, 1.46, 5.91), Middle = V(-1.47, -0.72, -0.04) },
	BoardBRock = { Size = V(0.45, 0.43, 0.41), Middle = V(2.73, -6.18, -2.79) },
	BoardBRust = { Size = V(4.41, 2.41, 9.49), Middle = V(0.38, -1.45, -1.01) },
	BoardBWin = { Size = V(6.4, 7.25, 6.41), Middle = V(0.14, -3.33, 0.2) },
	BoardConc = { Size = V(5.04, 0.98, 0.81), Middle = V(-0.84, -4.69, -1.05) },
	BoardGlass = { Size = V(0.5, 0.42, 0.32), Middle = V(-3.45, -5.46, -0.46) },
	BoardMetal = { Size = V(7.9, 3.72, 7.19), Middle = V(-0.28, -1.2, 0.08) },
	BoardRock = { Size = V(2.17, 2.14, 4.98), Middle = V(2.7, -5.7, -0.27) },
	BoardRust = { Size = V(4.7, 2.99, 9.55), Middle = V(-0.28, -1.92, -0.77) },
	BoardWin = { Size = V(6.89, 7.36, 7.91), Middle = V(-0.07, -3.06, 0.75) },
	BusGreen = { Size = V(5.42, 5.6, 20.7), Middle = V(0, -2.8, 0) },
	BusMetal = { Size = V(5.72, 1.01, 14.06), Middle = V(0, -5.6, 0) },
	BusPale = { Size = V(2.27, 0.06, 15.1), Middle = V(0, 0.02, 0) },
	BusRock = { Size = V(6.49, 4.3, 18.3), Middle = V(0.32, -8.77, 0.09) },
	BusRust = { Size = V(5.61, 5.62, 17.64), Middle = V(0.06, -2.76, -1.08) },
	BusWin = { Size = V(5.62, 5.82, 20.52), Middle = V(0, -3.7, 0) },
	ColumnAConc = { Size = V(13.74, 36.12, 7.45), Middle = V(2.93, 0.36, 0.1) },
	ColumnAMetal = { Size = V(3.41, 8.83, 0.8), Middle = V(6.09, 8.73, 4.1) },
	ColumnAPale = { Size = V(7.06, 0.71, 7.58), Middle = V(0.07, -0.36, 0.09) },
	ColumnAPink = { Size = V(3.26, 8.51, 0.15), Middle = V(6.09, 8.73, 4.56) },
	ColumnARock = { Size = V(6.71, 37.5, 6.46), Middle = V(6.49, -2.95, 0.08) },
	ColumnARust = { Size = V(11.19, 43.85, 9.45), Middle = V(4.87, -0.51, -0.62) },
	ColumnASoot = { Size = V(12.97, 24.22, 6.5), Middle = V(3.36, 0.11, 0) },
	ColumnBConc = { Size = V(8.82, 4.55, 7.25), Middle = V(0.49, -2.69, -0.02) },
	ColumnBRoad = { Size = V(7.41, 0.72, 7.41), Middle = V(-0.27, -0.36, -0.05) },
	ColumnBRock = { Size = V(6.91, 35.89, 6.65), Middle = V(6.59, -4.14, -0.07) },
	ColumnBRust = { Size = V(16.22, 42.12, 8.4), Middle = V(2.43, -1.47, -0.1) },
	ColumnBSoot = { Size = V(11.13, 34.55, 6.9), Middle = V(4.68, -0.7, 0) },
	DeadTreeWood = { Size = V(9.98, 18.67, 10.73), Middle = V(0.57, 8.27, 0.24) },
	GirderConc = { Size = V(5.28, 7.14, 12.8), Middle = V(-0.46, -2.41, 0) },
	GirderGlass = { Size = V(0.42, 0.36, 0.38), Middle = V(0.86, -6.14, -0.71) },
	GirderLine = { Size = V(0.22, 1.01, 10.44), Middle = V(0, 1.02, 0) },
	GirderRoad = { Size = V(3.2, 1.85, 12.8), Middle = V(0, 0.58, 0) },
	GirderRock = { Size = V(2.61, 2.64, 4.21), Middle = V(-0.69, -4.99, -1.18) },
	GirderRust = { Size = V(3.44, 3.3, 18.94), Middle = V(-0.04, -0.95, 0.37) },
	GlassAGlass = { Size = V(8.78, 4.79, 8.98), Middle = V(0.19, -2.4, 0.1) },
	GlassALine = { Size = V(8.46, 2.12, 9.07), Middle = V(0.4, -1.03, 0.1) },
	GlassAMetal = { Size = V(7.03, 0.4, 6.85), Middle = V(0, -0.54, 0) },
	GlassARust = { Size = V(1.13, 0.7, 0.58), Middle = V(4.1, -0.85, -1.02) },
	GlassBGlass = { Size = V(7.07, 4.89, 7.24), Middle = V(0.05, -2.45, -0.21) },
	GlassBLine = { Size = V(7.05, 2.11, 7.34), Middle = V(0.11, -1.03, -0.21) },
	GlassBMetal = { Size = V(6.08, 0.4, 5.92), Middle = V(0, -0.54, 0) },
	GlassBRust = { Size = V(1.93, 0.87, 0.41), Middle = V(3.56, -0.83, -0.29) },
	GlassCGlass = { Size = V(8.45, 5.19, 8.43), Middle = V(0.13, -2.6, 0.02) },
	GlassCLine = { Size = V(8.55, 2.14, 8.53), Middle = V(0.13, -1.04, 0.02) },
	GlassCMetal = { Size = V(6.55, 0.4, 6.39), Middle = V(0, -0.54, 0) },
	GlassCRust = { Size = V(1.42, 0.57, 0.5), Middle = V(4.03, -0.76, 0.25) },
	HomeConc = { Size = V(97.6, 40.79, 87.1), Middle = V(0, -19.11, 43.25) },
	HomeLine = { Size = V(88, 0.01, 79), Middle = V(0, 0, 42.5) },
	HomePale = { Size = V(85.2, 0.01, 76.4), Middle = V(0, 0, 42.4) },
	HomeRailMetal = { Size = V(95.6, 2.57, 81.71), Middle = V(0, 1.95, 44.94) },
	HomeRailRust = { Size = V(95.8, 3.34, 80.37), Middle = V(-0.08, 1.55, 45.72) },
	HomeRock = { Size = V(91.23, 1.99, 45.05), Middle = V(0.24, 0.12, 62.18) },
	HomeRust = { Size = V(55.6, 2.33, 3.89), Middle = V(-0.19, -1.89, -1.2) },
	HomeSoot = { Size = V(94.44, 46.03, 84.4), Middle = V(0.18, -22.99, 43.2) },
	HomeWin = { Size = V(93.99, 39.9, 83.64), Middle = V(0, -24.49, 43.17) },
	HouseBitConc = { Size = V(29.06, 44.17, 22.04), Middle = V(-0.54, 1.92, 0.33) },
	HouseBitRock = { Size = V(29.21, 19.78, 21.66), Middle = V(-0.24, -10.73, 0.3) },
	HouseBitRust = { Size = V(26.94, 26.63, 23.69), Middle = V(-2.71, 10.77, -0.07) },
	HouseBitSoot = { Size = V(16.2, 24, 13.8), Middle = V(0, 12, 0.1) },
	HouseBitWin = { Size = V(15.5, 21.6, 13.1), Middle = V(0, 12.24, 0.1) },
	HubConc = { Size = V(80.5, 112.33, 30.57), Middle = V(0, 7.16, -0.14) },
	HubCyan = { Size = V(1.09, 1.45, 1.89), Middle = V(5, 12, -8) },
	HubGold = { Size = V(1.36, 1.28, 1.87), Middle = V(-12, 11.4, 8) },
	HubMetal = { Size = V(33.47, 14.98, 30.25), Middle = V(1.77, 8.85, 0.42) },
	HubPale = { Size = V(32, 0.01, 30), Middle = V(0, 0, 0) },
	HubPink = { Size = V(7.92, 2.49, 0.01), Middle = V(6.51, 14.41, 15.63) },
	HubRock = { Size = V(80.44, 14.75, 30.19), Middle = V(0, 5.97, 0.06) },
	HubRust = { Size = V(76.33, 105.61, 32.17), Middle = V(-0.79, 12.7, 0.07) },
	HubSoot = { Size = V(79.8, 109.6, 30), Middle = V(0, 5.8, 0) },
	HubWin = { Size = V(79.1, 107.19, 29.3), Middle = V(0, 6.02, 0) },
	IslandConc = { Size = V(12.01, 13.81, 9.08), Middle = V(-0.97, -6.07, 0.56) },
	IslandLine = { Size = V(0.5, 0.05, 7.4), Middle = V(-0.2, 0.03, -0.6) },
	IslandMetal = { Size = V(2.68, 10.46, 4.04), Middle = V(3.6, 4.73, -3.32) },
	IslandRoad = { Size = V(12.6, 0.72, 12.07), Middle = V(-0.12, -0.36, -0.06) },
	IslandRock = { Size = V(12.35, 11.23, 12.53), Middle = V(-0.1, -6.03, 0.3) },
	IslandRust = { Size = V(15.43, 1.32, 14.16), Middle = V(-0.61, -1.12, 0.12) },
	IslandSoot = { Size = V(9.52, 0.01, 8.96), Middle = V(-0.06, 0.03, 0.42) },
	LampConc = { Size = V(1.6, 1.4, 1.52), Middle = V(0, 0.7, 0) },
	LampMetal = { Size = V(9.49, 15.8, 5.29), Middle = V(4.45, 8.9, 2.34) },
	LightsConc = { Size = V(17.33, 3.16, 4.83), Middle = V(-0.02, -10.49, 0.59) },
	LightsMetal = { Size = V(17.21, 19.86, 1.48), Middle = V(0.08, 4.69, 0) },
	LightsPink = { Size = V(1.25, 1.25, 1.48), Middle = V(-8.06, 14, 0) },
	LightsRoad = { Size = V(22.15, 0.6, 6.09), Middle = V(-0.05, -5.3, 0.05) },
	LightsRock = { Size = V(22.05, 6.73, 6.18), Middle = V(-0.05, -8.72, -0.04) },
	LightsRust = { Size = V(20.98, 14.2, 9.75), Middle = V(-2.09, 0.61, 0.33) },
	LightsSoot = { Size = V(17.97, 0.01, 3.37), Middle = V(0.02, -4.97, 0.84) },
	LightsTact = { Size = V(11.1, 0.45, 0.47), Middle = V(0.35, 7, 0) },
	LightsWin = { Size = V(18.3, 5.81, 1.58), Middle = V(0, 12.2, 0) },
	MetroGreen = { Size = V(98.09, 39.97, 13.49), Middle = V(-23.05, 15.53, 1.33) },
	MetroMetal = { Size = V(98.25, 41.09, 15.3), Middle = V(-23.04, 15.45, 0.82) },
	MetroPale = { Size = V(93.83, 36.01, 8.6), Middle = V(-22.56, 18.04, 2.8) },
	MetroRust = { Size = V(95.78, 34.07, 11.35), Middle = V(-24.11, 12.02, -1.28) },
	MetroSoot = { Size = V(95.09, 34.2, 8.28), Middle = V(-22.04, 18.93, 1.57) },
	MetroWin = { Size = V(97.78, 38.6, 11.5), Middle = V(-23.29, 15.37, 1.41) },
	PlazaBrick = { Size = V(42.02, 44.8, 38.42), Middle = V(0, -23.6, -20.2) },
	PlazaConc = { Size = V(45, 47.99, 41), Middle = V(0, -22.01, -20) },
	PlazaPale = { Size = V(43.73, 0.16, 39.7), Middle = V(0.01, -0.03, -20) },
	PlazaRock = { Size = V(43.78, 2.71, 31.02), Middle = V(0.09, 0.14, -17.82) },
	PlazaRust = { Size = V(40.36, 35.64, 40.26), Middle = V(-0.05, -18.06, -16.1) },
	PlazaSoot = { Size = V(42, 44.8, 38.4), Middle = V(0, -23.6, -20.2) },
	PlazaWin = { Size = V(41.3, 42.24, 37.7), Middle = V(0, -23.34, -20.2) },
	PolesConc = { Size = V(15.37, 23.84, 5.54), Middle = V(-0.47, 1.08, 0.07) },
	PolesMetal = { Size = V(14.7, 3.6, 1.5), Middle = V(0, 6.8, 1.1) },
	PolesPale = { Size = V(19.04, 0.48, 5.45), Middle = V(-0.06, -4.24, 0.08) },
	PolesRed = { Size = V(1.4, 1.4, 1.4), Middle = V(0, 7.9, 0) },
	PolesRock = { Size = V(19, 6.39, 6.18), Middle = V(-0.1, -7.48, -0.32) },
	PolesRust = { Size = V(18.93, 17.78, 8.82), Middle = V(-0.96, 3.24, 0.16) },
	PolesSoot = { Size = V(17.69, 0.01, 4.61), Middle = V(0.06, -3.97, -0.01) },
	PolesWin = { Size = V(17.74, 12.44, 1.24), Middle = V(0.01, 5.8, -0.36) },
	RailwayConc = { Size = V(1040, 31.64, 20.31), Middle = V(0, 12.98, 2) },
	RailwayRock = { Size = V(105.32, 5.43, 12.07), Middle = V(15.95, 25.26, 0.65) },
	RailwayRust = { Size = V(1044, 7.44, 10.89), Middle = V(0, 23.68, 0.59) },
	RubbleABrick = { Size = V(15.09, 7.53, 26.18), Middle = V(2.35, 3.48, -1.4) },
	RubbleAConc = { Size = V(26.54, 8.16, 25.17), Middle = V(1.16, 3.63, -1.69) },
	RubbleAPale = { Size = V(24.42, 7.97, 29.54), Middle = V(3.03, 3.15, -0.77) },
	RubbleARock = { Size = V(30.64, 7.8, 30.17), Middle = V(-0.48, 3.1, -0.43) },
	RubbleARust = { Size = V(28.48, 8.79, 23.27), Middle = V(2.44, 4.24, 4.3) },
	RubbleASoot = { Size = V(17.25, 3.03, 16.44), Middle = V(-1.66, 3.97, 0.18) },
	RubbleBBrick = { Size = V(15.61, 4.95, 16.74), Middle = V(1.19, 1.99, -2.84) },
	RubbleBConc = { Size = V(13.1, 4.79, 16.38), Middle = V(4.1, 1.83, 1.23) },
	RubbleBPale = { Size = V(12.28, 3.09, 11.03), Middle = V(2.14, 2.34, -2.15) },
	RubbleBRock = { Size = V(20.45, 4.8, 17.91), Middle = V(0.1, 1.6, -0.44) },
	RubbleBRust = { Size = V(17.46, 5.45, 11.89), Middle = V(5.21, 2.77, -0.93) },
	RubbleBSoot = { Size = V(18.59, 4.6, 13.93), Middle = V(0.3, 1.72, -0.03) },
	RunGlassConc = { Size = V(4.65, 30.3, 14.32), Middle = V(2.9, 0.77, 0.12) },
	RunGlassGlass = { Size = V(2.82, 46.9, 18.03), Middle = V(1.17, 1.14, 0.1) },
	RunGlassMetal = { Size = V(0.5, 38.17, 17.99), Middle = V(0.3, 1.98, -0.03) },
	RunGlassRust = { Size = V(4.37, 30.62, 9.98), Middle = V(5.26, 0.41, 0.06) },
	RunLongBrick = { Size = V(3.79, 39.03, 37.38), Middle = V(1.9, -3.13, -0.59) },
	RunLongConc = { Size = V(4.22, 19.68, 22.64), Middle = V(3.78, -0.95, 1.03) },
	RunLongCyan = { Size = V(0.15, 10.7, 2.48), Middle = V(-0.96, 7, 3) },
	RunLongMetal = { Size = V(1.2, 28.29, 29.23), Middle = V(-0.3, -0.83, 0) },
	RunLongPale = { Size = V(0.01, 5.78, 2.02), Middle = V(-1.03, 6.22, -11.49) },
	RunLongRock = { Size = V(4.42, 42.64, 34.77), Middle = V(1.8, -3.84, -0.15) },
	RunLongRust = { Size = V(8.63, 39.91, 41.07), Middle = V(3.81, -1.17, -0.43) },
	RunLongSoot = { Size = V(1.71, 30, 33.7), Middle = V(0.86, -1, -0.38) },
	RunLongWin = { Size = V(0.01, 28.29, 31.07), Middle = V(0.35, -0.83, 0) },
	RunScreenConc = { Size = V(4.64, 43.83, 19.55), Middle = V(2.27, -3.31, 0.29) },
	RunScreenCyan = { Size = V(0.01, 18.87, 14.28), Middle = V(0.05, 2, 0) },
	RunScreenGold = { Size = V(0.01, 14.65, 12.22), Middle = V(0.05, 2, -1.03) },
	RunScreenMetal = { Size = V(0.8, 30.4, 15.2), Middle = V(0.5, 0.16, 0) },
	RunScreenRock = { Size = V(3.7, 42.94, 16.93), Middle = V(1.52, -2.24, 0.02) },
	RunScreenRust = { Size = V(7.37, 42.44, 23.63), Middle = V(3.54, 0.12, 0.55) },
	RunScreenSoot = { Size = V(1.71, 32, 18.39), Middle = V(0.85, 0, -0.85) },
	RunScreenWin = { Size = V(0.3, 30.4, 14.25), Middle = V(0.2, 0.16, 0.01) },
	SkylineConc = { Size = V(1374.27, 304.66, 1321.91), Middle = V(23.93, 127.96, -118.46) },
	SkylineRock = { Size = V(1351.96, 315.06, 1400.38), Middle = V(-20.64, 133.25, -152.23) },
	SkylineSoot = { Size = V(1386.55, 321.87, 1297.1), Middle = V(5.15, 137.17, -123.85) },
	SkylineWin = { Size = V(1318.43, 179.55, 1315.8), Middle = V(9.08, 107.74, -145.57) },
	SlabALine = { Size = V(6.25, 0.01, 7.8), Middle = V(-0.42, 0.02, -0.05) },
	SlabARoad = { Size = V(8.36, 0.65, 8), Middle = V(0.01, -0.33, -0.06) },
	SlabARock = { Size = V(8.2, 7.74, 8.32), Middle = V(0.03, -4.25, 0.15) },
	SlabARust = { Size = V(8.88, 1.48, 3.3), Middle = V(1.92, -1.03, 2.41) },
	SlabASoot = { Size = V(6.49, 0.01, 3.71), Middle = V(0.02, 0.03, 0.54) },
	SlabBConc = { Size = V(6.92, 5.51, 7.08), Middle = V(-0.06, -2.06, 0.1) },
	SlabBRust = { Size = V(8.77, 1.13, 9.59), Middle = V(-0.35, -1.37, -0.13) },
	SlabBSoot = { Size = V(4.69, 0.01, 3.73), Middle = V(0.46, 0.03, 0.42) },
	SlabCConc = { Size = V(7.4, 3.56, 7.75), Middle = V(1.08, -5.75, -0.23) },
	SlabCPale = { Size = V(7.78, 0.46, 7.74), Middle = V(0.17, -0.23, 0.07) },
	SlabCRock = { Size = V(7.73, 8.57, 7.62), Middle = V(0.14, -4.56, 0.07) },
	SlabCRust = { Size = V(9.39, 0.79, 3.46), Middle = V(1.05, -0.66, -2.22) },
	SlabCSoot = { Size = V(6.5, 0.01, 6.29), Middle = V(-0.04, 0.03, 0.23) },
	SlabCWood = { Size = V(8, 12.97, 7.79), Middle = V(1.38, -0.53, -1.31) },
	SlideConc = { Size = V(6.75, 8.12, 17.53), Middle = V(0, -5.91, 0.53) },
	SlideGlass = { Size = V(5.3, 8.15, 21.96), Middle = V(0, -4.09, 0.03) },
	SlideLine = { Size = V(3.42, 5.41, 14.88), Middle = V(-0.53, -3.75, 0.63) },
	SlideMetal = { Size = V(5.62, 8.85, 23.22), Middle = V(0, -4.21, 0.08) },
	SlideRust = { Size = V(5.94, 10.92, 28.23), Middle = V(0.03, -4.41, 0.76) },
	StairsConc = { Size = V(7.09, 7.99, 17.66), Middle = V(-0.48, -1.19, 0.12) },
	StairsPale = { Size = V(7.22, 4.79, 17.72), Middle = V(0.18, 1.81, 0.09) },
	StairsRoad = { Size = V(5.3, 0.6, 5.15), Middle = V(0.96, 1.1, 1.88) },
	StairsRock = { Size = V(6.32, 7.7, 13.18), Middle = V(0.77, 0, -2.18) },
	StairsRust = { Size = V(8.32, 5.54, 19.19), Middle = V(-0.62, 1.17, 0.61) },
	StairsSoot = { Size = V(5.48, 4.2, 16.15), Middle = V(-0.25, 2.13, -0.18) },
	StreetLine = { Size = V(156, 6.34, 260), Middle = V(0, -0.05, -155) },
	StreetPale = { Size = V(1050, 8.44, 1050), Middle = V(0, -0.91, -150) },
	StreetRoad = { Size = V(1050, 19.98, 1050), Middle = V(0, -3.69, -150) },
	StreetRock = { Size = V(336.64, 5.6, 437.66), Middle = V(-3.8, 2.25, -137.12) },
	TrainConc = { Size = V(2.94, 2.68, 3.58), Middle = V(1.16, -7.79, 0.45) },
	TrainGlass = { Size = V(5.93, 3.54, 4.48), Middle = V(0.41, -7.34, 0.42) },
	TrainGreen = { Size = V(2.96, 2.36, 13.6), Middle = V(0, -1.4, 0) },
	TrainMetal = { Size = V(2.92, 3.33, 13.69), Middle = V(0, -1.67, 0.03) },
	TrainPale = { Size = V(1.4, 0.05, 10.06), Middle = V(0, 0.02, 0) },
	TrainRock = { Size = V(3.2, 2.95, 0.69), Middle = V(0.63, -6.54, -2.18) },
	TrainRust = { Size = V(3.67, 4, 15.7), Middle = V(0.46, -2.35, -1.12) },
	TrainSoot = { Size = V(3.25, 0.03, 11.84), Middle = V(-0.09, 0.01, 0.21) },
	TrainWin = { Size = V(2.81, 4.41, 15.55), Middle = V(0, -2.81, -0.9) },
	WalkConc = { Size = V(8.44, 5.99, 8.3), Middle = V(0.04, -3.31, 0.05) },
	WalkPale = { Size = V(8.68, 0.53, 8.27), Middle = V(0.03, -0.26, -0.12) },
	WalkRust = { Size = V(10.08, 1.05, 8.27), Middle = V(1.26, -1.06, 0.75) },
	WalkSoot = { Size = V(4.96, 0.01, 6.11), Middle = V(1.05, 0.03, -0.31) },
	WalkTact = { Size = V(1.5, 0.07, 8.05), Middle = V(0, 0.07, -0.07) },
	WingConc = { Size = V(22.86, 2.44, 25.23), Middle = V(-0.21, 0.55, -0.85) },
	WingCyan = { Size = V(0.67, 1.85, 1.41), Middle = V(9.05, 2.1, 9.3) },
	WingMetal = { Size = V(3.07, 3.74, 3.31), Middle = V(10, 1.5, 9) },
	WingPale = { Size = V(24.1, 1.4, 30), Middle = V(0, -0.7, 0) },
	WingRock = { Size = V(23.03, 2.44, 21.86), Middle = V(0.16, 0.35, -0.45) },
	WingRust = { Size = V(19.34, 1.33, 33.36), Middle = V(-0.15, -0.96, -0.03) },
	WingSoot = { Size = V(24, 0.03, 29.6), Middle = V(0, 0.02, 0) },
	WreckAGlass = { Size = V(1.03, 0.32, 0.91), Middle = V(3.21, 0.35, 2.19) },
	WreckAMetal = { Size = V(6.31, 1.49, 7.23), Middle = V(-0.65, 0.91, -0.05) },
	WreckARed = { Size = V(8.23, 4.57, 15.98), Middle = V(-0.39, 2.44, 0.09) },
	WreckARust = { Size = V(5.26, 1.84, 7.47), Middle = V(0, 1.9, 1.62) },
	WreckAWin = { Size = V(5.17, 4.14, 8.23), Middle = V(0.04, 1.95, -0.05) },
	WreckBGlass = { Size = V(6.05, 0.5, 8.72), Middle = V(-1.24, 0.35, -1.62) },
	WreckBMetal = { Size = V(9.25, 3.38, 12.99), Middle = V(0.22, 1.77, -0.18) },
	WreckBPale = { Size = V(4.65, 2.59, 5.64), Middle = V(0.16, 0.43, 0.5) },
	WreckBRust = { Size = V(5.17, 2.06, 10.73), Middle = V(0.03, 2.19, 0.05) },
	WreckBWin = { Size = V(5.27, 4.02, 8.24), Middle = V(-0.02, 1.99, 0.02) },
	WreckBusGlass = { Size = V(1.11, 0.34, 0.96), Middle = V(4.67, 0.35, -7.95) },
	WreckBusGreen = { Size = V(6.5, 6.54, 14.91), Middle = V(0.02, 2.71, -0.19) },
	WreckBusMetal = { Size = V(9.31, 6.19, 12.68), Middle = V(1.5, 3.17, 1.31) },
	WreckBusWin = { Size = V(6.57, 6.17, 12.57), Middle = V(-0.03, 3.73, 0.63) },
	WreckCGlass = { Size = V(1.81, 0.69, 1.67), Middle = V(-3.63, 0.35, 6.23) },
	WreckCMetal = { Size = V(5.38, 1.35, 9.75), Middle = V(0.18, 0.94, 1.22) },
	WreckCRust = { Size = V(7.79, 4.85, 11.53), Middle = V(-1.05, 2.51, -0.17) },
	WreckCWin = { Size = V(5.21, 4.17, 8.24), Middle = V(-0.05, 1.9, -0.04) },
} :: { [string]: { Size: Vector3, Middle: Vector3 } }

-- The simple invisible shapes that players stand on: shape, size and place. Cylinders are upright.
ShibuyaData.Solids = {
	SlabA = {
		{ "Cylinder", V(7.2, 1.6, 7.2), CF(0, -0.8, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	SlabB = {
		{ "Cylinder", V(5.9, 1.6, 5.9), CF(0, -0.8, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	SlabC = {
		{ "Cylinder", V(6.8, 1.6, 6.8), CF(0, -0.8, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Walk = {
		{ "Cylinder", V(7.2, 1.5, 7.2), CF(0, -0.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	GlassA = {
		{ "Cylinder", V(7.4, 1.2, 7.4), CF(0, -0.6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	GlassB = {
		{ "Cylinder", V(6.4, 1.2, 6.4), CF(0, -0.6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	GlassC = {
		{ "Cylinder", V(6.9, 1.2, 6.9), CF(0, -0.6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Island = {
		{ "Cylinder", V(10, 2, 10), CF(0, -1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Board = {
		{ "Block", V(7, 1.6, 6.65), CF(-0.15, -0.78, 0.08, 0.98163, 0.18993, 0.01829, -0.19081, 0.97711, 0.09408, 0, -0.09585, 0.9954) },
	},
	BoardB = {
		{ "Block", V(6.4, 1.6, 6.08), CF(0.19, -0.77, -0.1, 0.9703, -0.24012, 0.02948, 0.24192, 0.96306, -0.11825, 0, 0.12187, 0.99255) },
	},
	Train = {
		{ "Block", V(2.6, 1.8, 13.6), CF(0, -0.9, 0.05, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Girder = {
		{ "Block", V(3, 1.6, 2.03), CF(0, -0.41, 5.3, 1, 0, 0, 0, 0.9252, -0.37948, 0, 0.37948, 0.9252) },
		{ "Block", V(3, 1.6, 1.97), CF(0, 0.12, 3.78, 1, 0, 0, 0, 0.95966, -0.28115, 0, 0.28115, 0.95966) },
		{ "Block", V(3, 1.6, 1.92), CF(0, 0.48, 2.26, 1, 0, 0, 0, 0.9849, -0.17313, 0, 0.17313, 0.9849) },
		{ "Block", V(3, 1.6, 1.9), CF(0, 0.65, 0.75, 1, 0, 0, 0, 0.99829, -0.05849, 0, 0.05849, 0.99829) },
		{ "Block", V(3, 1.6, 1.9), CF(0, 0.65, -0.75, 1, 0, 0, 0, 0.99829, 0.05849, 0, -0.05849, 0.99829) },
		{ "Block", V(3, 1.6, 1.92), CF(0, 0.48, -2.26, 1, 0, 0, 0, 0.9849, 0.17313, 0, -0.17313, 0.9849) },
		{ "Block", V(3, 1.6, 1.97), CF(0, 0.12, -3.78, 1, 0, 0, 0, 0.95966, 0.28115, 0, -0.28115, 0.95966) },
		{ "Block", V(3, 1.6, 2.03), CF(0, -0.41, -5.3, 1, 0, 0, 0, 0.9252, 0.37948, 0, -0.37948, 0.9252) },
	},
	Stairs = {
		{ "Cylinder", V(5.04, 1.6, 5.04), CF(-0.7, -0.8, 5.8, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Cylinder", V(4.75, 1.6, 4.75), CF(0.9, 0.6, 1.9, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Cylinder", V(4.85, 1.6, 4.85), CF(-0.6, 2, -2, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Cylinder", V(5.24, 1.6, 5.24), CF(0.6, 3.4, -5.9, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Bus = {
		{ "Block", V(5, 1.6, 20.3), CF(0, -0.8, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Slide = {
		{ "Block", V(5, 1.6, 12), CF(0, -2.75, 5.77, 1, 0, 0, 0, 0.93979, 0.34174, 0, -0.34174, 0.93979) },
		{ "Block", V(5, 1.6, 12), CF(0, -6.75, -5.23, 1, 0, 0, 0, 0.93979, 0.34174, 0, -0.34174, 0.93979) },
	},
	ColumnA = {
		{ "Cylinder", V(6.4, 32, 6.4), CF(6.6, -1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Cylinder", V(6.4, 1.4, 6.4), CF(-0.1, -0.7, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	ColumnB = {
		{ "Cylinder", V(6.8, 32, 6.8), CF(6.8, -1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Cylinder", V(6.4, 1.4, 6.4), CF(-0.1, -0.7, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Block = {
		{ "Cylinder", V(6.4, 9, 6.4), CF(0, -4.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	RunGlass = {
		{ "Block", V(1.7, 33, 15.4), CF(0.85, 2, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	RunScreen = {
		{ "Block", V(1.7, 32, 15.2), CF(0.85, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	RunLong = {
		{ "Block", V(1.7, 30, 32), CF(0.85, -1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Lights = {
		{ "Block", V(2, 16, 2), CF(-7.8, 2, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(2, 16, 2), CF(7.8, 2, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Poles = {
		{ "Block", V(2.4, 17, 2.4), CF(-6.6, 4.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(2.4, 17, 2.4), CF(6.6, 4.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Hub = {
		{ "Block", V(6, 0.8, 9.6), CF(-10, -0.6, -0.2, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(32, 1.6, 12.7), CF(0, -0.8, 8.65, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(32, 1.6, 12.3), CF(0, -0.8, -8.85, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(1.7, 17, 1.7), CF(-15.1, 8.5, 13.8, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(1.7, 17, 1.7), CF(-15.1, 8.5, -13.8, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(1.7, 17, 1.7), CF(15.1, 8.5, 13.8, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(1.7, 17, 1.7), CF(15.1, 8.5, -13.8, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(10.6, 17, 1.2), CF(-14.9, 8.5, 14.6, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(10.6, 17, 1.2), CF(-14.9, 8.5, -14.6, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(10.6, 17, 1.2), CF(14.9, 8.5, 14.6, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(10.6, 17, 1.2), CF(14.9, 8.5, -14.6, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(0.9, 17, 4.7), CF(-16.6, 8.5, 11.85, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(0.9, 17, 4.7), CF(-16.6, 8.5, -11.85, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(0.9, 6.31, 3.5), CF(-16.6, 3.15, 7.75, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(0.9, 8.7, 2.5), CF(-16.6, 4.35, -8.25, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(0.9, 17, 4.7), CF(16.6, 8.5, 11.85, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(0.9, 17, 4.7), CF(16.6, 8.5, -11.85, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(0.9, 6.44, 3.5), CF(16.6, 3.22, 7.75, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(0.9, 8.27, 2.5), CF(16.6, 4.14, -8.25, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Wing = {
		{ "Block", V(24, 1.6, 30), CF(0, -0.8, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
} :: { [string]: { any } }

-- The steps of each stage. The start, the building in the middle and the finish are the same in all.
ShibuyaData.Stages = {
	{ -- Stage 1
		{ Model = "Walk", X = -26, Along = 6.6, Up = 0.88, Turn = -0.203, Scale = 1.14, Pitch = -0.075, Roll = 0.048 },
		{ Model = "Lights", X = -28, Along = 20.29, Up = 0.88, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = -28, Along = 35.29, Up = 0.88, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = -28, Along = 57.89, Up = 0.88, Turn = 0, Scale = 1.2 },
		{ Model = "GlassB", X = -28, Along = 79.03, Up = 1.99, Turn = -0.136, Scale = 1.03, Pitch = -0.072, Roll = 0.074 },
		{ Model = "GlassC", X = -28, Along = 91.89, Up = 2.67, Turn = 0.171, Scale = 1.12, Pitch = -0.062, Roll = 0.073 },
		{ Model = "GlassA", X = -28, Along = 105.86, Up = 2.74, Turn = 0.218, Scale = 1.01, Pitch = 0.092, Roll = 0.053 },
		{ Model = "Walk", X = -28, Along = 119.8, Up = 3.87, Turn = -0.114, Scale = 1.14, Pitch = 0.086, Roll = 0.081 },
		{ Model = "SlabA", X = 0, Along = 7.6, Up = 0.5, Turn = 0.063, Scale = 1.07, Pitch = 0.095, Roll = -0.102 },
		{ Model = "ColumnA", X = -4.4, Along = 18.76, Up = 1.38, Turn = 3.142, Scale = 1 },
		{ Model = "ColumnB", X = 4.4, Along = 26.36, Up = 2.75, Turn = 0, Scale = 1 },
		{ Model = "ColumnA", X = -4.4, Along = 34.46, Up = 3.94, Turn = 3.142, Scale = 1 },
		{ Model = "ColumnB", X = 4.4, Along = 42.76, Up = 4.76, Turn = 0, Scale = 1 },
		{ Model = "GlassC", X = 0, Along = 55.06, Up = 2.76, Turn = -0.134, Scale = 1.12, Pitch = 0.07, Roll = -0.01 },
		{ Model = "GlassA", X = 0, Along = 68.94, Up = 3.19, Turn = 0.206, Scale = 1.12, Pitch = -0.076, Roll = -0.098 },
		{ Model = "SlabA", X = 0, Along = 82.34, Up = 2.87, Turn = -0.144, Scale = 1.05, Pitch = -0.098, Roll = 0.018 },
		{ Model = "GlassB", X = 0, Along = 95.46, Up = 3.3, Turn = 0.021, Scale = 1.06, Pitch = 0.102, Roll = -0.047 },
		{ Model = "SlabC", X = 0, Along = 107.8, Up = 3.71, Turn = -0.019, Scale = 1.01, Pitch = 0.06, Roll = 0.028 },
		{ Model = "Walk", X = 0, Along = 120.73, Up = 3.56, Turn = 0.155, Scale = 1.13, Pitch = 0.104, Roll = 0.047 },
		{ Model = "GlassB", X = 13, Along = 4.6, Up = 0.52, Turn = 0.068, Scale = 1.01, Pitch = 0.096, Roll = 0.096 },
		{ Model = "SlabC", X = 22, Along = 12.6, Up = 1.55, Turn = -0.12, Scale = 1.02, Pitch = -0.086, Roll = -0.03 },
		{ Model = "GlassA", X = 28, Along = 23.67, Up = 2.12, Turn = -0.143, Scale = 1.01, Pitch = -0.053, Roll = -0.089 },
		{ Model = "Block", X = 28, Along = 30.91, Up = 8.42, Turn = 0, Scale = 1.2 },
		{ Model = "Slide", X = 28, Along = 50.99, Up = 10.75, Turn = 0, Scale = 1 },
		{ Model = "GlassC", X = 28, Along = 73.69, Up = 2.47, Turn = 0.212, Scale = 1.08, Pitch = -0.076, Roll = 0.098 },
		{ Model = "Walk", X = 28, Along = 87.62, Up = 2.26, Turn = -0.079, Scale = 1.1, Pitch = -0.087, Roll = 0.033 },
		{ Model = "GlassB", X = 28, Along = 100.6, Up = 3.16, Turn = -0.013, Scale = 1.05, Pitch = 0.057, Roll = -0.022 },
		{ Model = "Girder", X = 28, Along = 117.92, Up = 4.13, Turn = -0.16, Scale = 1.04, Pitch = 0.054 },
		{ Model = "Walk", X = -28, Along = 172, Up = 4.8, Turn = 0.188, Scale = 1.03, Pitch = -0.079, Roll = -0.043 },
		{ Model = "RunLong", X = -23.5, Along = 188.25, Up = 4.8, Turn = 0, Scale = 1 },
		{ Model = "Walk", X = -28, Along = 204.05, Up = 5.3, Turn = 0, Scale = 1.12 },
		{ Model = "SlabC", X = -28, Along = 217.59, Up = 5.72, Turn = 0.162, Scale = 1.08, Pitch = 0.063, Roll = -0.05 },
		{ Model = "BoardB", X = -27.58, Along = 230.22, Up = 5.63, Turn = -0.069, Scale = 1.06, Pitch = 0.098, Roll = 0.055 },
		{ Model = "GlassA", X = -28.79, Along = 243.02, Up = 7.45, Turn = -0.166, Scale = 1.03, Pitch = 0.102, Roll = -0.008 },
		{ Model = "SlabB", X = -26.83, Along = 255.74, Up = 7.67, Turn = 0.146, Scale = 1.04, Pitch = -0.095, Roll = 0.03 },
		{ Model = "GlassB", X = -20.67, Along = 267.2, Up = 6.84, Turn = 0.007, Scale = 1.13, Pitch = 0.1, Roll = -0.089 },
		{ Model = "GlassA", X = 0, Along = 172.1, Up = 4.8, Turn = -0.092, Scale = 1.13, Pitch = -0.062, Roll = -0.044 },
		{ Model = "RunScreen", X = -4.5, Along = 182.35, Up = 4.8, Turn = 3.142, Scale = 1 },
		{ Model = "RunGlass", X = 5.3, Along = 193.95, Up = 6.2, Turn = 0, Scale = 1 },
		{ Model = "RunScreen", X = -5.3, Along = 205.55, Up = 7.6, Turn = 3.142, Scale = 1 },
		{ Model = "Walk", X = 0, Along = 222.25, Up = 7.2, Turn = 0, Scale = 1.42 },
		{ Model = "SlabC", X = 0, Along = 237.06, Up = 7.22, Turn = 0.015, Scale = 1.14, Pitch = -0.099, Roll = 0.082 },
		{ Model = "SlabA", X = 0, Along = 249.98, Up = 7.61, Turn = 0.046, Scale = 1.03, Pitch = -0.094, Roll = 0.061 },
		{ Model = "Walk", X = 0, Along = 263.94, Up = 7.83, Turn = 0.205, Scale = 1.09, Pitch = -0.072, Roll = -0.011 },
		{ Model = "BoardB", X = 25.55, Along = 171.5, Up = 4.2, Turn = 0.19, Scale = 1.06, Pitch = -0.094, Roll = 0.063 },
		{ Model = "Train", X = 27.98, Along = 188.17, Up = 5.24, Turn = 0.131, Scale = 1.07, Pitch = 0.066 },
		{ Model = "Girder", X = 30.88, Along = 209.36, Up = 5.32, Turn = -0.082, Scale = 1.03, Pitch = -0.086 },
		{ Model = "GlassB", X = 27.18, Along = 225.97, Up = 4.79, Turn = -0.075, Scale = 1.01, Pitch = 0.087, Roll = -0.037 },
		{ Model = "SlabC", X = 24.01, Along = 238.59, Up = 4.74, Turn = -0.043, Scale = 1.03, Pitch = 0.103, Roll = 0.104 },
		{ Model = "Island", X = 19.26, Along = 251.09, Up = 4.99, Turn = -0.037, Scale = 1.05, Pitch = 0.091 },
		{ Model = "Board", X = 16.88, Along = 265.39, Up = 6.34, Turn = 0.117, Scale = 1.12, Pitch = 0.099, Roll = 0.087 },
		{ Model = "Wing", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Wing", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1 },
	},
	{ -- Stage 2
		{ Model = "SlabC", X = -26, Along = 5.6, Up = 0.71, Turn = 0.173, Scale = 1.02, Pitch = -0.119, Roll = -0.052 },
		{ Model = "RunScreen", X = -32.5, Along = 15.26, Up = 0.71, Turn = 3.142, Scale = 1 },
		{ Model = "RunGlass", X = -22.7, Along = 26.86, Up = 2.11, Turn = 0, Scale = 1 },
		{ Model = "RunScreen", X = -33.3, Along = 38.46, Up = 3.51, Turn = 3.142, Scale = 1 },
		{ Model = "Walk", X = -28, Along = 55.06, Up = 3.11, Turn = 0, Scale = 1.42 },
		{ Model = "Walk", X = -28, Along = 70.28, Up = 3.32, Turn = 0.206, Scale = 1.09, Pitch = 0.074, Roll = -0.048 },
		{ Model = "BoardB", X = -25.62, Along = 83.92, Up = 2.15, Turn = 0.14, Scale = 1.09, Pitch = 0.104, Roll = 0.028 },
		{ Model = "GlassC", X = -27.04, Along = 97.28, Up = 2.79, Turn = 0.064, Scale = 1.11, Pitch = 0.102, Roll = 0.051 },
		{ Model = "SlabB", X = -26.69, Along = 110.31, Up = 1.54, Turn = 0.115, Scale = 1.03, Pitch = -0.118, Roll = -0.093 },
		{ Model = "SlabA", X = -27.35, Along = 123.24, Up = 3.3, Turn = 0.106, Scale = 1.04, Pitch = 0.097, Roll = -0.078 },
		{ Model = "GlassB", X = 0, Along = 7.6, Up = 1, Turn = 0.038, Scale = 1.06, Pitch = -0.071, Roll = 0.057 },
		{ Model = "Block", X = 0, Along = 14.54, Up = 7.3, Turn = 0, Scale = 1.2 },
		{ Model = "Slide", X = 0, Along = 34.83, Up = 9.63, Turn = 0, Scale = 1 },
		{ Model = "Walk", X = 0, Along = 57.73, Up = 1.36, Turn = -0.059, Scale = 1.11, Pitch = -0.099, Roll = 0.084 },
		{ Model = "SlabB", X = 0, Along = 70.84, Up = 1.69, Turn = 0.018, Scale = 1.05, Pitch = -0.105, Roll = 0.059 },
		{ Model = "GlassA", X = 0, Along = 83.02, Up = 1.88, Turn = -0.065, Scale = 1.03, Pitch = -0.122, Roll = 0.096 },
		{ Model = "Walk", X = 0, Along = 97.14, Up = 1.93, Turn = -0.086, Scale = 1.09, Pitch = 0.113, Roll = 0.025 },
		{ Model = "Girder", X = 0, Along = 115.27, Up = 2.99, Turn = -0.063, Scale = 1.02, Pitch = 0.083 },
		{ Model = "Walk", X = 13, Along = 6, Up = 0.66, Turn = 0.083, Scale = 1.07, Pitch = -0.07, Roll = 0.048 },
		{ Model = "GlassB", X = 22, Along = 15.79, Up = 1.2, Turn = 0.184, Scale = 1.09, Pitch = 0.078, Roll = 0.051 },
		{ Model = "SlabC", X = 28, Along = 27.03, Up = 2.19, Turn = 0.171, Scale = 1.02, Pitch = -0.086, Roll = -0.019 },
		{ Model = "Lights", X = 28, Along = 40.09, Up = 2.19, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = 28, Along = 55.09, Up = 2.19, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = 28, Along = 77.79, Up = 2.19, Turn = 0, Scale = 1.2 },
		{ Model = "Girder", X = 28, Along = 103.83, Up = 3.26, Turn = -0.192, Scale = 1, Pitch = 0.082 },
		{ Model = "GlassB", X = 28.61, Along = 121.45, Up = 3.5, Turn = 0.129, Scale = 1.07, Pitch = -0.121, Roll = -0.058 },
		{ Model = "ColumnA", X = -23.6, Along = 170.3, Up = 4.7, Turn = 0, Scale = 1 },
		{ Model = "ColumnB", X = -32.4, Along = 179, Up = 5.94, Turn = 3.142, Scale = 1 },
		{ Model = "ColumnA", X = -23.6, Along = 187.4, Up = 6.9, Turn = 0, Scale = 1 },
		{ Model = "ColumnB", X = -32.4, Along = 195.9, Up = 7.42, Turn = 3.142, Scale = 1 },
		{ Model = "GlassA", X = -28, Along = 208, Up = 5.42, Turn = 0.142, Scale = 1.01, Pitch = -0.118, Roll = 0.074 },
		{ Model = "GlassC", X = -25.3, Along = 220.75, Up = 5.59, Turn = -0.002, Scale = 1.08, Pitch = -0.114, Roll = 0.06 },
		{ Model = "GlassB", X = -22.6, Along = 233.49, Up = 5.63, Turn = 0.05, Scale = 1, Pitch = 0.087, Roll = 0.072 },
		{ Model = "SlabA", X = -18.55, Along = 245.48, Up = 6.36, Turn = -0.13, Scale = 1.07, Pitch = -0.083, Roll = 0.04 },
		{ Model = "Girder", X = -16.52, Along = 263.04, Up = 6.46, Turn = -0.126, Scale = 1.03, Pitch = -0.098 },
		{ Model = "GlassA", X = 0, Along = 172.7, Up = 4.8, Turn = -0.122, Scale = 1.11, Pitch = -0.099 },
		{ Model = "RunLong", X = 4.5, Along = 189.44, Up = 4.8, Turn = 0, Scale = 1 },
		{ Model = "Walk", X = 0, Along = 205.47, Up = 5.3, Turn = 0, Scale = 1.12 },
		{ Model = "SlabA", X = 0, Along = 219.91, Up = 5.82, Turn = -0.085, Scale = 1.06, Pitch = -0.121, Roll = 0.102 },
		{ Model = "Girder", X = 0, Along = 237.25, Up = 5.46, Turn = 0.019, Scale = 1.02, Pitch = -0.099 },
		{ Model = "Walk", X = -0.06, Along = 255.4, Up = 5.7, Turn = -0.156, Scale = 1.07, Pitch = 0.099, Roll = 0.009 },
		{ Model = "SlabB", X = -0.03, Along = 267.78, Up = 5.82, Turn = 0.158, Scale = 0.99, Pitch = -0.098, Roll = 0.091 },
		{ Model = "Stairs", X = 28, Along = 177, Up = 4, Turn = 0, Scale = 1.05 },
		{ Model = "Block", X = 28, Along = 189.71, Up = 14.41, Turn = 0, Scale = 1.25 },
		{ Model = "Poles", X = 28, Along = 195.03, Up = 14.41, Turn = 0, Scale = 1 },
		{ Model = "Poles", X = 28, Along = 223.53, Up = 6.61, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = 28, Along = 235.03, Up = 5.91, Turn = 0, Scale = 1.15 },
		{ Model = "Board", X = 21.25, Along = 254.69, Up = 6.37, Turn = 0.039, Scale = 0.99, Pitch = 0.114, Roll = -0.03 },
		{ Model = "SlabA", X = 17.88, Along = 266.94, Up = 7.26, Turn = 0.138, Scale = 1.1, Pitch = -0.093, Roll = -0.102 },
		{ Model = "Wing", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Wing", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1 },
	},
	{ -- Stage 3
		{ Model = "SlabA", X = -26, Along = 6.7, Up = 0.68, Turn = 0.214, Scale = 1.06, Pitch = -0.137, Roll = 0.032 },
		{ Model = "ColumnA", X = -23.6, Along = 19.63, Up = 1.99, Turn = 0, Scale = 1 },
		{ Model = "ColumnB", X = -32.4, Along = 28.73, Up = 3.25, Turn = 3.142, Scale = 1 },
		{ Model = "ColumnA", X = -23.6, Along = 37.93, Up = 4.26, Turn = 0, Scale = 1 },
		{ Model = "ColumnB", X = -32.4, Along = 46.63, Up = 5.38, Turn = 3.142, Scale = 1 },
		{ Model = "Walk", X = -28, Along = 58.93, Up = 3.38, Turn = -0.052, Scale = 1.01, Pitch = -0.118, Roll = 0.112 },
		{ Model = "SlabA", X = -28, Along = 73.12, Up = 3.88, Turn = 0, Scale = 1.12 },
		{ Model = "Block", X = -28, Along = 80.65, Up = 10.18, Turn = 0, Scale = 1.2 },
		{ Model = "Bus", X = -28, Along = 101.83, Up = 6.18, Turn = 0, Scale = 1 },
		{ Model = "SlabC", X = -28, Along = 122.33, Up = 5.14, Turn = -0.013, Scale = 1.02, Pitch = 0.129, Roll = -0.081 },
		{ Model = "Walk", X = 0, Along = 8.7, Up = 0.14, Turn = -0.148, Scale = 1.05, Pitch = -0.139, Roll = 0.086 },
		{ Model = "Lights", X = 0, Along = 22.12, Up = 0.14, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = 0, Along = 37.12, Up = 0.14, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = 0, Along = 59.82, Up = 0.14, Turn = 0, Scale = 1.2 },
		{ Model = "SlabA", X = 0, Along = 81.76, Up = 0.23, Turn = -0.044, Scale = 0.98, Pitch = 0.09, Roll = 0.076 },
		{ Model = "Board", X = 0.03, Along = 95.25, Up = 1.37, Turn = 0.098, Scale = 1.02, Pitch = 0.121, Roll = 0.1 },
		{ Model = "SlabB", X = -1.4, Along = 108.51, Up = 2.74, Turn = -0.181, Scale = 1.06, Pitch = 0.106, Roll = -0.094 },
		{ Model = "Walk", X = 0.2, Along = 121.81, Up = 3.03, Turn = -0.063, Scale = 0.98, Pitch = 0.097, Roll = 0.017 },
		{ Model = "SlabA", X = 13, Along = 6.8, Up = 1.22, Turn = -0.215, Scale = 1.05, Pitch = 0.134, Roll = -0.066 },
		{ Model = "GlassA", X = 22, Along = 16.9, Up = 1.8, Turn = 0.047, Scale = 1.09, Pitch = -0.114, Roll = -0.12 },
		{ Model = "GlassB", X = 28, Along = 28.6, Up = 2.27, Turn = -0.122, Scale = 1.01, Pitch = -0.099, Roll = -0.115 },
		{ Model = "RunScreen", X = 32.5, Along = 38.03, Up = 2.27, Turn = 0, Scale = 1 },
		{ Model = "RunGlass", X = 22.7, Along = 49.63, Up = 3.67, Turn = 3.142, Scale = 1 },
		{ Model = "RunScreen", X = 33.3, Along = 61.23, Up = 5.07, Turn = 0, Scale = 1 },
		{ Model = "Walk", X = 28, Along = 77.93, Up = 4.67, Turn = 0, Scale = 1.42 },
		{ Model = "Walk", X = 28, Along = 93.44, Up = 4.6, Turn = 0.093, Scale = 1.09, Pitch = 0.104, Roll = -0.009 },
		{ Model = "GlassA", X = 28, Along = 107.88, Up = 3.99, Turn = 0.145, Scale = 1.05, Pitch = -0.13, Roll = 0.087 },
		{ Model = "SlabB", X = 28, Along = 120.77, Up = 4.39, Turn = -0.186, Scale = 0.99, Pitch = 0.118, Roll = -0.113 },
		{ Model = "GlassA", X = -28, Along = 172.2, Up = 4.8, Turn = 0.006, Scale = 0.99, Pitch = -0.13, Roll = 0.112 },
		{ Model = "RunLong", X = -23.5, Along = 188.83, Up = 4.8, Turn = 0, Scale = 1 },
		{ Model = "Walk", X = -28, Along = 205.17, Up = 5.3, Turn = 0, Scale = 1.12 },
		{ Model = "Girder", X = -25.3, Along = 222.51, Up = 5.16, Turn = -0.153, Scale = 0.97, Pitch = -0.117 },
		{ Model = "SlabA", X = -21.89, Along = 239.66, Up = 5.3, Turn = -0.139, Scale = 1.1, Pitch = 0.123, Roll = 0.076 },
		{ Model = "GlassC", X = -18.2, Along = 253.02, Up = 5.66, Turn = -0.041, Scale = 1.04, Pitch = -0.1, Roll = -0.061 },
		{ Model = "GlassB", X = -16.35, Along = 266.35, Up = 6.86, Turn = -0.214, Scale = 1.05, Pitch = 0.078, Roll = -0.047 },
		{ Model = "ColumnA", X = -4.4, Along = 170.7, Up = 4.97, Turn = 3.142, Scale = 1 },
		{ Model = "ColumnB", X = 4.4, Along = 179.2, Up = 5.96, Turn = 0, Scale = 1 },
		{ Model = "ColumnA", X = -4.4, Along = 188.3, Up = 6.6, Turn = 3.142, Scale = 1 },
		{ Model = "ColumnB", X = 4.4, Along = 196.8, Up = 7.43, Turn = 0, Scale = 1 },
		{ Model = "GlassA", X = 0, Along = 209.4, Up = 5.43, Turn = 0.172, Scale = 1.03, Pitch = -0.079, Roll = 0.079 },
		{ Model = "GlassC", X = 0, Along = 223.81, Up = 5.43, Turn = -0.136, Scale = 1.07, Pitch = 0.092, Roll = -0.095 },
		{ Model = "Island", X = 0, Along = 237.53, Up = 5.4, Turn = -0.176, Scale = 1.1, Pitch = -0.122 },
		{ Model = "SlabA", X = 0, Along = 252.09, Up = 5.55, Turn = 0.15, Scale = 1.08, Pitch = 0.119, Roll = 0.103 },
		{ Model = "SlabC", X = 0, Along = 265.3, Up = 5.77, Turn = -0.11, Scale = 1.08, Pitch = 0.075, Roll = 0.011 },
		{ Model = "GlassA", X = 28, Along = 172.5, Up = 4.8, Turn = 0.177, Scale = 1.03, Pitch = -0.088, Roll = 0.068 },
		{ Model = "Block", X = 28, Along = 179.82, Up = 11.1, Turn = 0, Scale = 1.2 },
		{ Model = "Slide", X = 28, Along = 200.3, Up = 13.43, Turn = 0, Scale = 1 },
		{ Model = "Walk", X = 28, Along = 223.6, Up = 5.15, Turn = 0.202, Scale = 1.1, Pitch = -0.093, Roll = -0.071 },
		{ Model = "SlabA", X = 24.62, Along = 236.98, Up = 5.04, Turn = 0.006, Scale = 1.1, Pitch = -0.098, Roll = -0.106 },
		{ Model = "Island", X = 19.56, Along = 251.06, Up = 5.33, Turn = 0.117, Scale = 1.04, Pitch = 0.139 },
		{ Model = "SlabB", X = 17.03, Along = 265.39, Up = 6.37, Turn = -0.199, Scale = 1.1, Pitch = 0.121, Roll = 0.064 },
		{ Model = "Wing", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Wing", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1 },
	},
	{ -- Stage 4
		{ Model = "GlassB", X = -26, Along = 6.3, Up = 0.9, Turn = -0.17, Scale = 1.01, Pitch = 0.148, Roll = 0.029 },
		{ Model = "Stairs", X = -28, Along = 25.12, Up = 0.9, Turn = 0, Scale = 1.05 },
		{ Model = "SlabA", X = -28, Along = 45.23, Up = 3.81, Turn = -0.206, Scale = 1, Pitch = -0.126, Roll = 0.016 },
		{ Model = "BoardB", X = -28, Along = 58.47, Up = 3.95, Turn = 0.119, Scale = 0.97, Pitch = 0.1, Roll = -0.135 },
		{ Model = "Train", X = -26.11, Along = 76.1, Up = 5.93, Turn = 0.046, Scale = 1.09, Pitch = 0.131 },
		{ Model = "GlassC", X = -29.77, Along = 93.78, Up = 7.08, Turn = -0.011, Scale = 1.07, Pitch = 0.095, Roll = 0.132 },
		{ Model = "GlassA", X = -30.41, Along = 107.99, Up = 7.83, Turn = 0.03, Scale = 1.1, Pitch = -0.08, Roll = 0.132 },
		{ Model = "Board", X = -29.2, Along = 122.43, Up = 5.37, Turn = 0.143, Scale = 1.01, Pitch = -0.112, Roll = -0.048 },
		{ Model = "GlassA", X = 0, Along = 8.9, Up = 0.35, Turn = -0.103, Scale = 1.08, Pitch = 0.124, Roll = 0.008 },
		{ Model = "RunGlass", X = -4.5, Along = 18.99, Up = 0.35, Turn = 3.142, Scale = 1 },
		{ Model = "RunScreen", X = 5.3, Along = 30.59, Up = 1.75, Turn = 0, Scale = 1 },
		{ Model = "RunGlass", X = -5.3, Along = 42.19, Up = 3.15, Turn = 3.142, Scale = 1 },
		{ Model = "Walk", X = 0, Along = 58.89, Up = 2.75, Turn = 0, Scale = 1.42 },
		{ Model = "GlassB", X = 0, Along = 74.3, Up = 2.68, Turn = 0.169, Scale = 0.99, Pitch = 0.093, Roll = 0.035 },
		{ Model = "SlabB", X = 0, Along = 87.35, Up = 3.39, Turn = 0.017, Scale = 1.05, Pitch = 0.142, Roll = -0.125 },
		{ Model = "GlassA", X = 0, Along = 100.34, Up = 3.88, Turn = -0.051, Scale = 1.05, Pitch = -0.09, Roll = -0.076 },
		{ Model = "Train", X = 0, Along = 118.41, Up = 4.85, Turn = 0.176, Scale = 1.04, Pitch = 0.119 },
		{ Model = "SlabC", X = 13, Along = 6.1, Up = 1.03, Turn = 0.143, Scale = 1.05, Pitch = 0.151, Roll = -0.076 },
		{ Model = "GlassA", X = 22, Along = 16.46, Up = 1.43, Turn = 0.047, Scale = 1.03, Pitch = 0.112, Roll = -0.147 },
		{ Model = "SlabA", X = 28, Along = 28.48, Up = 2, Turn = -0.031, Scale = 0.99, Pitch = -0.096, Roll = 0.103 },
		{ Model = "Stairs", X = 28, Along = 47.8, Up = 2, Turn = 0, Scale = 1.05 },
		{ Model = "Block", X = 28, Along = 60.5, Up = 12.41, Turn = 0, Scale = 1.25 },
		{ Model = "Poles", X = 28, Along = 65.83, Up = 12.41, Turn = 0, Scale = 1 },
		{ Model = "Poles", X = 28, Along = 100.56, Up = 4.61, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = 28, Along = 112.03, Up = 3.91, Turn = 0, Scale = 1.15 },
		{ Model = "Lights", X = -28, Along = 171.8, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = -28, Along = 186.8, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = -28, Along = 209.5, Up = 4, Turn = 0, Scale = 1.2 },
		{ Model = "Island", X = -24.62, Along = 231.74, Up = 4.44, Turn = 0.007, Scale = 1.04, Pitch = -0.102 },
		{ Model = "Girder", X = -19.56, Along = 249.09, Up = 6.48, Turn = 0.202, Scale = 1.02, Pitch = 0.147 },
		{ Model = "GlassA", X = -17.68, Along = 267.31, Up = 6.96, Turn = -0.018, Scale = 0.97, Pitch = 0.147, Roll = -0.038 },
		{ Model = "ColumnA", X = 4.4, Along = 170.9, Up = 4.82, Turn = 0, Scale = 1 },
		{ Model = "ColumnB", X = -4.4, Along = 179.9, Up = 5.7, Turn = 3.142, Scale = 1 },
		{ Model = "ColumnA", X = 4.4, Along = 188.9, Up = 6.96, Turn = 0, Scale = 1 },
		{ Model = "ColumnB", X = -4.4, Along = 198.2, Up = 7.81, Turn = 3.142, Scale = 1 },
		{ Model = "GlassA", X = 0, Along = 211.2, Up = 5.81, Turn = 0.017, Scale = 1.08, Pitch = -0.144, Roll = -0.119 },
		{ Model = "SlabB", X = 0, Along = 224.47, Up = 6.53, Turn = 0.046, Scale = 0.96, Pitch = 0.121, Roll = -0.004 },
		{ Model = "BoardB", X = 0, Along = 237.81, Up = 6.66, Turn = 0.023, Scale = 1.03, Pitch = 0.08, Roll = -0.062 },
		{ Model = "SlabA", X = 0, Along = 251.32, Up = 6.31, Turn = -0.212, Scale = 1, Pitch = 0.15 },
		{ Model = "Board", X = 0, Along = 264.86, Up = 6.1, Turn = 0.206, Scale = 1.01, Pitch = -0.108, Roll = -0.015 },
		{ Model = "GlassA", X = 28, Along = 172.5, Up = 4.8, Turn = -0.162, Scale = 1.02, Pitch = 0.086, Roll = -0.094 },
		{ Model = "RunScreen", X = 32.5, Along = 182.37, Up = 4.8, Turn = 0, Scale = 1 },
		{ Model = "RunGlass", X = 22.7, Along = 193.97, Up = 6.2, Turn = 3.142, Scale = 1 },
		{ Model = "RunScreen", X = 33.3, Along = 205.57, Up = 7.6, Turn = 0, Scale = 1 },
		{ Model = "Walk", X = 28, Along = 222.27, Up = 7.2, Turn = 0, Scale = 1.42 },
		{ Model = "GlassB", X = 24.62, Along = 237.39, Up = 6.97, Turn = 0.01, Scale = 1, Pitch = 0.137, Roll = -0.146 },
		{ Model = "SlabA", X = 19.56, Along = 249.47, Up = 7.34, Turn = 0.181, Scale = 1.03, Pitch = 0.131, Roll = 0.004 },
		{ Model = "Walk", X = 17.03, Along = 263.23, Up = 6.95, Turn = -0.139, Scale = 1.06, Pitch = -0.119, Roll = -0.086 },
		{ Model = "Wing", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Wing", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1 },
	},
	{ -- Stage 5
		{ Model = "Walk", X = -26, Along = 7.3, Up = 1.22, Turn = -0.145, Scale = 0.97, Pitch = -0.144, Roll = 0.162 },
		{ Model = "Block", X = -28, Along = 14.17, Up = 7.52, Turn = 0, Scale = 1.2 },
		{ Model = "Slide", X = -28, Along = 35.45, Up = 9.85, Turn = 0, Scale = 1 },
		{ Model = "GlassC", X = -28, Along = 58.55, Up = 1.58, Turn = 0.106, Scale = 0.96, Pitch = -0.142, Roll = 0.05 },
		{ Model = "Train", X = -27.97, Along = 76.12, Up = 4.3, Turn = -0.22, Scale = 1.04, Pitch = 0.157 },
		{ Model = "SlabB", X = -30.79, Along = 92.83, Up = 5.48, Turn = 0.051, Scale = 1, Pitch = -0.146, Roll = -0.113 },
		{ Model = "GlassA", X = -30.79, Along = 106.69, Up = 6.36, Turn = 0.185, Scale = 0.95, Pitch = 0.171, Roll = -0.025 },
		{ Model = "GlassB", X = -29.4, Along = 120.03, Up = 4.75, Turn = 0.147, Scale = 0.98, Pitch = 0.164, Roll = -0.167 },
		{ Model = "GlassB", X = 0, Along = 8.3, Up = 0.13, Turn = 0.108, Scale = 0.98, Pitch = -0.133, Roll = -0.154 },
		{ Model = "ColumnA", X = 4.4, Along = 20.13, Up = 0.92, Turn = 0, Scale = 1 },
		{ Model = "ColumnB", X = -4.4, Along = 29.73, Up = 1.92, Turn = 3.142, Scale = 1 },
		{ Model = "ColumnA", X = 4.4, Along = 39.33, Up = 2.78, Turn = 0, Scale = 1 },
		{ Model = "ColumnB", X = -4.4, Along = 48.43, Up = 3.79, Turn = 3.142, Scale = 1 },
		{ Model = "Walk", X = 0, Along = 61.73, Up = 1.79, Turn = -0.162, Scale = 1.06, Pitch = 0.116, Roll = 0.07 },
		{ Model = "SlabB", X = 0, Along = 75.78, Up = 2.41, Turn = -0.174, Scale = 0.98, Pitch = -0.087, Roll = -0.159 },
		{ Model = "Train", X = 2.52, Along = 92.76, Up = 4.2, Turn = -0.016, Scale = 1.04, Pitch = 0.13 },
		{ Model = "Board", X = 2.07, Along = 110.33, Up = 3.96, Turn = -0.084, Scale = 0.99, Pitch = -0.095, Roll = -0.036 },
		{ Model = "SlabB", X = -1.56, Along = 123.56, Up = 4.75, Turn = 0.061, Scale = 1.06, Pitch = 0.109, Roll = 0.121 },
		{ Model = "SlabC", X = 13, Along = 6.2, Up = 0.11, Turn = -0.219, Scale = 0.97, Pitch = 0.132, Roll = 0.11 },
		{ Model = "SlabA", X = 22, Along = 15.41, Up = 0.58, Turn = 0.207, Scale = 0.97, Pitch = -0.173 },
		{ Model = "GlassA", X = 28, Along = 27.86, Up = 1.38, Turn = -0.037, Scale = 1.04, Pitch = -0.089, Roll = 0.096 },
		{ Model = "RunLong", X = 23.5, Along = 45.21, Up = 1.38, Turn = 3.142, Scale = 1 },
		{ Model = "Walk", X = 28, Along = 62.1, Up = 1.88, Turn = 0, Scale = 1.12 },
		{ Model = "Train", X = 28, Along = 80.34, Up = 1.22, Turn = 0.124, Scale = 1.03, Pitch = -0.126 },
		{ Model = "Stairs", X = 28, Along = 103.47, Up = 0.52, Turn = 0, Scale = 1.05 },
		{ Model = "GlassB", X = 28, Along = 123.38, Up = 3.43, Turn = -0.06, Scale = 0.98, Pitch = -0.092, Roll = -0.066 },
		{ Model = "GlassA", X = -28, Along = 172.8, Up = 4.8, Turn = -0.053, Scale = 1.03, Pitch = -0.137, Roll = -0.073 },
		{ Model = "RunScreen", X = -32.5, Along = 182.72, Up = 4.8, Turn = 3.142, Scale = 1 },
		{ Model = "RunGlass", X = -22.7, Along = 194.32, Up = 6.2, Turn = 0, Scale = 1 },
		{ Model = "RunScreen", X = -33.3, Along = 205.92, Up = 7.6, Turn = 3.142, Scale = 1 },
		{ Model = "Walk", X = -28, Along = 222.62, Up = 7.2, Turn = 0, Scale = 1.42 },
		{ Model = "SlabC", X = -24.62, Along = 237.04, Up = 7.24, Turn = -0.024, Scale = 0.95, Pitch = -0.134, Roll = 0.149 },
		{ Model = "Island", X = -19.56, Along = 251.2, Up = 7.65, Turn = -0.151, Scale = 1.08, Pitch = -0.137 },
		{ Model = "GlassA", X = -17.03, Along = 266.29, Up = 7.73, Turn = -0.202, Scale = 1.08, Pitch = -0.105, Roll = -0.164 },
		{ Model = "GlassA", X = 0, Along = 172.9, Up = 4.8, Turn = -0.106, Scale = 1.05, Pitch = -0.17, Roll = 0.159 },
		{ Model = "Lights", X = 0, Along = 186.29, Up = 4.8, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = 0, Along = 201.29, Up = 4.8, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = 0, Along = 223.99, Up = 4.8, Turn = 0, Scale = 1.2 },
		{ Model = "Girder", X = 0, Along = 250.03, Up = 5.19, Turn = -0.179, Scale = 0.97, Pitch = -0.131 },
		{ Model = "SlabB", X = 0.55, Along = 267.48, Up = 5.96, Turn = -0.21, Scale = 0.97, Pitch = 0.132, Roll = 0.021 },
		{ Model = "ColumnA", X = 23.6, Along = 171.4, Up = 5.13, Turn = 3.142, Scale = 1 },
		{ Model = "ColumnB", X = 32.4, Along = 181.2, Up = 6.36, Turn = 0, Scale = 1 },
		{ Model = "ColumnA", X = 23.6, Along = 190.4, Up = 7.21, Turn = 3.142, Scale = 1 },
		{ Model = "ColumnB", X = 32.4, Along = 199.9, Up = 8.16, Turn = 0, Scale = 1 },
		{ Model = "Walk", X = 28, Along = 212.8, Up = 6.16, Turn = 0.102, Scale = 1.02, Pitch = -0.114, Roll = 0.072 },
		{ Model = "GlassB", X = 25.3, Along = 226.61, Up = 6.46, Turn = 0.055, Scale = 1.02, Pitch = -0.139, Roll = 0.013 },
		{ Model = "SlabB", X = 22.6, Along = 239.94, Up = 6.32, Turn = -0.081, Scale = 0.97, Pitch = 0.123, Roll = 0.133 },
		{ Model = "GlassC", X = 18.55, Along = 253.51, Up = 6.79, Turn = -0.013, Scale = 1.04, Pitch = -0.131, Roll = 0.159 },
		{ Model = "GlassA", X = 16.52, Along = 267.12, Up = 6.53, Turn = 0.001, Scale = 1, Pitch = -0.149, Roll = 0.029 },
		{ Model = "Wing", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Wing", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1 },
	},
	{ -- Stage 6
		{ Model = "Walk", X = -26, Along = 7, Up = 0.77, Turn = -0.12, Scale = 1.01, Pitch = 0.099, Roll = -0.089 },
		{ Model = "RunGlass", X = -32.5, Along = 16.87, Up = 0.77, Turn = 3.142, Scale = 1 },
		{ Model = "RunScreen", X = -22.7, Along = 28.47, Up = 2.17, Turn = 0, Scale = 1 },
		{ Model = "RunGlass", X = -33.3, Along = 40.07, Up = 3.57, Turn = 3.142, Scale = 1 },
		{ Model = "RunScreen", X = -22.7, Along = 51.67, Up = 4.97, Turn = 0, Scale = 1 },
		{ Model = "Walk", X = -28, Along = 68.27, Up = 4.37, Turn = 0, Scale = 1.42 },
		{ Model = "GlassB", X = -28, Along = 83.49, Up = 5.83, Turn = 0.154, Scale = 0.94, Pitch = -0.106, Roll = 0.081 },
		{ Model = "BoardB", X = -25.14, Along = 96.29, Up = 4.49, Turn = -0.118, Scale = 0.95, Pitch = -0.158, Roll = -0.042 },
		{ Model = "SlabB", X = -29.09, Along = 109.37, Up = 3.1, Turn = 0.086, Scale = 1.05, Pitch = 0.186, Roll = -0.156 },
		{ Model = "Walk", X = -29.13, Along = 123.36, Up = 3.91, Turn = 0.107, Scale = 1.01, Pitch = -0.153, Roll = -0.162 },
		{ Model = "SlabA", X = 0, Along = 9, Up = 0.87, Turn = 0.048, Scale = 0.98, Pitch = -0.15, Roll = 0.157 },
		{ Model = "RunLong", X = -4.5, Along = 26.38, Up = 0.87, Turn = 3.142, Scale = 1 },
		{ Model = "Walk", X = 0, Along = 43.59, Up = 1.37, Turn = 0, Scale = 1.12 },
		{ Model = "Island", X = 0, Along = 59.33, Up = 1.36, Turn = 0.047, Scale = 1.07, Pitch = -0.124 },
		{ Model = "SlabC", X = 0, Along = 73.79, Up = 2.4, Turn = 0.079, Scale = 0.99, Pitch = -0.142, Roll = -0.111 },
		{ Model = "GlassA", X = 0, Along = 87.97, Up = 3.14, Turn = -0.035, Scale = 0.98, Pitch = -0.135, Roll = 0.023 },
		{ Model = "Train", X = 0, Along = 105.42, Up = 4.56, Turn = -0.05, Scale = 1.01, Pitch = 0.149 },
		{ Model = "SlabA", X = 0.13, Along = 122.9, Up = 4.19, Turn = 0.002, Scale = 1, Pitch = -0.137, Roll = 0.043 },
		{ Model = "GlassA", X = 13, Along = 7.7, Up = 1.14, Turn = 0.196, Scale = 1.04, Pitch = 0.096, Roll = -0.092 },
		{ Model = "Walk", X = 22, Along = 18.96, Up = 2.02, Turn = 0.162, Scale = 1.05, Pitch = -0.132, Roll = 0.104 },
		{ Model = "SlabA", X = 28, Along = 31.67, Up = 2.31, Turn = 0.111, Scale = 0.99, Pitch = -0.128, Roll = 0.169 },
		{ Model = "Lights", X = 28, Along = 44.78, Up = 2.31, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = 28, Along = 59.78, Up = 2.31, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = 28, Along = 82.48, Up = 2.31, Turn = 0, Scale = 1.2 },
		{ Model = "SlabC", X = 28, Along = 105.83, Up = 2.66, Turn = 0.157, Scale = 1.07, Pitch = 0.183, Roll = -0.175 },
		{ Model = "Walk", X = 28, Along = 119.93, Up = 2.99, Turn = -0.21, Scale = 1.04, Pitch = -0.13, Roll = 0.129 },
		{ Model = "ColumnA", X = -32.4, Along = 171.1, Up = 5.3, Turn = 3.142, Scale = 1 },
		{ Model = "ColumnB", X = -23.6, Along = 181, Up = 6.7, Turn = 0, Scale = 1 },
		{ Model = "ColumnA", X = -32.4, Along = 191, Up = 8, Turn = 3.142, Scale = 1 },
		{ Model = "ColumnB", X = -23.6, Along = 200.8, Up = 9.01, Turn = 0, Scale = 1 },
		{ Model = "ColumnA", X = -32.4, Along = 210.2, Up = 9.51, Turn = 3.142, Scale = 1 },
		{ Model = "GlassC", X = -28, Along = 223.2, Up = 7.51, Turn = 0.194, Scale = 0.93, Pitch = -0.191, Roll = 0.109 },
		{ Model = "SlabB", X = -24.62, Along = 236.5, Up = 7.23, Turn = 0.153, Scale = 1.05, Pitch = -0.113, Roll = -0.125 },
		{ Model = "SlabC", X = -19.56, Along = 249.28, Up = 6.89, Turn = 0.013, Scale = 0.97, Pitch = 0.173, Roll = -0.077 },
		{ Model = "Walk", X = -17.03, Along = 263.89, Up = 6.46, Turn = -0.042, Scale = 1.07, Pitch = -0.106, Roll = 0.124 },
		{ Model = "GlassA", X = 0, Along = 173.4, Up = 4.8, Turn = -0.001, Scale = 1.05, Pitch = 0.188, Roll = -0.19 },
		{ Model = "RunScreen", X = 4.5, Along = 183.37, Up = 4.8, Turn = 0, Scale = 1 },
		{ Model = "RunGlass", X = -5.3, Along = 194.97, Up = 6.2, Turn = 3.142, Scale = 1 },
		{ Model = "RunScreen", X = 5.3, Along = 206.57, Up = 7.6, Turn = 0, Scale = 1 },
		{ Model = "RunGlass", X = -5.3, Along = 218.17, Up = 9, Turn = 3.142, Scale = 1 },
		{ Model = "Walk", X = 0, Along = 234.87, Up = 8.4, Turn = 0, Scale = 1.42 },
		{ Model = "SlabA", X = 0, Along = 250.19, Up = 8.29, Turn = -0.211, Scale = 0.98, Pitch = -0.131, Roll = -0.182 },
		{ Model = "SlabC", X = 0, Along = 263.79, Up = 8.25, Turn = 0.153, Scale = 0.96, Pitch = -0.15, Roll = -0.189 },
		{ Model = "GlassA", X = 28, Along = 172.9, Up = 4.8, Turn = -0.117, Scale = 1.03, Pitch = 0.16, Roll = 0.14 },
		{ Model = "RunLong", X = 23.5, Along = 190.52, Up = 4.8, Turn = 3.142, Scale = 1 },
		{ Model = "Walk", X = 28, Along = 207.73, Up = 5.3, Turn = 0, Scale = 1.12 },
		{ Model = "GlassB", X = 25.3, Along = 222.47, Up = 5.22, Turn = -0.135, Scale = 1.06, Pitch = -0.131, Roll = 0.144 },
		{ Model = "SlabB", X = 22.6, Along = 235.83, Up = 5.08, Turn = -0.09, Scale = 1.04, Pitch = 0.113 },
		{ Model = "GlassC", X = 18.55, Along = 249.28, Up = 5.49, Turn = -0.113, Scale = 0.98, Pitch = -0.142, Roll = 0.18 },
		{ Model = "SlabC", X = 16.52, Along = 263.53, Up = 6.1, Turn = 0.114, Scale = 0.97, Pitch = 0.171, Roll = 0.057 },
		{ Model = "Wing", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Wing", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1 },
	},
	{ -- Stage 7
		{ Model = "GlassB", X = -26, Along = 7.3, Up = 0.92, Turn = 0.153, Scale = 0.97, Pitch = -0.173, Roll = -0.044 },
		{ Model = "Stairs", X = -28, Along = 26.2, Up = 0.92, Turn = 0, Scale = 1.05 },
		{ Model = "Block", X = -28, Along = 38.91, Up = 11.32, Turn = 0, Scale = 1.25 },
		{ Model = "Poles", X = -28, Along = 44.23, Up = 11.32, Turn = 0, Scale = 1 },
		{ Model = "Poles", X = -28, Along = 78.7, Up = 3.52, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = -28, Along = 90.23, Up = 2.83, Turn = 0, Scale = 1.15 },
		{ Model = "Train", X = -28, Along = 116.28, Up = 3.93, Turn = -0.02, Scale = 1, Pitch = 0.136 },
		{ Model = "SlabA", X = 0, Along = 9.4, Up = 0.5, Turn = 0.116, Scale = 1.03, Pitch = -0.177, Roll = -0.175 },
		{ Model = "RunGlass", X = -4.5, Along = 19.26, Up = 0.5, Turn = 3.142, Scale = 1 },
		{ Model = "RunScreen", X = 5.3, Along = 30.86, Up = 1.9, Turn = 0, Scale = 1 },
		{ Model = "RunGlass", X = -5.3, Along = 42.46, Up = 3.3, Turn = 3.142, Scale = 1 },
		{ Model = "RunScreen", X = 5.3, Along = 54.06, Up = 4.7, Turn = 0, Scale = 1 },
		{ Model = "Walk", X = 0, Along = 70.76, Up = 4.1, Turn = 0, Scale = 1.42 },
		{ Model = "Girder", X = -2.73, Along = 90.97, Up = 2.94, Turn = 0.066, Scale = 0.97, Pitch = -0.169 },
		{ Model = "GlassC", X = -1.2, Along = 109.33, Up = 1.44, Turn = -0.213, Scale = 0.96, Pitch = -0.122, Roll = -0.154 },
		{ Model = "GlassB", X = -2.76, Along = 123.31, Up = 2.62, Turn = 0.042, Scale = 1.05, Pitch = 0.172, Roll = 0.147 },
		{ Model = "GlassB", X = 13, Along = 7.2, Up = 0.54, Turn = 0.079, Scale = 1.02, Pitch = 0.199, Roll = -0.052 },
		{ Model = "SlabA", X = 22, Along = 17.14, Up = 1.17, Turn = 0.067, Scale = 0.93, Pitch = -0.161, Roll = -0.092 },
		{ Model = "GlassA", X = 28, Along = 29.47, Up = 2.09, Turn = -0.065, Scale = 0.93, Pitch = -0.19, Roll = 0.196 },
		{ Model = "ColumnA", X = 32.4, Along = 42.65, Up = 3.04, Turn = 0, Scale = 1 },
		{ Model = "ColumnB", X = 23.6, Along = 52.65, Up = 3.64, Turn = 3.142, Scale = 1 },
		{ Model = "ColumnA", X = 32.4, Along = 62.65, Up = 4.25, Turn = 0, Scale = 1 },
		{ Model = "ColumnB", X = 23.6, Along = 72.95, Up = 5.11, Turn = 3.142, Scale = 1 },
		{ Model = "ColumnA", X = 32.4, Along = 83.45, Up = 6.43, Turn = 0, Scale = 1 },
		{ Model = "Walk", X = 28, Along = 97.25, Up = 4.43, Turn = 0.135, Scale = 1.03, Pitch = -0.151, Roll = -0.034 },
		{ Model = "Girder", X = 28, Along = 117.22, Up = 3, Turn = 0.214, Scale = 1.04, Pitch = -0.143 },
		{ Model = "GlassA", X = -28, Along = 173.2, Up = 4.8, Turn = -0.029, Scale = 1.02, Pitch = 0.196, Roll = 0.025 },
		{ Model = "RunLong", X = -23.5, Along = 191.05, Up = 4.8, Turn = 0, Scale = 1 },
		{ Model = "Walk", X = -28, Along = 208.48, Up = 5.3, Turn = 0, Scale = 1.12 },
		{ Model = "Girder", X = -25.3, Along = 228.02, Up = 4.7, Turn = -0.057, Scale = 0.99, Pitch = -0.185 },
		{ Model = "Train", X = -19.72, Along = 249.09, Up = 4.35, Turn = 0.077, Scale = 1.05, Pitch = -0.131 },
		{ Model = "SlabA", X = -17.33, Along = 267.48, Up = 4.89, Turn = 0.067, Scale = 1, Pitch = -0.129, Roll = 0.101 },
		{ Model = "GlassA", X = 0, Along = 173.8, Up = 4.8, Turn = 0.182, Scale = 1.05, Pitch = -0.128, Roll = 0.086 },
		{ Model = "Lights", X = 0, Along = 187.19, Up = 4.8, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = 0, Along = 202.19, Up = 4.8, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = 0, Along = 217.19, Up = 4.8, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = 0, Along = 239.89, Up = 4.8, Turn = 0, Scale = 1.2 },
		{ Model = "SlabC", X = 0, Along = 263.23, Up = 6.16, Turn = 0.083, Scale = 1.05, Pitch = -0.138, Roll = 0.065 },
		{ Model = "GlassA", X = 28, Along = 173.3, Up = 4.8, Turn = -0.186, Scale = 0.95, Pitch = -0.173, Roll = 0.176 },
		{ Model = "Block", X = 28, Along = 180.36, Up = 11.1, Turn = 0, Scale = 1.2 },
		{ Model = "Slide", X = 28, Along = 202.04, Up = 13.43, Turn = 0, Scale = 1 },
		{ Model = "GlassC", X = 28, Along = 225.84, Up = 5.15, Turn = 0.161, Scale = 1.03, Pitch = 0.176, Roll = 0.176 },
		{ Model = "GlassB", X = 24.62, Along = 239.54, Up = 5.25, Turn = 0.188, Scale = 1, Pitch = -0.191, Roll = 0.053 },
		{ Model = "GlassA", X = 19.56, Along = 253.23, Up = 6.05, Turn = 0.168, Scale = 0.95, Pitch = -0.116, Roll = 0.149 },
		{ Model = "Board", X = 17.03, Along = 267.29, Up = 6.22, Turn = 0.149, Scale = 0.99, Pitch = -0.145, Roll = -0.078 },
		{ Model = "Wing", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Wing", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1 },
	},
	{ -- Stage 8
		{ Model = "Walk", X = -26, Along = 7.7, Up = 1.21, Turn = -0.09, Scale = 0.97, Pitch = -0.152, Roll = 0.164 },
		{ Model = "Block", X = -28, Along = 14.56, Up = 7.51, Turn = 0, Scale = 1.2 },
		{ Model = "Slide", X = -28, Along = 36.44, Up = 9.84, Turn = 0, Scale = 1 },
		{ Model = "GlassA", X = -28, Along = 60.14, Up = 1.57, Turn = -0.194, Scale = 0.91, Pitch = 0.125, Roll = -0.042 },
		{ Model = "Board", X = -28, Along = 74.76, Up = 2.34, Turn = 0.148, Scale = 0.96, Pitch = -0.213, Roll = 0.22 },
		{ Model = "BoardB", X = -28.14, Along = 88.92, Up = 2.45, Turn = -0.026, Scale = 0.99, Pitch = 0.132, Roll = 0.117 },
		{ Model = "Train", X = -26.32, Along = 106.31, Up = 4.91, Turn = 0.181, Scale = 0.96, Pitch = 0.211 },
		{ Model = "SlabB", X = -30.82, Along = 123.23, Up = 7.78, Turn = 0.024, Scale = 1.01, Pitch = 0.189, Roll = 0.118 },
		{ Model = "SlabC", X = 0, Along = 9.8, Up = 0.81, Turn = -0.118, Scale = 0.99, Pitch = -0.217, Roll = -0.062 },
		{ Model = "Lights", X = 0, Along = 22.77, Up = 0.81, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = 0, Along = 37.77, Up = 0.81, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = 0, Along = 52.77, Up = 0.81, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = 0, Along = 75.47, Up = 0.81, Turn = 0, Scale = 1.2 },
		{ Model = "Girder", X = 0, Along = 103.21, Up = 0.77, Turn = -0.035, Scale = 0.99, Pitch = -0.17 },
		{ Model = "SlabB", X = 0.11, Along = 121.6, Up = 1.69, Turn = -0.211, Scale = 0.99, Pitch = 0.157, Roll = 0.148 },
		{ Model = "Walk", X = 13, Along = 8.4, Up = 0.23, Turn = 0.213, Scale = 0.97, Pitch = -0.173 },
		{ Model = "GlassB", X = 22, Along = 19.56, Up = 0.77, Turn = -0.196, Scale = 1.04, Pitch = 0.168, Roll = -0.006 },
		{ Model = "GlassA", X = 28, Along = 32.35, Up = 1.44, Turn = -0.18, Scale = 0.98, Pitch = 0.188, Roll = 0.221 },
		{ Model = "RunScreen", X = 23.5, Along = 42.12, Up = 1.44, Turn = 3.142, Scale = 1 },
		{ Model = "RunGlass", X = 33.3, Along = 53.72, Up = 2.84, Turn = 0, Scale = 1 },
		{ Model = "RunScreen", X = 22.7, Along = 65.32, Up = 4.24, Turn = 3.142, Scale = 1 },
		{ Model = "RunGlass", X = 33.3, Along = 76.92, Up = 5.64, Turn = 0, Scale = 1 },
		{ Model = "Walk", X = 28, Along = 93.62, Up = 5.04, Turn = 0, Scale = 1.42 },
		{ Model = "SlabB", X = 28, Along = 108.94, Up = 4.6, Turn = -0.215, Scale = 1.01, Pitch = -0.157, Roll = 0.062 },
		{ Model = "Walk", X = 28, Along = 123.31, Up = 4.8, Turn = 0.107, Scale = 0.96, Pitch = -0.149, Roll = 0.199 },
		{ Model = "ColumnA", X = -32.4, Along = 172.1, Up = 4.81, Turn = 3.142, Scale = 1 },
		{ Model = "ColumnB", X = -23.6, Along = 182.7, Up = 6.02, Turn = 0, Scale = 1 },
		{ Model = "ColumnA", X = -32.4, Along = 193.1, Up = 7.3, Turn = 3.142, Scale = 1 },
		{ Model = "ColumnB", X = -23.6, Along = 204, Up = 8.01, Turn = 0, Scale = 1 },
		{ Model = "ColumnA", X = -32.4, Along = 214.9, Up = 9.16, Turn = 3.142, Scale = 1 },
		{ Model = "GlassC", X = -28, Along = 228.3, Up = 7.16, Turn = 0.119, Scale = 1, Pitch = 0.177, Roll = 0.079 },
		{ Model = "Train", X = -24.62, Along = 246.51, Up = 5.51, Turn = -0.102, Scale = 1.03, Pitch = -0.205 },
		{ Model = "GlassB", X = -19.29, Along = 263.61, Up = 5.39, Turn = -0.17, Scale = 1.02, Pitch = -0.15, Roll = 0.209 },
		{ Model = "Walk", X = 0, Along = 173.8, Up = 4.8, Turn = 0.154, Scale = 0.94, Pitch = -0.14, Roll = -0.139 },
		{ Model = "RunScreen", X = 4.5, Along = 183.47, Up = 4.8, Turn = 0, Scale = 1 },
		{ Model = "RunGlass", X = -5.3, Along = 195.06, Up = 6.2, Turn = 3.142, Scale = 1 },
		{ Model = "RunScreen", X = 5.3, Along = 206.66, Up = 7.6, Turn = 0, Scale = 1 },
		{ Model = "RunGlass", X = -5.3, Along = 218.26, Up = 9, Turn = 3.142, Scale = 1 },
		{ Model = "Walk", X = 0, Along = 234.97, Up = 8.4, Turn = 0, Scale = 1.42 },
		{ Model = "SlabC", X = 0, Along = 250.68, Up = 8.23, Turn = -0.026, Scale = 0.91, Pitch = 0.225, Roll = -0.089 },
		{ Model = "Board", X = 0, Along = 265.02, Up = 8.05, Turn = -0.037, Scale = 1.01, Pitch = 0.213, Roll = -0.079 },
		{ Model = "Lights", X = 28, Along = 171.8, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = 28, Along = 186.8, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = 28, Along = 201.8, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = 28, Along = 224.5, Up = 4, Turn = 0, Scale = 1.2 },
		{ Model = "Girder", X = 21.25, Along = 249.34, Up = 3.91, Turn = -0.036, Scale = 0.93, Pitch = -0.209 },
		{ Model = "SlabB", X = 17.98, Along = 267.18, Up = 4.67, Turn = -0.091, Scale = 1.02, Pitch = 0.175, Roll = 0.192 },
		{ Model = "Wing", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Wing", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1 },
	},
	{ -- Stage 9
		{ Model = "Walk", X = -26, Along = 8.1, Up = 0.73, Turn = -0.151, Scale = 0.98, Pitch = -0.179, Roll = 0.128 },
		{ Model = "ColumnA", X = -32.4, Along = 20.68, Up = 1.54, Turn = 3.142, Scale = 1 },
		{ Model = "ColumnB", X = -23.6, Along = 31.38, Up = 2.49, Turn = 0, Scale = 1 },
		{ Model = "ColumnA", X = -32.4, Along = 42.28, Up = 3.48, Turn = 3.142, Scale = 1 },
		{ Model = "ColumnB", X = -23.6, Along = 53.58, Up = 4.45, Turn = 0, Scale = 1 },
		{ Model = "ColumnA", X = -32.4, Along = 64.58, Up = 5.29, Turn = 3.142, Scale = 1 },
		{ Model = "GlassC", X = -28, Along = 78.28, Up = 3.29, Turn = -0.215, Scale = 0.93, Pitch = 0.2, Roll = -0.099 },
		{ Model = "SlabB", X = -28, Along = 92.86, Up = 3.77, Turn = -0.138, Scale = 1.03, Pitch = 0.214, Roll = 0.098 },
		{ Model = "GlassB", X = -28, Along = 106.78, Up = 3.88, Turn = 0.199, Scale = 1.01, Pitch = -0.231, Roll = 0.032 },
		{ Model = "Board", X = -28, Along = 121.39, Up = 3.36, Turn = -0.168, Scale = 1.01, Pitch = -0.152, Roll = 0.151 },
		{ Model = "SlabA", X = 0, Along = 9.9, Up = 0, Turn = -0.017, Scale = 1.01, Pitch = -0.227, Roll = 0.223 },
		{ Model = "RunScreen", X = 4.5, Along = 19.68, Up = 0, Turn = 0, Scale = 1 },
		{ Model = "RunGlass", X = -5.3, Along = 31.28, Up = 1.4, Turn = 3.142, Scale = 1 },
		{ Model = "RunScreen", X = 5.3, Along = 42.88, Up = 2.8, Turn = 0, Scale = 1 },
		{ Model = "RunGlass", X = -5.3, Along = 54.48, Up = 4.2, Turn = 3.142, Scale = 1 },
		{ Model = "Walk", X = 0, Along = 71.18, Up = 3.6, Turn = 0, Scale = 1.42 },
		{ Model = "Train", X = 0, Along = 91.69, Up = 2.27, Turn = 0.121, Scale = 0.97, Pitch = -0.168 },
		{ Model = "SlabB", X = -0.31, Along = 109.15, Up = 2.24, Turn = -0.045, Scale = 0.9, Pitch = -0.141, Roll = 0.189 },
		{ Model = "GlassA", X = -0.16, Along = 123.43, Up = 2.79, Turn = 0.131, Scale = 1, Pitch = -0.241, Roll = -0.059 },
		{ Model = "GlassB", X = 13, Along = 8.1, Up = 0.64, Turn = -0.074, Scale = 1, Pitch = 0.134, Roll = 0.048 },
		{ Model = "GlassA", X = 22, Along = 18.98, Up = 1.69, Turn = 0.015, Scale = 0.97, Pitch = 0.224, Roll = 0.035 },
		{ Model = "SlabC", X = 28, Along = 32.09, Up = 2.21, Turn = 0.13, Scale = 0.96, Pitch = -0.138, Roll = -0.235 },
		{ Model = "Stairs", X = 28, Along = 52.17, Up = 2.21, Turn = 0, Scale = 1.05 },
		{ Model = "Block", X = 28, Along = 64.88, Up = 12.62, Turn = 0, Scale = 1.25 },
		{ Model = "Poles", X = 28, Along = 70.2, Up = 12.62, Turn = 0, Scale = 1 },
		{ Model = "Poles", X = 28, Along = 104.49, Up = 4.82, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = 28, Along = 116, Up = 4.12, Turn = 0, Scale = 1.15 },
		{ Model = "Walk", X = -28, Along = 173.5, Up = 4.8, Turn = 0.065, Scale = 0.93, Pitch = 0.139, Roll = 0.052 },
		{ Model = "RunScreen", X = -23.5, Along = 183.12, Up = 4.8, Turn = 0, Scale = 1 },
		{ Model = "RunGlass", X = -33.3, Along = 194.72, Up = 6.2, Turn = 3.142, Scale = 1 },
		{ Model = "RunScreen", X = -22.7, Along = 206.32, Up = 7.6, Turn = 0, Scale = 1 },
		{ Model = "RunGlass", X = -33.3, Along = 217.92, Up = 9, Turn = 3.142, Scale = 1 },
		{ Model = "Walk", X = -28, Along = 234.62, Up = 8.4, Turn = 0, Scale = 1.42 },
		{ Model = "SlabC", X = -21.25, Along = 249.83, Up = 7.51, Turn = -0.072, Scale = 1.03, Pitch = 0.13, Roll = 0.011 },
		{ Model = "GlassB", X = -17.88, Along = 263.72, Up = 6.95, Turn = -0.135, Scale = 0.9, Pitch = 0.229, Roll = -0.179 },
		{ Model = "Walk", X = 0, Along = 173.5, Up = 4.8, Turn = 0.159, Scale = 0.92, Pitch = 0.159, Roll = 0.094 },
		{ Model = "RunLong", X = 4.5, Along = 191.61, Up = 4.8, Turn = 0, Scale = 1 },
		{ Model = "Walk", X = 0, Along = 209.59, Up = 5.3, Turn = 0, Scale = 1.12 },
		{ Model = "Train", X = 0, Along = 229.63, Up = 6.42, Turn = -0.028, Scale = 1.02, Pitch = 0.176 },
		{ Model = "SlabB", X = 0.08, Along = 248.15, Up = 7.43, Turn = 0.084, Scale = 0.98, Pitch = -0.201, Roll = -0.192 },
		{ Model = "SlabA", X = 0.04, Along = 263.13, Up = 7.46, Turn = -0.154, Scale = 1.03, Pitch = -0.174, Roll = -0.218 },
		{ Model = "Walk", X = 28, Along = 173.7, Up = 4.8, Turn = 0.032, Scale = 0.91, Pitch = 0.156, Roll = 0.05 },
		{ Model = "RunLong", X = 23.5, Along = 191.78, Up = 4.8, Turn = 3.142, Scale = 1 },
		{ Model = "Walk", X = 28, Along = 209.76, Up = 5.3, Turn = 0, Scale = 1.12 },
		{ Model = "SlabC", X = 28, Along = 225.3, Up = 6.73, Turn = -0.219, Scale = 0.94, Pitch = 0.179, Roll = 0.191 },
		{ Model = "Board", X = 26.05, Along = 240.31, Up = 8.5, Turn = -0.022, Scale = 1.01, Pitch = -0.184, Roll = 0.096 },
		{ Model = "GlassC", X = 28.36, Along = 255.04, Up = 9.25, Turn = 0.045, Scale = 0.92, Pitch = 0.175, Roll = 0.193 },
		{ Model = "SlabB", X = 28.43, Along = 269.19, Up = 9.35, Turn = -0.113, Scale = 1, Pitch = 0.193, Roll = -0.204 },
		{ Model = "Wing", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Wing", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1 },
	},
	{ -- Stage 10
		{ Model = "GlassA", X = -26, Along = 8.8, Up = 1.26, Turn = 0.18, Scale = 0.94, Pitch = 0.245, Roll = 0.167 },
		{ Model = "Stairs", X = -28, Along = 29.02, Up = 1.26, Turn = 0, Scale = 1.05 },
		{ Model = "Block", X = -28, Along = 41.73, Up = 11.67, Turn = 0, Scale = 1.25 },
		{ Model = "Poles", X = -28, Along = 47.05, Up = 11.67, Turn = 0, Scale = 1 },
		{ Model = "Poles", X = -28, Along = 81.25, Up = 3.87, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = -28, Along = 92.75, Up = 3.17, Turn = 0, Scale = 1.15 },
		{ Model = "Train", X = -28, Along = 119.51, Up = 4.83, Turn = -0.099, Scale = 0.91, Pitch = 0.252 },
		{ Model = "GlassA", X = 0, Along = 10.4, Up = 0.88, Turn = -0.181, Scale = 0.98, Pitch = 0.235, Roll = 0.084 },
		{ Model = "ColumnA", X = -4.4, Along = 24.66, Up = 2.01, Turn = 3.142, Scale = 1 },
		{ Model = "ColumnB", X = 4.4, Along = 35.95, Up = 3.02, Turn = 0, Scale = 1 },
		{ Model = "ColumnA", X = -4.4, Along = 46.95, Up = 4.31, Turn = 3.142, Scale = 1 },
		{ Model = "ColumnB", X = 4.4, Along = 58.16, Up = 4.84, Turn = 0, Scale = 1 },
		{ Model = "ColumnA", X = -4.4, Along = 69.36, Up = 6.18, Turn = 3.142, Scale = 1 },
		{ Model = "GlassC", X = 0, Along = 83.56, Up = 4.18, Turn = -0.161, Scale = 0.96, Pitch = 0.257, Roll = 0.205 },
		{ Model = "BoardB", X = 0, Along = 97.84, Up = 4.36, Turn = -0.14, Scale = 0.9, Pitch = 0.224, Roll = 0.139 },
		{ Model = "Train", X = 0, Along = 115.87, Up = 2.92, Turn = -0.064, Scale = 0.99, Pitch = -0.165 },
		{ Model = "GlassB", X = 13, Along = 8.1, Up = 0.68, Turn = -0.057, Scale = 0.97, Pitch = 0.151, Roll = -0.218 },
		{ Model = "SlabC", X = 22, Along = 18.7, Up = 1.11, Turn = 0.201, Scale = 0.91, Pitch = 0.161, Roll = -0.205 },
		{ Model = "GlassA", X = 28, Along = 31.34, Up = 1.84, Turn = 0.057, Scale = 0.89, Pitch = 0.226, Roll = 0.081 },
		{ Model = "RunGlass", X = 23.5, Along = 40.81, Up = 1.84, Turn = 3.142, Scale = 1 },
		{ Model = "RunScreen", X = 33.3, Along = 52.41, Up = 3.24, Turn = 0, Scale = 1 },
		{ Model = "RunGlass", X = 22.7, Along = 64.01, Up = 4.64, Turn = 3.142, Scale = 1 },
		{ Model = "RunScreen", X = 33.3, Along = 75.61, Up = 6.04, Turn = 0, Scale = 1 },
		{ Model = "Walk", X = 28, Along = 92.31, Up = 5.44, Turn = 0, Scale = 1.42 },
		{ Model = "GlassC", X = 28, Along = 108.22, Up = 4.4, Turn = 0.211, Scale = 0.89, Pitch = -0.156, Roll = -0.248 },
		{ Model = "Board", X = 28, Along = 122.4, Up = 4.69, Turn = -0.064, Scale = 0.95, Pitch = 0.147, Roll = -0.005 },
		{ Model = "Lights", X = -28, Along = 171.8, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = -28, Along = 186.8, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = -28, Along = 201.8, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = -28, Along = 224.5, Up = 4, Turn = 0, Scale = 1.2 },
		{ Model = "GlassB", X = -21.25, Along = 246.54, Up = 5.37, Turn = 0.14, Scale = 0.98, Pitch = 0.183, Roll = -0.016 },
		{ Model = "Train", X = -17.88, Along = 263.58, Up = 5.33, Turn = -0.143, Scale = 0.91, Pitch = -0.133 },
		{ Model = "Walk", X = 0, Along = 174.4, Up = 4.8, Turn = 0.176, Scale = 1.01, Pitch = 0.25, Roll = -0.182 },
		{ Model = "RunScreen", X = -4.5, Along = 184.3, Up = 4.8, Turn = 3.142, Scale = 1 },
		{ Model = "RunGlass", X = 5.3, Along = 195.9, Up = 6.2, Turn = 0, Scale = 1 },
		{ Model = "RunScreen", X = -5.3, Along = 207.5, Up = 7.6, Turn = 3.142, Scale = 1 },
		{ Model = "RunGlass", X = 5.3, Along = 219.1, Up = 9, Turn = 0, Scale = 1 },
		{ Model = "Walk", X = 0, Along = 235.8, Up = 8.4, Turn = 0, Scale = 1.42 },
		{ Model = "SlabB", X = 0, Along = 252.71, Up = 8.07, Turn = 0.117, Scale = 0.92, Pitch = -0.159, Roll = 0.069 },
		{ Model = "GlassB", X = 0, Along = 266.75, Up = 8.03, Turn = -0.153, Scale = 0.91, Pitch = 0.253, Roll = -0.073 },
		{ Model = "ColumnA", X = 23.6, Along = 172.8, Up = 5.4, Turn = 3.142, Scale = 1 },
		{ Model = "ColumnB", X = 32.4, Along = 183.9, Up = 5.96, Turn = 0, Scale = 1 },
		{ Model = "ColumnA", X = 23.6, Along = 195.2, Up = 7.16, Turn = 3.142, Scale = 1 },
		{ Model = "ColumnB", X = 32.4, Along = 206.8, Up = 8.25, Turn = 0, Scale = 1 },
		{ Model = "ColumnA", X = 23.6, Along = 217.9, Up = 9.31, Turn = 3.142, Scale = 1 },
		{ Model = "Walk", X = 28, Along = 231.9, Up = 7.31, Turn = -0.061, Scale = 0.92, Pitch = -0.206, Roll = -0.063 },
		{ Model = "Board", X = 21.25, Along = 246.08, Up = 7.75, Turn = -0.057, Scale = 0.89, Pitch = -0.21, Roll = -0.224 },
		{ Model = "Train", X = 17.88, Along = 264.22, Up = 5.92, Turn = 0.168, Scale = 0.97, Pitch = -0.247 },
		{ Model = "Wing", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Wing", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1 },
	},
} :: { { Step } }

-- The cables to slide down in each stage: both ends, as X, Up and Along from the start.
ShibuyaData.Ropes = {
	{  },
	{ { V(28, 21.71, 195.03), V(28, 13.91, 223.53) } },
	{  },
	{ { V(28, 19.71, 65.83), V(28, 11.91, 100.56) } },
	{  },
	{  },
	{ { V(-28, 18.62, 44.23), V(-28, 10.82, 78.7) } },
	{  },
	{ { V(28, 19.92, 70.2), V(28, 12.12, 104.49) } },
	{ { V(-28, 18.97, 47.05), V(-28, 11.17, 81.25) } },
} :: { { { Vector3 } } }

-- One line for each piece of the city: model, X, Along, Up, turn and scale.
ShibuyaData.Scenery = [[
Street,0,0,-45,0,1
Skyline,0,0,-45,0,1
Railway,0,404,-45,0,1
Metro,0,404,-45,0,1
BldD,-84,14,-44.6,1.571,1
BldE,-84,-36,-44.6,1.571,1
BldG,84,8,-44.6,-1.571,1
BldC,84,-42,-44.6,-1.571,1
BldA,-84,131,-44.6,1.571,1
BldF,-84,177,-44.6,1.571,1
BldB,104,136,-44.6,-1.571,1
BldD,84,178,-44.6,-1.571,0.9
BldG,-84,300,-44.6,1.571,1
BldC,-84,350,-44.6,1.571,0.95
BldA,84,292,-44.6,-1.571,1
BldE,84,338,-44.6,-1.571,1
BldH,-160,-10,-44.6,1.571,1
BldF,168,-14,-44.6,-1.571,1.1
BldC,-150,152,-44.6,1.571,1.05
BldH,176,150,-44.6,-1.571,1.05
BldE,-166,318,-44.6,1.571,1.15
BldH,158,322,-44.6,-1.571,0.92
BldF,-232,150,-44.6,1.571,1.1
BldA,240,20,-44.6,-1.571,1.2
BldG,-250,0,-44.6,1.571,1.2
BldB,250,320,-44.6,-1.571,1.2
BldA,-262,316,-44.6,1.571,1.25
BldE,248,150,-44.6,-1.571,1.2
BldEnd,0,448,-44.6,0,1.15
BldF,-106,452,-44.6,0,1.1
BldG,112,450,-44.6,0,1.15
BldC,-170,458,-44.6,0,1.2
BldA,190,456,-44.6,0,1.2
BldH,-240,460,-44.6,0,1
BldB,268,470,-44.6,0,1.1
BldE,-70,-150,-44.6,3.142,1.2
BldA,0,-160,-44.6,3.142,1.1
BldF,74,-150,-44.6,3.142,1.2
RubbleA,-80.606,-63.582,-44.701,4.771,1.463
RubbleB,-81.659,-25.777,-44.885,0.174,1.153
RubbleA,-83.49,-0.51,-44.836,5.405,0.924
RubbleB,-79.222,19.466,-44.833,3.263,1.223
RubbleA,-75.118,45.167,-45.332,1.677,1.446
RubbleB,-81.892,108.596,-45.046,4.783,0.94
RubbleA,-80.557,134.267,-42.604,0.011,1.416
RubbleB,-76.885,161.155,-43.749,5.895,1.417
RubbleA,-77.604,196.615,-44.721,3.235,1.291
RubbleB,-76.843,210.41,-45.276,4.144,1.478
RubbleA,-83.044,275.988,-44.679,2.167,0.958
RubbleB,-76.311,301.651,-44.678,1.808,1.242
RubbleA,-75.03,331.779,-44.969,2.027,1.051
RubbleB,-82.367,365.807,-44.63,1.895,1.163
DeadTree,-63.6,-86,-44.854,4.228,0.864
Lamp,-65.5,-61,-44.868,1.571,1.094
DeadTree,-63.6,-36,-44.826,0.137,1.037
Lamp,-65.5,-11,-44.793,1.571,1.061
Lamp,-65.5,39,-44.505,1.571,0.855
DeadTree,-63.6,64,-45.201,4.726,0.942
Lamp,-65.5,89,-45.189,1.571,0.995
DeadTree,-63.6,114,-45.076,0.054,0.862
Lamp,-65.5,139,-44.654,1.571,0.895
DeadTree,-63.6,164,-44.892,5.731,0.899
Lamp,-65.5,189,-44.974,1.571,1.039
DeadTree,-63.6,214,-43.78,5.578,1.086
Lamp,-65.5,239,-43.159,1.571,0.936
DeadTree,-63.6,264,-45.177,2.129,0.981
Lamp,-65.5,289,-44.902,1.571,1.044
DeadTree,-63.6,314,-44.88,0.648,1.037
Lamp,-65.5,339,-44.83,1.571,1.049
DeadTree,-63.6,364,-45.028,5.158,0.859
RubbleB,-112,58,-44.604,5.675,1.055
RubbleB,-150,96,-44.411,2.044,1.366
RubbleB,-126,222,-53.398,5.509,1.204
RubbleB,-168,250,-44.129,5.545,1.327
RubbleB,77.812,-67.832,-44.796,1.065,0.901
RubbleA,76.34,-28.108,-44.629,5.98,0.955
RubbleB,75.437,2.867,-44.722,3.201,1.114
RubbleA,77.136,22.94,-44.696,4.958,1.146
RubbleB,78.796,43.557,-44.761,5.496,0.871
RubbleA,79.442,115.384,-44.853,0.783,1.326
RubbleB,83.548,139.304,-44.798,4.728,0.919
RubbleA,78.911,160.492,-44.718,5.068,1.042
RubbleB,79.078,196.993,-44.672,5.114,1.484
RubbleA,79.082,205.882,-45.477,4.377,1.161
RubbleB,77.619,277.038,-44.873,0.879,1.095
RubbleA,83.895,310.598,-44.734,3.762,1.175
RubbleB,78.046,325.891,-47.502,1.634,1.358
RubbleA,82.806,364.613,-44.461,4.716,1.354
Lamp,63.6,-86,-44.917,-1.571,1.024
DeadTree,65.5,-61,-44.884,3.984,1.04
Lamp,63.6,-36,-44.798,-1.571,0.941
DeadTree,65.5,-11,-44.9,4.227,0.92
Lamp,63.6,14,-44.738,-1.571,0.971
DeadTree,65.5,39,-44.847,4.618,1.023
Lamp,63.6,64,-45.13,-1.571,0.923
DeadTree,65.5,89,-44.874,5.673,1.012
Lamp,63.6,114,-45.079,-1.571,0.995
DeadTree,65.5,189,-44.612,0.069,0.987
Lamp,63.6,214,-45.283,-1.571,0.913
DeadTree,65.5,239,-45.511,4.03,0.966
Lamp,63.6,264,-44.129,-1.571,1.054
DeadTree,65.5,289,-44.852,3.885,1.049
Lamp,63.6,314,-44.63,-1.571,0.937
DeadTree,65.5,339,-44.032,3.864,1.034
Lamp,63.6,364,-44.917,-1.571,1.057
RubbleB,112,58,-52.375,2.1,1.506
RubbleB,150,96,-43.382,5.219,1.413
RubbleB,126,222,-43.592,5.857,1.574
RubbleB,168,250,-49.071,3.109,1.318
WreckA,-30,48,-44.053,0.5,1
WreckC,34,34,-44.848,2.4,1
WreckBus,48,8,-45.41,0.3,1
WreckB,-52,64,-45.544,1.9,1
WreckC,-22,122,-44.419,0.1,1
WreckA,24,182,-45.296,2.9,1
WreckB,44,196,-45.02,0.8,1
WreckBus,-50,150,-45.111,2.8,1
WreckB,-14,196,-44.931,2.2,1
WreckC,16,214,-45.174,1.2,1
WreckA,-56,186,-45.326,0.2,1
WreckA,56,226,-45.05,1.8,1
WreckBus,6,268,-45.02,1.1,1
WreckC,-48,284,-45.241,2.1,1
WreckA,30,300,-45.459,0.4,1
WreckB,-8,372,-45.648,0.9,1
WreckC,40,352,-45.099,2.7,1
WreckB,-44,-30,-45.189,0.3,1
WreckA,98,232,-45.344,1.5,1
WreckC,-104,72,-45.199,1.7,1
WreckBus,-96,92,-45.131,1.4,1
WreckB,110,244,-43.906,1.2,1
WreckC,150,226,-51.654,0.4,1
RubbleB,-6,58,-51.981,0.997,0.8
RubbleB,34,112,-42.757,5.02,1.1
RubbleB,-32,176,-45.283,5.624,1
RubbleB,18,240,-43.997,2.863,0.7
RubbleB,-8,300,-44.67,4.149,0.9
RubbleB,28,384,-45.32,4.318,1.5
RubbleB,-34,392,-45.335,4.382,1.3
]]

-- Pieces that float in the air around the course and move a little: the same as above.
ShibuyaData.Floating = [[
HouseBit,-66,58,16,1.031,1.1
HouseBit,70,104,30,4.682,1.25
HouseBit,-72,214,34,3.485,1.4
HouseBit,66,252,8,3.993,1
HouseBit,40,372,46,2.525,1.7
HouseBit,-58,356,26,3.742,1.3
Island,-62,24,-8,4.648,1.3
Island,62,186,-10,3.821,1.5
Island,-60,268,4,4.322,1.2
Island,64,40,24,0.166,1
SlabC,58,74,-16,0.96,1.3
SlabA,-58,128,28,2.646,1.4
SlabA,60,144,-24,3.901,1.5
GlassA,-60,92,-14,1.314,1.5
GlassB,56,214,20,4.116,1.6
GlassA,58,300,28,3.785,1.7
Walk,-56,172,-18,0.251,1.4
Walk,-66,312,12,2.83,1.5
SlabB,66,16,4,1.357,1.6
SlabB,-54,244,-20,0.325,1.5
Train,-68,176,12,0.801,1.5
Bus,68,330,34,1.904,1.2
WreckA,60,58,-4,1.089,1
WreckB,-58,196,-2,1.16,1
WreckC,57,272,-14,0.214,1
]]

-- Where smoke rises from the ruins: X, Up and Along.
ShibuyaData.Smoke = { V(-98, 20, 60), V(96, 30, 150), V(-110, 60, 240), V(120, 20, 300), V(-40, -30, 392), V(60, 40, 452), V(-150, 40, 150), V(104, 70, -10) }

-- Lamps that still work: where (X, Up and Along), which colour of Looks, and how far they shine.
ShibuyaData.Lamps = {
	{ At = V(0, 17, 130), Look = "Pink", Range = 34 },
	{ At = V(-12, 14, 139), Look = "Gold", Range = 32 },
	{ At = V(5, 14, 155), Look = "Cyan", Range = 30 },
	{ At = V(20, 10, 138), Look = "Cyan", Range = 22 },
	{ At = V(-28, 15, 147), Look = "Gold", Range = 30 },
	{ At = V(28, 15, 150), Look = "Gold", Range = 26 },
	{ At = V(0, 50, 425), Look = "Cyan", Range = 60 },
}

return ShibuyaData
