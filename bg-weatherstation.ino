#include <Arduino.h>
#include <Adafruit_BMP280.h>
#include <Adafruit_AS5600.h>
#include <DHT.h>
#include <DHT_U.h>
#include <SPI.h>
#include <Wire.h>
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>
#include "pico/low_power.h"
#include "hardware/gpio.h"
#include <BLE.h>

#define BUTTON_PIN                1
#define SENSOR_READ_INTERVAL_MS   10000

#define DHT_PIN 0
#define DHT_TYPE DHT22

#define BMP_SDA 4
#define BMP_SCL 5

// #define OLED_SDA                  14                                          
#define OLED_WIDTH                128
#define OLED_HEIGHT               32
#define OLED_ADDRESS              0x3C
#define OLED_WAKE_DURATION_MS     5000

#define AS5600_SDA                18
#define AS5600_SCL                19

struct __attribute__((__packed__)) SensorPayload {
  uint16_t company_id;
  uint16_t angle;
  uint16_t wind_spd;
  uint32_t pressure;
  int16_t  temperature;
  uint16_t humidity;
};

DHT_Unified dht(DHT_PIN, DHT_TYPE);
Adafruit_AS5600 as5600;
Adafruit_BMP280 bmp;
Adafruit_SSD1306 oled(OLED_WIDTH, OLED_HEIGHT, &Wire, -1);

float baselinePressure;
static SensorPayload current_data   = { 0xFFFF, 0, 0, 0, 0, 0 };
static bool oled_is_active          = true;

// extern "C" {
//   uint8_t __persistent_data_start__ = 0;
//   uint8_t __persistent_data_end__   = 0;
// }

String wind_dir(float angle) {
  if ( angle >= 348.75 && angle <= 360 )
    return "N";
  else if ( angle >= 0 && angle <= 11.249 )
    return "N";
  else if ( angle >= 11.25 && angle <= 33.749 )
    return "NNE";
  else if ( angle >= 33.75 && angle <= 56.249 )
    return "NE";
  else if ( angle >= 56.25 && angle <= 78.749 )
    return "ENE";
  else if ( angle >= 78.75 && angle <= 101.249 )
    return "E";
  else if ( angle >= 101.25 && angle <= 123.749 )
    return "ESE";
  else if ( angle >= 123.75 && angle <= 146.249 )
    return "SE";
  else if ( angle >= 146.25 && angle <= 168.749 )
    return "SSE";
  else if ( angle >= 168.75 && angle <= 191.249 )
    return "S";
  else if ( angle >= 191.25 && angle <= 213.749 )
    return "SSW";
  else if ( angle >= 213.75 && angle <= 236.249 )
    return "SW";
  else if ( angle >= 236.25 && angle <= 258.749 )
    return "WSW";
  else if ( angle >= 258.75 && angle <= 281.249 )
    return "W";
  else if ( angle >= 281.25 && angle <= 303.749 )
    return "WNW";
  else if ( angle >= 303.75 && angle <= 326.249 )
    return "NW";
  else if ( angle >= 326.25 && angle <= 348.749 )
    return "NNW";
  else return "";
}

void read_all_sensors() {
  uint16_t rawAngle = as5600.getRawAngle();
  if (rawAngle) {
    float compassDegree = (rawAngle * 360.0) / 4095.0;
  }
  current_data.angle                = (as5600.getRawAngle() * 360.0) / 4095.0;
  current_data.pressure             = bmp.seaLevelForAltitude(bmp.readAltitude(baselinePressure), bmp.readPressure()) / 100;

  sensors_event_t event;
  dht.temperature().getEvent(&event);
  if (!isnan(event.temperature)) {
    current_data.temperature        = event.temperature;
  }

  sensors_event_t event2;
  dht.humidity().getEvent(&event2);
  if (!isnan(event2.relative_humidity)) {
    current_data.humidity           = event2.relative_humidity;
  }
}

void set_oled_power(bool power_on) {
  oled_is_active = power_on;
  if (power_on) {
    Serial.println(F("[OLED] Awake via Button"));
    fill_oled();
  } else {
    Serial.println(F("[OLED] Returning to Deep Sleep"));
    oled.clearDisplay();
  }
}

void fill_oled() {
  Serial.println("Clear display");
  oled.clearDisplay();
  oled.setTextSize(1);
  oled.setTextColor(WHITE);
  oled.setCursor(0, 0);

  oled.print("Temp: ");
  oled.print(current_data.temperature);
  oled.println(" C");
  Serial.println("Line 1");

  // oled.fillTriangle(120, 1, 126, 1, 123, 4, 1);
  oled.print("Humid: ");
  oled.print(current_data.humidity);
  oled.println("%");
  Serial.println("Line 2");

  oled.print("Wind: ");
  oled.print(current_data.wind_spd);
  oled.print("km/h ");
  oled.println(wind_dir(current_data.angle));
  Serial.println("Line 3");

  oled.print("Pres: ");
  oled.print(current_data.pressure);
  oled.println("hPa");
  Serial.println("Showing text");
  oled.display();
}

