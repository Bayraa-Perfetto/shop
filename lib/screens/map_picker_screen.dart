import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class MapPickerScreen extends StatefulWidget {
  const MapPickerScreen({super.key, this.initial});
  final LatLng? initial;
  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  final _map = MapController();
  late LatLng _point = widget.initial ?? const LatLng(47.9185, 106.9177);
  bool _busy = false;
  bool get _gpsSupported =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  Future<void> _locate() async {
    setState(() => _busy = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw StateError('Байршлын үйлчилгээг асаана уу.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        throw StateError('Байршлын зөвшөөрөл олгоно уу.');
      }
      final position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 20)));
      if (!mounted) return;
      setState(() => _point = LatLng(position.latitude, position.longitude));
      _map.move(_point, 16);
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(e is StateError
                ? e.message.toString()
                : 'GPS байршил авах боломжгүй. Газрын зураг дээр сонгоно уу.')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Хүргэлтийн байршил')),
        body: Column(children: [
          const Padding(
              padding: EdgeInsets.all(12),
              child:
                  Text('Газрын зураг дээр хүргэлтийн цэгээ дарж сонгоно уу.')),
          Expanded(
              child: FlutterMap(
            mapController: _map,
            options: MapOptions(
                initialCenter: _point,
                initialZoom: 14,
                maxZoom: 19,
                onTap: (_, point) => setState(() => _point = point)),
            children: [
              TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'mn.groceryshop.delivery'),
              MarkerLayer(markers: [
                Marker(
                    point: _point,
                    width: 48,
                    height: 48,
                    child: const Icon(Icons.location_pin,
                        color: Colors.red, size: 44))
              ]),
              const SimpleAttributionWidget(
                  source: Text('© OpenStreetMap contributors')),
            ],
          )),
          SafeArea(
              top: false,
              child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                            'Координат: ${_point.latitude.toStringAsFixed(6)}, ${_point.longitude.toStringAsFixed(6)}'),
                        if (_gpsSupported)
                          OutlinedButton.icon(
                              onPressed: _busy ? null : _locate,
                              icon: const Icon(Icons.my_location),
                              label: Text(_busy
                                  ? 'Байршил хайж байна...'
                                  : 'Миний GPS байршил')),
                        if (!_gpsSupported)
                          const Text(
                              'Энэ төхөөрөмж дээр байршлыг гараар сонгоно.'),
                        FilledButton.icon(
                            onPressed: _busy
                                ? null
                                : () => Navigator.pop(context, _point),
                            icon: const Icon(Icons.check),
                            label: const Text('Байршил баталгаажуулах')),
                      ]))),
        ]),
      );
}
