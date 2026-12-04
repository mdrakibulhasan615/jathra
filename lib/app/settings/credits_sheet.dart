import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';
import '../map/area_credit.dart';

/// Data credits and map info.
Future<void> showCreditsSheet(BuildContext context) =>
    showGlassSheet<void>(context, title: 'Credits and map info', builder: (_) => const CreditsSheetView());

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
    Widget head(String t) => Padding(
      padding: const EdgeInsets.only(bottom: Gap.x2),
      child: Semantics(header: true, child: Text(t, style: TextStyles.label)),
    );
    const body = TextStyles.body;
    // Scrolls: the credit text from SOURCES.json is long on small screens. No RepaintBoundary (glass rule).
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: Gap.x2),
          head('Data credits'),
          const Text('Country shapes: Natural Earth (public domain).', style: body),
          const SizedBox(height: Gap.x2),
          const Text('Green map imagery: NASA Earth Observatory (Blue Marble Next Generation).', style: body),
          const SizedBox(height: Gap.x2),
          const Text(
            'Green map relief: Mapterhorn, from Copernicus GLO-30 '
            '(© DLR e.V. 2010-2014 and © Airbus Defence and Space GmbH 2014-2018 '
            'provided under COPERNICUS by the European Union and ESA).',
            style: body,
          ),
          const SizedBox(height: Gap.x2),
          FutureBuilder<String>(
            future: areaCreditText,
            // One Text per credit line, with the paragraph gap between lines.
            builder: (_, s) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, line) in creditBody(s.data).split('\n').indexed) ...[
                  if (i > 0) const SizedBox(height: Gap.x2),
                  Text(line, style: body),
                ],
              ],
            ),
          ),
          const SizedBox(height: Gap.x6),
          head('Map info'),
          const Text('Flat map: MapLibre, own style. Works offline.', style: body),
          const SizedBox(height: Gap.x2),
          const Text('Green map: MapLibre with NASA imagery and relief. Works offline.', style: body),
          const SizedBox(height: Gap.x2),
          const Text('Globe: Mapbox. Needs the internet.', style: body),
        ],
      ),
    );
  }
}
