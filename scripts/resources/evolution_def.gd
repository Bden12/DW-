class_name EvolutionDef
extends Resource
## An evolution path: from one form to another, when every requirement is met.

@export var from_form: StringName = &""
@export var to_form: StringName = &""
@export var requirements: Array[EvolutionRequirement] = []
