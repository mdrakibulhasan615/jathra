import 'package:material_ui/material_ui.dart';

import '../design/components/app_button.dart';
import '../design/tokens/colors.dart';
import '../design/tokens/spacing.dart';
import '../design/tokens/typography.dart';

/// Calm full-screen error for a failed database open.
class BootstrapErrorView extends StatelessWidget {
  const BootstrapErrorView({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(
              Space.screenPadding(MediaQuery.sizeOf(context).width),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      Icons.error_outline_rounded,
                      size: 48,
                      color: c.textMuted,
                    ),
                  ),
                  const SizedBox(height: Space.s16),
                  Semantics(
                    liveRegion: true,
                    header: true,
                    child: Text(
                      'Could not open your data',
                      textAlign: TextAlign.center,
                      style: AppType.title.copyWith(color: c.text),
                    ),
                  ),
                  const SizedBox(height: Space.s8),
                  Text(
                    'Something went wrong while the app opened its data. Try again. '
                    'If it keeps failing, restart the app.',
                    textAlign: TextAlign.center,
                    style: AppType.body.copyWith(color: c.textMuted),
                  ),
                  const SizedBox(height: Space.s24),
                  AppButton(
                    label: 'Try again',
                    icon: Icons.refresh_rounded,
                    onPressed: onRetry,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
