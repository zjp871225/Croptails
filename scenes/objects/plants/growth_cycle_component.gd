class_name GrowthCycleComponent
extends Node

const GROWTH_STAGE_SCALE := 5

@export var current_growth_state: DataTypes.GrowthStates = DataTypes.GrowthStates.Germination
@export_range(5, 365) var days_until_harvest: int = 7

signal crop_maturity
signal crop_harvesting
signal moisture_changed(is_wet: bool)

var is_watered: bool = false
var starting_day: int = 0
var current_day: int = 0
var growth_days_passed: int = 0

var _last_settled_day: int = -1
var _maturity_emitted: bool = false
var _harvest_emitted: bool = false


# 订阅每天结算事件，并根据场景中已有阶段初始化一次性信号保护。
func _ready() -> void:
	if not DayAndNightCycleManager.time_tick_day.is_connected(on_time_tick_day):
		DayAndNightCycleManager.time_tick_day.connect(on_time_tick_day)
	_maturity_emitted = current_growth_state >= DataTypes.GrowthStates.Maturity
	_harvest_emitted = current_growth_state >= DataTypes.GrowthStates.Harvesting


# 结算上一日水分；只有已浇水的作物推进一个有效生长日，随后统一恢复待浇水状态。
func on_time_tick_day(day: int) -> void:
	if day <= _last_settled_day:
		return

	_last_settled_day = day
	current_day = day
	var was_watered := is_watered
	is_watered = false
	moisture_changed.emit(false)

	if not was_watered or current_growth_state == DataTypes.GrowthStates.Harvesting:
		return

	if growth_days_passed == 0:
		starting_day = day
	growth_days_passed += 1
	var stage_day := starting_day + growth_days_passed - 1
	var harvest_day := starting_day + growth_days_passed
	growth_states(starting_day, stage_day)
	harvest_state(starting_day, harvest_day)


# 将累计的有效生长日线性映射到可见阶段，并保证成熟信号只发射一次。
func growth_states(growth_starting_day: int, growth_current_day: int) -> void:
	if current_growth_state >= DataTypes.GrowthStates.Maturity:
		return

	var days_passed := maxi(growth_current_day - growth_starting_day, 0)
	var state_index := clampi(
		days_passed * GROWTH_STAGE_SCALE / days_until_harvest + 1,
		DataTypes.GrowthStates.Germination,
		DataTypes.GrowthStates.Maturity
	)
	if state_index == current_growth_state:
		return

	current_growth_state = state_index
	if current_growth_state == DataTypes.GrowthStates.Maturity and not _maturity_emitted:
		_maturity_emitted = true
		crop_maturity.emit()


# 在累计有效生长日达到配置天数时进入收获态，并保证收获事件只触发一次。
func harvest_state(growth_starting_day: int, growth_current_day: int) -> void:
	if current_growth_state == DataTypes.GrowthStates.Harvesting or _harvest_emitted:
		return

	var days_passed := maxi(growth_current_day - growth_starting_day, 0)
	if days_passed < days_until_harvest:
		return

	current_growth_state = DataTypes.GrowthStates.Harvesting
	_harvest_emitted = true
	crop_harvesting.emit()


# 将作物标记为本日已浇水，并通知表现层立即恢复湿润颜色。
func mark_watered() -> bool:
	if is_watered or current_growth_state == DataTypes.GrowthStates.Harvesting:
		return false
	is_watered = true
	moisture_changed.emit(true)
	return true


# 向作物表现层提供当前生长阶段。
func get_current_growth_state() -> DataTypes.GrowthStates:
	return current_growth_state
