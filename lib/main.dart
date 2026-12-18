
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';

import 'firebase_options.dart';
import 'models/location.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Daftar Lokasi',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final CollectionReference<Map<String, dynamic>> locationCollection =
      FirebaseFirestore.instance.collection('locations');

  // CREATE: Menambahkan lokasi baru
  Future<void> openMap() async {
    try {
      final snapshot = await locationCollection.get();

      final locations = snapshot.docs.map((doc) {
        return LocationData.fromMap(doc.data(), doc.id);
      }).toList();

      if (!mounted) return;

      final result = await Navigator.push<LocationData>(
        context,
        MaterialPageRoute(
          builder: (context) => MapPage(
            locations: locations,
          ),
        ),
      );

      if (result != null) {
        await locationCollection.add({
          ...result.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
        });

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lokasi berhasil ditambahkan'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menambahkan lokasi: $e')),
      );
    }
  }

  // UPDATE: Mengubah alamat lokasi
  Future<void> updateLocation(LocationData location) async {
    final controller = TextEditingController(
      text: location.address,
    );

    final newAddress = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit Lokasi'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Alamat Lokasi',
              border: OutlineInputBorder(),
            ),
            maxLines: 3,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context, controller.text.trim());
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (newAddress == null || newAddress.isEmpty) return;

    try {
      await locationCollection.doc(location.id).update({
        'address': newAddress,
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lokasi berhasil diperbarui'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengedit lokasi: $e')),
      );
    }
  }

  // DELETE: Menghapus lokasi
  Future<void> deleteLocation(LocationData location) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Hapus Lokasi'),
          content: const Text(
            'Apakah kamu yakin ingin menghapus lokasi ini?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      await locationCollection.doc(location.id).delete();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lokasi berhasil dihapus'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus lokasi: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Lokasi'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: locationCollection.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Terjadi kesalahan: ${snapshot.error}'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final locations = snapshot.data!.docs.map((doc) {
            return LocationData.fromMap(doc.data(), doc.id);
          }).toList();

          if (locations.isEmpty) {
            return const Center(
              child: Text('Belum ada lokasi yang ditambahkan'),
            );
          }

          return ListView.builder(
            itemCount: locations.length,
            itemBuilder: (context, index) {
              final location = locations[index];

              return ListTile(
                leading: const Icon(
                  Icons.location_on,
                  color: Colors.red,
                ),
                title: Text(location.address),
                subtitle: Text(
                  'Latitude: ${location.latitude}\n'
                  'Longitude: ${location.longitude}',
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      updateLocation(location);
                    } else if (value == 'delete') {
                      deleteLocation(location);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit, color: Colors.blue),
                          SizedBox(width: 8),
                          Text('Edit'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Hapus'),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: openMap,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class MapPage extends StatefulWidget {
  final List<LocationData> locations;

  const MapPage({
    super.key,
    required this.locations,
  });

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final MapController mapController = MapController();

  final LatLng initialPosition = LatLng(-6.9747, 107.6300);

  LatLng? selectedPoint;
  bool isLoading = false;

  Future<void> selectLocation(LatLng point) async {
    if (isLoading) return;

    setState(() {
      selectedPoint = point;
      isLoading = true;
    });

    String address = 'Alamat tidak tersedia';

    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse'
        '?format=jsonv2'
        '&lat=${point.latitude}'
        '&lon=${point.longitude}',
      );

      final response = await http.get(
        url,
        headers: {
          'User-Agent': 'lokasi_app/1.0',
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        address = data['display_name'] ?? address;
      }
    } catch (e) {
      address = 'Alamat tidak tersedia';
    }

    if (!mounted) return;

    final location = LocationData(
      address: address,
      latitude: point.latitude,
      longitude: point.longitude,
    );

    Navigator.pop(context, location);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pilih Lokasi'),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: mapController,
            options: MapOptions(
              initialCenter: initialPosition,
              initialZoom: 15,
              onTap: (tapPosition, point) {
                selectLocation(point);
              },
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.lokasi_app',
              ),
              MarkerLayer(
                markers: [
                  ...widget.locations.map((location) {
                    return Marker(
                      point: LatLng(
                        location.latitude,
                        location.longitude,
                      ),
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.location_on,
                        color: Colors.red,
                        size: 40,
                      ),
                    );
                  }),
                  if (selectedPoint != null)
                    Marker(
                      point: selectedPoint!,
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.location_on,
                        color: Colors.blue,
                        size: 40,
                      ),
                    ),
                ],
              ),
            ],
          ),
          Positioned(
            top: 10,
            left: 10,
            right: 10,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(
                      Icons.touch_app,
                      color: Colors.blue,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Menampilkan ${widget.locations.length} marker. '
                        'Ketuk peta untuk menambah lokasi baru.',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (isLoading)
            const Positioned(
              bottom: 20,
              left: 20,
              right: 20,
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      ),
                      SizedBox(width: 12),
                      Text('Mengambil informasi lokasi...'),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          mapController.move(initialPosition, 15);
        },
        child: const Icon(Icons.my_location),
      ),
    );
  }
}
