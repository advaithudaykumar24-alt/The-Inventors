--!strict
-- Where everything in Ninja Village stands. Written by togame.py, from Crisp1237's Blender file: don't edit it by hand.
-- Studs from the middle of the island's front edge: X to the side, Along the course, Up from the start.

local V = Vector3.new

export type Roof = { Model: string, X: number, Along: number, Up: number, Wide: number, Long: number } -- Wide and Long are multiplied

local VillageData = {}

VillageData.Start = V(0, 60, -25) -- the middle of an island's front edge
VillageData.Finish = { Along = 276, Up = 7, Length = 40 }

-- Size is the model's own size, and Middle is where its middle is from the point it stands on.
VillageData.Models = {
	Blossom = { Size = V(17.215, 23.852, 19.34), Middle = V(-0.22573, 8.6362, 0.14457) },
	Boulder = { Size = V(2.1546, 1.7536, 2.1743), Middle = V(0.084663, -0.1843, -0.024178) },
	BoulderInk = { Size = V(2.2391, 1.8401, 2.2606), Middle = V(0.084215, -0.18602, -0.025157) },
	Cliff1 = { Size = V(137.37, 200.89, 193.64), Middle = V(-347.59, 50.447, -73.559) },
	Cliff2 = { Size = V(140.78, 224.01, 162.68), Middle = V(-209.02, 62.006, -59.735) },
	Cliff3 = { Size = V(137.43, 230.84, 177.01), Middle = V(-70.404, 65.418, -44.581) },
	Cliff4 = { Size = V(141.04, 244.82, 165.6), Middle = V(68.144, 72.409, -49.677) },
	Cliff5 = { Size = V(137.27, 220.57, 167.87), Middle = V(206.79, 60.287, -46.354) },
	Cliff6 = { Size = V(140.95, 201.27, 161.29), Middle = V(345.38, 50.637, -72.294) },
	CliffDetails = { Size = V(663.78, 199.57, 142.41), Middle = V(-0.051468, 84.784, -597.68) },
	CliffInk = { Size = V(643.63, 174.25, 125.85), Middle = V(3.2498, 63.881, -34.057) },
	CrossAL = { Size = V(11.294, 61.05, 11.294), Middle = V(0, -29.475, 0) },
	CrossAR = { Size = V(11.294, 61.05, 11.294), Middle = V(0, -29.475, 0) },
	CrossZL = { Size = V(11.294, 61.05, 11.294), Middle = V(0, -29.475, 0) },
	CrossZR = { Size = V(11.294, 61.05, 11.294), Middle = V(0, -29.475, 0) },
	Deck = { Size = V(15.994, 62.04, 15.994), Middle = V(0, -30.98, 0) },
	FaceBand = { Size = V(69.095, 94.514, 72.018), Middle = V(0.46555, 3.2846, 0.51108) },
	FaceBandInk = { Size = V(70.778, 96.221, 73.479), Middle = V(0.45734, 3.2877, 0.61155) },
	FaceBangs = { Size = V(126.19, 114.26, 66.551), Middle = V(-1.036, 11.142, -0.41998) },
	FaceBangsInk = { Size = V(126.99, 114.97, 68.129), Middle = V(-0.91556, 11.071, -0.43335) },
	FaceBoxer = { Size = V(80.589, 114.59, 76.803), Middle = V(-6.2965, 14.982, -5.0022) },
	FaceBoxerInk = { Size = V(82.091, 116.18, 77.931), Middle = V(-6.2414, 14.967, -4.8151) },
	FaceLion = { Size = V(160.39, 144.12, 80.64), Middle = V(-1.3392, 6.1902, 0.12739) },
	FaceLionInk = { Size = V(161.62, 145.39, 82.458), Middle = V(-1.3072, 6.1913, 0.12255) },
	FaceZuna = { Size = V(94.762, 122.22, 77.142), Middle = V(1.8638, -14.488, 3.3534) },
	FaceZunaInk = { Size = V(96.263, 123.28, 78.83), Middle = V(1.7766, -14.183, 3.3484) },
	Far1 = { Size = V(23.055, 29.989, 18.883), Middle = V(0, 8.9943, 0) },
	Far10 = { Size = V(22.936, 48.5, 21.393), Middle = V(0.24187, 18.25, -0.11838) },
	Far11 = { Size = V(20.965, 38.909, 19.922), Middle = V(0, 13.454, 0) },
	Far12 = { Size = V(23.062, 43.169, 20.976), Middle = V(0, 15.584, 0) },
	Far2 = { Size = V(22.015, 35.414, 20.972), Middle = V(0, 11.707, 0) },
	Far3 = { Size = V(25.148, 29.989, 18.889), Middle = V(0, 8.9943, 0) },
	Far4 = { Size = V(19.919, 42.622, 19.919), Middle = V(0, 15.311, 0) },
	Far5 = { Size = V(21.095, 31.72, 21.095), Middle = V(0, 9.86, 0) },
	Far6 = { Size = V(26.198, 46.22, 19.939), Middle = V(0, 17.11, 0) },
	Far7 = { Size = V(18.869, 50.148, 18.869), Middle = V(0, 19.074, 0) },
	Far8 = { Size = V(24.105, 39, 19.932), Middle = V(0, 13.5, 0) },
	Far9 = { Size = V(22.304, 29.659, 21.776), Middle = V(0, 8.8295, 0) },
	Finish = { Size = V(53, 87.9, 43.699), Middle = V(0, -18.05, -20) },
	FlameIn = { Size = V(3.5804, 3.9387, 2.4395), Middle = V(0.02963, 1.754, 5.9605e-08) },
	FlameOut = { Size = V(5.7748, 6.3524, 3.9348), Middle = V(0.04779, 2.8289, 5.9605e-08) },
	FlameOutInk = { Size = V(6.0343, 6.5989, 4.1939), Middle = V(0.04759, 2.8239, -2.2173e-05) },
	GreatHall = { Size = V(140.5, 89.6, 103.97), Middle = V(0, 38.8, 1.2333) },
	Ground = { Size = V(990, 134.02, 1001), Middle = V(0, 30.009, -170.5) },
	HomeHouse = { Size = V(112.69, 41.95, 90.825), Middle = V(0, -21.025, 43.76) },
	HomeRoof = { Size = V(96.8, 18.95, 86.4), Middle = V(0, 9.175, 43.2) },
	HomeTower = { Size = V(88.477, 90.05, 68.922), Middle = V(-10.038, 3.025, 103.16) },
	Hub = { Size = V(64.434, 75.68, 28.434), Middle = V(0, -22.16, 0) },
	L1 = { Size = V(22.3, 65.869, 21.389), Middle = V(0, -27.065, 0) },
	L2 = { Size = V(22.434, 68.412, 25.603), Middle = V(0, -25.794, 0) },
	L3 = { Size = V(22.299, 65.45, 22.299), Middle = V(0, -27.275, 0) },
	L4 = { Size = V(21.3, 65.397, 19.291), Middle = V(0, -27.301, 0) },
	Leaf1 = { Size = V(22.731, 32.45, 22.166), Middle = V(0, 10.225, 0) },
	Leaf10 = { Size = V(18.897, 27.9, 17.248), Middle = V(0, 7.95, 0.17581) },
	Leaf2 = { Size = V(16, 48.175, 17.178), Middle = V(0, 17.962, 0.71077) },
	Leaf3 = { Size = V(25.51, 37, 14.283), Middle = V(-0.096693, 12.5, 0) },
	Leaf4 = { Size = V(18, 31.339, 15.8), Middle = V(0, 9.6696, 0.9) },
	Leaf5 = { Size = V(23.543, 29.4, 16.9), Middle = V(0, 8.7, 1.65) },
	Leaf6 = { Size = V(21.905, 30.844, 21.201), Middle = V(0.047746, 9.4218, 1.1997) },
	Leaf7 = { Size = V(23.1, 40.32, 16.57), Middle = V(1.35, 14.16, 1.0901) },
	Leaf8 = { Size = V(13.925, 42.448, 13.971), Middle = V(0.047746, 15.176, 0) },
	Leaf9 = { Size = V(18.8, 25.4, 19.857), Middle = V(0, 6.7, 0.6714) },
	Ledge = { Size = V(102.74, 47.666, 92.127), Middle = V(-0.40636, -13.011, 43.331) },
	M1 = { Size = V(17.434, 62.577, 15.996), Middle = V(0, -28.712, 0) },
	M2 = { Size = V(12.414, 64.15, 18.938), Middle = V(0, -27.925, 0) },
	M3 = { Size = V(18.434, 69.076, 19.109), Middle = V(0, -25.462, 0) },
	M4 = { Size = V(17.299, 64.25, 17.299), Middle = V(0, -27.875, 0) },
	M5 = { Size = V(17.3, 64.418, 14.939), Middle = V(0, -27.791, 0) },
	Moon = { Size = V(20, 20, 10.063), Middle = V(0, 0, 5.0316) },
	P1 = { Size = V(22.299, 65.45, 22.299), Middle = V(0, -27.275, 0) },
	P2 = { Size = V(23.3, 65.65, 20.414), Middle = V(0, -27.175, 0) },
	P3 = { Size = V(13.414, 64.4, 23.3), Middle = V(0, -27.8, 0) },
	P4 = { Size = V(21.434, 67.54, 22.434), Middle = V(0, -26.23, 0) },
	Paving1 = { Size = V(466.28, 29.797, 238.36), Middle = V(-0.13203, -21.862, 22.948) },
	Paving2 = { Size = V(465.59, 22.46, 117.46), Middle = V(-0.51389, -25.53, -155.3) },
	Paving3 = { Size = V(464.97, 29.85, 126.76), Middle = V(1.1115, -21.835, -277.75) },
	Q1 = { Size = V(18.3, 64.485, 15.234), Middle = V(0, -27.758, 0) },
	Q2 = { Size = V(18.434, 69.028, 18.218), Middle = V(0, -25.486, 0) },
	Q3 = { Size = V(9.4141, 63.4, 19.084), Middle = V(0, -28.3, 0) },
	Q4 = { Size = V(17.299, 64.25, 17.299), Middle = V(0, -27.875, 0) },
	Q5 = { Size = V(17.434, 62.32, 14.266), Middle = V(0, -28.84, 0) },
	R1 = { Size = V(8.4141, 63.15, 22.888), Middle = V(0, -28.425, 0) },
	R2 = { Size = V(11.294, 61.05, 11.294), Middle = V(0, -29.475, 0) },
	R3 = { Size = V(16.299, 64, 16.299), Middle = V(0, -28, 0) },
	R4 = { Size = V(11.294, 61.05, 11.294), Middle = V(0, -29.475, 0) },
	R5 = { Size = V(8.4141, 63.15, 21.227), Middle = V(0, -28.425, 0) },
	R6 = { Size = V(11.294, 61.05, 11.294), Middle = V(0, -29.475, 0) },
	RedNinja = { Size = V(8.1851, 11.904, 3.8911), Middle = V(0, 5.952, -0.55565) },
	RedNinjaInk = { Size = V(8.3051, 12.016, 4.0004), Middle = V(0, 5.9515, -0.55405) },
	RoundA = { Size = V(23.699, 39.327, 23.487), Middle = V(0, 15.663, 0) },
	RoundB = { Size = V(21.699, 55.224, 21.505), Middle = V(0, 23.612, 0) },
	RoundC = { Size = V(25.699, 30.392, 25.469), Middle = V(0, 11.196, 0) },
	RoundD = { Size = V(22.699, 43.2, 22.496), Middle = V(0, 17.6, 0) },
	RuinFar1 = { Size = V(23.396, 26.054, 24.111), Middle = V(-0.17074, 5.8728, 0.014628) },
	RuinFar10 = { Size = V(23.143, 38.129, 24.324), Middle = V(0.34571, 11.605, 0.0018291) },
	RuinFar11 = { Size = V(22.472, 30.874, 22.537), Middle = V(0.27398, 8.2007, -0.2323) },
	RuinFar12 = { Size = V(24.156, 34.309, 24.643), Middle = V(0.35699, 9.8453, 0.61849) },
	RuinFar2 = { Size = V(24.17, 29.977, 24.105), Middle = V(-0.11694, 7.8524, 0.41445) },
	RuinFar3 = { Size = V(25.487, 27.543, 24.865), Middle = V(0.27027, 6.2393, -0.1531) },
	RuinFar4 = { Size = V(22.422, 28.959, 21.577), Middle = V(0.031218, 7.3198, 0.40984) },
	RuinFar5 = { Size = V(19.937, 30.402, 20.268), Middle = V(0.051552, 8.1094, -0.4134) },
	RuinFar6 = { Size = V(26.198, 39.836, 26.586), Middle = V(0, 12.799, 0.48033) },
	RuinFar7 = { Size = V(21.155, 39.69, 21.759), Middle = V(0.11115, 12.463, 0.20842) },
	RuinFar8 = { Size = V(24.776, 32.559, 25.993), Middle = V(-0.048291, 9.5165, 0.28162) },
	RuinFar9 = { Size = V(19.879, 25, 20.097), Middle = V(-0.71092, 5.2164, 0) },
	RuinLeaf1 = { Size = V(22.731, 28.165, 21.883), Middle = V(0, 6.9295, -0.14144) },
	RuinLeaf10 = { Size = V(19.82, 25.603, 19.727), Middle = V(-0.30024, 5.988, -0.85458) },
	RuinLeaf2 = { Size = V(17.225, 35.636, 18.016), Middle = V(-0.055907, 10.793, 0.29206) },
	RuinLeaf3 = { Size = V(23.554, 28.893, 20.974), Middle = V(0.88109, 7.5234, 0.089906) },
	RuinLeaf4 = { Size = V(19.947, 25.116, 20.349), Middle = V(-0.19675, 5.541, 0.19974) },
	RuinLeaf5 = { Size = V(23.085, 23.659, 21.826), Middle = V(-0.2287, 4.3251, 0.64763) },
	RuinLeaf6 = { Size = V(24.18, 27.372, 23.861), Middle = V(-0.43615, 6.0029, -0.1303) },
	RuinLeaf7 = { Size = V(21.234, 35.528, 23.21), Middle = V(0.41717, 10.925, 0.058995) },
	RuinLeaf8 = { Size = V(16.51, 36.886, 16.214), Middle = V(0.46355, 11.201, -0.41963) },
	RuinLeaf9 = { Size = V(18.741, 22.184, 19.901), Middle = V(0.029339, 3.8261, 0.64936) },
	RuinRoundA = { Size = V(21.821, 32.887, 23.487), Middle = V(0.93928, 11.714, 0) },
	RuinRoundB = { Size = V(21.699, 48.903, 21.505), Middle = V(0, 19.368, 0) },
	RuinRoundC = { Size = V(25.404, 24.748, 25.469), Middle = V(0.14766, 7.5101, 0) },
	RuinRoundD = { Size = V(22.699, 36.21, 22.496), Middle = V(0, 13.08, 0) },
	RuinTownA = { Size = V(23.871, 36.759, 24.128), Middle = V(-0.099013, 13, -0.17464) },
	RuinTownB = { Size = V(23.858, 33.664, 22.69), Middle = V(0.44757, 11.411, 0.42301) },
	RuinTownC = { Size = V(25.034, 32.074, 25.586), Middle = V(0.013482, 10.695, -0.031005) },
	RuinTownD = { Size = V(22.236, 48.543, 21.561), Middle = V(0.42543, 19.502, -0.020612) },
	RuinTownE = { Size = V(27.899, 36.675, 26.503), Middle = V(0.51709, 12.825, -0.87972) },
	RuinTownF = { Size = V(22.64, 34.56, 22.185), Middle = V(-0.026955, 12.554, -0.67005) },
	Shadow1 = { Size = V(6.5558, 13.028, 4.5279), Middle = V(0.17935, 6.5128, -0.20415) },
	Shadow10 = { Size = V(6.1303, 11.155, 3.4889), Middle = V(0.033359, 5.5776, -0.45715) },
	Shadow10Ink = { Size = V(6.3151, 11.349, 3.6698), Middle = V(0.040876, 5.5808, -0.44991) },
	Shadow1Ink = { Size = V(6.753, 13.212, 4.7105), Middle = V(0.17807, 6.5125, -0.19953) },
	Shadow2 = { Size = V(5.8599, 8.7085, 5.5405), Middle = V(0.048128, 4.2607, 0.43657) },
	Shadow2Ink = { Size = V(6.0542, 8.8997, 5.7346), Middle = V(0.045382, 4.2647, 0.43379) },
	Shadow3 = { Size = V(7.3272, 12.796, 5.8608), Middle = V(0.35683, 6.3982, -0.54432) },
	Shadow3Ink = { Size = V(7.5113, 12.988, 6.0546), Middle = V(0.36332, 6.4004, -0.54123) },
	Shadow4 = { Size = V(5.61, 11.324, 3.3879), Middle = V(0, 5.6622, -0.38763) },
	Shadow4Ink = { Size = V(5.7798, 11.511, 3.4842), Middle = V(0, 5.662, -0.42214) },
	Shadow5 = { Size = V(5.3994, 8.653, 5.9397), Middle = V(-0.10461, 2.2065, 0.68701) },
	Shadow5Ink = { Size = V(5.5928, 8.8442, 6.1325), Middle = V(-0.10771, 2.2109, 0.68481) },
	Shadow6 = { Size = V(5.346, 10.93, 4.5863), Middle = V(0.10524, 5.465, 0) },
	Shadow6Ink = { Size = V(5.5329, 11.117, 4.7597), Middle = V(0.098849, 5.4649, 0) },
	Shadow7 = { Size = V(5.6759, 10.765, 4.3058), Middle = V(0.10875, 5.3825, 0.041322) },
	Shadow7Ink = { Size = V(5.8625, 10.957, 4.4714), Middle = V(0.10227, 5.3849, 0.041681) },
	Shadow8 = { Size = V(6.1401, 10.927, 3.4924), Middle = V(0.038224, 5.4637, -0.57537) },
	Shadow8Ink = { Size = V(6.3149, 11.12, 3.6491), Middle = V(0.040775, 5.4665, -0.58053) },
	Shadow9 = { Size = V(6.3291, 11.756, 3.5104), Middle = V(0.13276, 5.8782, -0.59637) },
	Shadow9Ink = { Size = V(6.5045, 11.929, 3.6791), Middle = V(0.13558, 5.8709, -0.59555) },
	Solid_CrossAL_0 = { Size = V(7.4, 1.65, 7.4), Middle = V(0, 0.225, 0) },
	Solid_CrossAR_0 = { Size = V(7.4, 1.65, 7.4), Middle = V(0, 0.225, 0) },
	Solid_CrossZL_0 = { Size = V(7.4, 1.65, 7.4), Middle = V(0, 0.225, 0) },
	Solid_CrossZR_0 = { Size = V(7.4, 1.65, 7.4), Middle = V(0, 0.225, 0) },
	Solid_Home = { Size = V(96.8, 6, 86.4), Middle = V(0, -3, 43.2) },
	Solid_Hub_0 = { Size = V(64, 3.68, 28), Middle = V(0, 1.24, 0) },
	Solid_Hub_1 = { Size = V(5.2, 7.4, 4.9455), Middle = V(-17.424, 6.78, 0) },
	Solid_Hub_2 = { Size = V(5.2, 7.4, 4.9455), Middle = V(17.424, 6.78, 0) },
	Solid_Hub_3 = { Size = V(8.8, 5, 8.3693), Middle = V(0, 5.58, 0) },
	Solid_Hub_4 = { Size = V(12.8, 4.3, 12.8), Middle = V(0, 9.83, 0) },
	Solid_L1_0 = { Size = V(21, 5.3193, 20.974), Middle = V(0, 2.0596, 0) },
	Solid_L2_0 = { Size = V(22, 3.867, 25.169), Middle = V(0, 1.3335, 0) },
	Solid_L2_1 = { Size = V(11.72, 4.6946, 14.889), Middle = V(0, 4.9143, 0) },
	Solid_L3_0 = { Size = V(21, 6.05, 21), Middle = V(0, 2.425, 0) },
	Solid_L4_0 = { Size = V(20, 4.8473, 18.877), Middle = V(0, 1.8237, 0) },
	Solid_M1_0 = { Size = V(17, 2.911, 15.563), Middle = V(0, 0.85552, 0) },
	Solid_M2_0 = { Size = V(12, 3.6, 17.638), Middle = V(0, 1.2, 0) },
	Solid_M3_0 = { Size = V(18, 3.273, 18.675), Middle = V(0, 1.0365, 0) },
	Solid_M3_1 = { Size = V(4.3336, 2.2, 4.3336), Middle = V(0, 3.773, 0) },
	Solid_M3_2 = { Size = V(6.9336, 2.4027, 6.9336), Middle = V(0, 5.4744, 0) },
	Solid_M4_0 = { Size = V(16, 4.9, 16), Middle = V(0, 1.55, 0) },
	Solid_M5_0 = { Size = V(16, 3.8681, 14.525), Middle = V(0, 1.3341, 0) },
	Solid_P1_0 = { Size = V(21, 6.05, 21), Middle = V(0, 2.425, 0) },
	Solid_P2_0 = { Size = V(22, 5.1, 20), Middle = V(0, 1.95, 0) },
	Solid_P3_0 = { Size = V(13, 3.85, 22), Middle = V(0, 1.325, 0) },
	Solid_P4_0 = { Size = V(21, 3.7185, 22), Middle = V(0, 1.2592, 0) },
	Solid_P4_1 = { Size = V(11.26, 3.9715, 12.26), Middle = V(0, 4.4042, 0) },
	Solid_Q1_0 = { Size = V(17, 3.9346, 14.82), Middle = V(0, 1.3673, 0) },
	Solid_Q2_0 = { Size = V(18, 3.241, 17.784), Middle = V(0, 1.0205, 0) },
	Solid_Q2_1 = { Size = V(4.2721, 2.2, 4.2721), Middle = V(0, 3.741, 0) },
	Solid_Q2_2 = { Size = V(6.8721, 2.3868, 6.8721), Middle = V(0, 5.4344, 0) },
	Solid_Q3_0 = { Size = V(9, 2.85, 17.784), Middle = V(0, 0.825, 0) },
	Solid_Q4_0 = { Size = V(16, 4.9, 16), Middle = V(0, 1.55, 0) },
	Solid_Q5_0 = { Size = V(17, 2.6541, 13.832), Middle = V(0, 0.72705, 0) },
	Solid_R1_0 = { Size = V(8, 2.6, 21.588), Middle = V(0, 0.7, 0) },
	Solid_R2_0 = { Size = V(7.4, 1.65, 7.4), Middle = V(0, 0.225, 0) },
	Solid_R3_0 = { Size = V(15, 4.65, 15), Middle = V(0, 1.425, 0) },
	Solid_R4_0 = { Size = V(7.4, 1.65, 7.4), Middle = V(0, 0.225, 0) },
	Solid_R5_0 = { Size = V(8, 2.6, 19.927), Middle = V(0, 0.7, 0) },
	Solid_R6_0 = { Size = V(7.4, 1.65, 7.4), Middle = V(0, 0.225, 0) },
	Solid_Start_0 = { Size = V(30, 1.2, 14), Middle = V(0, -0.6, 0) },
	Solid_T1_0 = { Size = V(7.4, 1.65, 7.4), Middle = V(0, 0.225, 0) },
	Solid_T2_0 = { Size = V(8, 2.6, 20.627), Middle = V(0, 0.7, 0) },
	Solid_T3_0 = { Size = V(7.4, 1.65, 7.4), Middle = V(0, 0.225, 0) },
	Solid_T4_0 = { Size = V(17, 5.05, 17), Middle = V(0, 1.925, 0) },
	Solid_T5_0 = { Size = V(7.4, 1.65, 7.4), Middle = V(0, 0.225, 0) },
	Solid_T6_0 = { Size = V(8, 2.6, 13.751), Middle = V(0, 0.7, 0) },
	Start = { Size = V(32.214, 60.04, 16.214), Middle = V(0, -29.98, 0) },
	StreetStrings = { Size = V(96.5, 27.991, 234.71), Middle = V(0, -25.005, -140.38) },
	T1 = { Size = V(11.294, 61.05, 11.294), Middle = V(0, -29.475, 0) },
	T2 = { Size = V(8.4141, 63.15, 21.927), Middle = V(0, -28.425, 0) },
	T3 = { Size = V(11.294, 61.05, 11.294), Middle = V(0, -29.475, 0) },
	T4 = { Size = V(18.299, 64.45, 18.299), Middle = V(0, -27.775, 0) },
	T5 = { Size = V(11.294, 61.05, 11.294), Middle = V(0, -29.475, 0) },
	T6 = { Size = V(8.4141, 63.15, 15.051), Middle = V(0, -28.425, 0) },
	TownA = { Size = V(23.147, 44.05, 20.348), Middle = V(0, 18.025, 0.46086) },
	TownB = { Size = V(21.287, 42.925, 21.313), Middle = V(0, 17.463, 0.47836) },
	TownC = { Size = V(25.007, 41.152, 20.348), Middle = V(0, 16.576, 0.46086) },
	TownD = { Size = V(20.357, 54.7, 20.348), Middle = V(0, 23.35, 0.46086) },
	TownE = { Size = V(25.937, 39.2, 21.313), Middle = V(0, 15.6, 0.47836) },
	TownF = { Size = V(21.287, 42.815, 19.383), Middle = V(0, 17.408, 0.44336) },
	TrapLeaf = { Size = V(3.12, 0.48, 6.3104), Middle = V(1.6, -0.1, 0) },
	Tree1 = { Size = V(18.618, 23.985, 18.207), Middle = V(0.017957, 8.6256, 0.1445) },
	Tree2 = { Size = V(20.331, 27.334, 21.042), Middle = V(-0.045668, 10.258, 0.06747) },
	Tree3 = { Size = V(22.705, 29.92, 23.081), Middle = V(0.19927, 11.8, -0.2083) },
	TreeFar1 = { Size = V(16.953, 27.437, 20.772), Middle = V(-0.084126, 10.406, 0.39438) },
	TreeFar2 = { Size = V(18.469, 30.706, 22.421), Middle = V(-0.53589, 12.189, 0.92018) },
} :: { [string]: { Size: Vector3, Middle: Vector3 } }

