extends Node3D

# UI related

# Buttons
@onready var BTN_loadModel : Button = $UI/HBox/Header/HeaderOptions/BTN_loadModel
@onready var BTN_removeModel : Button = $UI/HBox/Header/HeaderOptions/BTN_removeModel
@onready var BTN_sceneModels : MenuButton = $UI/HBox/Header/HeaderOptions/MENU_sceneModels
@onready var BTN_sceneLights : Button = $UI/HBox/Footer/FooterOptions/BTN_sceneLights
@onready var BTN_extrasModel : Button = $UI/HBox/Footer/FooterOptions/BTN_extrasModel
@onready var BTN_lightOn : CheckBox = $UI/HBox/Center/VBoxContainer/LightsPopup/PanelContainer2/VBoxContainer3/VBoxContainer2/CenterContainer/BTN_LightOn
@onready var BTN_boneMode : Button = $UI/HBox/Center/CenterContainer/VBoxContainer/HBoxContainer2/BTN_BoneMode
@onready var BTN_boneAxisX : Button = $UI/HBox/Center/CenterContainer/VBoxContainer/HBoxContainer/BTN_BoneAxis_X
@onready var BTN_boneAxisY : Button = $UI/HBox/Center/CenterContainer/VBoxContainer/HBoxContainer/BTN_BoneAxis_Y
@onready var BTN_boneAxisZ : Button = $UI/HBox/Center/CenterContainer/VBoxContainer/HBoxContainer/BTN_BoneAxis_Z
@onready var BTN_boneGlobal : Button = $UI/HBox/Center/CenterContainer/VBoxContainer/HBoxContainer2/BTN_BoneGlobal
@onready var BTN_boneMirror : Button = $UI/HBox/Center/CenterContainer/VBoxContainer/BTN_BoneMirror
@onready var BTN_boneUndo : Button = $UI/HBox/Center/CenterContainer/VBoxContainer/BTN_BoneUndo
@onready var BTN_boneRedo : Button = $UI/HBox/Center/CenterContainer/VBoxContainer/BTN_BoneRedo
@onready var BTN_boneShow : Button = $UI/HBox/Center/CenterContainer2/VBoxContainer/BTN_BoneShow
@onready var BTN_boneReset : Button = $UI/HBox/Center/CenterContainer2/VBoxContainer/BTN_BoneReset
@onready var BTN_sceneStuff : Button = $UI/HBox/Footer/FooterOptions/BTN_sceneSettings
@onready var BTN_panelAdd : Button = $UI/HBox/Center/VBoxContainer/ScenePopup/PanelContainer/VBoxContainer/HBoxContainer/BTN_panelAdd
@onready var BTN_panelRemove : Button = $UI/HBox/Center/VBoxContainer/ScenePopup/PanelContainer/VBoxContainer/HBoxContainer/BTN_panelRemove
@onready var BTN_panelUpdate : Button = $UI/HBox/Center/VBoxContainer/ScenePopup/PanelContainer/VBoxContainer/HBoxContainer/BTN_panelUpdate
@onready var BTN_panelLoad : Button = $UI/HBox/Center/VBoxContainer/ScenePopup/PanelContainer/VBoxContainer/HBoxContainer/BTN_panelLoad
@onready var BTN_panelSave : Button = $UI/HBox/Center/VBoxContainer/ScenePopup/PanelContainer/VBoxContainer/HBoxContainer/BTN_panelSave

# Popups
@onready var POPUP_extrasPop : Control = $UI/HBox/Center/VBoxContainer/ExtraPopup
@onready var POPUP_extrasParts : VBoxContainer = $UI/HBox/Center/VBoxContainer/ExtraPopup/PanelContainer/ScrollContainer/extraParts
@onready var POPUP_lightsPop : Control = $UI/HBox/Center/VBoxContainer/LightsPopup
@onready var POPUP_scenePop : Control = $UI/HBox/Center/VBoxContainer/ScenePopup

# Labels
@onready var TXT_BoneName : RichTextLabel = $UI/HBox/TXT_BoneName
@onready var TXT_BoneTransf : RichTextLabel = $UI/HBox/TXT_BoneTransf

# Sliders
@onready var SLIDER_lightIntensity : HSlider = $UI/HBox/Center/VBoxContainer/LightsPopup/PanelContainer2/VBoxContainer3/VBoxContainer2/HBoxContainer/HSL_LightIntensity
@onready var SLIDER_lightX : HSlider = $UI/HBox/Center/VBoxContainer/LightsPopup/PanelContainer2/VBoxContainer3/VBoxContainer2/HBoxContainer2/HSL_LightX
@onready var SLIDER_lightY : HSlider = $UI/HBox/Center/VBoxContainer/LightsPopup/PanelContainer2/VBoxContainer3/VBoxContainer2/HBoxContainer3/HSL_LightY

# Tabs
@onready var TAB_Lights : TabBar = $UI/HBox/Center/VBoxContainer/LightsPopup/PanelContainer2/VBoxContainer3/VBoxContainer/PanelContainer/TAB_Lights

# Confirmation dialogs
@onready var CD_boneReset : ConfirmationDialog = $UI/CD_boneReset

# Internal
@onready var POSE_Controller:PoseController = $UI/PoseController
@onready var SCENE_Manager:SceneManager = $SceneManager
@onready var UI_BoneMarkers:BoneMarkers = $UI/BoneMarkers
@onready var REF_panelEntry : Container = $UI/HBox/Center/VBoxContainer/ScenePopup/PanelContainer/VBoxContainer/ScrollContainer/VBoxContainer/panelEntry
@onready var PANEL_list : Container = $UI/HBox/Center/VBoxContainer/ScenePopup/PanelContainer/VBoxContainer/ScrollContainer/VBoxContainer

# Variables
const MODE_ICONS := [preload("res://assets/rotate.png"), preload("res://assets/move.png"), preload("res://assets/scale.png")]  # indexed by PoseController.Mode

# Axis buttons only work while HELD. Godot turns just the first finger into mouse events, so the
# buttons can't see a second finger: held state is tracked from raw touches in _input() instead.
var _axis_buttons: Array[Button] = []  # X, Y, Z
var _axis_fingers := {}  # touch index -> axis (0, 1, 2) of the button that finger is holding
var _axis_mouse: int = -1  # axis held by a real mouse press

const MODEL_ICON := preload("res://assets/model.png")
const MAX_MODELS := 2  ## how many models can be in the scene at once (2 while testing; raise it freely)
const LOG_PERF := true  ## prints object / memory / render stats after every add and remove, see _log_perf()
const TRUST_GROUP_ALPHA := true  ## transparency follows the mesh's render group; false = any image with transparent pixels becomes cut-out (old behaviour)

