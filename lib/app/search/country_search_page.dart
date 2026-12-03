import 'package:material_ui/material_ui.dart';

import '../../design/components/app_pressable.dart';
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
    final c = AppColors.of(context);
    final q = _query.trim();
    final hits = q.isEmpty ? const <CountryHit>[] : widget.search(q);
    final status = q.isEmpty
        ? 'Type a country name.'
        : hits.isEmpty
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
          const SizedBox(height: Space.s16),
          Semantics(
            liveRegion: true,
            child: Text(
              status,
              style: (hits.isEmpty && q.isNotEmpty ? AppType.subtitle : AppType.label)
                  .copyWith(color: hits.isEmpty && q.isNotEmpty ? c.text : c.textMuted),
            ),
          ),
          if (hits.isEmpty && q.isNotEmpty) ...[
            const SizedBox(height: Space.s4),
            Text(
              'Check the spelling, or use the English name.',
              style: AppType.body.copyWith(color: c.textMuted),
            ),
          ],
          const SizedBox(height: Space.s8),
          for (final h in hits) _ResultRow(hit: h, onTap: () => _pick(h.iso3)),
        ],
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.hit, required this.onTap});

  final CountryHit hit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      label: hit.name,
      hint: 'Show on map',
      excludeSemantics: true,
      onTap: onTap,
      child: AppPressable(
        key: Key('search-hit-${hit.iso3}'),
        onTap: onTap,
        radius: Radii.sm,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Space.minTapTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.s12, vertical: Space.s12),
            child: Row(
              children: [
                Expanded(
                  child: Text(hit.name, style: AppType.body.copyWith(color: c.text)),
                ),
                const SizedBox(width: Space.s8),
                Icon(Icons.chevron_right_rounded, size: Space.iconSize, color: c.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
