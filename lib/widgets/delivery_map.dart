import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../core/app_theme.dart';

class MapPin {
  const MapPin({
    required this.point,
    required this.label,
    this.color = AppTheme.brand,
    this.icon = Icons.location_on,
    this.onTap,
  });

  final LatLng point;
  final String label;
  final Color color;
  final IconData icon;
  final VoidCallback? onTap;
}

class DeliveryMap extends StatelessWidget {
  const DeliveryMap({
    super.key,
    required this.pins,
    this.courier,
    this.lineTo,
    this.controller,
    this.interactive = true,
    this.zoom = 13,
  });

  static const almaty = LatLng(43.2389, 76.8897);

  static bool showTiles = true;

  final List<MapPin> pins;

  final LatLng? courier;

  final LatLng? lineTo;
  final MapController? controller;
  final bool interactive;
  final double zoom;

  @override
  Widget build(BuildContext context) {
    final center = lineTo ?? (pins.isNotEmpty ? pins.first.point : almaty);

    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: center,
        initialZoom: zoom,
        interactionOptions: InteractionOptions(
          flags: interactive ? InteractiveFlag.all : InteractiveFlag.none,
        ),
      ),
      children: [
        if (showTiles)
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'kz.narxoz.mooddrop',
          ),
        if (courier != null && lineTo != null)
          PolylineLayer(
            polylines: [
              Polyline(
                points: [courier!, lineTo!],
                strokeWidth: 4,
                color: AppTheme.brand.withValues(alpha: 0.8),
              ),
            ],
          ),
        MarkerLayer(
          markers: [
            for (final pin in pins)
              Marker(
                point: pin.point,
                width: 44,
                height: 44,
                alignment: Alignment.topCenter,
                child: GestureDetector(
                  onTap: pin.onTap,
                  child: Tooltip(
                    message: pin.label,
                    child: Icon(pin.icon, color: pin.color, size: 44),
                  ),
                ),
              ),
            if (courier != null)
              Marker(
                point: courier!,
                width: 22,
                height: 22,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                  ),
                ),
              ),
          ],
        ),
        const Align(
          alignment: Alignment.bottomRight,
          child: Padding(
            padding: EdgeInsets.all(4),
            child: DecoratedBox(
              decoration: BoxDecoration(color: Color(0xCCFFFFFF)),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                child: Text(
                  '© OpenStreetMap contributors',
                  style: TextStyle(fontSize: 10, color: Colors.black87),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
