class Weather {
  const Weather({
    required this.city,
    required this.description,
    required this.temperature,
    required this.windKmh,
    required this.humidity,
    required this.observed,
    required this.lat,
    required this.lon,
  });
  final String city, description, observed;
  final double temperature, windKmh, lat, lon;
  final int humidity;
  Map<String, dynamic> toJson() => {
    'city': city,
    'description': description,
    'temperature': temperature,
    'windKmh': windKmh,
    'humidity': humidity,
    'observed': observed,
    'lat': lat,
    'lon': lon,
  };
  factory Weather.fromJson(Map<String, dynamic> j) => Weather(
    city: j['city'] as String,
    description: j['description'] as String,
    temperature: (j['temperature'] as num).toDouble(),
    windKmh: (j['windKmh'] as num).toDouble(),
    humidity: j['humidity'] as int,
    observed: j['observed'] as String,
    lat: (j['lat'] as num).toDouble(),
    lon: (j['lon'] as num).toDouble(),
  );
}