## Everything that belongs to ONE model in the scene.
class ModelEntry extends RefCounted:
	var name: String  ## shown in the models menu: the folder the .xps was in
	var model_path: String
	var texture_root: String
	var root: Node3D  ## the model's scene node (moving / rotating / scaling it moves the whole model)
	var skeleton: Skeleton3D
	var spawn_transform := Transform3D.IDENTITY  ## where it was placed; resetting the model's node goes back here
	var undo: Array[Dictionary] = []  ## pose history, per model: bone indices only mean something for their own skeleton
	var redo: Array[Dictionary] = []

var _models: Array[ModelEntry] = []
var _active: ModelEntry  ## the model whose bones are shown and which can be posed
var _model_counter := 0
var _panel_counter := 0
var _panels: Array[Dictionary] = []
var _selected_panel: Dictionary = {}
var _last_panel_tap: Dictionary = {}
var _last_panel_tap_ms := 0

func _ready():
	_setup_ui()

# func _process(delta: float) -> void:

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			var axis := _axis_button_at(event.position)
			if axis >= 0:
				_axis_fingers[event.index] = axis
				_refresh_held_axes()
		elif _axis_fingers.has(event.index):
			_axis_fingers.erase(event.index)
			_refresh_held_axes()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		_axis_mouse = _axis_button_at(event.position) if event.pressed else -1  # emulated touch mouse is covered above
		_refresh_held_axes()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_axis_fingers.clear()  # a release can get lost when the app loses focus
		_axis_mouse = -1
		_refresh_held_axes()

## Which axis button (0 = X, 1 = Y, 2 = Z) is under `pos`, or -1.
func _axis_button_at(pos: Vector2) -> int:
	for k in _axis_buttons.size():
		var btn := _axis_buttons[k]
		if not btn.disabled and btn.is_visible_in_tree() and btn.get_global_rect().has_point(pos):
			return k
	return -1

func _refresh_held_axes() -> void:
	var held := Vector3.ZERO
	for axis in _axis_fingers.values():
		held[axis] = 1.0
	if _axis_mouse >= 0:
		held[_axis_mouse] = 1.0
	POSE_Controller.touch_axes = held
	for k in _axis_buttons.size():
		# Shows the pressed look for fingers the button itself can't see.
		var btn := _axis_buttons[k]
		if held[k] != 0.0:
			btn.add_theme_stylebox_override("normal", btn.get_theme_stylebox("pressed"))
		else:
			btn.remove_theme_stylebox_override("normal")

func _refresh_history_buttons() -> void:
	BTN_boneUndo.disabled = not POSE_Controller.can_undo()
	BTN_boneRedo.disabled = not POSE_Controller.can_redo()

## Shows how far the selected bone is from rest, in the mode being posed: [x, y, z].
func _refresh_transform_label() -> void:
	var v := POSE_Controller.get_transform_readout(UI_BoneMarkers.active, POSE_Controller.current_mode)
	TXT_BoneTransf.text = "[%s, %s, %s]" % [_fmt(v.x), _fmt(v.y), _fmt(v.z)]

static func _fmt(x: float) -> String:
	x = snappedf(x, 0.001)
	return String.num(0.0 if absf(x) < 0.0005 else x)

# -----------------| CUSTOM FUNCTIONS |-----------------
func _setup_ui():
	## Buttons
	BTN_panelAdd.pressed.connect(_add_scene_panel)
	BTN_panelUpdate.pressed.connect(_update_scene_panel)
	BTN_panelLoad.pressed.connect(_open_scene_file_picker.bind(false))
	BTN_panelSave.pressed.connect(_open_scene_file_picker.bind(true))
	BTN_panelRemove.pressed.connect(_remove_scene_panel)
	BTN_panelSave.disabled = false
	BTN_panelLoad.disabled = false
	BTN_panelAdd.disabled = true
	BTN_panelUpdate.disabled = true
	BTN_panelRemove.disabled = true
	BTN_loadModel.pressed.connect(func(): _open_picker(OS.get_name() == "Android"))
	
	BTN_sceneModels.get_popup().add_theme_constant_override("icon_max_width", 20)
	
	BTN_boneReset.pressed.connect(func():
		if UI_BoneMarkers.active == -1:
			CD_boneReset.popup_centered()
		else:
			POSE_Controller.reset_bone(UI_BoneMarkers.active)
	)
	
	BTN_sceneStuff.pressed.connect(func(): POPUP_scenePop.visible = not POPUP_scenePop.visible)
	BTN_extrasModel.pressed.connect(func(): POPUP_extrasPop.visible = not POPUP_extrasPop.visible)
	BTN_sceneLights.pressed.connect(func(): POPUP_lightsPop.visible = not POPUP_lightsPop.visible)
	
	## Models
	BTN_removeModel.pressed.connect(_remove_active_model)
	BTN_sceneModels.get_popup().id_pressed.connect(_on_model_menu_pressed)
	BTN_boneShow.pressed.connect(func():
		UI_BoneMarkers.markers_visible = not UI_BoneMarkers.markers_visible
	)
	UI_BoneMarkers.bone_selected.connect(_on_bone_selected)
	_refresh_model_ui()
	
	## Bone tools (phone)
	BTN_boneGlobal.pressed.connect(func():
		POSE_Controller.global_mode = not POSE_Controller.global_mode
		BTN_boneGlobal.text = "G" if POSE_Controller.global_mode else "L"
	)
	BTN_boneMode.pressed.connect(func():
		POSE_Controller.touch_mode = ((POSE_Controller.touch_mode + 1) % MODE_ICONS.size()) as PoseController.Mode
		_sync_bone_mode()
	)
	_axis_buttons.assign([BTN_boneAxisX, BTN_boneAxisY, BTN_boneAxisZ])
	BTN_boneUndo.pressed.connect(POSE_Controller.undo)
	BTN_boneRedo.pressed.connect(POSE_Controller.redo)
	POSE_Controller.history_changed.connect(_refresh_history_buttons)
	POSE_Controller.bone_changed.connect(func(_i): _refresh_transform_label())
	POSE_Controller.mode_changed.connect(func(_m): _refresh_transform_label())
	POSE_Controller.global_mode_changed.connect(_sync_global_button)  # keeps it in sync with the G key
	_sync_global_button(POSE_Controller.global_mode)
	BTN_boneMirror.toggle_mode = true
	BTN_boneMirror.toggled.connect(func(on: bool): POSE_Controller.mirror_mode = on)
	POSE_Controller.mirror_mode_changed.connect(func(on: bool): BTN_boneMirror.set_pressed_no_signal(on))  # keeps it in sync with the M key
	_sync_bone_mode()
	_refresh_history_buttons()
	_refresh_transform_label()
	
	## Tapping the bone name deselects (safeguard for when the camera is too close to tap empty space)
	TXT_BoneName.mouse_filter = Control.MOUSE_FILTER_STOP
	TXT_BoneName.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			UI_BoneMarkers.select(-1)
	)
	
	## Tabs
	TAB_Lights.tab_changed.connect(_sync_light_sliders)
	_sync_light_sliders(TAB_Lights.current_tab)  # show the real light values from the start

	## Double-click a light slider to reset it to the scene's authored value
	_on_double_click(SLIDER_lightIntensity, func(): _reset_light("intensity"))
	_on_double_click(SLIDER_lightX, func(): _reset_light("rot_x"))
	_on_double_click(SLIDER_lightY, func(): _reset_light("rot_y"))
	
	## Sliders
	BTN_lightOn.toggled.connect(func(value):
		if not SCENE_Manager._valid_light(TAB_Lights.current_tab):
			return
		
		SCENE_Manager.set_light_active(TAB_Lights.current_tab, value)
	)
	
	SLIDER_lightIntensity.value_changed.connect(func(value):
		if not SCENE_Manager._valid_light(TAB_Lights.current_tab):
			return
		
		SCENE_Manager.set_light_intensity(TAB_Lights.current_tab, value)
	)
	
	SLIDER_lightX.value_changed.connect(func(value):
		if not SCENE_Manager._valid_light(TAB_Lights.current_tab):
			return
		
		SCENE_Manager.set_light_rotation_x(TAB_Lights.current_tab, 90 * value)
	)
	
	SLIDER_lightY.value_changed.connect(func(value):
		if not SCENE_Manager._valid_light(TAB_Lights.current_tab):
			return
		
		SCENE_Manager.set_light_rotation_y(TAB_Lights.current_tab, 180 * value)
	)
	
	## Confirmation dialogs
	CD_boneReset.confirmed.connect(func():
		POSE_Controller.reset_all()
	)

