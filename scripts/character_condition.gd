class_name CharacterCondition
extends Node
## Abstract, non-anatomical gameplay condition states.

signal condition_changed(state_name: String, mobility: float)
enum State { NORMAL, UNSTEADY, STUNNED, DOWNED, CRAWL, RECOVERING }
@export var recovery_seconds := 2.5
var state := State.NORMAL
var mobility := 1.0
var timer := 0.0

func apply_impact(intensity: float) -> void:
    var strength := clampf(intensity, 0.0, 1.0)
    if strength >= 0.8:
        _set_state(State.DOWNED, 0.0)
    elif strength >= 0.5:
        _set_state(State.STUNNED, 0.25)
        timer = 0.8
    elif strength >= 0.2:
        _set_state(State.UNSTEADY, 0.65)
        timer = 1.2

func begin_crawl() -> void:
    if state == State.DOWNED:
        _set_state(State.CRAWL, 0.3)

func begin_recovery() -> void:
    if state in [State.DOWNED, State.CRAWL, State.STUNNED]:
        _set_state(State.RECOVERING, 0.5)
        timer = recovery_seconds

func _process(delta: float) -> void:
    if timer <= 0.0:
        return
    timer -= delta
    if timer <= 0.0:
        if state == State.RECOVERING:
            _set_state(State.NORMAL, 1.0)
        elif state in [State.STUNNED, State.UNSTEADY]:
            _set_state(State.DOWNED if state == State.STUNNED else State.NORMAL, 0.0 if state == State.STUNNED else 1.0)

func _set_state(next_state: State, next_mobility: float) -> void:
    state = next_state
    mobility = next_mobility
    condition_changed.emit(_state_name(), mobility)

func _state_name() -> String:
    return ["normal", "unsteady", "stunned", "downed", "crawl", "recovering"][state]
