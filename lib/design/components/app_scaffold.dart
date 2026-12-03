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
  });

  final String title;
  final Widget body;

  /// Tooltip for the back button. The button shows only when the route can pop.
  final String? backLabel;

  @override
  Widget build(BuildContext context) {
    final pad = Space.screenPadding(MediaQuery.sizeOf(context).width);
    return Scaffold(
      backgroundColor: Palette.bg,
      appBar: AppBar(
        backgroundColor: Palette.bg,
        title: Text(title, style: TextStyles.title),
        automaticallyImplyLeading: false,
        leadingWidth: Space.minTapTarget + 8,
        leading: Navigator.canPop(context)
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
