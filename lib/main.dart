import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const HuertoApp());
}

/// Placeholder shell. The garden screen arrives in phase 2 of the roadmap.
class HuertoApp extends StatelessWidget {
  const HuertoApp({super.key});

  static const _name = 'Huerto';

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: _name,
      home: Scaffold(body: Center(child: Text(_name))),
    );
  }
}