// Hardware Interrupt Routine (Must be ARDUINO_ISR_ATTR or IRAM_ATTR friendly)
void displayOn() {
  // In Arduino, we can use simple mills calculation inside or flags
  static unsigned long last_interrupt_time = 0;
  unsigned long interrupt_time = millis();
  
  // 200ms software debounce
  if (interrupt_time - last_interrupt_time > 200) {
    if (!oled_is_active) {
      set_oled_power(true);
    }
  }
  last_interrupt_time = interrupt_time;
}

// --- BLE Broadcaster Setup ---
// void update_and_broadcast_payload() {
//   BLEAdvertisingData advData;

//   // 1. Set the standard BLE advertising flags
//   advData.setFlags(BLE_GAP_ADV_FLAG_LE_GENERAL_DISCOVERABLE | BLE_GAP_ADV_FLAG_BR_EDR_NOT_SUPPORTED);

//   // 2. Inject the custom packed 10-byte struct directly as Manufacturer Data
//   advData.setManufacturerData((uint8_t*)&current_data, sizeof(SensorPayload));

//   // 3. Apply the payload to the radio and broadcast
//   BLE.setAdvertisingData(advData);
//   BLE.advertise();
// }

void setup() {
  Serial.begin(115200);

  Wire.setSDA(BMP_SDA);
  Wire.setSCL(BMP_SCL);
  Wire.begin();
  Wire.setClock(100000);

  if (!bmp.begin(0x76, 0x58)) {
    Serial.println("BMP280 error");
  }

  bmp.setSampling(Adafruit_BMP280::MODE_NORMAL,     /* Operating Mode. */
                  Adafruit_BMP280::SAMPLING_X2,     /* Temp. oversampling */
                  Adafruit_BMP280::SAMPLING_X16,    /* Pressure oversampling */
                  Adafruit_BMP280::FILTER_X16,      /* Filtering. */
                  Adafruit_BMP280::STANDBY_MS_500);
  baselinePressure = bmp.readPressure() / 100.0;
  Serial.println(baselinePressure);

  dht.begin();

  Wire1.setSDA(AS5600_SDA);
  Wire1.setSCL(AS5600_SCL);
  Wire1.begin();

  as5600.begin(AS5600_DEFAULT_ADDR, &Wire1);

  if(!oled.begin(SSD1306_SWITCHCAPVCC, OLED_ADDRESS)) {
    Serial.println(F("OLED error"));
  }
  oled.display();
  oled.clearDisplay();

  Serial.println("Initialization complete");
  // Set up button with internal pullup via standard Arduino API
  // pinMode(BUTTON_PIN, INPUT_PULLUP);
  // attachInterrupt(digitalPinToInterrupt(BUTTON_PIN), displayOn, FALLING);

  // // Minimize leakage across all unbonded/unused pins during low power states
  // // uint64_t exclude_mask = (1ULL << BUTTON_PIN) | (1ULL << OLED_SDA) | (1ULL << OLED_SCL);
  // // low_power_set_pins_low_leakage_exclude_mask64(exclude_mask);

  // BLE.begin("BG WeatherStation");

  // update_and_broadcast_payload();
}

unsigned long oled_wake_timestamp = 0;

void loop() {
  read_all_sensors();

  Serial.print("Temp: ");
  Serial.println(current_data.temperature);
  Serial.print("Humidity: ");
  Serial.println(current_data.humidity);
  Serial.print("Wind dir: ");
  Serial.println(current_data.angle);
  Serial.print("Pressure: ");
  Serial.println(current_data.pressure);

  // if (as5600.isAGCminGainOverflow()) {
  //   Serial.print(" | MH: magnet too strong");
  // }
  // if (as5600.isAGCmaxGainOverflow()) {
  //   Serial.print(" | ML: magnet too weak");
  // }

  fill_oled();

  delay(5000);
  // 1. Check if the OLED screen has timed out its 5-second display window
  // if (oled_is_active && (millis() - oled_wake_timestamp >= OLED_WAKE_DURATION_MS)) {
  //   set_oled_power(false);
  // }

  // // 2. Read environmental metrics
  // read_all_sensors();

  // // 3. Push fresh readings to the BLE radio layer
  // // update_and_broadcast_payload();

  // // If the OLED is awake, capture the entry time
  // if (oled_is_active && oled_wake_timestamp == 0) {
  //   oled_wake_timestamp = millis();
  // }

  // // 4. Force Pico native low power cycle
  // // If the OLED is on, we skip deep sleep to keep the screen drawing, otherwise sleep deeply
  // if (!oled_is_active) {
  //   oled_wake_timestamp = 0; // Reset tracking timestamp
  //   low_power_sleep_for_ms(SENSOR_READ_INTERVAL_MS, NULL, true);
  // } else {
  //   delay(100); // Short polling gap if user is actively looking at screen
  // }
}
