--!strict
-- Where everything in Shibuya (World 5) stands. Written by scene.py, from Crisp1237's Blender file: don't edit it by hand.
-- Studs from the middle of the island's front edge: X to the side, Along the course, Up from the start.

local V, CF = Vector3.new, CFrame.new

export type Step = { Model: string, X: number, Along: number, Up: number, Turn: number, Scale: number, Pitch: number?, Roll: number? } -- Pitch lifts its far end, and Roll its left side

local ShibuyaData = {}

ShibuyaData.Start = V(0, 60, -25) -- the middle of an island's front edge
-- Simulation/Parkour works as far as the course of DuneData goes, so keep this one as long.
ShibuyaData.Finish = { Along = 276, Up = 7, Length = 40 }
ShibuyaData.Hub = { Along = 147, Up = 4 }

-- The parts of the models that glow, each kind in one colour.
ShibuyaData.Glows = { Gold = Color3.fromRGB(255, 190, 92), Pink = Color3.fromRGB(255, 70, 150), Cyan = Color3.fromRGB(50, 200, 230) } :: { [string]: Color3 }

-- Size is the model's own size, and Middle is where its middle is from the point it stands on.
ShibuyaData.Models = {
	BldA = { Size = V(50.8, 118.2, 38.2), Middle = V(0, 59.1, -15.7) },
	BldACyan = { Size = V(24.08, 10.45, 0.01), Middle = V(-5.28, 73.62, 1.3) },
	BldAGold = { Size = V(44.26, 104.88, 34.96), Middle = V(0, 52.94, -15.84) },
	BldAInk = { Size = V(45.99, 118.72, 35.99), Middle = V(0, 59.16, -17) },
	BldAPink = { Size = V(32.75, 33.9, 0.3), Middle = V(4.09, 79, 1.45) },
	BldB = { Size = V(46.8, 98, 59.7), Middle = V(0, 49, -8.95) },
	BldBCyan = { Size = V(22, 14, 0.01), Middle = V(0, 66, 20.6) },
	BldBGold = { Size = V(42.24, 92.1, 57.94), Middle = V(0, 46.55, -8.27) },
	BldBInk = { Size = V(45.29, 98.47, 59.64), Middle = V(0, 49, -9.17) },
	BldBPink = { Size = V(8.4, 8.4, 0.01), Middle = V(0, 66, 20.8) },
	BldC = { Size = V(33.8, 192, 31.2), Middle = V(0, 96, -12.2) },
	BldCCyan = { Size = V(0.5, 147, 0.5), Middle = V(13.6, 84.5, 0.2) },
	BldCGold = { Size = V(27.26, 154.73, 26.59), Middle = V(0, 77.87, -13.16) },
	BldCInk = { Size = V(28.99, 192.41, 28.99), Middle = V(0, 96.01, -13.5) },
	BldCPink = { Size = V(14.65, 182.4, 14.75), Middle = V(-6.53, 102.2, -6.93) },
	BldD = { Size = V(52.8, 80.2, 36.2), Middle = V(0, 40.1, -14.7) },
	BldDCyan = { Size = V(32.68, 8.25, 0.01), Middle = V(-0.38, 70.12, -1.1) },
	BldDGold = { Size = V(46.26, 79, 33), Middle = V(0, 40, -14.86) },
	BldDInk = { Size = V(47.99, 64.39, 33.99), Middle = V(0, 32, -16) },
	BldDPink = { Size = V(30.35, 49.95, 2.7), Middle = V(5.29, 53.02, 0.25) },
	BldE = { Size = V(42.8, 136.2, 34.2), Middle = V(0, 68.1, -13.7) },
	BldECyan = { Size = V(6.34, 43.9, 0.01), Middle = V(-13, 96, 1.6) },
	BldEGold = { Size = V(36.26, 122.83, 31.04), Middle = V(0, 61.92, -13.88) },
	BldEInk = { Size = V(37.99, 136.72, 31.99), Middle = V(0, 68.16, -15) },
	BldEnd = { Size = V(98, 136, 45.1), Middle = V(0, 68, -18.45) },
	BldEndCyan = { Size = V(56, 40, 0.01), Middle = V(0, 84, 1.2) },
	BldEndGold = { Size = V(96.18, 129.4, 42.24), Middle = V(0, 65.2, -16.99) },
	BldEndInk = { Size = V(98.52, 136.52, 45.52), Middle = V(0, 68, -18.5) },
	BldEndPink = { Size = V(21.22, 10.13, 0.01), Middle = V(0.03, 113.87, 1.28) },
	BldF = { Size = V(40.8, 139.2, 38.2), Middle = V(0, 69.6, -15.7) },
	BldFCyan = { Size = V(10, 15, 0.01), Middle = V(7.5, 98, 1.3) },
	BldFGold = { Size = V(34.26, 135.25, 34.62), Middle = V(0, 68.12, -16.01) },
	BldFInk = { Size = V(35.99, 139.59, 35.99), Middle = V(0, 69.6, -17) },
	BldFPink = { Size = V(25, 15, 0.01), Middle = V(0, 98, 1.2) },
	BldG = { Size = V(64.8, 76.2, 40.2), Middle = V(0, 38.1, -16.7) },
	BldGCyan = { Size = V(35.3, 23, 0.1), Middle = V(2.35, 46, 1.25) },
	BldGGold = { Size = V(58.26, 62.91, 36.92), Middle = V(0, 31.96, -16.82) },
	BldGInk = { Size = V(59.99, 76.72, 37.99), Middle = V(0, 38.16, -18) },
	BldGPink = { Size = V(53.47, 29.9, 0.4), Middle = V(1.23, 45, 1.4) },
	BldH = { Size = V(44.8, 230, 42.2), Middle = V(0, 115, -17.7) },
	BldHCyan = { Size = V(39.2, 10.9, 39.2), Middle = V(0, 187.45, -19) },
	BldHGold = { Size = V(38.26, 192.68, 37.37), Middle = V(0, 96.84, -18.55) },
	BldHInk = { Size = V(39.99, 230.41, 39.99), Middle = V(0, 115.01, -19) },
	BldHPink = { Size = V(1.6, 1.4, 1.6), Middle = V(0, 230.7, -19) },
	Board = { Size = V(7.22, 46.93, 6.73), Middle = V(-0.13, -22.53, 0.07) },
	BoardB = { Size = V(6.68, 47.08, 6.18), Middle = V(0.17, -22.46, -0.09) },
	BoardBCyan = { Size = V(6.12, 2.26, 5.76), Middle = V(0, -0.01, 0) },
	BoardBInk = { Size = V(6.92, 47.31, 6.4), Middle = V(0.17, -22.45, -0.09) },
	BoardInk = { Size = V(7.45, 47.16, 6.95), Middle = V(-0.13, -22.53, 0.07) },
	BoardPink = { Size = V(6.68, 1.96, 6.3), Middle = V(0, -0.01, 0) },
	Bus = { Size = V(8.2, 46.06, 21.5), Middle = V(0, -22.97, 0) },
	BusGold = { Size = V(5.4, 3.75, 20.36), Middle = V(0, -2.72, 0) },
	BusInk = { Size = V(8.44, 46.27, 21.74), Middle = V(0, -22.98, 0) },
	Capsule = { Size = V(13.6, 46, 13.6), Middle = V(0, -23, 0) },
	CapsuleGold = { Size = V(11.21, 1.64, 12.32), Middle = V(0, -10.05, 0) },
	CapsuleInk = { Size = V(13.84, 46.26, 13.84), Middle = V(0, -22.96, 0) },
	CarBus = { Size = V(6.68, 8.6, 15.06), Middle = V(0, 4.3, -0.03) },
	CarBusGold = { Size = V(6.32, 5.9, 11.77), Middle = V(0, 4.65, -1.69) },
	CarBusInk = { Size = V(6.86, 8.6, 15.06), Middle = V(0, 4.2, -0.11) },
	CarBusPink = { Size = V(5.22, 0.5, 0.1), Middle = V(0, 1.95, 7.52) },
	CarRed = { Size = V(5.28, 5.35, 10.5), Middle = V(0, 2.67, 0) },
	CarRedGold = { Size = V(4.26, 0.6, 0.1), Middle = V(0, 2, -5.27) },
	CarRedInk = { Size = V(5.46, 5.54, 10.34), Middle = V(0, 2.66, 0) },
	CarRedPink = { Size = V(4.26, 0.5, 0.1), Middle = V(0, 1.95, 5.27) },
	CarTaxi = { Size = V(5.28, 5.35, 10.5), Middle = V(0, 2.67, 0) },
	CarTaxiGold = { Size = V(4.26, 4.35, 6.52), Middle = V(0, 3.87, -2.06) },
	CarTaxiInk = { Size = V(5.46, 5.54, 10.34), Middle = V(0, 2.66, 0) },
	CarTaxiPink = { Size = V(4.26, 0.5, 0.1), Middle = V(0, 1.95, 5.27) },
	CarWhite = { Size = V(5.28, 5.35, 10.5), Middle = V(0, 2.67, 0) },
	CarWhiteGold = { Size = V(4.26, 0.6, 0.1), Middle = V(0, 2, -5.27) },
	CarWhiteInk = { Size = V(5.46, 5.54, 10.34), Middle = V(0, 2.66, 0) },
	CarWhitePink = { Size = V(4.26, 0.5, 0.1), Middle = V(0, 1.95, 5.27) },
	Clock = { Size = V(7.44, 46.12, 7.44), Middle = V(0, -22.94, 0) },
	ClockGold = { Size = V(7.52, 0.28, 7.52), Middle = V(0, -0.96, 0) },
	ClockInk = { Size = V(7.76, 46.34, 7.76), Middle = V(0, -22.94, 0) },
	Escalator = { Size = V(5.4, 47.76, 24.12), Middle = V(0, -22.12, -0.02) },
	EscalatorCyan = { Size = V(5.16, 8.25, 22), Middle = V(0, -4.43, 0) },
	EscalatorGold = { Size = V(4.04, 7.6, 20.9), Middle = V(0, -4.15, -0.49) },
	EscalatorInk = { Size = V(5.66, 48.02, 24.44), Middle = V(0.01, -22.09, -0.02) },
	Gate = { Size = V(3.74, 47.5, 14.48), Middle = V(0, -22.25, 0) },
	GateGold = { Size = V(3.32, 1.75, 12.8), Middle = V(0, 0.38, 0) },
	GateInk = { Size = V(3.94, 47.48, 14.75), Middle = V(0, -22.36, 0) },
	GatePink = { Size = V(4.06, 1.43, 7.63), Middle = V(0, -2.23, 0) },
	Globe = { Size = V(8.97, 46.04, 8.98), Middle = V(0, -22.98, 0) },
	GlobeGold = { Size = V(2.99, 0.3, 2.95), Middle = V(0, -9.4, 0) },
	GlobeInk = { Size = V(9.26, 46.28, 9.3), Middle = V(0, -22.96, 0) },
	Home = { Size = V(97.6, 46, 87.1), Middle = V(0, -23, 43.25) },
	HomeGold = { Size = V(94.09, 34.3, 83.8), Middle = V(0, -20.75, 43.15) },
	HomeInk = { Size = V(98.28, 46.35, 87.78), Middle = V(0, -22.83, 43.25) },
	HomePink = { Size = V(97.72, 0.35, 87.22), Middle = V(0, -1.43, 43.25) },
	HomeRail = { Size = V(95.88, 3.22, 81.9), Middle = V(0, 1.51, 44.99) },
	HomeRailGold = { Size = V(95.92, 0.4, 80.5), Middle = V(0, 3.3, 45.71) },
	Kiosk = { Size = V(9, 8.21, 7.34), Middle = V(0, 4.11, -2.03) },
	KioskGold = { Size = V(6.6, 3, 0.01), Middle = V(0, 4.4, 0.1) },
	KioskInk = { Size = V(9.15, 8.29, 7.54), Middle = V(0, 4.07, -2) },
	Lamp = { Size = V(1.4, 21.21, 7.77), Middle = V(0, 10.61, 3.22) },
	LampGold = { Size = V(1.1, 0.22, 3.1), Middle = V(0, 20.51, 5.4) },
	LampInk = { Size = V(1.56, 21.35, 7.9), Middle = V(0, 10.62, 3.21) },
	Lantern = { Size = V(10.03, 46.04, 10.08), Middle = V(0, -22.98, 0.02) },
	LanternGold = { Size = V(3.4, 0.3, 3.35), Middle = V(0, -10.6, 0) },
	LanternInk = { Size = V(10.34, 46.28, 10.41), Middle = V(0, -22.96, 0.02) },
	Lights = { Size = V(18.68, 60.8, 3.17), Middle = V(0, -15.6, 0.05) },
	LightsCyan = { Size = V(16.96, 1.33, 1.66), Middle = V(0, 9.9, 0.1) },
	LightsGold = { Size = V(16.96, 1.33, 1.66), Middle = V(0, 11.75, 0.1) },
	LightsInk = { Size = V(18.92, 60.98, 3.38), Middle = V(0, -15.6, 0.03) },
	LightsPink = { Size = V(16.96, 1.33, 1.66), Middle = V(0, 13.6, 0.1) },
	Metro = { Size = V(104.31, 8.03, 6.13), Middle = V(0, 5.02, 0) },
	MetroGold = { Size = V(104.35, 1.7, 6.13), Middle = V(0, 2.4, 0) },
	MetroInk = { Size = V(104.54, 8.03, 6.36), Middle = V(0, 5.13, 0) },
	PegDisc = { Size = V(13.72, 65.8, 7.52), Middle = V(3.61, -13.1, 0.09) },
	PegDiscCyan = { Size = V(11.22, 15.5, 7.18), Middle = V(2.31, 7.2, 0.31) },
	PegDiscGold = { Size = V(6.93, 58.2, 7.41), Middle = V(6.8, -13.9, 0.24) },
	PegDiscInk = { Size = V(14, 66.03, 7.75), Middle = V(3.6, -13.1, 0.08) },
	PegDiscPink = { Size = V(5.5, 0.02, 5.5), Middle = V(0, 0.01, 0) },
	PegSign = { Size = V(13.5, 67.8, 7.11), Middle = V(3.31, -12.1, 0.1) },
	PegSignGold = { Size = V(13.36, 62.5, 7.04), Middle = V(3.18, -11.75, 0.22) },
	PegSignInk = { Size = V(13.77, 68.03, 7.33), Middle = V(3.3, -12.1, 0.08) },
	PegSignPink = { Size = V(2.24, 8.9, 0.01), Middle = V(6.6, 12.5, 3.7) },
	People = { Size = V(20.5, 7.7, 11.75), Middle = V(0.75, 3.85, 0.56) },
	PeopleB = { Size = V(20.23, 7.7, 11.09), Middle = V(1.2, 3.85, -0.67) },
	PeopleBInk = { Size = V(20.41, 7.85, 11.28), Middle = V(1.2, 3.87, -0.67) },
	PeopleInk = { Size = V(20.7, 7.85, 11.93), Middle = V(0.75, 3.87, 0.56) },
	Plaza = { Size = V(46.35, 54.8, 41.99), Middle = V(0.07, -18.6, -20.01) },
	PlazaGold = { Size = V(46.74, 50.45, 42.28), Middle = V(-0.03, -17.11, -20.05) },
	PlazaInk = { Size = V(45.29, 48.69, 41.29), Middle = V(0, -21.8, -20) },
	PlazaPink = { Size = V(44.22, 0.2, 30), Middle = V(0, 2.5, -20) },
	Poles = { Size = V(17, 59, 3.31), Middle = V(0, -16.5, 0.29) },
	PolesGold = { Size = V(11.4, 1.8, 0.95), Middle = V(0, 5.3, 0) },
	PolesInk = { Size = V(17.18, 59.19, 3.55), Middle = V(0, -16.5, 0.29) },
	Railway = { Size = V(1040, 28.8, 13), Middle = V(0, 14.4, 0) },
	RailwayCyan = { Size = V(1040, 0.4, 0.2), Middle = V(0, 25.2, 6.5) },
	RailwayInk = { Size = V(1040.29, 29.09, 13.29), Middle = V(0, 14.4, 0) },
	RunGlass = { Size = V(4.5, 68.6, 15.9), Middle = V(2, -11.7, 0) },
	RunGlassGold = { Size = V(4.12, 60.84, 15.58), Middle = V(2, -13.16, 0) },
	RunGlassInk = { Size = V(4.73, 68.84, 16.13), Middle = V(2, -11.69, 0) },
	RunLong = { Size = V(4.5, 63.5, 32), Middle = V(2, -14.25, 0) },
	RunLongCyan = { Size = V(0.01, 10.8, 1.84), Middle = V(-0.1, 9, 1.25) },
	RunLongGold = { Size = V(4.18, 56.48, 30.69), Middle = V(1.97, -14.1, -0.06) },
	RunLongInk = { Size = V(4.73, 63.73, 32.23), Middle = V(2, -14.25, 0) },
	RunLongPink = { Size = V(0.01, 12.6, 26.44), Middle = V(-0.1, 8.4, -2.45) },
	RunScreen = { Size = V(4.5, 68.53, 15.7), Middle = V(2, -11.73, 0) },
	RunScreenCyan = { Size = V(0.01, 12.1, 13.8), Middle = V(-0.1, 9.55, 0) },
	RunScreenGold = { Size = V(4.2, 58.46, 15.38), Middle = V(1.96, -14, 0) },
	RunScreenInk = { Size = V(4.73, 68.8, 15.93), Middle = V(2, -11.72, 0) },
	RunScreenPink = { Size = V(0.01, 13.6, 13.8), Middle = V(-0.1, 2.2, 0) },
	Skyline = { Size = V(1358.32, 327.24, 1363.37), Middle = V(-13.19, 163.62, -155.37) },
	SkylineGold = { Size = V(1270.82, 297.83, 1284.35), Middle = V(-9.24, 168.94, -157.08) },
	Stairs = { Size = V(6.74, 50.27, 17.92), Middle = V(0.02, -20.87, -0.11) },
	StairsGold = { Size = V(6.3, 42.91, 16.91), Middle = V(0.03, -19.9, -0.1) },
	StairsInk = { Size = V(6.97, 50.49, 18.19), Middle = V(0.02, -20.86, -0.11) },
	Station = { Size = V(29.16, 48.1, 41.08), Middle = V(0, -22.05, -2.55) },
	StationGold = { Size = V(27, 41.52, 35.05), Middle = V(0, -21.04, -2.55) },
	StationInk = { Size = V(29.5, 48.45, 41.5), Middle = V(0, -22, -2.55) },
	StationPink = { Size = V(8.5, 2.68, 0.01), Middle = V(0.01, -12.67, 12.15) },
	Street = { Size = V(1052, 1.16, 970), Middle = V(0, -0.02, -155) },
	StreetTree = { Size = V(13.29, 23.75, 13.47), Middle = V(0.23, 11.65, -0.02) },
	StreetTreeGold = { Size = V(13.75, 10.81, 13.74), Middle = V(-0.07, 16.49, -0.03) },
	StreetTreeInk = { Size = V(13.6, 24.01, 13.77), Middle = V(0.23, 11.67, -0.02) },
	Tower = { Size = V(7.32, 46.07, 7.46), Middle = V(0, -22.96, 0.07) },
	TowerB = { Size = V(6.1, 46.07, 7.05), Middle = V(0, -22.96, 0) },
	TowerBGold = { Size = V(5.56, 37.62, 6.29), Middle = V(0, -21.5, 0.21) },
	TowerBInk = { Size = V(6.34, 46.29, 7.32), Middle = V(0, -22.96, 0) },
	TowerGold = { Size = V(6.64, 37.62, 7.21), Middle = V(0, -21.5, 0.28) },
	TowerInk = { Size = V(7.57, 46.29, 7.68), Middle = V(0, -22.96, 0.06) },
	TowerPink = { Size = V(1.94, 9.4, 0.01), Middle = V(0, -7.75, 3.85) },
	TowerTall = { Size = V(6.61, 46.07, 6.61), Middle = V(0, -22.96, 0) },
	TowerTallGold = { Size = V(6.01, 40.16, 6.01), Middle = V(0, -22.5, 0) },
	TowerTallInk = { Size = V(6.86, 46.3, 6.86), Middle = V(0, -22.96, 0) },
	Train = { Size = V(3.52, 46.04, 13.6), Middle = V(0, -22.98, 0) },
	TrainGold = { Size = V(2.83, 1.7, 13.55), Middle = V(0, -1.9, 0) },
	TrainInk = { Size = V(3.8, 46.23, 13.8), Middle = V(0, -22.98, 0) },
	Tree = { Size = V(8.95, 45.95, 9), Middle = V(-0.02, -23.29, 0.05) },
	TreeB = { Size = V(7.84, 45.96, 7.83), Middle = V(0.06, -23.26, -0.09) },
	TreeBGold = { Size = V(8.11, 6.39, 7.99), Middle = V(0, -4.4, -0.09) },
	TreeBInk = { Size = V(8.12, 46.21, 8.12), Middle = V(0.07, -23.24, -0.09) },
	TreeGold = { Size = V(9.46, 7.28, 9.41), Middle = V(0.05, -5.04, -0.05) },
	TreeInk = { Size = V(9.23, 46.21, 9.28), Middle = V(-0.01, -23.27, 0.05) },
} :: { [string]: { Size: Vector3, Middle: Vector3 } }

