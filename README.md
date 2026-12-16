# BG Weatherstation

![alt text](docs/bgws-open-source-weatherstation.jpg)

[BG Weatherstation](https://www.printables.com/model/1961409-bgws-open-source-portable-weatherstation) is a DIY project by moi. It can measure wind speed, wind direction, humidity, atmospheric pressure and temperature.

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

### BOM

- Raspberry Pi Pico 2w (1pcs)
- M4 x 12mm stainless steel screws (4 + 1 pcs)
- M4 x 16mm stainless steel screws (3pcs)
- M2.5 x 10mm screws (3pcs)
- M2.5 x 6mm screws (4pcs)
- M3 x 8mm screws (4pcs)
- M3 x 12mm screw (1pcs)
- BMP280+AHT20 Combo Sensor (1pcs)
- US1881 Hall Effect Sensor (1pcs)
- 5mm x 2mm Neodium Magnets (2pcs)
- AS5600 Magnetic Angle Sensor (1pcs)
- 608ZZ Sealed Metal Bearings (2pcs)
- SSD1306 128x64 Oled Screen (1pcs)
- M2 3mm screws (2pcs)
- Transparent acrylic screen protector (you can download a sample file [here](docs/screen.pdf) (1pcs)
- IP65+ stainless steel 12mm push button - screen toggle (1pcs)
- IP65+ stainless steel 12mm latching button - on-off button  (1pcs)
- TP4056 + booster combo (1pcs)
- 18650 battery (1pcs)
- IP65+ Type-C port (1pcs)
- Micro USB cable (or Type-C depending on your Pico 2W model) (1pcs)
- A few centimeters of TPU (or any other material with 1.6-1.75mm diameter of your choice) for wind vane gasket
- Cables: multiple colors recommended for easier montage (could be jumpers for breadboard or regular AWG24-AWG28 range cables for direct solder)

**Note:** A 3d Printer or a 3d print service is required for this project.
**Note 2:** The BOM might have changed or I might have forgotten the actual numbers of screws, etc. Forgive me for my tardiness :) I need B12!

## Steps to Build

### Step 1: Printing the Parts

Download the .stl files and print them with the quantity written in their name.

I used PETG material as it's cheap, easy to print and replace during prototyping. But for you, it might sense to choose ASA or ABS, since this device is designed for outdoors.

I used 25% gyroid infills and at least 3 walls. You can find out more in the `.3mf` file.

**Note:** You could print all the parts in same color but I find printing some of them in other colors aesthetically more pleasing.

### Step 2: Flashing the firmware

- Download the `bg-weatherstation.ino` file from the repository and open its folder in Arduino IDE (or VsCode if you choose to).

- Choose the `Raspberry Pi Pico/RP2040/2350 core by Earle F. Philhower, III`. If you don't have it, you need to install it from the list.

- Install the following list of libraries from Library Manager tab:
  - Adafruit AHTX0
  - Adafruit BMP280
  - Adafruit AS5600
  - Adafruit GFX
  - Adafruit SSD1306

- Configure the Pico according to the following screenshot. The lowest clock we can go is 120mhz due to the BLE requirement

- **Attention:** You can change the pins you want to use by adjusting the values of definitions in the sketch file. But if you want to play safe, you can leave them as they are. But beware: if you change the SPL/SDA pins, you must watch out for SPI0 and SPI1. My configuration uses GPIO14 and GPIO15 which are bound to SPI1 and SCL1. Thus my code uses `Wire1` as the reference during sensor initialization. If you choose SPI0/SCL0 then you must use `Wire`.

![Pico config](docs/pico-hardware-config.png)

- While pressing down the `BOOTSEL` button, plug the Pico into the USB port

- Click `Upload` button

- After the flashing is complete and you see a notification like "Raspberry Pi Pico 2w connected", you can unplug the Pico from your computer

### Step 3: Assembly

![All parts overall](docs/all-parts-overall.jpg)

**Note:** Some of the designs might be altered after the documentation pictures were taken.

#### 3.A. The Wind Vane

1. Push the gasket (I used TPU string) into the channel

![Gasket application](docs/wind-vane-platform-gasket.jpg)

2. Align the platform with the screw holes on the station body surface
3. Tighten 4 M4 screws to mount the platform to the body
4. Push the specialized magnet that comes with the AS5600 to the small slot on the cap leg
5. Push the 608ZZ roller to the cap leg

![The wind vane cap should look like this](docs/wind-vane-cap-assembly.jpg)

6. Screw the wind vane arrow and tail with an M2.5 screw and a nut
7. Screw the assembled arrow to the wind vane cap

![The wind vane assembly should look like this](docs/wind-vane-final-assembly.jpg)

#### 3.B. Anemometer and Atmospheric Sensors

Anemometer will be a bit more complicated to assemble because not only the hall-effect sensor is on it, but also the Stevenson shield and atmospheric sensor is right under it.

- Prepare 3 long colored data cables, 2 long and 2 short power cables (negative and positive) by measuring distance between sensors and the Pico 2W
- Screw the BMP280+AHT20 Combo module to one of the holes inside the Stevenson shield
- Run the long cables through the leg with channel

![The wires go thru the channel](docs/anemometer-cables-thru-channel.jpg)

- Solder the short cables to the sensor side's end (positive to positive, negative to negative). We'll route those shorter cables back to the hall-effect sensor

![](docs/atmospheric-sensor-wiring.jpg)

As you can see in the image above, we route the shorter cables (red and black) from VDD and GND pins back to the channel and into the hole that leads to the surface where the hall-effect sensor will be placed

![](docs/anemometer-sensor-wiring.jpg)

- I used a highly adhesive heat resistant double sided silicon band to stick the hall-effect sensor. Remember to put the sensor on the same circular path as the cable hole. The sensor must be aligned with the magnets to latch on and off. The side with text must look up.

- Screw the legs into the anemometer / Stevenson shield using the M4 screws. The 16mm length ones go to the legs without channels and 12mm length one goes to the one with channel

- Solder the wires to the hall-effect sensor. Left: positive, middle: ground, right: data

- You can now attach the anemometer/atmo-sensor part to the body

**Note:** I suggest you to wait to mount the anemometer rotor until all the electronics in the main enclosure are assembled since it will be harder for you to work on a device that turns around all the time.

#### 3.D. Main Enclosure (Body)

You can see the overall wiring diagram of the device. Since I was building this device for the first time, I choose to use jumper wires and a half-size breadboard. But you can directly solder the components.

![BGWS Wiring Diagram](docs/bgws-wiring-diagram.svg)

I used a 11mm Type-C female terminal with gasket and cap for charging port. It's good for water insulation and makes it easier to create a port on the body.

![Type-C female terminal for charging](docs/type-c-terminal.webp)

The wiring diagram should be enough to understand which connects where. But I'd like to pass a few notes.

1. Put the On/Off switch between TP4056's V0+ and the USB cable
2. **Important:** Remember to adjust the output voltage of the booster to 5V (± .2v) and test it with a avometer
3. **Important:** Remember to solder the polarity of the cable correctly or you can kill your Pico
4. I repurposed a two-wire Micro USB cable by cutting the USB-A side and soldering it to the TP4056's VO+ and VO- pads. I suggest you do the same if you don't want to use a schottky between TP4056 and VSYS pin of the board like me.
5. The On-Off button that goes to the back side with Type-C port is a latching one. It was slightly different in size than the display button beside the oled screen. If that happens to you as well, you can use a utility knife to slightly modify the hole to fit your buttons. But make sure to use their gaskets!
6. The screw holes on the SSD1306 OLED screens might vary from one to other and you might need to manually find suitable scres to keep the display in place.

Et voila! Here we have our Spaghetti Linguini Aldante John Petruccini A la Carte!

![Spaghetti Linguini Aldante John Petruccini A la Carte](docs/spaghetti-linguini-aldante-john-petruccini.jpg)

Now we're finally ready to test the device and screw the body lid.

After you've done the wiring, turn the device back upside, put the anemometer rotor into its cavity (heheh, cavity, heheh), and turn on the device.

If it didn't explode, you should be able to push the screen button and see the measurements.

**Note:** Remember to always point the wind vane to North before turning the machine on. This way the device knows the amount of offset to know which way is north.

Have fun and good luck!

## Notes

- When starting up the device, remember to point the tip of the wind vane to North. The device will zero its location and calculate the wind direction using the initial angle offset

## Companion App

![alt text](docs/bgws-app-screenshot.jpg)

I also created a mobile app on Flutter (currently only supports Android, I don't have a Mac) that serves as a companion to the weatherstation. This way you won't need to look on the physical display of the device and access the readings remotely.

You can download it from releases or clone the repo and customize it to your needs.

## Credits

My project uses the [calibrated anemometer](https://www.printables.com/model/1574653-anemometer) design by [@firstgizmo](https://www.printables.com/@firstgizmo) on Printables. Shout out and huge thanks to him for all his support on this project!

## Contributions

If you wish to support the project, just open a feature request issue or create a pull request. I appreciate any feedback and ideas.