-- The simple invisible shapes that players stand on, for each roof.
VillageData.Solids = {
	CrossAL = { "Solid_CrossAL_0" },
	CrossAR = { "Solid_CrossAR_0" },
	CrossZL = { "Solid_CrossZL_0" },
	CrossZR = { "Solid_CrossZR_0" },
	Hub = { "Solid_Hub_0", "Solid_Hub_1", "Solid_Hub_2", "Solid_Hub_3", "Solid_Hub_4" },
	L1 = { "Solid_L1_0" },
	L2 = { "Solid_L2_0", "Solid_L2_1" },
	L3 = { "Solid_L3_0" },
	L4 = { "Solid_L4_0" },
	M1 = { "Solid_M1_0" },
	M2 = { "Solid_M2_0" },
	M3 = { "Solid_M3_0", "Solid_M3_1", "Solid_M3_2" },
	M4 = { "Solid_M4_0" },
	M5 = { "Solid_M5_0" },
	P1 = { "Solid_P1_0" },
	P2 = { "Solid_P2_0" },
	P3 = { "Solid_P3_0" },
	P4 = { "Solid_P4_0", "Solid_P4_1" },
	Q1 = { "Solid_Q1_0" },
	Q2 = { "Solid_Q2_0", "Solid_Q2_1", "Solid_Q2_2" },
	Q3 = { "Solid_Q3_0" },
	Q4 = { "Solid_Q4_0" },
	Q5 = { "Solid_Q5_0" },
	R1 = { "Solid_R1_0" },
	R2 = { "Solid_R2_0" },
	R3 = { "Solid_R3_0" },
	R4 = { "Solid_R4_0" },
	R5 = { "Solid_R5_0" },
	R6 = { "Solid_R6_0" },
	Start = { "Solid_Start_0" },
	T1 = { "Solid_T1_0" },
	T2 = { "Solid_T2_0" },
	T3 = { "Solid_T3_0" },
	T4 = { "Solid_T4_0" },
	T5 = { "Solid_T5_0" },
	T6 = { "Solid_T6_0" },
} :: { [string]: { string } }

