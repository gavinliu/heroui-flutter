# 响应式登录页

已有登录页时，按需移植[组合输入框](forms.md)或布局。新建页面时，可以把 [login_page.dart](../assets/login_page.dart) 复制到应用的 `lib/`。页面只依赖 Flutter 与 `heroui`，使用 Material 图标，保留 `pubspec.yaml` 中的 `uses-material-design: true`。接入现有项目时沿用原有路由、认证服务和文案。

## 在独立项目试跑

安装 `heroui` 后，以下内容可作为 `lib/main.dart`。演示只在本地匹配 `demo@example.com` 和 `demo1234`。实际接入时换成应用的认证回调，成功后由 `onSignedIn` 执行跳转。若按[字体说明](components.md)注册了中文字体，在 `main` 中改用 `runApp(loginExample(fontFamily: 'AppSans'))`，两套主题都会使用它。

```dart
import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

import 'login_page.dart';

void main() => runApp(loginExample());

Widget loginExample({String? fontFamily}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: fontFamily),
    darkTheme: ThemeData(brightness: Brightness.dark, fontFamily: fontFamily),
    builder: (context, child) => HeroTheme(
      mode: ThemeMode.system,
      child: HeroToastHost(child: child!),
    ),
    home: Builder(
      builder: (context) => LoginPage(
        signIn: (email, password) async {
          await Future<void>.delayed(const Duration(milliseconds: 600));
          return email == 'demo@example.com' && password == 'demo1234';
        },
        onSignedIn: () => HeroToastHost.of(context).show('登录成功'),
      ),
    ),
  );
}
```

## 适配可用空间

- `SafeArea` 内的 `LayoutBuilder` 读取页面实际可用宽度，在分屏或侧栏中也能切换布局。示例在剩余宽度达到 720 逻辑像素时左右排列标题和表单，两列间距 32，每列最多 420。窄屏改为上下排列。按实际内容调整断点。
- 同一个 `Flex` 切换方向，保持子节点顺序。表单 key、controller、焦点和请求状态放在布局分支外，避免调整窗口大小时丢失输入或重复发起请求。
- 保留 `Scaffold` 默认的键盘避让。用可视高度作为滚动内容的最小高度，空间充足时居中，键盘、错误文案或放大文字挤占空间时允许滚动。避免在高度无界的纵向滚动区内用 `Expanded` 撑满剩余高度。

## 验证组合行为

1. 在窄屏输入邮箱和密码，保持焦点并拉宽窗口，再切回来。确认值、密码遮罩状态和焦点保留，表单宽度受限。
2. 模拟小屏键盘和放大文字，检查出错时输入框、提示和登录按钮都能滚动到可见区域。
3. 分别使用点击和键盘提交。让认证回调暂不完成，用限时 `pump` 检查加载状态和调用次数。再覆盖失败后重试、成功后清空密码以及请求期间离开页面。
4. 先提交空表单，再输入正确凭据。若成功后仍停留在本页，确认清空密码不会再次显示必填错误。示例在校验通过时关闭了纠错期间的自动校验。
5. 在 Web 发布构建中启用辅助功能。登录成功后，在再次聚焦前检查密码输入节点的值是否为空。示例仅在成功后更新密码框的 key，避免浏览器保留上一次输入。切换显隐和调整窗口时保持 key 不变。
6. 在 Web 发布构建中检查明暗两种模式下的中文标题、密码框、登录按钮和结果提示。
