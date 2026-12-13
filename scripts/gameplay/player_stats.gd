class_name PlayerStats
extends Node

signal cash_changed(amount: int)
signal hunger_changed(value: float, max_val: float)
signal energy_changed(value: float, max_val: float)
signal reputation_changed(value: int)

@export var starting_cash: int = 250
@export var max_hunger: float = 100.0
@export var max_energy: float = 100.0

var cash: int = 250
var hunger: float = 100.0
var energy: float = 100.0
var reputation: int = 0
var crimes_committed: int = 0

var _decay_timer: float = 0.0

func _ready() -> void:
	cash = starting_cash
	hunger = max_hunger
	energy = max_energy

func _process(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	_decay_timer += delta
	if _decay_timer >= 2.0:
		_decay_timer = 0.0
		hunger = maxf(0.0, hunger - 0.35)
		energy = maxf(0.0, energy - 0.25)
		hunger_changed.emit(hunger, max_hunger)
		energy_changed.emit(energy, max_energy)

func add_cash(amount: int) -> void:
	cash = maxi(0, cash + amount)
	cash_changed.emit(cash)
	if amount > 0:
		AudioManager.play_sfx("cash", 0.04)

func spend_cash(amount: int) -> bool:
	if cash < amount:
		return false
	cash -= amount
	cash_changed.emit(cash)
	AudioManager.play_sfx("click", 0.0)
	return true

func restore_hunger(amount: float) -> void:
	hunger = clampf(hunger + amount, 0.0, max_hunger)
	hunger_changed.emit(hunger, max_hunger)

func restore_energy(amount: float) -> void:
	energy = clampf(energy + amount, 0.0, max_energy)
	energy_changed.emit(energy, max_energy)

func add_reputation(delta_rep: int) -> void:
	reputation = maxi(0, reputation + delta_rep)
	reputation_changed.emit(reputation)

func emit_all() -> void:
	cash_changed.emit(cash)
	hunger_changed.emit(hunger, max_hunger)
	energy_changed.emit(energy, max_energy)
	reputation_changed.emit(reputation)

func to_dict() -> Dictionary:
	return {
		"cash": cash,
		"hunger": hunger,
		"energy": energy,
		"reputation": reputation,
		"crimes_committed": crimes_committed,
	}

func from_dict(d: Dictionary) -> void:
	cash = int(d.get("cash", starting_cash))
	hunger = float(d.get("hunger", max_hunger))
	energy = float(d.get("energy", max_energy))
	reputation = int(d.get("reputation", 0))
	crimes_committed = int(d.get("crimes_committed", 0))
	emit_all()