-- The roofs of each stage. The start, the market roof in the middle and the finish never move.
VillageData.Stages = {
	{ -- Stage 1
		{ Model = "Start", X = 0, Along = 10, Up = 0, Wide = 1, Long = 1 },
		{ Model = "Hub", X = 0, Along = 147, Up = 4, Wide = 1, Long = 1 },
		{ Model = "L1", X = -26, Along = 32.6903, Up = 1.22, Wide = 1.12, Long = 1.115 },
		{ Model = "L2", X = -31, Along = 62.409, Up = 2.44, Wide = 1.12, Long = 1.115 },
		{ Model = "L3", X = -29, Along = 92.1974, Up = 1.86, Wide = 1.12, Long = 1.12 },
		{ Model = "L4", X = -25, Along = 118.479, Up = 3.08, Wide = 1.12, Long = 1.115 },
		{ Model = "M1", X = 3, Along = 29.5625, Up = 0.87, Wide = 1.12, Long = 1.152 },
		{ Model = "M2", X = -3, Along = 52.2825, Up = 2.03, Wide = 1.12, Long = 1.152 },
		{ Model = "M3", X = 3, Along = 76.795, Up = 1.4, Wide = 1.12, Long = 1.152 },
		{ Model = "M4", X = -2, Along = 100.11, Up = 2.87, Wide = 1.12, Long = 1.12 },
		{ Model = "M5", X = 0, Along = 121.035, Up = 3.43, Wide = 1.12, Long = 1.152 },
		{ Model = "R1", X = 25, Along = 30.1, Up = 0.83, Wide = 1.12, Long = 1.214 },
		{ Model = "R2", X = 29, Along = 51.5441, Up = 2.26, Wide = 1.12, Long = 1.12 },
		{ Model = "R3", X = 25, Along = 67.8033, Up = 1.59, Wide = 1.12, Long = 1.12 },
		{ Model = "R4", X = 30, Along = 83.7833, Up = 2.95, Wide = 1.12, Long = 1.12 },
		{ Model = "R5", X = 27, Along = 104.22, Up = 2.64, Wide = 1.12, Long = 1.214 },
		{ Model = "R6", X = 24, Along = 124.656, Up = 4.07, Wide = 1.12, Long = 1.12 },
		{ Model = "P1", X = -24, Along = 176.76, Up = 4.84, Wide = 1.12, Long = 1.12 },
		{ Model = "P2", X = -31, Along = 203.689, Up = 6.28, Wide = 1.12, Long = 1.117 },
		{ Model = "P3", X = -26, Along = 231.143, Up = 5.62, Wide = 1.12, Long = 1.117 },
		{ Model = "P4", X = -22, Along = 259.714, Up = 6.76, Wide = 1.12, Long = 1.117 },
		{ Model = "Q1", X = 0, Along = 173.371, Up = 5.4, Wide = 1.12, Long = 1.157 },
		{ Model = "Q2", X = 5, Along = 196.026, Up = 4.7, Wide = 1.12, Long = 1.157 },
		{ Model = "Q3", X = -3, Along = 220.396, Up = 6.1, Wide = 1.12, Long = 1.157 },
		{ Model = "Q4", X = 2, Along = 243.441, Up = 5.4, Wide = 1.12, Long = 1.12 },
		{ Model = "Q5", X = 0, Along = 264.201, Up = 6.8, Wide = 1.12, Long = 1.157 },
		{ Model = "T1", X = 24, Along = 169.294, Up = 5.13, Wide = 1.12, Long = 1.12 },
		{ Model = "T2", X = 30, Along = 190.46, Up = 6.44, Wide = 1.12, Long = 1.262 },
		{ Model = "T3", X = 25, Along = 211.749, Up = 7.51, Wide = 1.12, Long = 1.12 },
		{ Model = "T4", X = 29, Along = 229.109, Up = 6.49, Wide = 1.12, Long = 1.12 },
		{ Model = "T5", X = 24, Along = 246.206, Up = 7.5, Wide = 1.12, Long = 1.12 },
		{ Model = "T6", X = 20, Along = 263.175, Up = 7.13, Wide = 1.12, Long = 1.262 },
		{ Model = "CrossAL", X = -13.5, Along = 79.8724, Up = 1.92, Wide = 1.12, Long = 1.12 },
		{ Model = "CrossAR", X = 15.5, Along = 118.748, Up = 3.75, Wide = 1.12, Long = 1.12 },
		{ Model = "CrossZL", X = -12.5, Along = 238.465, Up = 5.51, Wide = 1.12, Long = 1.12 },
		{ Model = "CrossZR", X = 14, Along = 233.924, Up = 5.945, Wide = 1.12, Long = 1.12 },
	},
	{ -- Stage 2
		{ Model = "Start", X = 0, Along = 10, Up = 0, Wide = 1, Long = 1 },
		{ Model = "Hub", X = 0, Along = 147, Up = 4, Wide = 1, Long = 1 },
		{ Model = "R3", X = -24, Along = 22.1066, Up = -0.16, Wide = 0.8667, Long = 0.8667 },
		{ Model = "CrossAL", X = -26, Along = 36.1982, Up = 1.49, Wide = 1.05, Long = 1.05 },
		{ Model = "L1", X = -32, Along = 50.4331, Up = 0.73, Wide = 0.619, Long = 0.62 },
		{ Model = "L3", X = -27.35, Along = 67.283, Up = 2.38, Wide = 0.619, Long = 0.619 },
		{ Model = "R4", X = -32, Along = 80.7348, Up = 1.62, Wide = 1.05, Long = 1.05 },
		{ Model = "L4", X = -26, Along = 94.9676, Up = 3.27, Wide = 0.65, Long = 0.6887 },
		{ Model = "R3", X = -30.65, Along = 111.815, Up = 2.51, Wide = 0.8667, Long = 0.8667 },
		{ Model = "CrossAL", X = -26, Along = 125.267, Up = 4.16, Wide = 1.05, Long = 1.05 },
		{ Model = "Q1", X = 1.65, Along = 27.0864, Up = -0.1, Wide = 0.7647, Long = 0.8772 },
		{ Model = "M1", X = -3, Along = 43.6727, Up = 1.6, Wide = 0.7647, Long = 0.8353 },
		{ Model = "M4", X = 3, Along = 60.2591, Up = 0.9, Wide = 0.8125, Long = 0.8125 },
		{ Model = "M2", X = -1.65, Along = 77.6045, Up = 2.6, Wide = 0.6667, Long = 0.8255 },
		{ Model = "M5", X = 3, Along = 94.9709, Up = 1.9, Wide = 0.8125, Long = 0.895 },
		{ Model = "R2", X = -3, Along = 108.942, Up = 3.6, Wide = 1.05, Long = 1.05 },
		{ Model = "Q1", X = 1.65, Along = 122.914, Up = 2.9, Wide = 0.7647, Long = 0.8772 },
		{ Model = "R3", X = 24, Along = 22.7871, Up = 1.1, Wide = 0.8667, Long = 0.8667 },
		{ Model = "R2", X = 31, Along = 35.5825, Up = 0.4, Wide = 1.05, Long = 1.05 },
		{ Model = "R1", X = 25, Along = 51.7271, Up = 2.1, Wide = 1, Long = 0.77 },
		{ Model = "M1", X = 29.65, Along = 71.6586, Up = 1.4, Wide = 0.7647, Long = 0.9536 },
		{ Model = "R6", X = 25, Along = 87.1641, Up = 3.1, Wide = 1.05, Long = 1.05 },
		{ Model = "R5", X = 31, Along = 103.309, Up = 2.4, Wide = 1, Long = 0.8341 },
		{ Model = "R3", X = 26.35, Along = 122.3, Up = 4.1, Wide = 0.8667, Long = 0.8667 },
		{ Model = "P2", X = -26.35, Along = 171.776, Up = 4.97, Wide = 0.5909, Long = 0.65 },
		{ Model = "T3", X = -31, Along = 186.437, Up = 4.15, Wide = 1.05, Long = 1.05 },
		{ Model = "Q5", X = -25, Along = 201.099, Up = 5.72, Wide = 0.7647, Long = 0.9398 },
		{ Model = "P3", X = -29.65, Along = 219.155, Up = 4.9, Wide = 0.6154, Long = 0.6618 },
		{ Model = "T1", X = -25, Along = 234.57, Up = 6.47, Wide = 1.05, Long = 1.05 },
		{ Model = "P1", X = -31, Along = 247.948, Up = 5.65, Wide = 0.619, Long = 0.619 },
		{ Model = "P2", X = -26.35, Along = 265.224, Up = 7.22, Wide = 0.5909, Long = 0.65 },
		{ Model = "Q5", X = -1.65, Along = 171.092, Up = 3.77, Wide = 0.7647, Long = 0.9398 },
		{ Model = "Q3", X = 3, Along = 188.465, Up = 5.35, Wide = 0.8889, Long = 0.8187 },
		{ Model = "T5", X = -3, Along = 202.95, Up = 4.53, Wide = 1.05, Long = 1.05 },
		{ Model = "M4", X = 1.65, Along = 216.131, Up = 6.1, Wide = 0.8125, Long = 0.8125 },
		{ Model = "Q1", X = -3, Along = 232.723, Up = 5.28, Wide = 0.7647, Long = 0.8772 },
		{ Model = "Q4", X = 3, Along = 249.315, Up = 6.85, Wide = 0.8125, Long = 0.8125 },
		{ Model = "Q5", X = -1.65, Along = 265.908, Up = 6.03, Wide = 0.7647, Long = 0.9398 },
		{ Model = "T2", X = 28.65, Along = 172.362, Up = 3.77, Wide = 1, Long = 0.7059 },
		{ Model = "T3", X = 24, Along = 187.583, Up = 5.35, Wide = 1.05, Long = 1.05 },
		{ Model = "M5", X = 30, Along = 202.05, Up = 4.53, Wide = 0.8125, Long = 0.895 },
		{ Model = "T4", X = 25.35, Along = 219.132, Up = 6.1, Wide = 0.7647, Long = 0.7647 },
		{ Model = "T1", X = 30, Along = 232.832, Up = 5.28, Wide = 1.05, Long = 1.05 },
		{ Model = "Q1", X = 24, Along = 247.299, Up = 6.85, Wide = 0.7647, Long = 0.8772 },
		{ Model = "T2", X = 28, Along = 265.161, Up = 6.03, Wide = 1, Long = 0.7059 },
		{ Model = "CrossAL", X = -16, Along = 37.4677, Up = 1.54, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossAR", X = 14, Along = 122.115, Up = 3.5, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossZL", X = -14, Along = 171.092, Up = 4.37, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossZR", X = 14, Along = 214.549, Up = 6.1, Wide = 0.8919, Long = 0.8919 },
	},
	{ -- Stage 3
		{ Model = "Start", X = 0, Along = 10, Up = 0, Wide = 1, Long = 1 },
		{ Model = "Hub", X = 0, Along = 147, Up = 4, Wide = 1, Long = 1 },
		{ Model = "L1", X = -23.8, Along = 26.684, Up = 1.2, Wide = 0.6, Long = 0.62 },
		{ Model = "L1", X = -25.4, Along = 43.7348, Up = 0.3, Wide = 0.6, Long = 0.62 },
		{ Model = "R4", X = -32.6, Along = 58.1172, Up = 2.2, Wide = 1.05, Long = 1.05 },
		{ Model = "L4", X = -27.02, Along = 72.3488, Up = 1.3, Wide = 0.63, Long = 0.6675 },
		{ Model = "R3", X = -32.6, Along = 88.9953, Up = 3.2, Wide = 0.84, Long = 0.84 },
		{ Model = "Deck", X = -25.4, Along = 105.603, Up = 2.3, Wide = 0.9, Long = 0.9 },
		{ Model = "L1", X = -30.98, Along = 122.451, Up = 4.2, Wide = 0.6, Long = 0.62 },
		{ Model = "M4", X = 1.98, Along = 27.9, Up = 1.27, Wide = 0.7875, Long = 0.7875 },
		{ Model = "Deck", X = -3.6, Along = 45.1, Up = 0.44, Wide = 0.9, Long = 0.9 },
		{ Model = "M5", X = 3.6, Along = 63.325, Up = 2.41, Wide = 0.7875, Long = 1.009 },
		{ Model = "P2", X = -1.98, Along = 82.575, Up = 1.59, Wide = 0.58, Long = 0.7325 },
		{ Model = "Q1", X = 3.6, Along = 101.825, Up = 3.56, Wide = 0.7412, Long = 0.9885 },
		{ Model = "M1", X = -3.6, Along = 121.075, Up = 2.73, Wide = 0.7412, Long = 0.9414 },
		{ Model = "R1", X = 21.5, Along = 26.7598, Up = -0.2, Wide = 1, Long = 0.6537 },
		{ Model = "M1", X = 31.6, Along = 43.7982, Up = 1.7, Wide = 0.7412, Long = 0.8096 },
		{ Model = "R6", X = 24.4, Along = 57.612, Up = 0.8, Wide = 1.05, Long = 1.05 },
		{ Model = "R5", X = 29.98, Along = 72.0687, Up = 2.7, Wide = 1, Long = 0.7082 },
		{ Model = "R3", X = 24.4, Along = 88.9813, Up = 1.8, Wide = 0.84, Long = 0.84 },
		{ Model = "Deck", X = 31.6, Along = 105.223, Up = 3.7, Wide = 0.9, Long = 0.9 },
		{ Model = "R1", X = 26.02, Along = 122.262, Up = 2.8, Wide = 1, Long = 0.6537 },
		{ Model = "Q5", X = -26.02, Along = 171.352, Up = 3.67, Wide = 0.7412, Long = 0.9109 },
		{ Model = "Deck", X = -31.6, Along = 188.004, Up = 5.45, Wide = 0.9, Long = 0.9 },
		{ Model = "T1", X = -24.4, Along = 202.19, Up = 4.42, Wide = 1.05, Long = 1.05 },
		{ Model = "P1", X = -29.98, Along = 215.288, Up = 6.2, Wide = 0.6, Long = 0.6 },
		{ Model = "P2", X = -24.4, Along = 231.94, Up = 5.17, Wide = 0.58, Long = 0.63 },
		{ Model = "L1", X = -31.6, Along = 248.794, Up = 6.95, Wide = 0.6, Long = 0.62 },
		{ Model = "Q5", X = -26.02, Along = 265.648, Up = 5.92, Wide = 0.7412, Long = 0.9109 },
		{ Model = "T5", X = -1.98, Along = 169.442, Up = 5.08, Wide = 1.05, Long = 1.05 },
		{ Model = "L4", X = 3.6, Along = 184.185, Up = 4.05, Wide = 0.63, Long = 0.6675 },
		{ Model = "Q1", X = -3.6, Along = 201.342, Up = 5.83, Wide = 0.7412, Long = 0.8502 },
		{ Model = "Q4", X = 1.98, Along = 218.5, Up = 4.8, Wide = 0.7875, Long = 0.7875 },
		{ Model = "Q5", X = -3.6, Along = 235.657, Up = 6.58, Wide = 0.7412, Long = 0.9109 },
		{ Model = "Deck", X = 3.6, Along = 252.815, Up = 5.55, Wide = 0.9, Long = 0.9 },
		{ Model = "T5", X = -1.98, Along = 267.557, Up = 7.33, Wide = 1.05, Long = 1.05 },
		{ Model = "M5", X = 28.98, Along = 171.079, Up = 5.08, Wide = 0.7875, Long = 0.8675 },
		{ Model = "Deck", X = 23.4, Along = 187.458, Up = 4.05, Wide = 0.9, Long = 0.9 },
		{ Model = "T1", X = 30.6, Along = 201.369, Up = 5.83, Wide = 1.05, Long = 1.05 },
		{ Model = "Q1", X = 25.02, Along = 215.333, Up = 4.8, Wide = 0.7412, Long = 0.8502 },
		{ Model = "T2", X = 30.6, Along = 232.468, Up = 6.58, Wide = 1, Long = 0.6842 },
		{ Model = "M1", X = 23.4, Along = 249.604, Up = 5.55, Wide = 0.7412, Long = 0.8096 },
		{ Model = "M5", X = 28.98, Along = 265.983, Up = 7.33, Wide = 0.7875, Long = 0.8675 },
		{ Model = "CrossAL", X = -15, Along = 54.2996, Up = 0.37, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossAR", X = 16, Along = 62.8406, Up = 1.6, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossZL", X = -16, Along = 197.242, Up = 5.12, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossZR", X = 13, Along = 213.594, Up = 4.8, Wide = 0.8919, Long = 0.8919 },
	},
	{ -- Stage 4
		{ Model = "Start", X = 0, Along = 10, Up = 0, Wide = 1, Long = 1 },
		{ Model = "Hub", X = 0, Along = 147, Up = 4, Wide = 1, Long = 1 },
		{ Model = "R4", X = -21.385, Along = 23.1786, Up = -0.3, Wide = 1.05, Long = 1.05 },
		{ Model = "Deck", X = -24.8, Along = 38.0636, Up = 1.8, Wide = 0.8571, Long = 0.8571 },
		{ Model = "R3", X = -33.2, Along = 54.7986, Up = 0.7, Wide = 0.8, Long = 0.8 },
		{ Model = "CrossAL", X = -26.69, Along = 68.1845, Up = 2.8, Wide = 1.05, Long = 1.05 },
		{ Model = "L1", X = -33.2, Along = 85.689, Up = 1.7, Wide = 0.58, Long = 0.8229 },
		{ Model = "M5", X = -24.8, Along = 107.282, Up = 3.8, Wide = 0.75, Long = 1.096 },
		{ Model = "R4", X = -31.31, Along = 124.115, Up = 2.7, Wide = 1.05, Long = 1.05 },
		{ Model = "M5", X = 2.31, Along = 28.9739, Up = -0.23, Wide = 0.75, Long = 0.9603 },
		{ Model = "P2", X = -4.2, Along = 48.1543, Up = 1.94, Wide = 0.58, Long = 0.7206 },
		{ Model = "Q1", X = 4.2, Along = 67.3346, Up = 0.91, Wide = 0.7059, Long = 0.9411 },
		{ Model = "Deck", X = -2.31, Along = 85.3085, Up = 3.09, Wide = 0.8571, Long = 0.8571 },
		{ Model = "M4", X = 4.2, Along = 102.297, Up = 2.06, Wide = 0.75, Long = 0.75 },
		{ Model = "M2", X = -4.2, Along = 120.189, Up = 4.23, Wide = 0.6667, Long = 0.8857 },
		{ Model = "R6", X = 21.385, Along = 21.656, Up = 1.24, Wide = 1.05, Long = 1.05 },
		{ Model = "R5", X = 32.07, Along = 32.59, Up = 0.09, Wide = 1, Long = 0.6745 },
		{ Model = "Deck", X = 23.8, Along = 49.3274, Up = 2.13, Wide = 0.8571, Long = 0.8571 },
		{ Model = "R2", X = 30.31, Along = 63.2132, Up = 0.98, Wide = 1.05, Long = 1.05 },
		{ Model = "R1", X = 23.8, Along = 77.4263, Up = 3.02, Wide = 1, Long = 0.6226 },
		{ Model = "Q1", X = 32.2, Along = 94.1637, Up = 1.87, Wide = 0.7059, Long = 0.8097 },
		{ Model = "R6", X = 25.69, Along = 108.05, Up = 3.91, Wide = 1.05, Long = 1.05 },
		{ Model = "R5", X = 32.2, Along = 122.263, Up = 2.76, Wide = 1, Long = 0.6745 },
		{ Model = "T1", X = -25.69, Along = 169.885, Up = 5.17, Wide = 1.05, Long = 1.05 },
		{ Model = "Q5", X = -32.2, Along = 185.437, Up = 3.95, Wide = 0.7059, Long = 0.9661 },
		{ Model = "P2", X = -23.8, Along = 204.024, Up = 5.92, Wide = 0.58, Long = 0.6905 },
		{ Model = "T3", X = -30.31, Along = 219.813, Up = 4.7, Wide = 1.05, Long = 1.05 },
		{ Model = "Q5", X = -23.8, Along = 235.365, Up = 6.67, Wide = 0.7059, Long = 0.9661 },
		{ Model = "Deck", X = -32.2, Along = 253.047, Up = 5.45, Wide = 0.8571, Long = 0.8571 },
		{ Model = "T1", X = -25.69, Along = 267.917, Up = 7.42, Wide = 1.05, Long = 1.05 },
		{ Model = "Q1", X = -2.31, Along = 171.255, Up = 3.58, Wide = 0.7059, Long = 0.8097 },
		{ Model = "Deck", X = 4.2, Along = 187.51, Up = 5.55, Wide = 0.8571, Long = 0.8571 },
		{ Model = "Q5", X = -4.2, Along = 203.765, Up = 4.33, Wide = 0.7059, Long = 0.8675 },
		{ Model = "Q3", X = 2.31, Along = 220.741, Up = 6.3, Wide = 0.8889, Long = 0.7557 },
		{ Model = "T5", X = -4.2, Along = 235.204, Up = 5.08, Wide = 1.05, Long = 1.05 },
		{ Model = "P2", X = 4.2, Along = 249.29, Up = 7.05, Wide = 0.58, Long = 0.62 },
		{ Model = "Q1", X = -2.31, Along = 265.745, Up = 5.83, Wide = 0.7059, Long = 0.8097 },
		{ Model = "T1", X = 29.31, Along = 169.885, Up = 3.58, Wide = 1.05, Long = 1.05 },
		{ Model = "L1", X = 22.8, Along = 185.915, Up = 5.55, Wide = 0.58, Long = 0.6823 },
		{ Model = "T2", X = 31.2, Along = 205.465, Up = 4.33, Wide = 1, Long = 0.717 },
		{ Model = "T3", X = 24.69, Along = 221.383, Up = 6.3, Wide = 1.05, Long = 1.05 },
		{ Model = "M5", X = 31.2, Along = 236.856, Up = 5.08, Wide = 0.75, Long = 0.9091 },
		{ Model = "Deck", X = 22.8, Along = 254.458, Up = 7.05, Wide = 0.8571, Long = 0.8571 },
		{ Model = "T1", X = 27.885, Along = 269.343, Up = 5.83, Wide = 1.05, Long = 1.05 },
		{ Model = "CrossAL", X = -14, Along = 118.669, Up = 4.02, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossAR", X = 12, Along = 54.8183, Up = 1.52, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossZL", X = -12, Along = 229.524, Up = 5.88, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossZR", X = 11, Along = 261.808, Up = 7.05, Wide = 0.8919, Long = 0.8919 },
	},
	{ -- Stage 5
		{ Model = "Start", X = 0, Along = 10, Up = 0, Wide = 1, Long = 1 },
		{ Model = "Hub", X = 0, Along = 147, Up = 4, Wide = 1, Long = 1 },
		{ Model = "R3", X = -22.8, Along = 23.8143, Up = 1.34, Wide = 0.7067, Long = 0.7067 },
		{ Model = "CrossAL", X = -24.6, Along = 37.9425, Up = -0.01, Wide = 1.05, Long = 1.05 },
		{ Model = "Q5", X = -33.4, Along = 51.8233, Up = 2.23, Wide = 0.6529, Long = 0.8025 },
		{ Model = "L3", X = -26.58, Along = 68.4481, Up = 0.88, Wide = 0.58, Long = 0.58 },
		{ Model = "R4", X = -33.4, Along = 81.8443, Up = 3.12, Wide = 1.05, Long = 1.05 },
		{ Model = "Deck", X = -24.6, Along = 95.7252, Up = 1.77, Wide = 0.7929, Long = 0.7929 },
		{ Model = "R3", X = -31.42, Along = 111.554, Up = 4.01, Wide = 0.7067, Long = 0.7067 },
		{ Model = "CrossAL", X = -24.6, Along = 124.058, Up = 2.66, Wide = 1.05, Long = 1.05 },
		{ Model = "Q1", X = 2.42, Along = 27.362, Up = 1.4, Wide = 0.6235, Long = 0.7152 },
		{ Model = "Deck", X = -4.4, Along = 43.274, Up = 0.1, Wide = 0.7929, Long = 0.7929 },
		{ Model = "M4", X = 4.4, Along = 58.6631, Up = 2.4, Wide = 0.6625, Long = 0.6625 },
		{ Model = "M2", X = -2.42, Along = 74.5161, Up = 1.1, Wide = 0.636, Long = 0.6731 },
		{ Model = "M5", X = 4.4, Along = 90.8141, Up = 3.4, Wide = 0.6625, Long = 0.7298 },
		{ Model = "M1", X = -4.4, Along = 106.726, Up = 2.1, Wide = 0.6529, Long = 0.7133 },
		{ Model = "Q1", X = 2.42, Along = 122.638, Up = 4.4, Wide = 0.6235, Long = 0.7152 },
		{ Model = "R3", X = 22.8, Along = 24.0406, Up = -0.46, Wide = 0.7067, Long = 0.7067 },
		{ Model = "R2", X = 32.4, Along = 34.7638, Up = 1.79, Wide = 1.05, Long = 1.05 },
		{ Model = "L1", X = 23.6, Along = 49.9452, Up = 0.43, Wide = 0.58, Long = 0.62 },
		{ Model = "M1", X = 30.42, Along = 66.9549, Up = 2.68, Wide = 0.6235, Long = 0.6811 },
		{ Model = "R6", X = 23.6, Along = 81.2195, Up = 1.32, Wide = 1.05, Long = 1.05 },
		{ Model = "Deck", X = 32.4, Along = 95.2615, Up = 3.57, Wide = 0.7929, Long = 0.7929 },
		{ Model = "R3", X = 25.58, Along = 111.242, Up = 2.21, Wide = 0.7067, Long = 0.7067 },
		{ Model = "R2", X = 32.4, Along = 123.916, Up = 4.46, Wide = 1.05, Long = 1.05 },
		{ Model = "P2", X = -25.58, Along = 171.95, Up = 3.48, Wide = 0.58, Long = 0.62 },
		{ Model = "Deck", X = -32.4, Along = 188.451, Up = 5.65, Wide = 0.7929, Long = 0.7929 },
		{ Model = "Q5", X = -23.6, Along = 204.051, Up = 4.22, Wide = 0.6235, Long = 0.7663 },
		{ Model = "P3", X = -30.42, Along = 220.152, Up = 6.4, Wide = 0.5871, Long = 0.55 },
		{ Model = "T1", X = -23.6, Along = 234.298, Up = 4.97, Wide = 1.05, Long = 1.05 },
		{ Model = "L4", X = -32.4, Along = 248.247, Up = 7.15, Wide = 0.58, Long = 0.62 },
		{ Model = "P2", X = -25.58, Along = 265.05, Up = 5.72, Wide = 0.58, Long = 0.62 },
		{ Model = "Q5", X = -2.42, Along = 171.931, Up = 5.28, Wide = 0.6235, Long = 0.8575 },
		{ Model = "Q1", X = 4.4, Along = 189.072, Up = 3.85, Wide = 0.6529, Long = 0.8381 },
		{ Model = "T5", X = -4.4, Along = 203.552, Up = 6.03, Wide = 1.05, Long = 1.05 },
		{ Model = "M4", X = 2.42, Along = 215.99, Up = 4.6, Wide = 0.6625, Long = 0.6625 },
		{ Model = "Q1", X = -4.4, Along = 232.108, Up = 6.78, Wide = 0.6235, Long = 0.8004 },
		{ Model = "Deck", X = 4.4, Along = 248.588, Up = 5.35, Wide = 0.7929, Long = 0.7929 },
		{ Model = "Q5", X = -2.42, Along = 265.069, Up = 7.53, Wide = 0.6235, Long = 0.8575 },
		{ Model = "T2", X = 29.42, Along = 172.325, Up = 5.28, Wide = 0.954, Long = 0.6133 },
		{ Model = "Deck", X = 22.6, Along = 189.2, Up = 3.85, Wide = 0.7929, Long = 0.7929 },
		{ Model = "M5", X = 31.4, Along = 205.398, Up = 6.03, Wide = 0.6625, Long = 0.7776 },
		{ Model = "T4", X = 24.58, Along = 221.232, Up = 4.6, Wide = 0.6235, Long = 0.6235 },
		{ Model = "T1", X = 31.4, Along = 233.67, Up = 6.78, Wide = 1.05, Long = 1.05 },
		{ Model = "M5", X = 22.6, Along = 247.853, Up = 5.35, Wide = 0.6937, Long = 0.8143 },
		{ Model = "T2", X = 27.816, Along = 265.092, Up = 7.53, Wide = 0.954, Long = 0.6133 },
		{ Model = "CrossAL", X = -16, Along = 42.4474, Up = 0.05, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossAR", X = 14, Along = 81.3517, Up = 2.36, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossZL", X = -12.5, Along = 198.32, Up = 5.12, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossZR", X = 13, Along = 237.904, Up = 5.35, Wide = 0.8919, Long = 0.8919 },
	},
	{ -- Stage 6
		{ Model = "Start", X = 0, Along = 10, Up = 0, Wide = 1, Long = 1 },
		{ Model = "Hub", X = 0, Along = 147, Up = 4, Wide = 1, Long = 1 },
		{ Model = "L1", X = -23.59, Along = 27.7924, Up = -0.5, Wide = 0.58, Long = 0.62 },
		{ Model = "Deck", X = -24.2, Along = 44.7201, Up = 2, Wide = 0.78, Long = 0.78 },
		{ Model = "R4", X = -33.8, Along = 58.0028, Up = 0.5, Wide = 1.05, Long = 1.05 },
		{ Model = "L4", X = -26.36, Along = 72.552, Up = 3, Wide = 0.58, Long = 0.62 },
		{ Model = "R3", X = -33.8, Along = 88.2336, Up = 1.5, Wide = 0.6667, Long = 0.6667 },
		{ Model = "P2", X = -24.2, Along = 103.865, Up = 4, Wide = 0.58, Long = 0.62 },
		{ Model = "L1", X = -31.64, Along = 121.532, Up = 2.5, Wide = 0.58, Long = 0.62 },
		{ Model = "M4", X = 2.64, Along = 27.3, Up = -0.5, Wide = 0.625, Long = 0.625 },
		{ Model = "L1", X = -4.8, Along = 44.5741, Up = 2, Wide = 0.58, Long = 0.6735 },
		{ Model = "M5", X = 4.8, Along = 62.3683, Up = 0.5, Wide = 0.625, Long = 0.7479 },
		{ Model = "R2", X = -2.64, Along = 76.6546, Up = 3, Wide = 1.05, Long = 1.05 },
		{ Model = "Q1", X = 4.8, Along = 90.9408, Up = 1.5, Wide = 0.5882, Long = 0.7329 },
		{ Model = "Deck", X = -4.8, Along = 107.132, Up = 4, Wide = 0.78, Long = 0.78 },
		{ Model = "M4", X = 2.64, Along = 122.7, Up = 2.5, Wide = 0.625, Long = 0.625 },
		{ Model = "R1", X = 21.1, Along = 28.1035, Up = 1.5, Wide = 0.9, Long = 0.5957 },
		{ Model = "Deck", X = 32.8, Along = 44.5893, Up = 0, Wide = 0.78, Long = 0.78 },
		{ Model = "R6", X = 23.2, Along = 58.2484, Up = 2.5, Wide = 1.05, Long = 1.05 },
		{ Model = "R5", X = 30.64, Along = 72.6577, Up = 1, Wide = 0.9, Long = 0.6088 },
		{ Model = "R3", X = 23.2, Along = 88.2806, Up = 3.5, Wide = 0.6667, Long = 0.6667 },
		{ Model = "Q5", X = 32.8, Along = 103.626, Up = 2, Wide = 0.6424, Long = 0.8551 },
		{ Model = "R1", X = 25.36, Along = 121.27, Up = 4.5, Wide = 0.9, Long = 0.5957 },
		{ Model = "Q5", X = -25.36, Along = 171.467, Up = 5.38, Wide = 0.5882, Long = 0.7229 },
		{ Model = "M1", X = -32.8, Along = 187.394, Up = 3.75, Wide = 0.6424, Long = 0.7017 },
		{ Model = "T1", X = -23.2, Along = 201.24, Up = 6.12, Wide = 1.05, Long = 1.05 },
		{ Model = "P1", X = -30.64, Along = 214.771, Up = 4.5, Wide = 0.58, Long = 0.58 },
		{ Model = "P2", X = -23.2, Along = 232.479, Up = 6.88, Wide = 0.58, Long = 0.62 },
		{ Model = "Deck", X = -32.8, Along = 249.606, Up = 5.25, Wide = 0.78, Long = 0.78 },
		{ Model = "Q5", X = -25.36, Along = 265.533, Up = 7.62, Wide = 0.5882, Long = 0.7229 },
		{ Model = "T5", X = -2.64, Along = 170.185, Up = 3.38, Wide = 1.05, Long = 1.05 },
		{ Model = "Deck", X = 4.8, Along = 184.614, Up = 5.75, Wide = 0.78, Long = 0.78 },
		{ Model = "Q1", X = -4.8, Along = 200.986, Up = 4.12, Wide = 0.5882, Long = 0.7573 },
		{ Model = "Q4", X = 2.64, Along = 216.604, Up = 6.5, Wide = 0.625, Long = 0.625 },
		{ Model = "Q5", X = -4.8, Along = 232.223, Up = 4.88, Wide = 0.5882, Long = 0.8114 },
		{ Model = "L1", X = 4.8, Along = 250.432, Up = 7.25, Wide = 0.58, Long = 0.6959 },
		{ Model = "T5", X = -2.64, Along = 266.815, Up = 5.62, Wide = 1.05, Long = 1.05 },
		{ Model = "M5", X = 29.64, Along = 171.596, Up = 3.38, Wide = 0.625, Long = 0.6885 },
		{ Model = "L4", X = 22.2, Along = 188.045, Up = 5.75, Wide = 0.58, Long = 0.62 },
		{ Model = "T1", X = 31.8, Along = 202.583, Up = 4.12, Wide = 1.05, Long = 1.05 },
		{ Model = "Q1", X = 24.36, Along = 216.745, Up = 6.5, Wide = 0.5882, Long = 0.6747 },
		{ Model = "T2", X = 31.8, Along = 233.014, Up = 4.88, Wide = 0.9, Long = 0.55 },
		{ Model = "Deck", X = 22.2, Along = 249.717, Up = 7.25, Wide = 0.78, Long = 0.78 },
		{ Model = "M5", X = 29, Along = 265.773, Up = 5.62, Wide = 0.625, Long = 0.6885 },
		{ Model = "CrossAL", X = -15.5, Along = 55.125, Up = 2, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossAR", X = 11.5, Along = 33.66, Up = 0.5, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossZL", X = -15.5, Along = 207.226, Up = 5.12, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossZR", X = 13.5, Along = 216.889, Up = 6.5, Wide = 0.8919, Long = 0.8919 },
	},
	{ -- Stage 7
		{ Model = "Start", X = 0, Along = 10, Up = 0, Wide = 1, Long = 1 },
		{ Model = "Hub", X = 0, Along = 147, Up = 4, Wide = 1, Long = 1 },
		{ Model = "R4", X = -21.2, Along = 23.54, Up = 1.49, Wide = 1, Long = 1 },
		{ Model = "Q1", X = -24, Along = 37.9218, Up = -0.16, Wide = 0.6318, Long = 0.7247 },
		{ Model = "R3", X = -34, Along = 51.9425, Up = 2.38, Wide = 0.6, Long = 0.6 },
		{ Model = "CrossAL", X = -26.25, Along = 63.0107, Up = 0.73, Wide = 1, Long = 1 },
		{ Model = "Deck", X = -34, Along = 77.0726, Up = 3.27, Wide = 0.7671, Long = 0.7671 },
		{ Model = "Q5", X = -24, Along = 93.1244, Up = 1.62, Wide = 0.6318, Long = 0.7764 },
		{ Model = "R4", X = -31.75, Along = 107.186, Up = 4.16, Wide = 1, Long = 1 },
		{ Model = "L4", X = -24, Along = 121.836, Up = 2.51, Wide = 0.58, Long = 0.62 },
		{ Model = "M5", X = 2.75, Along = 27.1526, Up = 1.55, Wide = 0.58, Long = 0.6682 },
		{ Model = "Deck", X = -5, Along = 42.6752, Up = -0.05, Wide = 0.7671, Long = 0.7671 },
		{ Model = "Q1", X = 5, Along = 58.2964, Up = 2.55, Wide = 0.58, Long = 0.6682 },
		{ Model = "M1", X = -2.75, Along = 73.7468, Up = 0.95, Wide = 0.58, Long = 0.6682 },
		{ Model = "Q5", X = 5, Along = 90.0332, Up = 3.55, Wide = 0.6318, Long = 0.8368 },
		{ Model = "M5", X = -5, Along = 106.908, Up = 1.95, Wide = 0.6713, Long = 0.7969 },
		{ Model = "M5", X = 2.75, Along = 122.847, Up = 4.55, Wide = 0.58, Long = 0.6682 },
		{ Model = "R6", X = 21.2, Along = 23.4027, Up = -0.61, Wide = 1, Long = 1 },
		{ Model = "P2", X = 33, Along = 36.6779, Up = 1.94, Wide = 0.58, Long = 0.62 },
		{ Model = "R3", X = 23, Along = 51.8907, Up = 0.28, Wide = 0.6, Long = 0.6 },
		{ Model = "R2", X = 30.75, Along = 62.8377, Up = 2.83, Wide = 1, Long = 1 },
		{ Model = "Deck", X = 23, Along = 76.7967, Up = 1.17, Wide = 0.7671, Long = 0.7671 },
		{ Model = "L1", X = 33, Along = 93.8814, Up = 3.72, Wide = 0.58, Long = 0.62 },
		{ Model = "R6", X = 25.25, Along = 109.14, Up = 2.06, Wide = 1, Long = 1 },
		{ Model = "R5", X = 33, Along = 122.307, Up = 4.61, Wide = 0.81, Long = 0.55 },
		{ Model = "T1", X = -25.25, Along = 170, Up = 3.33, Wide = 1, Long = 1 },
		{ Model = "Deck", X = -33, Along = 184.05, Up = 5.8, Wide = 0.7671, Long = 0.7671 },
		{ Model = "P2", X = -23, Along = 201.781, Up = 4.08, Wide = 0.58, Long = 0.7062 },
		{ Model = "T3", X = -30.75, Along = 217.738, Up = 6.55, Wide = 1, Long = 1 },
		{ Model = "L1", X = -23, Along = 233.989, Up = 4.83, Wide = 0.58, Long = 0.7062 },
		{ Model = "Q1", X = -33, Along = 252.811, Up = 7.3, Wide = 0.6318, Long = 0.8254 },
		{ Model = "T1", X = -25.25, Along = 267.607, Up = 5.58, Wide = 1, Long = 1 },
		{ Model = "Q1", X = -2.75, Along = 171.122, Up = 5.42, Wide = 0.58, Long = 0.6507 },
		{ Model = "Q5", X = 5, Along = 186.881, Up = 3.7, Wide = 0.6318, Long = 0.8149 },
		{ Model = "Q5", X = -5, Along = 202.54, Up = 6.17, Wide = 0.58, Long = 0.6829 },
		{ Model = "Q3", X = 2.75, Along = 217.853, Up = 4.45, Wide = 0.72, Long = 0.5949 },
		{ Model = "Deck", X = -5, Along = 233.813, Up = 6.92, Wide = 0.7671, Long = 0.7671 },
		{ Model = "M1", X = 5, Along = 250.119, Up = 5.2, Wide = 0.6318, Long = 0.7243 },
		{ Model = "Q1", X = -2.75, Along = 265.878, Up = 7.67, Wide = 0.58, Long = 0.6507 },
		{ Model = "T1", X = 29.75, Along = 169.283, Up = 5.38, Wide = 1, Long = 1 },
		{ Model = "Deck", X = 22, Along = 182.586, Up = 3.62, Wide = 0.7671, Long = 0.7671 },
		{ Model = "T2", X = 32, Along = 197.996, Up = 6.05, Wide = 0.81, Long = 0.55 },
		{ Model = "T3", X = 24.25, Along = 210.615, Up = 4.28, Wide = 1, Long = 1 },
		{ Model = "M1", X = 32, Along = 223.919, Up = 6.72, Wide = 0.6318, Long = 0.6901 },
		{ Model = "P2", X = 22, Along = 240.072, Up = 4.95, Wide = 0.58, Long = 0.62 },
		{ Model = "T1", X = 29.75, Along = 254.441, Up = 7.38, Wide = 1, Long = 1 },
		{ Model = "Q1", X = 22, Along = 266.823, Up = 5.62, Wide = 0.58, Long = 0.62 },
		{ Model = "CrossAL", X = -12.5, Along = 95.7339, Up = 1.79, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossAR", X = 15, Along = 66.228, Up = 1.86, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossZL", X = -12, Along = 212.973, Up = 5.12, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossZR", X = 16, Along = 194.021, Up = 3.66, Wide = 0.8919, Long = 0.8919 },
	},
	{ -- Stage 8
		{ Model = "Start", X = 0, Along = 10, Up = 0, Wide = 1, Long = 1 },
		{ Model = "Hub", X = 0, Along = 147, Up = 4, Wide = 1, Long = 1 },
		{ Model = "R3", X = -21.85, Along = 23.9094, Up = -0.6, Wide = 0.58, Long = 0.58 },
		{ Model = "Deck", X = -23.6, Along = 38.9188, Up = 2.1, Wide = 0.7543, Long = 0.7543 },
		{ Model = "L1", X = -34.4, Along = 56.0804, Up = 0.4, Wide = 0.58, Long = 0.62 },
		{ Model = "L3", X = -26.03, Along = 73.823, Up = 3.1, Wide = 0.58, Long = 0.58 },
		{ Model = "M5", X = -34.4, Along = 90.1484, Up = 1.4, Wide = 0.66, Long = 0.727 },
		{ Model = "L1", X = -23.6, Along = 107.31, Up = 4.1, Wide = 0.58, Long = 0.62 },
		{ Model = "R3", X = -31.97, Along = 123.271, Up = 2.4, Wide = 0.58, Long = 0.58 },
		{ Model = "Q1", X = 2.97, Along = 27.5159, Up = -0.6, Wide = 0.58, Long = 0.6769 },
		{ Model = "L4", X = -5.4, Along = 44.4206, Up = 2.1, Wide = 0.58, Long = 0.6769 },
		{ Model = "M4", X = 5.4, Along = 59.6309, Up = 0.4, Wide = 0.58, Long = 0.58 },
		{ Model = "M2", X = -2.97, Along = 73.5892, Up = 3.1, Wide = 0.5167, Long = 0.6005 },
		{ Model = "Deck", X = 5.4, Along = 89.6646, Up = 1.4, Wide = 0.7543, Long = 0.7543 },
		{ Model = "Q1", X = -5.4, Along = 106.204, Up = 4.1, Wide = 0.6212, Long = 0.7779 },
		{ Model = "Q1", X = 2.97, Along = 122.484, Up = 2.4, Wide = 0.58, Long = 0.6769 },
		{ Model = "R3", X = 21.85, Along = 23.7988, Up = 1.54, Wide = 0.58, Long = 0.58 },
		{ Model = "Deck", X = 33.4, Along = 36.4159, Up = -0.21, Wide = 0.7543, Long = 0.7543 },
		{ Model = "R1", X = 22.6, Along = 52.3491, Up = 2.43, Wide = 0.775, Long = 0.55 },
		{ Model = "M1", X = 30.97, Along = 68.4004, Up = 0.68, Wide = 0.58, Long = 0.62 },
		{ Model = "Q1", X = 22.6, Along = 83.806, Up = 3.32, Wide = 0.6212, Long = 0.7125 },
		{ Model = "M1", X = 33.4, Along = 99.6618, Up = 1.57, Wide = 0.6212, Long = 0.6786 },
		{ Model = "R3", X = 25.03, Along = 114.085, Up = 4.21, Wide = 0.58, Long = 0.58 },
		{ Model = "R2", X = 33.4, Along = 124.275, Up = 2.46, Wide = 0.9556, Long = 0.9556 },
		{ Model = "P2", X = -25.03, Along = 171.704, Up = 5.47, Wide = 0.58, Long = 0.62 },
		{ Model = "M5", X = -33.4, Along = 187.688, Up = 3.65, Wide = 0.66, Long = 0.727 },
		{ Model = "Q5", X = -22.6, Along = 201.733, Up = 6.22, Wide = 0.58, Long = 0.6217 },
		{ Model = "P3", X = -30.97, Along = 216.574, Up = 4.4, Wide = 0.4769, Long = 0.55 },
		{ Model = "Deck", X = -22.6, Along = 232.408, Up = 6.97, Wide = 0.7543, Long = 0.7543 },
		{ Model = "P2", X = -33.4, Along = 248.392, Up = 5.15, Wide = 0.58, Long = 0.62 },
		{ Model = "P2", X = -25.03, Along = 265.296, Up = 7.72, Wide = 0.58, Long = 0.62 },
		{ Model = "Q5", X = -2.97, Along = 171.604, Up = 3.27, Wide = 0.58, Long = 0.738 },
		{ Model = "Deck", X = 5.4, Along = 187.488, Up = 5.85, Wide = 0.7543, Long = 0.7543 },
		{ Model = "T5", X = -5.4, Along = 199.922, Up = 4.03, Wide = 0.9556, Long = 0.9556 },
		{ Model = "M4", X = 2.97, Along = 210.737, Up = 6.6, Wide = 0.58, Long = 0.58 },
		{ Model = "P2", X = -5.4, Along = 228.039, Up = 4.78, Wide = 0.58, Long = 0.736 },
		{ Model = "L4", X = 5.4, Along = 247.845, Up = 7.35, Wide = 0.58, Long = 0.736 },
		{ Model = "Q5", X = -2.97, Along = 265.396, Up = 5.53, Wide = 0.58, Long = 0.738 },
		{ Model = "T2", X = 29.97, Along = 172.096, Up = 3.27, Wide = 0.775, Long = 0.55 },
		{ Model = "Q1", X = 21.6, Along = 188.473, Up = 5.85, Wide = 0.6212, Long = 0.7125 },
		{ Model = "M5", X = 32.4, Along = 203.607, Up = 4.03, Wide = 0.58, Long = 0.62 },
		{ Model = "T4", X = 24.03, Along = 217.769, Up = 6.6, Wide = 0.58, Long = 0.58 },
		{ Model = "Deck", X = 32.4, Along = 232.931, Up = 4.78, Wide = 0.7543, Long = 0.7543 },
		{ Model = "Q5", X = 21.6, Along = 248.91, Up = 7.35, Wide = 0.6212, Long = 0.7634 },
		{ Model = "T2", X = 27.1, Along = 265.286, Up = 5.53, Wide = 0.775, Long = 0.55 },
		{ Model = "CrossAL", X = -12.5, Along = 32.2643, Up = 2.1, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossAR", X = 16.5, Along = 94.7851, Up = 2.36, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossZL", X = -13, Along = 257.58, Up = 6.62, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossZR", X = 12.5, Along = 198.179, Up = 5.85, Wide = 0.8919, Long = 0.8919 },
	},
	{ -- Stage 9
		{ Model = "Start", X = 0, Along = 10, Up = 0, Wide = 1, Long = 1 },
		{ Model = "Hub", X = 0, Along = 147, Up = 4, Wide = 1, Long = 1 },
		{ Model = "L1", X = -23.59, Along = 27.875, Up = 1.59, Wide = 0.58, Long = 0.62 },
		{ Model = "Q5", X = -23.2, Along = 44.6042, Up = -0.26, Wide = 0.6106, Long = 0.7504 },
		{ Model = "R4", X = -34.8, Along = 55.1077, Up = 2.48, Wide = 0.8889, Long = 0.8889 },
		{ Model = "Deck", X = -25.81, Along = 67.7059, Up = 0.63, Wide = 0.7414, Long = 0.7414 },
		{ Model = "Q1", X = -34.8, Along = 83.123, Up = 3.37, Wide = 0.6106, Long = 0.7004 },
		{ Model = "CrossAL", X = -23.2, Along = 93.6266, Up = 1.52, Wide = 0.8889, Long = 0.8889 },
		{ Model = "Deck", X = -32.19, Along = 106.225, Up = 4.26, Wide = 0.7414, Long = 0.7414 },
		{ Model = "L3", X = -23.2, Along = 121.873, Up = 2.41, Wide = 0.58, Long = 0.58 },
		{ Model = "Deck", X = 3.19, Along = 27.9582, Up = 1.65, Wide = 0.7414, Long = 0.7414 },
		{ Model = "M2", X = -5.8, Along = 43.7241, Up = -0.15, Wide = 0.5167, Long = 0.55 },
		{ Model = "M5", X = 5.34, Along = 57.7368, Up = 2.65, Wide = 0.58, Long = 0.62 },
		{ Model = "Q1", X = -3.19, Along = 73.1978, Up = 0.85, Wide = 0.6106, Long = 0.7004 },
		{ Model = "Deck", X = 5.8, Along = 89.346, Up = 3.65, Wide = 0.7414, Long = 0.7414 },
		{ Model = "M1", X = -5.8, Along = 104.935, Up = 1.85, Wide = 0.58, Long = 0.62 },
		{ Model = "L4", X = 3.19, Along = 121.38, Up = 4.65, Wide = 0.58, Long = 0.62 },
		{ Model = "R1", X = 20.6, Along = 26.9815, Up = -0.71, Wide = 0.775, Long = 0.55 },
		{ Model = "L1", X = 33.19, Along = 42.7445, Up = 2.04, Wide = 0.58, Long = 0.62 },
		{ Model = "R6", X = 22.2, Along = 55.626, Up = 0.18, Wide = 0.8889, Long = 0.8889 },
		{ Model = "Deck", X = 31.19, Along = 67.9058, Up = 2.93, Wide = 0.7414, Long = 0.7414 },
		{ Model = "P2", X = 22.2, Along = 84.0509, Up = 1.07, Wide = 0.58, Long = 0.62 },
		{ Model = "R2", X = 33.8, Along = 96.3712, Up = 3.82, Wide = 0.8889, Long = 0.8889 },
		{ Model = "Deck", X = 24.81, Along = 108.651, Up = 1.96, Wide = 0.7414, Long = 0.7414 },
		{ Model = "M1", X = 33.8, Along = 123.421, Up = 4.71, Wide = 0.58, Long = 0.62 },
		{ Model = "Deck", X = -24.81, Along = 171.89, Up = 3.23, Wide = 0.7414, Long = 0.7414 },
		{ Model = "P3", X = -33.8, Along = 190.035, Up = 5.9, Wide = 0.4769, Long = 0.6635 },
		{ Model = "T1", X = -24.011, Along = 203.338, Up = 3.98, Wide = 0.8889, Long = 0.8889 },
		{ Model = "P2", X = -31.19, Along = 219.771, Up = 6.65, Wide = 0.58, Long = 0.7479 },
		{ Model = "Deck", X = -22.2, Along = 238.14, Up = 4.72, Wide = 0.7414, Long = 0.7414 },
		{ Model = "T3", X = -33.8, Along = 249.632, Up = 7.4, Wide = 0.8889, Long = 0.8889 },
		{ Model = "M5", X = -24.81, Along = 264.039, Up = 5.47, Wide = 0.6488, Long = 0.8621 },
		{ Model = "Q1", X = -3.19, Along = 172.399, Up = 5.53, Wide = 0.6106, Long = 0.7691 },
		{ Model = "M4", X = 5.8, Along = 187.714, Up = 3.6, Wide = 0.58, Long = 0.58 },
		{ Model = "Q1", X = -5.8, Along = 200.66, Up = 6.28, Wide = 0.58, Long = 0.6808 },
		{ Model = "Deck", X = 3.19, Along = 216.595, Up = 4.35, Wide = 0.7414, Long = 0.7414 },
		{ Model = "Q5", X = -5.8, Along = 233.183, Up = 7.03, Wide = 0.6106, Long = 0.824 },
		{ Model = "Q3", X = 5.8, Along = 248.893, Up = 5.1, Wide = 0.6889, Long = 0.6039 },
		{ Model = "Deck", X = -3.19, Along = 265.11, Up = 7.78, Wide = 0.7414, Long = 0.7414 },
		{ Model = "M5", X = 30.19, Along = 170.998, Up = 5.48, Wide = 0.58, Long = 0.62 },
		{ Model = "Deck", X = 21.2, Along = 186.187, Up = 3.52, Wide = 0.7414, Long = 0.7414 },
		{ Model = "T1", X = 32.8, Along = 197.383, Up = 6.15, Wide = 0.8889, Long = 0.8889 },
		{ Model = "Q5", X = 23.81, Along = 210.494, Up = 4.18, Wide = 0.6106, Long = 0.7504 },
		{ Model = "Deck", X = 32.8, Along = 226.369, Up = 6.82, Wide = 0.7414, Long = 0.7414 },
		{ Model = "T3", X = 21.2, Along = 237.566, Up = 4.85, Wide = 0.8889, Long = 0.8889 },
		{ Model = "Q1", X = 30.19, Along = 250.676, Up = 7.48, Wide = 0.6106, Long = 0.7004 },
		{ Model = "T4", X = 21.2, Along = 265.574, Up = 5.52, Wide = 0.58, Long = 0.58 },
		{ Model = "CrossAL", X = -13, Along = 52.8707, Up = -0.21, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossAR", X = 13, Along = 36.5219, Up = 0.47, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossZL", X = -16, Along = 207.938, Up = 5.13, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossZR", X = 14, Along = 257.384, Up = 5.31, Wide = 0.8919, Long = 0.8919 },
	},
	{ -- Stage 10
		{ Model = "Start", X = 0, Along = 10, Up = 0, Wide = 1, Long = 1 },
		{ Model = "Hub", X = 0, Along = 147, Up = 4, Wide = 1, Long = 1 },
		{ Model = "Deck", X = -22.6, Along = 27.2225, Up = -0.7, Wide = 0.7286, Long = 0.7286 },
		{ Model = "L4", X = -23, Along = 44.541, Up = 2.2, Wide = 0.58, Long = 0.6906 },
		{ Model = "R3", X = -35, Along = 58.9692, Up = 0.3, Wide = 0.58, Long = 0.58 },
		{ Model = "M1", X = -25.7, Along = 73.7805, Up = 3.2, Wide = 0.6, Long = 0.7301 },
		{ Model = "Deck", X = -35, Along = 90.2615, Up = 1.3, Wide = 0.7286, Long = 0.7286 },
		{ Model = "L3", X = -23, Along = 104.921, Up = 4.2, Wide = 0.58, Long = 0.58 },
		{ Model = "Q5", X = -32.3, Along = 121.619, Up = 2.3, Wide = 0.6, Long = 0.8214 },
		{ Model = "L1", X = 3.3, Along = 29.9158, Up = -0.7, Wide = 0.58, Long = 0.6881 },
		{ Model = "R2", X = -6, Along = 45.2631, Up = 2.2, Wide = 0.8222, Long = 0.8222 },
		{ Model = "Q1", X = 5.3722, Along = 56.2714, Up = 0.3, Wide = 0.58, Long = 0.6881 },
		{ Model = "Deck", X = -3.3, Along = 72.17, Up = 3.2, Wide = 0.7286, Long = 0.7286 },
		{ Model = "L4", X = 6, Along = 89.4642, Up = 1.3, Wide = 0.58, Long = 0.6881 },
		{ Model = "M2", X = -6, Along = 106.124, Up = 4.2, Wide = 0.5167, Long = 0.6104 },
		{ Model = "Deck", X = 3.3, Along = 122.2, Up = 2.3, Wide = 0.7286, Long = 0.7286 },
		{ Model = "R6", X = 20.542, Along = 23.6358, Up = 1.6, Wide = 0.8222, Long = 0.8222 },
		{ Model = "Deck", X = 32.084, Along = 34.5018, Up = -0.4, Wide = 0.7286, Long = 0.7286 },
		{ Model = "R3", X = 22, Along = 48.2174, Up = 2.4, Wide = 0.58, Long = 0.58 },
		{ Model = "R2", X = 31.3, Along = 57.2948, Up = 0.4, Wide = 0.8222, Long = 0.8222 },
		{ Model = "Q5", X = 22, Along = 69.9519, Up = 3.2, Wide = 0.6, Long = 0.7374 },
		{ Model = "Deck", X = 34, Along = 85.4585, Up = 1.2, Wide = 0.7286, Long = 0.7286 },
		{ Model = "R6", X = 24.7, Along = 98.1156, Up = 4, Wide = 0.8222, Long = 0.8222 },
		{ Model = "Q1", X = 34, Along = 110.773, Up = 2, Wide = 0.6, Long = 0.6882 },
		{ Model = "R3", X = 22, Along = 123.046, Up = 4.8, Wide = 0.58, Long = 0.58 },
		{ Model = "M1", X = -24.7, Along = 171.246, Up = 5.58, Wide = 0.6, Long = 0.6554 },
		{ Model = "P1", X = -34, Along = 186.768, Up = 3.55, Wide = 0.58, Long = 0.58 },
		{ Model = "P2", X = -22, Along = 202.699, Up = 6.33, Wide = 0.58, Long = 0.62 },
		{ Model = "Deck", X = -31.3, Along = 219.145, Up = 4.3, Wide = 0.7286, Long = 0.7286 },
		{ Model = "M5", X = -22, Along = 234.491, Up = 7.08, Wide = 0.6375, Long = 0.7022 },
		{ Model = "P3", X = -33.6, Along = 249.505, Up = 5.05, Wide = 0.4769, Long = 0.55 },
		{ Model = "Deck", X = -24.7, Along = 265.754, Up = 7.83, Wide = 0.7286, Long = 0.7286 },
		{ Model = "Q1", X = -3.3, Along = 170.401, Up = 3.13, Wide = 0.58, Long = 0.62 },
		{ Model = "Deck", X = 6, Along = 184.902, Up = 5.87, Wide = 0.7286, Long = 0.7286 },
		{ Model = "Q5", X = -6, Along = 198.675, Up = 3.8, Wide = 0.58, Long = 0.62 },
		{ Model = "M5", X = 3.3, Along = 212.87, Up = 6.53, Wide = 0.6375, Long = 0.7022 },
		{ Model = "Deck", X = -6, Along = 227.877, Up = 4.47, Wide = 0.7286, Long = 0.7286 },
		{ Model = "M4", X = 6, Along = 239.429, Up = 7.2, Wide = 0.58, Long = 0.58 },
		{ Model = "M1", X = -3.3, Along = 252.991, Up = 5.13, Wide = 0.6, Long = 0.6554 },
		{ Model = "Q4", X = 6, Along = 266.553, Up = 7.87, Wide = 0.58, Long = 0.58 },
		{ Model = "L4", X = 30.3, Along = 172.689, Up = 3.17, Wide = 0.58, Long = 0.62 },
		{ Model = "Q1", X = 21, Along = 188.973, Up = 5.95, Wide = 0.58, Long = 0.62 },
		{ Model = "T2", X = 32.43, Along = 203.985, Up = 3.92, Wide = 0.775, Long = 0.55 },
		{ Model = "Deck", X = 23.7, Along = 220.571, Up = 6.7, Wide = 0.7286, Long = 0.7286 },
		{ Model = "Q1", X = 33, Along = 236.608, Up = 4.67, Wide = 0.6, Long = 0.6882 },
		{ Model = "T4", X = 21, Along = 249.975, Up = 7.45, Wide = 0.58, Long = 0.58 },
		{ Model = "Deck", X = 29.1, Along = 265.416, Up = 5.42, Wide = 0.7286, Long = 0.7286 },
		{ Model = "CrossAL", X = -11.5, Along = 52.2178, Up = 2.2, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossAR", X = 16, Along = 99.898, Up = 2.65, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossZL", X = -14, Along = 259.342, Up = 6.48, Wide = 0.8919, Long = 0.8919 },
		{ Model = "CrossZR", X = 16.5, Along = 240.111, Up = 7.33, Wide = 0.8919, Long = 0.8919 },
	},
} :: { { Roof } }

-- The house that the island becomes, from the middle of its front edge: what stops you on its roof.
VillageData.Home = {
	Rails = { -- from X, Along to X, Along
		{ -33.8, -4.2003, -39.155, -10.583 },
		{ -39.155, -10.583, -43.322, -17.799 },
		{ -43.322, -17.799, -46.171, -25.628 },
		{ -46.171, -25.628, -47.618, -33.834 },
		{ -47.618, -33.834, -47.618, -42.166 },
		{ -47.618, -42.166, -46.171, -50.372 },
		{ -46.171, -50.372, -43.322, -58.201 },
		{ -43.322, -58.201, -39.155, -65.417 },
		{ -39.155, -65.417, -33.8, -71.8 },
		{ -33.8, -71.8, -27.417, -77.155 },
		{ -27.417, -77.155, -20.201, -81.322 },
		{ -20.201, -81.322, -12.372, -84.171 },
		{ -12.372, -84.171, -4.166, -85.618 },
		{ -4.166, -85.618, 4.166, -85.618 },
		{ 4.166, -85.618, 12.372, -84.171 },
		{ 12.372, -84.171, 20.201, -81.322 },
		{ 20.201, -81.322, 27.417, -77.155 },
		{ 27.417, -77.155, 33.8, -71.8 },
		{ 33.8, -71.8, 39.155, -65.417 },
		{ 39.155, -65.417, 43.322, -58.201 },
		{ 43.322, -58.201, 46.171, -50.372 },
		{ 46.171, -50.372, 47.618, -42.166 },
		{ 47.618, -42.166, 47.618, -33.834 },
		{ 47.618, -33.834, 46.171, -25.628 },
		{ 46.171, -25.628, 43.322, -17.799 },
		{ 43.322, -17.799, 39.155, -10.583 },
		{ 39.155, -10.583, 33.8, -4.2003 },
	},
	Things = { -- X, Along, width, length, height
		{ -31.6, -3.8, 2, 2, 10 },
		{ 31.6, -3.8, 2, 2, 10 },
		{ -35, -11.5, 3.4, 3.4, 3.4 },
		{ -38.2, -17, 2.6, 2.6, 3.4 },
		{ 35, -11.5, 3.4, 3.4, 3.4 },
		{ 38.2, -17, 2.6, 2.6, 3.4 },
		{ -41.5, -48, 3.6, 3.6, 3.4 },
		{ 42.4, -44, 3.6, 3.6, 3.4 },
		{ -33, -52.5, 2.4, 2.4, 3.4 },
		{ 43.5, -37.5, 2.4, 2.4, 3.4 },
		{ -41, -23, 2.4, 2.4, 3.4 },
		{ 38.5, -26, 4.4, 4.4, 2.3 },
		{ -39.5, -33, 5.6, 8, 3.4 },
		{ 37.5, -58, 11.4, 11.4, 12 },
		{ -38.5, -60, 5.6, 5.6, 9 },
		{ -32.6, -64, 3.8, 3.8, 7 },
	},
}

-- What only the higher stages have, written by kitgame.py.
-- Trap doors, on the slope of a roof: X, Along, Up, and how much the roof rises with X and Along there.
VillageData.Traps = {
	{},
	{},
	{ { -25.4, 41.734, 3.632, 0, 0.7258 }, { -1.98, 80.603, 4.981, 0, 0.6075 }, { 31.6, 43.798, 4.111, 0, -0 }, { -31.6, 246.79, 10.282, 0, 0.7258 }, { 3.6, 182.25, 7.024, -0, 0.6576 }, { 23.4, 249.6, 7.961, 0, -0 } },
	{ { -24.8, 105.44, 6.417, 0, 0.3838 }, { -4.2, 46.214, 5.264, 0, 0.6095 }, { 32.2, 92.318, 4.194, 0, 0.5216 }, { -32.2, 185.44, 6.104, 0, -0 }, { 4.2, 247.38, 10.189, -0, 0.699 }, { 22.8, 183.99, 9.029, -0, 0.6401 } },
	{ { -33.4, 51.823, 4.384, 0, 0 }, { -4.4, 106.73, 4.511, 0, 0 }, { 23.6, 47.945, 3.762, 0, 0.7258 }, { -32.4, 246.45, 10.095, -0, 0.6679 }, { 4.4, 187.16, 6.214, 0, 0.5178 }, { 22.6, 246.03, 7.623, 0, 0.5128 } },
	{ { -24.2, 101.96, 7.139, -0, 0.699 }, { -4.8, 42.673, 5.472, 0, 0.6419 }, { 32.8, 103.63, 4.154, -0, -0 }, { -32.8, 187.39, 6.161, -0, -0 }, { 4.8, 248.47, 10.747, -0, 0.6376 }, { 22.2, 186.24, 8.695, -0, 0.6679 } },
	{ { -24, 36.063, 2.035, -0, 0.5859 }, { -24, 93.124, 3.774, -0, 0 }, { 5, 90.033, 5.704, -0, -0 }, { -5, 105.13, 4.213, -0, 0.5152 }, { 33, 34.77, 5.079, -0, 0.699 }, { 33, 91.881, 7.052, 0, 0.7258 }, { -23, 232, 8.411, 0, 0.6357 }, { -33, 250.93, 9.633, -0, 0.5195 }, { 5, 186.88, 5.854, 0, 0 }, { 5, 250.12, 7.611, -0, -0 }, { 32, 223.92, 9.131, 0, 0 }, { 22, 238.16, 8.089, -0, 0.699 } },
	{ { -34.4, 88.321, 3.544, 0, 0.5763 }, { -23.6, 105.31, 7.432, 0, 0.7258 }, { -5.4, 42.455, 5.081, 0, 0.6557 }, { -5.4, 104.43, 6.406, 0, 0.5261 }, { 22.6, 81.978, 5.507, 0, 0.588 }, { 33.4, 99.662, 3.981, -0, -0 }, { -33.4, 185.86, 5.794, 0, 0.5763 }, { -33.4, 246.48, 8.289, -0, 0.699 }, { -5.4, 226.06, 8.196, 0, 0.6069 }, { 5.4, 245.97, 10.472, 0, 0.5797 }, { 21.6, 186.65, 8.037, 0, 0.588 }, { 21.6, 248.91, 9.504, 0, 0 } },
	{ { -23.2, 44.604, 1.894, 0, 0 }, { -34.8, 81.326, 5.548, 0, 0.5902 }, { -3.19, 71.401, 3.028, 0, 0.5902 }, { 3.19, 119.58, 7.595, -0, 0.6679 }, { 33.19, 40.744, 5.372, 0, 0.7258 }, { 22.2, 82.143, 4.209, -0, 0.699 }, { -31.19, 217.76, 10.159, -0, 0.6017 }, { -24.81, 262.11, 7.84, -0, 0.5066 }, { -3.19, 170.65, 7.831, -0, 0.5274 }, { -5.8, 233.18, 9.184, -0, 0 }, { 23.81, 210.49, 6.334, 0, 0 }, { 30.19, 248.88, 9.658, 0, 0.5902 } },
	{ { -25.7, 73.78, 5.611, 0, 0 }, { -32.3, 121.62, 4.454, 0, -0 }, { 3.3, 27.973, 2.784, 0, 0.639 }, { 6, 87.466, 4.368, 0, 0.6536 }, { 22, 69.952, 5.354, -0, 0 }, { 34, 108.81, 4.092, -0, 0.6438 }, { -24.7, 171.25, 7.991, 0, 0 }, { -22, 232.53, 9.138, -0, 0.631 }, { 3.3, 210.91, 8.588, -0, 0.631 }, { -3.3, 252.99, 7.541, 0, 0 }, { 30.3, 170.89, 6.115, -0, 0.6679 }, { 33, 234.65, 6.762, -0, 0.6438 } },
} :: { { { number } } }

VillageData.Wet = { -- wet spots: X, Along, Up, how wide from the middle, and half the width of their roof
	{},
	{},
	{ { -25.4, 105.6, 2.3, 2.18, 6.3 }, { -3.6, 45.1, 0.44, 2.18, 6.3 }, { 31.6, 105.22, 3.7, 2.18, 6.3 }, { -31.6, 188, 5.45, 2.18, 6.3 }, { 3.6, 252.81, 5.55, 2.18, 6.3 }, { 23.4, 187.46, 4.05, 2.18, 6.3 } },
	{ { -24.8, 38.064, 1.8, 2.24, 6 }, { -2.31, 85.309, 3.09, 2.24, 6 }, { 23.8, 49.327, 2.13, 2.24, 6 }, { -32.2, 253.05, 5.45, 2.24, 6 }, { 4.2, 187.51, 5.55, 2.24, 6 }, { 22.8, 254.46, 7.05, 2.24, 6 } },
	{ { -24.6, 95.725, 1.77, 2.3, 5.55 }, { -4.4, 43.274, 0.1, 2.3, 5.55 }, { 32.4, 95.261, 3.57, 2.3, 5.55 }, { -32.4, 188.45, 5.65, 2.3, 5.55 }, { 4.4, 248.59, 5.35, 2.3, 5.55 }, { 22.6, 189.2, 3.85, 2.3, 5.55 } },
	{ { -24.2, 44.72, 2, 2.36, 5.46 }, { -4.8, 107.13, 4, 2.36, 5.46 }, { 32.8, 44.589, 0, 2.36, 5.46 }, { -32.8, 249.61, 5.25, 2.36, 5.46 }, { 4.8, 184.61, 5.75, 2.36, 5.46 }, { 22.2, 249.72, 7.25, 2.36, 5.46 } },
	{ { -34, 77.073, 3.27, 2.42, 5.37 }, { -5, 42.675, -0.05, 2.42, 5.37 }, { 23, 76.797, 1.17, 2.42, 5.37 }, { -33, 184.05, 5.8, 2.42, 5.37 }, { -5, 233.81, 6.92, 2.42, 5.37 }, { 22, 182.59, 3.62, 2.42, 5.37 } },
	{ { -23.6, 38.919, 2.1, 2.48, 5.28 }, { 5.4, 89.665, 1.4, 2.48, 5.28 }, { 33.4, 36.416, -0.21, 2.48, 5.28 }, { -22.6, 232.41, 6.97, 2.48, 5.28 }, { 5.4, 187.49, 5.85, 2.48, 5.28 }, { 32.4, 232.93, 4.78, 2.48, 5.28 } },
	{ { -25.81, 67.706, 0.63, 2.54, 5.19 }, { -32.19, 106.22, 4.26, 2.54, 5.19 }, { 3.19, 27.958, 1.65, 2.54, 5.19 }, { 5.8, 89.346, 3.65, 2.54, 5.19 }, { 31.19, 67.906, 2.93, 2.54, 5.19 }, { 24.81, 108.65, 1.96, 2.54, 5.19 }, { -24.81, 171.89, 3.23, 2.54, 5.19 }, { -22.2, 238.14, 4.72, 2.54, 5.19 }, { 3.19, 216.59, 4.35, 2.54, 5.19 }, { -3.19, 265.11, 7.78, 2.54, 5.19 }, { 21.2, 186.19, 3.52, 2.54, 5.19 }, { 32.8, 226.37, 6.82, 2.54, 5.19 } },
	{ { -22.6, 27.222, -0.7, 2.6, 5.1 }, { -35, 90.261, 1.3, 2.6, 5.1 }, { -3.3, 72.17, 3.2, 2.6, 5.1 }, { 3.3, 122.2, 2.3, 2.6, 5.1 }, { 32.084, 34.502, -0.4, 2.6, 5.1 }, { 34, 85.459, 1.2, 2.6, 5.1 }, { -31.3, 219.14, 4.3, 2.6, 5.1 }, { -24.7, 265.75, 7.83, 2.6, 5.1 }, { 6, 184.9, 5.87, 2.6, 5.1 }, { -6, 227.88, 4.47, 2.6, 5.1 }, { 23.7, 220.57, 6.7, 2.6, 5.1 }, { 29.1, 265.42, 5.42, 2.6, 5.1 } },
} :: { { { number } } }

-- Where it burns in a ruined house.
VillageData.Fires = {
	Far1 = { V(-7.66, 12.84, 2.16), V(1.52, 5.22, 0.7), V(8.39, 5.04, -2.09) },
	Far10 = { V(6.05, 23.3, 1.77), V(-0.28, 16.74, -1.37), V(-7.49, 12.49, 0.83) },
	Far11 = { V(-6.16, -0.92, 4.14), V(-1.54, 10.05, -2.12), V(7.01, 17.61, -1.76) },
	Far12 = { V(-5.86, 3.84, 5.74), V(-1.61, 18.64, 2.73), V(5.01, 4.97, -3.95) },
	Far2 = { V(3.26, 3.4, 5.23), V(-1.38, 10.62, -0.44), V(-0.89, 16.39, -7.74) },
	Far3 = { V(9.86, 13.66, -0.56), V(-0.78, 2.21, -0.7), V(-8.81, 0.8, -0.24) },
	Far4 = { V(-5.32, 8.82, 7.83), V(0.82, 5.89, 1.89), V(6.75, 15.22, -5.01) },
	Far5 = { V(-4.33, 3.27, 1.5), V(2.01, 17.12, 2.76), V(3.67, 3.06, -4.74) },
	Far6 = { V(0.87, 13.55, 7.19), V(-2.46, 26.09, 0.68), V(-0.69, 4.7, -5.22) },
	Far7 = { V(0.7, 18.27, 7.05), V(1.71, 25.52, -1.72), V(-0.25, 12.2, -6.89) },
	Far8 = { V(0.01, 7.83, 8.16), V(0.81, 10.62, 0.37), V(-1.24, 19.53, -7.28) },
	Far9 = { V(1.15, 11.05, 6.62), V(0.07, 1.54, -1.42), V(1.33, 6.88, -6.79) },
	Leaf1 = { V(-6.24, 5.09, 3.56), V(1.32, 0.71, 0.33), V(5.33, 14.84, -3.12) },
	Leaf10 = { V(-5.82, 4.44, 1.58), V(0.85, 13.58, 2.43), V(6.51, 3.44, 0.9) },
	Leaf2 = { V(5.58, 16.96, 1.83), V(0.24, 22.48, -0.08), V(-5.06, 1.48, 0.23) },
	Leaf3 = { V(-8.44, 5.18, 1.83), V(-1.94, 16.89, -0.38), V(4.9, 10.3, -2.54) },
	Leaf4 = { V(1.33, 10.8, 4.3), V(-1.77, 7.1, -1.86), V(-0.12, 0.27, -5.13) },
	Leaf5 = { V(-5.99, 9.52, 3.4), V(-1.65, 2.28, -0.37), V(8.18, 2.44, -0.23) },
	Leaf6 = { V(2.25, 1.02, 7.15), V(-1.61, 12.85, 0.92), V(-5.19, 8.7, -4.21) },
	Leaf7 = { V(5.64, 4.86, 1.84), V(-0.51, 8.78, 0.92), V(-6.49, 22.38, -2.43) },
	Leaf8 = { V(-4.44, 9.4, 1.47), V(2.14, 19.58, 2.13), V(4.32, 8, -1.19) },
	Leaf9 = { V(5.02, 8.29, 3.91), V(2.19, 2.59, -3.28), V(-4.13, -2.67, -1.92) },
	RoundA = { V(6.2, 20.37, 1.54), V(-0.36, 11.64, -3.3), V(-6.48, 4.92, -3.41) },
	RoundB = { V(4.7, 14.52, 4.61), V(0.69, 13.67, 0.36), V(-1.72, 37.41, -3.85) },
	RoundC = { V(0.54, 5.24, 7.97), V(2.41, 9.64, -0.87), V(4.74, 14.16, -6.91) },
	RoundD = { V(4.72, 9.62, 6.02), V(2.32, 25.52, 0.06), V(-2.92, 14.42, -4.84) },
	TownA = { V(0.29, 24.73, 6.99), V(-0.71, 11.09, -1.01), V(-6.47, 11.11, -7.38) },
	TownB = { V(-6.44, 5.19, 4.4), V(0.7, 21.27, -0.81), V(7.87, 13.66, 0.21) },
	TownC = { V(-3.14, 4.75, 7.46), V(-1.47, 22.04, 0.92), V(-1.89, 14.01, -6.38) },
	TownD = { V(-0.34, 37.35, 6.59), V(-2.3, 9.28, 1.47), V(1.03, 15.56, -6.2) },
	TownE = { V(-8.6, 7.2, 2.22), V(-1.31, 4.3, -0.7), V(7.46, 24.58, 2.13) },
	TownF = { V(-7.53, 10.53, 2.63), V(-1.35, 14.56, -0.77), V(7.67, 23.32, -0.41) },
} :: { [string]: { Vector3 } }

-- Where the shadows stand on the stone wall: X, Along, Up.
VillageData.Shadows = {
	V(150, 610, 153),
	V(-132, 574, 126.8),
	V(39, 602, 177.1),
	V(-201, 568, 66.3),
	V(81, 540, 100.7),
	V(-207, 590, 146.3),
	V(57, 564, 139.1),
	V(-75, 584, 156.6),
	V(186, 544, 145.4),
	V(-27, 538, 61),
}

-- When the village is turned around, these lines of the scenery would stand in the rock where players start.
VillageData.InTheWay = { [21] = true } :: { [number]: boolean }
-- end of the higher stages

-- One line for each piece: model, kind, X, Along, Up, turn, scale.
VillageData.Scenery = [[
Ground,Flat,0,0,0,0,1
Paving1,Flat,0,0,0,0,1
Paving2,Flat,0,0,0,0,1
Paving3,Flat,0,0,0,0,1
Cliff1,Flat,0,541,-13,0,1
Cliff2,Flat,0,541,-13,0,1
Cliff3,Flat,0,541,-13,0,1
Cliff4,Flat,0,541,-13,0,1
Cliff5,Flat,0,541,-13,0,1
Cliff6,Flat,0,541,-13,0,1
CliffInk,Flat,0,541,-13,0,1
FaceLionInk,Flat,-6,583.49,115,0,1
FaceBangsInk,Flat,84,566.29,67,0,1
FaceBoxerInk,Flat,-88,572.74,71,0,1
FaceBandInk,Flat,-160,581.39,93,0,1
FaceZunaInk,Flat,168,572.91,103,0,1
CliffDetails,Fixed,0,0,0,0,1
StreetStrings,Fixed,0,0,0,0,1
TownE,Fixed,66.5,-14,-30.464,-1.485,1
TownA,Fixed,-66.5,-14,-31.246,1.609,1
GreatHall,Fixed,0,366,-4,0,0.68
FaceLion,Fixed,-6,583.49,115,0,1
TownE,Fixed,-64.5,107.5,-31.16,1.545,1
RoundA,Fixed,-62.102,250,-30.796,1.537,1
RoundC,Fixed,62.367,202,-30.99,-1.576,1
RoundC,Fixed,-62.464,322,-15.306,1.634,1
TownD,Fixed,62.561,58,-30.774,-1.663,1
TownB,Fixed,-62.648,34,-31.532,1.629,1
TownD,Fixed,-62.698,178,-30.908,1.479,1
TownC,Fixed,63.029,34,-31.073,-1.574,1
TownC,Fixed,63.229,274,-31.761,-1.598,1
TownD,Fixed,63.354,298,-24.898,-1.594,1
RoundD,Fixed,63.359,10,-31.026,-1.56,1
TownB,Fixed,-63.493,274,-29.536,1.494,1
RoundC,Fixed,-63.515,82,-30.571,1.518,1
TownF,Fixed,63.742,178,-30.241,-1.525,1
RoundD,Fixed,-63.756,130,-30.901,1.485,1
RoundA,Fixed,-63.905,10,-30.525,1.567,1
TownB,Fixed,64.264,154,-30.329,-1.518,1
TownA,Fixed,64.341,106,-30.946,-1.629,1
TownC,Fixed,-64.381,154,-30.357,1.517,1
TownF,Fixed,-64.424,58,-29.699,1.573,1
TownE,Fixed,64.481,226,-30.884,-1.631,1
RoundB,Fixed,64.598,82,-29.738,-1.624,1
TownA,Fixed,-64.625,226,-30.268,1.594,1
RoundD,Fixed,64.77,250,-29.433,-1.493,1
TownF,Fixed,-64.856,298,-25.125,1.544,1
RoundA,Fixed,64.906,130,-29.828,-1.492,1
RoundB,Fixed,64.985,322,-14.376,-1.593,1
RoundB,Fixed,-64.993,202,-30.265,1.619,1
FaceBangs,Fixed,84,566.29,67,0,1
FaceBoxer,Fixed,-88,572.74,71,0,1
FaceBand,Fixed,-160,581.39,93,0,1
FaceZuna,Fixed,168,572.91,103,0,1
Leaf8,House,-33.186,-149.22,-29,1.555,1.143
Far3,House,47.9,-98.593,-28.581,3.209,1.128
Far10,House,49.108,-138.73,-28.46,4.686,1.012
Far8,House,-56.953,-145.28,-26.001,0.071,0.946
Far1,House,72.73,-103.27,-19.748,1.634,0.982
Leaf4,House,75.624,-129.75,-18.356,3.194,1.123
Leaf10,House,-80,-87.777,-15.988,4.673,1
Far4,House,-84.109,-33.472,-23.004,3.07,0.903
Far9,House,-85.76,-119.12,-16.216,3.201,0.935
Leaf1,House,89.658,-17.289,-23.152,3.169,1.106
Leaf6,House,-90.85,-66.119,-16.911,4.604,0.909
Far5,House,-91.705,-146.06,-14.508,0.113,1.022
Far6,House,94.681,-112.97,-15.297,3.1,0.93
Far5,House,94.903,-42.851,-19.866,1.521,1.144
Far11,House,95.494,-68.682,-15.378,4.688,0.922
Far7,House,100.25,-139.73,-14.831,3.117,1.01
Leaf5,House,-100.64,-9.326,-23.199,3.036,0.942
Far10,House,-111.52,-48.045,-18.62,0.075,1.134
Leaf5,House,111.98,-87.321,-14.464,-0.022,1.098
Leaf9,House,112.86,-2.255,-22.153,6.176,1.092
Leaf1,House,-114.07,-133.3,-13.863,4.813,1.107
Leaf3,House,118.29,-118.93,-13.515,-0.058,0.972
Leaf3,House,-119.33,-93.429,-13.917,1.638,1.098
Leaf2,House,123.32,-65.114,-13.991,6.35,1.104
Far7,House,-123.99,-69.149,-14.953,1.625,1.041
Leaf9,House,-124.6,-10.044,-23.112,3.119,1.061
Far4,House,124.72,-40.121,-19.133,3.22,0.977
Leaf9,House,133.31,-146.87,-14.182,-0.034,0.994
Far12,House,140.21,-111.11,-11.975,4.623,1.035
Leaf5,House,-140.24,-139.77,-11.915,4.594,1.052
Far8,House,140.4,-85.788,-13.796,-0.109,0.929
Far11,House,-141.02,-50.244,-16.928,1.565,0.91
Far6,House,-146.24,-27.189,-20.189,3.108,1.042
Far2,House,-146.35,-114.67,-12.241,6.189,0.919
Far2,House,149.9,-43.884,-18.057,1.67,0.935
Far12,House,-150.3,-73.702,-12.3,1.649,0.915
Far9,House,-152.01,-4.006,-20.214,1.591,0.969
Far10,House,152.97,-20.672,-19.994,0.116,1.139
Leaf1,House,155.71,-139.91,-11.698,4.605,1.05
Leaf6,House,161.53,-74.826,-12.574,3.136,0.92
Leaf7,House,164.85,-115.11,-12.438,4.618,0.946
Leaf4,House,-166.1,-100.42,-11.473,-0.038,0.942
Far3,House,-170.52,-43.447,-17.707,3.257,1.025
Far7,House,175.78,-38.656,-16.149,3.214,1.084
Leaf8,House,-177.16,-6.686,-19.852,3.135,0.925
Leaf10,House,178.21,-94.117,-10.065,4.647,1.093
Leaf2,House,-180.78,-135.39,-10.026,6.344,1.146
Far1,House,-185.08,-82.946,-10.826,4.722,0.921
Far5,House,187.44,-17.821,-17.13,4.795,1.131
Leaf4,House,187.94,-140.47,-9.111,-0.015,1.108
Far3,House,192.93,-117.72,-11.124,1.681,1.032
Leaf10,House,-194.4,-114.49,-11.249,4.682,1.071
Far5,House,-197.84,-39.813,-15.979,4.815,1.075
Leaf8,House,198.75,-77.756,-9.977,3.066,1.06
Far1,House,198.93,-45.189,-14.909,6.215,1.005
Far4,House,-200.52,-15.204,-17.448,1.622,0.908
Far9,House,-207.14,-140.92,-9.162,4.755,1.002
Far8,House,-209.6,-93.703,-8.754,4.727,0.958
Far11,House,217.06,-95.029,-7.978,4.663,1.1
Leaf9,House,218.99,-66.766,-9.71,4.648,1.025
Leaf9,House,-220.08,-71.936,-8.311,1.551,1.139
Far6,House,-226.58,-125.49,-8.305,4.732,1.04
Far2,House,226.63,-137.24,-8.388,0.091,0.913
Far6,House,227,-17.212,-15.905,1.49,1.027
Far4,House,231.69,-47.046,-12.677,6.252,0.934
Leaf7,House,-231.85,-99.545,-8.915,4.828,0.901
Leaf5,House,235.92,-112.28,-9.125,6.39,1.017
Far7,House,-236.21,-16.34,-17.278,4.637,0.982
Leaf6,House,-238.96,-51.571,-13.003,3.066,1.115
Far9,House,241.83,-81.618,-6.892,-0.114,1.083
Leaf8,House,-244.38,-141.85,-6.645,6.18,0.945
Far2,House,80.91,389.88,-6.459,3.236,0.991
Far12,House,-84.952,358.48,-6.786,4.657,1.054
Leaf9,House,85.768,363.25,-7.314,6.344,1.146
Leaf2,House,-86.104,117.18,-24.585,3.065,1.114
Far5,House,86.192,336.19,-9.36,3.259,1.14
Leaf6,House,87.66,272.82,-22.468,-0.065,1.102
Leaf10,House,88.605,10.574,-24.699,1.655,1.143
Far9,House,-89.062,266.93,-22.848,4.726,0.906
Far10,House,89.131,160.92,-22.394,3.028,1.01
Leaf7,House,-90.633,231.81,-23.378,4.612,1.113
Leaf4,House,-90.855,297.65,-19.805,1.601,1.017
Leaf8,House,90.866,241.56,-23.757,1.618,1.131
Far11,House,91.918,301.01,-18.607,6.355,1.006
Far1,House,-92.05,15.847,-24.6,3.053,0.905
Far3,House,-92.918,181.83,-22.059,3.211,0.993
Leaf5,House,-94.091,139.07,-24.307,1.624,0.996
Leaf3,House,-95.88,89.825,-21.83,4.778,0.947
Far8,House,97.729,134.45,-24.871,1.599,0.981
Far7,House,-98.614,58.701,-24.026,4.736,1.118
Far6,House,98.644,42.869,-21.84,3.256,1.143
Far2,House,99.153,75.637,-22.663,1.54,1.131
Leaf2,House,-100.09,378.44,-6.377,0.004,1.017
Far7,House,100.77,104.75,-21.118,3.118,0.956
Far10,House,-101.89,340.1,-8.779,3.097,0.95
Far1,House,-102.04,207.68,-23.122,1.682,1.055
Leaf1,House,-104.31,161.34,-24.2,-0.008,0.926
Leaf7,House,106.44,178.56,-22.187,0.103,0.977
Far6,House,108.37,214.56,-22.31,-0.108,1.068
Far8,House,-110.76,253.4,-21.94,3.089,1.072
Far12,House,110.81,385.85,-7.134,4.71,1.043
Leaf2,House,111.25,153.96,-22.576,4.779,1.148
Leaf8,House,-111.85,280.16,-23.101,1.676,1.084
Far4,House,112.09,340.91,-7.245,4.676,1.142
Far9,House,113.75,278.7,-22.138,4.798,1.095
Far8,House,115.11,309.58,-15.678,4.719,0.957
Leaf4,House,-116.77,40.676,-22.688,4.681,1.028
Leaf3,House,117.63,251.28,-21.42,6.289,1.124
Far2,House,-119.11,105.22,-21.043,3.061,0.985
Leaf7,House,-119.42,14.801,-21.876,4.675,0.986
Leaf1,House,119.6,119.37,-22.502,-0.006,1.105
Leaf4,House,120.82,364.73,-7.575,1.542,1.023
Leaf10,House,-121.08,226.93,-20.732,4.651,0.939
Leaf3,House,-121.42,368.75,-7.414,6.278,1.138
Far3,House,122.08,36.564,-23.579,1.643,0.982
Far12,House,122.64,79.102,-21.011,1.571,0.922
Leaf5,House,-123.87,323.99,-11.588,3.127,1.002
Far6,House,-126.59,148.26,-21.109,4.757,0.979
Far5,House,-127.38,79.524,-19.913,3.14,0.948
Far11,House,-127.46,174.26,-21.875,3.217,0.991
Leaf6,House,-132.05,201.98,-20.641,1.536,1.111
Far1,House,132.94,163.6,-21.47,0.034,1.095
Far7,House,-135.48,277.07,-22.049,4.808,1.111
Leaf8,House,-135.57,126.28,-21.46,0.109,0.942
Far9,House,135.72,1.905,-20.813,3.037,1.141
Leaf10,House,136.06,338.39,-8.289,3.048,0.978
Leaf4,House,136.96,189.1,-21.617,4.799,1.075
Far2,House,-137.03,303.17,-16.189,4.606,1.036
Leaf6,House,141.75,66.114,-20.72,0.103,1.035
Far4,House,-142.03,101.05,-21.664,4.595,0.988
Leaf8,House,142.24,376.02,-6.116,3.148,0.919
Far11,House,-142.56,351.3,-6.52,1.477,0.961
Far3,House,142.94,294.89,-16.94,4.666,1.004
Far5,House,144.02,90.4,-21.227,3.055,1.142
Leaf9,House,145.02,120.81,-20.483,-0.117,0.961
Far12,House,145.97,216.35,-19.851,4.794,1.061
Leaf3,House,-146.21,252.61,-20.669,3.143,1.086
Far8,House,-146.63,60.969,-20.917,3.068,1.034
Leaf1,House,-147.05,324.82,-10.642,1.51,0.957
Leaf7,House,147.06,32.856,-21.427,1.52,1.06
Far7,House,149.14,240.91,-21.302,6.288,1.08
Far12,House,-152,229.32,-20.71,4.708,0.982
Leaf2,House,153.49,354.15,-5.836,4.642,1.097
Leaf9,House,-156.2,190.55,-20.98,3.197,1.058
Leaf10,House,-156.93,81.995,-20.363,3.068,1.141
Leaf1,House,157.35,273.47,-20.098,3.172,0.968
Far4,House,-157.52,284.02,-19.397,3.03,1.115
Leaf7,House,-159.09,132.6,-19.161,6.341,1.016
Far3,House,159.85,157.47,-21.216,1.546,1.105
Far10,House,-159.99,160.1,-20.84,1.482,0.981
Leaf6,House,-161.66,38.38,-20.349,1.594,0.977
Far1,House,-165.06,377.81,-8.181,1.616,1.071
Far5,House,-165.62,310.37,-14.926,6.326,0.954
Far3,House,-165.88,353.56,-6.177,3.121,0.957
Leaf4,House,167.12,3.757,-19.185,4.599,1.058
Far1,House,-168.13,108.08,-18.688,4.687,1.045
Leaf5,House,168.6,307.43,-13.875,6.38,1.149
Leaf8,House,170.23,64.616,-19.579,4.696,0.904
Far6,House,170.37,331.81,-9.176,4.652,0.932
Leaf10,House,172.32,207.01,-18.236,4.815,0.955
Far2,House,173.9,253.62,-19.155,-0.048,0.957
Leaf7,House,174.32,388.65,-7.258,-0.013,1.021
Leaf5,House,174.84,25.702,-18.619,3.211,0.933
Leaf2,House,-175.11,67.387,-19.412,4.702,1.028
Far4,House,177,230.64,-20.322,6.389,0.92
Leaf1,House,-177.06,16.865,-18.441,4.663,1.093
Leaf8,House,177.29,139.93,-18.284,3.082,1.082
Leaf6,House,177.82,176.96,-18.563,1.561,1.102
Far9,House,-178.25,177.17,-18.668,4.761,1.091
Far6,House,-179.38,267.21,-19.264,1.616,0.984
Leaf2,House,-183.32,237.19,-17.371,3.176,1.113
Far11,House,-183.93,45.194,-19.984,4.766,0.918
Far10,House,184.63,357.14,-7,3.151,1.064
Leaf4,House,-184.81,154.81,-17.938,4.734,1.023
Far4,House,185.06,100.63,-17.952,6.227,0.987
Leaf9,House,185.15,282.32,-18.836,-0.084,1.008
Leaf5,House,-187.09,212.33,-18.032,3.065,0.928
Leaf9,House,-187.41,390.13,-6.684,1.601,0.941
Leaf7,House,-189.75,309.31,-13.367,0.098,0.985
Far1,House,191.8,307.81,-13.552,1.631,1.074
Far9,House,-191.97,367.2,-6.485,3.184,0.993
Far11,House,195.72,47.857,-18.882,6.308,1.007
Leaf3,House,196.81,14.996,-18.396,4.685,0.945
Far9,House,197.62,380.71,-7.452,1.611,0.9
Leaf10,House,-198.03,331.4,-9.235,4.629,1.038
Far12,House,-199.66,95.804,-19.088,0.033,0.928
Far8,House,201.59,197.03,-18.517,3.135,1.029
Far7,House,-202.28,133.62,-17.226,3.21,0.963
Far11,House,202.84,161.55,-18.338,1.57,0.98
Far6,House,203.29,134.79,-18.078,1.617,1.116
Leaf3,House,204.74,341.79,-7.93,0.041,1.039
Leaf6,House,-209.07,290.55,-15.506,3.249,1.07
Far5,House,210.01,266.56,-17.657,3.054,0.901
Far8,House,-210.64,174.26,-16.704,1.597,1.039
Far10,House,-210.97,32.903,-16.928,6.342,1.02
Far7,House,-214.8,381.55,-8.225,4.598,1.035
Far3,House,-215.66,203.75,-17.971,1.688,0.971
Leaf1,House,-216.03,226.92,-17.977,6.197,0.986
Leaf2,House,216.1,69.925,-16.197,3.056,1.036
Far8,House,-217.23,352.69,-7.863,3.037,1.091
Far2,House,217.9,363.2,-6.846,3.26,1.131
Leaf3,House,-218.83,5.407,-16.567,3.219,0.934
Leaf7,House,219.01,237.11,-17.355,1.642,0.957
Far11,House,219.55,313.15,-12.041,0.027,1.071
Leaf5,House,-220.41,55.99,-17.804,0.052,1.022
Far10,House,-220.96,253.45,-17.426,3.047,1.143
Far6,House,-221.08,84.748,-16.233,1.592,1.001
Far9,House,225.08,169.6,-17.797,1.539,1.045
Leaf4,House,225.18,286.3,-16.01,1.639,0.909
Leaf8,House,227.22,385.16,-6.625,1.499,1.119
Far2,House,228.7,92.431,-17.675,3.033,1.012
Leaf6,House,228.93,336.75,-8.13,1.594,0.969
Leaf4,House,-230.26,310.32,-11.701,4.775,1.108
Leaf3,House,-230.49,151.68,-16.613,3.22,1.012
Far12,House,231.36,13.291,-16.01,1.549,0.978
Far10,House,234.44,120.13,-16.253,4.643,0.942
Leaf10,House,235.75,45.983,-15.593,4.812,1.149
Far2,House,-235.83,121.99,-16.751,-0.069,1.117
Far4,House,-237.27,185.14,-15.762,6.256,1.108
Leaf2,House,239.28,257.47,-16.589,6.29,0.955
Leaf5,House,239.67,206.02,-14.823,0.076,1.052
Leaf8,House,-240.47,286.57,-14.816,0.003,1.07
Leaf1,House,240.57,144.26,-14.91,3.249,1.145
Far7,House,242.01,361.52,-6.691,4.734,1.098
Far12,House,242.07,303.63,-13.729,4.738,1.01
Leaf9,House,-242.36,99.02,-14.424,1.504,0.928
Leaf2,House,-243.15,361.55,-6.082,3.162,1.094
Far1,House,-243.16,209.41,-15.646,1.651,1.014
Far10,House,-243.22,388.34,-6.11,6.382,1.089
Leaf7,House,-243.49,24.012,-15.722,1.572,1.131
Leaf3,House,243.66,74.737,-16.338,3.203,1.044
Far5,House,-243.69,234.47,-15.401,3.068,1.076
Leaf3,House,-244.07,330.26,-8.913,-0.022,1.146
Far3,House,-244.79,65.914,-16.087,4.617,0.985
TreeFar2,Tree,-1.197,-196.46,-11.738,2.906,1.476
TreeFar2,Tree,2.785,-182.93,-19.643,4.874,1.185
TreeFar2,Tree,-3.305,-165.84,-26.707,2.344,1.477
TreeFar1,Tree,6.805,-230.85,15.829,1.956,1.447
TreeFar2,Tree,13.368,-200.63,-6.741,2.617,1.443
TreeFar1,Tree,-17.175,-213.76,0.457,1.607,1.113
TreeFar1,Tree,-19.548,-172.52,-24.957,2.619,1.081
TreeFar2,Tree,25.864,-221.82,11.079,2.793,1.263
TreeFar1,Tree,-29.655,-186.25,-19.331,5.818,1.402
TreeFar1,Tree,-30.051,-239,22.294,0.335,1.149
TreeFar2,Tree,-32.13,-211.92,-1.768,1.807,1.315
TreeFar2,Tree,32.677,-168.18,-25.247,1.241,1.424
TreeFar2,Tree,34.107,-202.67,-2.44,2.895,1.109
TreeFar1,Tree,35.926,-187.2,-14.165,0.769,1.143
Blossom,Tree,-37.386,-125.07,-29,0.905,0.863
TreeFar2,Tree,-37.631,-198.32,-12.057,2.328,1.288
TreeFar2,Tree,-38.603,-227.04,11.011,1.288,1.349
TreeFar2,Tree,44.07,-219.13,10.188,3.446,1.232
TreeFar2,Tree,45.126,-235.33,19.687,4.863,1.465
TreeFar1,Tree,-47.472,-182.67,-20.614,0.973,1.094
TreeFar1,Tree,48.382,-180.21,-18.285,3.474,1.281
TreeFar1,Tree,49.025,-205.81,1.254,3.509,1.461
TreeFar2,Tree,-50.295,-238.95,20.317,0.63,1.492
TreeFar2,Tree,-53.923,-206.37,-4.109,5.777,1.37
TreeFar2,Tree,-56.536,-169.16,-23.495,4.105,1.075
TreeFar1,Tree,56.981,-163.59,-24.714,4.099,1.295
TreeFar2,Tree,-57.885,-223.63,10.491,2.395,1.071
Tree2,Tree,-62.26,-127.01,-24.612,0.124,0.789
TreeFar2,Tree,-65.163,-236.43,21.893,5.488,1.408
Tree3,Tree,65.399,-65.058,-24.102,4.333,0.782
Blossom,Tree,-67.307,-54.294,-24.809,5.043,0.837
Tree1,Tree,67.506,-54.324,-25.115,2.373,0.868
Tree2,Tree,-67.647,-43.606,-26.895,5.539,0.769
Tree3,Tree,-69.645,-64.098,-21.469,4.043,0.718
Tree1,Tree,71.273,-76.322,-19.827,1.396,0.754
TreeFar2,Tree,-73.991,-189.77,-4.245,4.132,1.101
TreeFar1,Tree,74.118,-220.52,17.692,5.706,1.447
TreeFar2,Tree,-74.554,-166.93,-15.845,5.009,1.418
Tree2,Tree,75.813,-64.609,-18.501,1.731,0.91
TreeFar1,Tree,76.739,-168.22,-12.286,4.083,1.426
TreeFar2,Tree,-76.803,-214.99,14.099,4.019,1.319
TreeFar2,Tree,77.233,-187.87,-2.714,3.625,1.5
Tree1,Tree,77.87,-31.944,-23.457,2.933,0.716
TreeFar1,Tree,79.144,-203.96,8.617,1.617,1.195
TreeFar2,Tree,79.879,-238.23,30.757,2.591,1.11
TreeFar2,Tree,-86.089,-181.88,-5.886,0.621,1.475
Tree1,Tree,87.016,-86.332,-15.747,1.291,0.777
TreeFar2,Tree,90.005,-222.46,18.254,0.491,1.204
TreeFar2,Tree,-91.865,-233.98,28.759,0.722,1.299
TreeFar2,Tree,95.817,-200.95,4.126,3.942,1.291
TreeFar2,Tree,-96.006,-166.1,-14.355,2.185,1.278
TreeFar2,Tree,97.196,-239.81,26.911,3.71,1.165
Tree1,Tree,-97.696,-83.329,-14.358,2.86,0.797
Blossom,Tree,-99.225,-95.269,-12.745,1.832,0.8
TreeFar2,Tree,-99.842,-215.17,14.815,5.485,1.254
TreeFar2,Tree,106.27,-181.18,-6.167,5.766,1.119
TreeFar2,Tree,-108.54,-197.41,2.942,5.71,1.39
TreeFar2,Tree,108.61,-167.22,-13.609,4.588,1.228
TreeFar2,Tree,-108.98,-235.29,27.418,1.311,1.118
TreeFar2,Tree,-110.61,-182.63,-5.748,5.689,1.367
TreeFar2,Tree,113.81,-217.81,13.9,0.697,1.116
TreeFar2,Tree,117.88,-234.51,23.698,3.682,1.148
TreeFar2,Tree,126.12,-175.03,-9.174,1.45,1.181
TreeFar2,Tree,126.18,-208.47,7.851,0.462,1.349
TreeFar2,Tree,-126.43,-231.32,23.267,1.171,1.401
TreeFar2,Tree,-126.67,-169.74,-11.672,1.479,1.445
Tree2,Tree,129.38,-20.981,-21.509,3.22,0.804
TreeFar1,Tree,133.62,-236.81,27.102,1.16,1.45
TreeFar2,Tree,-135.49,-209.78,10.174,1.06,1.271
TreeFar1,Tree,-138.91,-184.27,-3.35,1.991,1.469
TreeFar2,Tree,-143.26,-197.69,4.433,5.4,1.353
TreeFar1,Tree,-144.5,-166.78,-9.755,5.16,1.19
TreeFar1,Tree,144.71,-179.5,-4.579,3.004,1.369
TreeFar2,Tree,147.08,-216.92,15.884,0.027,1.229
TreeFar1,Tree,150.82,-197.93,4.535,5.331,1.181
TreeFar1,Tree,-152.86,-223.65,18.332,4.257,1.278
Tree1,Tree,-157.17,-139.52,-13.781,3.427,0.79
TreeFar2,Tree,158.83,-161.04,-12.297,2.436,1.14
TreeFar1,Tree,-158.85,-156.77,-11.561,0.52,1.237
TreeFar2,Tree,158.93,-176.43,-6.709,5.802,1.2
TreeFar1,Tree,-162.45,-209.51,11.106,3.619,1.443
TreeFar1,Tree,-164.72,-190.69,-1.293,2.606,1.187
TreeFar1,Tree,166.44,-234.6,32.749,2.344,1.148
TreeFar2,Tree,-168.41,-168.86,-8.088,3.539,1.475
TreeFar2,Tree,168.88,-188.01,0.077,0.18,1.313
TreeFar1,Tree,169.25,-207.69,12.938,4.998,1.181
Tree3,Tree,-169.61,-62.921,-13.319,2.142,0.721
Blossom,Tree,-169.99,-116.12,-10.964,2.229,0.767
TreeFar1,Tree,-175.17,-181.32,-3.026,2.798,1.285
TreeFar2,Tree,176.85,-162.74,-9.187,4.135,1.373
Tree2,Tree,-176.95,-23.732,-18.791,3.11,0.811
TreeFar2,Tree,-179.57,-226.32,24.117,2.281,1.404
TreeFar1,Tree,-180.18,-196.43,5.64,1.951,1.215
TreeFar2,Tree,180.49,-230.18,28.441,4.551,1.359
TreeFar1,Tree,-186.38,-160.28,-9.679,5.426,1.194
Blossom,Tree,186.87,-60.592,-12.16,2.868,0.817
TreeFar2,Tree,-186.97,-213.34,17.747,0.223,1.482
TreeFar1,Tree,187.87,-215.37,18.845,2.896,1.408
TreeFar2,Tree,-190.69,-177.37,-2.328,5.672,1.291
Tree3,Tree,-191.47,-63.973,-11.936,3.342,0.822
TreeFar2,Tree,192.44,-186.68,0.831,2.719,1.354
TreeFar2,Tree,193.89,-168.38,-7.462,1.599,1.097
TreeFar1,Tree,197.1,-229.68,27.503,2.092,1.134
TreeFar1,Tree,197.47,-204.37,11.835,3.573,1.303
TreeFar2,Tree,-201.02,-202.39,11.542,1.698,1.148
TreeFar2,Tree,-204.93,-161.3,-6.938,5.694,1.158
TreeFar1,Tree,-205.03,-222.26,26.702,1.649,1.495
Blossom,Tree,207.52,-8.873,-15.686,1.425,0.92
TreeFar2,Tree,207.62,-183.73,0.231,0.629,1.084
TreeFar1,Tree,211.43,-164.96,-7.79,2.616,1.251
Tree2,Tree,-213.43,-53.957,-12.111,4.852,0.804
TreeFar2,Tree,-213.88,-172.1,-3.963,1.697,1.291
TreeFar1,Tree,214.59,-217.57,19.702,2.111,1.485
TreeFar2,Tree,-214.89,-232.96,39.025,0.431,1.125
TreeFar1,Tree,-215.24,-199.59,11.462,0.2,1.089
Blossom,Tree,-216.11,-34.44,-15.391,2.834,0.765
TreeFar2,Tree,-221.61,-213.08,21.474,3.544,1.079
TreeFar2,Tree,227.59,-224.83,24.93,1.702,1.149
TreeFar1,Tree,230.55,-239.15,33.231,5.031,1.196
TreeFar2,Tree,-232.31,-163.96,-7.232,4.422,1.365
TreeFar2,Tree,234.91,-176.15,-2.465,4.706,1.065
TreeFar1,Tree,-235.38,-196.74,9.187,4.634,1.194
TreeFar1,Tree,236.36,-202.78,11.001,0.07,1.333
TreeFar1,Tree,-237.43,-178.64,-0.703,4.027,1.292
TreeFar2,Tree,243.12,-218.21,22.448,4.564,1.196
TreeFar1,Tree,-245.74,-78.437,-7.71,3.311,1.18
TreeFar2,Tree,-248.14,-168.11,-4.417,1.191,1.377
TreeFar1,Tree,248.5,-132.72,-7.993,0.734,1.339
TreeFar2,Tree,-248.72,-123.25,-8.201,2.433,1.084
TreeFar1,Tree,-249.07,-223.56,27.536,2.12,1.071
TreeFar2,Tree,-250.64,-189.77,6.335,4.422,1.484
TreeFar1,Tree,-251.66,-30.459,-13.911,2.364,1.079
TreeFar1,Tree,-252.26,-237.29,36.261,0.618,1.308
TreeFar2,Tree,254.65,-20.08,-16.242,5.51,1.09
TreeFar2,Tree,254.95,-158.68,-7.485,3.874,1.44
TreeFar1,Tree,255.75,-173.24,-3.623,2.226,1.388
TreeFar1,Tree,-256.01,-67.315,-7.109,1.608,1.319
TreeFar2,Tree,256.14,-44.982,-11.405,0.228,1.277
TreeFar2,Tree,256.23,-209.8,18.941,3.387,1.348
TreeFar2,Tree,257.3,-233.72,37.893,5.569,1.101
TreeFar2,Tree,-257.76,-48.438,-11.452,1.987,1.481
TreeFar2,Tree,258.5,-71.852,-6.877,5.81,1.171
TreeFar2,Tree,-258.99,-206.2,14.298,5.239,1.223
TreeFar1,Tree,-259.01,-2.289,-13.721,4.467,1.25
TreeFar2,Tree,-260.96,-91.986,-6.053,0.719,1.318
TreeFar2,Tree,-264.08,-171.03,-2.456,2.598,1.253
TreeFar2,Tree,-264.34,-16.607,-13.68,3.157,1.121
TreeFar2,Tree,265.28,-113.66,-5.163,1.696,1.273
TreeFar1,Tree,265.54,-147.53,-4.157,5.966,1.468
TreeFar1,Tree,266.51,-94.643,-4.672,0.347,1.342
TreeFar2,Tree,-268.78,-155.99,-3.429,5.909,1.311
TreeFar2,Tree,269.15,-58.65,-6.026,2.321,1.384
TreeFar2,Tree,-269.47,-119.01,-4.527,4.606,1.182
TreeFar2,Tree,-270.76,-141.69,-3.575,5.685,1.095
TreeFar1,Tree,-271.94,-78.56,-3.188,4.06,1.345
TreeFar1,Tree,272.14,-26.425,-10.347,0.481,1.127
TreeFar2,Tree,-272.58,-31.042,-10.724,0.169,1.052
TreeFar1,Tree,272.95,-180.12,2.294,5.106,1.216
TreeFar2,Tree,273.45,-226.06,33.033,3.284,1.21
TreeFar2,Tree,-273.9,-184.53,3.869,0.318,1.412
TreeFar1,Tree,-274.14,-236.64,32.877,2.527,1.332
TreeFar2,Tree,275.18,-43.115,-8.297,3.619,1.204
TreeFar1,Tree,275.69,-6.457,-10.787,1.657,1.3
TreeFar1,Tree,276.21,-165.96,-1.884,1.674,1.066
TreeFar1,Tree,-276.33,-102.21,-1.617,1.627,1.246
TreeFar1,Tree,279.06,-141.49,-2.736,2.945,1.197
TreeFar1,Tree,-281.78,-44.283,-5.691,4.145,1.07
TreeFar2,Tree,282.35,-113.67,-0.072,3.104,1.445
TreeFar2,Tree,284.44,-189.23,7.362,3.709,1.078
TreeFar1,Tree,-284.5,-214.91,19.436,4.707,1.114
TreeFar1,Tree,-286.27,-194.63,9.042,1.147,1.459
TreeFar2,Tree,-286.32,-139.48,0.739,1.912,1.225
TreeFar2,Tree,-287.75,-25.858,-4.719,5.335,1.493
TreeFar1,Tree,-288.89,-172.6,2.876,0.773,1.292
TreeFar2,Tree,-290.36,-80.516,3.04,2.86,1.176
TreeFar2,Tree,291.42,-73.115,2.451,2.771,1.412
TreeFar1,Tree,-291.99,-227.98,28.254,5.899,1.255
TreeFar1,Tree,294.13,-210.42,25.493,2.761,1.188
TreeFar2,Tree,-297.96,-114.26,8.227,1.003,1.339
TreeFar2,Tree,-298.93,-7.679,0.254,5.713,1.243
TreeFar1,Tree,299.51,-140.31,7.446,3.958,1.283
TreeFar2,Tree,-300.63,-157.28,7.997,1.812,1.398
TreeFar1,Tree,301.1,-24.312,-1.1,2.56,1.306
TreeFar1,Tree,-302.5,-55.602,8.118,4.616,1.261
TreeFar2,Tree,304.34,-198.23,16.74,2.382,1.24
TreeFar2,Tree,305.6,-59.024,4.576,5.19,1.432
TreeFar2,Tree,-305.61,-97.79,12.953,4.842,1.214
TreeFar2,Tree,-305.64,-191.64,11.57,1.295,1.147
TreeFar2,Tree,306.53,-43.653,3.458,1.75,1.376
TreeFar2,Tree,-306.76,-72.524,10.737,2.819,1.111
TreeFar2,Tree,307.34,-156.83,12.39,4.472,1.312
TreeFar2,Tree,307.67,-232.19,47.426,2.02,1.415
TreeFar1,Tree,-308.25,-22.891,5.26,2.461,1.388
TreeFar2,Tree,309.11,-9.942,2.494,2.977,1.259
TreeFar1,Tree,-309.36,-217.03,25.781,0.169,1.177
TreeFar1,Tree,-310.14,-236.11,38.88,4.954,1.483
TreeFar2,Tree,-310.73,-43.788,9.175,3.526,1.142
TreeFar1,Tree,310.83,-112.68,9.776,4.453,1.306
TreeFar1,Tree,-310.89,-128.71,14.344,4.282,1.277
TreeFar2,Tree,311.06,-75.442,10.691,2.849,1.105
TreeFar2,Tree,-312.53,-147.98,16.768,2.592,1.461
TreeFar2,Tree,-313.8,-8.246,9.465,5.789,1.169
TreeFar1,Tree,-314.16,-178.22,16.619,3.234,1.26
TreeFar2,Tree,318.23,-166.99,19.59,1.641,1.321
TreeFar2,Tree,318.73,-32.265,7.621,1.145,1.07
TreeFar1,Tree,319.96,-212.66,31.518,2.525,1.449
TreeFar2,Tree,-320.01,-164.47,19.662,0.536,1.444
TreeFar2,Tree,321.01,-194.62,23.953,4.999,1.322
TreeFar1,Tree,321.96,-90.796,14.523,1.525,1.199
TreeFar2,Tree,322.55,-145.33,19.332,1.946,1.274
TreeFar2,Tree,-322.62,-206.92,23.485,3.676,1.259
TreeFar1,Tree,322.81,-235.04,53.224,1.617,1.425
TreeFar1,Tree,-323.53,-192.51,22.589,4.495,1.373
TreeFar2,Tree,323.86,-61.788,13.806,5.285,1.315
TreeFar2,Tree,-324.67,-17.205,15.475,2.079,1.265
TreeFar2,Tree,-325.74,-65.836,21.011,3.751,1.152
TreeFar1,Tree,-325.99,-239.09,46.805,5.648,1.472
TreeFar2,Tree,326.2,-120.92,19.547,5.213,1.166
TreeFar2,Tree,-326.39,-43.419,18.173,5.934,1.323
TreeFar1,Tree,-326.48,-81.167,24.032,2.539,1.431
TreeFar1,Tree,-1.989,437.62,-11.558,0.183,1.094
TreeFar2,Tree,3.161,420.93,-7.447,1.743,1.153
TreeFar1,Tree,-7.042,459.92,-15.285,2.88,1.267
TreeFar2,Tree,7.272,465.2,-15.643,1.634,1.073
TreeFar2,Tree,-7.476,487.95,-15.905,1.847,1.217
TreeFar2,Tree,13.658,446.08,-14.203,3.155,1.058
TreeFar2,Tree,14.029,485.85,-16.667,0.101,1.464
TreeFar2,Tree,-16.857,433.99,-10.025,4.232,1.269
TreeFar1,Tree,-21.851,475.84,-15.441,2.69,1.465
TreeFar1,Tree,-22.689,416.49,-7.398,0.301,1.263
TreeFar2,Tree,24.807,422.35,-8.574,2.572,1.497
TreeFar2,Tree,27.415,470.9,-15.735,1.357,1.151
TreeFar1,Tree,-27.602,451.82,-14.742,0.967,1.076
TreeFar2,Tree,-32.902,488.82,-16.001,1.7,1.446
TreeFar1,Tree,-38.285,424.59,-8.201,0.734,1.209
TreeFar2,Tree,40.421,446.14,-12.481,4.873,1.246
TreeFar2,Tree,40.938,466.08,-15.441,4.669,1.052
TreeFar2,Tree,-42.701,470.42,-15.255,0.011,1.313
TreeFar2,Tree,-43.125,453.2,-14.688,4.024,1.461
Tree1,Tree,46.925,402.66,-8.17,1.891,0.928
Blossom,Tree,-48.495,387.36,-6.872,1.5,0.871
Blossom,Tree,-48.933,402.74,-7.311,3.557,0.787
TreeFar2,Tree,49.24,488.96,-15.956,1.739,1.136
TreeFar1,Tree,51.621,416.58,-7.473,2.878,1.305
TreeFar2,Tree,-51.839,435.86,-10.09,0.479,1.47
TreeFar1,Tree,-55.005,415.33,-7.216,3.779,1.357
TreeFar2,Tree,-55.387,492.68,-14.969,5.905,1.088
Tree1,Tree,55.575,344.11,-8.358,1.736,0.867
Tree1,Tree,56.508,394.53,-8.14,4.095,0.763
Tree3,Tree,57.097,384.04,-8.002,1.556,0.865
Blossom,Tree,-59.626,350.3,-7.041,2.444,0.831
Blossom,Tree,-59.696,380.22,-8.032,3.782,0.921
Tree2,Tree,61.33,365.6,-7.197,3.251,0.869
Blossom,Tree,63.027,376.97,-7.369,3.106,0.729
Tree3,Tree,-63.158,367.56,-7.527,2.25,0.794
TreeFar1,Tree,63.176,450.93,-12.157,1.503,1.481
TreeFar2,Tree,-63.777,538.92,-15.735,3.881,1.344
Tree2,Tree,-64.049,390.42,-7.538,1.528,0.908
TreeFar2,Tree,-65.408,543.13,-15.78,0.052,1.196
TreeFar1,Tree,66.075,489.81,-16.078,3.576,1.407
Tree2,Tree,66.813,352.43,-6.327,3.98,0.711
TreeFar2,Tree,67.284,520.47,-16.79,3.137,1.132
TreeFar2,Tree,67.492,497.6,-16.121,3.771,1.241
TreeFar2,Tree,-67.496,500.14,-16.162,2.813,1.253
TreeFar1,Tree,-68.221,515.58,-16.472,4.354,1.622
TreeFar2,Tree,-68.523,474.87,-15.997,0.759,1.407
TreeFar2,Tree,68.687,417.07,-8.235,3.62,1.167
TreeFar1,Tree,69.608,436.01,-9.57,2.194,1.065
Tree1,Tree,-69.986,380.4,-7.728,0.55,0.914
TreeFar2,Tree,-70.172,518.36,-16.357,3.298,1.235
TreeFar1,Tree,-70.516,518.7,-16.332,3.439,1.375
TreeFar2,Tree,70.859,467.21,-16.35,0.943,1.37
Tree2,Tree,-71.431,397.06,-6.872,0.709,0.869
TreeFar1,Tree,-72.72,411.06,-7.135,2.691,1.189
TreeFar1,Tree,-72.798,528.3,-15.57,1.204,1.678
TreeFar2,Tree,-73.087,461,-15.379,5.535,1.294
TreeFar1,Tree,74.546,501.91,-16.614,2.714,1.303
Blossom,Tree,-80.705,212.78,-24.294,3.089,0.741
Tree1,Tree,80.946,108.11,-24.412,1.586,0.774
Tree2,Tree,-81.094,31.519,-23.975,0.713,0.731
TreeFar2,Tree,-81.632,426.68,-9.759,2.311,1.383
TreeFar2,Tree,-81.749,503.28,-17.04,3.205,1.455
Tree3,Tree,-82.008,198.83,-23.134,3.353,0.78
TreeFar1,Tree,82.603,547.01,-16.706,2.402,1.392
Blossom,Tree,-83.178,43.021,-23.664,5.479,0.715
Tree3,Tree,83.982,204.39,-25.247,4.794,0.701
TreeFar2,Tree,-84.075,485.65,-17.227,0.175,1.133
TreeFar2,Tree,85.231,450.21,-12.538,1.686,1.272
Tree1,Tree,-86.737,324.92,-12.499,0.294,0.714
Blossom,Tree,86.932,214.4,-24.947,1.993,0.772
TreeFar2,Tree,87.896,471.06,-15.498,5.321,1.401
TreeFar2,Tree,88.584,527.7,-15.531,0.666,1.607
TreeFar2,Tree,-89.039,467.52,-15.412,2.48,1.401
TreeFar1,Tree,89.252,517.03,-15.841,4.114,1.533
TreeFar2,Tree,90.144,498.34,-16.672,3.719,1.478
TreeFar2,Tree,-90.861,440.31,-12.066,1.503,1.442
TreeFar2,Tree,-91.253,490.44,-17.014,5.107,1.368
Tree1,Tree,92.32,194.19,-23.186,1.696,0.989
TreeFar2,Tree,93.435,426.1,-8.248,3.438,1.381
Blossom,Tree,-93.656,314.22,-15.008,2.162,0.729
TreeFar2,Tree,-94.072,506.48,-16.157,4.093,1.534
TreeFar1,Tree,-94.748,421.73,-8.269,0.802,1.28
TreeFar1,Tree,96.863,513.85,-15.866,5.075,1.108
TreeFar2,Tree,-97.32,502.96,-15.877,1.702,1.401
TreeFar2,Tree,-98.097,492.39,-16.247,2.851,1.695
TreeFar2,Tree,-98.917,500.05,-15.771,3.331,1.556
TreeFar2,Tree,99.836,408.61,-6.958,0.841,1.143
TreeFar2,Tree,101.03,483.32,-15.057,4.177,1.071
TreeFar2,Tree,101.13,453.8,-14.356,5.214,1.435
TreeFar2,Tree,-101.69,492.47,-15.965,3.044,1.111
TreeFar2,Tree,-102.32,484.31,-16.191,5.966,1.538
TreeFar1,Tree,-105.97,486.75,-16.046,0.662,1.239
TreeFar1,Tree,106.55,506.26,-16.01,4.091,1.538
Tree2,Tree,106.69,232.64,-23.138,2.912,0.706
Tree2,Tree,-107,300.49,-17.408,4.229,0.827
TreeFar2,Tree,-107.45,431.39,-8.561,0.368,1.247
TreeFar1,Tree,108.97,522.47,-16.101,4.596,1.312
TreeFar2,Tree,109.37,496.96,-16.041,4.216,1.255
TreeFar2,Tree,-109.5,472.28,-16.448,5.397,1.44
Tree1,Tree,109.5,14.135,-21.237,1.199,0.775
TreeFar2,Tree,111.39,503.61,-16.076,5.76,1.443
TreeFar2,Tree,-113.56,455.42,-14.782,2.402,1.351
TreeFar2,Tree,113.57,430.05,-10.373,1.223,1.061
Blossom,Tree,113.96,195.98,-21.599,2.853,0.757
TreeFar2,Tree,115.15,415.59,-8.256,2.864,1.313
Blossom,Tree,-115.67,387.95,-6.961,2.053,0.744
TreeFar1,Tree,-117.22,500.98,-14.934,5.997,1.306
TreeFar2,Tree,-118.65,515.37,-15.387,5.549,1.697
TreeFar2,Tree,120.59,484.03,-16.592,3.992,1.272
TreeFar1,Tree,-120.64,418.68,-6.094,0.968,1.245
Blossom,Tree,-121.04,398.79,-7.081,3.53,0.713
Tree1,Tree,121.2,136.51,-19.872,4.943,0.862
TreeFar1,Tree,-121.21,520.45,-15.791,5.083,1.695
TreeFar2,Tree,-122.27,496.86,-15.402,0.946,1.311
TreeFar1,Tree,-122.39,495.32,-15.566,1.721,1.326
Tree2,Tree,-122.65,58.488,-21.96,4.275,0.704
TreeFar1,Tree,125.03,520.41,-15.561,0.742,1.4
TreeFar2,Tree,-125.27,516.36,-15.068,5.77,1.253
TreeFar1,Tree,126.03,516.93,-15.311,3.19,1.629
TreeFar1,Tree,-126.5,508.92,-14.663,5.743,1.186
TreeFar1,Tree,127.07,470.59,-16.595,0.03,1.174
Tree1,Tree,127.24,382.65,-6.202,0.438,0.782
Tree1,Tree,127.59,227.81,-22.409,1.304,0.999
TreeFar2,Tree,-128.68,465.75,-16.178,1.874,1.303
Tree2,Tree,129.55,266.57,-21.282,3.039,0.787
TreeFar2,Tree,-129.91,511.92,-14.601,3.718,1.391
TreeFar2,Tree,130.72,428.12,-8.948,5.334,1.353
Tree3,Tree,130.97,139.12,-20.782,5.369,0.787
TreeFar1,Tree,-131.28,437.25,-10.946,2.105,1.242
TreeFar2,Tree,-131.86,514.98,-14.684,4.952,1.193
Tree1,Tree,-134.16,398.97,-6.724,4.419,0.853
Blossom,Tree,-134.44,7.468,-19.652,0.585,0.87
TreeFar1,Tree,135.2,531.7,-16.377,1.309,1.496
Tree2,Tree,135.75,321.18,-12.796,0.754,0.838
Blossom,Tree,135.81,49.802,-20.927,4.341,0.708
TreeFar2,Tree,135.96,453.93,-13.463,3.54,1.231
TreeFar2,Tree,-137.13,477,-17.815,5.232,1.425
Tree3,Tree,137.52,399.14,-7.624,4.404,0.909
Blossom,Tree,138.19,258.16,-21.008,3.293,0.887
TreeFar2,Tree,138.4,524.52,-15.574,1.329,1.334
TreeFar1,Tree,-138.47,506.08,-14.66,0.804,1.353
TreeFar2,Tree,138.8,539.59,-17.058,2.227,1.108
Tree3,Tree,-139.15,42.67,-20.733,4.649,0.727
TreeFar2,Tree,-139.92,524.58,-15.635,1.36,1.145
TreeFar2,Tree,139.95,515.48,-14.743,2.936,1.648
TreeFar1,Tree,140.72,484.89,-15.661,5.593,1.476
Tree2,Tree,-141.51,28.79,-21.588,2.613,0.913
TreeFar2,Tree,-142.49,490.52,-16.213,2.296,1.201
TreeFar1,Tree,143.66,420.31,-8.372,0.203,1.129
TreeFar2,Tree,-143.91,503.94,-14.746,5.899,1.337
TreeFar1,Tree,-145.53,453.44,-15.114,0.606,1.398
Tree3,Tree,-145.83,399.4,-5.627,3.953,0.852
TreeFar2,Tree,146.4,434.56,-9.863,2.528,1.2
TreeFar1,Tree,-147.14,417.58,-6.802,1.298,1.073
TreeFar2,Tree,-147.48,521.46,-15.52,3.751,1.254
Tree1,Tree,148.39,319.65,-12.68,2.485,0.706
TreeFar1,Tree,150.38,454.41,-13.524,0.688,1.3
Tree1,Tree,-150.56,210.31,-20.044,2.238,0.984
Blossom,Tree,152.43,332.32,-9.888,1.617,0.838
TreeFar1,Tree,154.07,408.86,-8.047,1.127,1.131
TreeFar1,Tree,155.52,518.4,-16.116,5.629,1.325
TreeFar2,Tree,-155.75,521.96,-15.852,0.308,1.51
Tree2,Tree,-157.61,402.63,-5.867,5.583,0.752
TreeFar2,Tree,-157.95,434.15,-10.651,1.471,1.499
Blossom,Tree,158.89,186.03,-18.341,2.403,0.83
TreeFar1,Tree,-159.05,458.13,-15.61,1.619,1.346
TreeFar2,Tree,159.34,500.92,-15.347,5.159,1.358
TreeFar2,Tree,159.56,531.64,-15.822,5.432,1.426
Tree3,Tree,160.14,373.83,-6.95,1.44,0.773
TreeFar1,Tree,160.4,533.21,-15.74,1.089,1.25
Tree2,Tree,160.4,97.651,-21.108,2.28,0.795
TreeFar2,Tree,161.58,424.93,-8.677,3.549,1.445
TreeFar1,Tree,-161.58,534.69,-15.996,1.545,1.314
TreeFar2,Tree,-162.4,479.16,-16.693,1.458,1.06
Tree1,Tree,-162.9,337.01,-7.97,4.898,0.866
TreeFar2,Tree,163.19,447.89,-12.459,1.029,1.447
Blossom,Tree,163.8,126.51,-19.88,2.818,0.807
TreeFar2,Tree,-164.17,556.72,-15.958,0.156,1.57
TreeFar1,Tree,-164.34,539.62,-15.818,3.658,1.128
TreeFar2,Tree,166.12,530.05,-15.801,4.176,1.514
TreeFar2,Tree,166.44,471.96,-16.6,2.838,1.129
TreeFar2,Tree,167.59,523.82,-16.385,1.966,1.127
TreeFar1,Tree,-169.14,528.15,-16.004,5.125,1.229
Tree2,Tree,170.4,47.999,-19.194,0.422,0.805
TreeFar2,Tree,-170.88,496.76,-16.236,0.053,1.099
TreeFar2,Tree,-173.32,423.48,-7.622,1.045,1.101
TreeFar1,Tree,-174.11,438.16,-10.768,5.548,1.243
TreeFar1,Tree,174.27,502.8,-16.887,3.427,1.405
TreeFar2,Tree,174.74,498.23,-16.809,0.434,1.441
Tree1,Tree,-176.09,133.35,-18.949,4.918,0.774
TreeFar1,Tree,-176.2,545.15,-15.333,1.726,1.325
TreeFar1,Tree,177.25,437.67,-9.53,4.912,1.405
TreeFar2,Tree,177.85,421.04,-6.618,4.843,1.166
TreeFar2,Tree,178.29,481.46,-17.34,2.176,1.623
Blossom,Tree,-180.19,290.47,-16.988,1.019,0.754
Tree3,Tree,-180.54,330.8,-10.012,2.534,0.96
TreeFar2,Tree,-182.79,499.26,-16.457,3.535,1.216
TreeFar2,Tree,-184.37,467.04,-14.623,3.563,1.301
TreeFar1,Tree,-184.58,513.59,-16.943,1.619,1.653
Blossom,Tree,-185.19,111.06,-20.168,1.892,0.702
TreeFar2,Tree,187,513.61,-16.762,1.049,1.293
TreeFar1,Tree,187.88,489.67,-16.68,3.886,1.052
TreeFar2,Tree,-188.1,444.18,-12.24,5.343,1.2
TreeFar2,Tree,188.73,470.12,-16.717,5.343,1.414
TreeFar2,Tree,190.35,499.72,-16.237,1.405,1.485
TreeFar1,Tree,-191.17,417.23,-6.66,2.216,1.318
TreeFar2,Tree,191.5,494.73,-16.277,5.9,1.265
TreeFar2,Tree,192.34,418.33,-6.612,1.035,1.266
TreeFar1,Tree,-192.57,512.96,-17.094,3.714,1.552
Tree2,Tree,-196.32,197.28,-18.049,4.368,0.916
TreeFar2,Tree,-196.49,495.66,-16.037,0.283,1.495
TreeFar2,Tree,196.89,457.43,-15.149,5.395,1.485
TreeFar2,Tree,196.96,514.85,-16.056,0.344,1.612
TreeFar1,Tree,197.86,508,-15.861,0.551,1.53
Tree2,Tree,-198.83,13.833,-19.075,0.663,0.966
TreeFar2,Tree,-199.51,472.29,-15.788,4.253,1.321
TreeFar2,Tree,-199.87,509.16,-16.952,0.847,1.663
Tree2,Tree,-199.9,67.596,-17.708,4.528,0.762
TreeFar2,Tree,199.97,498.26,-15.876,1.804,1.224
TreeFar2,Tree,200.14,504.95,-15.771,1.903,1.194
Tree2,Tree,200.39,87.738,-18.291,5.537,0.819
Tree1,Tree,200.65,215.01,-17.813,1.491,0.915
Tree2,Tree,-200.75,76.857,-17.368,1.725,0.853
Tree2,Tree,200.91,247.92,-17.176,0.838,0.754
TreeFar1,Tree,-203.51,453.36,-14.301,2.042,1.495
TreeFar2,Tree,203.6,496.09,-15.902,1.331,1.531
Blossom,Tree,204.81,397.84,-6.663,1.096,0.846
TreeFar1,Tree,-205.53,408.58,-7.035,4.201,1.382
TreeFar2,Tree,-206.54,526.57,-15.262,1.544,1.607
TreeFar1,Tree,206.9,480.98,-15.849,1.667,1.473
Tree1,Tree,-208.47,151.05,-17.498,5.035,0.762
TreeFar2,Tree,209.55,441.68,-11.717,2.677,1.173
Tree1,Tree,209.59,29.727,-18.31,5.387,0.863
TreeFar2,Tree,-210.04,425.66,-8.05,4.634,1.128
Blossom,Tree,210.96,104.75,-16.212,4.947,0.748
Blossom,Tree,-213.77,116.69,-16.112,1.557,0.83
Tree3,Tree,216.25,47.797,-17.139,4.791,0.766
TreeFar2,Tree,217.03,409.78,-7.069,1.549,1.053
TreeFar2,Tree,218.21,425.61,-9.137,4.938,1.37
TreeFar2,Tree,218.68,497.05,-15.578,1.23,1.267
TreeFar2,Tree,-218.9,503.5,-16.756,5.313,1.594
TreeFar1,Tree,-219.34,454.39,-13.889,5.114,1.254
TreeFar1,Tree,-224.39,490.75,-15.514,2.349,1.384
TreeFar1,Tree,224.52,461.73,-15.181,4.608,1.177
TreeFar2,Tree,225.29,511.5,-15.188,4.906,1.215
TreeFar2,Tree,225.59,446.57,-11.631,3.528,1.079
TreeFar1,Tree,-225.87,417.74,-7.931,4.27,1.444
TreeFar1,Tree,227,502.74,-15.364,0.035,1.63
TreeFar1,Tree,-227.16,471.54,-16.17,3.754,1.429
TreeFar2,Tree,-228.5,527.19,-16.028,3.227,1.292
Tree1,Tree,228.96,221.53,-18.011,1.021,0.719
TreeFar2,Tree,231.54,418.01,-8.105,4.571,1.165
TreeFar2,Tree,236.19,482.83,-17.129,2.875,1.181
TreeFar2,Tree,236.58,503.63,-15.566,4.945,1.419
TreeFar2,Tree,237.19,497.42,-15.805,5.009,1.481
TreeFar2,Tree,237.41,511.6,-15.73,3.623,1.592
TreeFar2,Tree,239.3,524.86,-16.427,5.246,1.264
TreeFar2,Tree,-239.47,534.68,-15.205,1.443,1.131
TreeFar2,Tree,240.34,235.77,-16.875,3.111,1.111
TreeFar2,Tree,240.49,527.88,-16.422,0.238,1.598
TreeFar2,Tree,-240.74,493.79,-16.115,3.578,1.176
TreeFar1,Tree,-240.81,445.34,-11.679,4.113,1.092
TreeFar1,Tree,-241.03,524.67,-16.296,3.344,1.596
TreeFar2,Tree,-242.08,511.98,-17.573,4.251,1.294
TreeFar1,Tree,-242.34,418.98,-6.855,1.387,1.177
TreeFar2,Tree,242.66,436.4,-10,2.657,1.249
TreeFar1,Tree,242.7,467.55,-15.991,5.42,1.406
TreeFar2,Tree,242.86,399.95,-8.108,3.387,1.14
TreeFar2,Tree,-245.51,163.08,-16.648,1.881,1.427
TreeFar2,Tree,245.97,535.85,-16.271,0.164,1.549
TreeFar1,Tree,246.46,542.53,-16.108,2.227,1.552
TreeFar1,Tree,247.8,505.76,-15.029,0.637,1.486
TreeFar1,Tree,249.21,504.09,-15,1.622,1.693
TreeFar2,Tree,249.22,332.29,-8.652,2.47,1.36
TreeFar2,Tree,249.68,413.88,-7.332,2.158,1.457
TreeFar2,Tree,-250.34,406.89,-6.893,1.184,1.099
TreeFar2,Tree,251.63,491.82,-15.853,3.703,1.307
TreeFar1,Tree,251.71,449.59,-12.63,2.939,1.052
TreeFar2,Tree,251.82,280.28,-15.678,1.478,1.352
TreeFar1,Tree,-252.25,143.83,-15.132,3.84,1.23
TreeFar2,Tree,252.34,57.326,-14.893,4.601,1.401
TreeFar2,Tree,-253.03,506.91,-17.008,0.129,1.572
TreeFar2,Tree,253.88,527.86,-15.843,2.518,1.481
TreeFar2,Tree,254.5,168.1,-13.533,2.371,1.382
TreeFar2,Tree,-255.48,504.54,-16.675,4.354,1.417
TreeFar2,Tree,-256.2,464.05,-15.471,5.67,1.092
TreeFar2,Tree,256.3,432.06,-9.547,5.28,1.338
TreeFar1,Tree,256.44,126.28,-14.264,4.571,1.143
TreeFar2,Tree,256.7,465,-15.289,5.043,1.49
TreeFar2,Tree,-258.56,191.02,-13.835,3.121,1.155
TreeFar2,Tree,258.68,106.97,-14.816,1.264,1.33
TreeFar2,Tree,259.67,194.09,-15.69,4.247,1.416
TreeFar2,Tree,260.31,35.292,-15.251,2.848,1.325
TreeFar2,Tree,-260.41,416.81,-6.478,1.842,1.354
TreeFar2,Tree,260.41,241.19,-13.916,0.139,1.166
TreeFar1,Tree,-261.25,266.72,-14.024,5.708,1.221
TreeFar2,Tree,261.4,2.584,-13.744,3.748,1.124
TreeFar1,Tree,-262.09,23.971,-13.46,2.905,1.126
TreeFar2,Tree,262.54,151.57,-13.998,5.5,1.259
TreeFar2,Tree,-262.68,306.83,-10.917,0.265,1.142
TreeFar1,Tree,263.08,526.58,-14.747,5.475,1.332
TreeFar2,Tree,264.17,218.16,-13.568,4.581,1.365
TreeFar1,Tree,264.37,369.03,-5.858,4.354,1.203
TreeFar2,Tree,-264.46,513.51,-15.665,5.367,1.635
TreeFar1,Tree,264.65,534.86,-15.314,0.564,1.311
TreeFar2,Tree,-264.77,478.28,-13.88,3.418,1.415
TreeFar1,Tree,-265.27,83.628,-12.696,5.364,1.248
TreeFar2,Tree,265.44,48.564,-12.834,1.813,1.101
TreeFar2,Tree,-265.77,206.69,-12.496,3.984,1.399
TreeFar2,Tree,265.79,178.69,-13.585,5.943,1.066
TreeFar2,Tree,-266.31,229.56,-13.916,3.004,1.349
TreeFar1,Tree,-266.52,99.786,-13.977,5.537,1.289
TreeFar2,Tree,266.75,384.56,-5.345,1.984,1.469
TreeFar1,Tree,-266.76,279.61,-12.643,1.584,1.332
TreeFar2,Tree,-266.83,506.16,-15.204,3.309,1.219
TreeFar2,Tree,267.52,136.13,-13.083,5.046,1.435
TreeFar1,Tree,-267.64,69.36,-12.18,4.335,1.268
TreeFar2,Tree,268.47,87.096,-12.465,4.278,1.489
TreeFar1,Tree,268.54,260.43,-11.187,3.987,1.342
TreeFar2,Tree,-268.89,441.07,-10.265,1.022,1.155
TreeFar2,Tree,268.95,546.18,-14.977,3.029,1.517
TreeFar1,Tree,269.68,300.97,-10.617,4.737,1.273
TreeFar1,Tree,270.28,398.5,-3.768,3.823,1.204
TreeFar1,Tree,-270.51,383.9,-4.119,4.818,1.181
TreeFar1,Tree,-270.82,426.81,-5.931,0.429,1.214
TreeFar2,Tree,-271.22,113.85,-11.011,1.175,1.463
TreeFar2,Tree,271.29,165.61,-11.023,4.491,1.264
TreeFar2,Tree,272.02,355.46,-5.465,3.921,1.34
TreeFar1,Tree,-272.85,153.19,-11.4,0.681,1.4
TreeFar2,Tree,273.19,70.051,-9.993,4.106,1.245
TreeFar2,Tree,273.32,319.56,-6.464,3.584,1.452
TreeFar2,Tree,273.48,415.93,-2.465,1.614,1.419
TreeFar1,Tree,-273.51,188.63,-11.05,2.181,1.103
TreeFar1,Tree,-273.96,345.47,-4.162,5.728,1.153
TreeFar1,Tree,274.17,492.6,-12.867,3.68,1.161
TreeFar2,Tree,-274.83,255.69,-10.941,4.708,1.183
TreeFar2,Tree,-275.7,366.37,-3.956,0.957,1.478
TreeFar2,Tree,-276.23,493.3,-11.681,4.051,1.511
TreeFar1,Tree,276.95,439.06,-6.36,1.576,1.315
TreeFar2,Tree,276.96,340.11,-4.746,4.882,1.429
TreeFar2,Tree,-277.5,49.543,-10.741,5.091,1.231
TreeFar2,Tree,277.94,20.703,-8.904,0.091,1.386
TreeFar2,Tree,279.03,519.97,-11.378,4.549,1.519
TreeFar1,Tree,279.25,42.38,-8.816,2.234,1.195
TreeFar2,Tree,279.31,125.3,-9.244,4.892,1.498
TreeFar1,Tree,-279.57,172.96,-9.143,2.149,1.175
TreeFar1,Tree,-279.97,313.06,-7.558,5.412,1.422
TreeFar2,Tree,281.04,150.02,-9.274,2.624,1.437
TreeFar1,Tree,-281.04,494.07,-9.939,4.247,1.19
TreeFar2,Tree,-282,401.22,-1.866,0.963,1.36
TreeFar2,Tree,-282.16,463.91,-9.949,0.166,1.225
TreeFar2,Tree,-282.22,297.34,-8.088,3.949,1.066
TreeFar2,Tree,-282.55,223.84,-8.222,4.055,1.22
TreeFar2,Tree,282.58,455.96,-8.327,0.549,1.407
TreeFar2,Tree,-283.36,199.8,-6.392,3.631,1.493
TreeFar2,Tree,-283.43,78.104,-6.681,0.622,1.255
TreeFar2,Tree,283.89,56.937,-7.722,0.331,1.114
TreeFar2,Tree,284.2,368.65,-1.153,1.145,1.318
TreeFar1,Tree,-284.62,480.84,-8.408,0.625,1.168
TreeFar2,Tree,-284.66,3.674,-7.043,2.551,1.081
TreeFar2,Tree,-284.89,93.646,-7.34,5.618,1.497
TreeFar1,Tree,285.12,239.36,-6.203,4.757,1.229
TreeFar2,Tree,285.13,261.25,-6.988,2.129,1.356
TreeFar2,Tree,285.88,85.496,-7.243,4.714,1.472
TreeFar2,Tree,-286.18,353.52,-0.656,2.784,1.475
TreeFar1,Tree,286.21,167.76,-8.393,1.499,1.089
TreeFar2,Tree,-287.04,447.69,-5.344,1.198,1.44
TreeFar2,Tree,-287.13,144.06,-5.47,2.868,1.124
TreeFar2,Tree,-287.22,383.93,0.579,5.956,1.13
TreeFar2,Tree,287.37,392.95,2.42,5.533,1.45
TreeFar2,Tree,287.47,409.35,2.328,2.103,1.397
TreeFar2,Tree,-287.49,524.32,-7.896,0.908,1.486
TreeFar2,Tree,287.81,281.47,-6.089,5.651,1.143
TreeFar1,Tree,287.83,485.07,-7.72,1.579,1.451
TreeFar1,Tree,-287.84,424.31,0.464,3.379,1.142
TreeFar2,Tree,287.89,427.63,1.199,3.671,1.159
TreeFar1,Tree,288.12,523.74,-8.291,5.215,1.6
TreeFar1,Tree,-288.18,282.27,-5.682,4.189,1.142
TreeFar1,Tree,289.14,516.45,-7.748,2.032,1.182
TreeFar2,Tree,289.49,529.51,-7.525,2.807,1.498
TreeFar2,Tree,290.3,531.58,-7.047,4.343,1.1
TreeFar2,Tree,-290.42,242.38,-3.716,2.222,1.294
TreeFar2,Tree,290.56,221.25,-3.494,4.397,1.254
TreeFar1,Tree,290.86,69.13,-5.522,2.105,1.278
TreeFar2,Tree,-291.27,34.849,-5.877,4.279,1.117
TreeFar1,Tree,-291.47,53.964,-5.916,2.021,1.106
TreeFar1,Tree,-292.33,105.63,-3.447,0.761,1.472
TreeFar1,Tree,-293.43,170.51,-3.071,5.443,1.489
TreeFar2,Tree,293.49,198.11,-3.937,3.342,1.31
TreeFar2,Tree,294.03,329.77,1.129,5.8,1.098
TreeFar2,Tree,-294.57,410.42,4.317,5.664,1.203
TreeFar1,Tree,294.96,140.67,-3.953,3.848,1.101
TreeFar1,Tree,295.87,24.812,-4.317,5.704,1.398
TreeFar1,Tree,295.98,441.18,3.252,1.462,1.211
TreeFar1,Tree,-296.29,334.18,1.495,5.326,1.259
TreeFar1,Tree,296.33,346.23,5.08,5.629,1.209
TreeFar2,Tree,-297.89,80.672,-2.41,5.219,1.073
TreeFar1,Tree,298.35,2.834,-1.937,5.98,1.309
TreeFar2,Tree,298.71,158.31,-2.411,3.348,1.417
TreeFar2,Tree,-299.16,130.54,-1.155,3.081,1.302
TreeFar2,Tree,-299.25,432.92,4.472,0.411,1.155
TreeFar1,Tree,299.34,475,-1.8,4.349,1.416
TreeFar2,Tree,299.61,308.04,1.708,0.987,1.45
TreeFar2,Tree,-299.64,532.07,-2.677,2.551,1.583
TreeFar2,Tree,299.67,371.74,8.74,5.8,1.475
TreeFar1,Tree,-299.85,294.87,-1.211,4.397,1.123
TreeFar2,Tree,300.08,51.113,-2.554,2.6,1.264
TreeFar2,Tree,-300.1,209.8,1.792,5.236,1.101
TreeFar2,Tree,-300.83,397.23,8.685,0.891,1.241
TreeFar1,Tree,301.29,86.923,-0.519,1.281,1.12
TreeFar1,Tree,-302.41,314.38,0.916,5.31,1.492
TreeFar2,Tree,302.97,264.24,0.53,2.859,1.4
TreeFar2,Tree,303.11,459.64,2.394,3.386,1.197
TreeFar1,Tree,303.42,245.83,1.808,1.907,1.262
TreeFar2,Tree,303.58,394.85,13.585,2.025,1.059
TreeFar1,Tree,-303.69,362.66,9.023,5.419,1.129
TreeFar2,Tree,-303.91,45.036,0.193,5.605,1.168
TreeFar1,Tree,-303.95,60.857,0.332,4.131,1.128
TreeFar2,Tree,-304.29,529.34,-0.273,0.335,1.693
TreeFar1,Tree,304.45,230.64,0.759,0.192,1.113
TreeFar2,Tree,-304.99,5.113,3.115,4.342,1.226
TreeFar2,Tree,-305,261.26,0.77,0.249,1.191
TreeFar2,Tree,305.15,553.75,-1.424,3.98,1.397
TreeFar1,Tree,305.42,178.79,-0.712,5.719,1.451
TreeFar1,Tree,305.89,357.97,12.59,4.383,1.219
TreeFar2,Tree,-306.78,229.81,5.412,2.532,1.329
TreeFar2,Tree,-307.05,562.4,1.1,4.877,1.475
TreeFar1,Tree,307.18,500.01,1.331,4.768,1.408
TreeFar2,Tree,307.52,280.15,2.485,3.828,1.492
TreeFar1,Tree,-307.92,377.59,12.481,5.986,1.116
TreeFar1,Tree,-308.07,179.86,6.288,4.902,1.259
TreeFar2,Tree,-308.35,483.49,5.401,2.577,1.164
TreeFar1,Tree,309.27,110.39,3.232,3.683,1.199
TreeFar2,Tree,-309.41,25.973,5.084,2.298,1.442
TreeFar2,Tree,-309.66,280.94,3.719,3.304,1.159
TreeFar2,Tree,-309.79,443.79,8.441,5.341,1.202
TreeFar2,Tree,310.81,293.9,4.355,4.1,1.304
TreeFar2,Tree,-311.51,459.72,8.928,3.144,1.344
TreeFar1,Tree,312.29,546.3,2.704,1.915,1.139
TreeFar2,Tree,-312.43,531.6,4.223,3.686,1.629
TreeFar2,Tree,312.46,134.96,3.175,4.976,1.494
TreeFar1,Tree,-312.52,534.08,4.289,1.635,1.307
TreeFar2,Tree,-312.59,89.028,4.821,0.151,1.216
TreeFar1,Tree,313.11,438.53,14.326,4.292,1.257
TreeFar2,Tree,313.74,96.841,5.052,3.453,1.416
TreeFar2,Tree,314.06,321.76,10.986,3.852,1.207
TreeFar2,Tree,-314.19,328.33,9.724,0.709,1.113
TreeFar1,Tree,-314.21,215.64,8.484,3.122,1.277
TreeFar1,Tree,-314.35,193.67,11.813,5.38,1.222
TreeFar2,Tree,-314.38,549.47,6.32,0.336,1.349
TreeFar2,Tree,314.57,77.267,6.574,1.857,1.25
TreeFar2,Tree,314.71,418.68,19.404,5.492,1.186
TreeFar2,Tree,-314.73,108.12,6.035,5.838,1.288
TreeFar1,Tree,-314.77,305.63,7.529,5.564,1.459
TreeFar1,Tree,-314.8,128.56,6.189,2.387,1.184
TreeFar1,Tree,315.12,55.553,5.139,5.189,1.365
TreeFar2,Tree,315.88,31.049,6.884,4.387,1.384
TreeFar2,Tree,-316.73,528.79,7.151,1.172,1.554
TreeFar1,Tree,-316.91,402.88,18.914,1.483,1.326
TreeFar2,Tree,317.26,560.27,4.88,5.991,1.427
TreeFar1,Tree,317.64,469.18,10.614,1.108,1.494
TreeFar2,Tree,318.14,216.08,7.637,5.895,1.052
TreeFar2,Tree,-318.54,531.75,8.26,1.999,1.452
TreeFar1,Tree,-318.63,348.4,15.223,3.838,1.17
TreeFar2,Tree,-318.73,37.352,12.093,4.374,1.283
TreeFar2,Tree,321.4,364.74,23.049,0.1,1.116
TreeFar2,Tree,-321.45,15.468,14.409,3.161,1.299
TreeFar1,Tree,-321.76,263.42,10.052,0.952,1.121
TreeFar2,Tree,321.82,187.26,8.763,1.513,1.154
TreeFar2,Tree,321.83,13.23,13.111,5.722,1.309
TreeFar2,Tree,322.87,567.9,9.875,4.151,1.553
TreeFar2,Tree,-323.17,484.33,16.458,0.355,1.461
TreeFar1,Tree,323.24,333.71,18.863,3.819,1.124
TreeFar2,Tree,323.37,566.25,10.021,2.371,1.491
TreeFar2,Tree,-323.96,142.7,13.979,3.297,1.113
TreeFar1,Tree,323.99,489.13,11.97,1.45,1.36
TreeFar2,Tree,-324.11,525.42,12.916,2.503,1.151
TreeFar1,Tree,-324.52,249.56,11.815,3.437,1.079
TreeFar2,Tree,-324.97,176.28,16.548,4.86,1.24
TreeFar1,Tree,325.04,293.04,11.719,4.839,1.27
TreeFar2,Tree,325.07,254.22,10.892,0.15,1.097
TreeFar2,Tree,-325.1,389.11,23.008,5.369,1.442
TreeFar2,Tree,325.18,162.8,10.017,1.705,1.426
TreeFar2,Tree,-325.41,434.37,19.682,1.001,1.248
TreeFar2,Tree,-325.97,158.11,15.059,3.141,1.059
TreeFar2,Tree,326.76,68.842,13.015,1.315,1.149
TreeFar2,Tree,-326.79,470.29,18.886,1.541,1.242
TreeFar2,Tree,327.21,233.78,12.803,3.641,1.136
TreeFar2,Tree,327.66,455.76,19.366,0.5,1.104
TreeFar2,Tree,-327.81,448.19,19.134,1.963,1.309
TreeFar1,Tree,327.83,312.98,16.701,5.205,1.149
TreeFar2,Tree,327.92,557.6,12.523,4.498,1.223
TreeFar1,Tree,328.28,121.37,12.474,1.952,1.329
TreeFar1,Tree,-328.34,277.55,14.925,1.249,1.387
TreeFar2,Tree,328.51,378.89,29.509,1.864,1.149
TreeFar1,Tree,-328.62,202.91,18.694,3.803,1.273
TreeFar1,Tree,-329.11,313.82,18.003,0.285,1.318
TreeFar1,Tree,329.12,86.001,14.42,0.119,1.089
TreeFar2,Tree,329.22,105.38,14.215,1.814,1.438
TreeFar2,Tree,-329.46,58.452,16.478,1.94,1.414
TreeFar2,Tree,329.47,141.75,11.809,5.842,1.338
TreeFar2,Tree,-329.62,73.562,13.602,1.808,1.116
TreeFar2,Tree,329.65,270.26,14.897,5.978,1.068
TreeFar2,Tree,-329.75,230.28,17.436,3.93,1.433
TreeFar2,Tree,-332.92,541.04,17.953,4.597,1.53
TreeFar2,Tree,-336.77,524.17,22.916,5.266,1.504
TreeFar1,Tree,-337.18,544.39,19.911,4.108,1.209
TreeFar2,Tree,342.61,530.57,18.408,1.65,1.5
TreeFar2,Tree,346.88,561.15,26.509,3.507,1.674
TreeFar2,Tree,349.21,531.74,21.853,3.943,1.406
TreeFar2,Tree,-351.4,562.38,22.485,5.762,1.312
TreeFar2,Tree,352.12,540.14,25.488,1.576,1.56
TreeFar2,Tree,352.68,550.56,28.235,1.474,1.233
TreeFar1,Tree,355.75,551.17,29.972,3.076,1.637
TreeFar1,Tree,-359.31,567.31,26.156,3.554,1.675
TreeFar1,Tree,360.12,537.79,29.4,5.905,1.255
TreeFar2,Tree,-361.85,553.86,27.634,1.618,1.377
TreeFar1,Tree,-362.1,578.86,27.416,0.006,1.584
TreeFar2,Tree,367.12,547.75,34.034,2.607,1.372
TreeFar2,Tree,367.23,543.45,33.426,1.089,1.109
TreeFar2,Tree,-367.3,561.74,29.464,5.317,1.135
TreeFar1,Tree,367.73,558.14,34.925,2.328,1.647
TreeFar2,Tree,-368.11,535.99,32.584,4.808,1.167
TreeFar2,Tree,-369.51,568.68,30.459,1.38,1.302
TreeFar2,Tree,-371.63,553.03,30.902,5.575,1.563
TreeFar2,Tree,372.18,563.71,35.756,4.733,1.513
TreeFar1,Tree,373.2,552.2,35.486,1.011,1.692
TreeFar2,Tree,-379.69,574.64,34.641,4.59,1.505
TreeFar2,Tree,382.75,567.78,36.882,1.532,1.573
]]

return VillageData
