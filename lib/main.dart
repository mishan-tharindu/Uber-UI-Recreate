import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:uber_eats_recreate/widgets/order_notification_widget.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uber_eats_recreate/firebase_options.dart';
import 'package:uber_eats_recreate/services/firebase_service.dart';

import 'package:uber_eats_recreate/services/background_service.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // Request notification permission
    await Permission.notification.request();

    // Create Notification Channel manually to prevent "Bad notification" crash
    final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
        FlutterLocalNotificationsPlugin();
        
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'uber_eats_service', // id
      'Uber Eats Service', // title
      description: 'Keeping you online for orders', // description
      importance: Importance.low,
    );

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
    
    // Start background service
    await BackgroundServiceInstance.initializeService();
    
  } catch (e) {
    debugPrint("App initialization failed: $e");
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Uber Eats Recreate',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1F8D4F)),
        useMaterial3: true,
      ),
      home: const MapBackgroundScreen(),
    );
  }
}

class MapBackgroundScreen extends StatefulWidget {
  const MapBackgroundScreen({super.key});

  @override
  State<MapBackgroundScreen> createState() => _MapBackgroundScreenState();
}

class _MapBackgroundScreenState extends State<MapBackgroundScreen> {
  final LatLng _center = const LatLng(6.9271, 79.8612); // Colombo, Sri Lanka
  late GoogleMapController mapController;
  String? _hiddenOrderId; // To temporarily hide an order if closed
  String? _manualOrderId;
  Map<String, dynamic>? _manualOrderData;

  void _onMapCreated(GoogleMapController controller) {
    mapController = controller;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          GoogleMap(
            onMapCreated: _onMapCreated,
            initialCameraPosition: CameraPosition(
              target: _center,
              zoom: 14.0,
            ),
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
          ),
          
          // Header Overlay
          Positioned(
            top: 50,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: const Row(
                children: [
                  Icon(Icons.menu),
                  SizedBox(width: 12),
                  Text("Online", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  Spacer(),
                  CircleAvatar(
                    backgroundColor: Colors.black,
                    child: Icon(Icons.person, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),

          // Bottom Navigation Mock
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Icon(Icons.search, color: Colors.grey),
                  Icon(Icons.receipt_long, color: Colors.grey),
                  Icon(Icons.person_outline, color: Colors.grey),
                ],
              ),
            ),
          ),

          // Order Notification Overlay (Internal Stream)
          StreamBuilder<QuerySnapshot>(
            stream: AppFirebaseService().getReadyOrders(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                debugPrint("Firestore Stream Error: ${snapshot.error}");
              }
              
              if (snapshot.hasData) {
                final orders = snapshot.data!.docs;
                debugPrint("Auto-Listener: ${orders.length} 'Ready' orders found.");
                
                for (var doc in orders) {
                   debugPrint("Order ID: ${doc.id}, Status: ${doc.get('status')}");
                }
                
                // Filter out orders that the user manually closed
                final activeOrders = orders.where((doc) => doc.id != _hiddenOrderId).toList();
                
                if (activeOrders.isNotEmpty) {
                  final firstOrder = activeOrders.first;
                  final data = firstOrder.data() as Map<String, dynamic>;
                  
                  return Align(
                    alignment: Alignment.center,
                    child: OrderNotificationWidget(
                      orderId: firstOrder.id,
                      orderData: data,
                      onAccept: () async {
                        await AppFirebaseService().updateOrderStatus(firstOrder.id, 'PickedUp');
                        setState(() {
                          _hiddenOrderId = null;
                        });
                      },
                      onClose: () {
                        setState(() {
                          _hiddenOrderId = firstOrder.id;
                        });
                      },
                    ),
                  );
                }
              }
              return const SizedBox.shrink();
            },
          ),

          // Manual Order Overlay (from FAB)
          if (_manualOrderId != null && _manualOrderData != null)
            Align(
              alignment: Alignment.center,
              child: OrderNotificationWidget(
                orderId: _manualOrderId!,
                orderData: _manualOrderData!,
                onAccept: () async {
                  await AppFirebaseService().updateOrderStatus(_manualOrderId!, 'PickedUp');
                  setState(() {
                    _manualOrderId = null;
                    _manualOrderData = null;
                  });
                },
                onClose: () {
                  setState(() {
                    _manualOrderId = null;
                    _manualOrderData = null;
                  });
                },
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          debugPrint("FAB Pressed: Fetching Preparing order...");
          final snapshot = await AppFirebaseService().getFirstPreparingOrder();
          if (snapshot.docs.isNotEmpty) {
            final doc = snapshot.docs.first;
            setState(() {
              _manualOrderId = doc.id;
              _manualOrderData = doc.data() as Map<String, dynamic>;
            });
            debugPrint("Manual Order Opened: ${doc.id}");
          } else {
            debugPrint("No 'Preparing' orders found in Firestore.");
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("No 'Preparing' orders found")),
              );
            }
          }
        },
        backgroundColor: const Color(0xFF1F8D4F),
        child: const Icon(Icons.add_alert, color: Colors.white),
      ),
    );
  }
}

