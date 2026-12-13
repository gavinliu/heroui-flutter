package dev.heroui.heroui_example

import android.app.AlertDialog
import android.content.res.Configuration
import android.graphics.Paint
import android.graphics.Typeface
import android.icu.text.MeasureFormat
import android.icu.text.NumberFormat
import android.icu.util.Currency
import android.icu.util.Measure
import android.icu.util.MeasureUnit
import android.os.Build
import android.os.Bundle
import android.text.Layout
import android.text.SpannableString
import android.text.StaticLayout
import android.text.TextDirectionHeuristics
import android.text.TextPaint
import android.text.TextUtils
import android.text.style.MetricAffectingSpan
import android.view.View
import android.view.WindowInsets
import android.view.WindowInsetsAnimation
import android.view.animation.AccelerateInterpolator
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.Locale
import kotlin.math.ceil

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            splashScreen.setOnExitAnimationListener { splash ->
                splash.animate()
                    .alpha(0f)
                    .setDuration(300L)
                    .setInterpolator(AccelerateInterpolator())
                    .withEndAction { splash.remove() }
                    .start()
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "dev.heroui.example/presentation_accessibility",
        ).setMethodCallHandler { call, result ->
            if (call.method == "androidStackTransitions") {
                result.success(
                    mapOf(
                        "modern" to (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU),
                        "bottomSlideMillis" to resources.getInteger(android.R.integer.config_mediumAnimTime),
                    ),
                )
            } else {
                result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "dev.heroui.example/system_alert",
        ).setMethodCallHandler { call, result ->
            if (call.method != "show") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val title = call.argument<String>("title")
            val message = call.argument<String>("message")
            if (title == null || isFinishing || isDestroyed) {
                result.success(false)
                return@setMethodCallHandler
            }
            val night = resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK
            val theme = if (night == Configuration.UI_MODE_NIGHT_YES) {
                android.R.style.Theme_Material_Dialog_Alert
            } else {
                android.R.style.Theme_Material_Light_Dialog_Alert
            }
            AlertDialog.Builder(this, theme)
                .setTitle(title)
                // React Native passes an empty body for title-only Android alerts.
                .setMessage(message ?: "")
                .setCancelable(false)
                .setPositiveButton("OK", null)
                .show()
            result.success(true)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            MethodChannel(
                flutterEngine.dartExecutor.binaryMessenger,
                "dev.heroui.example/slider_number_format",
            ).setMethodCallHandler(::formatSliderValues)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val titleTypeface by lazy {
                val asset = FlutterInjector.instance().flutterLoader()
                    .getLookupKeyForAsset("assets/fonts/Inter_600SemiBold.ttf")
                Typeface.createFromAsset(assets, asset)
            }
            MethodChannel(
                flutterEngine.dartExecutor.binaryMessenger,
                "dev.heroui.example/paragraph_layout",
            ).setMethodCallHandler { call, result ->
                when (call.method) {
                    "layoutTitle" -> layoutNavigationTitle(call, result, titleTypeface)
                    else -> result.notImplemented()
                }
            }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val messenger = flutterEngine.dartExecutor.binaryMessenger
            val channel = MethodChannel(
                messenger,
                "dev.heroui.example/input_keyboard",
            )
            val insets = MethodChannel(messenger, "dev.heroui.example/keyboard_insets")
            val decor = window.decorView
            decor.setWindowInsetsAnimationCallback(InputKeyboardAnimation(decor, channel, insets))
        }
    }
}

@android.annotation.TargetApi(Build.VERSION_CODES.M)
private fun layoutNavigationTitle(
    call: MethodCall,
    result: MethodChannel.Result,
    typeface: Typeface,
) {
    val title = call.argument<String>("text")
    val maxWidth = call.argument<Int>("width")
    val fontSize = call.argument<Int>("fontSize")
    val language = call.argument<String>("language")
    if (title.isNullOrEmpty() || maxWidth == null || maxWidth <= 0 ||
        fontSize == null || fontSize <= 0 || language == null
    ) {
        result.success(null)
        return
    }
    val paint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
        textSize = fontSize.toFloat()
        textLocale = Locale.forLanguageTag(language)
    }
    val styledTitle = SpannableString(title)
    // Fabric applies Inter on a span. Android measures its ellipsis with the
    // base paint, then draws it with the span's font inside the title's bounds.
    styledTitle.setSpan(object : MetricAffectingSpan() {
        override fun updateMeasureState(paint: TextPaint) {
            paint.typeface = typeface
            paint.isSubpixelText = true
            paint.isLinearText = true
        }

        override fun updateDrawState(paint: TextPaint) = updateMeasureState(paint)
    }, 0, title.length, SpannableString.SPAN_EXCLUSIVE_EXCLUSIVE)
    val width = ceil(Layout.getDesiredWidth(styledTitle, paint).toDouble())
        .toInt().coerceIn(1, maxWidth)
    val direction = if (call.argument<Boolean>("rtl") == true) {
        TextDirectionHeuristics.FIRSTSTRONG_RTL
    } else {
        TextDirectionHeuristics.FIRSTSTRONG_LTR
    }
    val builder = StaticLayout.Builder.obtain(styledTitle, 0, title.length, paint, width)
        .setMaxLines(1)
        .setEllipsize(TextUtils.TruncateAt.END)
        .setBreakStrategy(Layout.BREAK_STRATEGY_HIGH_QUALITY)
        .setHyphenationFrequency(Layout.HYPHENATION_FREQUENCY_NONE)
        .setTextDirection(direction)
        .setIncludePad(true)
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
        builder.setUseLineSpacingFromFallbacks(true)
    }
    val layout = builder.build()
    val visibleTitle = if (layout.getEllipsisCount(0) > 0) {
        title.take(layout.getEllipsisStart(0)) + "…"
    } else {
        title
    }
    result.success(
        mapOf(
            "text" to visibleTitle,
            "width" to layout.width,
            "height" to layout.height,
            "baseline" to layout.getLineBaseline(0),
            "rtl" to (layout.getParagraphDirection(0) == Layout.DIR_RIGHT_TO_LEFT),
        ),
    )
}

