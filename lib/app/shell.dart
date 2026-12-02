import 'package:material_ui/material_ui.dart';

import '../design/components/app_scaffold.dart';
import '../design/tokens/colors.dart';
import '../design/tokens/typography.dart';

/// App shell: three tabs in an [IndexedStack] (the native map stays alive).
class Shell extends StatefulWidget {
  const Shell({
    super.key,
    required this.mapTab,
    required this.statsTab,
    required this.settingsTab,
    this.initialIndex = 0,
  });

  final Widget mapTab;
  final Widget statsTab;
  final Widget settingsTab;
  final int initialIndex;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  late int _index = widget.initialIndex;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [widget.mapTab, widget.statsTab, widget.settingsTab],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: c.outline)),
        ),
        // Large text must not grow the bar past its fixed height.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            backgroundColor: c.surface,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            indicatorColor: c.outline,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            labelTextStyle: WidgetStateProperty.resolveWith(
              (s) => AppType.label.copyWith(
                color: c.text,
                fontWeight: s.contains(WidgetState.selected)
                    ? FontWeight.w600
                    : FontWeight.w400,
              ),
            ),
            // Selected = filled icon + pill + bold label, so colour is not the only cue.
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.map_outlined),
                selectedIcon: Icon(Icons.map_rounded),
                label: 'Map',
              ),
              NavigationDestination(
                icon: Icon(Icons.bar_chart_rounded),
                selectedIcon: Icon(Icons.bar_chart_rounded, weight: 700),
                label: 'Stats',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings_rounded),
                label: 'Settings',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Stand-in tab body until the real screen exists.
class PlaceholderTab extends StatelessWidget {
  const PlaceholderTab({super.key, required this.title, required this.text, this.action});

  final String title;
  final String text;

  /// Optional widget under the text, for example a debug button.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return AppScaffold(
      title: title,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: AppType.body.copyWith(color: c.textMuted)),
          if (action != null) ...[
            const SizedBox(height: 24),
            // Align gives the button loose width. The scroll view gives it free height.
            Align(alignment: Alignment.centerLeft, child: action),
          ],
        ],
      ),
    );
  }
}
