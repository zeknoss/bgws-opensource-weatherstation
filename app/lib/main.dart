import 'dart:async';
import 'package:bgws/helpers.dart';
import 'package:bgws/types.dart';
import 'package:bgws/widgets/wind-vane.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svg_provider/svg_provider.dart';

// Start the app
void main() => runApp(BGWS());

// Main App Wrapper
class BGWS extends StatelessWidget {
  const BGWS({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    home: WeatherStationScreen(),
    theme: ThemeData.dark(),
  );
}


class WeatherStationScreen extends StatefulWidget {
  const WeatherStationScreen({super.key});

  @override
  State<WeatherStationScreen> createState() => _WeatherStationScreenState();
}

class _WeatherStationScreenState extends State<WeatherStationScreen> {
  WeatherReading? _latestReading;
  DateTime? _lastSeen;
  StreamSubscription<List<ScanResult>>? _scanSub;

  @override
  void initState() {
    super.initState();
    _startScanning();
    Timer.periodic(const Duration(minutes: 1), (_) async {
    if (FlutterBluePlus.isScanningNow) {
      await FlutterBluePlus.stopScan();
      await _startScanning();
    }
  });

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

        if (mfgData.containsKey(0xFFFF) && (name == 'BGWS' || name.isEmpty)) {
          final parsed = WeatherReading.fromManufacturerBytes(mfgData[0xFFFF]!);

          if (parsed != null && mounted && (_latestReading == null || parsed.isNewReading(_latestReading!))) {
            setState(() {
              _latestReading = parsed;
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
      withMsd: [
        MsdFilter(0xFFFF), // Replace 0xFFFF with your beacon's exact 16-bit company_id
      ],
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

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end:  Alignment.bottomLeft,
          colors: [Color.fromRGBO(0, 73, 111, 1), Color.fromRGBO(18, 0, 41, 1)],
        )
      ),

      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Column(
          children: [
            // !!! HEADER START !!!
            Container(
              padding: EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    mainAxisSize: .min,
                    children: <Widget>[
                      RotatedBox(quarterTurns: 1, child: batteryIcon(reading != null ? (reading.battery / 1000) : 0)),
                      Text(
                        batteryPercentage(reading != null ? (reading.battery / 1000) : 0),
                        style: TextStyle(
                          fontFamily: 'Agdassima',
                          fontSize: 16,
                        )
                      ),
                    ],
                  ),

                  Expanded(
                    child: Image(image: SvgProvider('assets/logo.svg', size: Size(240, 200)), width: 240, height: 100,)
                  ),

                  Column(
                    mainAxisSize: .min,
                    children: <Widget>[
                      Icon(Icons.settings, size: 28),
                      Text('Settings', style: TextStyle(
                        fontFamily: 'Agdassima',
                        fontSize: 16,
                      )),
                    ],
                  ),
                ]
              ),
            ),
          // !!! HEADER END !!!

          reading == null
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
          :
            Expanded(
              child: Center(child: 
                ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    _metricCard('Temperature', '${reading.temperature.toStringAsFixed(2)} °C', Icons.thermostat),
                    Container(
                      margin: EdgeInsets.only(bottom: 10),
                      child: WindVaneWidget(angle: _latestReading?.angle ?? 0, speed: _latestReading?.windSpeed ?? 0, size: 240)
                    ),
                    _metricCard('Humidity', '${reading.humidity} %', Icons.water_drop),
                    _metricCard('Pressure', '${reading.pressure} hPa', Icons.speed),
                    if (_lastSeen != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          'Last Change: ${_lastSeen!.hour.toString().padLeft(2, '0')}:'
                          '${_lastSeen!.minute.toString().padLeft(2, '0')}:'
                          '${_lastSeen!.second.toString().padLeft(2, '0')}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ),
                  ],
                ),
              )
            )
          ]
        )
      ),
    );
  }

  Widget _metricCard(String label, String value, IconData icon) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.transparent,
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