package dev.heroui;

import android.annotation.TargetApi;
import android.app.Activity;
import android.os.Build;
import android.view.View;
import android.view.ViewGroup;
import android.view.WindowInsets;
import android.view.WindowInsetsAnimation;
import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.embedding.engine.plugins.activity.ActivityAware;
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding;
import io.flutter.plugin.common.MethodChannel;

/** Reports the destination inset before Android starts opening the keyboard. */
public final class HeroKeyboardPlugin implements FlutterPlugin, ActivityAware {
    private MethodChannel channel;
    private Activity activity;
    private View observer;
    private HeroAndroidTextMenu textMenu;
    private HeroAndroidParagraphLayout paragraphLayout;
    private HeroSheetBackdrop sheetBackdrop;

    @Override
    public void onAttachedToEngine(FlutterPluginBinding binding) {
        channel = new MethodChannel(binding.getBinaryMessenger(), "dev.heroui/sheet_keyboard");
        sheetBackdrop = new HeroSheetBackdrop(
                binding.getApplicationContext(), binding.getBinaryMessenger());
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            textMenu = new HeroAndroidTextMenu(binding.getBinaryMessenger());
            paragraphLayout = new HeroAndroidParagraphLayout(binding.getBinaryMessenger());
        }
    }

    @Override
    public void onDetachedFromEngine(FlutterPluginBinding binding) {
        detachObserver();
        if (textMenu != null) textMenu.dispose();
        textMenu = null;
        if (paragraphLayout != null) paragraphLayout.dispose();
        paragraphLayout = null;
        sheetBackdrop.dispose();
        sheetBackdrop = null;
        channel = null;
    }

    @Override
    public void onAttachedToActivity(ActivityPluginBinding binding) {
        Activity host = binding.getActivity();
        activity = host;
        if (textMenu != null) textMenu.setActivity(host);
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            // FlutterActivity installs its content after attaching plugins.
            host.getWindow().getDecorView().post(() -> {
                if (activity == host && observer == null) attachObserver(host);
            });
        }
    }

    @Override
    public void onDetachedFromActivityForConfigChanges() {
        detachObserver();
    }

    @Override
    public void onReattachedToActivityForConfigChanges(ActivityPluginBinding binding) {
        onAttachedToActivity(binding);
    }

    @Override
    public void onDetachedFromActivity() {
        detachObserver();
    }

    @TargetApi(Build.VERSION_CODES.R)
    private void attachObserver(Activity activity) {
        ViewGroup content = activity.findViewById(android.R.id.content);
        if (content == null) return;

        View view = new View(activity);
        view.setImportantForAccessibility(View.IMPORTANT_FOR_ACCESSIBILITY_NO);
        // A separate child preserves listeners on the decor and Flutter views.
        view.setWindowInsetsAnimationCallback(new WindowInsetsAnimation.Callback(
                WindowInsetsAnimation.Callback.DISPATCH_MODE_CONTINUE_ON_SUBTREE) {
            private WindowInsetsAnimation keyboardAnimation;
            private int startingInset;

            @Override
            public void onPrepare(WindowInsetsAnimation animation) {
                if (isKeyboard(animation)) {
                    keyboardAnimation = animation;
                    startingInset = keyboardInset(view);
                }
            }

            @Override
            public WindowInsetsAnimation.Bounds onStart(
                    WindowInsetsAnimation animation, WindowInsetsAnimation.Bounds bounds) {
                if (animation == keyboardAnimation) {
                    int target = keyboardInset(view);
                    double density = view.getResources().getDisplayMetrics().density;
                    publish(target > startingInset ? target / density : null);
                }
                return bounds;
            }

            @Override
            public WindowInsets onProgress(
                    WindowInsets insets, java.util.List<WindowInsetsAnimation> animations) {
                return insets;
            }

            @Override
            public void onEnd(WindowInsetsAnimation animation) {
                if (animation == keyboardAnimation) {
                    keyboardAnimation = null;
                    publish(null);
                }
            }
        });
        content.addView(view, 0, new ViewGroup.LayoutParams(0, 0));
        observer = view;
    }

    private void detachObserver() {
        activity = null;
        if (textMenu != null) textMenu.setActivity(null);
        if (observer != null) {
            if (observer.getParent() instanceof ViewGroup) {
                ((ViewGroup) observer.getParent()).removeView(observer);
            }
            observer = null;
            publish(null);
        }
    }

    @TargetApi(Build.VERSION_CODES.R)
    private static boolean isKeyboard(WindowInsetsAnimation animation) {
        return (animation.getTypeMask() & WindowInsets.Type.ime()) != 0;
    }

    @TargetApi(Build.VERSION_CODES.R)
    private static int keyboardInset(View view) {
        WindowInsets insets = view.getRootWindowInsets();
        return insets == null ? 0 : insets.getInsets(WindowInsets.Type.ime()).bottom;
    }

    private void publish(Double targetInset) {
        if (channel != null) channel.invokeMethod("openingInset", targetInset);
    }
}
