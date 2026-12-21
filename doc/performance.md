# Performance

No benchmarks have been run yet. The budgets in `AGENTS.md` section 13 still need measurements on physical phones.

What the code does to stay fast:

- Unchanged widgets send nothing to native.
- Grouped components are one platform view whatever their item count.
- Animations run natively. No frames cross the bridge.
- Images load off the main thread and use a cache with a size limit.

Checked once: on an Android 14 emulator, closing and reopening the example released the library's native views. The old activities stayed in memory, and a blank Flutter app showed the same.