-- The simple invisible shapes that players stand on: shape, size and place. Cylinders are upright.
ShibuyaData.Solids = {
	Tower = {
		{ "Cylinder", V(7.1, 3, 7.1), CF(0, -1.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	TowerB = {
		{ "Cylinder", V(5.9, 3, 5.9), CF(0, -1.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	TowerTall = {
		{ "Cylinder", V(6.4, 9, 6.4), CF(0, -4.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Lantern = {
		{ "Ball", V(10, 10, 10), CF(0, -5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Globe = {
		{ "Ball", V(8.8, 8.8, 8.8), CF(0, -4.4, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Capsule = {
		{ "Ball", V(13.2, 13.2, 13.2), CF(0, -6.6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Clock = {
		{ "Cylinder", V(7.2, 1.5, 7.2), CF(0, -0.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Tree = {
		{ "Ball", V(9.26, 9.26, 9.26), CF(0, -4.63, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	TreeB = {
		{ "Ball", V(8.08, 8.08, 8.08), CF(0, -4.04, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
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
	Gate = {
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
		{ "Cylinder", V(5.04, 3, 5.04), CF(-0.7, -1.5, 5.8, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Cylinder", V(4.75, 3, 4.75), CF(0.9, -0.1, 1.9, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Cylinder", V(4.85, 3, 4.85), CF(-0.6, 1.3, -2, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Cylinder", V(5.24, 3, 5.24), CF(0.6, 2.7, -5.9, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Bus = {
		{ "Block", V(5, 1.6, 20.3), CF(0, -0.8, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Escalator = {
		{ "Block", V(5, 1.6, 12), CF(0, -2.75, 5.77, 1, 0, 0, 0, 0.93979, 0.34174, 0, -0.34174, 0.93979) },
		{ "Block", V(5, 1.6, 12), CF(0, -6.75, -5.23, 1, 0, 0, 0, 0.93979, 0.34174, 0, -0.34174, 0.93979) },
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
	PegSign = {
		{ "Cylinder", V(6.4, 60, 6.4), CF(6.6, -9, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Cylinder", V(6.4, 1.4, 6.4), CF(-0.2, -0.7, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	PegDisc = {
		{ "Cylinder", V(6.8, 56, 6.8), CF(6.8, -8, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Cylinder", V(6.5, 1.4, 6.5), CF(0, -0.7, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Lights = {
		{ "Block", V(2, 56, 2), CF(-7.8, -20, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(2, 56, 2), CF(7.8, -20, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Poles = {
		{ "Block", V(2.4, 55, 2.4), CF(-6.6, -16.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(2.4, 53.6, 2.4), CF(6.6, -17.2, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Station = {
		{ "Ball", V(27, 27, 27), CF(0, -11.5, -2.5, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Ball", V(8.8, 8.8, 8.8), CF(0, -4.5, 13.5, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Ball", V(8.8, 8.8, 8.8), CF(0, -4.5, -18.6, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
} :: { [string]: { any } }

-- The steps of each stage. The start, the station in the middle and the finish are the same in all.
ShibuyaData.Stages = {
	{ -- Stage 1
		{ Model = "Lantern", X = -26, Along = 4.9, Up = 1.02, Turn = -0.127, Scale = 1.05, Pitch = 0.075, Roll = -0.092 },
		{ Model = "Lights", X = -28, Along = 17.81, Up = 0.81, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = -28, Along = 32.81, Up = 0.81, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = -28, Along = 55.41, Up = 0.81, Turn = 0, Scale = 1.2 },
		{ Model = "Tower", X = -28, Along = 77.15, Up = 1.84, Turn = -0.181, Scale = 1.04, Pitch = -0.084, Roll = 0.07 },
		{ Model = "Tree", X = -28, Along = 90.14, Up = 2.33, Turn = 0.027, Scale = 1.11, Pitch = 0.056, Roll = -0.032 },
		{ Model = "Globe", X = -28, Along = 102.47, Up = 2.43, Turn = -0.054, Scale = 1.07, Pitch = 0.095, Roll = 0.021 },
		{ Model = "Capsule", X = -28, Along = 114.47, Up = 3.49, Turn = 0.158, Scale = 1.03, Pitch = 0.058, Roll = 0.104 },
		{ Model = "TowerB", X = -28.01, Along = 127.97, Up = 3.61, Turn = 0.156, Scale = 1.05, Pitch = 0.086, Roll = 0.101 },
		{ Model = "Tower", X = 0, Along = 7.5, Up = 1.24, Turn = -0.089, Scale = 1.04, Pitch = -0.061, Roll = -0.051 },
		{ Model = "PegSign", X = -4.4, Along = 19.17, Up = 2.56, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 4.4, Along = 27.17, Up = 3.51, Turn = 0, Scale = 1 },
		{ Model = "PegSign", X = -4.4, Along = 35.27, Up = 4.45, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 4.4, Along = 43.77, Up = 4.99, Turn = 0, Scale = 1 },
		{ Model = "Clock", X = 0, Along = 56.37, Up = 2.99, Turn = 0.194, Scale = 1.11, Pitch = 0.088, Roll = 0.021 },
		{ Model = "Capsule", X = 0, Along = 70.59, Up = 3.21, Turn = 0.082, Scale = 1.1, Pitch = -0.077, Roll = -0.044 },
		{ Model = "BoardB", X = 0.01, Along = 83.52, Up = 3.74, Turn = -0.059, Scale = 1.07, Pitch = -0.063, Roll = 0.043 },
		{ Model = "Lantern", X = 0, Along = 95.73, Up = 3.63, Turn = -0.081, Scale = 1.03, Pitch = 0.096, Roll = 0.034 },
		{ Model = "Tree", X = 0, Along = 108.4, Up = 3.39, Turn = 0.046, Scale = 1.07, Pitch = 0.062, Roll = 0.084 },
		{ Model = "Tower", X = -0.01, Along = 121.84, Up = 2.97, Turn = 0.005, Scale = 1.07, Pitch = -0.058, Roll = -0.093 },
		{ Model = "Clock", X = 13, Along = 5.4, Up = 1.16, Turn = -0.15, Scale = 1.08, Pitch = -0.081, Roll = -0.008 },
		{ Model = "Lantern", X = 22, Along = 14, Up = 2.32, Turn = 0.042, Scale = 1.04, Pitch = -0.102, Roll = -0.008 },
		{ Model = "Tower", X = 28, Along = 25.14, Up = 3.11, Turn = 0.127, Scale = 1.07, Pitch = 0.069, Roll = 0.038 },
		{ Model = "TowerTall", X = 28, Along = 32.5, Up = 9.41, Turn = 0, Scale = 1.2 },
		{ Model = "Escalator", X = 28, Along = 52.88, Up = 11.73, Turn = 0, Scale = 1 },
		{ Model = "Capsule", X = 28, Along = 75.98, Up = 3.69, Turn = -0.173, Scale = 1.12, Pitch = 0.082, Roll = -0.032 },
		{ Model = "Board", X = 28.01, Along = 90.11, Up = 3.03, Turn = -0.094, Scale = 1.13, Pitch = 0.072, Roll = 0.066 },
		{ Model = "Globe", X = 28.01, Along = 102.79, Up = 3.89, Turn = -0.012, Scale = 1.07, Pitch = 0.072, Roll = 0.086 },
		{ Model = "Lantern", X = 27.99, Along = 114.87, Up = 3.85, Turn = -0.055, Scale = 1, Pitch = 0.075, Roll = 0.062 },
		{ Model = "TowerB", X = 27.99, Along = 127.15, Up = 4.07, Turn = -0.095, Scale = 1.06, Pitch = 0.059, Roll = 0.013 },
		{ Model = "RunLong", X = -23.5, Along = 167.55, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Clock", X = -28, Along = 183.35, Up = 4.5, Turn = 0, Scale = 1.12 },
		{ Model = "Gate", X = -29.19, Along = 201.79, Up = 4.54, Turn = 0.131, Scale = 1.06, Pitch = 0.058 },
		{ Model = "Lantern", X = -28.06, Along = 219.36, Up = 4.89, Turn = -0.058, Scale = 1.08, Pitch = -0.077, Roll = -0.016 },
		{ Model = "Globe", X = -27.02, Along = 232.01, Up = 4.9, Turn = -0.115, Scale = 1.06, Pitch = 0.099, Roll = 0.004 },
		{ Model = "Gate", X = -20.76, Along = 247.27, Up = 5.78, Turn = 0.174, Scale = 1.08, Pitch = 0.078 },
		{ Model = "TowerB", X = -18.23, Along = 264.55, Up = 6.66, Turn = -0.118, Scale = 1.1, Pitch = -0.071, Roll = 0.057 },
		{ Model = "Clock", X = 0, Along = 178, Up = 4.5, Turn = -0.123, Scale = 1.02, Pitch = 0.104, Roll = 0.053 },
		{ Model = "RunScreen", X = 4.5, Along = 187.9, Up = 4.5, Turn = 0, Scale = 1 },
		{ Model = "RunGlass", X = -5.3, Along = 199.5, Up = 5.9, Turn = 3.142, Scale = 1 },
		{ Model = "RunScreen", X = 5.3, Along = 211.1, Up = 7.3, Turn = 0, Scale = 1 },
		{ Model = "Clock", X = 0, Along = 227.8, Up = 6.9, Turn = 0, Scale = 1.42 },
		{ Model = "BoardB", X = 0, Along = 242.82, Up = 6.5, Turn = 0.179, Scale = 1.12, Pitch = 0.08, Roll = -0.008 },
		{ Model = "Tree", X = 0, Along = 254.96, Up = 7.07, Turn = 0.118, Scale = 1.08, Pitch = -0.094, Roll = 0.097 },
		{ Model = "Tower", X = -0.01, Along = 267.59, Up = 6.5, Turn = -0.098, Scale = 1.08, Pitch = 0.082, Roll = 0.05 },
		{ Model = "Capsule", X = 25.91, Along = 164.55, Up = 5.8, Turn = 0.011, Scale = 1.12, Pitch = 0.076, Roll = -0.073 },
		{ Model = "TreeB", X = 25.09, Along = 177.15, Up = 5.71, Turn = 0.086, Scale = 1.09, Pitch = 0.061, Roll = 0.042 },
		{ Model = "Lantern", X = 26.57, Along = 189.16, Up = 6.85, Turn = -0.136, Scale = 1.06, Pitch = 0.079, Roll = -0.018 },
		{ Model = "Globe", X = 24.57, Along = 200.9, Up = 7.23, Turn = 0.025, Scale = 1.08, Pitch = -0.076, Roll = -0.079 },
		{ Model = "Capsule", X = 22.57, Along = 213.39, Up = 7.06, Turn = 0.191, Scale = 1.05, Pitch = 0.061, Roll = -0.01 },
		{ Model = "Tower", X = 20.55, Along = 226.48, Up = 7.04, Turn = 0.197, Scale = 1.13, Pitch = 0.095, Roll = -0.094 },
		{ Model = "Globe", X = 19.04, Along = 239.13, Up = 7.7, Turn = -0.196, Scale = 1.06, Pitch = -0.062, Roll = -0.062 },
		{ Model = "Clock", X = 16.77, Along = 251.97, Up = 7.66, Turn = 0.193, Scale = 1.06, Pitch = -0.072, Roll = 0.038 },
		{ Model = "Tree", X = 15.64, Along = 264.23, Up = 7.61, Turn = -0.022, Scale = 1.04, Pitch = -0.097, Roll = -0.071 },
		{ Model = "Train", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Train", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Train", X = -15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Train", X = 15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 2
		{ Model = "Tower", X = -26, Along = 6.4, Up = 0.3, Turn = 0.015, Scale = 1.09, Pitch = 0.117, Roll = 0.09 },
		{ Model = "RunScreen", X = -32.5, Along = 16.44, Up = 0.3, Turn = 3.142, Scale = 1 },
		{ Model = "RunGlass", X = -22.7, Along = 28.04, Up = 1.7, Turn = 0, Scale = 1 },
		{ Model = "RunScreen", X = -33.3, Along = 39.64, Up = 3.1, Turn = 3.142, Scale = 1 },
		{ Model = "Clock", X = -28, Along = 56.24, Up = 2.7, Turn = 0, Scale = 1.42 },
		{ Model = "Train", X = -27.58, Along = 74.36, Up = 3.1, Turn = -0.028, Scale = 0.99, Pitch = -0.074 },
		{ Model = "Lantern", X = -30.66, Along = 90.14, Up = 4.14, Turn = 0.11, Scale = 1.07, Pitch = -0.084, Roll = 0.122 },
		{ Model = "Globe", X = -27.95, Along = 102.48, Up = 5.68, Turn = 0.056, Scale = 1.12, Pitch = 0.068, Roll = 0.006 },
		{ Model = "Clock", X = -27.98, Along = 114.98, Up = 5.2, Turn = -0.139, Scale = 1.04, Pitch = -0.07, Roll = 0.049 },
		{ Model = "Tower", X = -27.99, Along = 128.07, Up = 4.36, Turn = 0.029, Scale = 1.01, Pitch = 0.075, Roll = 0.104 },
		{ Model = "Tower", X = 0, Along = 7.9, Up = 0.49, Turn = -0.193, Scale = 1.02, Pitch = 0.091, Roll = -0.106 },
		{ Model = "TowerTall", X = 0, Along = 15.12, Up = 6.79, Turn = 0, Scale = 1.2 },
		{ Model = "Escalator", X = 0, Along = 35.6, Up = 9.12, Turn = 0, Scale = 1 },
		{ Model = "Lantern", X = 0, Along = 58.1, Up = 1.07, Turn = 0.123, Scale = 1.11, Pitch = 0.102, Roll = -0.011 },
		{ Model = "Clock", X = 0, Along = 71.78, Up = 1.95, Turn = -0.076, Scale = 0.99, Pitch = 0.074, Roll = 0.117 },
		{ Model = "Tree", X = 0, Along = 84.69, Up = 3.07, Turn = -0.1, Scale = 1.07, Pitch = -0.083, Roll = 0.064 },
		{ Model = "Gate", X = -0.01, Along = 102.9, Up = 3.48, Turn = 0.16, Scale = 1.1, Pitch = 0.111 },
		{ Model = "Tower", X = -0.56, Along = 121.41, Up = 3.65, Turn = -0.056, Scale = 1.11, Pitch = -0.081, Roll = -0.107 },
		{ Model = "Tree", X = 13, Along = 4.8, Up = 1.08, Turn = -0.056, Scale = 1.03, Pitch = 0.097, Roll = -0.021 },
		{ Model = "Clock", X = 22.01, Along = 13.72, Up = 0.92, Turn = -0.078, Scale = 1.05, Pitch = 0.069, Roll = -0.032 },
		{ Model = "Lantern", X = 28, Along = 24.95, Up = 1.26, Turn = -0.043, Scale = 0.99, Pitch = 0.101, Roll = -0.051 },
		{ Model = "Lights", X = 28, Along = 37.69, Up = 1.06, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = 28, Along = 52.69, Up = 1.06, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = 28, Along = 75.39, Up = 1.06, Turn = 0, Scale = 1.2 },
		{ Model = "Tower", X = 28, Along = 97.73, Up = 2.31, Turn = -0.016, Scale = 1.07, Pitch = 0.089, Roll = 0.028 },
		{ Model = "Train", X = 28, Along = 114.32, Up = 3.84, Turn = -0.148, Scale = 1, Pitch = 0.076 },
		{ Model = "Globe", X = 28.39, Along = 129.57, Up = 4.54, Turn = 0.144, Scale = 0.99, Pitch = 0.064, Roll = 0.115 },
		{ Model = "PegSign", X = -23.6, Along = 162.95, Up = 4.94, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = -32.4, Along = 171.85, Up = 5.85, Turn = 3.142, Scale = 1 },
		{ Model = "PegSign", X = -23.6, Along = 180.25, Up = 6.7, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = -32.4, Along = 189.15, Up = 7.46, Turn = 3.142, Scale = 1 },
		{ Model = "Clock", X = -28, Along = 201.55, Up = 5.46, Turn = -0.169, Scale = 1.03, Pitch = -0.102, Roll = -0.023 },
		{ Model = "Lantern", X = -25.3, Along = 214.01, Up = 6.06, Turn = -0.14, Scale = 1.08, Pitch = -0.093, Roll = 0.047 },
		{ Model = "Capsule", X = -22.61, Along = 226.76, Up = 6.29, Turn = -0.092, Scale = 1.06, Pitch = -0.094, Roll = 0.085 },
		{ Model = "Globe", X = -20.6, Along = 239.73, Up = 6.38, Turn = 0.203, Scale = 1.13, Pitch = 0.118, Roll = -0.03 },
		{ Model = "Tree", X = -17.55, Along = 251.87, Up = 6.63, Turn = 0.028, Scale = 1.04, Pitch = -0.115, Roll = 0.036 },
		{ Model = "TowerB", X = -16.03, Along = 264.18, Up = 6.93, Turn = -0.018, Scale = 1.06, Pitch = 0.113, Roll = -0.094 },
		{ Model = "Clock", X = 0, Along = 178.7, Up = 4.5, Turn = 0.118, Scale = 1.11, Pitch = 0.117, Roll = -0.022 },
		{ Model = "RunLong", X = -4.5, Along = 195.49, Up = 4.5, Turn = 3.142, Scale = 1 },
		{ Model = "Clock", X = 0, Along = 211.51, Up = 5, Turn = 0, Scale = 1.12 },
		{ Model = "Tower", X = 0, Along = 226.05, Up = 5.26, Turn = 0.199, Scale = 1.06, Pitch = -0.091, Roll = 0.045 },
		{ Model = "TowerB", X = 0, Along = 238.5, Up = 5.49, Turn = -0.111, Scale = 1.04, Pitch = -0.069, Roll = 0.015 },
		{ Model = "Board", X = 0, Along = 251.54, Up = 6.16, Turn = -0.024, Scale = 1.11, Pitch = -0.102, Roll = 0.097 },
		{ Model = "Tree", X = 0, Along = 264.38, Up = 6.61, Turn = -0.181, Scale = 0.99, Pitch = -0.075, Roll = -0.106 },
		{ Model = "Stairs", X = 28, Along = 170.25, Up = 4, Turn = 0, Scale = 1.05 },
		{ Model = "TowerTall", X = 28, Along = 182.95, Up = 14.41, Turn = 0, Scale = 1.25 },
		{ Model = "Poles", X = 28, Along = 188.28, Up = 14.41, Turn = 0, Scale = 1 },
		{ Model = "Poles", X = 28, Along = 222.67, Up = 6.61, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = 28, Along = 234.18, Up = 5.91, Turn = 0, Scale = 1.15 },
		{ Model = "Globe", X = 21.25, Along = 252.83, Up = 5.98, Turn = 0.057, Scale = 1.06, Pitch = 0.107 },
		{ Model = "Board", X = 17.88, Along = 265.11, Up = 5.92, Turn = -0.144, Scale = 1, Pitch = 0.106, Roll = -0.04 },
		{ Model = "Train", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Train", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Train", X = -15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Train", X = 15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 3
		{ Model = "Clock", X = -26, Along = 6.5, Up = 1.1, Turn = -0.215, Scale = 1.08, Pitch = 0.1, Roll = 0.047 },
		{ Model = "PegSign", X = -23.6, Along = 19.2, Up = 2.28, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = -32.4, Along = 28.4, Up = 3.43, Turn = 3.142, Scale = 1 },
		{ Model = "PegSign", X = -23.6, Along = 37.3, Up = 4.22, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = -32.4, Along = 46.1, Up = 4.88, Turn = 3.142, Scale = 1 },
		{ Model = "Capsule", X = -28, Along = 58.7, Up = 3.09, Turn = -0.116, Scale = 1.06, Pitch = -0.111, Roll = -0.109 },
		{ Model = "Gate", X = -28, Along = 77.39, Up = 2.08, Turn = 0.068, Scale = 1.05, Pitch = -0.12 },
		{ Model = "Tower", X = -28, Along = 96.1, Up = 1.77, Turn = 0, Scale = 1.12 },
		{ Model = "TowerTall", X = -28, Along = 103.63, Up = 8.07, Turn = 0, Scale = 1.2 },
		{ Model = "Bus", X = -28, Along = 124.41, Up = 4.07, Turn = 0, Scale = 1 },
		{ Model = "Clock", X = 0, Along = 8.7, Up = 0.14, Turn = -0.148, Scale = 1.05, Pitch = -0.139, Roll = 0.086 },
		{ Model = "Lights", X = 0, Along = 22.12, Up = 0.14, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = 0, Along = 37.12, Up = 0.14, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = 0, Along = 59.82, Up = 0.14, Turn = 0, Scale = 1.2 },
		{ Model = "Lantern", X = 0, Along = 81.36, Up = 0.42, Turn = -0.044, Scale = 0.98, Pitch = 0.09, Roll = 0.076 },
		{ Model = "Board", X = 0.03, Along = 94.48, Up = 1.37, Turn = 0.098, Scale = 1.02, Pitch = 0.121, Roll = 0.1 },
		{ Model = "TreeB", X = -1.4, Along = 107.33, Up = 2.95, Turn = -0.181, Scale = 1.06, Pitch = 0.106, Roll = -0.094 },
		{ Model = "Clock", X = 0.2, Along = 120.28, Up = 3.04, Turn = -0.063, Scale = 0.98, Pitch = 0.097, Roll = 0.017 },
		{ Model = "Lantern", X = 13, Along = 6.2, Up = 1.04, Turn = 0.182, Scale = 1.11, Pitch = 0.092, Roll = 0.12 },
		{ Model = "Tower", X = 21.97, Along = 15.56, Up = 1.31, Turn = 0.058, Scale = 1.06, Pitch = -0.078, Roll = -0.015 },
		{ Model = "Clock", X = 28, Along = 27.9, Up = 2.28, Turn = 0.04, Scale = 1.06, Pitch = -0.082, Roll = -0.067 },
		{ Model = "RunGlass", X = 23.5, Along = 37.95, Up = 2.28, Turn = 3.142, Scale = 1 },
		{ Model = "RunScreen", X = 33.3, Along = 49.55, Up = 3.68, Turn = 0, Scale = 1 },
		{ Model = "RunGlass", X = 22.7, Along = 61.15, Up = 5.08, Turn = 3.142, Scale = 1 },
		{ Model = "Clock", X = 28, Along = 77.85, Up = 4.68, Turn = 0, Scale = 1.42 },
		{ Model = "Tree", X = 28, Along = 92.76, Up = 4.14, Turn = -0.212, Scale = 1.08, Pitch = -0.091, Roll = -0.117 },
		{ Model = "Gate", X = 28.01, Along = 111, Up = 3.01, Turn = 0.159, Scale = 1.1, Pitch = -0.118 },
		{ Model = "Board", X = 27.45, Along = 129.72, Up = 3.2, Turn = -0.185, Scale = 1.04, Pitch = -0.115, Roll = 0.11 },
		{ Model = "RunLong", X = -23.5, Along = 168.1, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Clock", X = -28, Along = 184.45, Up = 4.5, Turn = 0, Scale = 1.12 },
		{ Model = "Train", X = -25.75, Along = 201.19, Up = 4.89, Turn = 0.148, Scale = 1, Pitch = 0.099 },
		{ Model = "Tree", X = -24.14, Along = 217.08, Up = 6.33, Turn = -0.176, Scale = 1.07, Pitch = 0.085, Roll = 0.066 },
		{ Model = "Lantern", X = -21.74, Along = 229.62, Up = 6.33, Turn = 0.014, Scale = 1.04, Pitch = -0.133, Roll = 0.005 },
		{ Model = "Board", X = -18.12, Along = 241.55, Up = 6.71, Turn = 0.057, Scale = 1.04, Pitch = -0.114, Roll = -0.136 },
		{ Model = "Globe", X = -16.31, Along = 254.56, Up = 6.86, Turn = 0.016, Scale = 1.1, Pitch = 0.137, Roll = 0.015 },
		{ Model = "Lantern", X = -15.41, Along = 266.94, Up = 7.38, Turn = 0.154, Scale = 1.04, Pitch = 0.085, Roll = -0.067 },
		{ Model = "PegSign", X = -4.4, Along = 176.9, Up = 4.67, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 4.4, Along = 185.5, Up = 5.67, Turn = 0, Scale = 1 },
		{ Model = "PegSign", X = -4.4, Along = 194.7, Up = 6.3, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 4.4, Along = 203.3, Up = 7.13, Turn = 0, Scale = 1 },
		{ Model = "Lantern", X = 0, Along = 215.4, Up = 5.34, Turn = 0.172, Scale = 1.03, Pitch = -0.079, Roll = 0.079 },
		{ Model = "Board", X = -0.01, Along = 229.41, Up = 5.29, Turn = -0.136, Scale = 1.07, Pitch = 0.092, Roll = -0.095 },
		{ Model = "Tree", X = -0.01, Along = 242.22, Up = 6.37, Turn = -0.159, Scale = 1.1, Pitch = -0.122, Roll = -0.112 },
		{ Model = "Gate", X = 0.01, Along = 260.08, Up = 6.97, Turn = 0.038, Scale = 1.07, Pitch = 0.129 },
		{ Model = "Clock", X = 28, Along = 165.55, Up = 4.8, Turn = -0.09, Scale = 1.05, Pitch = -0.112, Roll = -0.006 },
		{ Model = "TowerTall", X = 28, Along = 172.96, Up = 11.1, Turn = 0, Scale = 1.2 },
		{ Model = "Escalator", X = 28, Along = 193.94, Up = 13.43, Turn = 0, Scale = 1 },
		{ Model = "Lantern", X = 28, Along = 216.74, Up = 5.37, Turn = -0.125, Scale = 1.07, Pitch = -0.09, Roll = -0.12 },
		{ Model = "Tower", X = 24.64, Along = 229.76, Up = 6.04, Turn = -0.024, Scale = 1.04, Pitch = 0.091, Roll = 0.033 },
		{ Model = "Gate", X = 19.57, Along = 247.34, Up = 6.67, Turn = 0.037, Scale = 1.03, Pitch = 0.112 },
		{ Model = "Globe", X = 16.91, Along = 264.27, Up = 7.24, Turn = 0.049, Scale = 0.99, Pitch = 0.08, Roll = 0.042 },
		{ Model = "Train", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Train", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Train", X = -15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Train", X = 15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 4
		{ Model = "Globe", X = -26, Along = 6.2, Up = 0.89, Turn = -0.131, Scale = 1.03, Pitch = 0.09, Roll = -0.019 },
		{ Model = "Stairs", X = -28, Along = 24.68, Up = 0.68, Turn = 0, Scale = 1.05 },
		{ Model = "Capsule", X = -28, Along = 45.29, Up = 3.81, Turn = 0.009, Scale = 1.09, Pitch = 0.142, Roll = -0.115 },
		{ Model = "Lantern", X = -28, Along = 59.13, Up = 4.11, Turn = 0.081, Scale = 1.08, Pitch = 0.093, Roll = 0.094 },
		{ Model = "Train", X = -29.8, Along = 76.21, Up = 5.14, Turn = -0.172, Scale = 0.99, Pitch = -0.091 },
		{ Model = "Board", X = -26.08, Along = 93.11, Up = 3.42, Turn = 0.161, Scale = 1.08, Pitch = 0.136, Roll = -0.153 },
		{ Model = "Globe", X = -27.5, Along = 106.65, Up = 3.37, Turn = 0.07, Scale = 1.01, Pitch = 0.114, Roll = 0.065 },
		{ Model = "Train", X = -27.76, Along = 123.7, Up = 4.68, Turn = -0.116, Scale = 1.1, Pitch = 0.098 },
		{ Model = "Tree", X = 0, Along = 8.1, Up = 0.84, Turn = 0.066, Scale = 0.98, Pitch = -0.088, Roll = -0.122 },
		{ Model = "RunGlass", X = -4.5, Along = 17.27, Up = 0.65, Turn = 3.142, Scale = 1 },
		{ Model = "RunScreen", X = 5.3, Along = 28.87, Up = 2.04, Turn = 0, Scale = 1 },
		{ Model = "RunGlass", X = -5.3, Along = 40.47, Up = 3.44, Turn = 3.142, Scale = 1 },
		{ Model = "Clock", X = 0, Along = 57.17, Up = 3.04, Turn = 0, Scale = 1.42 },
		{ Model = "Train", X = 0, Along = 76.19, Up = 4.45, Turn = -0.097, Scale = 1, Pitch = 0.132 },
		{ Model = "Lantern", X = 0.39, Along = 93.37, Up = 4.54, Turn = 0.105, Scale = 1.01, Pitch = 0.118, Roll = 0.058 },
		{ Model = "Globe", X = 0.19, Along = 105.98, Up = 4.87, Turn = 0.018, Scale = 1.04, Pitch = 0.129, Roll = 0.057 },
		{ Model = "Board", X = 0.09, Along = 118.8, Up = 4.09, Turn = 0.119, Scale = 1.01, Pitch = 0.087, Roll = 0.135 },
		{ Model = "Tree", X = 13, Along = 5.8, Up = 1.44, Turn = -0.195, Scale = 1.05, Pitch = -0.084, Roll = 0.033 },
		{ Model = "Globe", X = 21.99, Along = 14.34, Up = 1.63, Turn = 0.101, Scale = 1.06, Pitch = 0.122, Roll = -0.039 },
		{ Model = "Clock", X = 28, Along = 25.42, Up = 1.8, Turn = 0.073, Scale = 0.98, Pitch = 0.088, Roll = -0.092 },
		{ Model = "Stairs", X = 28, Along = 44.89, Up = 1.8, Turn = 0, Scale = 1.05 },
		{ Model = "TowerTall", X = 28, Along = 57.6, Up = 12.21, Turn = 0, Scale = 1.25 },
		{ Model = "Poles", X = 28, Along = 62.92, Up = 12.21, Turn = 0, Scale = 1 },
		{ Model = "Poles", X = 28, Along = 99.09, Up = 4.41, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = 28, Along = 110.62, Up = 3.71, Turn = 0, Scale = 1.15 },
		{ Model = "Lantern", X = 28, Along = 131.28, Up = 3.49, Turn = -0.165, Scale = 0.97, Pitch = -0.095, Roll = -0.091 },
		{ Model = "Lights", X = -28, Along = 164.65, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = -28, Along = 179.65, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = -28, Along = 202.35, Up = 4, Turn = 0, Scale = 1.2 },
		{ Model = "Globe", X = -25.3, Along = 224.39, Up = 5.28, Turn = -0.091, Scale = 1.1, Pitch = 0.145, Roll = 0.041 },
		{ Model = "Capsule", X = -22.61, Along = 238.56, Up = 5.94, Turn = 0.132, Scale = 1.05, Pitch = -0.101, Roll = -0.029 },
		{ Model = "BoardB", X = -18.55, Along = 251.53, Up = 5.89, Turn = -0.082, Scale = 1.04, Pitch = -0.138, Roll = 0.134 },
		{ Model = "Clock", X = -16.52, Along = 265.06, Up = 6.19, Turn = 0.085, Scale = 1.04, Pitch = 0.09, Roll = -0.148 },
		{ Model = "PegSign", X = 4.4, Along = 177, Up = 4.6, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = -4.4, Along = 186, Up = 5.44, Turn = 3.142, Scale = 1 },
		{ Model = "PegSign", X = 4.4, Along = 194.9, Up = 6.51, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = -4.4, Along = 203.7, Up = 7.19, Turn = 3.142, Scale = 1 },
		{ Model = "Clock", X = 0, Along = 216.9, Up = 5.19, Turn = 0.118, Scale = 1.07, Pitch = -0.119, Roll = 0.05 },
		{ Model = "Lantern", X = 0, Along = 230.37, Up = 5.5, Turn = 0.116, Scale = 0.97, Pitch = -0.102, Roll = 0.143 },
		{ Model = "Gate", X = -0.01, Along = 248.12, Up = 6.87, Turn = 0.117, Scale = 0.98, Pitch = 0.136 },
		{ Model = "TowerB", X = -0.37, Along = 266.42, Up = 7.36, Turn = -0.175, Scale = 1.05, Pitch = 0.107, Roll = 0.088 },
		{ Model = "RunScreen", X = 32.5, Along = 161.25, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "RunGlass", X = 22.7, Along = 172.85, Up = 5.4, Turn = 3.142, Scale = 1 },
		{ Model = "RunScreen", X = 33.3, Along = 184.45, Up = 6.8, Turn = 0, Scale = 1 },
		{ Model = "Clock", X = 28, Along = 201.15, Up = 6.4, Turn = 0, Scale = 1.42 },
		{ Model = "Gate", X = 25.3, Along = 221.16, Up = 5.42, Turn = -0.123, Scale = 1.09, Pitch = -0.148 },
		{ Model = "Tree", X = 23.24, Along = 238.72, Up = 4.98, Turn = 0.102, Scale = 1.03, Pitch = 0.115, Roll = 0.021 },
		{ Model = "Lantern", X = 18.87, Along = 251.36, Up = 5.67, Turn = 0.008, Scale = 1.09, Pitch = -0.157, Roll = 0.153 },
		{ Model = "Globe", X = 16.67, Along = 264.43, Up = 6.75, Turn = -0.029, Scale = 1.02, Pitch = -0.079 },
		{ Model = "Train", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Train", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Train", X = -15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Train", X = 15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 5
		{ Model = "Clock", X = -26, Along = 7, Up = 0.92, Turn = -0.07, Scale = 0.95, Pitch = -0.127, Roll = 0.146 },
		{ Model = "TowerTall", X = -28, Along = 13.8, Up = 7.22, Turn = 0, Scale = 1.2 },
		{ Model = "Escalator", X = -28, Along = 35.48, Up = 9.54, Turn = 0, Scale = 1 },
		{ Model = "Capsule", X = -28, Along = 59.38, Up = 1.47, Turn = 0.035, Scale = 1.01, Pitch = -0.154, Roll = -0.076 },
		{ Model = "BoardB", X = -29.35, Along = 73.28, Up = 1.74, Turn = 0.087, Scale = 1.08, Pitch = -0.113, Roll = 0.119 },
		{ Model = "Board", X = -29.38, Along = 87.42, Up = 3.18, Turn = -0.124, Scale = 1.03, Pitch = 0.097, Roll = 0.022 },
		{ Model = "Lantern", X = -26.26, Along = 100.7, Up = 3.61, Turn = -0.132, Scale = 1.08, Pitch = 0.13, Roll = 0.043 },
		{ Model = "Globe", X = -27.13, Along = 114.09, Up = 4.29, Turn = 0.194, Scale = 1.05, Pitch = -0.097, Roll = 0.169 },
		{ Model = "Tower", X = -27.58, Along = 127.88, Up = 3.69, Turn = 0.151, Scale = 0.96, Pitch = 0.165, Roll = -0.121 },
		{ Model = "Globe", X = 0, Along = 8, Up = 0.33, Turn = 0.108, Scale = 0.98, Pitch = -0.133, Roll = -0.154 },
		{ Model = "PegSign", X = 4.4, Along = 19.52, Up = 0.92, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = -4.4, Along = 29.23, Up = 1.92, Turn = 3.142, Scale = 1 },
		{ Model = "PegSign", X = 4.4, Along = 38.92, Up = 2.78, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = -4.4, Along = 48.12, Up = 3.79, Turn = 3.142, Scale = 1 },
		{ Model = "Clock", X = 0, Along = 61.42, Up = 1.79, Turn = -0.162, Scale = 1.06, Pitch = 0.116, Roll = 0.07 },
		{ Model = "Lantern", X = 0, Along = 75.58, Up = 2.61, Turn = -0.174, Scale = 0.98, Pitch = -0.087, Roll = -0.159 },
		{ Model = "Train", X = 2.52, Along = 92.64, Up = 4.2, Turn = -0.016, Scale = 1.04, Pitch = 0.13 },
		{ Model = "BoardB", X = 2.07, Along = 109.9, Up = 3.96, Turn = -0.084, Scale = 0.99, Pitch = -0.095, Roll = -0.036 },
		{ Model = "Lantern", X = -1.56, Along = 122.98, Up = 4.96, Turn = 0.061, Scale = 1.06, Pitch = 0.109, Roll = 0.121 },
		{ Model = "Tower", X = 13, Along = 7.1, Up = 0.32, Turn = -0.053, Scale = 1.06, Pitch = 0.102, Roll = -0.078 },
		{ Model = "Lantern", X = 22, Along = 16.83, Up = 1.26, Turn = -0.043, Scale = 1.02, Pitch = 0.088, Roll = -0.117 },
		{ Model = "Clock", X = 28, Along = 28.86, Up = 1.41, Turn = -0.144, Scale = 0.96, Pitch = -0.102, Roll = -0.128 },
		{ Model = "RunLong", X = 23.5, Along = 46, Up = 1.41, Turn = 3.142, Scale = 1 },
		{ Model = "Clock", X = 28, Along = 62.89, Up = 1.91, Turn = 0, Scale = 1.12 },
		{ Model = "Tower", X = 28, Along = 77.23, Up = 3.28, Turn = 0.028, Scale = 0.99, Pitch = -0.154, Roll = 0.057 },
		{ Model = "Stairs", X = 28, Along = 96.84, Up = 3.28, Turn = 0, Scale = 1.05 },
		{ Model = "Globe", X = 28, Along = 116.45, Up = 6.4, Turn = -0.028, Scale = 1.08, Pitch = -0.126, Roll = 0.092 },
		{ Model = "Clock", X = 27.99, Along = 130.64, Up = 5.54, Turn = 0.066, Scale = 0.98, Pitch = 0.125, Roll = -0.165 },
		{ Model = "RunGlass", X = -23.5, Along = 161.25, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "RunScreen", X = -33.3, Along = 172.85, Up = 5.4, Turn = 3.142, Scale = 1 },
		{ Model = "RunGlass", X = -22.7, Along = 184.45, Up = 6.8, Turn = 0, Scale = 1 },
		{ Model = "Clock", X = -28, Along = 201.15, Up = 6.4, Turn = 0, Scale = 1.42 },
		{ Model = "Lantern", X = -25.3, Along = 216.36, Up = 7.31, Turn = 0.108, Scale = 0.99, Pitch = 0.139, Roll = -0.09 },
		{ Model = "Gate", X = -22.59, Along = 233.21, Up = 6, Turn = 0.189, Scale = 0.95, Pitch = -0.134 },
		{ Model = "Tree", X = -19.11, Along = 250.44, Up = 5.99, Turn = 0.01, Scale = 1.02, Pitch = -0.089, Roll = -0.035 },
		{ Model = "Tower", X = -16.8, Along = 264.1, Up = 6.98, Turn = 0.02, Scale = 0.97, Pitch = 0.09, Roll = -0.16 },
		{ Model = "Clock", X = 0, Along = 179.5, Up = 4.5, Turn = 0.186, Scale = 1.06, Pitch = -0.137, Roll = 0.025 },
		{ Model = "Lights", X = 0, Along = 192.94, Up = 4.5, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = 0, Along = 207.94, Up = 4.5, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = 0, Along = 230.63, Up = 4.5, Turn = 0, Scale = 1.2 },
		{ Model = "BoardB", X = 0, Along = 253.57, Up = 5.89, Turn = -0.005, Scale = 1.07, Pitch = 0.151, Roll = -0.038 },
		{ Model = "Tower", X = 0, Along = 266.99, Up = 5.97, Turn = -0.105, Scale = 0.96, Pitch = -0.157, Roll = 0.006 },
		{ Model = "PegSign", X = 32.4, Along = 164.15, Up = 4.9, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = 23.6, Along = 173.95, Up = 6.24, Turn = 3.142, Scale = 1 },
		{ Model = "PegSign", X = 32.4, Along = 183.65, Up = 7.42, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = 23.6, Along = 193.55, Up = 8.75, Turn = 3.142, Scale = 1 },
		{ Model = "Clock", X = 28, Along = 206.85, Up = 6.75, Turn = 0.121, Scale = 1.03, Pitch = -0.122, Roll = 0.155 },
		{ Model = "Globe", X = 25.3, Along = 220.3, Up = 6.73, Turn = -0.106, Scale = 1.07, Pitch = -0.131, Roll = -0.143 },
		{ Model = "Train", X = 22.62, Along = 237.44, Up = 7.54, Turn = 0.183, Scale = 1.01, Pitch = 0.11 },
		{ Model = "TreeB", X = 18.07, Along = 252.75, Up = 7.94, Turn = 0.074, Scale = 1, Pitch = 0.113, Roll = 0.113 },
		{ Model = "Lantern", X = 16.27, Along = 265.76, Up = 7.34, Turn = 0.069, Scale = 0.99, Pitch = -0.097, Roll = 0.149 },
		{ Model = "Train", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Train", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Train", X = -15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Train", X = 15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 6
		{ Model = "Globe", X = -26, Along = 6.3, Up = 1.47, Turn = -0.068, Scale = 0.97, Pitch = 0.142, Roll = -0.028 },
		{ Model = "RunScreen", X = -32.5, Along = 15.37, Up = 1.28, Turn = 3.142, Scale = 1 },
		{ Model = "RunGlass", X = -22.7, Along = 26.96, Up = 2.68, Turn = 0, Scale = 1 },
		{ Model = "RunScreen", X = -33.3, Along = 38.56, Up = 4.08, Turn = 3.142, Scale = 1 },
		{ Model = "RunGlass", X = -22.7, Along = 50.16, Up = 5.48, Turn = 0, Scale = 1 },
		{ Model = "Clock", X = -28, Along = 66.77, Up = 4.88, Turn = 0, Scale = 1.42 },
		{ Model = "Train", X = -27.51, Along = 86.28, Up = 4.93, Turn = -0.155, Scale = 0.99, Pitch = -0.147 },
		{ Model = "TowerB", X = -29.5, Along = 103.04, Up = 5.74, Turn = 0.131, Scale = 0.98, Pitch = -0.099, Roll = -0.126 },
		{ Model = "Lantern", X = -26.16, Along = 116.04, Up = 6.67, Turn = 0.099, Scale = 1.02, Pitch = -0.096, Roll = 0.127 },
		{ Model = "Tower", X = -27.09, Along = 129.53, Up = 5.16, Turn = 0.199, Scale = 1.05, Pitch = -0.124, Roll = -0.112 },
		{ Model = "Tower", X = 0, Along = 9.6, Up = 0.05, Turn = -0.201, Scale = 1.01, Pitch = -0.19, Roll = -0.016 },
		{ Model = "RunLong", X = 4.5, Along = 27.08, Up = 0.05, Turn = 0, Scale = 1 },
		{ Model = "Clock", X = 0, Along = 44.29, Up = 0.55, Turn = 0, Scale = 1.12 },
		{ Model = "Globe", X = 0, Along = 58.63, Up = 1.56, Turn = -0.177, Scale = 1.02, Pitch = -0.181, Roll = -0.143 },
		{ Model = "Gate", X = 0.02, Along = 75.95, Up = 0.84, Turn = 0.055, Scale = 0.94, Pitch = -0.123 },
		{ Model = "TowerB", X = -0.23, Along = 94.08, Up = 0.56, Turn = -0.1, Scale = 1.04, Pitch = -0.183, Roll = 0.078 },
		{ Model = "Lantern", X = -0.12, Along = 107.14, Up = 1.36, Turn = -0.207, Scale = 1.05, Pitch = 0.108, Roll = 0.04 },
		{ Model = "Globe", X = -0.06, Along = 120.94, Up = 2.69, Turn = -0.044, Scale = 0.97, Pitch = 0.187, Roll = 0.164 },
		{ Model = "Clock", X = 13, Along = 7.8, Up = 1.2, Turn = -0.024, Scale = 1.01, Pitch = 0.117, Roll = -0.162 },
		{ Model = "Lantern", X = 22, Along = 18.09, Up = 2.62, Turn = -0.132, Scale = 0.99, Pitch = -0.127, Roll = -0.123 },
		{ Model = "Tree", X = 28, Along = 29.38, Up = 3.66, Turn = -0.142, Scale = 0.97, Pitch = -0.178, Roll = 0.107 },
		{ Model = "Lights", X = 28, Along = 41.91, Up = 3.47, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = 28, Along = 56.91, Up = 3.47, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = 28, Along = 79.61, Up = 3.47, Turn = 0, Scale = 1.2 },
		{ Model = "Stairs", X = 28, Along = 107.55, Up = 3.47, Turn = 0, Scale = 1.05 },
		{ Model = "TreeB", X = 28, Along = 127.05, Up = 6.59, Turn = 0.208, Scale = 1.06, Pitch = 0.103, Roll = 0.017 },
		{ Model = "PegSign", X = -23.6, Along = 164.15, Up = 4.92, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = -32.4, Along = 173.75, Up = 5.64, Turn = 3.142, Scale = 1 },
		{ Model = "PegSign", X = -23.6, Along = 183.65, Up = 6.77, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = -32.4, Along = 193.95, Up = 7.69, Turn = 3.142, Scale = 1 },
		{ Model = "PegSign", X = -23.6, Along = 203.45, Up = 8.95, Turn = 0, Scale = 1 },
		{ Model = "Capsule", X = -28, Along = 216.85, Up = 7.14, Turn = 0.174, Scale = 0.98, Pitch = 0.163, Roll = 0.038 },
		{ Model = "Board", X = -24.64, Along = 230.62, Up = 6.55, Turn = 0.081, Scale = 0.94, Pitch = 0.181, Roll = 0.147 },
		{ Model = "Tree", X = -19.57, Along = 243.01, Up = 6.5, Turn = 0.149, Scale = 1.06, Pitch = -0.097, Roll = 0.102 },
		{ Model = "Train", X = -17.04, Along = 260.47, Up = 5.53, Turn = 0.052, Scale = 1.06, Pitch = -0.107 },
		{ Model = "Lantern", X = 0, Along = 178.8, Up = 4.7, Turn = -0.108, Scale = 1.01, Pitch = 0.182, Roll = -0.141 },
		{ Model = "RunScreen", X = -4.5, Along = 188.22, Up = 4.5, Turn = 3.142, Scale = 1 },
		{ Model = "RunGlass", X = 5.3, Along = 199.82, Up = 5.9, Turn = 0, Scale = 1 },
		{ Model = "RunScreen", X = -5.3, Along = 211.42, Up = 7.3, Turn = 3.142, Scale = 1 },
		{ Model = "RunGlass", X = 5.3, Along = 223.02, Up = 8.7, Turn = 0, Scale = 1 },
		{ Model = "Clock", X = 0, Along = 239.72, Up = 8.1, Turn = 0, Scale = 1.42 },
		{ Model = "TreeB", X = 0, Along = 254.43, Up = 8.37, Turn = -0.004, Scale = 0.98, Pitch = -0.114, Roll = -0.052 },
		{ Model = "Globe", X = 0.01, Along = 267.06, Up = 8.21, Turn = 0.124, Scale = 1.01, Pitch = -0.144, Roll = 0.09 },
		{ Model = "RunLong", X = 23.5, Along = 168.94, Up = 4, Turn = 3.142, Scale = 1 },
		{ Model = "Clock", X = 28, Along = 186.15, Up = 4.5, Turn = 0, Scale = 1.12 },
		{ Model = "Globe", X = 25.75, Along = 200.09, Up = 5.61, Turn = -0.063, Scale = 0.98, Pitch = -0.144, Roll = -0.037 },
		{ Model = "TowerB", X = 23.5, Along = 213.3, Up = 5.76, Turn = -0.06, Scale = 0.95, Pitch = -0.166, Roll = -0.015 },
		{ Model = "Tower", X = 21.25, Along = 226.61, Up = 6.64, Turn = -0.106, Scale = 0.96, Pitch = 0.153, Roll = -0.065 },
		{ Model = "Globe", X = 19.57, Along = 240.64, Up = 7.21, Turn = -0.189, Scale = 0.96, Pitch = 0.098, Roll = -0.052 },
		{ Model = "Tree", X = 17.04, Along = 253.96, Up = 6.75, Turn = 0.213, Scale = 1.03, Pitch = -0.189, Roll = -0.081 },
		{ Model = "Board", X = 15.78, Along = 267.54, Up = 7.01, Turn = -0.109, Scale = 1.06, Pitch = 0.113, Roll = 0.189 },
		{ Model = "Train", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Train", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Train", X = -15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Train", X = 15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 7
		{ Model = "Tree", X = -26, Along = 7, Up = 0.95, Turn = -0.052, Scale = 0.95, Pitch = 0.129, Roll = -0.017 },
		{ Model = "Stairs", X = -28, Along = 25.93, Up = 0.76, Turn = 0, Scale = 1.05 },
		{ Model = "TowerTall", X = -28, Along = 38.63, Up = 11.17, Turn = 0, Scale = 1.25 },
		{ Model = "Poles", X = -28, Along = 43.95, Up = 11.17, Turn = 0, Scale = 1 },
		{ Model = "Poles", X = -28, Along = 82.79, Up = 3.37, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = -28, Along = 94.25, Up = 2.67, Turn = 0, Scale = 1.15 },
		{ Model = "Globe", X = -28, Along = 115.91, Up = 3.23, Turn = -0.197, Scale = 0.96, Pitch = 0.144, Roll = -0.188 },
		{ Model = "Lantern", X = -27.98, Along = 129.02, Up = 3.98, Turn = 0.201, Scale = 1.05, Pitch = 0.208, Roll = 0.161 },
		{ Model = "Tower", X = 0, Along = 9.4, Up = 0.5, Turn = 0.116, Scale = 1.03, Pitch = -0.177, Roll = -0.175 },
		{ Model = "RunGlass", X = -4.5, Along = 19.26, Up = 0.5, Turn = 3.142, Scale = 1 },
		{ Model = "RunScreen", X = 5.3, Along = 30.86, Up = 1.9, Turn = 0, Scale = 1 },
		{ Model = "RunGlass", X = -5.3, Along = 42.46, Up = 3.3, Turn = 3.142, Scale = 1 },
		{ Model = "RunScreen", X = 5.3, Along = 54.06, Up = 4.7, Turn = 0, Scale = 1 },
		{ Model = "Clock", X = 0, Along = 70.76, Up = 4.1, Turn = 0, Scale = 1.42 },
		{ Model = "Gate", X = -2.73, Along = 90.97, Up = 2.94, Turn = 0.066, Scale = 0.97, Pitch = -0.169 },
		{ Model = "TreeB", X = -1.2, Along = 108.73, Up = 1.63, Turn = -0.213, Scale = 0.96, Pitch = -0.122, Roll = -0.154 },
		{ Model = "Clock", X = -2.76, Along = 122.4, Up = 2.62, Turn = 0.042, Scale = 1.05, Pitch = 0.172, Roll = 0.147 },
		{ Model = "Lantern", X = 13, Along = 7, Up = 1.07, Turn = -0.107, Scale = 1, Pitch = 0.206, Roll = 0.183 },
		{ Model = "Tower", X = 21.97, Along = 17.91, Up = 1.51, Turn = 0.053, Scale = 1.02, Pitch = -0.141, Roll = 0.153 },
		{ Model = "Clock", X = 28, Along = 30.72, Up = 2.81, Turn = 0.058, Scale = 1.03, Pitch = -0.152, Roll = -0.039 },
		{ Model = "PegSign", X = 23.6, Along = 43.96, Up = 3.8, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 32.4, Along = 53.86, Up = 4.36, Turn = 0, Scale = 1 },
		{ Model = "PegSign", X = 23.6, Along = 63.86, Up = 5.26, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 32.4, Along = 74.36, Up = 6.14, Turn = 0, Scale = 1 },
		{ Model = "PegSign", X = 23.6, Along = 84.36, Up = 6.88, Turn = 3.142, Scale = 1 },
		{ Model = "Capsule", X = 28, Along = 98.46, Up = 5.08, Turn = -0.134, Scale = 1, Pitch = 0.183, Roll = -0.052 },
		{ Model = "Board", X = 28.01, Along = 113.2, Up = 5.16, Turn = -0.117, Scale = 0.97, Pitch = -0.133, Roll = -0.169 },
		{ Model = "Lantern", X = 28, Along = 127, Up = 4.57, Turn = -0.105, Scale = 1.01, Pitch = -0.162, Roll = -0.019 },
		{ Model = "RunLong", X = -23.5, Along = 169.21, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Clock", X = -28, Along = 186.65, Up = 4.5, Turn = 0, Scale = 1.12 },
		{ Model = "Lantern", X = -25.75, Along = 200.49, Up = 5.06, Turn = 0.211, Scale = 0.93, Pitch = 0.128, Roll = 0.096 },
		{ Model = "Capsule", X = -23.52, Along = 214.35, Up = 5.98, Turn = -0.075, Scale = 0.93, Pitch = 0.107, Roll = -0.11 },
		{ Model = "Globe", X = -21.25, Along = 227.34, Up = 6.48, Turn = -0.142, Scale = 0.96, Pitch = 0.122, Roll = -0.205 },
		{ Model = "Tree", X = -19.53, Along = 240.16, Up = 6.35, Turn = -0.203, Scale = 1.03, Pitch = 0.192 },
		{ Model = "Lantern", X = -17.01, Along = 253.59, Up = 6.73, Turn = 0.123, Scale = 1.04, Pitch = 0.155, Roll = 0.184 },
		{ Model = "Globe", X = -15.78, Along = 267.77, Up = 7.45, Turn = -0.14, Scale = 1.02, Pitch = 0.143, Roll = 0.039 },
		{ Model = "Lantern", X = 0, Along = 179, Up = 4.7, Turn = 0.091, Scale = 1.02, Pitch = -0.153, Roll = -0.056 },
		{ Model = "Lights", X = 0, Along = 191.78, Up = 4.5, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = 0, Along = 206.78, Up = 4.5, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = 0, Along = 221.78, Up = 4.5, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = 0, Along = 244.47, Up = 4.5, Turn = 0, Scale = 1.2 },
		{ Model = "Globe", X = 0, Along = 266.51, Up = 5.98, Turn = -0.136, Scale = 0.93, Pitch = 0.135, Roll = -0.126 },
		{ Model = "Clock", X = 28, Along = 166.55, Up = 4.8, Turn = -0.105, Scale = 0.98, Pitch = -0.196, Roll = 0.082 },
		{ Model = "TowerTall", X = 28, Along = 173.72, Up = 11.1, Turn = 0, Scale = 1.2 },
		{ Model = "Escalator", X = 28, Along = 195.81, Up = 13.43, Turn = 0, Scale = 1 },
		{ Model = "Capsule", X = 28, Along = 220, Up = 5.34, Turn = -0.089, Scale = 0.93, Pitch = 0.113, Roll = 0.125 },
		{ Model = "BoardB", X = 24.61, Along = 233.58, Up = 6.1, Turn = 0.123, Scale = 0.94, Pitch = 0.179, Roll = 0.11 },
		{ Model = "Train", X = 19.55, Along = 250.94, Up = 5.08, Turn = 0.047, Scale = 1.01, Pitch = -0.192 },
		{ Model = "Globe", X = 16.9, Along = 268.35, Up = 5.64, Turn = -0.056, Scale = 1, Pitch = 0.11, Roll = -0.146 },
		{ Model = "Train", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Train", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Train", X = -15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Train", X = 15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 8
		{ Model = "Clock", X = -26, Along = 8.2, Up = 0.55, Turn = 0.022, Scale = 0.93, Pitch = -0.14, Roll = -0.189 },
		{ Model = "TowerTall", X = -28, Along = 14.94, Up = 6.85, Turn = 0, Scale = 1.2 },
		{ Model = "Escalator", X = -28, Along = 37.41, Up = 9.18, Turn = 0, Scale = 1 },
		{ Model = "Capsule", X = -28, Along = 61.52, Up = 1.1, Turn = -0.13, Scale = 1, Pitch = 0.12, Roll = 0.198 },
		{ Model = "Lantern", X = -28, Along = 76.36, Up = 2.45, Turn = -0.011, Scale = 1, Pitch = -0.144, Roll = -0.072 },
		{ Model = "Gate", X = -27.03, Along = 94.99, Up = 3.04, Turn = -0.187, Scale = 0.92, Pitch = 0.158 },
		{ Model = "Globe", X = -25.13, Along = 112.93, Up = 3.67, Turn = -0.024, Scale = 1.04, Pitch = 0.16, Roll = 0.066 },
		{ Model = "Clock", X = -29.77, Along = 126.95, Up = 2.67, Turn = -0.132, Scale = 0.98, Pitch = 0.214, Roll = -0.214 },
		{ Model = "Lantern", X = 0, Along = 9.5, Up = 0.37, Turn = -0.002, Scale = 1.01, Pitch = -0.174, Roll = 0.015 },
		{ Model = "Lights", X = 0, Along = 22.23, Up = 0.17, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = 0, Along = 37.23, Up = 0.17, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = 0, Along = 52.23, Up = 0.17, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = 0, Along = 74.93, Up = 0.17, Turn = 0, Scale = 1.2 },
		{ Model = "Gate", X = 0, Along = 102.97, Up = 0.54, Turn = -0.003, Scale = 0.97, Pitch = -0.18 },
		{ Model = "TowerB", X = 0.01, Along = 121.99, Up = 1.43, Turn = 0.097, Scale = 0.95, Pitch = 0.136, Roll = 0.082 },
		{ Model = "Tree", X = 13, Along = 7.5, Up = 0.86, Turn = -0.095, Scale = 0.93, Pitch = -0.172, Roll = -0.157 },
		{ Model = "Globe", X = 22.03, Along = 16.82, Up = 1.34, Turn = 0.125, Scale = 1.02, Pitch = 0.192, Roll = -0.095 },
		{ Model = "Lantern", X = 28, Along = 28.31, Up = 2.59, Turn = 0.156, Scale = 0.91, Pitch = 0.21, Roll = 0.11 },
		{ Model = "RunGlass", X = 32.5, Along = 37.44, Up = 2.42, Turn = 0, Scale = 1 },
		{ Model = "RunScreen", X = 22.7, Along = 49.04, Up = 3.82, Turn = 3.142, Scale = 1 },
		{ Model = "RunGlass", X = 33.3, Along = 60.64, Up = 5.22, Turn = 0, Scale = 1 },
		{ Model = "RunScreen", X = 22.7, Along = 72.24, Up = 6.62, Turn = 3.142, Scale = 1 },
		{ Model = "Clock", X = 28, Along = 88.94, Up = 6.02, Turn = 0, Scale = 1.42 },
		{ Model = "BoardB", X = 25.31, Along = 104.46, Up = 6.37, Turn = -0.103, Scale = 0.92, Pitch = -0.148, Roll = -0.133 },
		{ Model = "TreeB", X = 27.77, Along = 117.65, Up = 5.94, Turn = -0.018, Scale = 0.92, Pitch = -0.174, Roll = 0.06 },
		{ Model = "Tree", X = 25.76, Along = 131.03, Up = 6.25, Turn = -0.167, Scale = 0.99, Pitch = -0.187, Roll = -0.072 },
		{ Model = "PegSign", X = -32.4, Along = 164.55, Up = 5.08, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = -23.6, Along = 175.35, Up = 6.19, Turn = 0, Scale = 1 },
		{ Model = "PegSign", X = -32.4, Along = 186.35, Up = 7.23, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = -23.6, Along = 197.35, Up = 8.23, Turn = 0, Scale = 1 },
		{ Model = "PegSign", X = -32.4, Along = 207.85, Up = 8.96, Turn = 3.142, Scale = 1 },
		{ Model = "Capsule", X = -28, Along = 221.95, Up = 7.14, Turn = 0.147, Scale = 0.93, Pitch = -0.165, Roll = -0.058 },
		{ Model = "Board", X = -24.61, Along = 236.47, Up = 7.29, Turn = -0.219, Scale = 0.96, Pitch = 0.16, Roll = -0.004 },
		{ Model = "TreeB", X = -19.56, Along = 249.63, Up = 7.28, Turn = -0.137, Scale = 0.96, Pitch = -0.142, Roll = -0.004 },
		{ Model = "Clock", X = -17.03, Along = 263.91, Up = 6.79, Turn = 0.041, Scale = 0.99, Pitch = -0.143, Roll = -0.051 },
		{ Model = "Clock", X = 0, Along = 180, Up = 4.5, Turn = -0.083, Scale = 0.98, Pitch = 0.181, Roll = 0.102 },
		{ Model = "RunScreen", X = 4.5, Along = 189.77, Up = 4.5, Turn = 0, Scale = 1 },
		{ Model = "RunGlass", X = -5.3, Along = 201.37, Up = 5.9, Turn = 3.142, Scale = 1 },
		{ Model = "RunScreen", X = 5.3, Along = 212.97, Up = 7.3, Turn = 0, Scale = 1 },
		{ Model = "RunGlass", X = -5.3, Along = 224.57, Up = 8.7, Turn = 3.142, Scale = 1 },
		{ Model = "Clock", X = 0, Along = 241.27, Up = 8.1, Turn = 0, Scale = 1.42 },
		{ Model = "Gate", X = 0, Along = 261.09, Up = 8.53, Turn = -0.079, Scale = 0.93, Pitch = 0.127 },
		{ Model = "Lights", X = 28, Along = 164.65, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = 28, Along = 179.65, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = 28, Along = 194.65, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = 28, Along = 217.35, Up = 4, Turn = 0, Scale = 1.2 },
		{ Model = "BoardB", X = 24.62, Along = 240.19, Up = 4.22, Turn = 0.065, Scale = 0.99, Pitch = -0.147, Roll = -0.045 },
		{ Model = "Clock", X = 19.56, Along = 253.08, Up = 5.22, Turn = -0.037, Scale = 0.95, Pitch = 0.185, Roll = 0.2 },
		{ Model = "Tree", X = 17.03, Along = 266.58, Up = 6.87, Turn = 0.078, Scale = 1, Pitch = 0.151, Roll = -0.198 },
		{ Model = "Train", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Train", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Train", X = -15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Train", X = 15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 9
		{ Model = "Globe", X = -26, Along = 8, Up = 1.28, Turn = 0.096, Scale = 0.98, Pitch = -0.213, Roll = -0.196 },
		{ Model = "PegSign", X = -23.6, Along = 21.52, Up = 2.1, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = -32.4, Along = 32.73, Up = 3.05, Turn = 3.142, Scale = 1 },
		{ Model = "PegSign", X = -23.6, Along = 43.33, Up = 4.43, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = -32.4, Along = 54.12, Up = 4.97, Turn = 3.142, Scale = 1 },
		{ Model = "PegSign", X = -23.6, Along = 65.42, Up = 5.66, Turn = 0, Scale = 1 },
		{ Model = "Clock", X = -28, Along = 79.83, Up = 3.66, Turn = 0.018, Scale = 0.95, Pitch = 0.186, Roll = 0.065 },
		{ Model = "Lantern", X = -28, Along = 94.22, Up = 4.29, Turn = 0.215, Scale = 0.93, Pitch = -0.129, Roll = 0.075 },
		{ Model = "BoardB", X = -28, Along = 108.44, Up = 4.58, Turn = 0.171, Scale = 0.92, Pitch = 0.123, Roll = 0.165 },
		{ Model = "Train", X = -28, Along = 125.52, Up = 5.09, Turn = 0.07, Scale = 0.9, Pitch = 0.239 },
		{ Model = "Globe", X = 0, Along = 9.8, Up = 0.6, Turn = 0.001, Scale = 1, Pitch = -0.136, Roll = -0.229 },
		{ Model = "RunScreen", X = -4.5, Along = 18.88, Up = 0.4, Turn = 3.142, Scale = 1 },
		{ Model = "RunGlass", X = 5.3, Along = 30.48, Up = 1.8, Turn = 0, Scale = 1 },
		{ Model = "RunScreen", X = -5.3, Along = 42.08, Up = 3.2, Turn = 3.142, Scale = 1 },
		{ Model = "RunGlass", X = 5.3, Along = 53.68, Up = 4.6, Turn = 0, Scale = 1 },
		{ Model = "Clock", X = 0, Along = 70.38, Up = 4, Turn = 0, Scale = 1.42 },
		{ Model = "Gate", X = 0, Along = 91.2, Up = 5.68, Turn = -0.123, Scale = 0.9, Pitch = 0.22 },
		{ Model = "TreeB", X = 0.34, Along = 108.67, Up = 6.27, Turn = -0.106, Scale = 1.02, Pitch = -0.168, Roll = -0.168 },
		{ Model = "Tower", X = 0.19, Along = 122.97, Up = 5.24, Turn = 0.012, Scale = 0.89, Pitch = -0.135, Roll = -0.117 },
		{ Model = "Lantern", X = 13, Along = 8.3, Up = 1.15, Turn = 0.034, Scale = 1.03, Pitch = 0.226, Roll = 0.111 },
		{ Model = "Tower", X = 21.98, Along = 19.27, Up = 1.04, Turn = 0.093, Scale = 0.92, Pitch = -0.204, Roll = 0.207 },
		{ Model = "Tree", X = 28, Along = 31.85, Up = 2.05, Turn = -0.091, Scale = 0.91, Pitch = -0.148, Roll = 0.212 },
		{ Model = "Stairs", X = 28, Along = 51.72, Up = 1.87, Turn = 0, Scale = 1.05 },
		{ Model = "TowerTall", X = 28, Along = 64.43, Up = 12.28, Turn = 0, Scale = 1.25 },
		{ Model = "Poles", X = 28, Along = 69.75, Up = 12.28, Turn = 0, Scale = 1 },
		{ Model = "Poles", X = 28, Along = 110.36, Up = 4.48, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = 28, Along = 121.85, Up = 3.78, Turn = 0, Scale = 1.15 },
		{ Model = "RunScreen", X = -23.5, Along = 161.25, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "RunGlass", X = -33.3, Along = 172.85, Up = 5.4, Turn = 3.142, Scale = 1 },
		{ Model = "RunScreen", X = -22.7, Along = 184.45, Up = 6.8, Turn = 0, Scale = 1 },
		{ Model = "RunGlass", X = -33.3, Along = 196.05, Up = 8.2, Turn = 3.142, Scale = 1 },
		{ Model = "Clock", X = -28, Along = 212.75, Up = 7.6, Turn = 0, Scale = 1.42 },
		{ Model = "Tree", X = -24.62, Along = 228.16, Up = 8.02, Turn = 0.084, Scale = 0.94, Pitch = 0.193, Roll = -0.181 },
		{ Model = "Clock", X = -22.07, Along = 241.96, Up = 7.62, Turn = -0.086, Scale = 0.9, Pitch = -0.147, Roll = 0.036 },
		{ Model = "Gate", X = -18.29, Along = 260.08, Up = 5.91, Turn = -0.112, Scale = 0.92, Pitch = -0.17 },
		{ Model = "Clock", X = 0, Along = 180.5, Up = 4.5, Turn = -0.167, Scale = 1.03, Pitch = 0.227, Roll = 0.136 },
		{ Model = "RunLong", X = -4.5, Along = 198.96, Up = 4.5, Turn = 3.142, Scale = 1 },
		{ Model = "Clock", X = 0, Along = 216.94, Up = 5, Turn = 0, Scale = 1.12 },
		{ Model = "Capsule", X = 0, Along = 232.58, Up = 5.4, Turn = -0.215, Scale = 0.98, Pitch = -0.241, Roll = -0.132 },
		{ Model = "Train", X = 0.01, Along = 250.67, Up = 5.14, Turn = 0.129, Scale = 0.99, Pitch = -0.227 },
		{ Model = "Globe", X = -0.33, Along = 267.77, Up = 5.82, Turn = 0.053, Scale = 0.92, Pitch = 0.14, Roll = 0.192 },
		{ Model = "RunLong", X = 23.5, Along = 169.77, Up = 4, Turn = 3.142, Scale = 1 },
		{ Model = "Clock", X = 28, Along = 187.75, Up = 4.5, Turn = 0, Scale = 1.12 },
		{ Model = "Globe", X = 28, Along = 202.59, Up = 5.74, Turn = -0.162, Scale = 0.97, Pitch = 0.126, Roll = -0.188 },
		{ Model = "Capsule", X = 29.95, Along = 216.54, Up = 6.74, Turn = -0.149, Scale = 0.9, Pitch = 0.221, Roll = 0.044 },
		{ Model = "Train", X = 26.2, Along = 234.76, Up = 7.29, Turn = 0.114, Scale = 0.97, Pitch = 0.159 },
		{ Model = "Clock", X = 26.04, Along = 253.11, Up = 9.02, Turn = 0.02, Scale = 0.98, Pitch = 0.236, Roll = 0.035 },
		{ Model = "Tower", X = 20.27, Along = 267.58, Up = 8, Turn = 0.01, Scale = 1.03, Pitch = -0.163, Roll = 0.051 },
		{ Model = "Train", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Train", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Train", X = -15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Train", X = 15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 10
		{ Model = "Lantern", X = -26, Along = 8.2, Up = 1.44, Turn = 0.18, Scale = 0.94, Pitch = 0.245, Roll = 0.167 },
		{ Model = "Stairs", X = -28, Along = 28.02, Up = 1.26, Turn = 0, Scale = 1.05 },
		{ Model = "TowerTall", X = -28, Along = 40.73, Up = 11.67, Turn = 0, Scale = 1.25 },
		{ Model = "Poles", X = -28, Along = 46.05, Up = 11.67, Turn = 0, Scale = 1 },
		{ Model = "Poles", X = -28, Along = 87.55, Up = 3.87, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = -28, Along = 99.05, Up = 3.17, Turn = 0, Scale = 1.15 },
		{ Model = "Train", X = -28, Along = 125.81, Up = 4.83, Turn = -0.099, Scale = 0.91, Pitch = 0.252 },
		{ Model = "Tower", X = 0, Along = 10.1, Up = 0.87, Turn = -0.198, Scale = 0.95, Pitch = 0.133, Roll = -0.102 },
		{ Model = "PegSign", X = -4.4, Along = 23.91, Up = 1.65, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 4.4, Along = 35.31, Up = 2.29, Turn = 0, Scale = 1 },
		{ Model = "PegSign", X = -4.4, Along = 46.61, Up = 3, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 4.4, Along = 57.61, Up = 3.67, Turn = 0, Scale = 1 },
		{ Model = "PegSign", X = -4.4, Along = 69.21, Up = 4.47, Turn = 3.142, Scale = 1 },
		{ Model = "Lantern", X = 0, Along = 83.31, Up = 2.65, Turn = -0.169, Scale = 0.95, Pitch = 0.187, Roll = 0.216 },
		{ Model = "TowerB", X = -0.02, Along = 97.56, Up = 3.06, Turn = 0.108, Scale = 1, Pitch = -0.183, Roll = 0.151 },
		{ Model = "Gate", X = -0.01, Along = 116.4, Up = 4.87, Turn = 0.138, Scale = 0.96, Pitch = 0.23 },
		{ Model = "Tower", X = 13, Along = 8.2, Up = 0.16, Turn = -0.195, Scale = 0.94, Pitch = 0.257, Roll = 0.073 },
		{ Model = "Tree", X = 22, Along = 19.38, Up = 1.44, Turn = -0.015, Scale = 0.98, Pitch = 0.146, Roll = 0.094 },
		{ Model = "Globe", X = 28, Along = 31.7, Up = 2.02, Turn = 0.11, Scale = 0.9, Pitch = -0.232, Roll = -0.137 },
		{ Model = "RunLong", X = 23.5, Along = 49.3, Up = 1.85, Turn = 3.142, Scale = 1 },
		{ Model = "Clock", X = 28, Along = 67.6, Up = 2.35, Turn = 0, Scale = 1.12 },
		{ Model = "RunGlass", X = 23.5, Along = 77.84, Up = 2.35, Turn = 3.142, Scale = 1 },
		{ Model = "RunScreen", X = 33.3, Along = 89.44, Up = 3.75, Turn = 0, Scale = 1 },
		{ Model = "RunGlass", X = 22.7, Along = 101.04, Up = 5.15, Turn = 3.142, Scale = 1 },
		{ Model = "RunScreen", X = 33.3, Along = 112.64, Up = 6.55, Turn = 0, Scale = 1 },
		{ Model = "Clock", X = 28, Along = 129.34, Up = 5.95, Turn = 0, Scale = 1.42 },
		{ Model = "Lights", X = -28, Along = 164.65, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = -28, Along = 179.65, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Lights", X = -28, Along = 194.65, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Bus", X = -28, Along = 217.35, Up = 4, Turn = 0, Scale = 1.2 },
		{ Model = "Globe", X = -24.62, Along = 240.59, Up = 4.93, Turn = 0.16, Scale = 0.9, Pitch = -0.257, Roll = 0.086 },
		{ Model = "Board", X = -19.57, Along = 253.28, Up = 5.99, Turn = 0.062, Scale = 0.94, Pitch = 0.195, Roll = 0.026 },
		{ Model = "Lantern", X = -17.03, Along = 267.87, Up = 6.78, Turn = 0.133, Scale = 0.96, Pitch = -0.195, Roll = -0.168 },
		{ Model = "Clock", X = 0, Along = 180.7, Up = 4.5, Turn = -0.139, Scale = 0.95, Pitch = 0.241, Roll = 0.177 },
		{ Model = "RunScreen", X = -4.5, Along = 190.39, Up = 4.5, Turn = 3.142, Scale = 1 },
		{ Model = "RunGlass", X = 5.3, Along = 201.99, Up = 5.9, Turn = 0, Scale = 1 },
		{ Model = "RunScreen", X = -5.3, Along = 213.59, Up = 7.3, Turn = 3.142, Scale = 1 },
		{ Model = "RunGlass", X = 5.3, Along = 225.19, Up = 8.7, Turn = 0, Scale = 1 },
		{ Model = "Clock", X = 0, Along = 241.89, Up = 8.1, Turn = 0, Scale = 1.42 },
		{ Model = "Gate", X = 0, Along = 263.31, Up = 8.36, Turn = 0.033, Scale = 0.98, Pitch = 0.171 },
		{ Model = "PegSign", X = 23.6, Along = 165.15, Up = 5.36, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 32.4, Along = 176.55, Up = 6.64, Turn = 0, Scale = 1 },
		{ Model = "PegSign", X = 23.6, Along = 187.95, Up = 7.71, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 32.4, Along = 199.25, Up = 8.93, Turn = 0, Scale = 1 },
		{ Model = "PegSign", X = 23.6, Along = 210.25, Up = 9.91, Turn = 3.142, Scale = 1 },
		{ Model = "Lantern", X = 28, Along = 224.25, Up = 8.09, Turn = -0.206, Scale = 0.91, Pitch = 0.161, Roll = 0.048 },
		{ Model = "TowerB", X = 24.62, Along = 237.97, Up = 8.11, Turn = 0.186, Scale = 0.93, Pitch = -0.15, Roll = 0.051 },
		{ Model = "Globe", X = 19.56, Along = 251.14, Up = 8.43, Turn = -0.114, Scale = 0.99, Pitch = 0.199, Roll = -0.237 },
		{ Model = "Tower", X = 17.06, Along = 265.04, Up = 7.4, Turn = 0.174, Scale = 0.92, Pitch = 0.192, Roll = -0.145 },
		{ Model = "Train", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Train", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Train", X = -15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Train", X = 15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
} :: { { Step } }

-- The cables to slide down in each stage: both ends, as X, Up and Along from the start.
ShibuyaData.Ropes = {
	{  },
	{ { V(28, 21.71, 188.28), V(28, 13.91, 222.67) } },
	{  },
	{ { V(28, 19.51, 62.92), V(28, 11.71, 99.09) } },
	{  },
	{  },
	{ { V(-28, 18.47, 43.96), V(-28, 10.67, 82.79) } },
	{  },
	{ { V(28, 19.58, 69.75), V(28, 11.78, 110.36) } },
	{ { V(-28, 18.97, 46.05), V(-28, 11.17, 87.55) } },
} :: { { { Vector3 } } }

-- One line for each piece of the city: model, X, Along, Up, turn and scale.
ShibuyaData.Scenery = [[
Street,0,0,-45,0,1
Skyline,0,0,-45,0,1
Railway,0,404,-45,0,1
BldD,-84,14,-44.5,1.571,1
BldE,-84,-36,-44.5,1.571,1
BldG,84,8,-44.5,-1.571,1
BldC,84,-42,-44.5,-1.571,1
BldA,-84,131,-44.5,1.571,1
BldF,-84,177,-44.5,1.571,1
BldB,104,136,-44.5,-1.571,1
BldD,84,178,-44.5,-1.571,0.9
BldG,-84,300,-44.5,1.571,1
BldC,-84,350,-44.5,1.571,0.95
BldA,84,292,-44.5,-1.571,1
BldE,84,338,-44.5,-1.571,1
BldH,-160,-10,-44.5,1.571,1
BldF,168,-14,-44.5,-1.571,1.1
BldC,-150,152,-44.5,1.571,1.05
BldH,176,150,-44.5,-1.571,1.05
BldE,-166,318,-44.5,1.571,1.15
BldH,158,322,-44.5,-1.571,0.92
BldF,-232,150,-44.5,1.571,1.1
BldA,240,20,-44.5,-1.571,1.2
BldG,-250,0,-44.5,1.571,1.2
BldB,250,320,-44.5,-1.571,1.2
BldA,-262,316,-44.5,1.571,1.25
BldE,248,150,-44.5,-1.571,1.2
BldEnd,0,448,-44.5,0,1.15
BldF,-106,452,-44.5,0,1.1
BldG,112,450,-44.5,0,1.15
BldC,-170,458,-44.5,0,1.2
BldA,190,456,-44.5,0,1.2
BldH,-240,460,-44.5,0,1
BldB,268,470,-44.5,0,1.1
BldE,-70,-150,-44.5,3.142,1.2
BldA,0,-160,-44.5,3.142,1.1
BldF,74,-150,-44.5,3.142,1.2
StreetTree,-67,-90,-44.5,0,0.975
Lamp,-63.6,-71,-44.5,1.571,1
StreetTree,-67,-52,-44.5,0,0.998
Lamp,-63.6,-33,-44.5,1.571,1
StreetTree,-67,-14,-44.5,0,1.009
Lamp,-63.6,5,-44.5,1.571,1
StreetTree,-67,24,-44.5,0,1.038
Lamp,-63.6,119,-44.5,1.571,1
StreetTree,-67,138,-44.5,0,0.998
Lamp,-63.6,157,-44.5,1.571,1
StreetTree,-67,176,-44.5,0,1.034
StreetTree,-67,290,-44.5,0,0.856
Lamp,-63.6,309,-44.5,1.571,1
StreetTree,-67,328,-44.5,0,0.943
Lamp,-63.6,347,-44.5,1.571,1
Kiosk,-78,114,-44.5,1.571,1
Kiosk,-78,274,-44.5,1.571,1
Kiosk,-78,20,-44.5,1.571,1
People,-73,34,-44.5,0.266,1
PeopleB,-92,35,-44.5,3.231,1
PeopleB,-73,116,-44.5,0.241,1
People,-92,115,-44.5,2.91,1
People,-73,194,-44.5,-0.019,1
PeopleB,-92,195,-44.5,2.99,1
PeopleB,-73,276,-44.5,0.026,1
People,-92,275,-44.5,3.186,1
People,-74,-60,-44.5,1.279,0.95
PeopleB,-74,-10,-44.5,1.401,0.95
PeopleB,-74,150,-44.5,1.438,0.95
People,-74,200,-44.5,1.821,0.95
PeopleB,-74,312,-44.5,1.73,0.95
PeopleB,-74,350,-44.5,1.367,0.95
CarRed,-90.416,52,-45.3,-1.571,1
CarBus,-110.335,52,-45.3,-1.571,1
CarWhite,-128.005,52,-45.3,-1.571,1
CarRed,-147.628,52,-45.3,-1.571,1
CarWhite,-92.88,67,-45.3,-1.571,1
CarWhite,-111.617,67,-45.3,-1.571,1
CarTaxi,-128.941,67,-45.3,-1.571,1
CarWhite,-148.618,67,-45.3,-1.571,1
CarWhite,-90.545,212,-45.3,-1.571,1
CarWhite,-111.9,212,-45.3,-1.571,1
CarWhite,-128.896,212,-45.3,-1.571,1
CarTaxi,-148.245,212,-45.3,-1.571,1
CarWhite,-90.791,227,-45.3,-1.571,1
CarTaxi,-109.904,227,-45.3,-1.571,1
CarBus,-129.758,227,-45.3,-1.571,1
CarBus,-149.034,227,-45.3,-1.571,1
StreetTree,67,-90,-44.5,0,0.918
Lamp,63.6,-71,-44.5,-1.571,1
StreetTree,67,-52,-44.5,0,0.912
Lamp,63.6,-33,-44.5,-1.571,1
StreetTree,67,-14,-44.5,0,1.014
Lamp,63.6,5,-44.5,-1.571,1
StreetTree,67,24,-44.5,0,0.946
Lamp,63.6,119,-44.5,-1.571,1
StreetTree,67,138,-44.5,0,0.913
Lamp,63.6,157,-44.5,-1.571,1
StreetTree,67,176,-44.5,0,0.946
StreetTree,67,290,-44.5,0,0.991
Lamp,63.6,309,-44.5,-1.571,1
StreetTree,67,328,-44.5,0,0.861
Lamp,63.6,347,-44.5,-1.571,1
Kiosk,78,122,-44.5,-1.571,1
Kiosk,78,282,-44.5,-1.571,1
Kiosk,78,28,-44.5,-1.571,1
PeopleB,73,34,-44.5,0.285,1
People,92,35,-44.5,2.855,1
People,73,116,-44.5,0.15,1
PeopleB,92,115,-44.5,3.349,1
PeopleB,73,194,-44.5,-0.289,1
People,92,195,-44.5,3.314,1
People,73,276,-44.5,-0.08,1
PeopleB,92,275,-44.5,3.189,1
People,74,-60,-44.5,1.276,0.95
PeopleB,74,-10,-44.5,1.299,0.95
PeopleB,74,150,-44.5,1.379,0.95
People,74,200,-44.5,1.844,0.95
PeopleB,74,312,-44.5,1.389,0.95
PeopleB,74,350,-44.5,1.724,0.95
CarWhite,91.033,98,-45.3,1.571,1
CarTaxi,111.678,98,-45.3,1.571,1
CarTaxi,130.327,98,-45.3,1.571,1
CarRed,148.769,98,-45.3,1.571,1
CarTaxi,92.579,83,-45.3,1.571,1
CarRed,110.299,83,-45.3,1.571,1
CarRed,128.625,83,-45.3,1.571,1
CarBus,148.832,83,-45.3,1.571,1
CarWhite,91.02,258,-45.3,1.571,1
CarBus,109.276,258,-45.3,1.571,1
CarTaxi,128.919,258,-45.3,1.571,1
CarRed,148.88,258,-45.3,1.571,1
CarTaxi,92.99,243,-45.3,1.571,1
CarWhite,111.16,243,-45.3,1.571,1
CarRed,130.96,243,-45.3,1.571,1
CarBus,149.771,243,-45.3,1.571,1
People,-34,444,-44.5,-0.187,1
People,-12,444,-44.5,0.096,1
People,14,444,-44.5,-0.062,1
People,36,444,-44.5,-0.1,1
]]

-- Cars that drive beside the course: model, X, where they come from and go to, seconds for the whole way, and which part of it they have done at the start.
ShibuyaData.Cars = {
	{ Model = "CarRed", X = -55.5, From = 372, To = -150, Time = 31.5, Share = 0 },
	{ Model = "CarTaxi", X = -55.5, From = 372, To = -150, Time = 31.5, Share = 0.143 },
	{ Model = "CarWhite", X = -55.5, From = 372, To = -150, Time = 31.5, Share = 0.286 },
	{ Model = "CarBus", X = -55.5, From = 372, To = -150, Time = 31.5, Share = 0.429 },
	{ Model = "CarWhite", X = -55.5, From = 372, To = -150, Time = 31.5, Share = 0.571 },
	{ Model = "CarRed", X = -55.5, From = 372, To = -150, Time = 31.5, Share = 0.714 },
	{ Model = "CarTaxi", X = -55.5, From = 372, To = -150, Time = 31.5, Share = 0.857 },
	{ Model = "CarRed", X = 55.5, From = -150, To = 372, Time = 31.5, Share = 0 },
	{ Model = "CarTaxi", X = 55.5, From = -150, To = 372, Time = 31.5, Share = 0.143 },
	{ Model = "CarWhite", X = 55.5, From = -150, To = 372, Time = 31.5, Share = 0.286 },
	{ Model = "CarBus", X = 55.5, From = -150, To = 372, Time = 31.5, Share = 0.429 },
	{ Model = "CarWhite", X = 55.5, From = -150, To = 372, Time = 31.5, Share = 0.571 },
	{ Model = "CarRed", X = 55.5, From = -150, To = 372, Time = 31.5, Share = 0.714 },
	{ Model = "CarTaxi", X = 55.5, From = -150, To = 372, Time = 31.5, Share = 0.857 },
}

return ShibuyaData
