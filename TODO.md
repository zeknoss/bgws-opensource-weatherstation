# BG Weatherstation Spec List
## Sensors and capabilities
- [x] Pressure Sensor: BMP280 added and working (Phtevenson shield design needed)
- [x] Temperature and Humidity Sensor: DHT22 added and working (Phtevenson shield design needed)
- [x] Wind Gauge: AS5600 added and working, enclosure needed
- [x] OLED Screen: Displays all data correctly
- [ ] Display button: On press the OLED shows data and shuts down in 5 seconds (POC ready, needs clean code)
- [ ] Anemometer: Hall effect sensors sourced, proper enclosure design and magnets needed
- [X] Power Source: 18650 battery with a TP4056 5v buck converter combo all works
- [ ] Power Button: Needs to be soldered between battery and the TP4056
- [ ] BLE Broadcasting: Device has proper BLE capabilities. I need to code some power efficient broadcasting so that sensor data could be reached from vicinity.

## Software

## Enclosure
The enclosure requires a great deal of thought process and design.

### Ideas
- The device must be portable. I'm thinking of taking it with me .
- The device could be a vertical design. Printable pods or a tripod mount option should be viable for a tabletop station.
- A physical toggle for BLE could be beneficial for power consumption.
- The buttons and switches should be underneath the device, or somewhere safe from water access.
