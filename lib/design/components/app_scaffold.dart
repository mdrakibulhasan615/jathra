import 'package:material_ui/material_ui.dart';

import '../tokens/glass_tokens.dart';
import '../tokens/spacing.dart';

/// Screen shell: app bar, SafeArea, scroll area, centred max width 640.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.title,
    required this.body,
    this.backLabel,
    this.background = Palette.bg,
  });

  final String title;
  final Widget body;

  /// Tooltip for the back button. The button shows only when the route can pop.
  final String? backLabel;

  /// Page colour. Transparent on the shell tabs: the dimmed live map shows behind (SPEC §1).
  final Color background;

  @override
  Widget build(BuildContext context) {
    final pad = Space.screenPadding(MediaQuery.sizeOf(context).width);
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        // Over the map: a bg fade under the status bar, so system icons stay legible.
        flexibleSpace: background.a < 1
            ? DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Palette.bg.withValues(alpha: .8), Palette.bg.withValues(alpha: 0)],
                  ),
                ),
              )
            : null,
        title: Text(title, style: TextStyles.title),
        automaticallyImplyLeading: false,
        leadingWidth: Space.minTapTarget + 8,
        // Own route, not the navigator: a sheet on top must not add Back to a tab (T-023).
        // ModalRoute.of also rebuilds this when the route state changes.
        leading: ModalRoute.of(context)?.canPop ?? false
            ? IconButton(
                tooltip: backLabel ?? MaterialLocalizations.of(context).backButtonTooltip,
                icon: Icon(Ph.arrowLeft, size: IconSize.scaled(context, IconSize.lg, max: 1.3), color: Palette.ink),
                constraints: const BoxConstraints.tightFor(
                    width: Space.minTapTarget, height: Space.minTapTarget),
                onPressed: () => Navigator.maybePop(context),
              )
            : null,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(pad),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Space.maxContentWidth),
              child: body,
            ),
          ),
        ),
      ),
    );
  }
}
