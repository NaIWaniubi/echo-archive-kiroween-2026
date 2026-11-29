# 《回声档案 Echo Archive》AI 使用与素材声明

> Kiroween 2026 · 提交附件

## 一、AI 工具使用情况

本项目在设计与开发过程中使用了 AI 编程助手，并配置了 **Kiro CLI 3.7.1** 与 **Kiro IDE 1.5.49** 工程审查工作流。两者均使用项目所有者的 Builder ID 登录。Kiro CLI 首次审查请求被 AWS 以 `TemporarilySuspendedError` 临时拦截，支持请求 `56997655-958f-48b7-9a0d-ee1d8df3e2ee` 已提交；随后 Kiro IDE 完成最终工程审查，全部浏览器发布验收项为 **PASS**，包括 76 项检查 0 失败、中文字体、无障碍、Web/Windows 发布资产与 `.kiro` 工作流。辅助范围包括：

- GDScript 代码生成、审查与重构建议；
- 程序化音频合成算法设计；
- 游戏机制、无障碍与叙事文案草案；
- 自动化测试脚本编写；
- Godot Web 导出、中文字体与浏览器兼容性排查；
- `.kiro` steering、spec 和 Stop hook 配置；
- 发布资源与提交材料核对。

所有 AI 生成内容均经过人工审查、修改与运行验证。最终提交版本不含未经检查的自动生成代码。Kiro 的具体工作流见 [`KIRO-USAGE.md`](KIRO-USAGE.md)。

## 二、声音素材

**无外部声音素材。**

游戏内全部声音均由 `scripts/audio_gen.gd` 在运行时程序化合成，包括：

- 雨声、呼吸、衣料摩擦、地板吱呀、心跳；
- 木地板、地毯、瓷砖、铁格栅四种脚步；
- 走廊录音、磁带底噪、隐藏杖声；
- 全部界面 earcon 与标记音。

合成使用固定随机种子，同一版本输出可复现。未使用采样包、音效库、第三方录音或 AI 语音克隆。

## 三、图像与视觉素材

**无外部图像素材。**

游戏视觉层由 Godot 4 内置 Control 节点绘制：

- 状态文字；
- 8 扇区文字标识；
- 由 `AudioEffectSpectrumAnalyzerInstance` 实时数据驱动的频谱条与声道电平表。

未使用第三方图片、图标、商标或品牌角色。

## 四、字体

Web 与 Windows 版本随项目分发 **Noto Sans SC Variable**，用于保证中文界面在未安装中文字体的系统上仍可正常显示。

- 字体：Noto Sans SC
- 许可证：SIL Open Font License 1.1
- 许可证文件：[`assets/fonts/OFL.txt`](../assets/fonts/OFL.txt)
- 来源：<https://github.com/notofonts/noto-cjk>

## 五、代码与引擎

- 游戏引擎：Godot 4.5.stable，MIT License。
- 本项目代码：AGPL-3.0-or-later。
- 项目原创非代码内容：CC BY 4.0（如适用）。
- 字体：SIL Open Font License 1.1。

## 六、第三方依赖

运行时无第三方插件、GDExtension、网络服务或外部 API。浏览器版通过 Firebase Hosting 静态托管，但游戏逻辑、音频与存档均在本地运行。

## 七、生成式 AI 与作品真实性

本作品的玩法、音频系统、无障碍设计与叙事均为本项目原创实现。AI 助手仅作为开发工具使用，不构成外部素材或预先存在的作品。
