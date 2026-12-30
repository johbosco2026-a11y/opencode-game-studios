class_name HitBox
extends Area3D

## Deals [member damage] to any [HurtBox] it overlaps.
##
## Attach as a child of a weapon, projectile or melee swing. Detection depends on
## collision layers: this box's [member collision_mask] must include the layer
## the target's HurtBox is on.
##
## Weapons read their damage from a [GunConfig] resource. When
## [member use_weapon_config] is set, [member damage] is overwritten by the
## weapon's value on [method _ready], so one HitBox scene serves every weapon.

## Set when this box's damage should come from its [member weapon_config]
## instead of [member damage]. Projectiles usually leave this off; a held weapon
## with a magazine turns it on.
@export var use_weapon_config: bool = false

## Weapon definition supplying damage. Only read when [member use_weapon_config]
## is true.
@export var weapon_config: GunConfig

## Damage dealt per overlap. Also the fallback when [member weapon_config] is
## unset.
@export_range(0, 999, 1) var damage: int = 10

## When false the box is inert: no detection, no damage. Lets a weapon disable
## hits while reloading without removing the node.
@export var active: bool = true

## When true, this box applies its damage to every [HurtBox] that enters it,
## with no external caller. Set on a melee body such as an enemy's contact
## volume; leave it off for weapons and projectiles, which decide when to apply
## damage themselves.
##
## Repeat damage while overlapping is governed by the target's
## [member HurtBox.invulnerability_time], not by this box.
@export var auto_apply: bool = false

## Optional node hidden while [member active] is false, so a reloading weapon can
## visually stow itself.
@export var deactivate_visual_path: NodePath

var _deactivate_visual: Node3D


func _ready() -> void:
	if use_weapon_config and weapon_config != null:
		damage = weapon_config.damage

	if not deactivate_visual_path.is_empty():
		_deactivate_visual = get_node_or_null(deactivate_visual_path) as Node3D

	if auto_apply:
		area_entered.connect(_on_area_entered)

	set_active(active)


func _on_area_entered(area: Area3D) -> void:
	var hurt_box := area as HurtBox
	if hurt_box != null:
		apply_to(hurt_box)


## Enables or disables this box and its optional visual.
func set_active(value: bool) -> void:
	active = value
	monitoring = value
	monitorable = value

	if _deactivate_visual != null:
		_deactivate_visual.visible = value


## Applies [member damage] to [param target], which must expose
## `take_damage(int)`.
func apply_to(target: HurtBox) -> void:
	if not active or target == null:
		return
	target.take_damage(damage)
