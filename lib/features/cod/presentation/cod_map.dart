import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/cod_location.dart';
import '../models/place.dart';

/// Peta interaktif OpenStreetMap untuk menampilkan marker lokasi COD,
/// rekomendasi tempat publik, dan memilih titik koordinat baru.
class CodMap extends StatefulWidget {
  const CodMap({
    super.key,
    required this.locations,
    this.places = const [],
    this.selectedLocation,
    this.pickedLatitude,
    this.pickedLongitude,
    this.centerLatitude = -6.362233,
    this.centerLongitude = 106.829469,
    this.allowPickPoint = true,
    this.onPickCoordinate,
    this.onSelectLocation,
    this.onSelectPlace,
  });

  final List<CodLocation> locations;
  final List<Place> places;
  final CodLocation? selectedLocation;
  final double? pickedLatitude;
  final double? pickedLongitude;
  final double centerLatitude;
  final double centerLongitude;
  final bool allowPickPoint;
  final void Function(double latitude, double longitude)? onPickCoordinate;
  final ValueChanged<CodLocation>? onSelectLocation;
  final ValueChanged<Place>? onSelectPlace;

  @override
  State<CodMap> createState() => _CodMapState();
}

class _CodMapState extends State<CodMap> {
  final MapController _mapController = MapController();
  double _zoom = 15.0;

  LatLng get _initialCenter {
    if (widget.pickedLatitude != null && widget.pickedLongitude != null) {
      return LatLng(widget.pickedLatitude!, widget.pickedLongitude!);
    }
    if (widget.selectedLocation != null) {
      return LatLng(
        widget.selectedLocation!.latitude,
        widget.selectedLocation!.longitude,
      );
    }
    return LatLng(widget.centerLatitude, widget.centerLongitude);
  }

  @override
  void didUpdateWidget(covariant CodMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pickedLatitude != null &&
        widget.pickedLongitude != null &&
        (widget.pickedLatitude != oldWidget.pickedLatitude ||
            widget.pickedLongitude != oldWidget.pickedLongitude)) {
      _mapController.move(
        LatLng(widget.pickedLatitude!, widget.pickedLongitude!),
        _zoom,
      );
    } else if (widget.selectedLocation != null &&
        widget.selectedLocation?.id != oldWidget.selectedLocation?.id) {
      _mapController.move(
        LatLng(
          widget.selectedLocation!.latitude,
          widget.selectedLocation!.longitude,
        ),
        _zoom,
      );
    }
  }

  void _zoomBy(double delta) {
    final nextZoom = (_zoom + delta).clamp(3.0, 19.0);
    setState(() => _zoom = nextZoom);
    _mapController.move(_mapController.camera.center, nextZoom);
  }

  void _recenter() {
    setState(() => _zoom = 15.0);
    _mapController.move(_initialCenter, 15.0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final markers = <Marker>[
      // Marker lokasi COD tersimpan (merah)
      for (final loc in widget.locations)
        Marker(
          point: LatLng(loc.latitude, loc.longitude),
          width: 42,
          height: 42,
          alignment: Alignment.topCenter,
          child: GestureDetector(
            onTap: () => widget.onSelectLocation?.call(loc),
            child: Tooltip(
              message: loc.name,
              child: Icon(
                Icons.location_on,
                size: widget.selectedLocation?.id == loc.id ? 42 : 34,
                color: widget.selectedLocation?.id == loc.id
                    ? Colors.amber.shade700
                    : Colors.red.shade600,
              ),
            ),
          ),
        ),

      // Marker rekomendasi tempat dari /api/cod/places/ (biru)
      for (final place in widget.places)
        Marker(
          point: LatLng(place.latitude, place.longitude),
          width: 36,
          height: 36,
          alignment: Alignment.topCenter,
          child: GestureDetector(
            onTap: () => widget.onSelectPlace?.call(place),
            child: Tooltip(
              message: place.name,
              child: Icon(Icons.place, size: 32, color: Colors.blue.shade600),
            ),
          ),
        ),

      // Marker titik koordinat terpilih (hijau)
      if (widget.pickedLatitude != null && widget.pickedLongitude != null)
        Marker(
          point: LatLng(widget.pickedLatitude!, widget.pickedLongitude!),
          width: 40,
          height: 40,
          alignment: Alignment.topCenter,
          child: Icon(Icons.push_pin, size: 34, color: colorScheme.primary),
        ),
    ];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                const Icon(Icons.map_outlined, size: 18),
                const SizedBox(width: 8),
                Text(
                  'Peta Titik COD',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (widget.allowPickPoint)
                  Text(
                    'Ketuk peta untuk pilih titik',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: 300,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _initialCenter,
                    initialZoom: _zoom,
                    onTap: widget.allowPickPoint
                        ? (_, latLng) {
                            widget.onPickCoordinate?.call(
                              double.parse(latLng.latitude.toStringAsFixed(6)),
                              double.parse(latLng.longitude.toStringAsFixed(6)),
                            );
                          }
                        : null,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.sharespace.mobile',
                    ),
                    MarkerLayer(markers: markers),
                  ],
                ),
                if (widget.pickedLatitude != null &&
                    widget.pickedLongitude != null)
                  Positioned(
                    left: 10,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surface.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${widget.pickedLatitude!.toStringAsFixed(6)}, '
                        '${widget.pickedLongitude!.toStringAsFixed(6)}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ),
                Positioned(
                  right: 10,
                  top: 10,
                  child: Column(
                    children: [
                      _MapControlButton(
                        icon: Icons.add,
                        tooltip: 'Perbesar',
                        onPressed: () => _zoomBy(1),
                      ),
                      const SizedBox(height: 6),
                      _MapControlButton(
                        icon: Icons.remove,
                        tooltip: 'Perkecil',
                        onPressed: () => _zoomBy(-1),
                      ),
                      const SizedBox(height: 6),
                      _MapControlButton(
                        icon: Icons.my_location,
                        tooltip: 'Pusatkan',
                        onPressed: _recenter,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MapControlButton extends StatelessWidget {
  const _MapControlButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(8),
      elevation: 2,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onPressed,
        child: Tooltip(
          message: tooltip,
          child: SizedBox(width: 34, height: 34, child: Icon(icon, size: 18)),
        ),
      ),
    );
  }
}
