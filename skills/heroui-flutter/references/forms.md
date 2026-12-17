# 表单与选择器

## 组合输入框与密码显隐

带标签的常规输入用 `HeroTextField`。需要把图标或按钮放在输入框边界内时，使用 `HeroLabel` 和 `HeroInputGroup`，显式提供编辑器的 `semanticLabel`。[登录页源码](../assets/login_page.dart)中的两个字段可以一起移植。

- **区分装饰和操作**。把装饰图标放在 `leading`，设 `leadingDecorative: true`，避免多出焦点和朗读项。`trailing` 中的显隐按钮保留交互，设置 `trailingDecorative: true` 会屏蔽点击。传入 `trailingConstraints` 会替换默认插槽内边距，按按钮的实际尺寸留出空间。
- **切换密码显隐时**，在 `State` 内保持同一份 controller 和 FocusNode，只切换 `obscureText`。用 `HeroButton(isIconOnly: true, ...)` 同步更新图标和动作名称「显示密码」或「隐藏密码」。关闭自动纠错，提交时保留密码原文，包括首尾空格。
- **处理键盘提交时**，邮箱用 `TextInputAction.next`，在 `onSubmitted` 请求密码框焦点。密码用 `TextInputAction.done`，将 `onSubmitted: (_) => _submit()` 与登录按钮接到同一方法。方法入口检查请求状态并调用 `FormState.validate()`，避免回车和点击重复提交。

验证时分别用 Tab 和键盘「下一步」进入密码框。输入后切换显隐，确认内容保留，按回车或「完成」提交。在请求未完成时再次操作，检查回调次数。

## 把文本和选择纳入同一次提交

`HeroTextField` 已接入 Flutter 的 `Form`，用 `validator` 校验并用 `onSaved` 收集值。`requiredField` 只提供必填标记和语义。`HeroSelect<T>` 没有 `validator` 参数，可由业务状态提供 `errorText`，也可用 `FormField<T>` 统一校验。

下面的表单由父组件通过 `onSave` 接收有效数据。把它放在宽度有界、键盘弹出时可滚动的页面里。

```dart
import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

class ProfileForm extends StatefulWidget {
  const ProfileForm({super.key, required this.onSave});

  final void Function(String name, String role) onSave;

  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  final _form = GlobalKey<FormState>();
  String _name = '';
  String _role = '';

  void _submit() {
    final form = _form.currentState!;
    if (!form.validate()) return;
    form.save();
    widget.onSave(_name, _role);
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: HeroCard(
        title: '个人资料',
        footer: HeroButton(
          fullWidth: true,
          onPressed: _submit,
          child: const Text('保存'),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HeroTextField(
              label: '姓名',
              requiredField: true,
              validator: (v) => (v ?? '').trim().isEmpty ? '请输入姓名' : null,
              onSaved: (v) => _name = v!.trim(),
            ),
            const SizedBox(height: 16),
            FormField<String>(
              validator: (v) => v == null ? '请选择角色' : null,
              onSaved: (v) => _role = v!,
              builder: (field) => HeroSelect<String>(
                label: '角色',
                placeholder: '选择角色',
                requiredField: true,
                options: const [
                  HeroSelectOption('reader', '读者'),
                  HeroSelectOption('editor', '编辑'),
                ],
                value: field.value,
                errorText: field.errorText,
                onChanged: (value) {
                  field.didChange(value);
                  if (field.hasError) field.validate();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

异步保存时在持有请求状态的组件中防止重复提交，传 `isLoading` 给按钮。请求完成后检查 `mounted` 再更新页面或显示通知。服务端错误可以传给文本框的 `errorText`，更正输入时清除该值，否则它会覆盖本地校验。

## 管理选择状态

- 单选使用 `value` 和 `onChanged`。多选使用 `HeroSelect<T>.multiple`、`values` 和 `onChangedMultiple`。为每个 `HeroSelectOption(value, label)` 选稳定且唯一的值，避免把翻译后的标签当作 ID。
- 默认受控。缺少对应回调时无法编辑，只调用回调而不把新值传回组件会让选择看起来没有变化。若值只在控件内部使用，可设置 `uncontrolled: true`，此时传入的值用于初始化。
- 多选回调给出不可修改的 `Set<T>`，由调用方替换旧集合并重建。单选默认选后关闭，多选默认保持展开，可在单个选项设置 `closeOnPress`。

```dart
Widget interestPicker(Set<String> values, ValueChanged<Set<String>> update) {
  return HeroSelect<String>.multiple(
    label: '兴趣',
    placeholder: '选择兴趣',
    options: const [
      HeroSelectOption('design', '设计'),
      HeroSelectOption('coding', '编程'),
    ],
    values: values,
    onChangedMultiple: update,
  );
}
```

在 `State` 中可用 `interestPicker(interests, (next) => setState(() => interests = next))`。不要在 `build` 内重新初始化 `interests`。

## 选择展示方式

默认的 `HeroSelectPresentation.adaptive` 在 Android 和 iOS 使用底部面板，桌面使用锚定弹层。Web 在宽度小于 600 逻辑像素且检测到触摸输入或触摸能力时使用底部面板，其余情况使用锚定弹层。

需要固定时用 `HeroSelectPresentation.popover` 或 `.bottomSheet`。对话框用优先级更高的 `useDialog: true`，枚举中没有 `.dialog`。锚定弹层默认按内容定宽，`popoverWidthMode: HeroPopoverWidth.trigger` 跟随触发器宽度，`popoverWidth` 指定固定宽度。自定义 `triggerBuilder` 时接收 `(context, open, focusNode, valueLabel)`，将可空的 `open` 和焦点传给触发器。

## 其他输入

| 需求 | 选择和约束 |
| --- | --- |
| 单行或多行 | `HeroTextField` 的 `controller` 和 `initialValue` 二选一或都省略。多行用 `HeroTextArea`。外部创建的 controller 和 FocusNode 由创建方释放。 |
| 自定义字段布局 | 用 `HeroLabel`、`HeroInput`、`HeroDescription`、`HeroFieldError` 自行布局，避免重复展示编辑器已有的错误信息。 |
| 搜索 | `HeroSearchField` 的 `controller`、`value`、`initialValue` 最多传一个。受控时用 `onChanged` 回写，包括清空操作。 |
| 验证码 | `HeroInputOtp` 使用 `length`、`onChanged` 和 `onComplete`。主动填入时若需触发过滤与回调，使用 `HeroInputOtpState.setValue`。 |
| 复选、开关和单选组 | `HeroCheckbox` 和 `HeroSwitch` 传 `value`、`onChanged`。带说明的整行用 `HeroControlField`，显示错误时同时传 `invalid: true` 和 `errorText`。把同类型的 `HeroRadio<T>` 放入 `HeroRadioGroup<T>` 的 `child` 中。 |
| 数值 | `HeroSlider` 使用 `value`，`HeroRangeSlider` 使用 `values: RangeValues(...)`。用 `onChanged` 更新拖动值，`onChangeEnd` 处理结束动作。 |
