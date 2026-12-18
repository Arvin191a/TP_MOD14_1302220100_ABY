
class LocationData {
  final String? id;
  final String address;
  final double latitude;
  final double longitude;

  LocationData({
    this.id,
    required this.address,
    required this.latitude,
    required this.longitude,
  });

  Map<String, dynamic> toMap() {
    return {
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  factory LocationData.fromMap(
    Map<String, dynamic> map,
    String documentId,
  ) {
    return LocationData(
      id: documentId,
      address: map['address'] ?? 'Alamat tidak tersedia',
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
    );
  }
}
