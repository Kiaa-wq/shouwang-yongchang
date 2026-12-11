# 陈石头空手素材

- `source/idle-master.png` 是原始 256 × 216 空手待机第 0 帧，作为重建时的外观参考。
- `movement.png` 是原图集的前六行。每行八格，单格 256 × 216。索引 0–31 为待机，32–39 为行走，40–47 为跑步。
- `dodge.png` 是闪避图集。`reactions.png`、`reactions-rear.png` 是正面和背后的受击、倒地图集。
- 空手格挡、原地跳和前跳分别使用 `guard-unarmed.png`、`jump-up.png` 和 `jump-forward.png`。每张图集横排八帧，单格 256 × 216。
- 空手直拳和受击分别使用 `punch.png` 和 `hurt-unarmed.png`，单格 256 × 216。死亡使用 `death-unarmed.png`，单格 320 × 216，表现跪下、前倒并保持伏地。三张图集均横排八帧。
- `portrait.png` 用于角色 HUD。`source/basic-actions/` 保留相关原画素材。

`Game/hero-art.lua` 从本目录加载主角帧。武器道具在 `Game/assets/images/equipment/`。可在装备素材重建后逐个接入 `hero-art.lua`。
