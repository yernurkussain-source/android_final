import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

/// A problem the courier can understand and fix.
class ProofException implements Exception {
  const ProofException(this.message, {this.openSettings = false});

  final String message;

  /// true -> permission is blocked forever, only Settings can fix it.
  final bool openSettings;

  @override
  String toString() => message;
}

/// Camera / gallery + GPS for the courier's proof of delivery.
class DeliveryProofService {
  const DeliveryProofService();

  /// Returns the picked photo path, or null if the courier cancelled.
  Future<String?> pickPhoto(ImageSource source) async {
    // Android: CAMERA is declared in the manifest, so it must be granted
    // before the camera opens. iOS asks by itself (NSCameraUsageDescription).
    final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    if (source == ImageSource.camera && android) {
      final status = await Permission.camera.request();
      if (status.isPermanentlyDenied) {
        throw const ProofException(
          'Camera is blocked. Allow it in Settings.',
          openSettings: true,
        );
      }
      if (!status.isGranted) {
        throw const ProofException('Camera permission denied.');
      }
    }

    try {
      final file = await ImagePicker().pickImage(
        source: source,
        imageQuality: 80, // JPEG compression
        maxWidth: 1080, // smaller file on disk
      );
      return file?.path;
    } on Exception {
      throw const ProofException('Could not open the camera or gallery.');
    }
  }

  /// Current position. Throws [ProofException] with a clear message.
  Future<Position> currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const ProofException('Turn on GPS (location services).');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const ProofException('Location permission denied.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw const ProofException(
        'Location is blocked. Allow it in Settings.',
        openSettings: true,
      );
    }
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } on Exception {
      throw const ProofException('Could not get the location. Try again.');
    }
  }

  /// image_picker returns a temporary file. Copy it to the app folder,
  /// so the photo is still there after a restart.
  Future<String> savePermanently(String tempPath, int orderNumber) async {
    if (kIsWeb) return tempPath;
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory(p.join(dir.path, 'delivery_proofs'));
    await folder.create(recursive: true);
    final target = p.join(
      folder.path,
      'order_${orderNumber}_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    return (await File(tempPath).copy(target)).path;
  }
}
