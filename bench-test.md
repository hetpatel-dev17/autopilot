# First USB bench test

Power the OceanLabz board from its USB-UART port. With power off, unplug the camera ribbon and connect only the MPU6050 initially.

```text
OceanLabz ESP32-S3      MPU6050 breakout
3V3 ------------------ VCC (3.3 V-compatible breakout)
GND ------------------ GND
GPIO16 --------------- SDA
GPIO15 --------------- SCL
GND ------------------ AD0 (if exposed, selects 0x68)
```

Leave INT, XDA and XCL open. Use short SDA/SCL wires and pull both lines up to 3.3 V if the breakout lacks onboard pull-ups.

For a **two-pin 5 V active buzzer**, use an NPN transistor such as a 2N2222, checking its pinout. Use the buzzer's rated supply voltage. Keep the ESP32 and buzzer grounds common.

```text
5V ------------------- buzzer (+)
buzzer (-) ----------- NPN collector
GND ------------------ NPN emitter
GPIO4 ----- 1 kΩ ----- NPN base
NPN base -- 10 kΩ ---- GND
```

For a magnetic buzzer, place a flyback diode across it with the cathode at buzzer (+). This output switches DC for an active buzzer. A passive buzzer needs a tone signal, and a three-pin buzzer module needs its own pinout and trigger-level check.

1. Build and flash the current OceanLabz target using the upstream ESP32 upload procedure and the actual serial device. From a configured Linux build with the USB adapter available as /dev/ttyUSB0, run `ESPPORT=/dev/ttyUSB0 ./waf copter --upload`.
2. Close the flash tool or serial monitor. Open Mission Planner, select the Windows COM port for USB-UART, set **115200**, and connect. Verify the heartbeat and full parameter download.
3. Keep the board still at boot, then tilt it gently and verify that the HUD follows roll and pitch. Keep the bench disarmed. Missing flight peripherals can cause pre-arm warnings during this test.
4. Connect the buzzer after checking USB and IMU operation. On a fresh setup the buzzer output defaults to GPIO4, active high. On a previously configured board check `NTF_BUZZ_PIN=4` and `NTF_BUZZ_ON_LVL=1`. The GPIO buzzer can pulse on the gyro-calibration notification.
