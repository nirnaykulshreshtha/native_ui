package dev.nativeui.native_ui_kit.theme

import android.content.Context
import android.content.res.Configuration
import android.os.Build
import android.provider.Settings
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.ColorScheme
import androidx.compose.material3.ExperimentalMaterial3ExpressiveApi
import androidx.compose.material3.MaterialExpressiveTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.MotionScheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.dynamicDarkColorScheme
import androidx.compose.material3.dynamicLightColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.runtime.remember
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.luminance
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.LayoutDirection
import dev.nativeui.native_ui_kit.bridge.WireAndroidMotionScheme
import dev.nativeui.native_ui_kit.bridge.WireBrightnessOverride
import dev.nativeui.native_ui_kit.bridge.WireColors
import dev.nativeui.native_ui_kit.bridge.WireTextDirection
import dev.nativeui.native_ui_kit.bridge.WireThemeContext

internal val LocalReduceMotion = compositionLocalOf { false }

private fun isReduceMotionEnabled(context: Context): Boolean =
    runCatching {
        Settings.Global.getFloat(
            context.contentResolver,
            Settings.Global.ANIMATOR_DURATION_SCALE,
            1.0f,
        ) == 0f
    }.getOrDefault(false)

@OptIn(ExperimentalMaterial3ExpressiveApi::class)
@Composable
internal fun NativeComposeThemeWrapper(
    theme: WireThemeContext,
    overrideMotionScheme: WireAndroidMotionScheme?,
    overrideUseDynamicColor: Boolean?,
    content: @Composable () -> Unit,
) {
    val context = LocalContext.current
    val isDark = when (theme.brightnessOverride) {
        WireBrightnessOverride.DARK -> true
        WireBrightnessOverride.LIGHT -> false
        WireBrightnessOverride.SYSTEM -> isSystemInDarkTheme()
    }

    val resolvedScheme = resolveColorScheme(context, theme, isDark, overrideUseDynamicColor)

    val layoutDirection = if (theme.textDirection == WireTextDirection.RTL) {
        LayoutDirection.Rtl
    } else {
        LayoutDirection.Ltr
    }

    val density = LocalDensity.current
    val resolvedFontScale = theme.fontScale.toFloat().coerceIn(0.6f, 3.0f)
    val reduceMotion = remember(context) { isReduceMotionEnabled(context) }

    val motionMode = overrideMotionScheme
        ?: theme.androidMotionScheme
        ?: WireAndroidMotionScheme.EXPRESSIVE
    val motionScheme = if (reduceMotion || motionMode == WireAndroidMotionScheme.STANDARD) {
        MotionScheme.standard()
    } else {
        MotionScheme.expressive()
    }

    val useExpressive = theme.androidUseExpressiveTheme ?: true

    CompositionLocalProvider(
        LocalLayoutDirection provides layoutDirection,
        LocalDensity provides Density(density = density.density, fontScale = resolvedFontScale),
        LocalReduceMotion provides reduceMotion,
    ) {
        if (useExpressive) {
            MaterialExpressiveTheme(
                colorScheme = resolvedScheme,
                motionScheme = motionScheme,
                content = content,
            )
        } else {
            MaterialTheme(
                colorScheme = resolvedScheme,
                motionScheme = motionScheme,
                content = content,
            )
        }
    }
}

private fun resolveColorScheme(
    context: Context,
    theme: WireThemeContext,
    isDark: Boolean,
    overrideUseDynamicColor: Boolean?,
): ColorScheme {
    val useDynamic = overrideUseDynamicColor ?: theme.androidUseDynamicColor ?: true
    val base = if (useDynamic && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        if (isDark) dynamicDarkColorScheme(context) else dynamicLightColorScheme(context)
    } else {
        if (isDark) darkColorScheme() else lightColorScheme()
    }
    return applySeedColorOverride(base, theme.androidSeedColorArgb ?: theme.accentColorArgb)
}

/** The scheme's main roles, for Flutter content next to native views. */
internal fun resolveWireColors(context: Context, theme: WireThemeContext): WireColors {
    val night = context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK
    val isDark = when (theme.brightnessOverride) {
        WireBrightnessOverride.DARK -> true
        WireBrightnessOverride.LIGHT -> false
        WireBrightnessOverride.SYSTEM -> night == Configuration.UI_MODE_NIGHT_YES
    }
    val scheme = resolveColorScheme(context, theme, isDark, null)
    fun Color.argb() = toArgb().toLong() and 0xFFFFFFFFL
    return WireColors(
        accent = scheme.primary.argb(),
        onAccent = scheme.onPrimary.argb(),
        accentContainer = scheme.primaryContainer.argb(),
        onAccentContainer = scheme.onPrimaryContainer.argb(),
        background = scheme.surface.argb(),
        groupedBackground = scheme.surface.argb(),
        surface = scheme.surfaceContainer.argb(),
        surfaceVariant = scheme.surfaceContainerHighest.argb(),
        label = scheme.onSurface.argb(),
        secondaryLabel = scheme.onSurfaceVariant.argb(),
        separator = scheme.outlineVariant.argb(),
        error = scheme.error.argb(),
    )
}

private fun applySeedColorOverride(base: ColorScheme, seedArgb: Long?): ColorScheme {
    if (seedArgb == null) return base
    val primary = Color(seedArgb.toInt())
    val onPrimary = if (primary.luminance() > 0.45f) Color.Black else Color.White
    val container = primary.copy(alpha = 0.16f)
    return base.copy(
        primary = primary,
        onPrimary = onPrimary,
        primaryContainer = container,
        onPrimaryContainer = primary,
    )
}
