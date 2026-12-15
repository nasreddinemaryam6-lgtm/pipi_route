import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'route_pricing.dart';

class RouteMapPicker extends StatefulWidget {
  const RouteMapPicker({
    super.key,
    required this.departure,
    required this.arrival,
    required this.onDeparture,
    required this.onArrival,
  });

  final RoutePlace? departure, arrival;
  final ValueChanged<RoutePlace> onDeparture, onArrival;

  @override
  State<RouteMapPicker> createState() => _RouteMapPickerState();
}

class _RouteMapPickerState extends State<RouteMapPicker> {
  final _controller = MapController();
  final _address = TextEditingController();
  final _client = http.Client();
  bool _selectArrival = false;
  bool _loading = false;
  String? _message;
  List<RoutePlace> _results = [];

  @override
  void dispose() {
    _controller.dispose();
    _address.dispose();
    _client.close();
    super.dispose();
  }

  void _select(RoutePlace place) {
    if (_selectArrival) {
      widget.onArrival(place);
    } else {
      widget.onDeparture(place);
      if (widget.arrival == null) setState(() => _selectArrival = true);
    }
    setState(() {
      _results = [];
      _message = null;
    });
  }

  static DateTime? _lastGeocodingRequest;
  static final _addressCache = <String, String>{};

  Future<http.Response> _geocode(Uri uri) {
    final now = DateTime.now();
    final last = _lastGeocodingRequest;
    if (last != null && now.difference(last) < const Duration(seconds: 1)) {
      return Future.error(const FormatException('Geocoding rate limit'));
    }
    _lastGeocodingRequest = now;
    return _client
        .get(
          uri,
          headers: kIsWeb
              ? null
              : {'User-Agent': 'PipiRoute/1.1 (Flutter map address search)'},
        )
        .timeout(const Duration(seconds: 8));
  }

  // Calls the public geocoder only when the user submits an address.
  Future<void> _search() async {
    final address = _address.text.trim();
    if (address.isEmpty || _loading) return;
    FocusScope.of(context).unfocus();
    final local = elJadidaPlaces
        .where(
          (place) =>
              normalizePlaceLabel(place.label)
                  .contains(normalizePlaceLabel(address)),
        )
        .toList();
    if (local.isNotEmpty) {
      setState(() {
        _message = null;
        _results = local;
      });
      return;
    }
    setState(() {
      _loading = true;
      _message = null;
      _results = [];
    });
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': '$address, El Jadida, Maroc',
        'format': 'jsonv2',
        'limit': '5',
        'countrycodes': 'ma',
        'viewbox': '-8.58,33.29,-8.41,33.18',
        'bounded': '1',
        'accept-language': 'fr',
      });
      final response = await _geocode(uri);
      if (response.statusCode != 200) throw const FormatException();
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
      final places = data.map((entry) {
        final item = entry as Map<String, dynamic>;
        return RoutePlace(
          item['display_name'] as String,
          double.parse(item['lat'] as String),
          double.parse(item['lon'] as String),
        );
      }).toList();
      if (!mounted) return;
      setState(() {
        _results = places;
        if (places.isEmpty) _message = 'Adresse introuvable à El Jadida.';
      });
    } on Exception {
      if (mounted) {
        setState(
          () => _message =
              'Recherche indisponible. Choisissez un point sur la carte.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _mapTap(LatLng point) {
    final selected = RoutePlace('', point.latitude, point.longitude);
    for (final place in elJadidaPlaces) {
      if (distanceBetween(selected, place) < 0.1) {
        _select(place);
        return;
      }
    }
    final isArrival = _selectArrival;
    final selectedAddress = RoutePlace(
      'El Jadida · ${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}',
      point.latitude,
      point.longitude,
    );
    _select(selectedAddress);
    unawaited(_resolveAddress(selectedAddress, isArrival));
  }

  Future<void> _resolveAddress(RoutePlace selection, bool isArrival) async {
    final key =
        '${selection.latitude.toStringAsFixed(5)},${selection.longitude.toStringAsFixed(5)}';
    try {
      final cached = _addressCache[key];
      String label;
      if (cached != null) {
        label = cached;
      } else {
        final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
          'lat': selection.latitude.toString(),
          'lon': selection.longitude.toString(),
          'format': 'jsonv2',
          'accept-language': 'fr',
        });
        final response = await _geocode(uri);
        if (response.statusCode != 200) return;
        final data =
            jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        final name = data['display_name'];
        if (name is! String || name.isEmpty) return;
        label = _addressCache[key] = name;
      }
      if (!mounted) return;
      // Keep a newer selection when an earlier request completes later.
      final current = isArrival ? widget.arrival : widget.departure;
      if (current?.latitude != selection.latitude ||
          current?.longitude != selection.longitude) {
        return;
      }
      final place = RoutePlace(label, selection.latitude, selection.longitude);
      if (isArrival) {
        widget.onArrival(place);
      } else {
        widget.onDeparture(place);
      }
    } on Exception {
      // Coordinates stay usable if the public geocoder is unavailable.
    }
  }

  @override
  Widget build(BuildContext context) {
    final departure = widget.departure;
    final arrival = widget.arrival;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Départ'),
              selected: !_selectArrival,
              onSelected: (_) => setState(() => _selectArrival = false),
            ),
            ChoiceChip(
              label: const Text('Arrivée'),
              selected: _selectArrival,
              onSelected: (_) => setState(() => _selectArrival = true),
            ),
          ],
        ),
        TextField(
          controller: _address,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => unawaited(_search()),
          decoration: InputDecoration(
            labelText: 'Adresse à El Jadida',
            suffixIcon: IconButton(
              tooltip: 'Rechercher l’adresse',
              onPressed: _loading ? null : _search,
              icon: const Icon(Icons.search),
            ),
          ),
        ),
        if (_loading) const LinearProgressIndicator(),
        if (_message case final message?)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(message),
          ),
        for (final place in _results)
          ListTile(
            title: Text(place.label),
            onTap: () {
              _select(place);
              _controller.move(LatLng(place.latitude, place.longitude), 14);
            },
          ),
        const SizedBox(height: 8),
        ElJadidaMap(
          controller: _controller,
          departure: departure,
          arrival: arrival,
          onPoint: _mapTap,
        ),
      ],
    );
  }
}

