package dev.heroui;

import android.content.Context;
import android.os.Build;
import android.view.WindowManager;
import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.EventChannel;
import java.util.function.Consumer;

/** Reports whether the system currently allows window blur. */
final class HeroSheetBackdrop implements EventChannel.StreamHandler {
    private final Context context;
    private final EventChannel channel;
    private WindowManager windowManager;
    private Consumer<Boolean> listener;

    HeroSheetBackdrop(Context context, BinaryMessenger messenger) {
        this.context = context;
        channel = new EventChannel(messenger, "dev.heroui/sheet_backdrop");
        channel.setStreamHandler(this);
    }

    @Override
    public void onListen(Object arguments, EventChannel.EventSink events) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            windowManager = context.getSystemService(WindowManager.class);
            if (windowManager != null) {
                listener = events::success;
                windowManager.addCrossWindowBlurEnabledListener(context.getMainExecutor(), listener);
                return;
            }
        }
        events.success(false);
    }

    @Override
    public void onCancel(Object arguments) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && listener != null) {
            windowManager.removeCrossWindowBlurEnabledListener(listener);
            listener = null;
            windowManager = null;
        }
    }

    void dispose() {
        onCancel(null);
        channel.setStreamHandler(null);
    }
}
