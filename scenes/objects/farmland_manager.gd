class_name FarmlandManager
extends Node

const TILLABLE_DATA_LAYER := "tillable"
const TILLED_SOURCE_ID := 2
const TILLED_ATLAS_COORDS := Vector2i(3, 3)

@export var ground_layer: TileMapLayer
@export var tilled_layer: TileMapLayer
@export var crop_container: Node2D

var tilled_cells: Dictionary[Vector2i, bool] = {}
var occupied_cells: Dictionary[Vector2i, Node] = {}


## 判断目标格是否满足播种的农田条件；依赖缺失、未翻耕或已有作物时返回 false。
func can_plant(cell: Vector2i) -> bool:
	return (
		_layers_are_ready()
		and crop_container != null
		and tilled_cells.has(cell)
		and not occupied_cells.has(cell)
	)


## 在目标耕地格实例化并精确对齐作物；创建或占位失败时清理实例并返回 null。
func plant_crop(cell: Vector2i, crop_scene: PackedScene) -> Node2D:
	if crop_scene == null or not can_plant(cell):
		return null

	var crop := crop_scene.instantiate() as Node2D
	if crop == null:
		return null

	var target_global_position := ground_layer.to_global(ground_layer.map_to_local(cell))
	crop.position = crop_container.to_local(target_global_position)
	crop_container.add_child(crop)
	if not occupy_cell(cell, crop):
		crop.free()
		return null
	return crop


## 回滚一次未完成的播种，移除对应占位并立即释放刚创建的作物。
func rollback_planted_crop(cell: Vector2i, crop: Node2D) -> void:
	if crop == null:
		return
	vacate_cell(cell, crop)
	crop.free()


## 登记作物占用的格子；同一格已有另一作物时拒绝覆盖，防止翻地破坏既有作物。
func occupy_cell(cell: Vector2i, crop: Node) -> bool:
	if crop == null or (occupied_cells.has(cell) and occupied_cells[cell] != crop):
		return false
	occupied_cells[cell] = crop
	return true


## 仅移除登记它的作物，避免旧作物退出场景时误删新作物的占用记录。
func vacate_cell(cell: Vector2i, crop: Node) -> void:
	if occupied_cells.get(cell) == crop:
		occupied_cells.erase(cell)


# 翻耕目标格；已翻耕格会切换回草地，非法或被作物占用时安全失败。
func till(cell: Vector2i) -> bool:
	if not _layers_are_ready() or occupied_cells.has(cell):
		return false
	if tilled_cells.has(cell):
		return untill(cell)
	if not _is_tillable(cell) or not _tilled_tile_is_available():
		return false

	tilled_layer.set_cell(cell, TILLED_SOURCE_ID, TILLED_ATLAS_COORDS)
	if tilled_layer.get_cell_source_id(cell) != TILLED_SOURCE_ID:
		return false
	tilled_cells[cell] = true
	return true


# 清除目标格的耕地覆盖层，使底层草地重新显示。
func untill(cell: Vector2i) -> bool:
	if not _layers_are_ready() or occupied_cells.has(cell) or not tilled_cells.has(cell):
		return false

	tilled_layer.erase_cell(cell)
	tilled_cells.erase(cell)
	return true


# 检查运行所需的草地层、耕地层与 TileSet 是否均已就绪。
func _layers_are_ready() -> bool:
	return (
		ground_layer != null
		and tilled_layer != null
		and ground_layer.tile_set != null
		and tilled_layer.tile_set != null
	)


# 读取草地图块的 tillable 自定义数据，缺少格子或数据层时返回 false。
func _is_tillable(cell: Vector2i) -> bool:
	var tile_set := ground_layer.tile_set
	if tile_set.get_custom_data_layer_by_name(TILLABLE_DATA_LAYER) < 0:
		return false
	var tile_data := ground_layer.get_cell_tile_data(cell)
	return tile_data != null and tile_data.get_custom_data(TILLABLE_DATA_LAYER) == true


# 验证耕地覆盖层包含约定的现有 atlas 图块，避免资源缺失时写入空格。
func _tilled_tile_is_available() -> bool:
	var tile_set := tilled_layer.tile_set
	if not tile_set.has_source(TILLED_SOURCE_ID):
		return false
	var source := tile_set.get_source(TILLED_SOURCE_ID)
	return source is TileSetAtlasSource and source.has_tile(TILLED_ATLAS_COORDS)
