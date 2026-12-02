import 'dart:async';

import '../../data/place_status.dart';
import '../../data/places_repository.dart';

/// Writes the country sheet changes for one country through the repository.
/// Details wait until a status exists: no row with `unmarked` is made.
/// Writes run one after another, in the order of the calls.
class CountryEdit {
  CountryEdit(
    this._repo,
    this.iso3,
    PlaceStatus? status, {
    required this.onError,
  }) : _status = status == PlaceStatus.unmarked ? null : status;

  final PlacesRepository _repo;
  final String iso3;

  /// Called with the error of a failed write (for example an `ArgumentError`).
  final void Function(Object error) onError;

  PlaceStatus? _status;
  int? _year, _visits;
  String? _notes;
  Future<void> _queue = Future.value();

  PlaceStatus? get status => _status;

  /// true = the write succeeded.
  Future<bool> _run(Future<void> Function() op) {
    final f = _queue
        .then((_) async {
          await op();
          return true;
        })
        .catchError((Object e) {
          onError(e);
          return false;
        });
    _queue = f;
    return f;
  }

  /// The sheet shows 1 visit on the first mark but does not send it: save it here.
  Future<void> setStatus(PlaceStatus s) {
    if (s == PlaceStatus.unmarked) return clear();
    final first = _status == null;
    _status = s;
    final year = _year, notes = _notes;
    final visits = _visits ?? (first ? 1 : null);
    _year = _visits = _notes = null;
    return _run(
      () => _repo.setStatus(iso3, s, year: year, visits: visits, notes: notes),
    );
  }

  /// Drops all pending details. true = the row is cleared.
  Future<bool> clear() {
    _status = null;
    _year = _visits = _notes = null;
    return _run(() => _repo.clear(iso3));
  }

  /// Matches the sheet `DetailsCallback`. null = unchanged; notes "" clears the note.
  Future<void> details({int? year, int? visits, String? notes}) {
    final s = _status;
    if (s == null) {
      _year = year ?? _year;
      _visits = visits ?? _visits;
      _notes = notes ?? _notes;
      return Future.value();
    }
    return _run(
      () => _repo.setStatus(iso3, s, year: year, visits: visits, notes: notes),
    );
  }
}
