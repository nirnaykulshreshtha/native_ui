package dev.nativeui.native_ui_kit.components

import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import dev.nativeui.native_ui_kit.bridge.*
import java.text.DateFormat
import java.util.Date
import java.util.TimeZone

private const val DAY_MS = 86_400_000L
private const val MINUTE_MS = 60_000L

private fun dayOf(ms: Long): Long = Math.floorDiv(ms, DAY_MS) * DAY_MS
private fun minuteOfDay(ms: Long): Int = (Math.floorMod(ms, DAY_MS) / MINUTE_MS).toInt()

@Composable
private fun DialogButtons(onConfirm: () -> Unit, confirmEnabled: Boolean = true) {
    TextButton(onClick = onConfirm, enabled = confirmEnabled) { Text(stringResource(android.R.string.ok)) }
}

@Composable
private fun CancelButton(onCancel: () -> Unit) {
    TextButton(onClick = onCancel) { Text(stringResource(android.R.string.cancel)) }
}

@OptIn(ExperimentalMaterial3Api::class)
private fun selectable(min: Long, max: Long) = object : SelectableDates {
    override fun isSelectableDate(utcTimeMillis: Long) = utcTimeMillis in dayOf(min)..max
    override fun isSelectableYear(year: Int) = true
}

private fun yearOf(ms: Long): Int =
    java.util.Calendar.getInstance(TimeZone.getTimeZone("UTC")).apply { timeInMillis = ms }.get(java.util.Calendar.YEAR)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun NativeDateContent(config: WireViewConfig, props: WireDateProps, onChange: (Long?, Long?) -> Unit) {
    val years = remember(props.minMs, props.maxMs) { yearOf(props.minMs)..yearOf(props.maxMs) }
    val dates = remember(props.minMs, props.maxMs) { selectable(props.minMs, props.maxMs) }
    val start = props.startMs
    val mode = if (props.display == WireDateDisplay.WHEEL) DisplayMode.Input else DisplayMode.Picker

    if (props.display == WireDateDisplay.COMPACT || props.kind == WireDateKind.DATE_TIME) {
        CompactDate(config, props, years, dates, onChange)
        return
    }
    when (props.kind) {
        WireDateKind.TIME -> {
            val minutes = start?.let(::minuteOfDay) ?: 0
            val state = rememberTimePickerState(minutes / 60, minutes % 60, props.use24Hour)
            LaunchedEffect(minutes) {
                if (state.hour * 60 + state.minute != minutes) {
                    state.hour = minutes / 60
                    state.minute = minutes % 60
                }
            }
            val latest by rememberUpdatedState(start ?: 0L)
            LaunchedEffect(state) {
                snapshotFlow { state.hour * 60 + state.minute }.collect {
                    if (config.enabled && it != minuteOfDay(latest)) onChange(dayOf(latest) + it * MINUTE_MS, null)
                }
            }
            Box(Modifier.shared(config).fillMaxWidth(), contentAlignment = Alignment.Center) {
                if (mode == DisplayMode.Input) TimeInput(state) else TimePicker(state)
            }
        }
        WireDateKind.RANGE -> {
            val state = rememberDateRangePickerState(start, props.endMs, start, years, mode, dates)
            LaunchedEffect(start, props.endMs) {
                if (state.selectedStartDateMillis != start || state.selectedEndDateMillis != props.endMs) {
                    state.setSelection(start, props.endMs)
                }
            }
            val latest by rememberUpdatedState(props)
            LaunchedEffect(state) {
                snapshotFlow { state.selectedStartDateMillis to state.selectedEndDateMillis }.collect { (from, to) ->
                    // Wait until both ends are chosen.
                    if (from != null && to != null && (from != latest.startMs || to != latest.endMs)) onChange(from, to)
                }
            }
            DateRangePicker(
                state,
                Modifier.shared(config).let { if (mode == DisplayMode.Picker) it.height(480.dp) else it },
                title = props.label?.let { { Text(it, Modifier.padding(start = 24.dp, top = 16.dp)) } },
                showModeToggle = false,
            )
        }
        else -> {
            val state = rememberDatePickerState(start?.let(::dayOf), start, years, mode, dates)
            LaunchedEffect(start) {
                val day = start?.let(::dayOf)
                if (state.selectedDateMillis != day) state.selectedDateMillis = day
            }
            val latest by rememberUpdatedState(start)
            LaunchedEffect(state) {
                snapshotFlow { state.selectedDateMillis }.collect {
                    if (it != null && it != latest?.let(::dayOf)) onChange(it, null)
                }
            }
            DatePicker(state, Modifier.shared(config), title = null, headline = null, showModeToggle = false)
        }
    }
}

