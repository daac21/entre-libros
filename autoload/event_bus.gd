extends Node
## Señales globales. Los sistemas se comunican por aquí para no depender entre sí.

signal character_changed(character_id: String)
signal quest_started(quest_id: String)
signal quest_completed(quest_id: String)
signal item_collected(item_id: String)
signal inventory_changed
signal flag_changed(flag: String)
signal dialogue_requested(dialogue_id: String)
signal world_unlocked(world_id: String)
signal game_saved
