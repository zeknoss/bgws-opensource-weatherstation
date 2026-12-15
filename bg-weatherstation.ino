#include <Arduino.h>
#include <Adafruit_AHTX0.h>
#include <Adafruit_BMP280.h>
#include <Adafruit_AS5600.h>
#include <SPI.h>
#include <Wire.h>
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>
#include <BTstackLib.h>
#include <btstack.h>
#include <string.h>

#define DISPLAY_BUTTON_PIN        0
#define SENSOR_READ_INTERVAL_MS   5000 // (times .625 = 5000ms)

#define PIN_SDA                   14
#define PIN_SCL                   15

#define OLED_WIDTH                128
#define OLED_HEIGHT               64
#define OLED_ADDRESS              0x3C
#define OLED_WAKE_DURATION_MS     10000

// Hall effect anemometer sensor
#define ANEMO_PIN                 27
#define MAGNETS_PER_ROTATION      2
#define ANEMO_WING_DIAMETER       90

// ------------------------------------------------------------------------------
// Battery
// ------------------------------------------------------------------------------

// Battery monitor
#define VOLTAGE_PIN               28
const float R1    = 30000.0;
const float R2    = 7500.0;
const float V_REF = 3.3;
const float dr    = 5.0;

float read_battery_voltage() {
  analogReadResolution(12);
  int rawValue = analogRead(VOLTAGE_PIN);
  float pinVoltage = (rawValue / 4095.0f) * V_REF;
  return pinVoltage * dr * 1.0371f;
}

float get_battery_percentage(float voltage) {
  if (voltage >= 4.20f) return 100.0f; // Fully charged ceiling
  if (voltage <= 3.20f) return 0.0f;   // Safe discharge floor

  // 2. Multi-point lookup arrays mimicking a true LiPo discharge curve
  // These points track the non-linear "voltage plateau" of lithium cells
  const float volts[] = {4.20f, 4.10f, 4.00f, 3.90f, 3.80f, 3.70f, 3.60f, 3.50f, 3.40f, 3.20f};
  const float pct[]   = {100.0f, 90.0f,  75.0f,  60.0f,  45.0f,  30.0f,  15.0f,  8.0f,   3.0f,   0.0f};
  const int num_points = sizeof(volts) / sizeof(volts[0]);

  // 3. Find where our current voltage falls within the lookup table
  for (int i = 0; i < num_points - 1; i++) {
    if (voltage <= volts[i] && voltage >= volts[i+1]) {
      // 4. Linear interpolation between the two nearest bounded points
      float segment_length = volts[i] - volts[i+1];
      float position_in_segment = (voltage - volts[i+1]) / segment_length;
      
      // Calculate interpolated percentage
      float percentage = pct[i+1] + (position_in_segment * (pct[i] - pct[i+1]));
      return percentage;
    }
  }
  return 0.0f; 
}

// ------------------------------------------------------------------------------
// BLE Broadcaster
// ------------------------------------------------------------------------------

constexpr uint16_t msToBleTicks(uint32_t ms) {
  return static_cast<uint16_t>(ms / 0.625f);
}

constexpr uint16_t ADV_INTERVAL_TICKS  = msToBleTicks(SENSOR_READ_INTERVAL_MS); // 5 seconds
constexpr uint8_t  ADV_NONCONN_UNDIR   = 0x03;                                  // Pure broadcast (lowest radio power)
constexpr uint8_t  OWN_ADDR_PUBLIC     = 0x00;
constexpr uint8_t  ALL_ADV_CHANNELS    = 0x07;
constexpr uint8_t  FILTER_ALLOW_ALL    = 0x00;

struct __attribute__((__packed__)) SensorPayload {
  uint16_t company_id;
  uint16_t angle;
  float    wind_spd;
  uint32_t pressure;
  float    temperature;
  uint16_t humidity;
  uint16_t battery;
};

static_assert(sizeof(SensorPayload) == 20, "SensorPayload must be 20 bytes");
static SensorPayload current_data = { 0xFFFF, 0, 0.0f, 0, 0.0f, 0, 0 };

// Fits in 31 bytes total: 3 (Flags) + 6 (Name "BGWS") + 22 (Manufacturer Data) = 31 bytes
uint8_t advData[31] = {
  0x02, BLUETOOTH_DATA_TYPE_FLAGS, 0x06,
  0x05, BLUETOOTH_DATA_TYPE_COMPLETE_LOCAL_NAME, 'B', 'G', 'W', 'S',
  0x15, BLUETOOTH_DATA_TYPE_MANUFACTURER_SPECIFIC_DATA
  // Bytes 11..30 filled with current_data
};
const size_t PAYLOAD_OFFSET = 11;

void updateAdvertisingData() {
  memcpy(&advData[PAYLOAD_OFFSET], &current_data, sizeof(SensorPayload));
  gap_advertisements_set_data(sizeof(advData), advData);
}


