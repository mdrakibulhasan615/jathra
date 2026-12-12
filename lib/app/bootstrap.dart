import 'package:flutter/foundation.dart' show ValueNotifier, debugPrint;
import 'package:flutter/services.dart' show rootBundle;
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../data/data.dart';
import '../photos/photo_store.dart';
import '../photos/supabase_photo_store.dart';
import '../social/friends_remote.dart';
import '../social/profile_remote.dart';
import '../social/supabase_friends_remote.dart';
import '../social/supabase_profile_remote.dart';
import '../sync/supabase_backend.dart';
import '../sync/sync.dart';
import 'account/sync_controller.dart';
import 'safe_error.dart';
import 'settings/settings_service.dart';

const countriesAsset = 'assets/geo/countries.v1.json';
const centersAsset = 'assets/geo/country_centers.v1.json';
const peaksAsset = 'assets/geo/peaks.v1.json';

/// Services the app screens use. Made once by [bootstrap].
class AppServices {
  AppServices({
    required this.db,
    required this.repo,
    required this.guest,
    required this.settings,
    required this.countryNames,
    this.centers = const {},
    this.account,
    this.photos,
    this.profileRemote,
    this.friendsRemote,
    PeaksRepository? peaks,
  }) : peaks = peaks ?? DriftPeaksRepository(db) {
    // Sign-out or account switch: the badge of the previous user goes at once.
    final a = account;
    if (a == null) return;
    var uid = a.userId;
    a.addListener(() {
      if (a.userId == uid) return;
      uid = a.userId;
      friendRequests.value = 0;
    });
  }

  final AppDb db;
  final PlacesRepository repo;
  final GuestService guest;
  final SettingsService settings;

  /// Peaks, ranks, climbs, wishlist and challenges (M2).
  final PeaksRepository peaks;

  /// iso3 -> display name, from the countries table. The keys are the only valid tap codes.
  final Map<String, String> countryNames;

  /// iso3 -> camera target for search. Empty if the asset did not load (search still opens the sheet).
  final Map<String, CountryCenter> centers;

  /// Sign-in and sync (T-011). Null: no Supabase config, the app is guest-only.
  final SyncController? account;

  /// Private photos (T-012). Null with [account] (no Supabase config). Use only while signed in.
  final PhotoStore? photos;

  /// Own username and 13+ check (T-045). Null with [account] (no Supabase config). Use only while signed in.
  final ProfileRemote? profileRemote;

  /// Friends and requests (T-046). Set together with [profileRemote].
  final FriendsRemote? friendsRemote;

  /// Pending incoming friend requests: the badge on the Friends tab. The Friends tab sets it.
  final friendRequests = ValueNotifier<int>(0);
}

/// Starts Supabase from the build config. Null when the config is missing (guest-only).
Future<SyncController?> startAccount(AppDb db, PlacesRepository repo) async {
  final client = await startSupabase();
  if (client == null) return null;
  final auth = SupabaseAuthService(client);
  return SyncController(
    auth: auth,
    sync: SyncService(repo, SupabaseRemoteStore(client), db, sessionUid: () => auth.currentUserId),
    repo: repo,
    email: () => auth.email,
    accountRemote: SupabaseAccountRemote(client),
  )..start();
}

/// Opens the DB and fills the countries table (upsert: safe on each start).
/// On failure the DB is closed and the error goes to the caller (Try again).
Future<AppServices> bootstrap({
  AppDb Function() openDb = AppDb.device,
  Future<String> Function()? loadCountriesJson,
  Future<String> Function()? loadCentersJson,
  Future<String> Function()? loadPeaksJson,
  Future<SyncController?> Function(AppDb db, PlacesRepository repo) account = startAccount,
}) async {
  final db = openDb();
  try {
    final json =
        await (loadCountriesJson ??
            () => rootBundle.loadString(countriesAsset))();
    await CountriesRef.load(db, assetJson: json);
    final names = {
      for (final c in await db.select(db.countries).get()) c.iso3: c.name,
    };
    // Soft load: no centres only means no camera move on a search pick.
    var centers = const <String, CountryCenter>{};
    try {
      centers = parseCountryCenters(
        await (loadCentersJson ?? () => rootBundle.loadString(centersAsset))(),
      );
    } catch (e) {
      debugPrint('Country centers not loaded: ${safeError(e)}');
    }
    // Soft load: peaks are only M2 content; a bad asset must not block the app. Reloads only on a higher version.
    try {
      await PeaksRef.load(
        db,
        assetJson: await (loadPeaksJson ?? () => rootBundle.loadString(peaksAsset))(),
      );
    } catch (e) {
      debugPrint('Peaks not loaded: ${safeError(e)}');
    }
    final repo = DriftPlacesRepository(db);
    final acct = await account(db, repo);
    return AppServices(
      db: db,
      repo: repo,
      guest: GuestService(db),
      settings: SettingsService(db),
      countryNames: names,
      centers: centers,
      account: acct,
      photos: acct == null ? null : SupabasePhotoStore(Supabase.instance.client),
      profileRemote: acct == null ? null : SupabaseProfileRemote(Supabase.instance.client),
      friendsRemote: acct == null ? null : SupabaseFriendsRemote(Supabase.instance.client),
    );
  } catch (_) {
    await db.close().catchError((Object _) {});
    rethrow;
  }
}