func _sync_bone_mode() -> void:
	BTN_boneMode.icon = MODE_ICONS[POSE_Controller.touch_mode]

func _on_file_selected(path: String, tex_root: String = "") -> void:
	_free_file_dialogs()
	if _models.size() >= MAX_MODELS:
		print("Model limit reached (%d)" % MAX_MODELS)
		return
	
	var parser := XPSParser.new()
	var data := parser.parse(path)
	
	if data.is_empty():
		print( parser.last_error )
		return
	
	var root := tex_root if not tex_root.is_empty() else path.get_base_dir()
	_add_model(data, root, path)

## Builds a model from parsed data, puts it in the scene and makes it the active one.
func _add_model(data: Dictionary, tex_root: String, model_path := "") -> ModelEntry:
	var entry := _build_model(data, tex_root, model_path)
	add_child(entry.root)
	_place_model(entry)
	_models.append(entry)
	_rebuild_models_menu()
	_set_active_model(entry)
	_log_perf("added '%s'" % entry.name)
	return entry

func _build_model(data: Dictionary, tex_root: String, model_path := "") -> ModelEntry:
	var entry := ModelEntry.new()
	_model_counter += 1
	entry.model_path = model_path
	entry.texture_root = tex_root
	entry.name = _unique_model_name(_folder_name(tex_root))
	entry.root = Node3D.new()
	entry.root.name = "Model_%d" % _model_counter
	
	entry.skeleton = XPSParser.build_skeleton(data["bones"])
	entry.skeleton.name = "Armature"
	entry.root.add_child(entry.skeleton)
	
	# path -> texture, only needed while building (parts share textures). The materials keep the
	# textures alive, so nothing here outlives the model it was built for.
	var textures := {}
	
	for mesh in data["meshes"]:
		var mesh_inst := MeshInstance3D.new()
		mesh_inst.name = mesh["name"]
		mesh_inst.set_meta("part_name", mesh["name"])  # the node name can get sanitized / renamed; the UI shows this
		# What each of the part's textures is depends on its render group (the number at the start of the mesh
		# name). The 2nd slot is only a normal map in some groups; in others it's a lightmap, specular, etc.
		var group := RenderGroups.group_of(mesh["name"])
		var known := RenderGroups.is_known(group)
		var diffuse := _mesh_texture(mesh, RenderGroups.slot_index(group, RenderGroups.Slot.DIFFUSE) if known else 0, tex_root, textures)
		var normal: Texture2D = null
		if known:
			normal = _mesh_texture(mesh, RenderGroups.slot_index(group, RenderGroups.Slot.NORMAL), tex_root, textures)
		
		var arrays: Array = mesh["arrays"]
		if normal != null and not _ensure_tangents(arrays):
			normal = null  # can't light it correctly without tangents, so leave the normal map off
		
		var mesh_arr := ArrayMesh.new()
		mesh_arr.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh_inst.mesh = mesh_arr
		
		var material := StandardMaterial3D.new()
		material.normal_enabled = false
		material.cull_mode = BaseMaterial3D.CULL_BACK
		material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
		material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		material.roughness = .7
		if known:
			match RenderGroups.shading(group):
				RenderGroups.Shading.UNLIT:
					material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				RenderGroups.Shading.VERTEX:
					material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		
		if diffuse != null:
			material.albedo_texture = diffuse
			# XPS decides transparency by render group, not by whether the image happens to have an alpha channel.
			var cutout: bool = RenderGroups.uses_alpha(group) if (known and TRUST_GROUP_ALPHA) else diffuse.get_meta("has_alpha", false)
			if cutout:
				material.cull_mode = BaseMaterial3D.CULL_DISABLED
				material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				material.alpha_scissor_threshold = .3
				material.render_priority = 1
		
		if normal != null:
			material.normal_enabled = true
			material.normal_texture = normal
		
		mesh_inst.material_override = material
		
		entry.root.add_child( mesh_inst )
		
		mesh_inst.skeleton = NodePath("../Armature")
	
	return entry

## Texture number `idx` of a mesh's texture list (already cached / downscaled by the parser), or null.
func _mesh_texture(mesh: Dictionary, idx: int, tex_root: String, cache: Dictionary) -> Texture2D:
	var list: Array = mesh["textures"]
	if idx < 0 or idx >= list.size():
		return null
	var tex_path := _texture_path(tex_root, list[idx]["file"])
	var tex := XPSParser.load_texture(tex_path, cache)
	if tex == null:
		print("texture not found: ", tex_path)
	return tex

