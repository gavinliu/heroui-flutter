---
name: heroui-flutter
description: 在 Material 或 Cupertino 应用中接入和使用 HeroUI Flutter（Dart 包 heroui）。用于迁移页面、配置主题、组合表单和选择器、实现响应式登录页、展示弹层与通知，或排查组件交互和 Web 中文缺字。不适用于 Flutter 自带的 Hero 转场或 React、React Native 项目。
---

# HeroUI Flutter

在目标应用内逐步接入。先定位要改的页面、应用入口、主题状态和最近的 Navigator。只换一个控件时，保留原有路由、状态管理、业务回调和其他控件。单个 `HeroButton` 可以直接放进现有页面。

## 确认依赖和公开 API

1. 检查目标应用的 `pubspec.yaml`。已有 `heroui` 依赖时沿用当前来源和版本约束。首次接入时在应用根目录运行 `flutter pub add heroui`。本地联调时，将 `path` 指向 `heroui-flutter` 源码仓库中的 `heroui/` 子目录。
2. 统一导入 `package:heroui/heroui.dart`。遇到参数或类型不匹配，按 `pubspec.lock` 和 `.dart_tool/package_config.json` 中的 `rootUri` 定位实际解析的包，从 `lib/heroui.dart` 的导出追到构造函数。应用代码不要导入 `src/` 或 Gallery 的演示组件。
3. 需要对照效果时查看 [Web Gallery](https://gavinliu.github.io/heroui-flutter/)。在源码仓库中，`heroui/example/lib/main.dart` 展示最小应用，`gallery/lib/catalog/` 展示各组件变体。以消费方安装版本的签名为准。

## 选择接入范围

- **局部换肤**时仅包裹目标子树。嵌套的 `HeroTheme` 会继承省略的设置。在其下方用 `HeroTheme.of(context)` 读取颜色和圆角，用 `HeroTheme.brightnessOf(context)` 判断明暗。
- **全局换肤**时在现有 `MaterialApp`、`CupertinoApp` 或相应的 `.router` 构造器中组合 `builder`，保留原有 builder 的返回树和路由 child。应用有手动明暗开关时，把同一份 `ThemeMode` 传给 `HeroTheme.mode`。`ThemeMode.system` 跟随系统亮度。
- **跨路由通知**需要在目标 Navigator 上方放置 `HeroToastHost`。从页面或弹层内部的 context 调用 `of`。只使用其他组件时可省略这个宿主。

下面的最小应用展示了主题、通知宿主与调用位置。在已有应用中只取所需部分。

```dart
import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

void main() {
  runApp(
    MaterialApp(
      themeMode: ThemeMode.system,
      darkTheme: ThemeData.dark(),
      builder: (context, child) => HeroTheme(
        mode: ThemeMode.system,
        child: HeroToastHost(child: child!),
      ),
      home: Scaffold(
        body: Center(
          child: Builder(
            builder: (context) => HeroButton(
              onPressed: () => HeroToastHost.of(context).show('欢迎使用 HeroUI'),
              child: const Text('显示通知'),
            ),
          ),
        ),
      ),
    ),
  );
}
```

## 按任务查阅

| 任务 | 参考 |
| --- | --- |
| 定制主题、选择组件，排查 Flutter Web 中文按钮缺字 | [主题、字体与组件选型](references/components.md) |
| 组合输入框前后缀、切换密码显隐、处理键盘提交、校验或选择状态 | [表单与选择器](references/forms.md) |
| 实现响应式登录页，处理键盘遮挡，调整窗口大小时保留输入 | [布局与接入说明](references/login.md)和[可复用的 Dart 示例](assets/login_page.dart) |
| 处理确认结果、底部面板滚动、菜单焦点、受控开关或 Toast | [弹层与通知](references/overlays.md) |

## 验证改动

在消费方运行 `flutter analyze` 和相关 `flutter test`。用 widget 测试走实际交互并断言结果，例如无效输入能否阻止提交、选择后触发器是否更新、取消弹层是否保留原值。持续运行的 Spinner 或 Skeleton 用限时 `pump` 检查，再结束加载并等待动画完成。

涉及主题或自适应展示时，覆盖相关明暗模式、窄屏触控和宽屏键盘操作。说明实际验证的平台和未验证的行为，区分 widget 测试与真机效果。
