# ArduCopter and Mission Planner for ESP32-S3

This is a bench port for the OceanLabz dual-USB ESP32-S3 WROOM camera carrier shown in the kit listing. The board exposes the GPIOs in the table. The prototype reuses pins associated with camera functions on this board family, so disconnect the camera ribbon and external kit accessories while power is off. Leave the microSD slot empty. Use the port marked USB-UART for telemetry. The companion hardware definition uses the stock ArduCopter flight modes and MAVLink. The exact WROOM suffix, sensor identities, wiring and firmware build still require verification.

[First USB bench test with MPU6050 and buzzer](bench-test.md)

## Bench wiring

| Function | Reference GPIO | Verify on the hardware |
| --- | --- | --- |
| I²C SDA / SCL | 16 / 15 | MPU6050 address 0x68. BMP280 address 0x76 or 0x77. Confirm pull-ups and 3.3 V logic. |
| Summed PPM | 14 | Confirm 3.3 V-compatible output and what the receiver emits when the transmitter is off. |
| GPS UART1 RX / TX | 17 / 18 | GPS TX connects to RX. GPS RX connects to TX. In ArduPilot this physical UART maps to SERIAL3, whose default protocol is GPS. |
| Mission Planner UART0 RX / TX | 44 / 43 | Use the board's UART bridge or a compatible serial adapter. This definition uses UART0 for MAVLink. |
| Four output assignments | 11, 10, 9, 8 | Verify the frame, output ordering and ESC protocol on the bench with propellers removed. |

The IMU definition assumes ROTATION_NONE. Confirm attitude direction on Mission Planner's HUD and use the correct orientation for the mounted chip. Confirm whether the GNSS module includes a compass. Position-dependent modes should be validated with a healthy position and heading estimate.

## Build the OceanLabz bench target

[Windows build and upload using the persistent ESP-IDF cache](scripts/README.md).

Use ArduPilot commit caa5f0d2725b1f1ccffce2c209bc8199f9502a62 as the reference. In a Linux or WSL checkout, use the upstream build prerequisites and ESP-IDF 5.3 setup. Copy the [hardware definition](libraries/AP_HAL_ESP32/hwdef/esp32s3oceanlabzcam/hwdef.dat) into the same relative path in the upstream checkout, apply [the ESP32 startup and LED patch](patches/esp32-startup-and-leds.patch) with git apply from the upstream checkout, then run the following commands.

```bash
./waf configure
./waf configure --board esp32s3oceanlabzcam
./waf copter
```

On COM15 at 115200, the patched build reaches IMU calibration and can transmit an initial MAVLink heartbeat. The board has not yet sustained telemetry or answered parameter requests during the bench test. The patch also adds onboard LED notifications. Physical LED behavior still needs verification.

## Onboard indicators

The firmware maps the IO2 LED to ArduPilot's single status LED and the GPIO48 addressable RGB LED to ArduPilot's RGB notification patterns. The RGB backend uses RMT transmit channel 0, while the ESP32-S3 PPM input uses RMT receive channel 4. LED polarity and color order still need a check on the board. The ON, TX and RX indicators serve as power and serial activity indicators.

## Mission Planner workflow

A local ArduCopter SITL test received a MAVLink heartbeat and verified that a takeoff and waypoint survived upload and readback. The test used pymavlink. Mission Planner interaction and simulated flight execution are pending.

1. In **Simulation**, select an ArduCopter quad and start SITL. In **Data**, exercise Stabilize, then AltHold, Loiter and RTL. Check the HUD, map and mode transitions.
2. In **Plan**, create a virtual takeoff, nearby waypoints and a return or landing. Write the mission and read it back. Execute in Auto in the simulator and review the telemetry log.
3. On the physical target, connect using the UART0 serial bridge and check for a MAVLink heartbeat, a full parameter download and healthy devices. In **Setup → Mandatory Hardware**, configure the frame, calibrate accelerometer and radio, assign modes, and verify outputs and failsafes.
4. Validate PPM channel mapping and loss detection, then basic pilot-controlled Stabilize. Evaluate AltHold after confirming the barometer estimate. Evaluate Loiter, RTL and Auto only after confirming the GNSS fix, home, heading, and estimator health and reviewing the corresponding simulated behavior.

[ArduPilot ESP32 build instructions](https://github.com/ArduPilot/ardupilot/blob/caa5f0d2725b1f1ccffce2c209bc8199f9502a62/libraries/AP_HAL_ESP32/README.md) · [Mission Planner simulation](https://ardupilot.org/planner/docs/mission-planner-simulation.html) · [Mission Planner setup](https://ardupilot.org/planner/docs/mission-planner-initial-setup.html)