## Normal maps need tangents, and newer XPS files don't store them. SurfaceTool (mikktspace) makes them from
## positions, normals, UVs and indices; the vertex order stays the same, so they drop into the same arrays.
## Returns false if they couldn't be made.
func _ensure_tangents(arrays: Array) -> bool:
	var have = arrays[Mesh.ARRAY_TANGENT]
	if have != null and not (have as PackedFloat32Array).is_empty():
		return true
	var verts = arrays[Mesh.ARRAY_VERTEX]
	if verts == null or arrays[Mesh.ARRAY_NORMAL] == null or arrays[Mesh.ARRAY_TEX_UV] == null:
		return false
	var started := Time.get_ticks_msec()
	var basic := []
	basic.resize(Mesh.ARRAY_MAX)
	basic[Mesh.ARRAY_VERTEX] = verts
	basic[Mesh.ARRAY_NORMAL] = arrays[Mesh.ARRAY_NORMAL]
	basic[Mesh.ARRAY_TEX_UV] = arrays[Mesh.ARRAY_TEX_UV]
	basic[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new()
	st.create_from_arrays(basic)
	st.generate_tangents()
	var made = st.commit_to_arrays()[Mesh.ARRAY_TANGENT]
	if made == null or (made as PackedFloat32Array).size() != (verts as PackedVector3Array).size() * 4:
		return false
	arrays[Mesh.ARRAY_TANGENT] = made
	if LOG_PERF:
		print("[tangents] generated for %d vertices in %d ms" % [(verts as PackedVector3Array).size(), Time.get_ticks_msec() - started])
	return true

## New models go beside the ones already there instead of spawning on top of them.
func _place_model(entry: ModelEntry) -> void:
	var box := _model_bounds(entry.root)
	if not _models.is_empty():
		var right := -INF
		for e in _models:
			right = maxf(right, _model_bounds(e.root).end.x)
		entry.root.position.x = right + maxf(box.size.x * 0.25, 0.1) - box.position.x
	entry.spawn_transform = entry.root.transform

## World-space bounds of a model's meshes (rest pose).
func _model_bounds(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for c in root.get_children():
		if c is MeshInstance3D and c.mesh:
			var b: AABB = c.global_transform * c.get_aabb()
			box = b if first else box.merge(b)
			first = false
	return box

## Makes `entry` the model that's shown for posing: its bones get markers, the others' don't. The selection
## is always cleared. `select_root` selects the model's scene node too, so it can be moved / rotated / scaled.
func _set_active_model(entry: ModelEntry, select_root := false) -> void:
	var cam: Camera3D = $CamRig/Camera3D
	UI_BoneMarkers.select(-1)
	_active = entry
	UI_BoneMarkers.setup(entry.skeleton, cam)
	POSE_Controller.setup(entry.skeleton, cam, UI_BoneMarkers, entry.root, entry.spawn_transform, entry.undo, entry.redo)
	_rebuild_parts_popup()
	_refresh_model_ui()
	_refresh_transform_label()
	if select_root:
		UI_BoneMarkers.select(BoneMarkers.ROOT)

## Removes the active model. Everything that points at it is switched away BEFORE it's freed.
func _remove_active_model() -> void:
	if _active == null:
		return
	var entry := _active
	UI_BoneMarkers.select(-1)
	_models.erase(entry)
	_active = null
	if _models.is_empty():
		POSE_Controller.clear()
		UI_BoneMarkers.clear()
		_rebuild_parts_popup()
		_rebuild_models_menu()
	else:
		_rebuild_models_menu()
		_set_active_model(_models.back())
	entry.root.queue_free()  # its meshes, materials and textures go with it (nothing else holds them)
	_prune_panel_models()
	_log_perf("removed '%s'" % entry.name)

## A panel owns immutable copies of scene settings and per-model transforms/poses.
func _capture_scene_panel() -> Dictionary:
	var models: Array[Dictionary] = []
	for entry in _models:
		var bone_states: Array[Dictionary] = []
		var part_states: Array[Dictionary] = []
		for i in entry.skeleton.get_bone_count():
			bone_states.append({
				"position": entry.skeleton.get_bone_pose_position(i),
				"rotation": entry.skeleton.get_bone_pose_rotation(i),
				"scale": entry.skeleton.get_bone_pose_scale(i),
			})
		for child in entry.root.get_children():
			if child is MeshInstance3D:
				part_states.append({"node": child, "visible": child.visible})
		models.append({"entry": entry, "transform": entry.root.transform, "bones": bone_states, "parts": part_states})
	var light_positions: Array[Vector3] = []
	for light in SCENE_Manager.lights:
		light_positions.append(light.global_position if is_instance_valid(light) else Vector3.ZERO)
	return {"scene": SCENE_Manager.capture(), "light_positions": light_positions, "models": models, "active": _active}

func _add_scene_panel() -> void:
	_panel_counter += 1
	var panel := _capture_scene_panel()
	var entry := _create_panel_entry(panel, "Panel %d" % _panel_counter)
	panel["node"] = entry
	_panels.append(panel)
	_select_scene_panel(panel)
	_refresh_panel_thumbnail(panel)

func _create_panel_entry(panel: Dictionary, panel_name: String) -> Container:
	var entry := REF_panelEntry.duplicate() as Container
	entry.visible = true
	PANEL_list.add_child(entry)
	(entry.get_node("panelName") as Label).text = panel_name
	entry.mouse_filter = Control.MOUSE_FILTER_PASS
	entry.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if event.double_click:
				_apply_scene_panel(panel)
			else:
				_select_scene_panel(panel)
		elif event is InputEventScreenTouch and event.pressed:
			_select_scene_panel(panel)
	)
	var thumb := entry.get_node("panelThumb") as TextureButton
	thumb.toggle_mode = true
	thumb.pressed.connect(func(): _on_panel_thumb_pressed(panel))
	thumb.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and event.double_click:
			_apply_scene_panel(panel)
	)
	return entry

func _on_panel_thumb_pressed(panel: Dictionary) -> void:
	var now := Time.get_ticks_msec()
	if _last_panel_tap == panel and now - _last_panel_tap_ms <= 400:
		_apply_scene_panel(panel)
		_last_panel_tap = {}
		_last_panel_tap_ms = 0
	else:
		_select_scene_panel(panel)
		_last_panel_tap = panel
		_last_panel_tap_ms = now

func _refresh_panel_thumbnail(panel: Dictionary) -> void:
	# Hide the whole CanvasLayer so the preview contains only the rendered scene.
	var ui := $UI
	var was_visible : bool = ui.visible
	ui.visible = false
	await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	ui.visible = was_visible
	if image != null and not image.is_empty():
		var thumb := panel.get("node") as Container
		if is_instance_valid(thumb):
			(thumb.get_node("panelThumb") as TextureButton).texture_normal = ImageTexture.create_from_image(image)

func _select_scene_panel(panel: Dictionary) -> void:
	if _selected_panel != panel:
		_set_panel_highlight(_selected_panel, false)
	_selected_panel = panel
	for p in _panels:
		var node := p.get("node") as Container
		if is_instance_valid(node):
			(node.get_node("panelThumb") as TextureButton).set_pressed_no_signal(p == panel)
	_set_panel_highlight(panel, true)
	BTN_panelLoad.disabled = false
	BTN_panelAdd.disabled = false
	BTN_panelUpdate.disabled = false
	BTN_panelRemove.disabled = false

