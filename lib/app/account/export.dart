import '../../data/data.dart';
import '../../photos/photo_store.dart';

/// SAFE-03 data export (T-013). Field names match [PlacesRepository.exportJson]. Tombstones are never exported.
/// Photo files are not included (only their metadata), as the Settings row says.
Map<String, Object?> buildExport({
  required DateTime exportedAt,
  required List<Place> places,
  required List<AreaMark> areaMarks,
  required Map<String, Object?> settings,
  String? email,
  List<Photo>? photos,
  List<Climb>? climbs,
  List<WishlistEntry>? wishlist,
  Map<String, Object?>? social,
}) => {
  'schema_version': 1,
  'exported_at': exportedAt.toUtc().toIso8601String(),
  'account': email == null ? null : {'email': email},
  'places': [
    for (final p in places)
      if (p.deletedAt == null)
        {
          'id': p.id,
          'country_id': p.countryId,
          'status': p.status.name,
          'year': p.year,
          'visit_count': p.visitCount,
          'notes': p.notes,
          'created_at': p.createdAt.toUtc().toIso8601String(),
          'updated_at': p.updatedAt.toUtc().toIso8601String(),
        },
  ],
  'area_marks': [
    for (final m in areaMarks)
      if (m.deletedAt == null)
        {
          'id': m.id,
          'area_id': m.areaId,
          'country_id': m.countryId,
          'status': m.status.name,
          'updated_at': m.updatedAt.toUtc().toIso8601String(),
        },
  ],
  'climbs': [
    for (final c in climbs ?? const <Climb>[])
      if (c.deletedAt == null)
        {
          'id': c.id,
          'peak_id': c.peakId,
          'year': c.year,
          'month': c.month,
          'day': c.day,
          'route': c.route,
          'partners': c.partners,
          'notes': c.notes,
          'created_at': c.createdAt.toUtc().toIso8601String(),
          'updated_at': c.updatedAt.toUtc().toIso8601String(),
        },
  ],
  'peak_wishlist': [
    for (final w in wishlist ?? const <WishlistEntry>[])
      if (w.deletedAt == null)
        {
          'peak_id': w.peakId,
          'created_at': w.createdAt.toUtc().toIso8601String(),
          'updated_at': w.updatedAt.toUtc().toIso8601String(),
        },
  ],
  'settings': settings,
  'social': social, // server data (export_social): signed in only
  'photos': [
    for (final p in photos ?? const <Photo>[])
      {
        'id': p.id,
        'place_id': p.placeId,
        'caption': p.caption,
        'visibility': p.visibility.name,
        'bytes': p.bytes,
        'width': p.width,
        'height': p.height,
        'created_at': p.createdAt.toUtc().toIso8601String(),
      },
  ],
  'photo_files': 'not included',
};
