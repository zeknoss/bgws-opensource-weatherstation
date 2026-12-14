import 'package:material_ui/material_ui.dart';

String windDir (int angle) {
    if ( angle >= 348.75 && angle <= 360 ) {
      return "N";
    } else if ( angle >= 0 && angle <= 11.249 ) {
      return "N";
    }
    else if ( angle >= 11.25 && angle <= 33.749 ) {
      return "NNE";
    }
    else if ( angle >= 33.75 && angle <= 56.249 ) {
      return "NE";
    }
    else if ( angle >= 56.25 && angle <= 78.749 ) {
      return "ENE";
    }
    else if ( angle >= 78.75 && angle <= 101.249 ) {
      return "E";
    }
    else if ( angle >= 101.25 && angle <= 123.749 ) {
      return "ESE";
    }
    else if ( angle >= 123.75 && angle <= 146.249 ) {
      return "SE";
    }
    else if ( angle >= 146.25 && angle <= 168.749 ) {
      return "SSE";
    }
    else if ( angle >= 168.75 && angle <= 191.249 ) {
      return "S";
    }
    else if ( angle >= 191.25 && angle <= 213.749 ) {
      return "SSW";
    }
    else if ( angle >= 213.75 && angle <= 236.249 ) {
      return "SW";
    }
    else if ( angle >= 236.25 && angle <= 258.749 ) {
      return "WSW";
    }
    else if ( angle >= 258.75 && angle <= 281.249 ) {
      return "W";
    }
    else if ( angle >= 281.25 && angle <= 303.749 ) {
      return "WNW";
    }
    else if ( angle >= 303.75 && angle <= 326.249 ) {
      return "NW";
    }
    else if ( angle >= 326.25 && angle <= 348.749 ) {
      return "NNW";
    }
    return "";
}

String batteryPercentage (double voltage) {
  if (voltage >= 4.20) return '100%';
  if (voltage <= 3.20) return '0%';

  var volts = [4.20, 4.10, 4.00, 3.90, 3.80, 3.70, 3.60, 3.50, 3.40, 3.20];
  var pct   = [100, 90, 75, 60, 45, 30, 15, 8, 3, 0];
  var numPoints = volts.length / volts[0];

  for (int i = 0; i < numPoints - 1; i++) {
    if (voltage <= volts[i] && voltage >= volts[i+1]) {
      var segmentLength = volts[i] - volts[i+1];
      var positionInSegment = (voltage - volts[i+1]) / segmentLength;
      var percentage = pct[i+1] + (positionInSegment * (pct[i] - pct[i+1]));
      return '$percentage%';
    }
  }
  return '0%';
}

Icon batteryIcon (double voltage) {
  if (voltage >= 4.20) {
    return Icon(Icons.battery_6_bar_rounded, size: 28);
  }
  else if (voltage <= 3.20) {
    return Icon(Icons.battery_0_bar_rounded, size: 28);
  }
  else {
    var volts = [4.20, 4.00, 3.80, 3.70, 3.50, 3.40, 3.20];
    var bars  = [
      Icons.battery_6_bar_rounded,
      Icons.battery_5_bar_rounded,
      Icons.battery_4_bar_rounded,
      Icons.battery_3_bar_rounded,
      Icons.battery_2_bar_rounded,
      Icons.battery_1_bar_rounded,
      Icons.battery_0_bar_rounded,
    ];
    var numPoints = volts.length / volts[0];
    for (int i = 0; i < numPoints - 1; i++) {
      if (voltage <= volts[i] && voltage >= volts[i+1]) {
        return Icon(bars[i], size: 28);
      }
    }
  }
  return Icon(Icons.battery_0_bar_rounded, size: 28);
}