func _set_panel_highlight(panel: Dictionary, selected: bool) -> void:
	var node := panel.get("node") as Container
	if not is_instance_valid(node):
		return
	if not selected:
		node.remove_theme_stylebox_override("panel")
		return
	var style: StyleBox = node.get_theme_stylebox("panel").duplicate()
	if style is StyleBoxFlat:
		var flat_style := style as StyleBoxFlat
		flat_style.border_color = Color(1.0, 0.72, 0.2, 1.0)
		flat_style.set_border_width_all(4)
	else:
		var fallback_style := StyleBoxFlat.new()
		fallback_style.bg_color = Color(0.12, 0.12, 0.12, 1.0)
		fallback_style.border_color = Color(1.0, 0.72, 0.2, 1.0)
		fallback_style.set_border_width_all(4)
		style = fallback_style
	node.add_theme_stylebox_override("panel", style)

func _update_scene_panel() -> void:
	if _selected_panel.is_empty():
		return
	_prune_panel_models()
	var replacement := _capture_scene_panel()
	replacement["node"] = _selected_panel.get("node")
	var index := _panels.find(_selected_panel)
	if index < 0:
		return
	_panels[index] = replacement
	_selected_panel = replacement
	_refresh_panel_thumbnail(replacement)

func _apply_scene_panel(panel: Dictionary) -> void:
	if panel.is_empty():
		return
	_prune_panel_models()
	_apply_scene_snapshot(panel)

func _remove_scene_panel() -> void:
	if _selected_panel.is_empty():
		return
	var removed := _selected_panel
	_panels.erase(removed)
	var node := removed.get("node") as Container
	if is_instance_valid(node):
		node.queue_free()
	_selected_panel = {}
	if not _panels.is_empty():
		_select_scene_panel(_panels.back())
	else:
		BTN_panelUpdate.disabled = true
		BTN_panelRemove.disabled = true

## Remove stale model references from every saved panel after a model is deleted.
func _prune_panel_models() -> void:
	for panel in _panels:
		var kept: Array[Dictionary] = []
		for saved in panel["models"]:
			var entry: ModelEntry = saved["entry"]
			if _models.has(entry) and is_instance_valid(entry.root) and is_instance_valid(entry.skeleton):
				kept.append(saved)
		panel["models"] = kept
		if not _models.has(panel.get("active")):
			panel["active"] = null

func _open_scene_file_picker(save_file: bool) -> void:
	var title := "Save XNAndroid scene" if save_file else "Load XNAndroid scene"
	var default_name := "Scene.xscene" if save_file else ""
	var filters := PackedStringArray(["*.xscene ; XNAndroid Scene ; application/json"])
	if OS.get_name() == "Android":
		DisplayServer.file_dialog_show(
			title, "", default_name, false,
			DisplayServer.FILE_DIALOG_MODE_SAVE_FILE if save_file else DisplayServer.FILE_DIALOG_MODE_OPEN_FILE,
			filters,
			func(ok: bool, paths: PackedStringArray, _filter: int):
				if ok and not paths.is_empty():
					_on_scene_file_selected(paths[0], save_file)
		)
		return

	var fd := FileDialog.new()
	fd.file_mode = FileDialog.FILE_MODE_SAVE_FILE if save_file else FileDialog.FILE_MODE_OPEN_FILE
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.use_native_dialog = true
	fd.filters = filters
	fd.current_file = default_name
	fd.title = title
	add_child(fd)
	fd.file_selected.connect(func(path: String): _on_scene_file_selected(path, save_file))
	fd.canceled.connect(func(): fd.queue_free())
	fd.popup_centered()

func _on_scene_file_selected(path: String, save_file: bool) -> void:
	_free_file_dialogs()
	if save_file:
		_save_scene_file(path)
	else:
		_load_scene_file(path)

func _save_scene_file(path: String) -> void:
	_prune_panel_models()
	var model_assets: Array[Dictionary] = []
	for entry in _models:
		if entry.model_path.is_empty():
			push_error("Cannot save scene: model '%s' has no source path." % entry.name)
			return
		model_assets.append({"path": entry.model_path, "texture_root": entry.texture_root, "name": entry.name})

	var saved_panels: Array[Dictionary] = []
	for panel in _panels:
		var panel_node := panel.get("node") as Container
		if not is_instance_valid(panel_node):
			continue
		var thumb := panel_node.get_node("panelThumb") as TextureButton
		var thumbnail := ""
		if thumb.texture_normal != null:
			var image := thumb.texture_normal.get_image()
			if image != null and not image.is_empty():
				thumbnail = Marshalls.raw_to_base64(image.save_png_to_buffer())
		saved_panels.append({
			"name": (panel_node.get_node("panelName") as Label).text,
			"state": _serialize_panel_snapshot(panel),
			"thumbnail_png": thumbnail,
		})

	var file_data := {
		"format": "XNAndroid.Scene",
		"version": 1,
		"models": model_assets,
		"scene": SCENE_Manager.capture().to_dict(),
		"state": _serialize_panel_snapshot(_capture_scene_panel()),
		"panels": saved_panels,
		"panel_counter": _panel_counter,
	}
	var output_path := path
	if not output_path.begins_with("content://") and output_path.get_extension().to_lower() != "xscene":
		output_path += ".xscene"
	var file := FileAccess.open(output_path, FileAccess.WRITE)
	if file == null:
		push_error("Couldn't save scene file '%s' (error %d)." % [output_path, FileAccess.get_open_error()])
		return
	file.store_string(JSON.stringify(file_data, "\t"))
	file.close()
	print("Saved scene: ", output_path)

func _serialize_panel_snapshot(snapshot: Dictionary) -> Dictionary:
	var saved_models: Array[Dictionary] = []
	for model_state in snapshot.get("models", []):
		var entry: ModelEntry = model_state["entry"]
		var model_index := _models.find(entry)
		if model_index < 0:
			continue
		var saved_bones: Array[Dictionary] = []
		for bone in model_state["bones"]:
			saved_bones.append({
				"position": _vec3_to_data(bone["position"]),
				"rotation": _quat_to_data(bone["rotation"]),
				"scale": _vec3_to_data(bone["scale"]),
			})
		var saved_parts: Array[bool] = []
		for part in model_state.get("parts", []):
			saved_parts.append(bool(part.get("visible", true)))
		saved_models.append({
			"model": model_index,
			"transform": _transform_to_data(model_state["transform"]),
			"bones": saved_bones,
			"parts": saved_parts,
		})
	var positions: Array = []
	for light_position in snapshot.get("light_positions", []):
		positions.append(_vec3_to_data(light_position))
	var active: ModelEntry = snapshot.get("active")
	return {
		"scene": (snapshot["scene"] as SceneStates).to_dict(),
		"light_positions": positions,
		"models": saved_models,
		"active_model": _models.find(active) if active != null else -1,
	}