class ElJadidaMap extends StatefulWidget {
  const ElJadidaMap({
    super.key,
    this.controller,
    this.departure,
    this.arrival,
    this.onPoint,
  });

  final MapController? controller;
  final RoutePlace? departure, arrival;
  final ValueChanged<LatLng>? onPoint;

  @override
  State<ElJadidaMap> createState() => _ElJadidaMapState();
}

typedef _DrivingRoute = ({List<LatLng> points, double distanceKm});

class _ElJadidaMapState extends State<ElJadidaMap> {
  final _client = http.Client();
  Future<_DrivingRoute>? _route;

  @override
  void initState() {
    super.initState();
    _loadRoute();
  }

  @override
  void didUpdateWidget(covariant ElJadidaMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_coordinates(oldWidget.departure) != _coordinates(widget.departure) ||
        _coordinates(oldWidget.arrival) != _coordinates(widget.arrival)) {
      _loadRoute();
    }
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }

  String? _coordinates(RoutePlace? place) =>
      place == null ? null : '${place.longitude},${place.latitude}';

  void _loadRoute() {
    final start = _coordinates(widget.departure);
    final end = _coordinates(widget.arrival);
    _route = start == null || end == null ? null : _fetchRoute(start, end);
  }

  Future<_DrivingRoute> _fetchRoute(String start, String end) async {
    final uri = Uri.https(
      'routing.openstreetmap.de',
      '/routed-car/route/v1/driving/$start;$end',
      {'overview': 'full', 'geometries': 'geojson'},
    );
    final response = await _client.get(uri).timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw StateError('Le calcul de l’itinéraire a échoué.');
    }
    final result = jsonDecode(response.body) as Map<String, dynamic>;
    final routes = result['routes'] as List<dynamic>?;
    if (result['code'] != 'Ok' || routes == null || routes.isEmpty) {
      throw StateError('Aucun itinéraire routier trouvé.');
    }
    final route = routes.first as Map<String, dynamic>;
    final geometry = route['geometry'] as Map<String, dynamic>;
    final points = (geometry['coordinates'] as List<dynamic>).map((coordinate) {
      final pair = coordinate as List<dynamic>;
      return LatLng((pair[1] as num).toDouble(), (pair[0] as num).toDouble());
    }).toList();
    if (points.length < 2) {
      throw StateError('Le tracé de l’itinéraire est incomplet.');
    }
    return (points: points, distanceKm: (route['distance'] as num) / 1000);
  }

  LatLng _point(RoutePlace place) => LatLng(place.latitude, place.longitude);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_DrivingRoute>(
      future: _route,
      builder: (context, snapshot) {
        final route = snapshot.connectionState == ConnectionState.done
            ? snapshot.data
            : null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildMap(context, route?.points ?? const <LatLng>[]),
            if (route != null)
              Text(
                '${route.distanceKm.toStringAsFixed(1).replaceAll('.', ',')} km par la route',
              )
            else if (_route != null)
              Text(
                snapshot.connectionState == ConnectionState.waiting
                    ? 'Calcul de l’itinéraire en voiture…'
                    : 'Itinéraire routier indisponible.',
              ),
          ],
        );
      },
    );
  }

  Widget _buildMap(BuildContext context, List<LatLng> routePoints) {
    final colors = Theme.of(context).colorScheme;
    final start = widget.departure;
    final end = widget.arrival;
    return SizedBox(
      height: 265,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: FlutterMap(
          mapController: widget.controller,
          options: MapOptions(
            initialCenter: const LatLng(elJadidaLatitude, elJadidaLongitude),
            initialZoom: 13,
            initialCameraFit: start != null && end != null
                ? CameraFit.coordinates(
                    coordinates: [_point(start), _point(end)],
                    padding: const EdgeInsets.all(35),
                    maxZoom: 16,
                  )
                : null,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
            onTap: (_, point) => widget.onPoint?.call(point),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'ma.pipiroute.pipi_route',
            ),
            if (routePoints.isNotEmpty)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: routePoints,
                    color: colors.primary,
                    strokeWidth: 4,
                  ),
                ],
              ),
            MarkerLayer(
              markers: [
                if (start != null)
                  Marker(
                    point: _point(start),
                    child: Tooltip(
                      message: 'Départ · ${start.label}',
                      child: Icon(
                        Icons.trip_origin,
                        color: colors.primary,
                        size: 32,
                      ),
                    ),
                  ),
                if (end != null)
                  Marker(
                    point: _point(end),
                    child: Tooltip(
                      message: 'Arrivée · ${end.label}',
                      child: Icon(
                        Icons.location_on,
                        color: colors.error,
                        size: 34,
                      ),
                    ),
                  ),
              ],
            ),
            RichAttributionWidget(
              attributions: [
                TextSourceAttribution(
                  'OpenStreetMap contributors',
                  onTap: () => launchUrl(
                    Uri.https('www.openstreetmap.org', '/copyright'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

