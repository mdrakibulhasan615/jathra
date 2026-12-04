import 'package:material_ui/material_ui.dart';

import '../design/components/app_button.dart';
import '../design/tokens/glass_tokens.dart';

/// Calm full-screen error for a failed database open.
class BootstrapErrorView extends StatelessWidget {
  const BootstrapErrorView({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Palette.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Gap.x6),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(
                    child: Icon(Ph.warningCircle, size: IconSize.scaled(context, Gap.x10), color: Palette.warning),
                  ),
                  const SizedBox(height: Gap.x4),
                  Semantics(
                    liveRegion: true,
                    header: true,
                    child: Text(
                      'Could not open your data',
                      textAlign: TextAlign.center,
                      style: TextStyles.title,
                    ),
                  ),
                  const SizedBox(height: Gap.x2),
                  Text(
                    'Something went wrong while the app opened its data. Try again. '
                    'If it keeps failing, restart the app.',
                    textAlign: TextAlign.center,
                    style: TextStyles.body.copyWith(color: Palette.ink2),
                  ),
                  const SizedBox(height: Gap.x6),
                  AppButton(label: 'Try again', onPressed: onRetry),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
