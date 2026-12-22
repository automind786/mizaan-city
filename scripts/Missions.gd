extends RefCounted

# Naye missions hamesha list ke END mein add karo (save index yaad rakhta hai).
# target_place: "PARK", "WORKSHOP", "BANK", "MARKET"
# energy_cost 0 = pahunchte hi complete, 0 se zyada = INTERACT dabana padega (max 100)
const LIST: Array[Dictionary] = [
{"id": "park_visit", "title": "Park mein jao aur fresh air lo", "target_place": "PARK",
"reward_xp": 20, "reward_coins": 50, "energy_cost": 0},
{"id": "workshop_learn", "title": "Workshop mein pehla skill seekho", "target_place": "WORKSHOP",
"reward_xp": 30, "reward_coins": 20, "energy_cost": 10},
{"id": "bank_open", "title": "Bank jaakar apna balance check karo", "target_place": "BANK",
"reward_xp": 25, "reward_coins": 40, "energy_cost": 0},
{"id": "market_snack", "title": "Market se healthy snack kharido", "target_place": "MARKET",
"reward_xp": 25, "reward_coins": 30, "energy_cost": 0},
{"id": "park_exercise", "title": "Park mein morning walk karo", "target_place": "PARK",
"reward_xp": 35, "reward_coins": 25, "energy_cost": 0},
{"id": "workshop_coding", "title": "Workshop mein coding practice karo", "target_place": "WORKSHOP",
"reward_xp": 50, "reward_coins": 60, "energy_cost": 15},
{"id": "bank_savings", "title": "Bank mein saving plan banao", "target_place": "BANK",
"reward_xp": 40, "reward_coins": 80, "energy_cost": 10},
{"id": "market_budget", "title": "Market mein budget shopping karo", "target_place": "MARKET",
"reward_xp": 45, "reward_coins": 55, "energy_cost": 10},
{"id": "park_cleanup", "title": "Park saaf rakhne mein madad karo", "target_place": "PARK",
"reward_xp": 60, "reward_coins": 70, "energy_cost": 15},
{"id": "workshop_project", "title": "Workshop mein apna project banao", "target_place": "WORKSHOP",
"reward_xp": 80, "reward_coins": 100, "energy_cost": 20},
{"id": "bank_goal", "title": "Bank mein apna target goal set karo", "target_place": "BANK",
"reward_xp": 70, "reward_coins": 120, "energy_cost": 10},
{"id": "market_share", "title": "Market se dost ke liye gift lo", "target_place": "MARKET",
"reward_xp": 90, "reward_coins": 150, "energy_cost": 20},
]
