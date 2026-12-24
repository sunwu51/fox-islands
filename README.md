# 狐狸与浮岛

低多边形风格的 3D 平台跳跃小关卡，用 Godot 4.8 制作，模型由 Blender 脚本生成。

**在线玩**：https://sunwu51.github.io/fox-islands/ （需要电脑、键盘和鼠标，首次打开约需十几秒）

在本机运行（需要先用 winget 安装 `GodotEngine.GodotEngine`）：

- 玩游戏：双击 `play.bat`
- 打开编辑器：双击 `editor.bat`

## 操作

| 动作 | 键鼠 | 手柄 |
|---|---|---|
| 移动 | WASD / 方向键 | 左摇杆 |
| 视角 | 鼠标 | 右摇杆 |
| 跳跃（按住跳得更高） | 空格 | A |
| 暂停 | Esc | Start |
| 重新开始 | R | |

到达终点旗杆即可过关。收集 60% 金币得两星，全部收集得三星。

## 修改

- **关卡**：在编辑器里打开 `scenes/level.tscn`，直接拖动浮岛、金币和道具。
- **手感**：`scripts/player.gd` 开头的常量，例如 `SPEED`、`JUMP_SPEED`、`FALL_GRAVITY`。
- **移动平台**：选中平台，在检查器里改 `travel`、`move_time`、`wait_time`。
- **蘑菇弹跳高度**：检查器里的 `bounce_speed`。

## 打包分享

```powershell
pwsh tools/export.ps1
```

生成两个压缩包：

- `build/FoxIslands-windows.zip`：发给朋友，解压后双击 `FoxIslands.exe`。
- `build/FoxIslands-web.zip`：上传到 itch.io 等支持网页游戏的平台。网页版不能直接双击 `index.html` 打开，要在本机试玩就双击 `play-web.bat`（需要 Python）。

更新线上的网页版（GitHub Pages）：

```powershell
pwsh tools/deploy.ps1
```

网页版和桌面版是同一个工程，不需要 Three.js。它需要键盘和鼠标，不支持手机触屏。

界面字体是精简过的 Noto Sans SC，只包含常用汉字。如果新增的文字在网页版里显示成空白，说明用了生僻字，需要重新制作字体。

## 重新生成素材

会覆盖 `assets/` 里的同名文件。

```powershell
& "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --factory-startup --python tools/build_models.py -- .
python tools/build_sounds.py .
```

## 测试

```powershell
pwsh tests/run.ps1
```

同时运行四项检查：自动通关并收集全部金币、按键与重生等规则，以及用桌面版和网页版渲染器各拍一组场景截图。改过关卡布局后，需要同步更新 `tests/playthrough.gd` 里的路线。