@android.annotation.TargetApi(Build.VERSION_CODES.N)
private fun formatSliderValues(call: MethodCall, result: MethodChannel.Result) {
    if (call.method != "format") {
        result.notImplemented()
        return
    }
    val values = call.argument<List<Number>>("values")
    val localeTag = call.argument<String>("locale")
    if (values == null || localeTag == null) {
        result.error("invalid_arguments", "Expected values and a locale", null)
        return
    }
    val locale = Locale.forLanguageTag(localeTag)
    val labels = when (call.argument<String>("format")) {
        "percent" -> {
            val formatter = NumberFormat.getPercentInstance(locale)
            values.map { formatter.format(it.toDouble()) }
        }
        "currency" -> {
            val formatter = NumberFormat.getCurrencyInstance(locale).apply {
                currency = Currency.getInstance("USD")
                minimumFractionDigits = 2
                maximumFractionDigits = 2
            }
            values.map { formatter.format(it.toDouble()) }
        }
        "celsius" -> {
            val number = NumberFormat.getNumberInstance(locale).apply {
                maximumFractionDigits = 1
            }
            val formatter = MeasureFormat.getInstance(locale, MeasureFormat.FormatWidth.SHORT, number)
            values.map { formatter.format(Measure(it, MeasureUnit.CELSIUS)) }
        }
        else -> {
            result.notImplemented()
            return
        }
    }
    result.success(labels)
}

@android.annotation.TargetApi(Build.VERSION_CODES.R)
private class InputKeyboardAnimation(
    private val view: View,
    private val channel: MethodChannel,
    private val insetsChannel: MethodChannel,
) : WindowInsetsAnimation.Callback(WindowInsetsAnimation.Callback.DISPATCH_MODE_CONTINUE_ON_SUBTREE) {
    private var visible = false
    private var keyboardAnimation: WindowInsetsAnimation? = null
    private var fullInset = 0

    override fun onPrepare(animation: WindowInsetsAnimation) {
        if (isKeyboard(animation)) {
            keyboardAnimation = animation
            val inset = view.rootWindowInsets?.getInsets(WindowInsets.Type.ime())?.bottom ?: 0
            fullInset = inset
            publishInsets(inset)
            if (!visible) {
                channel.invokeMethod("visibility", false)
            }
        }
    }

    override fun onStart(
        animation: WindowInsetsAnimation,
        bounds: WindowInsetsAnimation.Bounds,
    ): WindowInsetsAnimation.Bounds {
        if (animation === keyboardAnimation) {
            fullInset = maxOf(fullInset, bounds.upperBound.bottom)
        }
        if (isKeyboard(animation) && visible && !isKeyboardVisible()) {
            visible = false
            channel.invokeMethod("visibility", false)
        }
        return bounds
    }

    override fun onProgress(
        insets: WindowInsets,
        runningAnimations: MutableList<WindowInsetsAnimation>,
    ): WindowInsets {
        if (keyboardAnimation in runningAnimations) {
            publishInsets(insets.getInsets(WindowInsets.Type.ime()).bottom)
        }
        return insets
    }

    override fun onEnd(animation: WindowInsetsAnimation) {
        if (animation === keyboardAnimation) {
            keyboardAnimation = null
            insetsChannel.invokeMethod("animationFrame", null)
        }
        if (isKeyboard(animation)) {
            visible = isKeyboardVisible()
            channel.invokeMethod("visibility", visible)
        }
    }

    private fun publishInsets(inset: Int) {
        val density = view.resources.displayMetrics.density.toDouble()
        insetsChannel.invokeMethod("animationFrame", listOf(inset / density, fullInset / density))
    }

    private fun isKeyboard(animation: WindowInsetsAnimation): Boolean =
        (animation.typeMask and WindowInsets.Type.ime()) != 0

    private fun isKeyboardVisible(): Boolean =
        view.rootWindowInsets?.isVisible(WindowInsets.Type.ime()) == true
}
