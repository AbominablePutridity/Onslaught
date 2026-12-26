class_name Weapons
extends RefCounted
## Weapon definitions. Model frame: origin at trigger area, barrel toward -Z, +Y up.
## Every weapon has its own damage, fire rate, magazine, spread and recoil.
## "slot": primary (slot 1 key), secondary (slot 2 key), melee (slot 3 key).
## "price": shop price in kill points (0 = not sold, starter weapon).

const SHOP_LIST := ["dual_m1911", "colt_python", "remington_870", "awm_sniper", "m249_saw"]

const DATA := {
	"mp5_smg": {
		"name": "HK MP5A3", "model": "res://assets/models/weapons/mp5_smg.obj",
		"kind": "gun", "slot": "primary", "auto": true, "price": 0,
		"damage": 24.0, "fire_interval": 0.12, "magazine": 30, "reserve": 150,
		"reload_time": 1.8, "spread_deg": 0.75, "spread_growth": 0.10, "spread_max": 1.7,
		"pellets": 1, "range": 120.0,
		"recoil_pitch": 0.55, "recoil_yaw": 0.30, "recoil_kick": 1.0,
		"muzzle": Vector3(0.0, 0.060, -0.310),
		"grip": Vector3(0.0, -0.035, 0.055),
		"foregrip": Vector3(0.0, 0.022, -0.185),
		"vm_pos": Vector3(0.15, -0.255, -0.52), "vm_rot": Vector3(0.0, 2.5, 0.0),
	},
	"m1911_pistol": {
		"name": "Colt M1911A1", "model": "res://assets/models/weapons/m1911_pistol.obj",
		"kind": "gun", "slot": "secondary", "auto": false, "price": 0,
		"damage": 34.0, "fire_interval": 0.16, "magazine": 7, "reserve": 49,
		"reload_time": 1.5, "spread_deg": 0.5, "spread_growth": 0.30, "spread_max": 1.6,
		"pellets": 1, "range": 100.0,
		"recoil_pitch": 1.0, "recoil_yaw": 0.45, "recoil_kick": 1.15,
		"muzzle": Vector3(0.0, 0.053, -0.122),
		"grip": Vector3(0.0, -0.027, 0.050),
		"foregrip": Vector3(-0.020, -0.062, 0.052),
		"vm_pos": Vector3(0.13, -0.18, -0.43), "vm_rot": Vector3(0.0, 2.0, 0.0),
	},
	"ka_bar_knife": {
		"name": "KA-BAR USMC", "model": "res://assets/models/weapons/ka_bar_knife.obj",
		"kind": "melee", "slot": "melee", "auto": false, "price": 0,
		"damage": 65.0, "fire_interval": 0.55, "magazine": 0, "reserve": 0,
		"reload_time": 0.0, "spread_deg": 0.0, "spread_growth": 0.0, "spread_max": 0.0,
		"pellets": 1, "range": 1.9,
		"recoil_pitch": 0.3, "recoil_yaw": 0.1, "recoil_kick": 0.4,
		"muzzle": Vector3(0.0, 0.0, -0.18),
		"grip": Vector3(0.0, -0.003, 0.035),
		"foregrip": null,
		"vm_pos": Vector3(0.20, -0.235, -0.44), "vm_rot": Vector3(18.0, 25.0, -78.0),
	},
	"dual_m1911": {
		"name": "Dual M1911A1", "model": "res://assets/models/weapons/dual_m1911.obj",
		"kind": "gun", "slot": "secondary", "auto": false, "price": 100,
		"damage": 30.0, "fire_interval": 0.15, "magazine": 14, "reserve": 56,
		"reload_time": 2.0, "spread_deg": 1.6, "spread_growth": 0.5, "spread_max": 3.2,
		"pellets": 2, "range": 80.0,
		"recoil_pitch": 1.3, "recoil_yaw": 0.60, "recoil_kick": 1.35,
		"muzzle": Vector3(0.0, 0.053, -0.235),
		"grip": Vector3(0.115, -0.030, 0.050),
		"foregrip": Vector3(-0.125, -0.062, 0.050),
		"vm_pos": Vector3(0.04, -0.205, -0.47), "vm_rot": Vector3(0.0, 0.0, 0.0),
	},
	"colt_python": {
		"name": "Colt Python", "model": "res://assets/models/weapons/colt_python.obj",
		"kind": "gun", "slot": "secondary", "auto": false, "price": 150,
		"damage": 62.0, "fire_interval": 0.42, "magazine": 6, "reserve": 30,
		"reload_time": 2.1, "spread_deg": 0.35, "spread_growth": 0.5, "spread_max": 2.4,
		"pellets": 1, "range": 120.0,
		"recoil_pitch": 2.2, "recoil_yaw": 0.55, "recoil_kick": 1.9,
		"muzzle": Vector3(0.0, 0.066, -0.238),
		"grip": Vector3(0.0, 0.0, 0.120),
		"foregrip": Vector3(-0.020, -0.040, 0.112),
		"vm_pos": Vector3(0.14, -0.175, -0.43), "vm_rot": Vector3(0.0, 2.0, 0.0),
	},
	"remington_870": {
		"name": "Remington 870", "model": "res://assets/models/weapons/remington_870.obj",
		"kind": "gun", "slot": "primary", "auto": false, "price": 200,
		"damage": 13.0, "fire_interval": 0.85, "magazine": 6, "reserve": 24,
		"reload_time": 2.4, "spread_deg": 4.2, "spread_growth": 0.2, "spread_max": 4.8,
		"pellets": 8, "range": 40.0,
		"recoil_pitch": 3.2, "recoil_yaw": 0.70, "recoil_kick": 2.3,
		"muzzle": Vector3(0.0, 0.072, -0.595),
		"grip": Vector3(0.0, 0.0, 0.075),
		"foregrip": Vector3(0.0, 0.012, -0.325),
		"vm_pos": Vector3(0.20, -0.33, -0.64), "vm_rot": Vector3(0.0, 2.5, 0.0),
	},
	"awm_sniper": {
		"name": "AWM Sniper", "model": "res://assets/models/weapons/awm_sniper.obj",
		"kind": "gun", "slot": "primary", "auto": false, "price": 300, "aim_fov": 20.0,
		"damage": 115.0, "fire_interval": 1.25, "magazine": 5, "reserve": 15,
		"reload_time": 2.8, "spread_deg": 0.08, "spread_growth": 0.0, "spread_max": 0.0,
		"pellets": 1, "range": 200.0,
		"recoil_pitch": 3.6, "recoil_yaw": 0.50, "recoil_kick": 2.4,
		"muzzle": Vector3(0.0, 0.078, -0.835),
		"grip": Vector3(0.0, -0.025, 0.048),
		"foregrip": Vector3(0.0, 0.012, -0.220),
		"vm_pos": Vector3(0.22, -0.32, -0.78), "vm_rot": Vector3(0.0, 2.0, 0.0),
	},
	"m249_saw": {
		"name": "FN M249 SAW", "model": "res://assets/models/weapons/m249_saw.obj",
		"kind": "gun", "slot": "primary", "auto": true, "price": 400,
		"damage": 30.0, "fire_interval": 0.065, "magazine": 100, "reserve": 200,
		"reload_time": 4.0, "spread_deg": 1.5, "spread_growth": 0.09, "spread_max": 2.8,
		"pellets": 1, "range": 140.0,
		"recoil_pitch": 0.7, "recoil_yaw": 0.50, "recoil_kick": 1.3,
		"muzzle": Vector3(0.0, 0.082, -0.660),
		"grip": Vector3(0.0, -0.030, 0.050),
		"foregrip": Vector3(0.0, 0.040, -0.330),
		"vm_pos": Vector3(0.15, -0.28, -0.60), "vm_rot": Vector3(0.0, 2.5, 0.0),
	},
}


## Rounds per minute for the fire rate line of the shop.
static func rpm(w: Dictionary) -> int:
	return int(round(60.0 / maxf(float(w["fire_interval"]), 0.001)))
