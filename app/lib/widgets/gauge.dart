import 'package:material_ui/material_ui.dart';

class GaugeWidget extends StatelessWidget {
  final String title;
  final List<int> value;
  final IconData icon;

  const GaugeWidget({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        RotatedBox(
          quarterTurns: 3,
          child: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold),
          )
        ),
        Icon(icon, size: 24),
        Column(
          children: [
          ],
        ),
      ],
    );
  }
}