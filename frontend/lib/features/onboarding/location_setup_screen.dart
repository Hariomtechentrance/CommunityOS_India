import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import '../../core/api_client.dart';
import '../../core/device_location.dart';
import '../../core/session/session_controller.dart';
import '../users/user_repository.dart';

import 'package:frontend/l10n/l10n.dart';

/// Shown right after a successful login (real or demo) if the user hasn't
/// completed their location profile yet - after this, every screen in the
/// app (map, posts, neighbours, notices, etc.) knows where this person is.
/// Also reused (pushed from My Profile) to let an already-onboarded user
/// edit their saved address/area later.
class LocationSetupScreen extends ConsumerStatefulWidget {
  const LocationSetupScreen({super.key});

  @override
  ConsumerState<LocationSetupScreen> createState() => _LocationSetupScreenState();
}

class _LocationSetupScreenState extends ConsumerState<LocationSetupScreen> {
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _pincodeController = TextEditingController();
  final _areaController = TextEditingController();
  bool _loading = false;
  bool _locating = false;
  String? _error;

  // Where "Use my location" found the user - sent with the form so the
  // backend doesn't have to geocode the typed area name, unless the user
  // then typed a different area by hand.
  double? _detectedLat;
  double? _detectedLng;
  String? _detectedArea;

  @override
  void initState() {
    super.initState();
    final user = ref.read(sessionControllerProvider).value?.user;
    _nameController.text = user?.name ?? '';
    _addressController.text = user?.addressLine ?? '';
    _cityController.text = user?.city ?? '';
    _stateController.text = user?.state ?? '';
    _pincodeController.text = user?.pincode ?? '';
    _areaController.text = user?.area ?? '';

    // First-time setup: fill everything in from the phone's location right
    // away (name already comes from the Google account), so most people
    // just check it and tap Continue.
    if ((user?.area ?? '').isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _useMyLocation(silent: true));
    }
  }

  /// [silent]: the automatic attempt on first open - if location is off or
  /// refused, just leave the form for typing instead of showing an error.
  Future<void> _useMyLocation({bool silent = false}) async {
    setState(() {
      _locating = true;
      _error = null;
    });
    try {
      final location = await getDeviceLocation(
        accuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );
      final position = location.position;
      if (position == null) {
        if (!silent) setState(() => _error = _locationErrorText(location.reason));
        return;
      }
      final place = await ref
          .read(userRepositoryProvider)
          .detectPlace(lat: position.latitude, lng: position.longitude);
      if (!mounted) return;
      if (place.area == null) {
        if (!silent) {
          setState(() => _error = l10n.couldNotDetectYourAreaAutomatically);
        }
        return;
      }
      setState(() {
        _areaController.text = place.area!;
        if (place.city != null) _cityController.text = place.city!;
        if (place.state != null) _stateController.text = place.state!;
        if (place.pincode != null) _pincodeController.text = place.pincode!;
        _detectedArea = place.area;
        _detectedLat = position.latitude;
        _detectedLng = position.longitude;
      });
    } catch (e) {
      if (!silent && mounted) setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  String _locationErrorText(LocationUnavailable? reason) {
    switch (reason) {
      case LocationUnavailable.servicesOff:
        return l10n.locationIsTurnedOffOnThis;
      case LocationUnavailable.denied:
      case LocationUnavailable.deniedForever:
        return l10n.locationPermissionIsOffForNikat;
      default:
        return l10n.gettingYourLocationIsTakingToo;
    }
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref
          .read(userRepositoryProvider)
          .updateLocation(
            name: _nameController.text.trim(),
            addressLine: _addressController.text.trim(),
            city: _cityController.text.trim(),
            state: _stateController.text.trim(),
            pincode: _pincodeController.text.trim(),
            area: _areaController.text.trim(),
            lat: _areaController.text.trim() == _detectedArea ? _detectedLat : null,
            lng: _areaController.text.trim() == _detectedArea ? _detectedLng : null,
          );
      await ref.read(sessionControllerProvider.notifier).refreshUser();
      // First-time onboarding has no back stack (router redirect pushed us
      // here) - it'll send us on to the map home once hasLocationProfile
      // flips true. If we were instead pushed from My Profile to edit an
      // existing location, pop back to it now.
      if (mounted && context.canPop()) context.pop();
    } catch (e) {
      setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _pincodeController.dispose();
    _areaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.l10n.completeYourProfile,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(context.l10n.justOnceThisLetsYouSee),
                const SizedBox(height: 24),
                TextField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: context.l10n.yourName,
                    hintText: context.l10n.amitK,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _addressController,
                  decoration: InputDecoration(
                    labelText: context.l10n.address,
                    hintText: context.l10n.flatHouseStreet,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _cityController,
                        decoration: InputDecoration(
                          labelText: context.l10n.city,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _stateController,
                        decoration: InputDecoration(
                          labelText: context.l10n.state,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _pincodeController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: context.l10n.pincode,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _areaController,
                  decoration: InputDecoration(
                    labelText: context.l10n.localityAreaName,
                    hintText: context.l10n.nashikSatpur,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _locating ? null : _useMyLocation,
                    icon: _locating
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location),
                    label: Text(context.l10n.useMyCurrentLocation),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 4),
                  Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(context.l10n.actionContinue),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
