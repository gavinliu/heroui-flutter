package dev.heroui;

import android.annotation.TargetApi;
import android.graphics.Paint;
import android.graphics.Typeface;
import android.os.Build;
import android.text.BoringLayout;
import android.text.Layout;
import android.text.StaticLayout;
import android.text.TextDirectionHeuristics;
import android.text.TextPaint;
import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/** Measures text with the same Android layout strategies used by Fabric. */
@TargetApi(Build.VERSION_CODES.M)
final class HeroAndroidParagraphLayout {
    private final MethodChannel channel;

    HeroAndroidParagraphLayout(BinaryMessenger messenger) {
        channel = new MethodChannel(messenger, "dev.heroui/paragraph_layout");
        channel.setMethodCallHandler(this::handleCall);
    }

    void dispose() {
        channel.setMethodCallHandler(null);
    }

    private void handleCall(MethodCall call, MethodChannel.Result result) {
        if (call.method.equals("measureInputLine")) {
            String text = call.argument("text");
            Integer fontSize = call.argument("fontSize");
            if (text == null || fontSize == null || fontSize <= 0) {
                result.error("invalid_arguments", "Expected text and a positive pixel font size", null);
            } else {
                result.success(measureInputLine(text, createPaint(fontSize)));
            }
            return;
        }
        boolean measure = call.method.equals("layoutParagraphs");
        if (!measure && !call.method.equals("wrap")) {
            result.notImplemented();
            return;
        }
        Integer width = call.argument("width");
        Integer fontSize = call.argument("fontSize");
        String language = call.argument("language");
        List<String> paragraphs = call.argument("paragraphs");
        if (width == null || width <= 0 || fontSize == null || fontSize <= 0
                || language == null || paragraphs == null) {
            result.error("invalid_arguments", "Expected paragraphs and positive pixel dimensions", null);
            return;
        }

        TextPaint paint = createPaint(fontSize);
        paint.setTextLocale(Locale.forLanguageTag(language));
        // These flags match the glyph metrics Fabric uses for styled text.
        paint.setSubpixelText(true);
        paint.setLinearText(true);

        boolean rtl = Boolean.TRUE.equals(call.argument("rtl"));
        List<Object> wrapped = new ArrayList<>(paragraphs.size());
        for (String text : paragraphs) {
            StaticLayout.Builder builder = StaticLayout.Builder
                    .obtain(text, 0, text.length(), paint, width)
                    .setIncludePad(true)
                    .setBreakStrategy(Layout.BREAK_STRATEGY_HIGH_QUALITY)
                    .setHyphenationFrequency(Layout.HYPHENATION_FREQUENCY_NONE)
                    .setTextDirection(rtl ? TextDirectionHeuristics.FIRSTSTRONG_RTL
                            : TextDirectionHeuristics.FIRSTSTRONG_LTR);
            if (measure && Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                builder.setUseLineSpacingFromFallbacks(true);
            }
            StaticLayout layout = builder.build();
            StringBuilder lines = new StringBuilder();
            for (int line = 0; line < layout.getLineCount(); line++) {
                if (line > 0) lines.append('\n');
                lines.append(text, layout.getLineStart(line), layout.getLineVisibleEnd(line));
            }
            wrapped.add(measure ? describeLayout(lines.toString(), layout) : lines.toString());
        }
        result.success(wrapped);
    }

    private static Map<String, Object> describeLayout(String text, StaticLayout layout) {
        List<Integer> baselines = new ArrayList<>(layout.getLineCount());
        for (int line = 0; line < layout.getLineCount(); line++) {
            baselines.add(layout.getLineBaseline(line));
        }
        Map<String, Object> result = new HashMap<>();
        result.put("text", text);
        result.put("height", layout.getHeight());
        result.put("baselines", baselines);
        return result;
    }

    private static TextPaint createPaint(int fontSize) {
        TextPaint paint = new TextPaint(Paint.ANTI_ALIAS_FLAG);
        paint.setTypeface(Typeface.create("sans-serif", Typeface.NORMAL));
        paint.setTextSize(fontSize);
        return paint;
    }

    private static int measureInputLine(String text, TextPaint paint) {
        text = text.replace('\n', ' ').replace('\r', ' ');
        BoringLayout.Metrics boring = Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU
                ? BoringLayout.isBoring(text, paint, TextDirectionHeuristics.FIRSTSTRONG_LTR, true, null)
                : BoringLayout.isBoring(text, paint);
        if (boring != null && boring.width >= 0) {
            return BoringLayout.make(text, paint, boring.width, Layout.Alignment.ALIGN_NORMAL,
                    1f, 0f, boring, true).getHeight();
        }
        int width = Math.max(1, (int) Math.ceil(Layout.getDesiredWidth(text, paint)));
        StaticLayout.Builder layout = StaticLayout.Builder.obtain(text, 0, text.length(), paint, width)
                .setIncludePad(true)
                .setMaxLines(1);
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            layout.setUseLineSpacingFromFallbacks(true);
        }
        return layout.build().getHeight();
    }
}
