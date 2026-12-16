extends SceneTree

func _initialize() -> void:
	print("SETTING=", ProjectSettings.get_setting("physics/3d/physics_engine"))
	var space := PhysicsServer3D.space_create()
	PhysicsServer3D.space_set_active(space, true)
	var direct := PhysicsServer3D.space_get_direct_state(space)
	print("SERVER=", PhysicsServer3D.get_class())
	print("DIRECT_STATE=", direct.get_class() if direct else "null")
	print("HAS_JOLT_CLASS=", ClassDB.class_exists("JoltPhysicsServer3D"))
	PhysicsServer3D.free_rid(space)
	quit(0)
