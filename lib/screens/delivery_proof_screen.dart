import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/app_theme.dart';
import '../blocs/delivery_bloc.dart';
import '../blocs/delivery_event.dart';
import '../services/delivery_proof_service.dart';
import '../widgets/proof_photo.dart';
import '../widgets/state_views.dart';

class DeliveryProofScreen extends StatefulWidget {
  const DeliveryProofScreen({
    super.key,
    required this.orderId,
    this.service = const DeliveryProofService(),
  });

  final int orderId;
  final DeliveryProofService service;

  @override
  State<DeliveryProofScreen> createState() => _DeliveryProofScreenState();
}

class _DeliveryProofScreenState extends State<DeliveryProofScreen> {
  String? _photoPath;
  Position? _position;
  String? _gpsError;
  bool _locating = false;
  bool _saving = false;

  void _toast(String text, {bool settings = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          action: settings
              ? const SnackBarAction(
                  label: 'SETTINGS',
                  onPressed: openAppSettings,
                )
              : null,
        ),
      );
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final path = await widget.service.pickPhoto(source);
      if (path == null || !mounted) return;
      setState(() => _photoPath = path);
      unawaited(_locate());
    } on ProofException catch (e) {
      if (mounted) _toast(e.message, settings: e.openSettings);
    }
  }

  Future<void> _locate() async {
    if (_locating) return;
    setState(() {
      _locating = true;
      _gpsError = null;
    });
    try {
      final position = await widget.service.currentPosition();
      if (mounted) setState(() => _position = position);
    } on ProofException catch (e) {
      if (mounted) setState(() => _gpsError = e.message);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _confirm() async {
    final photo = _photoPath;
    if (photo == null) return _toast('Take a photo first.');
    setState(() => _saving = true);

    final bloc = context.read<DeliveryBloc>();
    final number = bloc.state.jobFor(widget.orderId)?.number ?? 0;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    try {
      final saved = await widget.service.savePermanently(photo, widget.orderId);
      bloc.add(
        CompleteDelivery(
          widget.orderId,
          photoPath: saved,
          latitude: _position?.latitude,
          longitude: _position?.longitude,
        ),
      );
      messenger.showSnackBar(
        SnackBar(content: Text('Order #$number delivered')),
      );
      router.pop();
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        _toast('Could not save the photo. Try again.');
      }
    }
  }

  void _chooseSource() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take photo'),
              onTap: () {
                Navigator.pop(sheet);
                _pickPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pick from gallery'),
              onTap: () {
                Navigator.pop(sheet);
                _pickPhoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final job = context.select(
      (DeliveryBloc b) => b.state.jobFor(widget.orderId),
    );
    final theme = Theme.of(context);

    if (job == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyView(icon: Icons.search_off, title: 'Order not found'),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('Deliver #${job.number}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.location_on_outlined),
              title: Text(
                job.order.customer.address,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${job.order.itemsLabel} · '
                '${job.isFree ? 'FREE — collect \$0' : 'collect ${formatPrice(job.cashToCollect)}'}',
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '1. Photo of the handed-over order',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (_photoPath != null) ...[
            ProofPhoto(path: _photoPath!),
            const SizedBox(height: 8),
          ],
          OutlinedButton.icon(
            onPressed: _saving ? null : _chooseSource,
            icon: const Icon(Icons.add_a_photo_outlined),
            label: Text(_photoPath == null ? 'Add photo' : 'Retake photo'),
          ),
          const SizedBox(height: 20),
          Text('2. Location', style: theme.textTheme.titleMedium),
          Card(
            child: ListTile(
              leading: _locating
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      _position != null
                          ? Icons.my_location
                          : Icons.location_disabled,
                    ),
              title: Text(
                _position != null
                    ? '${_position!.latitude.toStringAsFixed(5)}, '
                          '${_position!.longitude.toStringAsFixed(5)}'
                    : _locating
                    ? 'Getting location...'
                    : (_gpsError ?? 'Added after the photo'),
              ),
              subtitle: _position != null
                  ? Text('±${_position!.accuracy.toStringAsFixed(0)} m')
                  : const Text('Optional, saved with the photo'),
              trailing: IconButton(
                tooltip: 'Retry GPS',
                onPressed: _locating ? null : _locate,
                icon: const Icon(Icons.refresh),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: SizedBox(
          height: 52,
          child: _saving
              ? const Center(child: CircularProgressIndicator())
              : FilledButton.icon(
                  onPressed: _photoPath == null ? null : _confirm,
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Confirm delivery'),
                ),
        ),
      ),
    );
  }
}
