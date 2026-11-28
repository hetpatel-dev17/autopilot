# Build and upload on Windows

Run from this repository in PowerShell:

```powershell
.\scripts\upload-esp32s3.ps1 -Port COM15
```

Keep Mission Planner disconnected during flashing. The script builds ArduCopter using Waf and ESP-IDF 5.3.4 under Ubuntu 24.04 in WSL, then uses PlatformIO's existing Windows esptool to write the ESP-IDF-generated flash layout over USB-UART. Open Mission Planner on the same port at 115200 after the upload resets the board.

- Use `-BuildOnly` to compile without accessing the board, or `-FlashOnly` to reuse the last successful build.
- Keep the WSL cache at `~/.cache/oceanlabz-autopilot` to reuse the patched upstream source, Python environment, and incremental build. The Windows flash bundle is written to the ignored directory `build/esp32s3`.
- The script uses the existing ESP-IDF 5.3 Xtensa GCC 13.2 toolchain in `/opt/xtensa-esp-elf/bin`. On a different PC, set `AUTOPILOT_COMPILER_BIN` inside WSL to the matching toolchain's bin directory. The first run also needs Git, CMake, Ninja, rsync and Python 3.12 with venv.
- For ESP-FC and other projects that already have a PlatformIO environment, keep using PlatformIO for both steps. The ArduCopter target uses the upstream build system and shares PlatformIO's Windows serial uploader.
