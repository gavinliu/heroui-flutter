package dev.heroui;

import android.annotation.TargetApi;
import android.app.Activity;
import android.graphics.Rect;
import android.os.Build;
import android.view.ActionMode;
import android.view.Menu;
import android.view.MenuItem;
import android.view.View;
import android.view.autofill.AutofillManager;
import io.flutter.embedding.android.FlutterView;
import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** Renders the OTP editor's actions in the Android floating toolbar. */
@TargetApi(Build.VERSION_CODES.M)
final class HeroAndroidTextMenu {
    private final MethodChannel channel;
    private Activity activity;
    private Toolbar toolbar;

    HeroAndroidTextMenu(BinaryMessenger messenger) {
        channel = new MethodChannel(messenger, "dev.heroui/android_text_menu");
        channel.setMethodCallHandler(this::handleCall);
    }

    void setActivity(Activity activity) {
        if (this.activity != activity && toolbar != null) toolbar.mode.finish();
        this.activity = activity;
    }

    void dispose() {
        setActivity(null);
        channel.setMethodCallHandler(null);
    }

    private void handleCall(MethodCall call, MethodChannel.Result result) {
        if (call.method.equals("hide")) {
            int id = call.argument("id");
            if (toolbar != null && toolbar.id == id) toolbar.mode.finish();
            result.success(null);
            return;
        }
        if (!call.method.equals("show")) {
            result.notImplemented();
            return;
        }
        if (activity == null) {
            result.success(false);
            return;
        }

        View focused = activity.getCurrentFocus();
        View host = focused instanceof FlutterView
                ? focused
                : activity.findViewById(android.R.id.content);
        if (host == null || !host.isAttachedToWindow()) {
            result.success(false);
            return;
        }
        int id = call.argument("id");
        List<Number> coords = call.argument("bounds");
        float density = host.getResources().getDisplayMetrics().density;
        Rect rect = new Rect(
                (int) Math.floor(coords.get(0).doubleValue() * density),
                (int) Math.floor(coords.get(1).doubleValue() * density),
                (int) Math.ceil(coords.get(2).doubleValue() * density),
                (int) Math.ceil(coords.get(3).doubleValue() * density));
        List<Map<String, String>> items = call.argument("items");
        boolean autofill = Boolean.TRUE.equals(call.argument("autofill")) && canAutofill();
        if (toolbar != null && toolbar.id == id) {
            toolbar.update(rect, items, autofill);
            result.success(true);
            return;
        }
        if (toolbar != null) toolbar.mode.finish();
        Toolbar next = new Toolbar(id, rect, items, autofill);
        next.mode = host.startActionMode(next, ActionMode.TYPE_FLOATING);
        if (next.mode != null) toolbar = next;
        result.success(next.mode != null);
    }

    private boolean canAutofill() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false;
        AutofillManager manager = activity.getSystemService(AutofillManager.class);
        return manager != null && manager.isEnabled();
    }

    private final class Toolbar extends ActionMode.Callback2 {
        private static final int AUTOFILL_ITEM = 0;
        final int id;
        ActionMode mode;
        private Rect bounds;
        private List<Map<String, String>> items;
        private boolean autofill;

        Toolbar(int id, Rect bounds, List<Map<String, String>> items, boolean autofill) {
            this.id = id;
            this.bounds = bounds;
            this.items = items;
            this.autofill = autofill;
        }

        void update(Rect bounds, List<Map<String, String>> items, boolean autofill) {
            boolean moved = !this.bounds.equals(bounds);
            boolean changed = !this.items.equals(items) || this.autofill != autofill;
            this.bounds = bounds;
            this.items = items;
            this.autofill = autofill;
            if (changed) mode.invalidate();
            if (moved) mode.invalidateContentRect();
        }

        @Override
        public boolean onCreateActionMode(ActionMode mode, Menu menu) {
            populate(menu);
            return menu.hasVisibleItems();
        }

        @Override
        public boolean onPrepareActionMode(ActionMode mode, Menu menu) {
            menu.clear();
            populate(menu);
            return true;
        }

        private void populate(Menu menu) {
            for (int index = 0; index < items.size(); index++) {
                Map<String, String> item = items.get(index);
                String type = item.get("type");
                int itemId = index + 1;
                switch (type) {
                    case "cut":
                        menu.add(Menu.NONE, itemId, 4, android.R.string.cut)
                                .setShowAsAction(MenuItem.SHOW_AS_ACTION_ALWAYS);
                        break;
                    case "copy":
                        menu.add(Menu.NONE, itemId, 5, android.R.string.copy)
                                .setShowAsAction(MenuItem.SHOW_AS_ACTION_ALWAYS);
                        break;
                    case "paste":
                        menu.add(Menu.NONE, itemId, 6, android.R.string.paste)
                                .setShowAsAction(MenuItem.SHOW_AS_ACTION_ALWAYS);
                        break;
                    case "share":
                        menu.add(Menu.NONE, itemId, 7, item.get("label"))
                                .setShowAsAction(MenuItem.SHOW_AS_ACTION_IF_ROOM);
                        break;
                    case "selectAll":
                        menu.add(Menu.NONE, itemId, 8, android.R.string.selectAll)
                                .setShowAsAction(MenuItem.SHOW_AS_ACTION_IF_ROOM);
                        break;
                    default:
                        menu.add(Menu.NONE, itemId, 100 + index, item.get("label"))
                                .setShowAsAction(MenuItem.SHOW_AS_ACTION_NEVER);
                }
            }
            if (autofill) {
                menu.add(Menu.NONE, AUTOFILL_ITEM, 10, android.R.string.autofill)
                        .setShowAsAction(MenuItem.SHOW_AS_ACTION_NEVER);
            }
        }

        @Override
        public void onGetContentRect(ActionMode mode, View view, Rect outRect) {
            outRect.set(bounds);
        }

        @Override
        public boolean onActionItemClicked(ActionMode mode, MenuItem item) {
            int index = item.getItemId();
            String action = index == AUTOFILL_ITEM
                    ? "autofill"
                    : items.get(index - 1).get("id");
            Map<String, Object> arguments = new HashMap<>();
            arguments.put("id", id);
            arguments.put("item", action);
            channel.invokeMethod("action", arguments);
            return true;
        }

        @Override
        public void onDestroyActionMode(ActionMode mode) {
            if (toolbar == this) {
                toolbar = null;
                channel.invokeMethod("dismissed", Collections.singletonMap("id", id));
            }
        }
    }
}
