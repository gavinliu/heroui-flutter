# 弹层与通知

弹层从目标 Navigator 下的页面 context 打开。使用嵌套路由时，先确定弹层应覆盖哪一层。需要返回数据时等待 `show<T>` 的结果，使用弹层内的 context 结束路由。需要外部状态驱动显示时用声明式组件。

## 确认操作

`HeroDialog.show<T>` 直接接收 `title`、`body` 和可选的 `footer`。关闭按钮、遮罩或返回键可能产生 `null`，只在明确确认后执行操作。

```dart
import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

Future<bool> confirmDiscard(BuildContext context) async {
  final result = await HeroDialog.show<bool>(
    context,
    title: const Text('放弃修改？'),
    body: const Text('未保存的内容将丢失。'),
    closeLabel: '取消',
    footer: Builder(
      builder: (dialogContext) => HeroButton(
        variant: HeroButtonVariant.danger,
        onPressed: () => Navigator.of(dialogContext).pop(true),
        child: const Text('放弃修改'),
      ),
    ),
  );
  return result == true;
}
```

调用方在 `await` 后若还要使用页面 context，先检查 `context.mounted`。声明式 `HeroDialog` 使用 `triggerBuilder: (context, toggle) => ...` 和 `builder: (context, close) => ...`。把 `close` 传给关闭按钮，让组件处理受控关闭请求。

## 底部面板

使用比例高度时，把 builder 提供的 `ScrollController` 交给主滚动视图，让拖拽和内容滚动协同工作。比例值在 `(0, 1]` 内严格递增。`initialDetent` 取列表中的值，`initialDetentIndex` 取索引，两者最多设置一个。

```dart
Future<String?> pickProject(BuildContext context, List<String> projects) {
  return HeroBottomSheet.show<String>(
    context,
    detents: const [0.5, 0.9],
    header: const HeroCardTitle('选择项目'),
    builder: (sheetContext, controller) => ListView.builder(
      controller: controller,
      itemCount: projects.length,
      itemBuilder: (context, index) => HeroListGroupItem(
        title: Text(projects[index]),
        onPressed: () => Navigator.of(sheetContext).pop(projects[index]),
      ),
    ),
  );
}
```

短内容可用 `HeroSheetDetent.auto`，只露出头尾可用 `HeroSheetDetent.peek`。使用内容测量时返回能按自身内容确定高度的组件，如 `Column(mainAxisSize: MainAxisSize.min, ...)`，让面板负责滚动。

## 菜单和自定义浮层

命令列表用 `HeroMenu<T>`，分组与子菜单用 `HeroMenuGroup<T>`、`HeroSubMenu<T>`。表单选值用 [HeroSelect](forms.md)。任意内容用 `HeroPopover`，它的 `builder` 接收 `(context, sheetController)`，锚定模式下控制器为空。

```dart
Widget projectMenu(ValueChanged<String> onAction) {
  return HeroMenu<String>(
    triggerBuilder: (context, open, focusNode) => HeroButton(
      focusNode: focusNode,
      onPressed: open,
      child: const Text('更多操作'),
    ),
    entries: const [
      HeroMenuItem(value: 'rename', label: '重命名'),
      HeroMenuItem(value: 'archive', label: '归档'),
    ],
    onAction: onAction,
  );
}
```

`HeroMenu` 和 `HeroPopover` 共用三参数触发器，保留传入的焦点节点。展示方式用 `HeroPopoverPresentation.anchored` 或 `.sheet`。

当 `HeroDialog`、`HeroPopover`、`HeroMenu` 或 `HeroSelect` 传入 `isOpen` 时，在 `onOpenChange` 中将请求的布尔值回写到外部状态，避免盲目取反。只需控制初次展开时用 `isDefaultOpen`，省略 `isOpen`。选择值和展开状态分别管理。

## Toast

按[应用入口示例](../SKILL.md)放置 `HeroToastHost`，在其下方调用 `HeroToastHost.of(context).show('已保存', variant: HeroToastVariant.success)`。显示时再用调用处的 context 获取 `HeroToastController`，以保留局部主题。

- 提示找不到宿主时，检查是否使用了创建宿主的外层 context。若仅弹窗内失败，检查宿主是否位于弹窗所属 Navigator 上方。
- 操作按钮同时提供 `actionLabel` 和 `onAction`。传入的字符串 `id` 用于去重，`show` 返回的整数句柄用于 `dismiss(handle)`。设置 `duration: null` 时提供明确的关闭方式。
- 需要长期可见的失败原因时，保留字段错误或页面内的 `HeroAlert`，让用户能在修正时继续阅读。