/** Field that opens the matching Material dialog. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun CompactDate(
    config: WireViewConfig,
    props: WireDateProps,
    years: IntRange,
    dates: SelectableDates,
    onChange: (Long?, Long?) -> Unit,
) {
    var showDate by remember { mutableStateOf(false) }
    var showTime by remember { mutableStateOf(false) }
    // The day chosen first when a time follows.
    var pendingDay by remember { mutableStateOf<Long?>(null) }
    val start = props.startMs
    val locale = LocalConfiguration.current.locales[0]
    val utc = remember { TimeZone.getTimeZone("UTC") }
    fun format(formatter: DateFormat, ms: Long) = formatter.apply { timeZone = utc }.format(Date(ms))
    fun day(ms: Long) = format(DateFormat.getDateInstance(DateFormat.MEDIUM, locale), ms)
    fun time(ms: Long) = if (props.use24Hour) {
        format(java.text.SimpleDateFormat("HH:mm", locale), ms)
    } else {
        format(DateFormat.getTimeInstance(DateFormat.SHORT, locale), ms)
    }
    val text = when {
        start == null -> "–"
        props.kind == WireDateKind.TIME -> time(start)
        props.kind == WireDateKind.DATE_TIME -> "${day(start)}, ${time(start)}"
        props.kind == WireDateKind.RANGE -> "${day(start)} – ${props.endMs?.let(::day).orEmpty()}"
        else -> day(start)
    }
    Row(
        Modifier.shared(config).fillMaxWidth(),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.SpaceBetween,
    ) {
        props.label?.let { Text(it, Modifier.weight(1f), color = MaterialTheme.colorScheme.onSurface) }
        FilledTonalButton(
            onClick = { if (props.kind == WireDateKind.TIME) showTime = true else showDate = true },
            enabled = config.enabled,
        ) { Text(text) }
    }

    if (showDate && props.kind == WireDateKind.RANGE) {
        val state = rememberDateRangePickerState(start, props.endMs, start, years, DisplayMode.Picker, dates)
        DatePickerDialog(
            onDismissRequest = { showDate = false },
            confirmButton = {
                DialogButtons(
                    onConfirm = {
                        showDate = false
                        onChange(state.selectedStartDateMillis, state.selectedEndDateMillis)
                    },
                    confirmEnabled = state.selectedEndDateMillis != null,
                )
            },
            dismissButton = { CancelButton { showDate = false } },
        ) {
            DateRangePicker(
                state,
                Modifier.weight(1f),
                title = {
                    DateRangePickerDefaults.DateRangePickerTitle(
                        state.displayMode, Modifier.padding(start = 24.dp, end = 24.dp, top = 24.dp),
                    )
                },
                showModeToggle = false,
            )
        }
    } else if (showDate) {
        val state = rememberDatePickerState(start?.let(::dayOf), start, years, DisplayMode.Picker, dates)
        DatePickerDialog(
            onDismissRequest = { showDate = false },
            confirmButton = {
                DialogButtons(
                    onConfirm = {
                        showDate = false
                        val chosen = state.selectedDateMillis
                        if (chosen != null && props.kind == WireDateKind.DATE_TIME) {
                            pendingDay = chosen
                            showTime = true
                        } else if (chosen != null) {
                            onChange(chosen, null)
                        }
                    },
                    confirmEnabled = state.selectedDateMillis != null,
                )
            },
            dismissButton = { CancelButton { showDate = false } },
        ) { DatePicker(state) }
    }
    if (showTime) {
        val minutes = start?.let(::minuteOfDay) ?: 0
        val state = rememberTimePickerState(minutes / 60, minutes % 60, props.use24Hour)
        AlertDialog(
            onDismissRequest = { showTime = false },
            confirmButton = {
                DialogButtons(onConfirm = {
                    showTime = false
                    val base = pendingDay ?: dayOf(start ?: 0L)
                    onChange(
                        (base + (state.hour * 60 + state.minute) * MINUTE_MS).coerceIn(props.minMs, props.maxMs),
                        null,
                    )
                    pendingDay = null
                })
            },
            dismissButton = { CancelButton { showTime = false } },
            text = { TimePicker(state) },
        )
    }
}