func _deserialize_panel_snapshot(data: Dictionary, entries: Array[ModelEntry]) -> Dictionary:
	var scene_data: Variant = data.get("scene", {})
	var scene := SceneStates.from_dict(scene_data if scene_data is Dictionary else {})
	var light_positions: Array[Vector3] = []
	var raw_positions: Variant = data.get("light_positions", [])
	if raw_positions is Array:
		for value in raw_positions:
			light_positions.append(_vec3_from_data(value))
	var model_states: Array[Dictionary] = []
	var raw_models: Variant = data.get("models", [])
	if raw_models is Array:
		for raw_state in raw_models:
			if not raw_state is Dictionary:
				continue
			var index := int(raw_state.get("model", -1))
			if index < 0 or index >= entries.size():
				continue
			var entry := entries[index]
			var bones: Array[Dictionary] = []
			var raw_bones: Variant = raw_state.get("bones", [])
			if raw_bones is Array:
				for raw_bone in raw_bones:
					if raw_bone is Dictionary:
						bones.append({
							"position": _vec3_from_data(raw_bone.get("position", [])),
							"rotation": _quat_from_data(raw_bone.get("rotation", [])),
							"scale": _vec3_from_data(raw_bone.get("scale", [1, 1, 1]), Vector3.ONE),
						})
			var parts: Array[Dictionary] = []
			var mesh_index := 0
			var raw_parts: Variant = raw_state.get("parts", [])
			for child in entry.root.get_children():
				if child is MeshInstance3D:
					var is_visible := true
					if raw_parts is Array and mesh_index < raw_parts.size():
						is_visible = bool(raw_parts[mesh_index])
					parts.append({"node": child, "visible": is_visible})
					mesh_index += 1
			model_states.append({
				"entry": entry,
				"transform": _transform_from_data(raw_state.get("transform", {})),
				"bones": bones,
				"parts": parts,
			})
	var active_index := int(data.get("active_model", -1))
	return {
		"scene": scene,
		"light_positions": light_positions,
		"models": model_states,
		"active": entries[active_index] if active_index >= 0 and active_index < entries.size() else null,
	}

func _vec3_to_data(value: Vector3) -> Array:
	return [value.x, value.y, value.z]

func _vec3_from_data(value: Variant, fallback := Vector3.ZERO) -> Vector3:
	if value is Array and value.size() == 3:
		return Vector3(float(value[0]), float(value[1]), float(value[2]))
	return fallback

func _quat_to_data(value: Quaternion) -> Array:
	return [value.x, value.y, value.z, value.w]

func _quat_from_data(value: Variant) -> Quaternion:
	if value is Array and value.size() == 4:
		return Quaternion(float(value[0]), float(value[1]), float(value[2]), float(value[3])).normalized()
	return Quaternion.IDENTITY

func _transform_to_data(value: Transform3D) -> Dictionary:
	return {
		"position": _vec3_to_data(value.origin),
		"rotation": _quat_to_data(value.basis.get_rotation_quaternion()),
		"scale": _vec3_to_data(value.basis.get_scale()),
	}

func _transform_from_data(value: Variant) -> Transform3D:
	if not value is Dictionary:
		return Transform3D.IDENTITY
	var origin := _vec3_from_data(value.get("position", []))
	var rotation := _quat_from_data(value.get("rotation", []))
	var scale := _vec3_from_data(value.get("scale", [1, 1, 1]), Vector3.ONE)
	return Transform3D(Basis(rotation).scaled(scale), origin)

