class_name GunConfig
extends Resource

## Data-driven weapon definition.
##
## Every tunable a weapon needs lives here rather than in the firing script, so
## balancing a gun means editing a [code].tres[/code] file. A
## [HitBox] with [member HitBox.use_weapon_config] reads [member damage] from
## this resource, and a weapon node reads the rest.
##
## Create variants with [code]File > New Resource > GunConfig[/code], then save
## as [code].tres[/code].

## Damage per shot, applied by the weapon's HitBox.
@export_range(0, 999, 1) var damage: int = 10

## Seconds between shots.
@export_range(0.0, 5.0, 0.01) var shoot_cooldown: float = 0.25

## Seconds a full reload takes.
@export_range(0.0, 10.0, 0.05) var reload_time: float = 1.5

## Rounds held before a reload is required.
@export_range(1, 999, 1) var magazine_size: int = 8

## Rounds carried outside the magazine. Reaching zero forces a resupply.
@export_range(0, 9999, 1) var reserve_ammo: int = 64

## Seconds between automatic shots while the trigger is held. Zero makes the
## weapon semi-automatic: one shot per press.
@export_range(0.0, 1.0, 0.01) var burst_interval: float = 0.0

## Seconds the muzzle is blocked after firing, used by the recoil animation.
@export_range(0.0, 1.0, 0.01) var muzzle_time: float = 0.0

## Multiplier applied to the player's recoil animation blend while firing.
@export_range(0.0, 10.0, 0.1) var muzzle_scale: float = 2.0

## Muzzle offset in the weapon's local space, where the projectile is spawned.
@export var bullet_spawn_offset: Vector3 = Vector3.ZERO

## Optional projectile scene. Left empty for hitscan weapons.
@export var bullet_scene: PackedScene

## Projectile speed in metres per second, along the muzzle's forward axis. Zero
## leaves a spawned projectile's own velocity untouched.
@export_range(0.0, 500.0, 0.5) var bullet_speed: float = 0.0

## Seconds the projectile survives before it frees itself. Zero means the scene's
## own lifetime governs.
@export_range(0.0, 30.0, 0.1) var bullet_lifetime: float = 0.0
