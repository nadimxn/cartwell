import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/widgets/feedback.dart';

/// Shows a launch screen while [load] prepares the app, and offers a retry if
/// it fails.
class Startup extends StatefulWidget {
  const Startup({required this.load, super.key});

  final Future<Widget> Function() load;

  @override
  State<Startup> createState() => _StartupState();
}

class _StartupState extends State<Startup> {
  late Future<Widget> _app = widget.load();

  @override
  Widget build(BuildContext context) => FutureBuilder<Widget>(
    future: _app,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.done &&
          snapshot.hasData) {
        return snapshot.data!;
      }
      final failed =
          snapshot.connectionState == ConnectionState.done && snapshot.hasError;
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        home: Builder(
          builder: (context) => Scaffold(
            backgroundColor: failed ? null : context.brand.panel,
            body: failed
                ? MessageView(
                    icon: Icons.storage_outlined,
                    title: 'Cartwell could not start',
                    body:
                        'The store data did not open. Check that your device '
                        'has free space, then try again.',
                    actionLabel: 'Try again',
                    onAction: () => setState(() {
                      _app = widget.load();
                    }),
                  )
                : Center(
                    child: Text(
                      'Cartwell',
                      style: context.text.headlineMedium?.copyWith(
                        color: context.brand.onPanel,
                      ),
                    ),
                  ),
          ),
        ),
      );
    },
  );
}
