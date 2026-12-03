import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';
import '../../m0/area_credit.dart';

/// Data credits and map info. Layout follows the M0 credit sheet in map_test_page.dart.
Future<void> showCreditsSheet(BuildContext context) {
  final c = AppColors.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: c.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.lg)),
    ),
    builder: (_) => const CreditsSheetView(),
  );
}

/// The area credit text. The fallback [areaCredit] ends with the Natural Earth line,
/// which this sheet already shows, so that clause is cut here.
String creditBody(String? loaded) {
  final t = loaded ?? areaCredit;
  return t == areaCredit
      ? areaCredit.replaceFirst(', country shapes: Natural Earth (public domain).', '.')
      : t;
}

class CreditsSheetView extends StatelessWidget {
  const CreditsSheetView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    Widget head(String t) => Padding(
      padding: const EdgeInsets.only(bottom: Space.s8),
      child: Semantics(
        header: true,
        child: Text(t, style: AppType.label.copyWith(color: c.textMuted)),
      ),
    );
    final body = AppType.body.copyWith(color: c.text);
    return SafeArea(
      // Scrolls: the credit text from SOURCES.json is long on small screens.
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          Space.screenPadding(MediaQuery.sizeOf(context).width),
          0,
          Space.screenPadding(MediaQuery.sizeOf(context).width),
          Space.s16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Credits and map info', style: AppType.title.copyWith(color: c.text)),
            const SizedBox(height: Space.s16),
            head('Data credits'),
            Text('Country shapes: Natural Earth (public domain).', style: body),
            const SizedBox(height: Space.s8),
            FutureBuilder<String>(
              future: areaCreditText,
              // One Text per credit line, with the paragraph gap between lines.
              builder: (_, s) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, line) in creditBody(s.data).split('\n').indexed) ...[
                    if (i > 0) const SizedBox(height: Space.s8),
                    Text(line, style: body),
                  ],
                ],
              ),
            ),
            const SizedBox(height: Space.s24),
            head('Map info'),
            Text('Flat map: MapLibre, own style. Works offline.', style: body),
            const SizedBox(height: Space.s8),
            Text('Globe: Mapbox. Needs the internet.', style: body),
            const SizedBox(height: Space.s16),
            Align(
              alignment: Alignment.centerRight,
              child: AppButton(
                label: 'Close',
                variant: AppButtonVariant.text,
                onPressed: () => Navigator.maybePop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
