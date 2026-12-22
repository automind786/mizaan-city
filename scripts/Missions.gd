extends RefCounted
class_name Missions

## Mizaan City: positive, skill-building mission definitions.
## All missions are peaceful and focus on learning, community, and healthy activities.

const LIST: Array[Dictionary] = [
	{
		"id": "park_visit",
		"title": "Park mein jao",
		"target_place": "PARK",
		"reward_xp": 20,
		"reward_coins": 50,
		"energy_cost": 0
	},
	{
		"id": "workshop_learn",
		"title": "Workshop mein seekho",
		"target_place": "WORKSHOP",
		"reward_xp": 30,
		"reward_coins": 20,
		"energy_cost": 10
	}
]

## Returns a mission dictionary by its ID, or an empty dictionary if not found.
static func get_mission(mission_id: String) -> Dictionary:
	for mission: Dictionary in LIST:
		if str(mission.get("id", "")) == mission_id:
			return mission.duplicate(true)
	return {}

## Returns all mission definitions as copies so callers cannot modify LIST.
static func get_all_missions() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for mission: Dictionary in LIST:
		result.append(mission.duplicate(true))
	return result

## Returns true when the supplied mission ID exists.
static func has_mission(mission_id: String) -> bool:
	for mission: Dictionary in LIST:
		if str(mission.get("id", "")) == mission_id:
			return true
	return false
