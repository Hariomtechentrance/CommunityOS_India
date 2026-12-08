import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api_client.dart';
import '../../models/user.dart';

class DetectedPlace {
  final String? area;
  final String? city;
  final String? state;
  final String? pincode;
  const DetectedPlace({this.area, this.city, this.state, this.pincode});
}

class UserRepository {
  final ApiClient _client;

  UserRepository(this._client);

  Future<AppUser> getMe() async {
    final res = await _client.dio.get('/users/me');
    return AppUser.fromJson(res.data as Map<String, dynamic>);
  }

  Future<AppUser> getById(String userId) async {
    final res = await _client.dio.get('/users/$userId/profile');
    return AppUser.fromJson(res.data as Map<String, dynamic>);
  }

  /// Whether [username] is free and allowed, with alternatives if it's taken.
  Future<UsernameCheck> checkUsername(String username) async {
    final res = await _client.dio.get('/users/me/username-check', queryParameters: {'u': username});
    return UsernameCheck.fromJson(res.data as Map<String, dynamic>);
  }

  Future<AppUser> changeUsername(String username) async {
    final res = await _client.dio.patch('/users/me/username', data: {'username': username});
    return AppUser.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<AppUser>> search(String query) async {
    final res = await _client.dio.get('/users/search', queryParameters: {'q': query});
    return (res.data as List).map((e) => AppUser.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<AppUser> updateLocation({
    String? name,
    String? addressLine,
    String? city,
    String? state,
    String? pincode,
    String? area,
    double? lat,
    double? lng,
  }) async {
    final res = await _client.dio.patch(
      '/users/me/location',
      data: {
        if (name != null && name.isNotEmpty) 'name': name,
        if (addressLine != null && addressLine.isNotEmpty) 'addressLine': addressLine,
        if (city != null && city.isNotEmpty) 'city': city,
        if (state != null && state.isNotEmpty) 'state': state,
        if (pincode != null && pincode.isNotEmpty) 'pincode': pincode,
        if (area != null && area.isNotEmpty) 'area': area,
        'lat': ?lat,
        'lng': ?lng,
      },
    );
    return AppUser.fromJson(res.data as Map<String, dynamic>);
  }

  Future<String?> detectArea({required double lat, required double lng}) async {
    final res = await _client.dio.post('/users/me/detect-area', data: {'lat': lat, 'lng': lng});
    return res.data['area'] as String?;
  }

  /// Full reverse-geocoded place for a GPS point - lets location
  /// onboarding fill in area, city, state and pincode with no typing.
  Future<DetectedPlace> detectPlace({required double lat, required double lng}) async {
    final res = await _client.dio.post('/users/me/detect-area', data: {'lat': lat, 'lng': lng});
    final data = res.data as Map<String, dynamic>;
    return DetectedPlace(
      area: data['area'] as String?,
      city: data['city'] as String?,
      state: data['state'] as String?,
      pincode: data['pincode'] as String?,
    );
  }

  /// Reports where the phone is right now. Returns the updated user when
  /// the backend moved the profile to a new locality, else null - see
  /// UsersService.syncCurrentLocation for the rules.
  Future<AppUser?> syncLocation({required double lat, required double lng}) async {
    final res = await _client.dio.post('/users/me/sync-location', data: {'lat': lat, 'lng': lng});
    final data = res.data as Map<String, dynamic>;
    if (data['moved'] != true || data['user'] == null) return null;
    return AppUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<List<AppUser>> listNeighbours(String area) async {
    final res = await _client.dio.get('/users/me/neighbours', queryParameters: {'area': area});
    return (res.data as List).map((e) => AppUser.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> updateFcmToken(String token) async {
    await _client.dio.patch('/users/me/fcm-token', data: {'token': token});
  }

  /// Travel feed signal - records that this device is physically at (lat,
  /// lng) right now, separate from and never touching the home address set
  /// via [updateLocation]. Meant to be sent once per app foreground.
  Future<void> recordLocationVisit({required double lat, required double lng}) async {
    await _client.dio.post('/users/me/location-visit', data: {'lat': lat, 'lng': lng});
  }

  Future<AppUser> updateAvatar(String avatarUrl) async {
    final res = await _client.dio.patch('/users/me/avatar', data: {'avatarUrl': avatarUrl});
    return AppUser.fromJson(res.data as Map<String, dynamic>);
  }

  Future<AppUser> updateNotificationSettings({
    bool? activityNotificationsEnabled,
    bool? hideLikeCounts,
    String? allowMessagesFrom,
  }) async {
    final res = await _client.dio.patch(
      '/users/me/notification-settings',
      data: {
        'activityNotificationsEnabled': ?activityNotificationsEnabled,
        'hideLikeCounts': ?hideLikeCounts,
        'allowMessagesFrom': ?allowMessagesFrom,
      },
    );
    return AppUser.fromJson(res.data as Map<String, dynamic>);
  }

  Future<AppUser> updateProfessionalProfile({
    String? headline,
    List<String>? skills,
    List<String>? availableFor,
  }) async {
    final res = await _client.dio.patch(
      '/users/me/professional-profile',
      data: {
        'headline': ?headline,
        'skills': ?skills,
        'availableFor': ?availableFor,
      },
    );
    return AppUser.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> deleteAccount() {
    return _client.dio.delete('/users/me');
  }
}

final userRepositoryProvider = Provider<UserRepository>(
  (ref) => UserRepository(ref.read(apiClientProvider)),
);

class UsernameCheck {
  final String username;
  final bool available;

  /// Why it can't be used: too_short, too_long, invalid_chars, needs_letter,
  /// bad_dots, reserved or taken.
  final String? reason;
  final List<String> suggestions;

  UsernameCheck({
    required this.username,
    required this.available,
    this.reason,
    this.suggestions = const [],
  });

  factory UsernameCheck.fromJson(Map<String, dynamic> json) => UsernameCheck(
        username: json['username'] as String,
        available: json['available'] as bool,
        reason: json['reason'] as String?,
        suggestions: (json['suggestions'] as List?)?.cast<String>() ?? const [],
      );
}
