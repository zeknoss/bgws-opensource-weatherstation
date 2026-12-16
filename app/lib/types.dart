import 'dart:typed_data';

class WeatherReading {
  final int angle;
  final double windSpeed;
  final int pressure;
  final double temperature;
  final int humidity;
  final int battery;

  WeatherReading({
    required this.angle,
    required this.windSpeed,
    required this.pressure,
    required this.temperature,
    required this.humidity,
    required this.battery,
  });

  bool isNewReading (WeatherReading other) {
    if (identical(this, other)) return false;
    return (
      other.angle != angle ||
      other.windSpeed != windSpeed ||
      other.pressure != pressure ||
      other.temperature != temperature ||
      other.humidity != humidity
    );
  }

  // Unpacks the 18 bytes after Company ID 0xFFFF in little-endian format
  static WeatherReading? fromManufacturerBytes(List<int> bytes) {
    if (bytes.length < 18) return null;

    final data = ByteData.sublistView(Uint8List.fromList(bytes));

    return WeatherReading(
      angle:       data.getUint16(0, Endian.little),
      windSpeed:   data.getFloat32(2, Endian.little),
      pressure:    data.getUint32(6, Endian.little),
      temperature: data.getFloat32(10, Endian.little),
      humidity:    data.getUint16(14, Endian.little),
      battery:     data.getUint16(16, Endian.little),
    );
  }
}