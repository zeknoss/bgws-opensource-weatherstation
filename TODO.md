# BG Weatherstation

BG Weatherstation is a DIY project by moi. It can measure wind speed, wind direction, humidity, atmospheric pressure and temperature.

Runs on a single 18650 battery, it features an OLED screen that shows all the data along with battery level.

You can use the companion app to connect and monitor the meteorology data in real time (currently 5s interval)

You can put it on a desk or hook it up to a tripod for better stability against wind.

### Sensors and capabilities
- [x] Pressure Sensor: BMP280
- [x] Temperature and Humidity Sensor: AHTX0
- [x] Wind Gauge: AS5600
- [x] OLED Screen: Displays all sensor data and battery level
- [X] Display button: On press the OLED shows data and shuts down in 10 seconds
- [X] Anemometer: US1881 Hall effect sensor and two magnets
- [X] Power Source: 18650 battery with a TP4056 5v buck converter combo
- [X] Power Button: Turns on and off the machine
- [X] BLE Broadcasting: Device has proper BLE capabilities and advertises all the sensor data

## How to Build

### 

- Raspberry Pi Pico 2w (1pcs)
- M4 x 12mm stainless steel screws (4pcs)
- M4 x 18mm stainless steel screws (4pcs)
- M2.5 x 10mm screws (3pcs)
- M2.5 x 6mm screws (4pcs)
- M3 x 8mm screws (4pcs)
- BMP280+AHTX0 Combo Sensor (1pcs)
- US1881 Hall Effect Sensor (1pcs)
- 5mm x 2mm Neodium Magnets (2pcs)
- AS5600 Magnetic Angle Sensor (1pcs)
- 608ZZ Sealed Metal Bearings (2pcs)
- SSD1306 128x64 Oled Screen (1pcs)
- M2 3mm screws (2pcs)
- Transparent acrylic screen protector (1pcs)
- IP65+ stainless steel push button - screen toggle (1pcs)
- IP65+ stainless steel latching button - on-off button  (1pcs)
- TP4056 + booster combo (1pcs)
- 18650 battery (1pcs)
- IP65+ Type-C port (1pcs)
- A few centimeters of TPU (or any other material with 1.6-1.75mm diameter of your choice) for wind vane gasket
- Cables: multiple colors recommended for easier montage (could be jumpers for breadboard or regular AWG24-AWG28 range cables for direct solder)

**Note:** A 3d Printer or a 3d print service is required for this project.

**Note 2:** You could print all the parts in same color but I find printing some of them in other colors aesthetically more pleasing

## Steps to Build

Download the .stl files and print the .stl files with the amount written in their name.

- 

## Notes

- When starting up the device, remember to point the tip of the wind vane to North. The device will zero its location and calculate the wind direction using the initial angle offset.