// ------------------------------------------------------------------------------
// Sensors and Display
// ------------------------------------------------------------------------------
Adafruit_AS5600 as5600;
Adafruit_AHTX0 aht;
Adafruit_BMP280 bmp(&Wire1);
Adafruit_SSD1306 oled(OLED_WIDTH, OLED_HEIGHT, &Wire1, -1);

float baselinePressure = 1013.25f;

bool oled_is_active = false;
unsigned long oled_wake_timestamp = 0;
volatile bool oled_wake_requested = false;

int as5600Zero = 0;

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

// ------------------------------------------------------------------------------
// Anemometer
// ------------------------------------------------------------------------------

const uint32_t ANEMO_TIMEOUT = 2000000;
volatile uint32_t lastPulseTime = 0;
volatile uint32_t pulsePeriod = 0;
volatile bool newPulseDetected = false;

void handleAnemometerPulse () {
  uint32_t currentTime = micros();
  uint32_t delta = currentTime - lastPulseTime;

  // Software Debounce: Ignore triggers faster than 5ms (equivalent to a massive 200Hz / 500+ m/s wind)
  // This prevents electrical noise from causing false double-counts.
  if (delta > 5000) { 
    pulsePeriod = delta;
    lastPulseTime = currentTime;
    newPulseDetected = true;
  }
}

void calculateWindSpeed () {
  float rotationHz = 0.0;
  float windSpeed = 0.0;
  uint32_t currentMicros = micros();

  noInterrupts();
  bool newPulse = newPulseDetected;
  uint32_t period = pulsePeriod;
  uint32_t lastTime = lastPulseTime;
  newPulseDetected = false;
  interrupts();

  if (newPulse && period > 0) {
    float sensorHz = 1000000.0f / period;
    rotationHz = sensorHz / MAGNETS_PER_ROTATION;
  } else if (currentMicros - lastTime > ANEMO_TIMEOUT) {
    rotationHz = 0.0f;
  } else if (period > 0) {
    float sensorHz = 1000000.0f / period;
    rotationHz = sensorHz / MAGNETS_PER_ROTATION;
  }

  // 4. Apply calibrated formula
  // If the anemometer is completely stationary (0 Hz), wind speed is 0.
  // Otherwise, calculate using (depending on the wing diameter):
  // R14 -> Wind speed [m/sec] = 2.59 * Hz + 1.31
  // R90 -> wind speed [m/sec] = 1.40*rotation/sec [hz] + 1.55
  // R75 -> wind speed [m/sec] = 1.11*rotation/sec [hz] + 1.83

  current_data.wind_spd = (rotationHz == 0.0f) ? 0.0f : (2.59 * rotationHz) + 1.31;
}

void read_all_sensors() {
  int relativeRawAngle      = (as5600.getRawAngle() - as5600Zero + 4096) % 4096;
  current_data.angle                = relativeRawAngle * 360.0 / 4095.0;

  sensors_event_t humidity, temp;
  aht.getEvent(&humidity, &temp);
  current_data.humidity    = static_cast<uint16_t>(humidity.relative_humidity);
  current_data.temperature = temp.temperature;
  bmp.takeForcedMeasurement();
  current_data.pressure    = static_cast<uint32_t>(bmp.readPressure() / 100.0f);

  calculateWindSpeed();
  current_data.battery     = static_cast<uint16_t>(read_battery_voltage() * 1000.0f);
}

// ------------------------------------------------------------------------------
// 3306 Oled display
// ------------------------------------------------------------------------------
void set_oled_power(bool power_on) {
  oled_is_active = power_on;
  if (power_on) {
    oled.ssd1306_command(SSD1306_DISPLAYON);
    fill_oled();
    oled_wake_timestamp = millis();
  } else {
    oled.clearDisplay();
    oled.display();
    oled.ssd1306_command(SSD1306_DISPLAYOFF);
    oled_wake_timestamp = 0;
  }
}

// ISR: Only sets a flag (safe for RP2350)
void displayOnISR() {
  static unsigned long last_interrupt_time = 0;
  unsigned long interrupt_time = millis();
  if (interrupt_time - last_interrupt_time > 200) {
    oled_wake_requested = true;
    last_interrupt_time = interrupt_time;
  }
}

