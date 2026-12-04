import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';
import 'country_search.dart' show CountryHit;


/// Opens the search page. Completes with the chosen iso3, or null on back.
Future<String?> pushCountrySearch(
  BuildContext context, {
  required List<CountryHit> Function(String query) search,
}) => Navigator.of(context).push<String>(
  MaterialPageRoute(builder: (_) => CountrySearchPage(search: search)),
);

/// Full-screen country search. [search] runs on each change; the page pops with the iso3.
class CountrySearchPage extends StatefulWidget {
  const CountrySearchPage({super.key, required this.search});

  /// Pure and fast (in-memory names). An empty query must give an empty list.
  final List<CountryHit> Function(String query) search;

  @override
  State<CountrySearchPage> createState() => _CountrySearchPageState();
}

class _CountrySearchPageState extends State<CountrySearchPage> {
  String _query = '';
  bool _picked = false; // a second tap must not pop the screen under this page

  void _pick(String iso3) {
    if (_picked) return;
    _picked = true;
    Navigator.of(context).pop(iso3);
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim();
    final hits = q.isEmpty ? const <CountryHit>[] : widget.search(q);
    final none = hits.isEmpty && q.isNotEmpty;
    final status = q.isEmpty
        ? 'Type a country name.'
        : none
        ? 'No country found'
        : hits.length == 1
        ? '1 country'
        : '${hits.length} countries';
    return AppScaffold(
      title: 'Search',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            label: 'Country name',
            hintText: 'For example, Malaysia',
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: Gap.x5),
          Semantics(
            liveRegion: true,
            child: Text(status, style: none ? TextStyles.headline : TextStyles.bodySm),
          ),
          if (none) ...[
            const SizedBox(height: Gap.x1),
            const Text('Check the spelling, or use the English name.', style: TextStyles.bodySm),
          ],
          const SizedBox(height: Gap.x2),
          for (final h in hits) ...[
            if (h != hits.first) const Divider(height: Line.hairline, thickness: Line.hairline, color: Palette.rim),
            ListRow(
              key: Key('search-hit-${h.iso3}'),
              title: h.name,
              onTap: () => _pick(h.iso3),
            ),
          ],
        ],
      ),
    );
  }
}
