import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:material_ui/material_ui.dart';

import '../../m0/m0_probes.dart';
import '../../m0/map_test_page.dart';
import '../../m0/route3d/route3d_entry.dart';
import '../../m0/route3d/route3d_page.dart';
import '../design.dart';

/// Shows every component. Strings here are demo text only.
class DesignDemoScreen extends StatelessWidget {
  const DesignDemoScreen({super.key});

  Widget _section(BuildContext context, String title, List<Widget> children) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppType.title.copyWith(color: c.text)),
          const SizedBox(height: Space.s12),
          ...children,
        ],
      ),
    );
  }

  static const _gap = SizedBox(height: Space.s12);

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return AppScaffold(
      title: 'Design system',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: Space.s24),
            child: Text(
              'Follows system light/dark',
              style: AppType.body.copyWith(color: c.textMuted),
            ),
          ),
          _section(context, 'Theme', const [ThemeSwitch()]),
          _section(context, 'Status', [
            const Wrap(
              spacing: Space.s8,
              runSpacing: Space.s8,
              children: [
                StatusChip(status: StatusKind.been, label: 'Been'),
                StatusChip(status: StatusKind.lived, label: 'Lived'),
                StatusChip(status: StatusKind.wishlist, label: 'Wishlist'),
                StatusChip(status: StatusKind.unmarked, label: 'Not visited'),
                StatusChip(
                  status: StatusKind.been,
                  label: 'Been (selected)',
                  selected: true,
                ),
              ],
            ),
          ]),
          _section(context, 'Buttons', [
            AppButton(label: 'Save country', onPressed: () {}),
            _gap,
            AppButton(
              label: 'Add photo',
              variant: AppButtonVariant.secondary,
              onPressed: () {},
            ),
            _gap,
            AppButton(
              label: 'Cancel',
              variant: AppButtonVariant.text,
              onPressed: () {},
            ),
            _gap,
            const AppButton(label: 'Save country', onPressed: null),
            _gap,
            AppButton(label: 'Save country', loading: true, onPressed: () {}),
          ]),
          _section(context, 'Fields', const [
            AppTextField(label: 'Country', helperText: 'Start typing a name'),
            _gap,
            AppTextField(
              label: 'Email',
              requiredMark: '(required)',
              errorText: 'Enter an email like name@example.com',
            ),
          ]),
          _section(context, 'Cards', [
            const AppCard(
              title: 'Malaysia',
              body: Text('Visited 3 times'),
              trailing: StatusChip(status: StatusKind.been, label: 'Been'),
            ),
            _gap,
            AppCard.empty(
              icon: Icons.map_outlined,
              message: 'No places yet',
              actionLabel: 'Mark a country',
              onAction: () {},
            ),
          ]),
          if (!kReleaseMode)
            _section(context, 'Debug', [
              AppButton(
                label: 'Open map test (M0)',
                variant: AppButtonVariant.secondary,
                icon: Icons.public_rounded,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        MapTestPage(probes: m0Probes, areas: m0Areas),
                  ),
                ),
              ),
              _gap,
              AppButton(
                label: 'Open 3D route (M0)',
                variant: AppButtonVariant.secondary,
                icon: Icons.terrain_rounded,
                // One controller per open. The route builder runs again on a theme change.
                onPressed: () {
                  final c = m0Route3d();
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => Route3dPage(controller: c),
                    ),
                  );
                },
              ),
            ]),
        ],
      ),
    );
  }
}