func _load_scene_file(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Couldn't read scene file '%s' (error %d)." % [path, FileAccess.get_open_error()])
		return
	var json := JSON.new()
	var parse_error := json.parse(file.get_as_text())
	file.close()
	if parse_error != OK or not (json.data is Dictionary):
		push_error("The selected file is not valid JSON scene data.")
		return
	var file_data: Dictionary = json.data
	if not _validate_scene_file(file_data):
		push_error("The selected file is not a supported XNAndroid scene.")
		return

	# Parse every model before clearing the live scene, so a broken model path doesn't leave a partial load.
	var parsed_models: Array[Dictionary] = []
	var parser := XPSParser.new()
	for asset in file_data["models"]:
		var model_data := parser.parse(asset["path"])
		if model_data.is_empty():
			push_error("Couldn't load model '%s': %s" % [asset["path"], parser.last_error])
			return
		parsed_models.append(model_data)

	_clear_scene_for_file_load()
	var loaded_entries: Array[ModelEntry] = []
	for i in parsed_models.size():
		var asset: Dictionary = file_data["models"][i]
		var tex_root: String = asset.get("texture_root", "")
		if tex_root.is_empty():
			tex_root = asset["path"].get_base_dir()
		var entry := _add_model(parsed_models[i], tex_root, asset["path"])
		var saved_name := str(asset.get("name", ""))
		if not saved_name.is_empty():
			entry.name = saved_name
		loaded_entries.append(entry)
	_rebuild_models_menu()

	var base_state := _deserialize_panel_snapshot(file_data["state"], loaded_entries)
	_apply_scene_snapshot(base_state)
	var raw_panels: Array = file_data["panels"]
	for raw_panel in raw_panels:
		var panel_state := _deserialize_panel_snapshot(raw_panel["state"], loaded_entries)
		var panel_name := str(raw_panel.get("name", "Panel %d" % (_panels.size() + 1)))
		var panel_node := _create_panel_entry(panel_state, panel_name)
		panel_state["node"] = panel_node
		_panels.append(panel_state)
		var thumbnail_data := str(raw_panel.get("thumbnail_png", ""))
		if not thumbnail_data.is_empty():
			var png := Marshalls.base64_to_raw(thumbnail_data)
			var image := Image.new()
			if image.load_png_from_buffer(png) == OK:
				(panel_node.get_node("panelThumb") as TextureButton).texture_normal = ImageTexture.create_from_image(image)
	_panel_counter = maxi(int(file_data.get("panel_counter", _panels.size())), _panels.size())
	if not _panels.is_empty():
		_select_scene_panel(_panels.back())
	print("Loaded scene: ", path)

func _validate_scene_file(data: Dictionary) -> bool:
	if data.get("format") != "XNAndroid.Scene" or int(data.get("version", -1)) != 1:
		return false
	var assets: Variant = data.get("models")
	var base_state: Variant = data.get("state")
	var panels: Variant = data.get("panels")
	if not (assets is Array) or assets.size() > MAX_MODELS or not (base_state is Dictionary) or not (panels is Array):
		return false
	if not (base_state.get("models", []) is Array):
		return false
	for asset in assets:
		if not (asset is Dictionary) or not (asset.get("path", "") is String) or str(asset.get("path", "")).is_empty():
			return false
	for panel in panels:
		if not (panel is Dictionary) or not (panel.get("state", null) is Dictionary) or not (panel["state"].get("models", []) is Array):
			return false
	return true

func _clear_scene_for_file_load() -> void:
	for entry in _models:
		if is_instance_valid(entry.root):
			entry.root.queue_free()
	_models.clear()
	_model_counter = 0
	_active = null
	POSE_Controller.clear()
	UI_BoneMarkers.clear()
	for panel in _panels:
		var panel_node := panel.get("node") as Container
		if is_instance_valid(panel_node):
			panel_node.queue_free()
	_panels.clear()
	_selected_panel = {}
	_panel_counter = 0
	_rebuild_models_menu()
	_rebuild_parts_popup()
	_refresh_model_ui()

func _apply_scene_snapshot(snapshot: Dictionary) -> void:
	var scene: SceneStates = snapshot["scene"]
	SCENE_Manager.apply(scene)
	for i in mini(snapshot["light_positions"].size(), SCENE_Manager.lights.size()):
		if is_instance_valid(SCENE_Manager.lights[i]):
			SCENE_Manager.lights[i].global_position = snapshot["light_positions"][i]
	for saved in snapshot["models"]:
		var entry: ModelEntry = saved["entry"]
		if not _models.has(entry) or not is_instance_valid(entry.root) or not is_instance_valid(entry.skeleton):
			continue
		entry.root.transform = saved["transform"]
		for part in saved["parts"]:
			var mesh_instance: MeshInstance3D = part["node"]
			if is_instance_valid(mesh_instance) and mesh_instance.get_parent() == entry.root:
				mesh_instance.visible = part["visible"]
		for i in mini(saved["bones"].size(), entry.skeleton.get_bone_count()):
			entry.skeleton.set_bone_pose_position(i, saved["bones"][i]["position"])
			entry.skeleton.set_bone_pose_rotation(i, saved["bones"][i]["rotation"])
			entry.skeleton.set_bone_pose_scale(i, saved["bones"][i]["scale"])
	if _models.has(snapshot.get("active")):
		_set_active_model(snapshot["active"])
	_rebuild_parts_popup()
	UI_BoneMarkers.mark_dirty()

func _on_model_menu_pressed(id: int) -> void:
	if id >= 0 and id < _models.size():
		_set_active_model(_models[id], true)

func _rebuild_models_menu() -> void:
	var popup := BTN_sceneModels.get_popup()
	popup.clear()
	for i in _models.size():
		popup.add_icon_item(MODEL_ICON, _models[i].name, i)  # id = index in _models
	_refresh_model_ui()

## The extras popup lists the ACTIVE model's parts; rebuilt whenever the active model changes.
func _rebuild_parts_popup() -> void:
	for c in POPUP_extrasParts.get_children():
		POPUP_extrasParts.remove_child(c)
		c.queue_free()
	if _active == null:
		return
	for child in _active.root.get_children():
		if not child is MeshInstance3D:
			continue
		var mesh_inst: MeshInstance3D = child
		var checkPart = CheckButton.new()
		checkPart.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		checkPart.add_theme_font_size_override("font_size", 17)
		checkPart.mouse_filter = Control.MOUSE_FILTER_PASS
		checkPart.text = str(mesh_inst.get_meta("part_name", mesh_inst.name))
		checkPart.button_pressed = mesh_inst.visible
		checkPart.pressed.connect(func(): mesh_inst.visible = checkPart.button_pressed)
		POPUP_extrasParts.add_child(checkPart)

## "L" = local axes, "G" = global (scene) axes.
func _sync_global_button(is_global: bool) -> void:
	BTN_boneGlobal.text = "G" if is_global else "L"

func _refresh_model_ui() -> void:
	var has := _active != null
	BTN_loadModel.disabled = _models.size() >= MAX_MODELS
	BTN_removeModel.disabled = not has
	BTN_sceneModels.disabled = not has
	BTN_sceneModels.text = _short(_active.name) if has else "No models loaded"
	BTN_sceneLights.disabled = not has
	# BTN_sceneStuff.disabled = not has
	BTN_extrasModel.disabled = not has
	BTN_boneMode.disabled = not has
	for btn in _axis_buttons:
		btn.disabled = not has
	BTN_boneGlobal.disabled = not has
	BTN_boneMirror.disabled = not has
	BTN_boneShow.disabled = not has
	BTN_boneReset.disabled = not has
	if not has:
		POPUP_extrasPop.visible = false
		POPUP_lightsPop.visible = false
	_refresh_history_buttons()

func _on_bone_selected(bone: int) -> void:
	TXT_BoneName.text = _selection_name(bone)
	_refresh_transform_label()
	if bone >= 0 and _active:
		print("selected bone %s (index: %d)" % [ _active.skeleton.get_bone_name(bone), bone ])

func _selection_name(bone: int) -> String:
	if bone == BoneMarkers.ROOT:
		return "%s (model)" % _active.name if _active else "None"
	if bone < 0 or _active == null or bone >= _active.skeleton.get_bone_count():
		return "None"
	return _active.skeleton.get_bone_name(bone)

## The menu button has little room: long folder names are cut there (the popup shows them whole).
static func _short(n: String, max_chars := 14) -> String:
	return n if n.length() <= max_chars else n.substr(0, max_chars - 1) + "…"

func _unique_model_name(base: String) -> String:
	var n := base
	var k := 2
	while _models.any(func(e: ModelEntry): return e.name == n):
		n = "%s (%d)" % [base, k]
		k += 1
	return n

## The folder a model was loaded from: the last part of a path, or of an Android folder (tree) URI.
static func _folder_name(root: String) -> String:
	var s := root
	if s.begins_with("content://"):
		if s.contains("/tree/"):
			s = s.get_slice("/tree/", 1)
		s = s.get_slice("/document/", 0).uri_decode()  # e.g. "primary:Download/1DM/Others/Haze"
	var parts := s.replace("\\", "/").replace(":", "/").split("/", false)
	return parts[parts.size() - 1] if parts.size() > 0 else "Model"

## For checking performance and leaks: logs the counts that should return to where they were after a remove.
## Waits two frames so queue_free()'d nodes are really gone. The render numbers are 0 when headless.
func _log_perf(tag: String) -> void:
	if not LOG_PERF:
		return
	await get_tree().process_frame
	await get_tree().process_frame
	var mb := 1.0 / (1024.0 * 1024.0)
	print("[perf] %s | models=%d fps=%d objects=%d nodes=%d orphans=%d resources=%d | mem static=%.1fMB tex=%.1fMB buffers=%.1fMB video=%.1fMB | draws=%d prims=%d" % [
		tag, _models.size(), Performance.get_monitor(Performance.TIME_FPS),
		Performance.get_monitor(Performance.OBJECT_COUNT),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		Performance.get_monitor(Performance.MEMORY_STATIC) * mb,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) * mb,
		Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) * mb,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) * mb,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])

