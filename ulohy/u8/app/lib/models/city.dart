// Dátový model mesta. ID pridelí repozitár, súradnice slúžia na získanie predpovede.
class City {
  const City({this.id, required this.name, required this.region,
    required this.latitude, required this.longitude});

  final int? id;
  final String name;
  final String region;
  final double latitude;
  final double longitude;

  // Vytvorí novú inštanciu mesta s prideleným ID bez zmeny ostatných údajov.
  City copyWith({int? id}) => City(id: id ?? this.id, name: name,
      region: region, latitude: latitude, longitude: longitude);

  // Prevod výsledku geokódovacieho API na objekt City.
  factory City.fromGeocoding(Map<String, dynamic> json) {
    final parts = <String>{
      if (json['admin1'] is String) json['admin1'] as String,
      if (json['country'] is String) json['country'] as String,
    }..remove('');
    return City(name: json['name'] as String, region: parts.join(', '),
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble());
  }

  // Prevod riadka SQLite na objekt používaný v aplikácii.
  factory City.fromMap(Map<String, Object?> row) => City(
    id: row['id'] as int, name: row['name'] as String,
    region: row['region'] as String,
    latitude: (row['latitude'] as num).toDouble(),
    longitude: (row['longitude'] as num).toDouble(),
  );

  // Hodnoty pre zápis do databázy; ID sa generuje pri vložení.
  Map<String, Object?> toMap() => {'name': name, 'region': region,
    'latitude': latitude, 'longitude': longitude};

  // Kontrola duplicity podľa názvu a približnej zhody súradníc.
  bool samePlace(City other) =>
      name.toLowerCase() == other.name.toLowerCase() &&
      (latitude - other.latitude).abs() < 0.05 &&
      (longitude - other.longitude).abs() < 0.05;
}

// Predvolený zoznam miest pre prvé spustenie.
const defaultCities = [
  City(name: 'Trnava', region: 'Slovensko', latitude: 48.3774, longitude: 17.5872),
  City(name: 'Bratislava', region: 'Slovensko', latitude: 48.1486, longitude: 17.1077),
  City(name: 'Košice', region: 'Slovensko', latitude: 48.7164, longitude: 21.2611),
];
