import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class ProofException implements Exception {
  const ProofException(this.message, {this.openSettings = false});

  final String message;

  final bool openSettings;

  @override
  String toString() => message;
}

class DeliveryProofService {
  const DeliveryProofService();

  Future<String?> pickPhoto(ImageSource source) async {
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
        imageQuality: 80,
        maxWidth: 1080,
      );
      return file?.path;
    } on Exception {
      throw const ProofException('Could not open the camera or gallery.');
    }
  }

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