const uint8_t batteryIcon[] = {0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x7e, 0x33, 0xe0, 0xfe, 0x73, 0xf0, 0xc0, 0x60, 0x30, 0xc0, 0xe0, 0x30, 0xc1, 0xc0, 0x30, 0xc1, 0x80, 0x33, 0xc3, 0xfc, 0x33, 0xc3, 0xfc, 0x33, 0xc0, 0x18, 0x33, 0xc0, 0x38, 0x30, 0xc0, 0x70, 0x30, 0xc0, 0x60, 0x70, 0xfc, 0xe7, 0xf0, 0x7c, 0xc7, 0xe0, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00};
void fill_oled() {
  oled.clearDisplay();
  oled.setTextSize(1);
  oled.setTextColor(WHITE);

  oled.setCursor(0, 3);
  oled.print(F("BG/WS"));
  oled.drawBitmap(104, 0, batteryIcon, 24, 24, 1);
  oled.setCursor(104, 20);
  oled.print(static_cast<int>(get_battery_percentage(current_data.battery / 1000.0f)));
  oled.print(F("%"));

  oled.setCursor(0, 20);
  oled.print(F("Temp: "));
  oled.print(current_data.temperature);
  oled.println(F(" C"));

  oled.print(F("Humid: "));
  oled.print(current_data.humidity);
  oled.println(F("%"));

  oled.print(F("Wind: "));
  oled.print(current_data.wind_spd * 60 * 60 / 1000, 1);
  oled.print(F("km/s "));
  oled.println(wind_dir(current_data.angle));

  oled.print(F("Pres: "));
  oled.print(current_data.pressure);
  oled.println(F("hPa"));

  oled.display();
}

// ------------------------------------------------------------------------------
// Bootstrap
// ------------------------------------------------------------------------------
unsigned long lastUpdate = 0;

void setup() {
  Serial.begin(115200);
  delay(1500);
  Serial.println(F("Booting BGWS..."));

  Wire1.setSDA(PIN_SDA);
  Wire1.setSCL(PIN_SCL);
  Wire1.begin();
  Wire1.setClock(100000);
  Wire1.setTimeout(50);

  Serial.println(F("1. Init BMP280..."));
  if (!bmp.begin(0x77, 0x58)) {
    Serial.println("BMP280 error");
  } else {
    bmp.setSampling(Adafruit_BMP280::MODE_FORCED,
                    Adafruit_BMP280::SAMPLING_X1,
                    Adafruit_BMP280::SAMPLING_X4,
                    Adafruit_BMP280::FILTER_X4,
                    Adafruit_BMP280::STANDBY_MS_500);
    bmp.takeForcedMeasurement();
    baselinePressure = bmp.readPressure() / 100.0f;
  }

  Serial.println(F("2. Init AHT20..."));
  if (!aht.begin(&Wire1)) {
    Serial.println("AHT20 not found!");
  }

  Serial.println(F("3. Init AS5600..."));
  if (!as5600.begin(AS5600_DEFAULT_ADDR, &Wire1)) {
    Serial.println(F("AS5600 not found!"));
  } else {
    as5600Zero = as5600.getRawAngle();
  }

  Serial.println(F("4. Init OLED..."));
  if (!oled.begin(SSD1306_SWITCHCAPVCC, OLED_ADDRESS)) {
    Serial.println(F("OLED error"));
  } else {
    set_oled_power(false);
  }

  // Anemometer Interrupt
  pinMode(ANEMO_PIN, INPUT_PULLUP);
  attachInterrupt(digitalPinToInterrupt(ANEMO_PIN), handleAnemometerPulse, CHANGE);

  // Display Button Interrupt
  pinMode(DISPLAY_BUTTON_PIN, INPUT_PULLUP);
  attachInterrupt(digitalPinToInterrupt(DISPLAY_BUTTON_PIN), displayOnISR, FALLING);

  // BLE Init
  Serial.println(F("5. Init BLE..."));

  delay(500);
  BTstack.setup("BGWS");
  BTstack.stopAdvertising();

  read_all_sensors();
  updateAdvertisingData();
  bd_addr_t nullAddr = {0};
  gap_advertisements_set_params(
    SENSOR_READ_INTERVAL_MS,
    SENSOR_READ_INTERVAL_MS,
    ADV_NONCONN_UNDIR,
    OWN_ADDR_PUBLIC,
    nullAddr,
    ALL_ADV_CHANNELS,
    FILTER_ALLOW_ALL
  );
  gap_advertisements_enable(1);

  Serial.println(F("6. Boot complete!"));
}

void loop() {
  BTstack.loop();

  // Handle button press safely in main loop
  if (oled_wake_requested) {
    oled_wake_requested = false;
    if (!oled_is_active) {
      set_oled_power(true);
    } else {
      oled_wake_timestamp = millis(); // Extend wake timer if pressed again
    }
  }

  // Turn off OLED after timeout
  if (oled_is_active && (millis() - oled_wake_timestamp >= OLED_WAKE_DURATION_MS)) {
    set_oled_power(false);
  }

  // Read sensors & update BLE every 5 seconds
  if (millis() - lastUpdate >= SENSOR_READ_INTERVAL_MS) {
    lastUpdate = millis();
    read_all_sensors();
    updateAdvertisingData();

    if (oled_is_active) {
      fill_oled();
    }
  }
  delay(20);
}