## Opens the system picker. On Android it picks a FOLDER, because Android only lets the app read
## the files you grant it: the folder grant covers the model AND its textures.
func _open_picker(pick_folder: bool, known_folder: String = "") -> void:
	# Android second step: open the system picker already inside the folder that was just granted.
	if not pick_folder and known_folder.begins_with("content://"):
		_open_android_file_picker(known_folder)
		return
	
	var fd := FileDialog.new()
	fd.file_mode = FileDialog.FILE_MODE_OPEN_DIR if pick_folder else FileDialog.FILE_MODE_OPEN_FILE
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.set_customization_flag_enabled(FileDialog.CUSTOMIZATION_CREATE_FOLDER, false)
	fd.set_customization_flag_enabled(FileDialog.CUSTOMIZATION_DELETE, false)
	fd.set_customization_flag_enabled(FileDialog.CUSTOMIZATION_FAVORITES, false)
	fd.set_customization_flag_enabled(FileDialog.CUSTOMIZATION_RECENT, false)
	fd.set_flag(Window.FLAG_BORDERLESS, true)
	fd.set_flag(Window.FLAG_RESIZE_DISABLED, true)
	fd.use_native_dialog = true
	fd.size = Vector2i( 336, 559 )
	fd.position = Vector2i( -7, 0 )
	fd.filters = PackedStringArray(["*.xps ; XNALara XPS", "*.mesh ; XNALara mesh"])
	fd.title = "Select the model's folder" if pick_folder else "Select XPS file"
	fd.content_scale_stretch = fd.CONTENT_SCALE_STRETCH_FRACTIONAL
	fd.content_scale_factor = .7
	
	add_child(fd)
	
	if pick_folder:
		fd.dir_selected.connect(_on_folder_selected)
	else:
		fd.file_selected.connect(func(path: String): _on_file_selected(path, known_folder))
	fd.canceled.connect(func(): fd.queue_free())
	fd.popup_centered()

## Android: opens the system file picker at `tree_uri` (the folder picked a moment ago).
## Goes through DisplayServer directly because FileDialog would mangle a content:// start path.
func _open_android_file_picker(tree_uri: String) -> void:
	DisplayServer.file_dialog_show(
		"Select the model file",
		_tree_to_document_uri(tree_uri),
		"", false,
		DisplayServer.FILE_DIALOG_MODE_OPEN_FILE,
		PackedStringArray(["*.xps", "*.mesh"]),
		func(ok: bool, paths: PackedStringArray, _filter: int):
			if ok and not paths.is_empty():
				_on_file_selected(paths[0], tree_uri)
	)

## The picker's start location must be a document URI, but a folder grant gives a tree URI
## (".../tree/<id>" or ".../tree/<id>/document/<id>"). Same authority, different path.
func _tree_to_document_uri(tree_uri: String) -> String:
	var i := tree_uri.find("/tree/")
	if i == -1:
		return tree_uri
	var rest := tree_uri.substr(i + 6)
	var j := rest.find("/document/")
	var doc_id := rest.substr(j + 10) if j != -1 else rest
	return tree_uri.substr(0, i) + "/document/" + doc_id

## Android: `dir` is a folder (tree) URI. Find the model inside it; if the folder can't be
## listed, ask for the model file itself and still read the textures from this folder.
func _on_folder_selected(dir: String) -> void:
	_free_file_dialogs()
	var model_name := ""
	var files := _list_tree_files(dir) if dir.begins_with("content://") else DirAccess.get_files_at(dir)
	print("Folder listing found %d file(s) in: %s" % [files.size(), dir])
	for f in files:
		if f.get_extension().to_lower() in ["xps", "mesh"]:
			model_name = f
			break
	if model_name.is_empty():
		print("Couldn't list the folder (or no .xps/.mesh in it); asking for the model file: ", dir)
		_open_picker.call_deferred(false, dir)
		return
	_on_file_selected(dir + "#" + model_name, dir)

## Lists the file names inside an Android folder (tree) URI. Godot can READ files through
## "treeUri#file" but has no directory listing for content:// URIs (DirAccess returns nothing),
## so this asks Android's DocumentsContract directly. Returns an empty list if anything fails,
## which makes the caller fall back to the second picker.
func _list_tree_files(tree_uri: String) -> PackedStringArray:
	var names := PackedStringArray()
	if not Engine.has_singleton("AndroidRuntime"):
		return names
	var runtime = Engine.get_singleton("AndroidRuntime")
	var contract = JavaClassWrapper.wrap("android.provider.DocumentsContract")
	var uri_class = JavaClassWrapper.wrap("android.net.Uri")
	if contract == null or uri_class == null:
		return names
	var tree = uri_class.parse(tree_uri)
	var children = contract.buildChildDocumentsUriUsingTree(tree, contract.getTreeDocumentId(tree))
	var cursor = runtime.getActivity().getContentResolver().query(children, PackedStringArray(["_display_name"]), "", PackedStringArray(), "_display_name", null)  # 6-arg overload: selection, selectionArgs, sortOrder, CancellationSignal. Folders ignore selection; the bridge rejects null for String params.
	if cursor == null:
		return names
	while cursor.moveToNext():
		names.append(cursor.getString(0))
	cursor.close()
	return names

## Where a texture named in the model lives: "treeUri#file" on Android, "folder/file" elsewhere.
func _texture_path(tex_root: String, file: String) -> String:
	if tex_root.begins_with("content://"):
		return tex_root + "#" + file
	return tex_root.path_join(file)

func _free_file_dialogs() -> void:
	for child in get_children():
		if child is FileDialog:
			child.queue_free()

func _sync_light_sliders(index: int) -> void:
	var l := SCENE_Manager.get_light(index)
	if l == null:
		return
	
	BTN_lightOn.set_pressed_no_signal(l.on)
	SLIDER_lightIntensity.set_value_no_signal(l.intensity)
	SLIDER_lightX.set_value_no_signal(l.rot_x / 90.0)  # sliders run -1..1, lights store degrees
	SLIDER_lightY.set_value_no_signal(l.rot_y / 180.0)

func _reset_light(property: String) -> void:
	SCENE_Manager.reset_light_property(TAB_Lights.current_tab, property)
	_sync_light_sliders(TAB_Lights.current_tab)

func _on_double_click(slider: Range, action: Callable) -> void:
	slider.tooltip_text = "Double-click to reset"
	slider.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and event.double_click:
			slider.accept_event()  # stop the slider from also jumping to the click position
			action.call()
	)
