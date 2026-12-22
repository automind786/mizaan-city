extends RefCounted

# Naye missions hamesha list ke END mein add karo (save index yaad rakhta hai).
# target_place: "PARK", "WORKSHOP", "BANK", "MARKET"
# energy_cost 0 = pahunchte hi complete, 0 se zyada = INTERACT dabana padega (max 100)
const LIST: Array[Dictionary] = [
	{"id": "park_visit", "title": "Park mein jao", "target_place": "PARK",
		"reward_xp": 20, "reward_coins": 50, "energy_cost": 0},
	{"id": "workshop_learn", "title": "Workshop mein seekho", "target_place": "WORKSHOP",
		"reward_xp": 30, "reward_coins": 20, "energy_cost": 10},
]
