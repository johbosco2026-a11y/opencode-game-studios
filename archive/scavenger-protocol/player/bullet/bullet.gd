class_name Bullet
extends Projectile

## The demo's original bullet, now a [Projectile].
##
## Kept at [code]res://player/bullet/bullet.tscn[/code] so the existing level and
## any pre-placed references still resolve. The class name is retained for
## compatibility; all behaviour now comes from [Projectile] and its [HitBox].
##
## The old script relied on each enemy polling its own contacts for a
## [code]Bullet[/code] instance. Damage is now declared by the projectile and
## delivered by area detection, so a bullet can damage any [HurtBox] on the
## configured layer rather than only enemies.
