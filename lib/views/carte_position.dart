import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Carte OpenStreetMap (gratuite, sans clé) avec un repère déplaçable d'un toucher.
class CartePosition extends StatefulWidget {
  final double latitude, longitude;
  final void Function(double latitude, double longitude) onChange;
  const CartePosition({super.key, required this.latitude, required this.longitude, required this.onChange});

  @override
  State<CartePosition> createState() => _CartePositionState();
}

class _CartePositionState extends State<CartePosition> {
  final _carte = MapController();
  bool _prete = false;

  @override
  void didUpdateWidget(CartePosition ancien) {
    super.didUpdateWidget(ancien);
    // Le repère a bougé (gouvernorat choisi, GPS) : la carte le suit.
    if (_prete && (ancien.latitude != widget.latitude || ancien.longitude != widget.longitude)) {
      _carte.move(LatLng(widget.latitude, widget.longitude), _carte.camera.zoom);
    }
  }

  @override
  void dispose() {
    _carte.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final point = LatLng(widget.latitude, widget.longitude);
    return FlutterMap(
      mapController: _carte,
      options: MapOptions(
        initialCenter: point,
        initialZoom: 13,
        minZoom: 5,
        maxZoom: 18,
        interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
        onMapReady: () => _prete = true,
        onTap: (_, p) => widget.onChange(p.latitude, p.longitude),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'tn.agrismart.agrismart',
        ),
        MarkerLayer(markers: [
          Marker(
            point: point,
            width: 44,
            height: 44,
            alignment: Alignment.topCenter,
            child: const Icon(Icons.location_on, color: AgriColors.rouge, size: 44),
          ),
        ]),
        SimpleAttributionLayer.singleLink(text: t('© contributeurs OpenStreetMap')),
      ],
    );
  }
}
