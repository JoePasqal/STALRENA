# Партия 6 — материалы проверки

67 PNG, 102 кадра. Здесь только превью текстур; игровых скриншотов в поставке нет. Все runtime_verified=false.

| Приоритет | PNG | Материалы |
|---|---:|---|
| П1 | 28 | priority_01_contact.png, priority_01_nine_slice_preview.png |
| П2 | 17 | priority_02_contact.png, priority_02_muzzles.gif, priority_02_impacts_stream.gif |
| П3 | 14 | priority_03_contact.png |
| П4 | 5 | priority_04_contact.png, priority_04_particles.gif, priority_04_fog_3x3.png |
| П5 | 3 | priority_05_contact.png, priority_05_elite.gif |

GIF замедлены для просмотра. Розовый крестик в GIF — диагностическая точка pivot, в игровых PNG его нет. Увеличение UI/эффектов в превью намеренное; поставленные PNG подготовлены уменьшением исходников.

Инструкции, решения и список игровой проверки: ../../ART_BATCH_06_HANDOFF.md. Технический отчёт: batch_06_validation.json.

| ID | target_path | Холст | Кадр × количество | Pivot | world_scale |
|---|---|---|---|---|---:|
| ui.panel_frame | res://assets/art/ui/kit/panel_frame.png | 192×192 | — | None | 1.0 |
| ui.panel_small | res://assets/art/ui/kit/panel_small.png | 128×128 | — | None | 1.0 |
| ui.btn_primary_normal | res://assets/art/ui/kit/btn_primary_normal.png | 192×64 | — | None | 1.0 |
| ui.btn_primary_hover | res://assets/art/ui/kit/btn_primary_hover.png | 192×64 | — | None | 1.0 |
| ui.btn_primary_pressed | res://assets/art/ui/kit/btn_primary_pressed.png | 192×64 | — | None | 1.0 |
| ui.btn_primary_disabled | res://assets/art/ui/kit/btn_primary_disabled.png | 192×64 | — | None | 1.0 |
| ui.btn_secondary_normal | res://assets/art/ui/kit/btn_secondary_normal.png | 192×64 | — | None | 1.0 |
| ui.btn_secondary_hover | res://assets/art/ui/kit/btn_secondary_hover.png | 192×64 | — | None | 1.0 |
| ui.btn_secondary_pressed | res://assets/art/ui/kit/btn_secondary_pressed.png | 192×64 | — | None | 1.0 |
| ui.btn_secondary_disabled | res://assets/art/ui/kit/btn_secondary_disabled.png | 192×64 | — | None | 1.0 |
| ui.hp_bar_frame | res://assets/art/ui/kit/hp_bar_frame.png | 512×64 | — | None | 1.0 |
| ui.hp_bar_fill | res://assets/art/ui/kit/hp_bar_fill.png | 256×40 | — | None | 1.0 |
| ui.shop_card_frame | res://assets/art/ui/kit/shop_card_frame.png | 256×320 | — | None | 1.0 |
| ui.slot_frame | res://assets/art/ui/kit/slot_frame.png | 128×128 | — | None | 1.0 |
| ui.slot_empty | res://assets/art/ui/kit/slot_empty.png | 128×128 | — | None | 1.0 |
| icon.hud.hp | res://assets/art/ui/kit/hud_hp.png | 64×64 | — | None | 1.0 |
| icon.hud.ammo | res://assets/art/ui/kit/hud_ammo.png | 64×64 | — | None | 1.0 |
| icon.hud.medkit | res://assets/art/ui/kit/hud_medkit.png | 64×64 | — | None | 1.0 |
| icon.hud.reload | res://assets/art/ui/kit/hud_reload.png | 64×64 | — | None | 1.0 |
| icon.hud.wave | res://assets/art/ui/kit/hud_wave.png | 64×64 | — | None | 1.0 |
| icon.hud.timer | res://assets/art/ui/kit/hud_timer.png | 64×64 | — | None | 1.0 |
| icon.hud.pause | res://assets/art/ui/kit/hud_pause.png | 64×64 | — | None | 1.0 |
| ui.stick_base | res://assets/art/ui/kit/stick_base.png | 256×256 | — | None | 1.0 |
| ui.stick_knob | res://assets/art/ui/kit/stick_knob.png | 128×128 | — | None | 1.0 |
| ui.btn_round | res://assets/art/ui/kit/btn_round.png | 128×128 | — | None | 1.0 |
| ui.btn_round_pressed | res://assets/art/ui/kit/btn_round_pressed.png | 128×128 | — | None | 1.0 |
| ui.divider | res://assets/art/ui/kit/divider.png | 512×16 | — | None | 1.0 |
| ui.title_banner | res://assets/art/ui/kit/title_banner.png | 768×128 | — | None | 1.0 |
| fx.muzzle.pistol | res://assets/art/fx/weapons/muzzle_pistol.png | 512×128 | 128×128 × 4 | [16, 64] | 0.3 |
| fx.muzzle.smg | res://assets/art/fx/weapons/muzzle_smg.png | 512×128 | 128×128 × 4 | [16, 64] | 0.3 |
| fx.muzzle.carbine | res://assets/art/fx/weapons/muzzle_carbine.png | 512×128 | 128×128 × 4 | [16, 64] | 0.3 |
| fx.muzzle.shotgun | res://assets/art/fx/weapons/muzzle_shotgun.png | 512×128 | 128×128 × 4 | [16, 64] | 0.3 |
| fx.muzzle.lmg | res://assets/art/fx/weapons/muzzle_lmg.png | 512×128 | 128×128 × 4 | [16, 64] | 0.3 |
| fx.muzzle.marksman | res://assets/art/fx/weapons/muzzle_marksman.png | 512×128 | 128×128 × 4 | [16, 64] | 0.3 |
| fx.flame_stream | res://assets/art/fx/weapons/flame_stream.png | 1152×128 | 192×128 × 6 | [16, 64] | 0.5 |
| fx.tracer | res://assets/art/fx/weapons/tracer.png | 256×32 | — | [235, 15] | 0.5 |
| fx.tracer_crit | res://assets/art/fx/weapons/tracer_crit.png | 256×40 | — | [223, 19] | 0.5 |
| fx.impact.concrete | res://assets/art/fx/weapons/impact_concrete.png | 768×128 | 128×128 × 6 | [64, 64] | 0.5 |
| fx.impact.metal | res://assets/art/fx/weapons/impact_metal.png | 768×128 | 128×128 × 6 | [64, 64] | 0.5 |
| fx.impact.dirt | res://assets/art/fx/weapons/impact_dirt.png | 768×128 | 128×128 × 6 | [64, 64] | 0.5 |
| fx.impact.flesh | res://assets/art/fx/weapons/impact_flesh.png | 768×128 | 128×128 × 6 | [64, 64] | 0.5 |
| fx.impact.wood | res://assets/art/fx/weapons/impact_wood.png | 768×128 | 128×128 × 6 | [64, 64] | 0.5 |
| fx.casing.pistol | res://assets/art/fx/weapons/casing_pistol.png | 32×32 | — | [16, 16] | 0.25 |
| fx.casing.rifle | res://assets/art/fx/weapons/casing_rifle.png | 32×32 | — | [16, 16] | 0.25 |
| fx.casing.shotgun | res://assets/art/fx/weapons/casing_shotgun.png | 32×32 | — | [16, 16] | 0.25 |
| decal.blood_01 | res://assets/art/decals/blood_01.png | 256×256 | — | [128, 128] | 0.5 |
| decal.blood_02 | res://assets/art/decals/blood_02.png | 256×256 | — | [128, 128] | 0.5 |
| decal.blood_03 | res://assets/art/decals/blood_03.png | 256×256 | — | [128, 128] | 0.5 |
| decal.blood_04 | res://assets/art/decals/blood_04.png | 256×256 | — | [128, 128] | 0.5 |
| decal.blood_05 | res://assets/art/decals/blood_05.png | 256×256 | — | [128, 128] | 0.5 |
| decal.blood_06 | res://assets/art/decals/blood_06.png | 256×256 | — | [128, 128] | 0.5 |
| decal.acid_01 | res://assets/art/decals/acid_01.png | 256×256 | — | [128, 128] | 0.5 |
| decal.acid_02 | res://assets/art/decals/acid_02.png | 256×256 | — | [128, 128] | 0.5 |
| decal.acid_03 | res://assets/art/decals/acid_03.png | 256×256 | — | [128, 128] | 0.5 |
| decal.scorch_01 | res://assets/art/decals/scorch_01.png | 256×256 | — | [128, 128] | 0.5 |
| decal.scorch_02 | res://assets/art/decals/scorch_02.png | 256×256 | — | [128, 128] | 0.5 |
| decal.scorch_03 | res://assets/art/decals/scorch_03.png | 256×256 | — | [128, 128] | 0.5 |
| decal.crater_01 | res://assets/art/decals/crater_01.png | 512×512 | — | [256, 256] | 0.5 |
| decal.crater_02 | res://assets/art/decals/crater_02.png | 512×512 | — | [256, 256] | 0.5 |
| atm.fog_tile | res://assets/art/atmosphere/fog_tile.png | 512×512 | — | [256, 256] | 1.0 |
| atm.sawdust | res://assets/art/atmosphere/sawdust.png | 512×64 | 64×64 × 8 | [32, 32] | 0.5 |
| atm.steam_wisp | res://assets/art/atmosphere/steam_wisp.png | 512×64 | 64×64 × 8 | [32, 32] | 0.5 |
| atm.leaf | res://assets/art/atmosphere/leaf.png | 512×64 | 64×64 × 8 | [32, 32] | 0.5 |
| atm.light_spot | res://assets/art/atmosphere/light_spot.png | 256×256 | — | [128, 128] | 1.0 |
| fx.elite.swift | res://assets/art/fx/elite/swift.png | 768×128 | 128×128 × 6 | [64, 64] | 0.5 |
| fx.elite.sturdy | res://assets/art/fx/elite/sturdy.png | 768×128 | 128×128 × 6 | [64, 64] | 0.5 |
| fx.elite.unstable | res://assets/art/fx/elite/unstable.png | 768×128 | 128×128 × 6 | [64, 64] | 0.5 |
