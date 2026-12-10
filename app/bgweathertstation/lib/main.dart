import 'dart:async';
import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

void main() {
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: WeatherStationScreen(),
    title: "BG Weatherstation",
  ));
}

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

  // Unpacks the 18 bytes after Company ID 0xFFFF in little-endian format
  static WeatherReading? fromManufacturerBytes(List<int> bytes) {
    if (bytes.length < 18) return null;

    final data = ByteData.sublistView(Uint8List.fromList(bytes));

    return WeatherReading(
      angle:       data.getUint16(0, Endian.little),   // bytes 0..1
      windSpeed:   data.getFloat32(2, Endian.little),  // bytes 2..5
      pressure:    data.getUint32(6, Endian.little),   // bytes 6..9
      temperature: data.getFloat32(10, Endian.little), // bytes 10..11
      humidity:    data.getUint16(14, Endian.little),  // bytes 12..13
      battery:     data.getUint16(16, Endian.little),  // bytes 16..17
    );
  }
}

String windDir (int angle) {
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

String batteryPercentage (int voltage) {
  if (voltage >= 4.20) return '100%'; // Fully charged ceiling
  if (voltage <= 3.20) return '0%';   // Safe discharge floor

  // 2. Multi-point lookup arrays mimicking a true LiPo discharge curve
  // These points track the non-linear "voltage plateau" of lithium cells
  var volts = [4.20, 4.10, 4.00, 3.90, 3.80, 3.70, 3.60, 3.50, 3.40, 3.20];
  var pct   = [100, 90, 75, 60, 45, 30, 15, 8, 3, 0];
  var numPoints = volts.length / volts[0];

  // 3. Find where our current voltage falls within the lookup table
  for (int i = 0; i < numPoints - 1; i++) {
    if (voltage <= volts[i] && voltage >= volts[i+1]) {
      // 4. Linear interpolation between the two nearest bounded points
      var segmentLength = volts[i] - volts[i+1];
      var positionInSegment = (voltage - volts[i+1]) / segmentLength;
      
      // Calculate interpolated percentage
      var percentage = pct[i+1] + (positionInSegment * (pct[i] - pct[i+1]));
      return '$percentage%';
    }
  }
  return '0%';
}

class WeatherStationScreen extends StatefulWidget {
  const WeatherStationScreen({super.key});

  @override
  State<WeatherStationScreen> createState() => _WeatherStationScreenState();
}

class _WeatherStationScreenState extends State<WeatherStationScreen> {
  WeatherReading? _latestReading;
  int? _rssi;
  DateTime? _lastSeen;
  StreamSubscription<List<ScanResult>>? _scanSub;

  @override
  void initState() {
    super.initState();
    _startScanning();
  }

  Future<void> _startScanning() async {
    // Wait until Bluetooth adapter is turned ON
    await FlutterBluePlus.adapterState
        .where((state) => state == BluetoothAdapterState.on)
        .first;

    _scanSub = FlutterBluePlus.onScanResults.listen((results) {
      for (final r in results) {
        final name = r.advertisementData.advName;
        final mfgData = r.advertisementData.manufacturerData;

        // Debug print to confirm ANY packets are arriving
        // debugPrint('Found: ${r.device.remoteId} name="$name" mfg=${mfgData.keys}');

        if (mfgData.containsKey(0xFFFF) && (name == 'BGWS' || name.isEmpty)) {
          final parsed = WeatherReading.fromManufacturerBytes(mfgData[0xFFFF]!);
          if (parsed != null && mounted) {
            setState(() {
              _latestReading = parsed;
              _rssi = r.rssi;
              _lastSeen = DateTime.now();
            });
          }
        }
      }
    }, onError: (e) {
      debugPrint('Scan error: $e');
    });

    // Continuous scan so 5-second beacon updates arrive live without stopping
    await FlutterBluePlus.startScan(
      androidScanMode: AndroidScanMode.lowLatency,
      continuousUpdates: true,
    );
  }

  @override
  void dispose() {
    _scanSub?.cancel();
    FlutterBluePlus.stopScan();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reading = _latestReading;

    return Scaffold(
      appBar: AppBar(
        title: const Text('BG Weatherstation'),
        actions: [
          if (_rssi != null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(child: Text('$_rssi dBm')),
            ),
        ],
      ),
      body: reading == null
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Scanning for BGWS...'),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _metricCard('Temperature', '${reading.temperature.toStringAsFixed(2)} °C', Icons.thermostat),
                _metricCard('Humidity', '${reading.humidity} %', Icons.water_drop),
                _metricCard('Wind Speed', '${(reading.windSpeed * 60 * 60 / 1000).toStringAsFixed(1)} km/h', Icons.air),
                _metricCard('Wind Direction', '${windDir(reading.angle)} (${reading.angle}°)', Icons.explore),
                _metricCard('Pressure', '${reading.pressure} hPa', Icons.speed),
                _metricCard('Battery', '${batteryPercentage(reading.battery)} (${reading.battery} V)', Icons.battery_std),
                if (_lastSeen != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      'Last updated: ${_lastSeen!.hour.toString().padLeft(2, '0')}:'
                      '${_lastSeen!.minute.toString().padLeft(2, '0')}:'
                      '${_lastSeen!.second.toString().padLeft(2, '0')}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _metricCard(String label, String value, IconData icon) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, size: 32),
        title: Text(label),
        trailing: Text(
          value,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}