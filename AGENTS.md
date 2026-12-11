# 永昌素材存放约定

新增素材统一放在 Game/assets 下，并同步更新 Lua 中的加载路径。

- audio 存放音效。
- fonts 存放字体，授权文件放入 licenses。
- images/characters 按 chen、coach、raider、villagers 等角色分目录。
- images/scenes 存放关卡背景，images/prologue 存放序章分镜。
- images/ui 存放标题、头像和地图，images/training 存放训练假人。
- images/equipment 存放武器、护具和弹药。

关卡、序章和角色部件有按名称拼接的加载逻辑。新增同系列素材时沿用已有编号、扩展名和命名格式。
