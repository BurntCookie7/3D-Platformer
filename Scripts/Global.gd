extends Node

var save_path = "user://SaveData.cfg"
var unlocks: Dictionary[StringName, bool] = {
	
}


var player: Node3D

func _ready() -> void:
	if FileAccess.file_exists("user://SaveData.cfg"):
		pass
	else:
		var config_file = ConfigFile.new()
		config_file.save(save_path)
		save_game()
	load_game()

func save_game():
	for key in unlocks:
			save_value("Unlocks", key, unlocks[key])
	

func save_value(section, key, variant):
	var config = ConfigFile.new()
	config.load(save_path)
	config.set_value(section, key, variant)
	config.save(save_path)
	
func load_game():
	var config = ConfigFile.new()
	if config.load(save_path) != OK:
		return #no save
	
	for unlock in unlocks:
		unlocks[unlock] = config.get_value("Unlocks", unlock, unlocks[unlock])
	
