# 主题、字体与组件选型

## 让 HeroUI 跟随应用主题

把应用的设计变量映射到 `HeroTokens`。在应用根部可从 `HeroTokens.light` 和 `HeroTokens.dark` 分别派生。局部覆盖时从应用已有的两套配色派生，避免重置其他品牌色。为背景和文字成对设置 `accent` 与 `accentForeground`，危险操作同理。

下面的函数可为 Material 和 Cupertino 应用生成 `builder`。它把原有 `builder` 放在主题与 Toast 宿主下方，并保留 Navigator 或 Router。示例假定应用已经提供非空的路由 `child`。

```dart
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/widgets.dart';
import 'package:heroui/heroui.dart';

TransitionBuilder heroBuilder(ThemeMode mode, {TransitionBuilder? previous}) {
  return (context, child) => HeroTheme(
    mode: mode,
    light: HeroTokens.light.copyWith(
      accent: const Color(0xff5641b5),
      accentForeground: const Color(0xffffffff),
    ),
    dark: HeroTokens.dark.copyWith(
      accent: const Color(0xffc6baff),
      accentForeground: const Color(0xff21164c),
    ),
    child: HeroToastHost(
      child: previous == null
          ? child!
          : Builder(builder: (inner) => previous(inner, child)),
    ),
  );
}
```

例如将 `builder: appBuilder` 改为 `builder: heroBuilder(mode, previous: appBuilder)`。若通知也需要原有 `builder` 提供的依赖，调整嵌套顺序，让该依赖位于宿主上方。

- 用 `background` 绘制页面，`surface` 绘制容器，`foreground` 和 `muted` 区分文字层级，`field` 和 `fieldBorder` 定制输入框。自绘控件可以沿用 `controlRadius` 和 `surfaceRadius`。
- 需要玻璃效果时设 `HeroTheme(appearance: HeroThemeAppearance.glass, child: ...)`。支持自动背景的组件保留默认 `background`，显式传 `null` 会关闭这层背景。原生 iOS 可模糊，Web 和其他平台使用主题色回退。检查没有模糊时的文字对比度。

## Flutter Web 中文显示为方框

先在同一页面比较普通文本、输入框提示、`HeroButton`、弹窗和 Toast。若只有按钮缺字，检查按钮子树最终使用的字体。若整页缺字，先确认字体文件已随应用打包、浏览器能加载，并且包含实际文案的字形。

复用应用已注册的字体。需要内置字体时，将有权随应用分发的中文字体及所需许可放入项目，合并到 `pubspec.yaml` 已有的 `flutter` 节点。以下族名和文件路径可替换。

```yaml
flutter:
  uses-material-design: true
  fonts:
    - family: AppSans
      fonts:
        - asset: assets/fonts/AppSans.ttf
```

运行 `flutter pub get` 并重新构建。在明暗两套 `ThemeData` 设置 `fontFamily: 'AppSans'`。只需补齐中文时，可保留原有主字体并用 `fontFamilyFallback` 补充。若按钮仍缺字，给其 `Text` 显式传入字体，保留组件提供的前景色和字号。

```dart
Widget saveButton(VoidCallback save) => HeroButton(
  onPressed: save,
  child: const Text('保存', style: TextStyle(fontFamily: 'AppSans')),
);
```

[登录页示例](../assets/login_page.dart)从按钮外层的应用主题读取字体，避免把示例族名写死。使用字体子集时，覆盖动态错误信息、加载文案、标点和密码遮罩符。图标缺失时单独检查图标字体，例如使用 `CupertinoIcons` 时确认项目已声明 `cupertino_icons`。

用发布构建在全新浏览器上下文中对照桌面和触摸视口的实际截图。检查网络面板中的字体请求以及加载前后的字形。语义树能读出文本时，屏幕仍可能显示方框。

## 按交互选组件

| 需求 | 组件与用法 |
| --- | --- |
| 提交、次要或危险操作 | `HeroButton` 使用 `child` 与 `onPressed`。从 `HeroButtonVariant.primary`、`secondary`、`tertiary`、`outline`、`ghost`、`danger`、`dangerSoft` 选择层级。尺寸用 `HeroSize.small`、`medium`、`large`。 |
| 链接、关闭或自定义按压 | `HeroLinkButton` 的跳转由应用执行，`HeroCloseButton` 显式接关闭回调。自定义触控区域用 `HeroPressableFeedback`，避免重复包裹已有按钮。 |
| 内容分块 | 简单背景用 `HeroSurface`。分区卡片用 `HeroCard` 的 `header`、必填 `child` 和 `footer`。标题与说明可传字符串 `title`、`description`，或组合 `HeroCardTitle`、`HeroCardDescription`。 |
| 设置列表 | 给 `HeroListGroup` 有界宽度。向 `children` 传入 `HeroListGroupItem(title: Text(...))` 和按需插入的 `HeroSeparator`。整行开关用 `HeroControlField`。 |
| 文本和头像 | `HeroTypography.heading` 使用 `HeroTypographyType.h1` 至 `h6`，正文用 `.paragraph`。给 `HeroAvatar` 提供 `semanticLabel`，`image` 接收 `ImageProvider`，可传 `initials` 作为回退。 |
| 状态或可选标签 | 单个状态用 `HeroChip(label: ...)`。筛选用 `HeroTagGroup<T>` 配合 `HeroTagItem<T>`，显式设置 `selectionMode`。受控时在 `onSelectionChanged` 中回写 `selectedValues`。处理 `onRemove` 时同步更新选项与已选集合。 |
| 页签和折叠内容 | `HeroTabs<T>` 用 `items`、`value`、`onChanged` 驱动 `HeroTab<T>` 的 `panel`。`HeroAccordion<T>` 接收 `HeroAccordionItem<T>`，受控时在 `onChanged` 中回写 `expandedValues`，只需初始值时传 `defaultExpandedValues`。 |
| 滚动提示 | 用 `HeroScrollShadow` 包住有界视口中的一个滚动组件。渐变随滚动范围变化。 |
| 加载 | 未知耗时操作用 `HeroSpinner`。占位用 `HeroSkeleton(isLoading: ..., child: ...)`，多块用 `HeroSkeletonGroup` 和 `HeroSkeletonGroupItem`，由外层布局约束加载前后的尺寸。 |
| 反馈 | 需要常驻的状态用 `HeroAlert(title: ..., status: HeroAlertStatus.error)` 等，临时结果用 [Toast](overlays.md)。字段错误放在[表单](forms.md)的对应控件旁。 |

禁用按钮时清空所有已接入的按压回调，包括长按。`isLoading: true` 会显示加载指示并阻止按压。纯图标按钮要同时设置 `isIconOnly: true` 和非空、可本地化的 `semanticLabel`，并提供 `child`。
